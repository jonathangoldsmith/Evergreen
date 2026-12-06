# Evergreen website

The site at **https://evergreenwellness.app**: plain HTML and CSS, no build step. Tokens and type come from [DESIGN.md](../DESIGN.md).

| File | What it is |
|---|---|
| `index.html` | The homepage, with the early-access form twice (hero and closing) |
| `privacy.html` | The privacy policy for the app, the planner server and this site. The harness's `GET /privacy` redirects here, so App Store Connect can use either URL |
| `terms.html` | The terms of use |
| `styles.css`, `images/` | Shared styles and the pine buddy |
| `vercel.json` | Clean URLs (`/privacy` serves `privacy.html`) and `www` → `evergreenwellness.app` |

## The early-access form

The form posts `{email, source, website}` to the harness's `POST /waitlist` (`https://api.evergreenwellness.app`), which keeps the address in Neon's `waitlist` table; see [harness/README.md](../harness/README.md). `website` is a hidden field only bots fill. The harness accepts the post only from the origins in `WEBSITE_ORIGINS`: the site, `www`, and the local preview.

## Preview

Start `website` and `harness-sqlite` from `.claude/launch.json`. On 127.0.0.1 the form posts to the local harness on port 8000 instead.

## Deploy

Its own Vercel project, `evergreen-website` in the Disc-i team, separate from the API. `evergreenwellness.app` and `www` are attached to it; DNS is at DreamHost (A records `@` → `216.198.79.1` and `64.29.17.1`, CNAME `www` → `7d2c7dd5f0d91449.vercel-dns-017.com`). Deployment URLs (`*.vercel.app`) are behind Vercel login; the domain is public.

```sh
cd website && npx vercel deploy --prod --yes
```
