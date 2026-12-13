"""Per-caller caps on the routes that spend money or minutes, in memory and on the SQLite store."""
import pytest
from fastapi.testclient import TestClient

from api.index import app
from harness import config, devices, ratelimit, store
from tests.sqlite_store import Conn

EVIDENCE = {"purchaseKind": "shoes", "query": "x"}
client = TestClient(app)


def ip(addr: str) -> dict:
    return {"x-real-ip": addr}


def bearer(token: str) -> dict:
    return {"Authorization": f"Bearer {token}"}


@pytest.fixture
def db(monkeypatch):
    conn = Conn()
    monkeypatch.setenv("DATABASE_URL", "postgresql://fake")
    monkeypatch.setattr(store, "_conn", lambda: conn)
    return conn


def test_evidence_capped_per_caller(monkeypatch):
    monkeypatch.setattr(config, "EVIDENCE_PER_HOUR", 2)
    assert [client.post("/evidence", json=EVIDENCE, headers=ip("1.1.1.1")).status_code
            for _ in range(3)] == [200, 200, 429]
    assert client.post("/evidence", json=EVIDENCE, headers=ip("2.2.2.2")).status_code == 200


def test_429_says_when_to_retry(monkeypatch):
    monkeypatch.setattr(config, "EVIDENCE_PER_HOUR", 0)
    r = client.post("/evidence", json=EVIDENCE, headers=ip("1.1.1.1"))
    assert r.status_code == 429 and r.headers["retry-after"] == "3600"


def test_shoes_capped_per_caller(monkeypatch):
    monkeypatch.setattr(config, "SHOES_PER_HOUR", 0)
    r = client.post("/shoes/recommend", json={"persona": "jordan"}, headers=ip("1.1.1.1"))
    assert r.status_code == 429


def test_bad_secret_is_refused_before_it_counts(monkeypatch):
    monkeypatch.setattr(config, "HARNESS_SECRET", "s")
    monkeypatch.setattr(config, "EVIDENCE_PER_HOUR", 1)
    for _ in range(3):
        assert client.post("/evidence", json=EVIDENCE, headers=ip("1.1.1.1")).status_code == 401
    ok = client.post("/evidence", json=EVIDENCE, headers={**ip("1.1.1.1"), "X-Harness-Secret": "s"})
    assert ok.status_code == 200


def test_forwarded_for_used_when_no_real_ip(monkeypatch):
    monkeypatch.setattr(config, "EVIDENCE_PER_HOUR", 1)
    h = {"x-forwarded-for": "3.3.3.3, 10.0.0.1"}
    assert client.post("/evidence", json=EVIDENCE, headers=h).status_code == 200
    assert client.post("/evidence", json=EVIDENCE, headers=ip("3.3.3.3")).status_code == 429


def test_database_count_shared_and_ip_hashed(db, monkeypatch):
    monkeypatch.setattr(config, "EVIDENCE_PER_HOUR", 2)
    codes = [client.post("/evidence", json=EVIDENCE, headers=ip("1.1.1.1")).status_code for _ in range(3)]
    assert codes == [200, 200, 429]
    rows = db.rows("rate_hits")
    assert len(rows) == 2 and all("1.1.1.1" not in r[1] for r in rows)
    assert not ratelimit._memory  # counted in the database, not this instance


def test_database_failure_falls_back_to_memory(db, monkeypatch):
    db.fail = True
    monkeypatch.setattr(config, "EVIDENCE_PER_HOUR", 1)
    assert client.post("/evidence", json=EVIDENCE, headers=ip("1.1.1.1")).status_code == 200
    assert client.post("/evidence", json=EVIDENCE, headers=ip("1.1.1.1")).status_code == 429


# Every route in ratelimit.ROUTES, called the way the app calls it.
CAPPED = [
    ("POST", "/workouts/recommend", {"persona": "jordan", "now": "2026-11-20T09:00:00-08:00"}, "WORKOUTS_PER_HOUR"),
    ("POST", "/shoes/prefetch", None, "PREFETCH_PER_HOUR"),
    ("POST", "/warm", None, "WARM_PER_HOUR"),
    ("POST", "/verify/start", {"persona": "jordan"}, "VERIFY_PER_HOUR"),
    ("POST", "/verify/check", {"persona": "jordan"}, "VERIFY_PER_HOUR"),
    ("POST", "/devices", {"user": "usr_0123456789abcdef"}, "DEVICES_PER_HOUR"),
    ("GET", "/audit/recent", None, "AUDIT_PER_HOUR"),
    ("GET", "/audit/some-id", None, "AUDIT_PER_HOUR"),
]


@pytest.mark.parametrize("method,path,body,setting", CAPPED)
def test_costly_route_capped_after_its_auth(monkeypatch, method, path, body, setting):
    monkeypatch.setattr(config, "HARNESS_SECRET", "s")
    monkeypatch.setattr(config, setting, 0)
    call = lambda extra: client.request(method, path, json=body, headers={**ip("1.1.1.1"), **extra})
    assert call({}).status_code == 401              # its auth answers first, so the cap never sees it
    r = call({"X-Harness-Secret": "s"})
    assert r.status_code == 429 and r.headers["retry-after"] == "3600"


def test_every_capped_path_is_a_route_and_tested():
    """A renamed route would lose its cap without the first check."""
    assert set(ratelimit.ROUTES) <= {r.path for r in app.routes}
    assert {p.replace("some-id", "{rid}") for _, p, _, _ in CAPPED} == set(ratelimit.ROUTES)


def test_capped_per_device_user_not_per_ip(monkeypatch):
    monkeypatch.setattr(config, "EVIDENCE_PER_HOUR", 1)
    a, b = devices.register("usr_000000000000000a"), devices.register("usr_000000000000000b")
    post = lambda extra: client.post("/evidence", json=EVIDENCE, headers={**ip("1.1.1.1"), **extra}).status_code
    assert [post(bearer(a)), post(bearer(a))] == [200, 429]
    assert post(bearer(b)) == 200                   # another device on the same IP has its own allowance
    assert post({}) == 200                          # and so does the IP without a token


def test_unregistered_token_counts_as_the_ip(monkeypatch):
    monkeypatch.setattr(config, "EVIDENCE_PER_HOUR", 1)
    post = lambda token: client.post("/evidence", json=EVIDENCE, headers={**ip("1.1.1.1"), **bearer(token)}).status_code
    assert [post("made-up-1"), post("made-up-2")] == [200, 429]


def test_device_user_read_from_database(db, monkeypatch):
    monkeypatch.setattr(config, "EVIDENCE_PER_HOUR", 1)
    token = devices.register("usr_000000000000000a")
    post = lambda h: client.post("/evidence", json=EVIDENCE, headers=h).status_code
    assert post({**ip("1.1.1.1"), **bearer(token)}) == 200
    assert post({**ip("2.2.2.2"), **bearer(token)}) == 429     # the allowance follows the user to a new IP
    assert post(ip("1.1.1.1")) == 200
    assert post({**ip("1.1.1.1"), **bearer("made-up")}) == 429  # not in the database: counts as the IP
    assert all("usr_" not in r[1] for r in db.rows("rate_hits"))


def test_old_calls_age_out():
    assert ratelimit.hit("t", "who", 1, window_s=0)
    assert ratelimit.hit("t", "who", 1, window_s=0)


def test_privacy_policy_url_sends_people_to_the_website(monkeypatch):
    monkeypatch.setattr(config, "HARNESS_SECRET", "s")
    r = client.get("/privacy", follow_redirects=False)
    assert r.status_code == 308 and r.headers["location"] == "https://evergreenwellness.app/privacy"
