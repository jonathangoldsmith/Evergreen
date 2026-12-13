"""Per-caller caps on the routes that spend money (Senso search, SIE, web research, Persona) or
minutes, and a daily cap on the paid provider calls themselves.

A caller is the user of a registered device token (`Authorization: Bearer`), else the client's
IP; either is hashed before it's kept. Vercel sets `x-real-ip` and `x-forwarded-for` itself, so a
client can't pick its own IP, and a token that isn't registered counts as no token, so made-up
tokens can't each get a fresh allowance. With a database the count is shared by every Vercel
instance (table `rate_hits`); without one, or if the database fails, each instance counts in
memory so a cap still holds on that instance.

Paid calls are counted per provider per UTC day, for all callers together (table `paid_calls`).
Each provider client calls `paid_call` before it calls out. This cap fails closed: if the
database can't count, no paid call goes out, because a cap that can't be counted is no cap.
"""
from __future__ import annotations

import hashlib
import hmac
import os
import threading
import time
from collections import deque
from datetime import datetime, timedelta, timezone

from fastapi import Depends, HTTPException, Request
from fastapi.responses import JSONResponse
from fastapi.routing import APIRoute

from harness import config, devices, store

WINDOW_S = 3600

_lock = threading.Lock()
_memory: dict[tuple[str, str], deque[float]] = {}
_paid_memory: dict[tuple[str, str], int] = {}


def caller(request: Request) -> str:
    user = _device_user(request.headers.get("authorization", ""))
    if user:
        return hashlib.sha256(f"user:{user}".encode()).hexdigest()[:32]
    ip = (request.headers.get("x-real-ip", "").strip()
          or request.headers.get("x-forwarded-for", "").split(",")[0].strip()
          or (request.client.host if request.client else "")
          or "unknown")
    return hashlib.sha256(ip.encode()).hexdigest()[:32]


def _device_user(authorization: str) -> str | None:
    """The user a registered device token belongs to, or None."""
    token = authorization.removeprefix("Bearer ").strip() if authorization.startswith("Bearer ") else ""
    if not token:
        return None
    try:
        digest = devices._hash(token)
        if not store.enabled():
            return next((u for u, h in devices._memory.items() if hmac.compare_digest(h, digest)), None)
        with store._conn().cursor() as cur:
            cur.execute("SELECT user_id FROM devices WHERE token_hash = %s", (digest,))
            row = cur.fetchone()
        return row[0] if row else None
    except Exception:
        return None            # the IP still caps the caller


def hit(bucket: str, who: str, limit: int, window_s: int = WINDOW_S) -> bool:
    """Counts one call. False when `who` already made `limit` calls in the window."""
    if store.enabled():
        try:
            return _hit_db(bucket, who, limit, window_s)
        except Exception:
            pass
    return _hit_memory(bucket, who, limit, window_s)


def _hit_db(bucket: str, who: str, limit: int, window_s: int) -> bool:
    now = datetime.now(timezone.utc).replace(tzinfo=None)
    since = now - timedelta(seconds=window_s)
    with store._conn().cursor() as cur:
        cur.execute("DELETE FROM rate_hits WHERE bucket = %s AND at <= %s", (bucket, since))
        cur.execute("SELECT COUNT(*) FROM rate_hits WHERE bucket = %s AND caller = %s", (bucket, who))
        if int(cur.fetchone()[0]) >= limit:
            return False
        cur.execute("INSERT INTO rate_hits (bucket, caller, at) VALUES (%s, %s, %s)", (bucket, who, now))
    return True


def _hit_memory(bucket: str, who: str, limit: int, window_s: int) -> bool:
    now = time.monotonic()
    with _lock:
        calls = _memory.setdefault((bucket, who), deque())
        while calls and calls[0] <= now - window_s:
            calls.popleft()
        if len(calls) >= limit:
            return False
        calls.append(now)
    return True


def limit(bucket: str, per_hour_setting: str):
    """A route dependency: 429 once this caller passes `config.<per_hour_setting>` calls an hour.
    The setting is read on each call, so tests and env changes take effect without a restart."""
    def check(request: Request) -> None:
        if not hit(bucket, caller(request), getattr(config, per_hour_setting)):
            raise HTTPException(status_code=429, detail="too_many_requests",
                                headers={"Retry-After": str(WINDOW_S)})
    return check


# The routes that spend money or minutes and have no cap of their own in api/index.py.
ROUTES = {
    "/workouts/recommend": ("workouts", "WORKOUTS_PER_HOUR"),
    "/shoes/prefetch": ("prefetch", "PREFETCH_PER_HOUR"),
    "/warm": ("warm", "WARM_PER_HOUR"),
    "/verify/start": ("verify", "VERIFY_PER_HOUR"),
    "/verify/check": ("verify", "VERIFY_PER_HOUR"),
    "/devices": ("devices", "DEVICES_PER_HOUR"),
    "/audit/recent": ("audit", "AUDIT_PER_HOUR"),
    "/audit/{rid}": ("audit", "AUDIT_PER_HOUR"),
}


class LimitedRoute(APIRoute):
    """The app's route class: a route in ROUTES gets its cap after the route's own dependencies,
    so a request its auth refuses never counts. Here and not in each decorator, so the auth
    dependencies in api/index.py can change without touching the caps."""

    def __init__(self, path: str, endpoint, **kwargs):
        if path in ROUTES:
            kwargs["dependencies"] = [*(kwargs.get("dependencies") or []), Depends(limit(*ROUTES[path]))]
        super().__init__(path, endpoint, **kwargs)


# --- the daily cap on paid provider calls ---

CAPS = {"sie": "SIE_CALLS_PER_DAY", "nimble": "NIMBLE_CALLS_PER_DAY",
        "senso": "SENSO_CALLS_PER_DAY", "persona": "PERSONA_CALLS_PER_DAY"}


class PaidCallBlocked(RuntimeError):
    """No paid call went out. `reason`: paid_calls_off, daily_cap_reached or spend_counter_unavailable."""

    def __init__(self, provider: str, reason: str):
        super().__init__(f"{provider}: {reason}")
        self.provider, self.reason = provider, reason


def paid_call(provider: str) -> None:
    """Counts one call to a paid provider for today (UTC). Raises PaidCallBlocked, and counts
    nothing, when HARNESS_PAID_CALLS_OFF is on, the day's cap is reached, or the count can't be
    kept: a database that fails, or a Vercel deployment with none. Only a run off Vercel with
    no database (this Mac, the tests) counts in memory."""
    if config.PAID_CALLS_OFF:
        raise PaidCallBlocked(provider, "paid_calls_off")
    cap = getattr(config, CAPS[provider])
    day = datetime.now(timezone.utc).date().isoformat()
    if store.enabled():
        try:
            ok = _paid_call_db(provider, day, cap)
        except Exception:
            raise PaidCallBlocked(provider, "spend_counter_unavailable") from None
    elif os.environ.get("VERCEL_ENV") in ("production", "preview"):
        raise PaidCallBlocked(provider, "spend_counter_unavailable")
    else:
        ok = _paid_call_memory(provider, day, cap)
    if not ok:
        raise PaidCallBlocked(provider, "daily_cap_reached")


def _paid_call_db(provider: str, day: str, cap: int) -> bool:
    if cap <= 0:
        return False
    with store._conn().cursor() as cur:
        # One statement: the guard and the increment happen on the locked row, so two
        # instances can't both take the last call of the day.
        cur.execute("INSERT INTO paid_calls (provider, day, calls) VALUES (%s, %s, 1) "
                    "ON CONFLICT (provider, day) DO UPDATE SET calls = paid_calls.calls + 1 "
                    "WHERE paid_calls.calls < %s RETURNING calls", (provider, day, cap))
        return cur.fetchone() is not None


def _paid_call_memory(provider: str, day: str, cap: int) -> bool:
    with _lock:
        used = _paid_memory.get((provider, day), 0)
        if used >= cap:
            return False
        _paid_memory[(provider, day)] = used + 1
    return True


def paid_call_blocked(request: Request, exc: PaidCallBlocked) -> JSONResponse:
    """The app's handler for a route with no fallback of its own (/warm, /shoes/prefetch,
    /verify/start, /verify/check): 503 with the reason. The recommenders and /evidence catch
    the error first and answer from their rules or cached passages, as on a timeout."""
    return JSONResponse(status_code=503, content={"detail": exc.reason, "provider": exc.provider})
