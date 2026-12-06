"""The website's early-access list (evergreenwellness.app).

Only the email address is kept, with when it was added and which of the page's two forms
sent it. It isn't linked to an app install's anonymous id, so delete_user doesn't reach it;
people are removed on request (the privacy policy says how). Signing up twice keeps the
first row and answers the same way, so the form can't be used to learn who is on the list.
"""
from __future__ import annotations

import re
from datetime import datetime, timezone

from harness import store

# Deliberately loose: one @, no spaces, a dot in the domain. The browser's type="email" does the rest.
_EMAIL = re.compile(r"[^@\s]{1,64}@[^@\s]+\.[^@\s]+")
SOURCES = ("hero", "join")


def normalize(email: str) -> str | None:
    """The address as kept (trimmed, lowercased), or None when it can't be an address."""
    email = email.strip().lower()
    return email if len(email) <= 254 and _EMAIL.fullmatch(email) else None


def add(email: str, source: str) -> None:
    """Keeps `email` once. Raises store.StoreUnavailable without a database, and lets a write
    failure raise, so the page never says "you're on the list" for an address it didn't keep."""
    if not store.enabled():
        raise store.StoreUnavailable()
    now = datetime.now(timezone.utc).replace(tzinfo=None)
    with store._conn().cursor() as cur:
        cur.execute(store.upsert("waitlist", ("email", "created_at", "source"), ("email",), replace=False),
                    (email, now, source if source in SOURCES else "hero"))
