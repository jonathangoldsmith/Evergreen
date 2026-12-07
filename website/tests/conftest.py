"""Browser tests for the website: the real pages, served from this folder and
opened in Chrome. Nothing outside 127.0.0.1 is fetched, so the font and the
sign-up endpoint never see a test run."""
import functools
import http.server
import re
import threading
from pathlib import Path

import pytest

SITE = Path(__file__).resolve().parent.parent


class QuietHandler(http.server.SimpleHTTPRequestHandler):
    def log_message(self, *args):
        pass


@pytest.fixture(scope="session")
def site_url():
    """The website folder on a free local port."""
    handler = functools.partial(QuietHandler, directory=str(SITE))
    server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), handler)
    threading.Thread(target=server.serve_forever, daemon=True).start()
    yield f"http://127.0.0.1:{server.server_address[1]}"
    server.shutdown()


@pytest.fixture(scope="session")
def browser_context_args(browser_context_args):
    """A laptop-sized window, tall enough to hold the whole carousel."""
    return {**browser_context_args, "viewport": {"width": 1280, "height": 900}}


def open_home(page, site_url):
    """The homepage with the carousel scrolled into view.

    The clips are 8 seconds long, so on a busy machine one could end, and hand
    its turn to the next, between a test's click and its check. The tests play
    them at a sixteenth of the speed, the slowest Chrome allows; `skip_to_end`
    in the tests is how a clip ends when a test wants it to.
    """
    page.set_default_timeout(60_000)
    page.route(re.compile(r"^(?!http://127\.0\.0\.1)"), lambda route: route.abort())
    page.goto(site_url)
    page.evaluate("""() => document.querySelectorAll('.clip video').forEach(video => {
      video.defaultPlaybackRate = 0.0625;
      video.playbackRate = 0.0625;
    })""")
    page.locator(".reel").scroll_into_view_if_needed()
    return page


@pytest.fixture
def home(page, site_url):
    return open_home(page, site_url)
