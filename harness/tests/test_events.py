"""POST /users/{u}/events (plan item 9, eng review D1) and delete_user's DDL walk (E8)."""
import json
import re
from pathlib import Path

import pytest
from fastapi.testclient import TestClient

from api.index import app
from harness import store

USER = "usr_0123456789abcdef"
OTHER = "usr_fedcba9876543210"
client = TestClient(app)


class FakeCursor:
    """Just enough SQL for guardrail_events and the deletes."""

    def __init__(self, db):
        self.db, self.rows, self.rowcount = db, [], 0

    def __enter__(self):
        return self

    def __exit__(self, *a):
        return False

    def execute(self, sql, args=()):
        s = " ".join(sql.split())
        if self.db.get("fail"):
            raise RuntimeError("write failed")
        if s.startswith("INSERT INTO guardrail_events"):
            key = (args[0], args[1])
            if s.endswith("DO NOTHING") and key in self.db["events"]:
                return
            self.db["events"][key] = args
        elif s.startswith("SELECT COUNT(*) FROM guardrail_events"):
            self.rows = [(sum(1 for k in self.db["events"] if k[0] == args[0]),)]
        elif s.startswith("DELETE FROM"):
            table, column = re.match(r"DELETE FROM (\w+) WHERE (\w+)", s).groups()
            self.db["deleted"].append(table)
            if table == "guardrail_events":
                before = len(self.db["events"])
                self.db["events"] = {k: v for k, v in self.db["events"].items() if k[0] != args[0]}
                self.rowcount = before - len(self.db["events"])
            else:
                self.rowcount = 0
        else:
            raise AssertionError(s)

    def executemany(self, sql, seq):
        for args in seq:
            self.execute(sql, args)

    def fetchone(self):
        return self.rows[0] if self.rows else None


class FakeConn:
    def __init__(self):
        self.db = {"events": {}, "deleted": []}

    def cursor(self):
        return FakeCursor(self.db)


@pytest.fixture
def db(monkeypatch):
    conn = FakeConn()
    monkeypatch.setenv("DATABASE_URL", "postgresql://fake")
    monkeypatch.setattr(store, "_conn", lambda: conn)
    return conn.db


def pain(id="pain-2026-11-16", answer="aLittle", **over):
    e = {"id": id, "type": "pain", "at": "2026-11-22T18:05:00-08:00", "answer": answer,
         "ostrc": [1, 1, 0, 1], "weekStart": "2026-11-16"}
    e.update(over)
    return e


def flag(id="flag-0001"):
    return {"id": id, "type": "flag", "at": "2026-11-21T19:00:00-08:00", "kind": "spike", "unit": "km",
            "planned": 18, "suggested": 13, "longest30": 13, "runDay": "2026-11-22"}


def post(events, user=USER):
    return client.post(f"/users/{user}/events", json={"events": events})


def test_events_are_stored_and_their_ids_returned(db):
    r = post([pain(), flag()])
    assert r.status_code == 200
    assert r.json()["stored"] == ["pain-2026-11-16", "flag-0001"]
    assert len(db["events"]) == 2
    doc = json.loads(db["events"][(USER, "flag-0001")][5])
    assert doc["suggested"] == 13 and doc["type"] == "flag"


def test_a_retry_never_doubles_an_event(db):
    post([pain()])
    r = post([pain(answer="yes")])              # same id again, e.g. after a lost response
    assert r.json()["stored"] == ["pain-2026-11-16"]
    assert len(db["events"]) == 1
    assert json.loads(db["events"][(USER, "pain-2026-11-16")][5])["answer"] == "aLittle"


def test_a_range_week_updates_in_place(db):
    week = {"id": "range_week-2026-11-16", "type": "range_week", "at": "2026-11-22T19:00:00-08:00",
            "weekStart": "2026-11-16", "daysCounted": 6, "daysInRange": 5, "swaps": 1, "comebacks": 0}
    post([week])
    post([{**week, "daysInRange": 6, "at": "2026-11-24T09:00:00-08:00"}])
    assert len(db["events"]) == 1
    assert json.loads(db["events"][(USER, "range_week-2026-11-16")][5])["daysInRange"] == 6


def test_without_a_store_it_fails_closed(monkeypatch):
    monkeypatch.delenv("DATABASE_URL", raising=False)
    assert post([pain()]).status_code == 503


def test_a_write_failure_is_an_error_not_a_quiet_success(db):
    db["fail"] = True
    assert post([pain()]).status_code == 502


@pytest.mark.parametrize("bad", [
    pain(bodyPart="knee"),                       # the "where" never leaves the phone
    {**flag(), "title": "Long run 18 km"},       # no calendar titles
    pain(ostrc=[1, 1, 0]),                       # OSTRC is four answers
    pain(answer="maybe"),
    {"id": "x-00000001", "type": "mystery", "at": "2026-11-22T18:05:00-08:00"},
    {"id": "consent-0001", "type": "consent", "at": "2026-11-22T18:05:00-08:00", "uploads": False,
     "research": False, "version": 1},           # a "no" never leaves the phone
])
def test_unknown_types_and_fields_are_refused(db, bad):
    assert post([bad]).status_code == 422
    assert db["events"] == {}


def test_backtest_answers_carry_no_date_or_distance(db):
    ok = {"id": "bt-00000001", "type": "backtest_answer", "at": "2026-11-20T10:00:00-08:00", "answer": "yes",
          "flagged": True, "jumpPercent": 35, "monthsAgo": 3}
    assert post([ok]).status_code == 200
    assert post([{**ok, "id": "bt-00000002", "day": "2026-08-17"}]).status_code == 422
    assert post([{**ok, "id": "bt-00000003", "distanceKm": 24}]).status_code == 422
    assert post([{**ok, "id": "bt-00000004", "jumpPercent": 37}]).status_code == 422   # rounded to 5


def test_a_bad_user_id_is_refused(db):
    assert post([pain()], user="jordan").status_code == 422


def test_delete_erases_every_user_table_including_events(db):
    post([pain(), flag()])
    post([pain()], user=OTHER)
    r = client.delete(f"/users/{USER}")
    assert r.status_code == 200
    assert r.json()["deleted"]["guardrail_events"] == 2
    assert {"verifications", "recommendations", "user_history", "guardrail_events", "buddy_pairs",
            "buddy_notes", "push_tokens", "buddy_redeem_failures"} <= set(db["deleted"])
    assert list(db["events"]) == [(OTHER, "pain-2026-11-16")]


def test_every_table_with_a_user_column_is_in_the_delete():
    """A new table whose DDL has a user column is erased without touching delete_user (E8)."""
    tables = {t for t, _ in store.user_tables()}
    created = {re.search(r"CREATE TABLE IF NOT EXISTS (\w+)", s).group(1) for s in store.DDL}
    with_user = {t for t in created
                 if re.search(r"\b(user_id|persona|inviter_id|friend_id)\b\s+VARCHAR",
                              next(s for s in store.DDL if f"EXISTS {t} " in s))}
    assert tables == with_user
    assert "guardrail_events" in tables


def test_misses_and_comebacks_are_stored(db):
    """The push's logging (range plan item 16)."""
    miss = {"id": "miss-0123456789abcdef", "type": "miss", "at": "2026-11-19T13:30:00-08:00",
            "activityType": "Walking", "minutes": 30}
    offered = {"id": "comeback-offered-0123456789ab", "type": "comeback", "at": "2026-11-19T13:30:00-08:00",
               "action": "offered", "activityType": "Walking", "minutes": 15, "points": 40}
    assert post([miss, offered]).status_code == 200
    assert post([{**offered, "id": "comeback-x-00000001", "action": "accepted"}]).status_code == 422
    assert len(db["events"]) == 2


# --- what becomes of each planned workout (docs/designs/evergreen-outcomes-recording.md) ---

def planned(**over):
    e = {"id": "planned-0123456789abcdef0123", "type": "planned", "at": "2026-12-16T09:05:00-08:00",
         "day": "2026-12-16", "activityType": "Running", "plannedHour": 7, "plannedMinutes": 45, "hour": 8, "minutes": 35,
         "timeBy": "learned", "lengthBy": "person", "putBack": False, "guess": "moderate", "outcome": "done",
         "didActivityType": "Running", "didMinutes": 35, "felt": "easy"}
    e.update(over)
    return {k: v for k, v in e.items() if v is not None}


def usual(**over):
    e = {"id": "usual-0123456789abcdef0123", "type": "usual", "at": "2026-12-16T09:05:00-08:00", "action": "said",
         "about": "length", "reason": "too_long", "activityType": "Running", "weekday": 3, "hour": 7}
    e.update(over)
    return {k: v for k, v in e.items() if v is not None}


MISSED = {"outcome": "missed", "didActivityType": None, "didMinutes": None, "felt": None}


def test_a_planned_workouts_outcome_updates_in_place(db):
    """A Watch can sync the workout, and a rating can come, after it was first counted as missed."""
    assert post([planned(**MISSED)]).status_code == 200
    r = post([planned()])
    assert r.json()["stored"] == ["planned-0123456789abcdef0123"]
    assert len(db["events"]) == 1
    assert post([planned(id="planned-ffffffffffffffff0123", newDay="2026-12-17", timeBy="person")]).status_code == 200
    kept = json.loads(db["events"][(USER, "planned-0123456789abcdef0123")][-1])
    assert kept["outcome"] == "done" and kept["felt"] == "easy" and kept["timeBy"] == "learned"


def test_usual_answers_given_and_taken_back_are_stored_once(db):
    said = usual()
    forgot = usual(id="usual-ffffffffffffffff0123", action="forgot", about="time", reason="too_early", activityType=None)
    assert post([said, forgot]).status_code == 200
    assert post([{**said, "weekday": 5}]).status_code == 200            # a retry never changes a stored answer
    assert len(db["events"]) == 2
    assert json.loads(db["events"][(USER, said["id"])][-1])["weekday"] == 3


@pytest.mark.parametrize("bad", [
    planned(title="Long run"),                       # no titles, places or times to the minute
    planned(place="Lake Merritt"),
    planned(start="2026-12-16T08:10:00-08:00"),
    planned(outcome="forgot"),
    planned(timeBy="agent"),
    planned(felt="7"),                               # a word, never a score
    planned(**{**MISSED, "felt": "hard"}),           # only a finished workout was felt, or had a length
    planned(**{**MISSED, "didMinutes": 20}),
    usual(about="place"),
    usual(weekday=0),
    usual(cut=25),                                   # what they picked is on the planned rows
])
def test_planned_and_usual_events_are_strict(db, bad):
    assert post([bad]).status_code == 422
    assert db["events"] == {}


def test_delete_erases_planned_workouts_and_usual_answers(db):
    post([planned(), usual()])
    assert client.delete(f"/users/{USER}").json()["deleted"]["guardrail_events"] == 2
    assert db["events"] == {}


def test_the_apps_own_events_are_accepted(db):
    """The same events OutcomesTests.swift builds, so an app build can't send what this server refuses."""
    fixture = Path(__file__).resolve().parents[2] / "contract" / "fixtures" / "outcome-events.json"
    sent = [{**e, "id": f"{e['type']}-{n:020d}"} for n, e in enumerate(json.loads(fixture.read_text())["events"])]
    assert post(sent).json()["stored"] == [e["id"] for e in sent]
    for event in sent:
        kept = json.loads(db["events"][(USER, event["id"])][-1])
        assert {k: kept[k] for k in event if k != "at"} == {k: v for k, v in event.items() if k != "at"}
