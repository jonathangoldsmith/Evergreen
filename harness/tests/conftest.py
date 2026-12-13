import pytest


@pytest.fixture(autouse=True)
def _no_secret(monkeypatch):
    """Tests run without the shared secret unless a test sets it."""
    from harness import config
    monkeypatch.setattr(config, "HARNESS_SECRET", "")


@pytest.fixture(autouse=True)
def _catalog_only(monkeypatch, request):
    """Tests use the fake catalog unless marked @pytest.mark.web."""
    if request.node.get_closest_marker("web") or request.node.fspath.basename == "test_store.py":
        if request.node.fspath.basename == "test_store.py":
            from harness.web import research
            monkeypatch.setattr(research, "load_snapshot", lambda persona: None)
        return
    from harness import store
    from harness.web import research
    monkeypatch.setattr(research, "load_snapshot", lambda persona: None)
    monkeypatch.setattr(store, "load_candidates", lambda persona: None)
    monkeypatch.setattr(store, "cached_candidates", lambda persona: None)


@pytest.fixture(autouse=True)
def _no_real_database(monkeypatch, request):
    """Never touch a real database in tests (test_store.py sets a fake one)."""
    if request.node.fspath.basename != "test_store.py":
        monkeypatch.delenv("DATABASE_URL", raising=False)
        monkeypatch.delenv("POSTGRES_URL", raising=False)



@pytest.fixture(autouse=True)
def _no_real_persona(monkeypatch):
    """Tests never call Persona; test_persona.py fakes it."""
    monkeypatch.delenv("PERSONA_API_KEY", raising=False)
    from harness import store
    store._verifications.clear()


@pytest.fixture(autouse=True)
def _any_device(monkeypatch, request):
    """Route tests act as the user's own device; test_devices.py checks the real tokens."""
    from harness import devices
    devices._memory.clear()
    if request.node.fspath.basename != "test_devices.py":
        monkeypatch.setattr(devices, "verify", lambda user, token: True)


@pytest.fixture(autouse=True)
def _fresh_rate_limits(monkeypatch):
    """Each test starts with no calls counted against the paid routes or the daily caps,
    the kill switch off, and not on Vercel (a local .env may set either)."""
    from harness import config, ratelimit
    ratelimit._memory.clear()
    ratelimit._paid_memory.clear()
    monkeypatch.setattr(config, "PAID_CALLS_OFF", False)
    monkeypatch.delenv("VERCEL_ENV", raising=False)
