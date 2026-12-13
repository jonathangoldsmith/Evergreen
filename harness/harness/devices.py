"""Per-device auth (eng review D7, task E9): each install registers once and gets its own
token; every `/users/{user}/...` route checks the token belongs to that user, and every
other route the app calls acts for the token's user. Registration needs no secret (the app
carries none) and is capped per caller IP. It can create a new user but read none: a user
who already has a device can't register another. Only the token's hash is stored, in
`devices` (Postgres), or in memory when the store is off (lost on a cold start, when the
phone registers again). DELETE removes the device with the rest of the user's data.
"""
from __future__ import annotations

import hashlib
import hmac
import secrets
import uuid
from datetime import datetime, timezone

from harness import store

_memory: dict[str, str] = {}          # user -> token hash, without the store


class AlreadyRegistered(Exception):
    pass


def _hash(token: str) -> str:
    return hashlib.sha256(token.encode()).hexdigest()


def register(user: str) -> str:
    token = secrets.token_urlsafe(32)
    if not store.enabled():
        if user in _memory:
            raise AlreadyRegistered()
        _memory[user] = _hash(token)
        return token
    with store._conn().cursor() as cur:
        cur.execute("SELECT COUNT(*) FROM devices WHERE user_id = %s", (user,))
        if int(cur.fetchone()[0]) > 0:
            raise AlreadyRegistered()
        cur.execute("INSERT INTO devices (device_id, user_id, token_hash, created_at) VALUES (%s, %s, %s, %s)",
                    (str(uuid.uuid4()), user, _hash(token), datetime.now(timezone.utc).replace(tzinfo=None)))
    return token


def verify(user: str, token: str) -> bool:
    if not token:
        return False
    wanted = _hash(token)
    if not store.enabled():
        saved = _memory.get(user)
        return bool(saved) and hmac.compare_digest(saved, wanted)
    with store._conn().cursor() as cur:
        cur.execute("SELECT token_hash FROM devices WHERE user_id = %s", (user,))
        return any(hmac.compare_digest(row[0], wanted) for row in cur.fetchall())


def user_for(token: str) -> str | None:
    """The user this token was given to, or None for an unknown token."""
    if not token:
        return None
    wanted = _hash(token)
    if not store.enabled():
        return next((user for user, saved in _memory.items() if hmac.compare_digest(saved, wanted)), None)
    with store._conn().cursor() as cur:
        cur.execute("SELECT user_id FROM devices WHERE token_hash = %s", (wanted,))
        row = cur.fetchone()
    return row[0] if row else None


def forget(user: str) -> None:
    """The memory copy; the stored row goes with delete_user's DDL walk."""
    _memory.pop(user, None)
