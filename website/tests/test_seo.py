"""Search engines and link previews: robots.txt, sitemap.xml and the tags in
each page's head. These tests read the files, so they need no browser."""
import struct
import xml.etree.ElementTree as ET
from datetime import date
from html.parser import HTMLParser
from urllib.parse import urlsplit

import pytest

from conftest import SITE

ORIGIN = "https://evergreenwellness.app"
SITEMAP = "{http://www.sitemaps.org/schemas/sitemap/0.9}"
PAGES = sorted(SITE.glob("*.html"))


class HeadTags(HTMLParser):
    """A page's <meta> tags by name or property, and its <link> tags by rel."""

    def __init__(self):
        super().__init__()
        self.meta = {}
        self.links = {}

    def handle_starttag(self, tag, attrs):
        attrs = dict(attrs)
        if tag == "meta" and (attrs.get("property") or attrs.get("name")):
            self.meta.setdefault(attrs.get("property") or attrs.get("name"), attrs.get("content"))
        elif tag == "link":
            self.links.setdefault(attrs.get("rel"), attrs.get("href"))


def head_tags(page):
    parser = HeadTags()
    parser.feed(page.read_text(encoding="utf-8"))
    return parser


def local_file(url):
    """The file in this folder that serves `url`. Vercel's cleanUrls serves /privacy from privacy.html."""
    assert url.startswith(ORIGIN + "/"), url
    path = urlsplit(url).path.strip("/")
    if not path:
        return SITE / "index.html"
    file = SITE / path
    return file if file.suffix else file.with_suffix(".html")


def png_size(path):
    data = path.read_bytes()
    assert data[:8] == b"\x89PNG\r\n\x1a\n", f"{path.name} is not a PNG"
    return struct.unpack(">II", data[16:24])


def test_robots_txt_allows_crawling_and_names_the_sitemap():
    lines = [line.strip() for line in (SITE / "robots.txt").read_text().splitlines()]
    assert "User-agent: *" in lines
    assert "Disallow: /" not in lines
    assert f"Sitemap: {ORIGIN}/sitemap.xml" in lines


def test_the_sitemap_lists_each_page_once_by_its_canonical_url():
    root = ET.parse(SITE / "sitemap.xml").getroot()
    assert root.tag == f"{SITEMAP}urlset"
    entries = [(url.findtext(f"{SITEMAP}loc"), url.findtext(f"{SITEMAP}lastmod")) for url in root.iter(f"{SITEMAP}url")]
    locs = [loc for loc, _ in entries]
    assert sorted(locs) == sorted(head_tags(page).links["canonical"] for page in PAGES)
    for loc, lastmod in entries:
        assert local_file(loc).is_file(), loc
        date.fromisoformat(lastmod)


@pytest.mark.parametrize("page", PAGES, ids=lambda page: page.name)
def test_each_page_has_a_canonical_url_and_a_link_preview(page):
    tags = head_tags(page)
    canonical = tags.links["canonical"]
    assert local_file(canonical) == page
    assert tags.meta["og:url"] == canonical
    for key in ["og:type", "og:site_name", "og:title", "og:description", "og:image:alt",
                "twitter:title", "twitter:description", "twitter:image:alt"]:
        assert tags.meta.get(key), f"no {key}"
    assert tags.meta["twitter:card"] == "summary_large_image"
    assert tags.meta["twitter:image"] == tags.meta["og:image"]

    image = local_file(tags.meta["og:image"])
    assert image.is_file(), tags.meta["og:image"]
    assert png_size(image) == (int(tags.meta["og:image:width"]), int(tags.meta["og:image:height"])) == (1200, 630)
    # WhatsApp shows no image in a preview when the file is much bigger than this
    assert image.stat().st_size < 300_000
