"""Counts what became of each person's planned workouts, week by week, to check the rows are arriving
(docs/designs/evergreen-outcomes-recording.md). It isn't the outcomes report.

    cd harness && PYTHONPATH=. uv run python scripts/outcomes.py [usr_...]

Needs DATABASE_URL in harness/.env. Reads only; prints anonymous ids (yours is in the app's Your data)."""
from __future__ import annotations

import sys
from collections import Counter, defaultdict
from datetime import date, timedelta

from harness import store


def load(user: str | None = None) -> list[tuple[str, dict]]:
    sql = "SELECT user_id, doc FROM guardrail_events WHERE type IN ('planned', 'usual')"
    with store._conn().cursor() as cur:
        cur.execute(sql + (" AND user_id = %s" if user else ""), (user,) if user else ())
        return [(row[0], store._json(row[1])) for row in cur.fetchall()]


def _counts(counter: Counter, order: tuple[str, ...]) -> str:
    return ", ".join(f"{counter[name]} {name}" for name in order if counter[name]) or "none"


def lines(rows: list[tuple[str, dict]]) -> list[str]:
    """One line per person and week (Monday first), then each person's "usually" answers."""
    weeks: dict[tuple[str, date], list[dict]] = defaultdict(list)
    answers: dict[str, Counter] = defaultdict(Counter)
    for user, doc in rows:
        if doc["type"] == "usual":
            answers[user][f"{doc['about']} {doc['action']}"] += 1
        else:
            day = date.fromisoformat(doc["day"])
            weeks[user, day - timedelta(days=day.weekday())].append(doc)
    out = []
    for user in sorted({user for user, _ in rows}):
        for (_, monday), docs in sorted((k, v) for k, v in weeks.items() if k[0] == user):
            outcomes = Counter(d["outcome"] for d in docs)
            # A workout changed twice by the same one counts once for them.
            changed = Counter(by for d in docs for by in {d.get(k) for k in ("timeBy", "lengthBy", "easeBy", "skipBy")} if by)
            out.append(f"{user}  week of {monday}: {len(docs)} planned: {_counts(outcomes, ('done', 'missed', 'skipped', 'unknown'))}"
                       f" | changed by: {_counts(changed, ('learned', 'person', 'calendar'))}"
                       f" | felt: {_counts(Counter(d['felt'] for d in docs if d.get('felt')), ('easy', 'moderate', 'hard'))}")
        if answers[user]:
            out.append(f"{user}  usually: " + ", ".join(f"{n} {what}" for what, n in sorted(answers[user].items())))
    return out


if __name__ == "__main__":
    if not store.enabled():
        sys.exit("DATABASE_URL is not set in harness/.env (vercel env pull, or Neon's connection string)")
    print("\n".join(lines(load(sys.argv[1] if len(sys.argv) > 1 else None))) or "No planned workouts recorded yet.")
