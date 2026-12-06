"""POST /waitlist: the website's early-access form."""
import pytest
from fastapi.testclient import TestClient

from api.index import app
from harness import config, store
from tests.sqlite_store import Conn

client = TestClient(app)
SITE = "https://evergreenwellness.app"


@pytest.fixture
def db(monkeypatch):
    conn = Conn()
    monkeypatch.setenv("DATABASE_URL", "postgresql://fake")
    monkeypatch.setattr(store, "_conn", lambda: conn)
    return conn


def join(email="Sam@Example.com ", **extra):
    return client.post("/waitlist", json={"email": email, **extra}, headers={"x-real-ip": "1.1.1.1"})


def emails(db):
    return db.db.execute("SELECT email, source FROM waitlist ORDER BY email").fetchall()


def test_keeps_the_address_trimmed_and_lowercased(db):
    r = join(source="join")
    assert r.status_code == 200 and r.json() == {"ok": True}
    assert emails(db) == [("sam@example.com", "join")]


def test_signing_up_twice_keeps_one_row_and_answers_the_same(db):
    assert join().json() == join("sam@example.com").json() == {"ok": True}
    assert len(emails(db)) == 1


def test_an_unknown_form_name_is_kept_as_the_hero(db):
    join(source="elsewhere")
    assert emails(db) == [("sam@example.com", "hero")]


@pytest.mark.parametrize("email", ["", "sam", "sam@", "@example.com", "sam@example", "s am@example.com",
                                   "a@b@example.com", "x" * 65 + "@example.com"])
def test_not_an_address(db, email):
    assert join(email).status_code == 422
    assert emails(db) == []


def test_the_hidden_field_answers_ok_and_keeps_nothing(db):
    assert join(website="https://spam.example").json() == {"ok": True}
    assert emails(db) == []


def test_without_a_database_it_says_so():
    assert join().status_code == 503


def test_a_failed_write_is_not_a_sign_up(db):
    db.fail = True
    assert join().status_code == 502


def test_capped_per_caller(db, monkeypatch):
    monkeypatch.setattr(config, "WAITLIST_PER_HOUR", 2)
    assert [join(f"p{i}@example.com").status_code for i in range(3)] == [200, 200, 429]


def test_the_website_may_post_from_a_browser():
    r = client.options("/waitlist", headers={"Origin": SITE, "Access-Control-Request-Method": "POST",
                                             "Access-Control-Request-Headers": "content-type"})
    assert r.status_code == 200 and r.headers["access-control-allow-origin"] == SITE
    assert "access-control-allow-credentials" not in r.headers


def test_other_sites_may_not():
    r = client.options("/waitlist", headers={"Origin": "https://evil.example",
                                             "Access-Control-Request-Method": "POST"})
    assert "access-control-allow-origin" not in r.headers
