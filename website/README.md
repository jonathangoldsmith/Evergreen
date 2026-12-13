# Evergreen website

The site at **https://evergreenwellness.app**: plain HTML and CSS, no build step. Tokens and type come from [DESIGN.md](../DESIGN.md).

| File | What it is |
|---|---|
| `index.html` | The homepage, with the early-access form twice (hero and closing) |
| `privacy.html` | The privacy policy for the app, the planner server and this site. The harness's `GET /privacy` redirects here, so App Store Connect can use either URL |
| `terms.html` | The terms of use |
| `styles.css`, `images/` | Shared styles and the pine buddy |
| `clips/` | The four demo clips on the homepage, each with a poster image |
| `robots.txt`, `sitemap.xml` | For search engines. The sitemap lists each page at its canonical URL. Change a page's `lastmod` when its words change |
| `images/og-image.png`, `og/` | The link-preview image (1200 × 630), and the page and script that make it (not deployed) |
| `tests/` | Browser tests for the carousel, and checks of the sitemap and the link-preview tags (not deployed) |
| `vercel.json` | Clean URLs (`/privacy` serves `privacy.html`), `www` → `evergreenwellness.app`, and the content types of `robots.txt` and `sitemap.xml` |

## The early-access form

The form posts `{email, source, website}` to the harness's `POST /waitlist` (`https://api.evergreenwellness.app`), which keeps the address in Neon's `waitlist` table; see [harness/README.md](../harness/README.md). `website` is a hidden field only bots fill. The harness accepts the post only from the origins in `WEBSITE_ORIGINS`: the site, `www`, and the local preview.

## Demo clips

The carousel under the hero plays four 8-second recordings of the app (`clips/*.mp4`, 660 × 1434, no sound). Only the current clip plays, and only while the carousel is on screen; with Reduce Motion nothing plays until someone presses Play. The script is at the bottom of `index.html`.

| Clip | Demo beat | Then |
|---|---|---|
| `move` | A meeting moves a workout | wait for the notification |
| `swap` | A rough night before a long run | tap Make it 80 min |
| `nudge` | A missed walk books a comeback | Pick another time → 7:30 PM |
| `asks` | Shoes near 400 miles | tap Not now |

To record one again:

1. Build the Evergreen scheme for an iPhone Pro Max simulator and launch it. With uploads off ("Keep it on my phone") the shoe pick is the stand-in's "Pacer 9", so no real brand is on screen.
2. Set a clean status bar:
   ```sh
   xcrun simctl status_bar booted override --time "9:41" --batteryState discharging --batteryLevel 100 --wifiBars 3 --cellularMode active --cellularBars 4
   ```
3. For `swap`, run the beat once, then rename its "Runna (demo)" calendar in the Calendar app (the clips use "Run club").
4. Open the demo sheet, then hide the demo button behind it. The app's settings are in its own container, so write there:
   ```sh
   xcrun simctl spawn booted defaults write "$(xcrun simctl get_app_container booted com.evergreentraining.app data)/Library/Preferences/com.evergreentraining.app" demo_controls -bool NO
   ```
5. Start `xcrun simctl io booted recordVideo --codec=h264 clip.mov`, tap the beat, and stop with Ctrl-C.
6. Cut and encode it, then make the poster. `fps` comes first because the simulator writes no frames while the screen is still, so a plain `-ss` skips ahead:
   ```sh
   ffmpeg -i clip.mov -an -vf "fps=30,trim=start=<seconds>:duration=8,setpts=PTS-STARTPTS,scale=660:1434:flags=lanczos" -c:v libx264 -crf 25 -preset slow -pix_fmt yuv420p -movflags +faststart clips/<name>.mp4
   ffmpeg -i clips/<name>.mp4 -frames:v 1 -vf "scale=500:-2" -q:v 5 clips/<name>.jpg
   ```

From Sunday 6 PM to Tuesday night Today shows the weekly pain check-in. The current clips were recorded on a Monday with it answered, so each has a "Thanks. See you next week." line; record Wednesday to Saturday to avoid it.

## Link previews and search

Each page's head has a canonical URL, Open Graph tags and a Twitter card. All of them use `images/og-image.png`. To make the image again after a change to the hero or the buddy, edit `og/template.html`, then run this from the repo root:

```sh
uv run --project website/tests website/og/render.py
```

The script uses the Playwright of the tests and Google Chrome. It needs the network for General Sans.

## Tests

`tests/` holds browser tests (pytest and Playwright) for the homepage carousel: which clip plays, the arrows, Pause, the end of a clip, off screen, Reduce Motion, phone width, and the page without JavaScript. `test_seo.py` reads `robots.txt`, `sitemap.xml` and each page's head, with no browser. The carousel tests serve this folder on a free local port and drive the Google Chrome installed on the machine, because Playwright's own Chromium can't play the H.264 clips. Nothing outside 127.0.0.1 is fetched.

```sh
uv run --directory website/tests pytest -q
```

CI runs them on every pull request (the Website job in `.github/workflows/tests.yml`). `tests` is in `.vercelignore`, so they aren't uploaded with the site.

## Preview

Start `website` and `harness-sqlite` from `.claude/launch.json`. On 127.0.0.1 the form posts to the local harness on port 8000 instead.

## Deploy

Its own Vercel project, `evergreen-website` in the Disc-i team, separate from the API. `evergreenwellness.app` and `www` are attached to it; DNS is at DreamHost (A records `@` → `216.198.79.1` and `64.29.17.1`, CNAME `www` → `7d2c7dd5f0d91449.vercel-dns-017.com`). Deployment URLs (`*.vercel.app`) are behind Vercel login; the domain is public.

```sh
cd website && npx vercel deploy --prod --yes
```
