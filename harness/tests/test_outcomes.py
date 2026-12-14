"""scripts/outcomes.py: the weekly count of what became of planned workouts."""
import importlib.util
from pathlib import Path

import pytest
from fastapi.testclient import TestClient

from api.index import app
from harness import store
from tests.sqlite_store import Conn

spec = importlib.util.spec_from_file_location("outcomes", Path(__file__).resolve().parents[1] / "scripts" / "outcomes.py")
outcomes = importlib.util.module_from_spec(spec)
spec.loader.exec_module(outcomes)

ME, OTHER = "usr_aaaaaaaaaaaaaaaa", "usr_bbbbbbbbbbbbbbbb"
client = TestClient(app)


def planned(n, day, outcome, **over):
    return {"id": f"planned-{n:020d}", "type": "planned", "at": f"{day}T20:00:00-08:00", "day": day, "activityType": "Running",
            "plannedHour": 7, "plannedMinutes": 45, "hour": 7, "minutes": 45, "outcome": outcome, **over}


@pytest.fixture
def db(monkeypatch):
    conn = Conn()
    monkeypatch.setenv("DATABASE_URL", "postgresql://fake")
    monkeypatch.setattr(store, "_conn", lambda: conn)
    for user, events in {
        ME: [planned(1, "2026-12-14", "done", lengthBy="learned", timeBy="learned", didActivityType="Running", didMinutes=35, felt="easy"),
             planned(2, "2026-12-20", "missed"),                       # Sunday, the same week
             planned(3, "2026-12-21", "skipped", skipBy="person"),     # Monday, the next
             {"id": "usual-00000000000000000001", "type": "usual", "at": "2026-12-14T09:00:00-08:00", "action": "said",
              "about": "length", "reason": "too_long", "activityType": "Running", "weekday": 1, "hour": 7},
             {"id": "consent-0001", "type": "consent", "at": "2026-12-14T09:00:00-08:00", "uploads": True, "research": False, "version": 3}],
        OTHER: [planned(1, "2026-12-15", "unknown")],
    }.items():
        assert client.post(f"/users/{user}/events", json={"events": events}).status_code == 200
    return conn


def test_each_persons_weeks_are_counted(db):
    assert outcomes.lines(outcomes.load()) == [
        f"{ME}  week of 2026-12-14: 2 planned: 1 done, 1 missed | changed by: 1 learned | felt: 1 easy",
        f"{ME}  week of 2026-12-21: 1 planned: 1 skipped | changed by: 1 person | felt: none",
        f"{ME}  usually: 1 length said",
        f"{OTHER}  week of 2026-12-14: 1 planned: 1 unknown | changed by: none | felt: none",
    ]


def test_one_person_can_be_picked(db):
    assert all(line.startswith(OTHER) for line in outcomes.lines(outcomes.load(OTHER)))
