"""The daily cap on paid provider calls, the kill switch, and failing closed without a counter."""
import runpy

import httpx
import pytest
from fastapi.testclient import TestClient

from api.index import app
from harness import config, ratelimit, store
from harness.clients import sie
from harness.evidence import senso
from harness.identity import persona
from harness.web import research
from tests.sqlite_store import Conn
from tests.test_shoes import body as shoes_body

client = TestClient(app)
NOW = "2026-11-20T09:00:00-08:00"


@pytest.fixture
def db(monkeypatch):
    conn = Conn()
    monkeypatch.setenv("DATABASE_URL", "postgresql://fake")
    monkeypatch.setattr(store, "_conn", lambda: conn)
    return conn


@pytest.fixture
def calls_out(monkeypatch):
    """Records every call that would reach SIE, Senso, Nimble or Persona (and stops it).
    The recommenders swallow any error, so a test checks this list, not an exception."""
    seen = []

    def reached(*a, **k):
        seen.append(a[:1])
        raise RuntimeError("a paid call went out")
    monkeypatch.setattr(sie, "client", reached)
    monkeypatch.setattr(httpx, "post", reached)
    return seen


def blocked(call) -> str:
    with pytest.raises(ratelimit.PaidCallBlocked) as e:
        call()
    return e.value.reason


def test_daily_cap_stops_that_provider_only(monkeypatch):
    monkeypatch.setattr(config, "SIE_CALLS_PER_DAY", 2)
    ratelimit.paid_call("sie")
    ratelimit.paid_call("sie")
    assert blocked(lambda: ratelimit.paid_call("sie")) == "daily_cap_reached"
    ratelimit.paid_call("senso")


def test_cap_counted_in_the_database(db, monkeypatch):
    monkeypatch.setattr(config, "NIMBLE_CALLS_PER_DAY", 2)
    ratelimit.paid_call("nimble")
    ratelimit.paid_call("nimble")
    assert blocked(lambda: ratelimit.paid_call("nimble")) == "daily_cap_reached"
    assert [(r[0], r[2]) for r in db.rows("paid_calls")] == [("nimble", 2)]
    assert not ratelimit._paid_memory               # shared by every instance, not this one's memory


def test_yesterdays_calls_do_not_count(db, monkeypatch):
    monkeypatch.setattr(config, "SIE_CALLS_PER_DAY", 1)
    db.db.execute("INSERT INTO paid_calls (provider, day, calls) VALUES ('sie', '2026-01-01', 1)")
    ratelimit.paid_call("sie")


def test_cap_of_zero_stops_the_provider(db, monkeypatch):
    monkeypatch.setattr(config, "PERSONA_CALLS_PER_DAY", 0)
    assert blocked(lambda: ratelimit.paid_call("persona")) == "daily_cap_reached"
    assert db.rows("paid_calls") == []


def test_database_failure_fails_closed(db, calls_out):
    db.fail = True
    assert blocked(lambda: ratelimit.paid_call("sie")) == "spend_counter_unavailable"
    week = client.post("/workouts/recommend", json={"persona": "jordan", "now": NOW})
    assert week.status_code == 200 and week.json()["source"] == "rules"
    assert calls_out == []


def test_vercel_deployment_without_database_fails_closed(monkeypatch):
    monkeypatch.setenv("VERCEL_ENV", "production")
    assert blocked(lambda: ratelimit.paid_call("sie")) == "spend_counter_unavailable"


@pytest.mark.parametrize("value,off", [("1", True), ("true", True), ("on", True), ("0", False), ("false", False), ("", False)])
def test_kill_switch_setting(monkeypatch, value, off):
    monkeypatch.setenv("HARNESS_PAID_CALLS_OFF", value)
    assert runpy.run_path(config.__file__)["PAID_CALLS_OFF"] is off


def test_kill_switch_stops_every_provider_before_the_network(calls_out, monkeypatch):
    monkeypatch.setattr(config, "PAID_CALLS_OFF", True)
    monkeypatch.setattr(config, "SENSO_API_KEY", "k")
    monkeypatch.setenv("NIMBLE_API_KEY", "k")
    monkeypatch.setenv("PERSONA_API_KEY", "persona_sandbox_k")
    for call in (lambda: sie.chat_json("p", {}, "n"), lambda: sie.rerank("q", {"a": "b"}, "i"),
                 lambda: research.nimble_search("q"), persona.create_relay, lambda: persona.check("t", "s")):
        assert blocked(call) == "paid_calls_off"
    assert senso.search("shoes", "q")[1] is False      # cached passages, as on a timeout
    assert calls_out == [] and not ratelimit._paid_memory


def test_recommenders_and_evidence_answer_from_their_fallbacks(calls_out, monkeypatch):
    monkeypatch.setattr(config, "PAID_CALLS_OFF", True)
    monkeypatch.setattr(config, "SENSO_API_KEY", "k")
    week = client.post("/workouts/recommend", json={"persona": "jordan", "now": NOW})
    assert week.status_code == 200 and week.json()["source"] == "rules" and week.json()["actions"]
    shoes = client.post("/shoes/recommend", json=shoes_body())
    assert shoes.status_code == 200 and shoes.json()["source"] == "rules"
    assert shoes.json()["purchase"]["evidenceLive"] is False
    evidence = client.post("/evidence", json={"purchaseKind": "shoes", "query": "x"})
    assert evidence.status_code == 200 and evidence.json()["live"] is False and evidence.json()["evidence"]
    assert calls_out == []


def test_sie_cap_reached_plans_the_week_with_rules(calls_out, monkeypatch):
    monkeypatch.setattr(config, "SIE_CALLS_PER_DAY", 0)
    week = client.post("/workouts/recommend", json={"persona": "jordan", "now": NOW})
    assert week.status_code == 200 and week.json()["source"] == "rules"
    assert calls_out == []


@pytest.mark.parametrize("path,body", [("/warm", None), ("/shoes/prefetch", None),
                                       ("/verify/start", {"persona": "jordan"}),
                                       ("/verify/check", {"persona": "jordan"})])
def test_routes_without_a_fallback_answer_503(calls_out, monkeypatch, path, body):
    monkeypatch.setattr(config, "PAID_CALLS_OFF", True)
    monkeypatch.setenv("NIMBLE_API_KEY", "k")
    monkeypatch.setenv("PERSONA_API_KEY", "persona_sandbox_k")
    store.save_verification("jordan", {"relay_token": "rt", "relay_secret": "rs", "status": "started"})
    r = client.post(path, json=body)
    assert r.status_code == 503 and r.json()["detail"] == "paid_calls_off"
    assert calls_out == []


def test_prefetch_stops_rather_than_save_fewer_shoes(monkeypatch):
    """Nimble answers but SIE is at its cap: nothing replaces the stored candidates."""
    monkeypatch.setattr(config, "SIE_CALLS_PER_DAY", 0)
    page = {"title": "Best shoes", "url": "https://example.com/review", "description": "x" * 300}
    monkeypatch.setattr(research, "nimble_search", lambda q, *a, **k: [page])
    saved = []
    monkeypatch.setattr(store, "save_candidates", lambda snap: saved.append(snap) or "saved")
    r = client.post("/shoes/prefetch")
    assert r.status_code == 503 and r.json() == {"detail": "daily_cap_reached", "provider": "sie"}
    assert saved == []
