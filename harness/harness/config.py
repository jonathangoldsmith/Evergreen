"""Settings from the environment, or harness/.env (git-ignored). Values are never logged."""
from __future__ import annotations

import os
from pathlib import Path

from dotenv import load_dotenv

REPO_ROOT = Path(__file__).resolve().parents[2]
load_dotenv(REPO_ROOT / ".env")
load_dotenv(Path(__file__).resolve().parents[1] / ".env")


def _get(*names: str) -> str:
    for name in names:
        value = os.environ.get(name, "").strip()
        if value:
            return value
    return ""


SIE_API_KEY = _get("SIE_API_KEY", "SUPERLINKED_API_KEY")
SIE_BASE_URL = _get("SIE_BASE_URL") or "https://api.superlinked.com"
SENSO_API_KEY = _get("SENSO_API_KEY")
SENSO_BASE_URL = _get("SENSO_BASE_URL")  # set from Senso's docs once we have access
HARNESS_SECRET = _get("HARNESS_SECRET")
# New installs registered (POST /devices, no secret) per caller IP per hour.
DEVICES_PER_HOUR = int(_get("DEVICES_PER_HOUR") or 10)
# Calls per caller (a device's user, else the IP) per hour on the routes that spend money on
# Senso, SIE, Nimble and Persona, or minutes of the function's time (ratelimit.py).
EVIDENCE_PER_HOUR = int(_get("EVIDENCE_PER_HOUR") or 60)
SHOES_PER_HOUR = int(_get("SHOES_PER_HOUR") or 60)
WORKOUTS_PER_HOUR = int(_get("WORKOUTS_PER_HOUR") or 20)    # about 7 SIE calls each
PREFETCH_PER_HOUR = int(_get("PREFETCH_PER_HOUR") or 2)     # Nimble + about 12 SIE calls, about 30 s
WARM_PER_HOUR = int(_get("WARM_PER_HOUR") or 4)             # SIE model loads, up to minutes
VERIFY_PER_HOUR = int(_get("VERIFY_PER_HOUR") or 10)        # /verify/start and /verify/check together
AUDIT_PER_HOUR = int(_get("AUDIT_PER_HOUR") or 60)
# Paid provider calls per UTC day, for all callers together (ratelimit.paid_call). 0 stops that provider.
SIE_CALLS_PER_DAY = int(_get("SIE_CALLS_PER_DAY") or 2000)
NIMBLE_CALLS_PER_DAY = int(_get("NIMBLE_CALLS_PER_DAY") or 200)
SENSO_CALLS_PER_DAY = int(_get("SENSO_CALLS_PER_DAY") or 500)
PERSONA_CALLS_PER_DAY = int(_get("PERSONA_CALLS_PER_DAY") or 50)
# The kill switch: no paid provider call goes out. The routes answer from their fallbacks or with 503.
# Any value but these turns it on, so a mistyped "on" can't leave the spending running.
PAID_CALLS_OFF = _get("HARNESS_PAID_CALLS_OFF").lower() not in ("", "0", "false", "no")
# The website's early-access form: sign-ups per caller IP per hour, and the pages allowed to post it.
WAITLIST_PER_HOUR = int(_get("WAITLIST_PER_HOUR") or 10)
WEBSITE_ORIGINS = [o.strip() for o in (_get("WEBSITE_ORIGINS") or
                   "https://evergreenwellness.app,https://www.evergreenwellness.app,"
                   "http://127.0.0.1:4321,http://localhost:4321").split(",") if o.strip()]
# The privacy policy lives on the website; GET /privacy here sends people to it.
PRIVACY_URL = _get("PRIVACY_URL") or "https://evergreenwellness.app/privacy"

RERANK_MODEL = "Qwen/Qwen3-Reranker-4B"
DECIDE_MODEL = "Qwen/Qwen3.8-27B-FP8"
