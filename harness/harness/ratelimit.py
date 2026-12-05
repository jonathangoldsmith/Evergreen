"""Per-caller caps on the routes that spend money (Senso search, SIE, web research).

A caller is the client's IP, hashed before it's kept: Vercel sets `x-real-ip` and
`x-forwarded-for` itself, so a client can't pick its own. With a database the count is
shared by every Vercel instance (table `rate_hits`); without one, or if the database
fails, each instance counts in memory so a cap still holds on that instance.
"""
from __future__ import annotations

import hashlib
import threading
import time
from collections import deque
from datetime import datetime, timedelta, timezone

from fastapi import HTTPException, Request

from harness import config, store

WINDOW_S = 3600

_lock = threading.Lock()
_memory: dict[tuple[str, str], deque[float]] = {}


def caller(request: Request) -> str:
    ip = (request.headers.get("x-real-ip", "").strip()
          or request.headers.get("x-forwarded-for", "").split(",")[0].strip()
          or (request.client.host if request.client else "")
          or "unknown")
    return hashlib.sha256(ip.encode()).hexdigest()[:32]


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
