"""Per-caller caps on /evidence and /shoes/recommend, in memory and on the SQLite store."""
import pytest
from fastapi.testclient import TestClient

from api.index import app
from harness import config, ratelimit, store
from tests.sqlite_store import Conn

EVIDENCE = {"purchaseKind": "shoes", "query": "x"}
client = TestClient(app)


def ip(addr: str) -> dict:
    return {"x-real-ip": addr}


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


def test_old_calls_age_out():
    assert ratelimit.hit("t", "who", 1, window_s=0)
    assert ratelimit.hit("t", "who", 1, window_s=0)


def test_privacy_policy_is_served_openly(monkeypatch):
    monkeypatch.setattr(config, "HARNESS_SECRET", "s")
    r = client.get("/privacy")
    assert r.status_code == 200 and "text/html" in r.headers["content-type"]
    assert "Evergreen privacy policy" in r.text and "Your data" in r.text
