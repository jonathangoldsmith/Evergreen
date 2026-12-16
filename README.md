# Evergreen

**A personal agent that makes sure your workout happens.**

> Google and Apple coach your workout. We make sure it happens.

Evergreen is an iPhone and Apple Watch app that protects your workout plan instead of just writing one. It builds the week from what you already do and the time you actually have, moves a workout when a meeting lands on it, offers a shorter run before a big jump, and learns when you say a workout doesn't suit you. When your training needs something (a rainy-day gym pass, new running shoes) it finds it and asks first. Every action comes with its reason and Undo.

It started at the [Personal Agents Hackathon](https://luma.com/personalagenthack) (San Francisco, November 2026). The website, with the early-access list, is [evergreenwellness.app](https://evergreenwellness.app). The app is getting ready for its first TestFlight build ([docs/testflight.md](docs/testflight.md)).

## Demo



https://github.com/user-attachments/assets/9d3cc401-fd6f-40d0-a5ab-5fae2b718493



![Evergreen recommendation system](docs/figures/recommendation-system.png)

The figure was drawn at the hackathon. Where it says SingleStore, the harness now uses Neon Postgres.

## Contents

- [Demo](#demo)
- [What it does](#what-it-does)
- [Architecture](#architecture)
- [Repository layout](#repository-layout)
- [Quick start](#quick-start)
- [Tests](#tests)
- [The harness API](#the-harness-api)
- [Sponsors and tools](#sponsors-and-tools)

## What it does

| | |
|---|---|
| **Fits your real week** | Reads Apple Health and your calendar, then plans the week around the workouts you already do, at your usual times. Someone with no pattern yet starts with two short walks a week. |
| **Defends the slot** | A meeting lands on tonight's run. The agent moves it to your next open time (or shortens it), sends a notification and says why, with Undo and "Pick another time". |
| **Keeps training in your range** | Reads the runs on the training calendars you pick (Runna, TrainingPeaks, a coach's) and checks each against your longest run of the last 30 days. Before a big jump, or when you say you're sore or tired, it offers a shorter run. With no answer from you, it goes by this morning's resting heart rate, last night's sleep and your heart rate variability. It never changes the training calendar itself. |
| **Brings you back** | If you work out twice a week or less, a missed workout gets one shorter comeback in your next free time, for double points. After a recent injury, Today offers a 4-week walk-run plan. |
| **Learns from you** | Tap a planned workout to make it shorter, keep it easy, move it or skip it. Say that's usual and the next weeks change too, until you put it back. With enough history, each workout shows how hard it will likely feel, and finished ones ask how hard they felt. |
| **Tells you where you stand** | Today's range in minutes, a weekly range report, and trends for the last 7 days and 4 weeks, all as sentences. The evening before a long or hard morning run, it says when to turn the lights out. |
| **On your wrist and Lock Screen** | The Apple Watch app, its complications and the iPhone widgets show the next run and its question (Make it / Keep, or Fresh / Tired / Sore). The first answer counts everywhere. |
| **Shares only what you choose** | Pair with a friend, who gets a note when you finish a workout. Send a coach a read-only link to the last 4 weeks of changes, which you can revoke. |
| **Shops with an audit trail** | Your shoes hit 390 miles nine days before your race. The agent researches real shoes on the web, picks one for how you train, explains why every other option lost, cites its sources, and waits for your OK. Nothing is bought without a yes: a $15 rainy-day gym pass asks first too, and cancels itself if the forecast clears. |
| **Checks age, privately** (harness) | A Persona age check (18+) that unlocks purchases. Only a yes/no claim comes back: no name, birthdate or ID. The app doesn't open Persona's flow yet. |
| **Previews the next 7 days** | The harness plans 7 days from your usual routine and memory, adjusted for training load, sleep and resting heart rate, worn shoes, a race taper and your calendar, with optional extras from expert guidance. The app shows it as a read-only preview: nothing in it is booked. |
| **Remembers you** | A memory layer turns health data into exact facts ("runs Tue 18:00 in 3 of the last 4 weeks", "load 1.14× the 4-week average") that shape every plan. |
| **Shows its work** | Every action has a reason, every recommendation has citations, and every recommendation is logged as an audit record. |

No real money moves: every checkout is a clearly labeled demo store. The three demo people's health data is synthetic. With the demo controls off, as in a release build, Evergreen plans for you from your own Apple Health.

Nothing goes to the server or to analytics until you allow uploads. **Your data** in the app deletes everything the server keeps about you. What's sent, and what never is, is in the [privacy policy](https://evergreenwellness.app/privacy).

## Architecture

```
┌──────── iPhone app (SwiftUI), Watch app, widgets: the hands ─────┐
│ Apple Health + calendar · the week's plan · the brake · memory   │
│ Today card · Why screen · checkout · its own calendar            │
│ notifications · pine buddy · Undo / Order it / Not now           │
└───────────────┬───────────────────────────────▲──────────────────┘
                │ with the install's own token: │ Purchase, AgentActions,
                │ POST /shoes/recommend         │ reasons, citations, auditId
                │ POST /workouts/recommend      │ coach links
                │ POST /users/{user}/events     │ notes to a friend (APNs)
┌───────────────▼───────────────────────────────┴──────────────────┐
│ Harness (Python, FastAPI on Vercel): the brain                   │
│  code: hard rules (fit, load cap, readiness, taper, mandate)     │
│  Superlinked SIE: rerank + small open models choose and explain  │
│  Senso: cited knowledge · Nimble: web research (prefetched)      │
│  Postgres (Neon): shoe candidates, audit log, people's data      │
│  Persona Relay: 18+ age check before any purchase                │
│  limits: per caller per hour, per provider per day, kill switch  │
└──────────────────────────────────────────────────────────────────┘
        memory-agent (JS): daily facts from health data → planner
```

The phone keeps the memory, plans the week, runs the brake (the rule that offers a shorter run) and does every write (calendar, notifications, the pretend order). The harness picks shoes, plans the 7-day preview and explains both. Each recommendation answers within a 5-second budget and falls back to a deterministic answer if a model or service is slow.

If you allow uploads, the harness keeps your latest Health history, the events the app sends, your recommendations, coach links, friend pairing and age-check claim. All of it is under an anonymous ID made on the phone. There's no account, and the only name is the display name you choose to show a friend or coach.

Rules with more than one copy (the brake, the effort guess, learned preferences) share the test cases in [`contract/fixtures/`](contract/fixtures/), so the copies can't drift apart.

## Repository layout

| Path | What's there |
|---|---|
| [`app/`](app/) | The iOS app: SwiftUI + SwiftData, iOS 18+, Swift 6, with the Apple Watch app (watchOS 11+), its complications and the iPhone widgets. [README](app/README.md) |
| [`harness/`](harness/) | The backend: shoe and workout recommenders, web research, Senso evidence, device sign-in, events, coach page, friend notes, spending limits and the Postgres audit log. [README](harness/README.md) · [app integration](harness/INTEGRATION.md) |
| [`website/`](website/) | The site at evergreenwellness.app: plain HTML and CSS, demo clips, the early-access form (posts to the harness's `/waitlist`), the privacy policy and the terms. [README](website/README.md) |
| [`memory-agent/`](memory-agent/) | The memory layer: facts from health snapshots and feedback, learned preferences, Amplitude events. Runs in iOS JavaScriptCore; Node for tests. [README](memory-agent/README.md) |
| [`contract/fixtures/`](contract/fixtures/) | Test cases shared by the app, the harness and the memory agent. |
| [`MockData/`](MockData/) | Synthetic Apple Health exports for three personas: Sam (inactive), Alex (moderate), Jordan (half-marathon training). The demo controls switch between them. |
| [`docs/designs/`](docs/designs/) | Design docs: the [hackathon plan](docs/designs/evergreen-hackathon.md), the [shopping beat](docs/designs/evergreen-shopping-beat.md), the [recommendation harness](docs/designs/evergreen-recommendation-harness.md), the [training range](docs/designs/evergreen-training-range.md), the [learning loop](docs/designs/evergreen-learning-loop.md) and [outcomes recording](docs/designs/evergreen-outcomes-recording.md). |
| [`docs/testflight.md`](docs/testflight.md) | Putting a build on TestFlight, and what testers are told. |
| [`docs/figures/`](docs/figures/) | The system figure above. |
| [`demo-video/`](demo-video/) | Screen recordings of each hackathon demo beat. |
| [`recordings/`](recordings/) | Recordings of each feature since, and the scripts for the demo and launch videos. |
| [`DESIGN.md`](DESIGN.md) | The design system: colors, type, spacing, components, wording. |
| [`TODOS.md`](TODOS.md) | What's built and what's next. |

## Quick start

### iOS app

Requires Xcode 26 and an iPhone simulator (or a phone with a development team).

```sh
open app/Evergreen.xcodeproj      # then Run
```

Demo controls are on by default in Debug builds (the floating button) and off in Release. See [app/README.md](app/README.md) for the demo beats, the Watch app and the optional Amplitude key.

### Harness

Requires [uv](https://docs.astral.sh/uv/).

```sh
cd harness
uv sync
cp .env.example .env          # add your keys (see below)
uv run pytest -q
PYTHONPATH=. uv run uvicorn api.index:app --port 8000
```

To try device sign-in, coach links and events without a database, run `uv run python scripts/local_sqlite.py --seed` instead of the last line. It uses port 8000 too and keeps nothing.

| Variable | Needed for |
|---|---|
| `SUPERLINKED_API_KEY` | Ranking, choosing and explaining (SIE Serverless) |
| `SENSO_API_KEY` | Live citations (falls back to cached passages) |
| `NIMBLE_API_KEY` | Web research: the prefetch scripts and `/shoes/prefetch` |
| `DATABASE_URL` | Postgres (Neon, set by the Vercel integration): people's data, candidate store and audit log. Without it the recommenders still work, but device sign-in, events, friends and coach links answer 503 |
| `HARNESS_SECRET` | Scripts and admin only (`X-Harness-Secret` header): `/warm`, `/shoes/prefetch`, `/audit/recent`. The app never carries it; each install signs with its own device token |
| `APNS_KEY_ID`, `APNS_TEAM_ID`, `APNS_PRIVATE_KEY`, `APNS_TOPIC` | Notes to a friend (Apple push notifications; optional) |
| `PERSONA_API_KEY` | The 18+ age check before purchases (Persona Relay; a key with `privacy_pass.write` is enough, a `persona_sandbox_` key always passes). `PURCHASE_REQUIRES_AGE_CHECK=0` turns the gate off (optional) |
| `HARNESS_PAID_CALLS_OFF` | `1` stops every paid call (optional). The hourly caps per caller (`SHOES_PER_HOUR` and the others) and the daily caps per provider (`SIE_CALLS_PER_DAY` and the others) have defaults: see [Spending limits](harness/README.md#spending-limits) |
| `WEBSITE_ORIGINS` | The comma-separated page origins allowed to post early-access sign-ups (default the website and the local preview; optional) |
| `PRIVACY_URL` | Where `GET /privacy` redirects (default `https://evergreenwellness.app/privacy`; optional) |

Deployed at `https://api.evergreenwellness.app`. Deploy with `scripts/deploy.sh` from `harness/`, in a clean copy of `main`: it uploads the folder it runs in, then checks the live server.

### Website

```sh
uv run --no-project python -m http.server 4321 --bind 127.0.0.1 --directory website
```

Then open http://127.0.0.1:4321. The early-access form posts to a local harness on port 8000. Deploy steps are in [website/README.md](website/README.md#deploy).

### Memory agent

Requires Node 20+.

```sh
cd memory-agent
node scripts/demo.mjs half_marathon
```

## Tests

| | Run |
|---|---|
| App | The command in [app/README.md](app/README.md#tests). Keep its time limits: they stop a stuck test |
| Harness | `uv run --directory harness pytest -q` |
| Website | `uv run --directory website/tests pytest -q` (needs Google Chrome) |
| Memory agent | `cd memory-agent && npm install && npm test` |

CI runs the app, harness and website tests on every pull request and on `main` ([tests.yml](.github/workflows/tests.yml)).

## The harness API

| Route | Caller | What it returns |
|---|---|---|
| `GET /health` | | Which services are configured |
| `GET /privacy` | | Redirects to the privacy policy on the website (`website/privacy.html`), so this URL works for App Store Connect too |
| `POST /waitlist` | | The website's early-access form: keeps the email once |
| `POST /devices` | | Registers an install and returns its own device token, once |
| `GET /coach`, `POST /coach/view` | | The coach's read-only page, opened with the token in the link |
| `POST /shoes/recommend` | device | Shoe condition + a `Purchase`: the pick, every option with why it lost, citations, photos, the age-check state (`identity`), `auditId` |
| `POST /workouts/recommend` | device | The next 7 days as calendar-ready actions, with reasons, how hard each will likely feel, citations, optional suggestions, `auditId` |
| `POST /evidence` | device | Cited passages for a purchase (Senso) |
| `GET /audit/{id}` | device | One audit record, for the person it's about |
| `POST /verify/start` | device | Starts a Persona age check: a `sessionToken` for the app to open Persona's flow (the relay secret stays on the server) |
| `POST /verify/check` | device | After the flow: redeems the Privacy Pass token and stores the yes/no claim |
| `GET /verify/status` | device | Whether the person is verified, and how |
| `GET`, `DELETE /users/{user}` | own device | A summary of what's kept for the person; erases all of it |
| `POST /users/{user}/events` | own device | Stores what the app reports: suggestions, choices, what became of each planned workout |
| `/users/{user}/coach-shares` | own device | Makes, lists, changes and revokes coach links |
| `/users/{user}/buddy`, `PUT /users/{user}/push-token` | own device | Pairs two friends, and where to send their notes |
| `POST /warm` | secret | Loads the SIE models and stored candidates. Run before a demo. |
| `POST /shoes/prefetch` | secret | Re-runs the web research into the database |
| `GET /audit/recent` | secret | The audit trail, everyone's |

"Device" is the install's own token (`Authorization: Bearer …`); the shared secret works on those routes too, for scripts and demo personas. "Own device" routes answer only to that person's token, never to the secret. Every route that costs money is capped per caller.

```sh
curl -s https://api.evergreenwellness.app/shoes/recommend \
  -H 'content-type: application/json' -H "X-Harness-Secret: $SECRET" \
  -d '{"persona":"jordan","now":"2026-11-20T09:00:00-08:00",
       "shoes":{"boughtOn":"2026-10-22","startMiles":267},"raceDate":"2026-11-29","mandate":[]}'
```

Full request and response shapes are in [harness/README.md](harness/README.md); how the app calls them is in [harness/INTEGRATION.md](harness/INTEGRATION.md).

## Sponsors and tools

| | Used for |
|---|---|
| **[Superlinked](https://superlinked.com)** | SIE Serverless: `Qwen3-Reranker-4B` ranks shoe shortlists; `Qwen3.8-27B-FP8` extracts shoes and workout ideas from the web, picks a shoe and writes every reason |
| **[Senso](https://senso.ai)** | Knowledge base and context search: the citations on the Why screen |
| **[Neon](https://neon.com)** | Postgres: web shoe candidates, an audit record of every recommendation, and each person's kept data, until they delete it |
| **[Amplitude](https://amplitude.com)** | Usage and workout events from the app, once the person allows uploads |
| **[Persona](https://withpersona.com)** | Relay: an 18+ age check over Privacy Pass that unlocks purchases; only the yes/no claim is stored |
| [Nimble](https://nimbleway.com) | Web search of expert reviews and training guidance |
