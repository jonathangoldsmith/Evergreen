# Evergreen harness

The stateless backend that recommends running shoes from the fake persona data. The app stays the agent's hands: it applies what comes back and writes the calendar. Design: [docs/designs/evergreen-recommendation-harness.md](../docs/designs/evergreen-recommendation-harness.md).

## Run

Needs [uv](https://docs.astral.sh/uv/). Keys go in `harness/.env` (git-ignored by `harness/.gitignore`): `SUPERLINKED_API_KEY` (or `SIE_API_KEY`), and optionally `SENSO_API_KEY` and `HARNESS_SECRET`.

```sh
cd harness
uv sync
PYTHONPATH=. uv run python scripts/warm.py      # loads both SIE models; also the smoke test
PYTHONPATH=. uv run python scripts/sample.py    # Jordan's demo preset, live (add --offline for the fallback)
uv run pytest -q                                # 33 tests; the live SIE test skips without a key
PYTHONPATH=. uv run uvicorn api.index:app --reload --port 8000
```

## Who may call what

Each route takes one of three kinds of caller (range plan tasks E9 and T12):

| Caller | How it signs | Where it works |
|---|---|---|
| The app | `Authorization: Bearer <device token>` | Every route the app calls, for its own user only. A user's data, their audit records and their age check answer to their own device's token. |
| Scripts and admin | `X-Harness-Secret: <HARNESS_SECRET>` | `/warm`, `/shoes/prefetch`, `/audit/recent`, any `/audit/{id}`, any persona's `/verify/...`, and the planners for demo personas. Not `/users/...`, and not a plan for a real person. |
| Anyone | nothing | `/health`, `/privacy`, `/waitlist`, `/devices`, `/coach` |

The app carries no shared secret, because anyone who has the app can read what's inside it. A fresh install calls `POST /devices` with its anonymous id, gets its own token once, and keeps it in the Keychain (`app/Evergreen/Agent/DeviceAuth.swift`). Registering is open, so it's capped per caller IP (`DEVICES_PER_HOUR`, default 10). The harness keeps only the token's hash. A token that's sent but unknown gets a 401, and the phone registers again.

App builds from before this carried `HARNESS_SECRET` and still work while it's unchanged. Rotating it (do, once the new build is out) ends only what those builds did with the secret alone: the shoe pick and the demo week fall back or fail, and everything that already used a device token goes on.

## Routes

"Device or secret" means the app's device token or the shared secret.

| Route | What it does |
|---|---|
| `GET /health` | Which keys are configured (never their values) |
| `GET /privacy` | Redirects (308) to the privacy policy on the website, `https://evergreenwellness.app/privacy` (`website/privacy.html`; `PRIVACY_URL` overrides). Open. |
| `POST /waitlist` | `{email, source, website}` → `{ok}`: the website's early-access form. Open, capped per caller IP (`WAITLIST_PER_HOUR`, default 10), callable from the pages in `WEBSITE_ORIGINS` (CORS). Keeps the email once, lowercased, in the `waitlist` table; a repeat or a filled-in `website` (a hidden field only bots fill) gets the same answer. 422 for a non-address, 503 without a database. |
| `POST /warm` | Loads the two SIE models before the demo, since cold starts can take minutes. 503 when paid calls are stopped (see [Spending limits](#spending-limits)). |
| `POST /evidence` | `{purchaseKind, query}` → `{evidence, live}`, the shape `EvidenceClient.swift` expects. Cached passages until Senso is wired. Device or secret, and capped per caller (`EVIDENCE_PER_HOUR`, default 60). |
| `POST /workouts/recommend` | The next 7 days from health data, shoe condition and memory: `{persona, now, shoes?, newPairArrives?, raceDate?, busy[]}` → `{summary, signals, actions[], memoryUsed, source, auditId}`. Device or secret. With a `user` (or an id as `persona`), only that user's device token (range plan task T12). |
| `POST /shoes/prefetch?persona=jordan` | Researches shoes on the web now (Nimble + SIE, about 30 s) and stores them in the database when configured. Secret only. 503, saving nothing, when paid calls are stopped. |
| `GET /audit/recent?persona=jordan&limit=20` | The latest recommendations from the database, everyone's. Secret only; 503 when the database is off. |
| `GET /audit/{auditId}` | One full audit record, for the device of the person it's about, or with the secret. To another device it's a 404; a demo persona's records are secret only. |
| `POST /devices` | `{user}` → `{token}`: registers an install once (eng review D7). Open, capped per caller IP (`DEVICES_PER_HOUR`, default 10); 409 for a user who already has a device. Every `/users/{user}/...` route below needs that user's token. |
| `POST`, `GET /users/{user}/coach-shares`; `PATCH`, `DELETE /users/{user}/coach-shares/{id}` | Coach links (range plan item 20): make one with `{displayName, includeFeelings}` (the token is in that answer only), list, change the tick or renew, revoke. |
| `GET /coach`, `POST /coach/view` | The coach's read-only page: the last 4 weeks of swaps and weekly counts. The link is `/coach#<token>`; the page's one script posts the token to `/coach/view` in the body, so it never sits in a URL the server logs (range plan task T3). Public, `noindex`, `no-store`; revoked, expired and unknown links read the same. |
| `GET /coach/{token}` | Links made before T3, and coaches without JavaScript: the same page, but the token is in the logged path. |
| `POST /users/{user}/events` | The phone's guardrail and push events (range plan item 9): strict typed events, each stored once; `range_week` and `planned` (what became of a planned workout, `docs/designs/evergreen-outcomes-recording.md`) update in place. An unknown type or field refuses the whole batch, so deploy a new event type here before the app that sends it. `scripts/outcomes.py` counts the planned workouts per person and week. Returns the ids stored and any buddy notes sent. 503 without the database. |
| `POST /users/{user}/buddy` | `{displayName}` → `{code, expiresAt}`: an 8-character invite, good once for 48 hours (range plan item 22). |
| `POST /users/{user}/buddy/redeem` | `{code}` pairs the friend; refusals say why (`own_code`, `used`, `expired`, `already_paired`, `unknown_code`, `too_many_tries`). |
| `GET`, `PATCH`, `DELETE /users/{user}/buddy` | The pair's status and the friend's last notes (never another person's id); rename the inviter's display name; unpair. |
| `PUT /users/{user}/push-token` | `{token, environment}` (production or sandbox), for buddy notes only. |
| `POST /shoes/recommend` | `{persona, now, shoes:{boughtOn,startMiles}, raceDate, mandate}` → `{condition, profile, purchase?, live, source}`. `purchase` uses the Swift `Purchase` shape. Device or secret; with a `user`, only that user's device token. |

```sh
curl -s localhost:8000/shoes/recommend -H 'content-type: application/json' -d '{
  "persona":"jordan","now":"2026-11-20T09:00:00-08:00",
  "shoes":{"boughtOn":"2026-10-22","startMiles":267},"raceDate":"2026-11-29",
  "mandate":[{"id":"ask-first","text":"Ask me before buying anything else.","category":"any","maxAutoCents":0}]}'
```

## How it decides

**Where the shoes come from:** web research, not a fixed list. `scripts/prefetch_web.py jordan` searches expert review sites with **Nimble** (2 queries, about 12 pages), and **SIE Qwen3.8** extracts each recommended model (price, toe box, plate, cushion, drop, a quote and the URL). The result is saved to `harness/data/web_candidates/jordan.json`, committed and deployed. At request time the harness reads the database if `DATABASE_URL` is set, else that snapshot, else the fake catalog. `candidatesFrom` in the response says which. Delivery is simulated (Demo store, ships in 3 days), because reviews carry no arrival dates. `scripts/add_images.py jordan` then finds a product photo per shoe (Nimble finds pages about it; the page's `og:image` is used if it names the model or comes from a product page, isn't a generic banner, and actually serves an image). The response carries `imageUrl` on the purchase and on every option.

To connect the app, see [INTEGRATION.md](INTEGRATION.md).


1. Load the persona's workouts, shifted so the history ends the day before `now` (as the app does).
2. Compute wear from the real `distanceKm` of runs since `boughtOn`, plus `startMiles`: ≥85% of a 650 km life means replace. No purchase if the pair is fresh or the race is more than 14 days away.
3. Hard filters in code: fit notes (toe box must be confirmed wide, no carbon plate, surface), real cushioning and no zero-drop for long runs of 15 km or more, and arrival at least 3 days before the race.
4. **Superlinked SIE:** `Qwen/Qwen3-Reranker-4B` scores the shortlist against the runner's profile, and the top 4 go to `Qwen/Qwen3.8-27B-FP8`, which picks one and writes why each other shoe lost, constrained to a JSON schema.
5. Guardrails: the pick must be on the shortlist, and every other shoe needs a short reason. Otherwise, or on any SIE error or timeout, a deterministic pick: high cushion for long runs ≥15 km, then cheapest. `source` says which path answered.
6. Audit: with `DATABASE_URL` set, every recommendation (inputs, shortlist, rejections, pick, citations, timing) is written to a `recommendations` table, and the response carries its `auditId`.
7. Mandate: over the `any` line's `maxAutoCents` means `awaitingApproval`. Approval, cancellation, action ids and break-in runs stay in Swift.

The whole route has a 5 s budget. Measured on Jordan with web candidates: about 3.5–4 s live and about 0.3 s on the fallback.

## Workout recommendations

`POST /workouts/recommend` plans the next 7 days. Code decides the sessions; the model only explains them.

- **Usual week:** per weekday, the activity, minutes and start hour Jordan actually did in the last 4 weeks. **Memory** supplies the fixed slots: the phone's memory when the request carries `memory` (`memorySource: "phone"`), else the bundled copy built by Tony's memory agent (`"bundled"`). Its fixed slots (e.g. "running on Tue between 18:00 and 19:00") set the start time. The history is shifted by whole weeks here so weekdays match the memory.
- **Health data:** training load (effort × minutes; a missing effort comes from average heart rate on the phone's Apple-style scale: 3 under 135 bpm, 4 to 149, 5 to 159, 7 from 160, and 5 with no heart rate) for the last 7 days vs. the 4-week weekly average. The week must stay ≤ min(110% of the larger of the two, 1.3 × the average). Sleep down 30+ min/night or resting HR up 3+ bpm → the first hard session becomes easy.
- **Shoes:** worn out (≥85%) and no new pair yet → runs longer than 45 min move to the bike or elliptical. After `newPairArrives`, the first two runs are 30-minute break-in runs.
- **Race:** taper in the last 10 days (long run 60%, other runs 80%), rest the day before, and race day as a note.
- **Calendar:** sessions overlapping `busy` move to right after the event.
- **Web suggestions (optional):** `scripts/prefetch_ideas.py` has Nimble search expert guidance (taper, race-week drills, cross-training on worn shoes, breaking in new shoes) and Qwen extracts small session ideas with their source into `harness/data/workout_ideas/running.json`. The recommender offers at most 2 as `suggestions` (never booked): only low-risk kinds (strides, shakeout, mobility, drills, walk), matching the week's phase, within the load headroom, no extra running on worn shoes before the new pair, and running add-ons attached to a planned run (`attachTo`).
- **Intensity:** each action's `intensity` guesses how hard the session will feel: `{effort, word, basedOn, eased}`, the median effort of the same activity in the 60 days before `now` (those within 25% of the planned minutes when there are 3 or more), named easy (3 or under), moderate or hard (7 or over). `eased` marks a session the plan keeps easy or a break-in run. It is `null` with fewer than 3 such sessions and on race day. The phone's `Model/Intensity.swift` is the same rule; `contract/fixtures/intensity.json` runs against both.
- **Citations:** each session's `evidence` cites a web source behind its rule (taper, worn shoes, break-in) when one was found.
- **Reasons:** SIE Qwen3.8 writes one sentence per session, all calls in parallel (about 1.5 s). A template is the fallback. Every plan is logged to the database.

Actions use the app's `AgentAction` shape (`addWorkout` with an `after` slot; ids are stable as `wk-<date>-<activity>`), so the app can put them on the calendar. Memory facts are rebuilt with `node harness/scripts/build_memory.mjs` (from the repo root).

## Real people (Apple Health history, per device)

Both recommenders also plan for a real person, not just the demo personas. The phone sends `user` (its anonymous device id, `usr_` + 16 hex, an HMAC under a per-install secret: no name, email or account) and `history` (its Apple Health workouts with type, times, average heart rate, distance, indoors, and the effort with who gave it, `ratedBy`: `person` or `apple`, plus per day minutes asleep and resting heart rate). `persona` is `"me"`.

- **Which history** (`harness/people.py`): the history sent with the request, else the one last kept for that `user`, else the persona's files. The response's `historySource` says which: `phone`, `stored` or `persona`. A person with no history at all gets a 404.
- **Kept per user:** with a `user`, the latest history is stored in the database (`user_history`; memory when it's off), so later calls can plan without resending it. Recommendations and the age check are keyed by `user` too. Audit records leave the history out.
- **Shoes for a real person:** wear comes from their own run distances; candidates fall back to the default pool of reviewed road shoes (`DEFAULT_RESEARCH`), and there are no fit notes until they give some.

| Route | What it does |
|---|---|
| `GET /users/{user}` | What's kept for the id: whether a history is stored, when, how many workouts and days, recommendation count, age check |
| `DELETE /users/{user}` | Erases the history, recommendation records and age check for the id. The app's "Your data" screen calls it. |

## Age check (Persona Relay)

Purchases unlock once the person passes a Persona age check (18+). Only a yes/no claim comes back: no name, birthdate or ID. On when `PERSONA_API_KEY` is set (a key with `privacy_pass.write` is enough, no inquiry template).

| Route | What it does |
|---|---|
| `POST /verify/start` `{persona?}` | Creates a Relay for `age_over18_verified`; returns `sessionToken` for the app to open Persona's flow. The relay secret stays on the server. |
| `POST /verify/check` `{persona?}` | After the flow: gets a challenge, blinds a token, has Persona sign it (Privacy Pass, API key), unblinds and checks it locally, redeems it on the relay, and stores the claim (`passed`/`failed`, method). Redeems once. |
| `GET /verify/status` | `{required, verified, state, claimType, method, verifiedAt, sandbox}` |

With a device token these are about that device's own person: leave `persona` out (another one is a 403). With the secret, `persona` says whose check, a demo persona or an id.

`/shoes/recommend` returns `identity` and keeps every purchase `awaitingApproval` (with "Verify you're over 18 with Persona…" in `noticed`) until the person is verified; the audit record includes it. Verification state is stored in the database (`verifications` table; memory fallback). Blind RSA follows RFC 9474 (SHA-384 PSS, salt 48); Persona's token input hashes the nonce, MAC and key id as text, checked against Persona's published test vector in `tests/test_persona.py`. In sandbox, claims pass even if the flow wasn't completed.

## Spending limits

Three limits, all in `harness/ratelimit.py`. A setting is an environment variable; on Vercel, a changed variable only reaches the next deployment, so redeploy after setting one.

**Per caller, per hour.** On the routes a device signs in to, a caller is the device's user, else the IP (a call with the secret). On open and secret-only routes it's always the IP: anyone can register, so a new token there would be a new allowance. Either is hashed first. A call its auth refuses doesn't count. Past the limit the route answers 429 with `Retry-After`. If the database fails, each instance counts in its own memory.

| Setting | Default | Routes |
|---|---|---|
| `EVIDENCE_PER_HOUR` | 60 | `/evidence` |
| `SHOES_PER_HOUR` | 60 | `/shoes/recommend` (2 SIE calls, up to 2 Senso) |
| `WORKOUTS_PER_HOUR` | 20 | `/workouts/recommend` (up to 7 SIE calls) |
| `PREFETCH_PER_HOUR` | 2 | `/shoes/prefetch` (Nimble plus about 12 SIE calls, about 30 s) |
| `WARM_PER_HOUR` | 4 | `/warm` (2 SIE calls, up to minutes) |
| `VERIFY_PER_HOUR` | 10 | `/verify/start` and `/verify/check` together |
| `DEVICES_PER_HOUR` | 10 | `/devices`, by IP |
| `AUDIT_PER_HOUR` | 60 | `/audit/recent` and `/audit/{auditId}` together |
| `WAITLIST_PER_HOUR` | 10 | `/waitlist`, by IP |

A new route that costs money gets `Depends(ratelimit.limit(...))` after its auth, with `ratelimit.device` only if that auth takes a device token.

**Per provider, per UTC day, for everyone together.** Each provider client counts a call in the `paid_calls` table before making it. 0 stops that provider.

| Setting | Default | One call is |
|---|---|---|
| `SIE_CALLS_PER_DAY` | 2000 | one rerank or one chat |
| `NIMBLE_CALLS_PER_DAY` | 200 | one search |
| `SENSO_CALLS_PER_DAY` | 500 | one search |
| `PERSONA_CALLS_PER_DAY` | 50 | one relay made, or one claim checked |

**The kill switch.** `HARNESS_PAID_CALLS_OFF=1` stops all four providers. To stop them without a deployment, until midnight UTC, fill today's counts in Neon's SQL editor:

```sql
INSERT INTO paid_calls (provider, day, calls)
SELECT p, to_char(now() AT TIME ZONE 'utc', 'YYYY-MM-DD'), 1000000000
FROM unnest(ARRAY['sie', 'nimble', 'senso', 'persona']) AS p
ON CONFLICT (provider, day) DO UPDATE SET calls = excluded.calls;
```

**When a provider is stopped**, `/workouts/recommend` and `/shoes/recommend` answer from their rules (`source: "rules"`) and `/evidence` from its cached passages (`live: false`), as they do on a timeout. `/warm`, `/shoes/prefetch` and `/verify/*` have nothing to fall back on: 503 with `detail` set to `paid_calls_off`, `daily_cap_reached` or `spend_counter_unavailable`.

**The daily cap fails closed.** If the database can't count, or a Vercel deployment has none, no paid call goes out until it's back, which is better than a bill nobody is counting. Signing in reads the database too, so in an outage the app's calls fail there first and the app uses its own built-in answers. Off Vercel with no `DATABASE_URL`, the count is in memory, so the scripts still work.

See today's counts with `SELECT * FROM paid_calls ORDER BY day DESC`.

## Database (Neon Postgres)

Postgres on Neon's free plan, added to the Vercel project from the Marketplace (Storage → Neon), which sets `DATABASE_URL` in every environment. Off until `DATABASE_URL` (or `POSTGRES_URL`) is set: recommendations work the same without it; guardrail events, buddies, coach links and device tokens answer 503, and production's `/health` fails.

- Tables and indexes are created on first connect (`store.DDL`, `store.INDEXES`). Upserts are `INSERT … ON CONFLICT` from `store.upsert`, which the tests' SQLite runs unchanged.
- Locally: `cd harness && vercel env pull .env` (git-ignored), then `PYTHONPATH=. uv run python scripts/db_check.py jordan`. It loads the web snapshot into `shoe_candidates`, writes and reads one audit record, and lists recent ones. It never prints the URL.
- Neon's free plan pauses an idle database after 5 minutes; the first query after that waits for it to wake (under a second). It holds 1 GB and 100 compute-hours a month.

What gets stored:
- `shoe_candidates`: one row per shoe from the web research (`scripts/prefetch_web.py` or `POST /shoes/prefetch` writes it). Recommendations use it from memory only (loaded by `/warm` or in the background after the first request, cached 5 minutes), so the database is never on the request path; until then they use the snapshot.
- `recommendations`: one row per pick, holding the request, wear, profile, where the candidates came from, the shortlist, every rejection and its reason, the final `Purchase` with citations, the source (`sie` or `rules`) and latency. The write waits at most 0.4 s, so a slow database never delays the answer. If it finishes, the response carries `auditId`.

Try it for the demo: `curl -s "$URL/audit/recent?persona=jordan&limit=1" -H "X-Harness-Secret: $SECRET"`.

## Try it locally with the simulator

`uv run python scripts/local_sqlite.py --seed` runs the harness on port 8000 with an in-memory SQLite store (nothing persists), and gives each device that registers a sample week, so a coach link has something to show. Point the simulator at it:

```
xcrun simctl spawn booted defaults write com.evergreentraining.app recommend_url http://127.0.0.1:8000
```

and `defaults delete com.evergreentraining.app recommend_url` to go back to the deployed harness.

## Deploy (Vercel)

Live at **https://api.evergreenwellness.app** (Vercel project `evergreen-harness` in the Disc-i team, Hobby plan; the domain's `api` CNAME at DreamHost points to Vercel).

- Entry point: `main.py` exposes the FastAPI `app`; `vercel.json` sets `"framework": "fastapi"` so a new project serves it (without it the project defaults to "Other" and every path is 404). A rewrite to `api/index.py` dropped the request path.
- Dependencies come from `requirements.txt`. `.vercelignore` keeps `.env`, tests and scripts out of the upload.
- Environment variables (production): `SUPERLINKED_API_KEY`, `SENSO_API_KEY`, `NIMBLE_API_KEY`, `HARNESS_SECRET`. For guardrail events, the buddy, coach links and devices: `DATABASE_URL` from the Neon integration (they refuse with 503 without it). For buddy notes: `APNS_KEY_ID`, `APNS_TEAM_ID`, `APNS_PRIVATE_KEY` (the .p8 file's contents) and `APNS_TOPIC` (`com.evergreentraining.app`); without them notes stay pending and drop after 24 hours.
- `HARNESS_SECRET` is on, for scripts and admin only ("Who may call what" above). Never put it in the app. To rotate it, change it in Vercel and in `harness/.env`, then redeploy.
- The routes that cost money are capped per caller and per day, with a kill switch: see [Spending limits](#spending-limits). The hourly count is shared through the `rate_hits` table, which keeps only hashed callers (a device's user, or an IP) for an hour.
- `/waitlist` allows 10 sign-ups per caller IP per hour (`WAITLIST_PER_HOUR`) through the same table. To read the list: `SELECT email, created_at, source FROM waitlist ORDER BY created_at` in Neon's SQL editor; to remove someone who asks, `DELETE FROM waitlist WHERE email = '...'`.
- Redeploy: `cd harness && scripts/deploy.sh`. It deploys to production, then runs the deploy check, `scripts/smoke.py` (range plan task T1): `/health` must show the store on (production answers 503 without it), and a throwaway id's coach share must round-trip through the database before it's erased. A failing check exits 1. Before the demo: `POST /warm` with the header.
