# Recording what becomes of each planned workout

Status: approved and built 2026-12-14, with the recommended answers to O1 to O3. Not released; see "Order of release".
Part of: step 2 of the learning loop, the outcomes report (`evergreen-learning-loop.md`, "NOT in scope").
Branch: `outcomes-recording`, from `main` `3518e81`.

## Goal

The learning loop changes people's plans. Nobody can tell yet whether the changes help. This plan records the facts a later report needs, before the first runners install the app, because anything that isn't recorded then can't be recovered. The report itself comes later, once there is data.

## The questions the report must answer

| # | Question | What it needs |
| --- | --- | --- |
| Q1 | After "usually too long" (or too early, too late, too hard), do people do that workout more often? | Every planned workout with its outcome, changed or not |
| Q2 | Do people keep a learned change? | Put back, changed again by hand, or the answer taken back |
| Q3 | Does a workout kept easy feel easier, and is the guess right? | The guess, and the person's own rating |
| Q4 | Do workouts moved around the calendar get done? | Who made each change, and the outcome |

## What exists today (checked 2026-12-14)

- **The server never sees the plan.** A real person's week is made on the phone from their Apple Health history (`HistoryPlan.swift`).
- **Misses are mostly not sent.** A `miss` goes up only when a comeback is booked (`AppModel+Push.swift`, `notePush`), which happens only for newcomers and people at 2 workouts a week or fewer (`StandInAgent.swift`, `pushPerWeek`). It carries no planned day or time.
- **Finished workouts are sent only for a paired buddy's inviter** (`AppModel+Buddy.swift`, `shareFinishedWorkouts`).
- **Skips, "usually" answers and learned changes are not sent to the server.** Skips and answers go to Amplitude, under separate IDs.
- **Ratings reach the server only with the training history,** when someone opens Next 7 days, and only the latest copy is kept (`store.py`, `save_history`).
- **The phone forgets yesterday's plan.** The week is recomputed from today's date and the latest history, so a past day's plan can't be rebuilt. Days when nobody opens the app are the likeliest misses, and they leave no trace.
- **The day can be wrong (a bug).** `storyDay` changes only in `AppModel.init`. If iOS keeps the app in memory past midnight, Today and the week still start on yesterday.
- **A failed Health read looks like no workouts (a likely bug).** `HealthReader.workouts` returns an empty list when its query fails, and `refreshHealth` saves that over the stored history. iOS encrypts Health data while the phone is locked, and a Watch workout can wake the app then. Read from the code; it can't be reproduced in the simulator. The saved history file is encrypted then too, so an app that iOS starts on a locked phone began with no history at all: it would plan the two-walk starter week, could put that on the calendar, and dropped a Lock Screen or Watch "Not today", whose workout isn't in that week.
- **A late first open drops the morning.** The phone leaves out a workout that began before the day's first open (`planMadeAt`), so a 7 AM run is never shown as missed, or as done, to someone who first opens the app at noon.

## Decisions

The founder approved all three recommended answers on 2026-12-14 ("lets do all of it").

| # | Decision | Recommended | Alternative |
| --- | --- | --- | --- |
| O1 | How much to record | One row for every planned workout, with its outcome, plus each "usually" answer | Only skips and answers: about half the work, but it can't answer Q1 or Q4, because there is nothing to compare with |
| O2 | Whether a row carries how hard it felt | Yes, only the person's own easy, moderate or hard | No: Q3 then relies on the history copy, which is kept only if they open Next 7 days |
| O3 | Whether researchers may use these rows | No, even with the research switch on. It can be widened later with new consent, but not narrowed after the fact | Yes, under the current switch |

## Changes

### 1. Get the day and the history right first

The new-day branch in `AppModel.init` becomes a method, `startNewDayIfNeeded()`. It also runs when the app becomes active, and at the start of `tick()` for a real person. A demo person's story still restarts only on launch or on becoming active, never in the middle of a demo.

A failed workout read keeps the last history instead of replacing it. A refused permission still reads as empty, because HealthKit reports no error for it.

When the saved history can't be opened, a real person's plan waits (`waitsForHealth`): no tick, calendar, reminders or Watch update. A "Not today" said meanwhile is kept with its time and done once the history opens, even after the workout would have started (`rememberSkip`, `applyWaitingSkips`). The history file keeps its full protection; loosening it would have been simpler, but it holds sleep and heart data.

### 2. The phone keeps each planned workout until its outcome is known

A new SwiftData model, `PlannedWorkout` (schema V5, lightweight migration), with one row per plan item id. New file `Model/AppModel+Outcomes.swift`, called at the end of each `tick()`.

```
 each tick (real person, uploads allowed)
   │
   ├─ workout hasn't started ──► write or update its row from the plan as it stands
   │                             (the next 7 days, so days without opening the app count)
   │     └─ no longer in the plan ──► delete the row
   │
   └─ window ended + 30 min, and
      Health read since then ───► work out the outcome ──► send if it changed
         └─ 3 days after it ended, and sent ──► delete the row
```

- **A row is kept once its workout has started,** even if the plan then drops it. That covers the late first open.
- **What the plan said and what it became:** `basePlan` gives the first time and length, `plan` and `skippedItems` the last.
- **Who changed it:** from the action's id. `learned-` is learned, `user-` is the person, `defend-` is the calendar rule. The last action in effect wins. A learned action that was undone sets `putBack`.
- **Outcome:**
  - `skipped`, when a skip is in effect. "Left off" counts here too, marked as learned.
  - `done`, when a workout finishes it under the rule Today already uses. That rule moves out of `StandInAgent.tick` into one shared function that both use.
  - `missed`, when nothing did.
  - `unknown`, when the phone has never read a workout from Apple Health. A refused permission looks the same as no workouts, so it must not count as a miss.
- **Late news:** an outcome can change for 3 days, because a Watch can sync late and a rating can come the next day. A row that was never sent is always closed and sent once, however old it is.
- **Only Evergreen's own workouts** (`source == .plan`). Comebacks and brake swaps already have their own events.
- **Uploads off:** nothing is recorded. Turning uploads off deletes the rows, as it empties the outbox today.

### 3. Two new events

Both go through the existing outbox to `POST /users/{user}/events`. They use the existing `guardrail_events` table, so there is no new table, and delete and "Your data" already cover them.

**`planned`**, updated in place like `range_week`:

```json
{"id": "planned-<hash of the plan item>", "type": "planned", "at": "2026-12-16T09:05:00-08:00",
 "day": "2026-12-16", "activityType": "Running",
 "plannedHour": 7, "plannedMinutes": 45, "hour": 8, "minutes": 35,
 "timeBy": "learned", "lengthBy": "person", "putBack": false,
 "guess": "moderate", "outcome": "done",
 "didActivityType": "Running", "didMinutes": 35, "felt": "easy"}
```

- `day` is the planned day. `newDay` is sent only when the workout moved to another one.
- `timeBy`, `lengthBy`, `easeBy` and `skipBy` are `learned`, `person` or `calendar`, and left out when nothing changed.
- `outcome` is `done`, `missed`, `skipped` or `unknown`. The `did…` fields and `felt` come only with `done`.
- `felt` is only the person's own rating, never Apple's estimate. `didMinutes` is rounded to 5.

**`usual`**, stored once:

```json
{"id": "usual-<hash>", "type": "usual", "at": "…", "action": "said", "about": "length",
 "reason": "too_long", "activityType": "Running", "weekday": 3, "hour": 7}
```

- `action` is `said` or `forgot`. `about` is `time`, `length`, `easy` or `off`. A usual time names no activity, because it covers the hour whatever the workout.
- Sent after the memory has stored or forgotten the answer: `sayUsually`, `answerOffer`, `forgetUsual`, `forgetAnswer`.

Four things found while building and reviewing:

- The outbox dropped a newer copy of an event queued while the older one was being sent. It now stays and goes next time. `range_week` had the same gap.
- Deleting the server's copy in Your data also forgets the rows already sent, so a late change can't send one back.
- A workout length is sent as a day at most. The server refuses a longer one with its whole batch, so a Watch workout nobody stopped would have held back everything behind it. The buddy's `workout_completed` had the same gap.
- A stored row that this version can't read is dropped, not kept for good.

### 4. The server accepts them

`PlannedEvent` and `UsualEvent` in `harness/harness/events.py`, as strict as the others: an unknown field is refused. `planned` joins `UPSERT_TYPES`. The coach page reads only four named types (`coach.py`), so it doesn't change. `contract/fixtures/outcome-events.json` holds one example of each event: the app's tests build exactly those, and the server's tests store them.

### 5. What people are told

- **Privacy policy** (`website/privacy.html`): a new line, "What became of each planned workout"; the routine line, which now says each "usually" answer is kept; research use, which leaves both out; and Forget ratings, which now says a rating already sent stays on the server until the person deletes their data.
- **The app's "What leaves your phone":** "Each planned workout and suggestion, what you changed and did, and weekly counts", and "How you feel before a run, how hard workouts felt, and your weekly pain answers". Each line stays at two lines, so the research switch still shows at the bottom of the first screen.
- **Your data:** the footer says the same in short.
- `consentVersion` goes from 2 to 3.

### 6. A count to check it works

`harness/scripts/outcomes.py` prints, per person and week, the planned workouts by outcome and who changed them. It is how the founder checks their own rows before inviting anyone. It is not the report.

## Order of release

1. **Server first.** The app sends what is waiting in batches, and the server refuses a whole batch for one unknown event type. An app build ahead of the server would hold back every event, pain answers included, until the server caught up.
2. Website, with the new policy.
3. The first TestFlight build.

## What must not change

| # | Behavior | Test |
| --- | --- | --- |
| K1 | What counts as done on Today | `StandInAgentTests`, unchanged, after the rule moves |
| K2 | Demo people send nothing | `planned` and `usual` from a demo person leave the outbox empty |
| K3 | Uploads off records and sends nothing | `ConsentTests`, with rows present before the switch |
| K4 | Miss, comeback and range-week events | `EventOutboxTests` and `test_events.py`, unchanged |
| K5 | The coach page | `test_coach.py`, with the new events present |
| K6 | No titles, places or exact times leave the phone | The new events join `eventsCarryNoTitleOrLocation` |
| K7 | A real person's actions survive a new day | A run from yesterday, ticked today, keeps them |

## New tests

- A stale day: `storyDay` set to yesterday, then a tick: today's plan shows.
- Five days without opening the app: the next open sends five closed rows.
- The app first opened at noon: the 7 AM workout still gets its row and its outcome.
- A failed Health read keeps the history and closes no row.
- A workout that arrives from the Watch the next day turns `missed` into `done`, under the same id.
- A rating given the next day adds `felt`.
- Learned, person and calendar changes each name the right source; Put it back sets `putBack`.
- A plan that drops a future workout deletes its row and sends nothing.
- No Apple Health workouts ever read: `unknown`, not `missed`.
- V4 to V5 keeps everything.
- Server: both types stored, `planned` updated in place, an extra field refused, delete erases both.

## Limits

- **Small numbers.** Four runners with about four planned workouts a week make roughly 64 rows in a month. That shows what is broken. It is not enough to tune the rules (step 4).
- **Runners who follow another plan give less.** On a day with a run from a training calendar (Runna, a coach), Evergreen's own workout steps aside, and the learning loop doesn't change the calendar's run. The first cohort is drawn from those runners, so they may produce few rows. The newcomers would produce more.
- **More than 7 days without opening the app** leaves a gap, not misses, because the phone had no plan for those days.

## NOT in scope

- The report, and any change to the rules from it.
- Outcomes for training-calendar runs.
- How often a question or offer was shown and ignored.
- Letting one refused event through without holding back the rest of the outbox. The release order avoids it here.

## Tasks

- [x] **R1 (P1, human: ~4h / CC: ~20min)** — app — Start the new day without a relaunch; a failed Health read keeps the last history
  - Files: `AppModel.swift`, `RootView.swift`, `Health/HealthReader.swift`
  - Device checks, not done yet: with the app closed and the iPhone locked, (a) finish a Watch workout, and (b) tap "Not today" on a reminder. Open the app each time: the week is unchanged, and the workout in (b) shows as skipped
- [x] **R2 (P1, human: ~2h / CC: ~10min)** — server — Accept `planned` and `usual`
  - Files: `harness/harness/events.py`, `harness/tests/test_events.py`, `test_coach.py`
- [x] **R3 (P1, human: ~1.5d / CC: ~45min)** — app — Keep planned workouts and send their outcomes
  - Files: `Model/Storage/PlannedWorkout.swift`, `EvergreenSchemaV5.swift`, `EvergreenMigrationPlan.swift`, `Model/AppModel+Outcomes.swift`, `Agent/StandInAgent.swift`, `Upload/UploadEvent.swift`
- [x] **R4 (P1, human: ~2h / CC: ~10min)** — app — Send "usually" answers given and taken back
  - Files: `AppModel+Learning.swift`, `AppModel+Offers.swift`, `UploadEvent.swift`
- [x] **R5 (P1, human: ~2h / CC: ~15min)** — privacy — The policy, the consent screen, Your data's footer, `consentVersion` 3
  - Files: `website/privacy.html`, `ConsentStep.swift`, `BrakeSettingsSection.swift`, `AppModel+Setup.swift`
- [x] **R6 (P2, human: ~3h / CC: ~15min)** — server — `scripts/outcomes.py`
- [x] **R7 (P2, human: ~1h / CC: ~5min)** — docs — `app/README.md`, `harness/README.md`
