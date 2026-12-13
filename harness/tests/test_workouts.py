import json
import os
from datetime import date, datetime, timedelta, timezone
from pathlib import Path

import pytest
from fastapi.testclient import TestClient

from api.index import app
from harness.clients import sie
from harness.recommend import workouts as W
from harness import data
from harness.models import MemoryFact, PhoneMemory

NOW = "2026-11-20T09:00:00-08:00"


def req(**over):
    b = {"persona": "jordan", "now": NOW, "shoes": {"boughtOn": "2026-10-22", "startMiles": 267},
         "raceDate": "2026-11-29", "newPairArrives": "2026-11-23"}
    b.update(over)
    return W.WorkoutsRequest(**b)


@pytest.fixture
def offline(monkeypatch):
    monkeypatch.setattr(sie, "chat_json", lambda *a, **k: (_ for _ in ()).throw(sie.SIEUnavailable("off")))


def by_day(plan):
    return {s["date"]: s for s in plan["sessions"]}


def test_worn_shoes_move_long_run_off_road():
    s = by_day(W.build(req()))[date(2026, 11, 22)]           # Sunday: long run in Tony's memory slot
    assert s["activityType"] in ("Elliptical", "Cycling") and any("off the road" in t for t in s["tags"])
    assert any("(memory)" in t for t in s["tags"]) and s["hour"] == 8


def test_break_in_runs_after_arrival_then_normal():
    runs = [s for s in W.build(req())["sessions"] if any("break-in" in t for t in s["tags"])]
    assert len(runs) == 2 and all(s["date"] > date(2026, 11, 23) and s["minutes"] <= 30 for s in runs)


def test_no_new_pair_means_no_break_in_and_runs_capped():
    plan = W.build(req(newPairArrives=None))
    assert not any("break-in" in t for s in plan["sessions"] for t in s["tags"])
    assert all(s["minutes"] <= W.WORN_RUN_MAX_MIN for s in plan["sessions"] if s["activityType"] == "Running")


def test_race_day_and_rest_before():
    plan = W.build(req(now="2026-11-24T09:00:00-08:00", raceDate="2026-11-29"))
    days = by_day(plan)
    assert days[date(2026, 11, 29)].get("race") and date(2026, 11, 28) not in days


def test_planned_load_within_cap():
    sig = W.build(req(raceDate=None, shoes=None))["signals"]
    assert sig["plannedLoad"] <= sig["loadCap"] * 1.05


def test_busy_time_moves_session():
    busy = [{"start": "2026-11-24T17:30:00-08:00", "end": "2026-11-24T19:00:00-08:00"}]
    s = by_day(W.build(req(busy=busy)))[date(2026, 11, 24)]
    assert s["start"].hour == 19 and any("calendar conflict" in t for t in s["tags"])


def test_readiness_eases_first_hard_session(monkeypatch):
    real = W.signals
    def tired(*a):
        sig = real(*a)
        return {**sig, "readiness": "ease off: sleep down 45 min/night"}
    monkeypatch.setattr(W, "signals", tired)
    eased = [s for s in W.build(req(raceDate=None))["sessions"] if any("ease off" in t for t in s["tags"])]
    assert len(eased) == 1


def test_route_offline_uses_templates_and_shapes_actions(offline):
    r = TestClient(app).post("/workouts/recommend", json=req().model_dump(mode="json")).json()
    assert r["source"] == "rules" and r["actions"] and r["memoryUsed"]
    a = r["actions"][0]
    assert a["kind"] == "addWorkout" and a["after"]["start"].startswith("2026-11-21") and a["reason"]
    assert len({x["id"] for x in r["actions"]}) == len(r["actions"])


def test_route_ids_stable(offline):
    c = TestClient(app)
    body = req().model_dump(mode="json")
    assert [a["id"] for a in c.post("/workouts/recommend", json=body).json()["actions"]] == \
           [a["id"] for a in c.post("/workouts/recommend", json=body).json()["actions"]]


def test_suggestions_are_optional_safe_and_capped(offline):
    r = TestClient(app).post("/workouts/recommend", json=req().model_dump(mode="json")).json()
    sug = r["suggestions"]
    assert 0 < len(sug) <= W.MAX_SUGGESTIONS and all(x["optional"] and x["source"]["url"] for x in sug)
    assert all(x["kind"] in W.SAFE_KINDS and x["minutes"] <= 30 for x in sug)
    ids = {a["id"] for a in r["actions"]}
    assert all(x["attachTo"] in ids for x in sug if x["attachTo"])


def test_no_running_addons_on_worn_shoes_without_a_new_pair(offline):
    r = TestClient(app).post("/workouts/recommend", json=req(newPairArrives=None).model_dump(mode="json")).json()
    assert not any(x["kind"] in ("strides", "shakeout", "drills") for x in r["suggestions"])


def test_taper_sessions_cite_a_web_source(offline):
    r = TestClient(app).post("/workouts/recommend", json=req().model_dump(mode="json")).json()
    taper = [a for a in r["actions"] if any("taper" in t for t in a["rules"])]
    assert taper and all(a["evidence"] and a["evidence"][0]["url"] for a in taper)


def test_phone_memory_replaces_bundled_copy(offline):
    phone = {"plannerText": "Runs on Wednesday mornings.", "facts": [
        {"text": "Fixed slot among recognised activities: running on Sun between 10:00 and 11:00, in 3 of the last 4 weeks."}]}
    c = TestClient(app)
    r = c.post("/workouts/recommend", json={**req().model_dump(mode="json"), "memory": phone}).json()
    assert r["memorySource"] == "phone"
    sun = next(a for a in r["actions"] if a["id"].startswith("wk-2026-11-22"))
    assert sun["after"]["start"].startswith("2026-11-22T10:00")            # the phone's slot, not the bundled 08:00
    assert any("Sun between 10:00" in t for t in r["memoryUsed"])
    assert c.post("/workouts/recommend", json=req().model_dump(mode="json")).json()["memorySource"] == "bundled"


# --- what the phone has learned (learning loop plan, D4): the phone's rule and this copy run the same cases ---

PREFERENCES = json.loads((Path(__file__).resolve().parents[2] / "contract" / "fixtures" / "preferences.json").read_text())


@pytest.mark.parametrize("case", PREFERENCES["cases"], ids=[c["name"] for c in PREFERENCES["cases"]])
def test_preferences_fixture(case):
    at = datetime.fromisoformat
    mem = {"plannerText": "\n".join(f"- {line}" for line in case["lines"])}
    usual = W.usual_times(mem)
    answers = W.learned_answers(mem)
    busy = [(at(b["start"]), at(b["end"])) for b in case["busy"]]
    rows = [(r["id"], r["activity"], at(r["start"]), at(r["end"])) for r in case["plan"]]
    changes = []
    for rid, activity, start, end in rows:
        said = answers.get((W.WEEKDAYS[start.weekday()], activity), {})
        if said.get("off"):
            changes.append({"id": rid, "start": start.isoformat(), "end": end.isoformat(), "skip": True})
            continue
        others = [(s, e) for other, _, s, e in rows if other != rid]
        moved = W.learned_start(start, end, usual, busy, others, at(PREFERENCES["now"]))
        new_start = moved or start
        new_end = new_start + min(end - start, timedelta(minutes=said.get("minutes", 10**6)))
        if moved or new_end != end or said.get("easy"):
            changes.append({"id": rid, "start": new_start.isoformat(), "end": new_end.isoformat(),
                            **({"easy": True} if said.get("easy") else {})})
    assert changes == case["changes"]


def test_a_length_easy_or_left_off_answer_changes_the_preview(offline):
    """Part 3 (D42 to D44, D54): the answers the phone sends change that weekday's session of that activity."""
    c = TestClient(app)
    phone = {"plannerText": "Memory facts (counts and dates only)", "facts": []}
    before = c.post("/workouts/recommend", json={**req().model_dump(mode="json"), "memory": phone}).json()["actions"]
    mins = lambda a: (datetime.fromisoformat(a["after"]["end"]) - datetime.fromisoformat(a["after"]["start"])) / timedelta(minutes=1)
    adds = [a for a in before if a["kind"] == "addWorkout" and mins(a) > 20 and a["after"]["activityType"] == "Running"]
    first, second = adds[0], adds[1]
    day = lambda a: W.WEEKDAYS[datetime.fromisoformat(a["after"]["start"]).weekday()]
    word = {v: k for k, vs in W.ACTIVITY_TYPES.items() for v in vs}
    line = lambda a, end: (f"Declined 1 {word[a['after']['activityType']]} suggested for {day(a)} 07:00 as "
                           f"{end} (recommendation rec_0000000{len(phone['facts']) + 1})")
    phone["facts"] = [{"text": line(first, "too long, cut to 20 min")}, {"text": line(second, "not today, left off")}]
    after = {a["id"]: a for a in c.post("/workouts/recommend", json={**req().model_dump(mode="json"), "memory": phone}).json()["actions"]}
    assert mins(after[first["id"]]) == 20
    # No other length: the usual one isn't always the one the person saw (the week's load can shorten it).
    assert "cut to 20 min: you said it's usually too long" in after[first["id"]]["rules"]
    assert second["id"] not in after


def test_a_usual_time_moves_the_matching_session_and_says_so(offline):
    c = TestClient(app)
    phone = {"plannerText": "Memory facts (counts and dates only)", "facts": []}
    before = c.post("/workouts/recommend", json={**req().model_dump(mode="json"), "memory": phone}).json()["actions"]
    first = next(a for a in before if a["kind"] == "addWorkout" and 6 <= datetime.fromisoformat(a["after"]["start"]).hour <= 18)
    start = datetime.fromisoformat(first["after"]["start"])
    picked = start.replace(hour=start.hour + 1, minute=30)
    phone["facts"] = [{"text": f"Declined 1 run suggested for {W.WEEKDAYS[start.weekday()]} {start:%H}:00 as too early, "
                               f"moved to {picked:%H:%M} (recommendation rec_00000001)"}]
    after = c.post("/workouts/recommend", json={**req().model_dump(mode="json"), "memory": phone}).json()["actions"]
    moved = next(a for a in after if a["id"] == first["id"])
    assert datetime.fromisoformat(moved["after"]["start"]) == picked
    assert f"moved to {picked:%H:%M}: you said {start:%H:%M} is usually too early" in moved["rules"]
    assert [a["after"] for a in after if a["id"] != first["id"]] == [a["after"] for a in before if a["id"] != first["id"]]


def test_the_audit_record_keeps_no_phone_memory(offline, monkeypatch):
    kept = {}
    monkeypatch.setattr(W.store, "log_recommendation", lambda persona, source, item, ms, doc: kept.update(doc) or "rid")
    phone = {"plannerText": "- Declined 1 run suggested for Wed 07:00 as too early, moved to 08:30 (recommendation rec_00000001)", "facts": []}
    TestClient(app).post("/workouts/recommend", json={**req().model_dump(mode="json"), "memory": phone})
    assert kept["request"] and "memory" not in kept["request"] and "history" not in kept["request"]
    assert "memoryUsed" not in kept


# --- the intensity guess (learning loop Part 2, D2, D15, D17, D20, D33): the phone's rule and this copy run the same cases ---

INTENSITY = json.loads((Path(__file__).resolve().parents[2] / "contract" / "fixtures" / "intensity.json").read_text())


@pytest.mark.parametrize("case", INTENSITY["cases"], ids=[c["name"] for c in INTENSITY["cases"]])
def test_intensity_fixture(case):
    ws = [{"activityType": w["activityType"], "start": datetime.fromisoformat(w["start"]), "durationMin": w["minutes"],
           "effort": w.get("effort"), "avgHeartRate": w.get("avgHeartRate")} for w in case["workouts"]]
    got = W.intensity(ws, case["planned"]["activityType"], case["planned"]["minutes"],
                      datetime.fromisoformat(INTENSITY["now"]), case["eased"])
    assert got == case["expect"]


def test_each_planned_session_carries_its_intensity(offline):
    r = TestClient(app).post("/workouts/recommend", json=req().model_dump(mode="json")).json()
    planned = [a for a in r["actions"] if a["kind"] == "addWorkout"]
    assert planned and all(a["intensity"] is None or a["intensity"]["word"] in ("easy", "moderate", "hard") for a in planned)
    assert any(a["intensity"] for a in planned)
    assert all(a["intensity"] is None for a in r["actions"] if a["kind"] == "note")      # race day


def test_a_break_in_run_is_marked_eased():
    eased = [s for s in W.build(req())["sessions"] if any("break-in" in t for t in s["tags"])]
    assert eased and all(s["intensity"] is None or s["intensity"]["eased"] for s in eased)


# --- golden preview weeks (D19, D21): any change to a demo week fails here; regenerate with UPDATE_GOLDEN=1 ---

GOLDEN = Path(__file__).resolve().parent / "golden" / "weeks"
DEMO_WEEKS = {"jordan": {}, "sam": {"shoes": None, "raceDate": None, "newPairArrives": None},
              "alex": {"shoes": None, "raceDate": None, "newPairArrives": None}}


def _week(plan: dict) -> list[dict]:
    return [{"date": s["date"].isoformat(), "activityType": s["activityType"], "minutes": s["minutes"],
             "start": s["start"].isoformat(), "end": s["end"].isoformat(), "tags": s["tags"], "intensity": s["intensity"]}
            for s in plan["sessions"]]


@pytest.mark.parametrize("persona", sorted(DEMO_WEEKS))
def test_demo_weeks_match_their_golden_files(persona):
    week = _week(W.build(req(persona=persona, **DEMO_WEEKS[persona])))
    path = GOLDEN / f"{persona}.json"
    if os.environ.get("UPDATE_GOLDEN") == "1":
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(json.dumps(week, indent=2) + "\n")
    assert week == json.loads(path.read_text())


@pytest.mark.parametrize("persona", sorted(DEMO_WEEKS))
def test_the_phones_copy_of_a_demo_memory_plans_the_same_week(persona):
    """D18: with uploads allowed the phone sends its memory for demo people too; holding the same facts as the
    bundled copy, the week is the same golden week."""
    bundled = data.memory(persona)
    golden = json.loads((GOLDEN / f"{persona}.json").read_text())
    phone = PhoneMemory(plannerText=bundled.get("plannerText") or "",
                        facts=[MemoryFact(text=f["text"], kind=f.get("kind")) for f in bundled["facts"]])
    assert _week(W.build(req(persona=persona, memory=phone, **DEMO_WEEKS[persona]))) == golden
    # As the app sends it (MemoryEngine.plannerMemory): the same lines, kinds left to the harness.
    as_sent = PhoneMemory(plannerText=phone.plannerText, facts=[MemoryFact(text=f.text) for f in phone.facts])
    assert _week(W.build(req(persona=persona, memory=as_sent, **DEMO_WEEKS[persona]))) == golden
