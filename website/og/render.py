"""Render the link-preview image: og/template.html to images/og-image.png, 1200 x 630.

Run it from the repo root after a change to the template, the headline or the buddy:

    uv run --project website/tests website/og/render.py

It uses the Playwright of the website tests and the Google Chrome on this
machine. General Sans comes from Fontshare, so it needs the network.
"""
from pathlib import Path

from playwright.sync_api import sync_playwright

HERE = Path(__file__).resolve().parent
TEMPLATE = HERE / "template.html"
OUTPUT = HERE.parent / "images" / "og-image.png"

# document.fonts.check() is also true when no General Sans face exists at all,
# so look for the loaded face itself.
GENERAL_SANS_LOADED = """async () => {
  await document.fonts.ready;
  return [...document.fonts].some(face =>
    face.family.replace(/["']/g, '') === 'General Sans' && face.weight === '600' && face.status === 'loaded');
}"""


def main():
    with sync_playwright() as playwright:
        browser = playwright.chromium.launch(channel="chrome")
        page = browser.new_page(viewport={"width": 1200, "height": 630}, color_scheme="light")
        page.goto(TEMPLATE.as_uri())
        if not page.evaluate(GENERAL_SANS_LOADED):
            raise SystemExit("General Sans did not load from Fontshare. The image would use a fallback font.")
        page.screenshot(path=OUTPUT)
        browser.close()
    print(f"Wrote {OUTPUT} ({OUTPUT.stat().st_size // 1024} KB)")


if __name__ == "__main__":
    main()
