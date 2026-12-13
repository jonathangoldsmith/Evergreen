"""Per-device auth (eng review D7, task E9): one token per install, bound to its user."""
import pytest
from fastapi.testclient import TestClient

from api.index import app
from harness import config, store
from tests.sqlite_store import Conn

ALICE = "usr_aaaaaaaaaaaaaaaa"
BOB = "usr_bbbbbbbbbbbbbbbb"
client = TestClient(app)


@pytest.fixture(params=["memory", "database"])
def backend(request, monkeypatch):
    if request.param == "database":
        conn = Conn()
        monkeypatch.setenv("DATABASE_URL", "postgresql://fake")
        monkeypatch.setattr(store, "_conn", lambda: conn)
        return conn
    return None


def register(user, secret=""):
    return client.post("/devices", json={"user": user}, headers={"X-Harness-Secret": secret})


def auth(token):
    return {"Authorization": f"Bearer {token}"}


def test_a_device_reads_only_its_own_user(backend):
    alice = register(ALICE).json()["token"]
    bob = register(BOB).json()["token"]
    assert client.get(f"/users/{ALICE}", headers=auth(alice)).status_code == 200
    assert client.get(f"/users/{ALICE}", headers=auth(bob)).status_code == 401       # another user's data
    assert client.get(f"/users/{ALICE}").status_code == 401                          # no token
    assert client.get(f"/users/{ALICE}", headers=auth("made-up")).status_code == 401


def test_the_shared_secret_alone_reads_nothing(monkeypatch, backend):
    monkeypatch.setattr(config, "HARNESS_SECRET", "shared")
    register(ALICE, secret="shared")
    assert client.get(f"/users/{ALICE}", headers={"X-Harness-Secret": "shared"}).status_code == 401


def test_registering_needs_no_secret_and_is_capped_per_caller(monkeypatch, backend):
    """The app carries no secret, so a fresh install registers without one, a few per IP an hour."""
    monkeypatch.setattr(config, "HARNESS_SECRET", "shared")
    monkeypatch.setattr(config, "DEVICES_PER_HOUR", 2)
    one = {"x-real-ip": "1.1.1.1"}
    first = client.post("/devices", json={"user": ALICE}, headers=one)
    assert first.status_code == 200 and first.json()["token"]
    assert client.post("/devices", json={"user": BOB}, headers=one).status_code == 200
    r = client.post("/devices", json={"user": "usr_cccccccccccccccc"}, headers=one)
    assert r.status_code == 429 and r.headers["retry-after"] == "3600"
    assert client.post("/devices", json={"user": "usr_cccccccccccccccc"}, headers={"x-real-ip": "2.2.2.2"}).status_code == 200
    if backend:
        assert all("1.1.1.1" not in str(row) for row in backend.rows("rate_hits"))     # only the hashed IP is kept


def test_a_user_registers_once(backend):
    assert register(ALICE).status_code == 200
    r = register(ALICE)
    assert r.status_code == 409 and r.json()["detail"] == "already_registered"


def test_delete_removes_the_device(backend):
    token = register(ALICE).json()["token"]
    assert client.delete(f"/users/{ALICE}", headers=auth(token)).status_code == 200
    assert client.get(f"/users/{ALICE}", headers=auth(token)).status_code == 401
    assert register(ALICE).status_code == 200                                        # a fresh start can register again
    if backend:
        assert len(backend.rows("devices")) == 1


def test_only_a_hash_is_kept(backend):
    token = register(ALICE).json()["token"]
    if backend:
        assert token not in str(backend.rows("devices"))
    else:
        from harness import devices
        assert token not in str(devices._memory)


def test_a_malformed_user_id_is_still_refused():
    assert register("jordan").status_code == 422
    assert client.get("/users/jordan").status_code == 422


# --- the planner routes name a person too (range plan task T12) ---

@pytest.fixture
def no_sie(monkeypatch):
    from harness.clients import sie
    off = lambda *a, **k: (_ for _ in ()).throw(sie.SIEUnavailable("off"))
    monkeypatch.setattr(sie, "chat_json", off)
    monkeypatch.setattr(sie, "rerank", off)
    yield
    store._histories.clear()


def _week(user=None, history=True):
    from tests.test_people import NOW, history as hist
    body = {"persona": "me", "now": NOW.isoformat()}
    if user:
        body["user"] = user
    if user and history:
        body["history"] = hist()
    return body


def test_planning_for_a_person_needs_their_device(no_sie, backend):
    alice = register(ALICE).json()["token"]
    bob = register(BOB).json()["token"]
    assert client.post("/workouts/recommend", json=_week(ALICE), headers=auth(alice)).status_code == 200
    # Without Alice's token, nobody can plan from her kept history or overwrite it.
    assert client.post("/workouts/recommend", json=_week(ALICE, history=False)).status_code == 401
    assert client.post("/workouts/recommend", json=_week(ALICE, history=False), headers=auth(bob)).status_code == 401
    assert client.post("/workouts/recommend", json=_week(ALICE), headers=auth(bob)).status_code == 401
    assert client.post("/workouts/recommend", json=_week(ALICE, history=False), headers=auth(alice)).json()[
        "historySource"] == "stored"


def test_the_shared_secret_still_plans_for_a_demo_persona(no_sie, monkeypatch):
    monkeypatch.setattr(config, "HARNESS_SECRET", "shared")
    r = client.post("/workouts/recommend", json={"persona": "jordan", "now": "2026-11-20T09:00:00-08:00"},
                    headers={"X-Harness-Secret": "shared"})
    assert r.status_code == 200 and r.json()["historySource"] == "persona"


def test_shoes_for_a_person_need_their_device(no_sie, backend):
    alice = register(ALICE).json()["token"]
    body = {**_week(ALICE), "shoes": {"boughtOn": "2026-08-28", "startMiles": 150}, "raceDate": "2026-11-29",
            "mandate": []}
    assert client.post("/shoes/recommend", json=body).status_code == 401
    assert client.post("/shoes/recommend", json=body, headers=auth(alice)).status_code == 200


def test_an_id_sent_as_the_persona_needs_its_device_too(no_sie, monkeypatch, backend):
    """The audit record and the age check are keyed by `user` or else `persona`, so naming a
    person in `persona` counts as naming them."""
    monkeypatch.setattr(config, "HARNESS_SECRET", "shared")
    alice = register(ALICE).json()["token"]
    bob = register(BOB).json()["token"]
    week = {**_week(ALICE), "persona": ALICE, "user": None}
    shoes = {**week, "shoes": {"boughtOn": "2026-08-28", "startMiles": 150}, "raceDate": "2026-11-29", "mandate": []}
    for path, body in [("/workouts/recommend", week), ("/shoes/recommend", shoes)]:
        assert client.post(path, json=body, headers=auth(bob)).status_code == 401, path
        assert client.post(path, json=body, headers={"X-Harness-Secret": "shared"}).status_code == 401, path
        assert client.post(path, json=body, headers=auth(alice)).status_code == 200, path


# --- the app's routes take the device token, and the shared secret is for scripts and admin ---

JORDAN_WEEK = {"persona": "jordan", "now": "2026-11-20T09:00:00-08:00"}
JORDAN_SHOES = {**JORDAN_WEEK, "shoes": {"boughtOn": "2026-10-22", "startMiles": 267}, "raceDate": "2026-11-29",
                "mandate": []}
EVIDENCE = {"purchaseKind": "shoes", "query": "x"}


def test_the_app_routes_take_a_device_token_without_the_secret(no_sie, monkeypatch, backend):
    monkeypatch.setattr(config, "HARNESS_SECRET", "shared")
    alice = register(ALICE).json()["token"]
    assert client.post("/workouts/recommend", json=JORDAN_WEEK, headers=auth(alice)).status_code == 200
    assert client.post("/shoes/recommend", json=JORDAN_SHOES, headers=auth(alice)).status_code == 200
    assert client.post("/evidence", json=EVIDENCE, headers=auth(alice)).status_code == 200
    assert client.get("/verify/status", headers=auth(alice)).status_code == 200


def test_the_app_routes_refuse_a_caller_with_no_token(no_sie, monkeypatch, backend):
    monkeypatch.setattr(config, "HARNESS_SECRET", "shared")
    for path, body in [("/workouts/recommend", JORDAN_WEEK), ("/shoes/recommend", JORDAN_SHOES),
                       ("/evidence", EVIDENCE), ("/verify/start", {})]:
        assert client.post(path, json=body).status_code == 401, path
        assert client.post(path, json=body, headers=auth("made-up")).status_code == 401, path
        # A token that was sent but is unknown fails even with the secret, so the phone registers again.
        assert client.post(path, json=body, headers={**auth("made-up"), "X-Harness-Secret": "shared"}).status_code == 401
    assert client.get("/verify/status").status_code == 401
    assert client.get("/audit/some-id").status_code == 401


def test_the_shared_secret_still_works_for_old_builds_and_scripts(no_sie, monkeypatch):
    monkeypatch.setattr(config, "HARNESS_SECRET", "shared")
    secret = {"X-Harness-Secret": "shared"}
    assert client.post("/shoes/recommend", json=JORDAN_SHOES, headers=secret).status_code == 200
    assert client.post("/evidence", json=EVIDENCE, headers=secret).status_code == 200
    assert client.get("/verify/status?persona=jordan", headers=secret).status_code == 200
    assert client.get("/verify/status", headers=secret).status_code == 422             # admin names the person


@pytest.fixture
def audit_db(monkeypatch):
    conn = Conn()
    monkeypatch.setenv("DATABASE_URL", "postgresql://fake")
    monkeypatch.setattr(store, "_conn", lambda: conn)
    monkeypatch.setattr(config, "HARNESS_SECRET", "shared")
    return conn


def test_an_audit_record_is_read_only_by_its_owner_or_admin(audit_db):
    alice = register(ALICE).json()["token"]
    bob = register(BOB).json()["token"]
    mine = store.log_recommendation(ALICE, "rules", "week plan", 1, {"signals": {"sleep": "down"}})
    demo = store.log_recommendation("jordan", "rules", "week plan", 1, {})
    assert client.get(f"/audit/{mine}", headers=auth(alice)).json()["persona"] == ALICE
    # Another person's record, or a demo persona's, reads as not found.
    assert client.get(f"/audit/{mine}", headers=auth(bob)).status_code == 404
    assert client.get(f"/audit/{demo}", headers=auth(alice)).status_code == 404
    assert client.get(f"/audit/{mine}").status_code == 401
    assert client.get(f"/audit/{mine}", headers={"X-Harness-Secret": "wrong"}).status_code == 401
    assert client.get(f"/audit/{mine}", headers={"X-Harness-Secret": "shared"}).status_code == 200
    assert client.get(f"/audit/{demo}", headers={"X-Harness-Secret": "shared"}).status_code == 200


def test_recent_audit_records_are_for_admin_only(audit_db):
    alice = register(ALICE).json()["token"]
    store.log_recommendation(BOB, "rules", "week plan", 1, {})
    assert client.get("/audit/recent").status_code == 401
    assert client.get("/audit/recent", headers=auth(alice)).status_code == 401
    r = client.get("/audit/recent", headers={"X-Harness-Secret": "shared"})
    assert r.status_code == 200 and [rec["persona"] for rec in r.json()["recommendations"]] == [BOB]


def test_a_device_sees_only_its_own_age_check(monkeypatch, backend):
    monkeypatch.setattr(config, "HARNESS_SECRET", "shared")
    alice = register(ALICE).json()["token"]
    store.save_verification(BOB, {"relay_token": "t", "relay_secret": "s", "status": "passed", "claim_type": "c",
                                  "doc": {}})
    assert client.get("/verify/status", headers=auth(alice)).json()["verified"] is False
    assert client.get(f"/verify/status?persona={ALICE}", headers=auth(alice)).status_code == 200
    for other in (BOB, "jordan"):
        assert client.get(f"/verify/status?persona={other}", headers=auth(alice)).status_code == 403
        assert client.post("/verify/check", json={"persona": other}, headers=auth(alice)).status_code == 403
    assert client.get(f"/verify/status?persona={BOB}", headers={"X-Harness-Secret": "shared"}).json()["verified"] is True
