"""The demo-clip carousel on the homepage: one clip plays at a time, only while
it's on screen, and the person can always pick, pause or skip one."""
import pytest

from conftest import open_home

CLIPS = 4

STATE = """() => {
  const clips = [...document.querySelectorAll('.clip')];
  return {
    current: clips.findIndex(clip => clip.getAttribute('aria-current') === 'true'),
    playing: clips.map(clip => !clip.querySelector('video').paused),
    toggle: document.querySelector('.reel-toggle').textContent,
  };
}"""


def until(page, expression, arg=None):
    """Wait until `expression` is true in the page. It is checked on a timer, not
    on animation frames, which a starved browser may not draw."""
    page.wait_for_function(expression, arg=arg, polling=100)


def state(page):
    return page.evaluate(STATE)


def wait_for_only(page, index):
    """Clip `index` is the current one and the only one playing."""
    until(
        page,
        """index => {
          const clips = [...document.querySelectorAll('.clip')];
          return clips.every((clip, n) => clip.querySelector('video').paused === (n !== index))
            && clips[index].getAttribute('aria-current') === 'true';
        }""",
        arg=index,
    )


def wait_for_none(page):
    until(page, "() => [...document.querySelectorAll('.clip video')].every(video => video.paused)")


def skip_to_end(page, index):
    """Jump clip `index` to just before its end at normal speed, as if it had played through."""
    until(page, "index => document.querySelectorAll('.clip video')[index].duration > 0", arg=index)
    page.evaluate(
        """index => {
          const video = document.querySelectorAll('.clip video')[index];
          video.playbackRate = 1;
          video.currentTime = video.duration - 0.3;
        }""",
        index,
    )


def test_first_clip_plays_and_the_others_wait(home):
    wait_for_only(home, 0)
    assert state(home)["toggle"] == "Pause"
    assert home.locator(".reel-controls").is_visible()
    # The script takes over from the browser's own controls
    assert home.evaluate("() => [...document.querySelectorAll('.clip video')].some(video => video.controls)") is False


def test_a_wide_screen_shows_all_four_without_scrolling(home):
    boxes = [home.locator(".clip").nth(n).bounding_box() for n in range(CLIPS)]
    assert all(box["x"] >= 0 and box["x"] + box["width"] <= 1280 for box in boxes)
    assert home.evaluate("() => { const reel = document.querySelector('.reel'); return reel.scrollWidth <= reel.clientWidth; }")


def test_without_the_script_each_clip_has_the_browsers_controls(browser, site_url):
    context = browser.new_context(java_script_enabled=False)
    page = context.new_page()
    page.goto(site_url)
    assert page.locator(".clip video[controls]").count() == CLIPS
    assert page.locator(".reel-controls").is_hidden()
    context.close()


def bar_fill(page, index):
    """How far clip `index`'s playback line has filled, from 0 to 1."""
    return page.evaluate(
        """index => {
          const fill = document.querySelectorAll('.clip-bar span')[index];
          return fill.getBoundingClientRect().width / fill.parentElement.getBoundingClientRect().width;
        }""",
        index,
    )


def test_the_playback_line_fills_for_the_clip_that_played_and_clears_when_it_loses_its_turn(browser, site_url):
    # Under Reduce Motion a clip plays once and stops, so the line can be read at rest
    context = browser.new_context(reduced_motion="reduce", viewport={"width": 1280, "height": 900})
    page = open_home(context.new_page(), site_url)
    assert bar_fill(page, 0) == 0
    page.locator(".reel-toggle").click()
    wait_for_only(page, 0)
    skip_to_end(page, 0)
    until(page, "() => document.querySelectorAll('.clip video')[0].ended")
    assert bar_fill(page, 0) > 0.5
    assert bar_fill(page, 1) == 0
    page.get_by_label("Next clip").click()
    until(page, "() => document.querySelectorAll('.clip')[1].getAttribute('aria-current') === 'true'")
    assert bar_fill(page, 0) == 0
    context.close()


def test_next_and_previous_move_one_clip_and_wrap(home):
    wait_for_only(home, 0)
    home.get_by_label("Next clip").click()
    wait_for_only(home, 1)
    # The clip that stopped goes back to its start
    assert home.evaluate("() => document.querySelectorAll('.clip video')[0].currentTime") == 0
    home.get_by_label("Previous clip").click()
    wait_for_only(home, 0)
    home.get_by_label("Previous clip").click()
    wait_for_only(home, CLIPS - 1)
    home.get_by_label("Next clip").click()
    wait_for_only(home, 0)


@pytest.mark.parametrize("index", [1, 2, 3])
def test_tapping_a_phone_plays_that_clip(home, index):
    wait_for_only(home, 0)
    home.locator(".clip video").nth(index).click()
    wait_for_only(home, index)
    # It really plays: the file decodes and time moves
    until(home, "index => document.querySelectorAll('.clip video')[index].currentTime > 0.01", arg=index)


def test_pause_stops_the_clip_and_play_resumes_it(home):
    wait_for_only(home, 0)
    home.locator(".reel-toggle").click()
    wait_for_none(home)
    assert state(home)["toggle"] == "Play"
    stopped_at = home.evaluate("() => document.querySelectorAll('.clip video')[0].currentTime")
    home.wait_for_timeout(400)
    assert home.evaluate("() => document.querySelectorAll('.clip video')[0].currentTime") == stopped_at
    home.locator(".reel-toggle").click()
    wait_for_only(home, 0)
    assert state(home)["toggle"] == "Pause"


def test_tapping_the_playing_phone_pauses_it(home):
    wait_for_only(home, 0)
    home.locator(".clip video").nth(0).click()
    wait_for_none(home)
    assert state(home) == {"current": 0, "playing": [False] * CLIPS, "toggle": "Play"}


def test_arrows_keep_a_paused_carousel_paused(home):
    wait_for_only(home, 0)
    home.locator(".reel-toggle").click()
    wait_for_none(home)
    home.get_by_label("Next clip").click()
    until(home, "() => document.querySelectorAll('.clip')[1].getAttribute('aria-current') === 'true'")
    assert state(home) == {"current": 1, "playing": [False] * CLIPS, "toggle": "Play"}


def test_the_next_clip_takes_over_when_one_ends(home):
    wait_for_only(home, 0)
    skip_to_end(home, 0)
    wait_for_only(home, 1)
    # After the last clip, back to the first
    home.locator(".clip video").nth(CLIPS - 1).click()
    wait_for_only(home, CLIPS - 1)
    skip_to_end(home, CLIPS - 1)
    wait_for_only(home, 0)


def test_the_clip_stops_while_the_carousel_is_off_screen(home):
    wait_for_only(home, 0)
    home.evaluate("() => window.scrollTo(0, document.body.scrollHeight)")
    wait_for_none(home)
    # Still the person's choice to play: it picks up again when they scroll back
    assert state(home)["toggle"] == "Pause"
    home.locator(".reel").scroll_into_view_if_needed()
    wait_for_only(home, 0)


def test_reduce_motion_waits_for_play_and_stops_after_one_clip(browser, site_url):
    context = browser.new_context(reduced_motion="reduce", viewport={"width": 1280, "height": 900})
    page = open_home(context.new_page(), site_url)
    page.wait_for_timeout(800)
    assert state(page) == {"current": 0, "playing": [False] * CLIPS, "toggle": "Play"}
    page.locator(".reel-toggle").click()
    wait_for_only(page, 0)
    skip_to_end(page, 0)
    until(page, "() => document.querySelectorAll('.clip video')[0].ended")
    assert state(page) == {"current": 0, "playing": [False] * CLIPS, "toggle": "Play"}
    context.close()


def test_on_a_phone_the_row_scrolls_and_each_clip_comes_to_rest_in_view(browser, site_url):
    # Reduce Motion makes the row jump instead of glide, so its resting places can be read at once
    context = browser.new_context(reduced_motion="reduce", viewport={"width": 375, "height": 812})
    page = open_home(context.new_page(), site_url)
    assert page.evaluate("() => document.documentElement.scrollWidth <= window.innerWidth")
    assert page.evaluate("() => { const reel = document.querySelector('.reel'); return reel.scrollWidth > reel.clientWidth; }")

    def left_edge(index):
        return page.locator(".clip").nth(index).bounding_box()["x"]

    width = page.locator(".clip").nth(0).bounding_box()["width"]
    assert left_edge(0) == pytest.approx(24, abs=2)  # the first rests against the page margin
    page.get_by_label("Next clip").click()
    assert left_edge(1) == pytest.approx((375 - width) / 2, abs=2)  # the middle ones sit in the middle
    page.get_by_label("Next clip").click()
    assert left_edge(2) == pytest.approx((375 - width) / 2, abs=2)
    page.get_by_label("Next clip").click()
    assert left_edge(3) + width == pytest.approx(375 - 24, abs=2)  # the last rests against the other margin
    context.close()


def test_on_a_phone_the_arrow_glides_to_the_next_clip_and_it_stays_current(browser, site_url):
    context = browser.new_context(viewport={"width": 375, "height": 812})
    page = open_home(context.new_page(), site_url)
    wait_for_only(page, 0)
    page.locator(".reel-toggle").click()  # paused, so no clip can end and take the turn mid-test
    wait_for_none(page)
    page.get_by_label("Next clip").click()
    # The row glides until the second clip is in the middle
    until(page, """() => {
      const box = document.querySelectorAll('.clip')[1].getBoundingClientRect();
      return Math.abs(box.left + box.width / 2 - window.innerWidth / 2) < 3;
    }""")
    page.wait_for_timeout(500)  # the glide has settled; its own scrolling may not hand the turn back
    assert state(page)["current"] == 1
    context.close()


def test_a_small_scroll_that_keeps_the_clip_in_view_does_not_change_it(browser, site_url):
    # A tablet: three clips fit, so the row only scrolls a little
    context = browser.new_context(viewport={"width": 1024, "height": 900})
    page = open_home(context.new_page(), site_url)
    wait_for_only(page, 0)
    page.locator(".reel-toggle").click()  # paused, so no clip can end and take the turn mid-test
    wait_for_none(page)
    page.evaluate("() => { document.querySelector('.reel').scrollLeft = 40; }")
    page.wait_for_timeout(500)
    assert state(page)["current"] == 0
    # Scrolled to the far end, the first clip is mostly out of view, so the turn passes on
    page.evaluate("() => { const reel = document.querySelector('.reel'); reel.scrollLeft = reel.scrollWidth; }")
    until(page, "() => document.querySelectorAll('.clip')[0].getAttribute('aria-current') !== 'true'")
    assert state(page)["playing"] == [False] * CLIPS  # still paused
    context.close()


def test_on_a_phone_a_swipe_makes_the_clip_in_view_the_current_one(browser, site_url):
    context = browser.new_context(viewport={"width": 375, "height": 812})
    page = open_home(context.new_page(), site_url)
    wait_for_only(page, 0)
    # Put the third clip in the middle, as a swipe would
    page.evaluate("""() => {
      const reel = document.querySelector('.reel');
      const clip = document.querySelectorAll('.clip')[2];
      reel.scrollLeft = clip.offsetLeft - (reel.clientWidth - clip.offsetWidth) / 2;
    }""")
    wait_for_only(page, 2)
    context.close()
