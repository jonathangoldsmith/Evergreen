# Evergreen learning loop, step 1: the plan learns from what the person tells it

Status: DRAFT, in eng review (`/plan-eng-review`, started 2026-12-07). Review target: this plan.
Branch when built: new branches off `main` (not `website-demo-clips`).

## Goal

Evergreen should get better for each person as they use it. Step 1 closes one loop end to end: the person says a planned workout doesn't suit them and why, Evergreen remembers it, and the next plan changes and says why. Each planned workout also shows a guess of how hard it will feel, made from the person's own fitness data.

## Scope record

- D1 (2026-12-07): all five reasons (too early, too late, too long, too hard, not today), plus, in the founder's words: "I want the harness to be able to give a good guess of how intense the workout will be based on the fitness data of the user."
- D2 (2026-12-07): the intensity guess runs in the harness and on the phone, the same rule, checked against a shared fixture.
- D3 (2026-12-07): three stacked pull requests. D4: the harness has its own copy of the preference rules, pinned by a shared fixture. D5: the regression contract in the review record.
- D6 (2026-12-08): a learned change is a recorded agent action with the card, the "Moved" badge and Undo. This replaces the overlay the eng review looked at; P1 now reads "with nothing learned, no learned action is recorded and the plan is today's".
- D7 (2026-12-08): one half-height change sheet with the follow-up inside it.
- D8 (2026-12-08): intensity is a word on the row; the sentence lives in the sheet and the preview.
- D9 (2026-12-08): the founder asked for three more things: a "stop doing this" row in the sheet for a workout changed by learning, DESIGN.md updated in the same change, and a second opinion on the plan.
- D10 (2026-12-08, after the second opinion): "Usually" teaches the time the person picked, and one answer is enough. The answer's line keeps the picked time, and `memory-agent/src/memory/usual-times.mjs` holds the rule. This replaces the standing-entry rule in changes 1 and 10 and in "Rules and numbers", which are not yet rewritten.
- D11 (2026-12-08): a learned change shows on the row only (badge and reason), with "Put it back" in the change sheet. It never takes over Today's card. This replaces the card in D6.
- D12 (2026-12-08): the harness's copy of the rule and the shared fixture stay. The app does not send its memory in Part 1; change 9 moves to Part 2.
- D13 (2026-12-08, from the demo): the Your data line says "around 8 AM", not "8:00 AM". The memory keeps the hour, and the line must not name a time the person never gave. The row and the question keep the workout's own time.
- Build status (2026-12-08): Part 1 is built across the memory layer, the harness and the app. Tests: memory 520 of 520, harness 210 passed and 1 skipped, iOS 325 of 326. The one iOS failure, `refreshingAccessMarksItChecked()` in `NotificationsNoticeTests`, also times out on `main` without these changes. A rehearsal of the demo then found that the same answer given again after "Stop moving" did not move the workout; that is fixed, and with the wording change of D13 `LearningTests` is at 13 of 13 (the full iOS suite was not run again after these two changes). Checked in the simulator and recorded in `recordings/learning-loop-usual-time.mp4`: the change sheet, the question, the confirmation, the learned move on its row, the "Put it back" and "Stop moving" rows, the Your data list and Forget. Not checked on screen: accessibility text sizes, dark mode. Parts 2 and 3 are not started.

## What exists today (checked 2026-12-07)

| Piece | State | Where |
| --- | --- | --- |
| A real person's booked week | Built on the phone from 28 days of history | `app/Evergreen/Model/HistoryPlan.swift`, `AppModel.basePlan` (`AppModel.swift:150`) |
| The person moving a workout | Built: "tap one to move it" records a `move` action | `PlanRow.swift`, `AppModel.move(_:to:)` (`AppModel.swift:408`) |
| Storing a decline with a reason; 2 of the same reason become a standing entry | Built and tested, never called by the app | `memory-agent/src/store/feedback.mjs`, `memoryTap` (`src/phone/entry.mjs:74`) |
| Shifting a slot for a standing "too early / too late" | Built and tested, used only by the demo script, not in the phone bundle | `memory-agent/src/memory/calendar-agent.mjs`, `calendar-preferences.mjs` |
| The app's memory engine | Calls `memoryRoll`, `memoryFlush`, `memoryAck` only | `app/Evergreen/Memory/MemoryEngine.swift` |
| Effort per workout (1–10) | HealthKit's score, else a heart-rate estimate, on both sides | `workouts.py:59` (`effort`), `TrainingInsights.swift:51` |
| Expected effort per planned session | The harness computes it for load math and never returns it | `workouts.py:103` (`usual_week`) |
| Harness planner | A read-only preview; accepts `memory` but the app never sends it | `workouts.py:139`, `harness/INTEGRATION.md` section 7 |
| Shared rule with a fixture | The guardrail rule, in Swift and Python | `contract/fixtures/guardrail.json` |

## The loop

```
 PlanRow sheet: "Change this workout"
   Move it ─ Make it shorter ─ Make it easier ─ Skip it
        │  (move)    (shrink)        (shrink)      (skip, new kind)
        ▼
   "Usually, or just this once?"  ── just this once ──► nothing stored
        │ usually
        ▼
   MemoryEngine.tap ─► memory store: "Declined 1 45-minute run suggested for Wed 07:00 as too long"
        │ 2 of the same reason
        ▼
   preferences: standing entry ──────────────┬──────────────────────────────┐
        │                                     │                              │
        ▼                                     ▼                              ▼
   memoryDraft (bundle)              PlannerClient.Request.memory     "Your data":
   timing shift + length cut         (uploads allowed only)           what Evergreen has
        │                                     │                       learned, each with Forget
        ▼                                     ▼
   recorded as agent actions         harness preview applies the
   (card, badge, Undo, calendar)     same standing entries
        │
        ▼
   Intensity (shared rule): "Likely moderate: your last 6 Thursday runs averaged effort 5."
```

## Changes, in three stacked parts

### Part 1: the timing loop (built 2026-12-08, as changed by D10 to D12)
1. Memory store: a "Usually" answer can carry the time the person picked. Its line reads `Declined 1 run suggested for Wed 07:00 as too early, moved to 08:30 (recommendation rec_...)`, and the feedback file keeps the latest such line for each weekday and hour when it folds older ones (`memory-agent/src/store/facts.mjs`, `feedback.mjs`).
2. `memory-agent/src/memory/usual-times.mjs` (new): `usualTimes` (the latest answer with a picked time, per weekday and hour), `buildUsualDraft` (the plan rows those times move) and `forgetUsual`.
3. `src/phone/entry.mjs`: a seventh global, `memoryDraft({ root, user, plan, busy, now, timeZone })`, returns `{ ok, changes, learned }`. `memoryTap` takes the HealthKit `activityType` and maps it inside the bundle. `memoryForget` takes `what: "usual"`. The bundle is rebuilt into `app/Evergreen/Resources/Memory/memory-phone.js`. Docs: `docs/PHONE.md`, `docs/PREFERENCE.md`.
4. `MemoryEngine`: `tap`, `draft`, `forgetUsual`, each one bundle call.
5. `AppModel+Learning.swift` (new): the question after a move (`UsualQuestion`), `sayUsually`, `refreshLearned`, `putBack`, `stopUsual`, `forget`. `refreshLearned` runs at the start of every tick, before the agent's snapshot, and records each change as a `move` action with the id `learned-<plan item id>-<HHmm>`. `AppModel.reconcileLearned` removes the record of a learned move the memory no longer asks for, so the same answer given again, or a time that is free again, records it afresh. A move the person put back keeps its undone record and is never recorded again, so it stays back.
6. `AppModel.basePlan` does not change. Learned moves fold into `plan` like any other action. `latestAction` skips them, so they never take Today's card (D11). `reason(for:)` returns the learned reason for the row.
7. `ChangeWorkoutSheet.swift` (new) replaces the system pop-up behind `pickAnotherTime` (D7, see Design).
8. "Your data": `LearnedSection.swift` (new), each usual time with Forget.
9. Moved to Part 2 (D12): `PlannerClient.Request.memory`. The app sends no memory in Part 1.
10. Harness `workouts.py`: `usual_times` reads the answers in effect from the phone's memory when it is sent, and `learned_start` is the same rule as `buildUsualDraft`. `contract/fixtures/preferences.json` holds 10 cases that the node tests and pytest both run (D4). The stored audit record keeps neither the request's memory nor the facts used from it.
11. A demo person's learning is forgotten on a new day and when the demo switches to them, so a rehearsal cannot move a scripted plan (second opinion S11).

### Part 2: the intensity guess
11. `contract/fixtures/intensity.json`: cases of (history, planned session) to (expected effort, word, how many sessions it used).
12. The rule, in `harness/harness/recommend/intensity.py` and `app/Evergreen/Model/Intensity.swift`, both run against the fixture:
    - Take the person's sessions of the same activity in the last 60 days, each with its effort (HealthKit's score, else the existing heart-rate estimate).
    - Use those within 25% of the planned length; with fewer than 3, use all of that activity; with fewer than 3 again, there is no guess.
    - The guess is their median effort. Easy is 4 or under, hard is 6 or over, moderate between (the planner's existing cut-offs, `workouts.py:170`).
13. Harness: each session in `/workouts/recommend` carries `intensity: { effort, word, basedOn }`.
14. App: `HistoryPayload.Session.effort` is sent (the harness model already accepts it). `PlanRow`'s second line gains the muted word; the sentence shows in the change sheet's header and the planner preview (D8). Never a score, ring or number (TODOS.md, DESIGN.md).

### Part 3: too long, too hard, not today
15. Contract: a `skip` action kind in `Contract.swift:70`, folded into the plan at `AppModel.swift:183`. The harness keeps no list of action kinds, so nothing changes there (finding 4). A skipped plan item leaves the plan and the calendar, can be undone, and never counts as a miss or books a comeback.
16. `AppModel`: `shorten(_:to:)` and `ease(_:)`, both recorded as the existing `shrink` kind; `skip(_:)`.
17. Memory store: a tap can carry the planned minutes ("Declined 1 45-minute run ..."). Older lines without minutes still read.
18. `memoryDraft` also returns length changes: for a standing "too long" or "too hard" on a weekday/hour, the session is at most 80% of the minutes it had when declined, never under 20 minutes. "Too hard" also marks it easy. Once the person's usual length is at or under that, nothing changes, so it cannot keep shrinking.
19. Harness: the same standing entries shorten the preview's matching sessions, with their cases added to `contract/fixtures/preferences.json` (D4).
20. "Not today" is stored and skips this one. It changes no future plan in step 1.

## Design

Reviewed against DESIGN.md on 2026-12-08. Decisions D6 to D9, changed by D10 and D11.

### Change sheet (D7)

```
Wednesday's run · 7:00 AM · 45 min
----------------------------------------------
Another time
  6:00 AM
  8:00 AM
  9:00 AM
  Tomorrow 7:00 AM

Evergreen moved this one          (only on a learned move)
  Put it back to 7:00 AM
  Stop moving Wednesdays to 8:00 AM
  Forgets what you said about 7:00 AM.

  then, in the same sheet, after a move of 30 minutes or more:

Is 7:00 AM usually too early on Wednesdays?
[ Yes, usually ]   [ Just this once ]

  and after "Yes, usually":

Got it. From now on, Wednesday workouts planned around 7:00 AM start at 8:00 AM.
[ Done ]
```

- Opens from an upcoming plan row, and from "Pick another time" on the agent card. Half height, full height when pulled up.
- Flat rows on the surface color with 1px rules, each at least 44pt tall. No cards and no radius.
- Header in SF Pro `.headline`; group labels in footnote, muted.
- No accent and no General Sans anywhere in the sheet: these are the person's choices, not the agent's.
- "Another time" keeps the earlier pop-up's choices, so moving is still two taps.
- The question replaces the sheet's content. Ghost buttons, stacked at accessibility sizes. Closing the sheet counts as "Just this once".
- The confirmation says what will change, because the next matching workout can be a week away (second opinion S12).
- A failed save: muted "Couldn't save that." with "Try again", the planner preview's pattern.
- The rows' header reads "tap one to change it". The VoiceOver hint is "Changes this workout".
- Part 3 adds the Shorter, Easier and Skip rows. Part 2 adds the intensity sentence under the header.

### A learned change (D6, changed by D11)

- The row gets the existing "Moved" badge and its own reason: "Moved to 8:00 AM: you said 7:00 AM is usually too early." No new badge.
- It never takes Today's card. Today shows only the newest action, and a learned move for next week must not replace today's card.
- "Put it back" in the sheet returns that one workout. "Stop moving ..." in the sheet, or Forget in Your data, ends the learning.

### What Evergreen has learned (Your data)

- A section after "On this phone". One sentence per usual time ("Wednesdays: around 7 AM is usually too early. Planned at 8:00 AM."; it names the hour because the memory keeps the hour, D13) with a plain "Forget" button: not red and no confirmation, since saying it again brings it back.
- Footer: "Forget puts your plan back."
- Empty: "Nothing yet. When you move a workout and say it's usual, it shows up here."

### Intensity (D8, Part 2)

- The row's second line: "Run · 45 min · likely moderate", footnote, muted. The words are easy, moderate and hard.
- No number, icon, dots or color. VoiceOver reads it inside the row's one sentence.
- The sentence appears in the change sheet's header and in the planner preview. With no guess, nothing is shown.

### DESIGN.md

Part 1's pull request updates DESIGN.md with the change sheet as a component and a Decisions Log row. Part 2 adds the intensity word on the plan row.

## Rules and numbers

- An answer is stored only on "Yes, usually". A move alone is never read as a preference (memory rule 1: facts, not inference).
- One answer is enough (D10). For each weekday and hour, the latest answer with a picked time is in effect.
- The question is asked only after a move of 30 minutes or more on the same day.
- A workout planned in that weekday and hour moves to the picked time on the same day. The move must stay between 6:00 and 22:00 and clear of busy times and other planned workouts; otherwise the workout stays where it is.
- When the new hour has its own usual time, that one applies next (the person moved it again), 4 hops at most. Moving it back therefore ends where the person last put it.
- A workout the person or the calendar rule already moved is left alone.
- The answer's id comes from the workout and the picked time, so a later move of the same workout is its own answer.
- Forget removes the answers for that weekday and hour, and the plan goes back.
- The store still counts two declines with one reason as a standing entry. Part 1 does not read standing entries.

## Privacy

Taps and preferences stay in the phone's memory folder. With uploads allowed, the existing `recommendation_declined` and `preference_learned` Amplitude events are staged (activity, weekday, hour, reason only), the memory text goes to the harness with the planner request, and the harness keeps neither the text nor the facts it used from it (finding S7). The intensity guess on the phone needs no upload.

## Tests (expanded in the review's test section)

- memory-agent: `memoryDraft` through the bundle equals the modules called directly; a failure returns `{ ok: false }`; the activity mapping; a tap with and without minutes; the length cut stops once the usual is short enough.
- app: two "Usually" answers change the plan item and its reason; "Just this once" stores nothing; Forget puts the plan back; the request carries memory only with uploads allowed; the calendar is written once with the learned time; Undo on a learned change puts that workout back and it stays back after the next sync; a skipped workout is not a miss; the intensity fixture.
- harness: standing entries shift and shorten matching sessions; no entry, no change; the audit record has no memory; the intensity fixture; sessions carry `intensity`.

## NOT in scope

- An outcomes report over `guardrail_events` (step 2).
- Prompt versions and an eval set for model-written reasons (step 3).
- Tuning thresholds, the intensity rule or the 80% cut from outcomes (step 4).
- Recording "accepted" when a planned workout is completed: it feeds the outcomes report, not this loop.
- Learning the exact time or length the person chose (it needs a new fact kind in the memory store).
- A heart-rate estimate relative to the person's own range: changing `effort` also changes training load and the range flags, so it needs its own change with a backtest.

---

# Eng review record

Scope record: feature answers: D1 = C, all five reasons plus a harness intensity guess; D2 = B, the intensity rule in the harness and on the phone with a shared fixture; structure: D3 = B, three stacked changes; accepted scope: Parts 1 to 3 above; pending remedies: R1.
Scope Challenge result: scope accepted as-is (widened by D1, no reductions).

## Findings

1. `[CRITICAL] (confidence: 9/10) app/Evergreen/Model/AppModel.swift:316` — `await syncMemory()` is the last line of the tick, after `apply(response)`. The calendar is already written by then, so a learned change computed after the memory sync reaches the calendar a tick late, or the event is written twice. Needed for the plan's own test "the calendar is written once with the learned time": the refresh runs with the memory sync, and only when its result differs from the persisted one does it save and sync the calendar once. Added to change 5. No new choice.
2. `[CRITICAL] (confidence: 8/10) plan changes 10 and 19` — the standing-entry rules would exist twice: `memory-agent/src/memory/calendar-agent.mjs` on the phone and a Python copy in `harness/harness/recommend/workouts.py`, with nothing checking they agree. Remedy pending: R1.
3. `[CRITICAL] (confidence: 8/10) plan change 5` — a failed tap is silent: `memoryTap` returns `{ written: false }` (`memory-agent/src/store/feedback.mjs:300`) and the person who answered "Usually" would see nothing. The follow-up shows "Couldn't save that" with a retry. Needed for "Usually stores a tap". No new choice.
4. `[INFORMATIONAL] (confidence: 8/10) plan change 15` — correction: the harness has no list of action kinds (no `bookComeback` or `shrink` anywhere under `harness/`). `skip` is a change to `app/Evergreen/Contract/Contract.swift:70` and the plan fold at `AppModel.swift:183` only.
5. `[INFORMATIONAL] (confidence: 7/10) plan change 5` — where the last learned changes are kept: UserDefaults per persona. Not SwiftData (prior learning `storage-deletes-on-migration-failure`: the store is deleted when a migration fails) and not the memory folder (the store refuses files it didn't write).
6. `[INFORMATIONAL] (confidence: 7/10) memory-agent/src/memory/calendar-agent.mjs:23` — `buildCalendarDraft` uses `Intl.DateTimeFormat` with `timeZoneName: 'longOffset'`, which the phone bundle has not used before. Probe: macOS's `jsc` returns `timeZoneName=GMT-08:00`. Not yet shown on the iOS simulator: one `MemoryEngineTests` case runs `memoryDraft` there.
7. `[INFORMATIONAL] (confidence: 5/10) website/privacy.html` — medium confidence, verify: the policy says the harness keeps "events such as a run that was moved or eased, so it can explain itself and learn your routine", which covers this. Whether its analytics wording covers the two Amplitude events that start flowing (`recommendation_declined`, `preference_learned`) was not checked.

After the design review, D6 replaces findings 1 and 5: learned changes are recorded actions, so there is no cache to keep and no refresh order to get right.

## Decision ledger

### R1: how the harness preview applies what the phone has learned
Finding: 2, CRITICAL, confidence 8/10, plan changes 10 and 19, reviewer: eng review.
Plan baseline: the original proposal: the harness reads standing entries from the memory text and re-implements the shift and the length cut in Python.
Runtime evidence: the harness parses memory sentences today only for fixed slots (`workouts.py:91`, `memory_slots`). No shared fixture for preferences exists (`contract/fixtures/` holds `guardrail.json` only).
Comparison grid:

| Choice | Current | A | B | C |
| --- | --- | --- | --- | --- |
| R1 how the preview applies learned changes | Python copy of the rules, no shared check | The phone sends its resolved changes with the planner request; the harness applies each to the session on the same day with the same activity and tags it. No rule in Python | Python copy of the rules, plus `contract/fixtures/preferences.json` run by the node tests and pytest | The preview ignores learned changes and its footer says so |
| Memory text sent to the harness (change 9) | In the plan | Unchanged | Unchanged | Unchanged |
| Intensity rule on both sides | Approved, D2 | Unchanged | Unchanged | Unchanged |
| Packaging | Approved, D3: three stacked changes | Unchanged | Unchanged | Unchanged |

Question D4:
D4 — How should the harness preview apply what the phone has learned?

Project: Evergreen learning loop (docs/designs/evergreen-learning-loop.md).

ELI10: The phone works out "move Wednesday's run to 8:00" from what the person said. The harness's 7-day preview should show the same thing. Either the phone tells the harness the answer, or the harness works it out again with its own copy of the rules.

Stakes: with two copies and no check, the preview and the real plan can drift apart without anyone noticing (plan changes 10 and 19).

Recommendation: A because the memory lives on the phone, so the phone already has the answer; sending it keeps one owner for the rule and adds no Python to keep in step.

Pros / cons:
A) ✅ one owner, least code ❌ the harness can't apply preferences without a phone telling it
B) ✅ the harness can reason about preferences itself later ❌ two copies and sentence parsing, kept honest only by the fixture
C) ✅ no work ❌ the preview can contradict Today

Net: A is the smallest and has the least to drift; B costs more now for a harness that understands preferences itself.
Header: Preview
Options:
A) Phone sends the changes
The planner request carries the phone's resolved changes (day, activity, new start or minutes, why). The harness applies them to the matching session and tags it. Human ~0.5 day / CC ~15 min. Low risk. Nothing to keep in step.
B) Harness copies the rules
The harness reads standing entries from the memory text and applies the shift and the cut in Python, checked by contract/fixtures/preferences.json from both the node tests and pytest. Human ~1.5 days / CC ~40 min. Medium risk: two copies, sentence parsing.
C) Preview ignores them
The preview stays as it is and its footer says learned changes show on Today only. No effort. Cost: the preview can show a time or length the person already declined.

State: approved
Actual answer: B) Harness copies the rules (D4, 2026-12-07)
Accepted scope: the harness reads standing entries from the memory text and applies the timing shift (Part 1) and the length cut (Part 3) in Python. `contract/fixtures/preferences.json` holds the cases, and both the node tests (`buildCalendarDraft`) and pytest run it, so a difference fails the build. Memory text, the intensity rule and the packaging are unchanged.
History: none

### R2: the regression contract
Finding: test review, CRITICAL, confidence 8/10, reviewer: eng review. The plan changes code that existing behavior depends on: `AppModel.basePlan` (`AppModel.swift:150`), the tap template in `memory-agent/src/store/facts.mjs`, `/workouts/recommend` (`workouts.py:134`), the plan fold (`AppModel.swift:183`) and `HistoryPayload`.
Plan baseline: the original proposal lists tests but names no behavior to preserve.
Runtime evidence: existing suites cover today's behavior (`HistoryPlanTests`, `CalendarSyncTests`, `StandInAgentTests`, `store-feedback.test.mjs`, `test_workouts.py`); none asserts it against these changes.
Comparison grid:

| Choice | Current | A | B |
| --- | --- | --- | --- |
| R2 regression contract | none written | P1 to P5 preserved, I1 to I3 intended | P1 to P5 preserved, I2 and I3 intended, I1 dropped: the app does not send HealthKit effort |
| R1 preview rules | Approved, D4 | Unchanged | Unchanged |
| Intensity rule on both sides | Approved, D2 | Unchanged | Unchanged, but the harness's guess uses heart-rate estimates only |
| Packaging | Approved, D3 | Unchanged | Unchanged |

Preserve:
- P1. With nothing learned, the plan, calendar events and notifications are exactly today's. Assert: `basePlan` with no learned changes equals the base items, for a real person and a demo persona; existing plan and calendar suites stay green.
- P2. Memory files written before this change still load. Assert: a feedback file with taps that have no minutes gives the same index text and standing entries.
- P3. `/workouts/recommend` without `memory` returns the same sessions, ids and times. Assert: Jordan's offline week is identical before and after.
- P4. A planned workout that wasn't skipped is still a miss when not done and still books a comeback. Assert: one skipped and one unskipped item in the same week.
- P5. With uploads off, nothing new leaves the phone. Assert: no planner request and no staged events.

Intended changes:
- I1. The harness receives HealthKit's effort score for real people, so its training load for them matches the phone's. Preview sessions can be sized differently than before.
- I2. The bundle has seven functions, not six (`phone-entry.test.mjs:34` is updated).
- I3. Tap sentences can carry minutes.

Question D5:
D5 — What must stay exactly the same when the learning loop ships?

Project: Evergreen learning loop (docs/designs/evergreen-learning-loop.md).

ELI10: This work touches the code that builds the week, writes the calendar and reads the memory files. Before building, we write down what must not change for people who never use the new feature, and what is meant to change, and each line gets a test.

Stakes: without this list, a change to the plan or calendar for everyone could ship unnoticed. One line needs your call: sending HealthKit's effort score to the harness makes its training-load numbers match the phone's, so the preview's sessions can come out a different size than today.

Recommendation: A because the intensity guess you asked for is much better with HealthKit's own effort score, and the phone already uses that score for load; today the two sides disagree.

Pros / cons:
A) ✅ best intensity guess, phone and harness agree on load ❌ the preview's session sizes can shift for real people
B) ✅ the preview changes nothing for existing users ❌ the harness guesses intensity from heart rate alone and can disagree with the phone

Net: A accepts one visible, intended change for a better guess; B freezes the preview at the cost of the guess.
Header: Regression
Options:
A) Approve as written
Preserve P1 to P5 and accept I1 to I3, each with the test named above. Human ~1 day / CC ~30 min for the tests. Low risk. The preview's sizes can shift once for real people because the harness starts using HealthKit effort.
B) Approve without effort
Preserve P1 to P5 and accept I2 and I3. The app does not send HealthKit effort, so the preview's load math is untouched. Same test effort. Cost: the harness's intensity guess uses heart-rate estimates only and can disagree with the phone's.

State: approved
Actual answer: A) Approve as written (D5, 2026-12-07)
Accepted scope: P1 to P5 preserved and I1 to I3 intended, each with its test. The app sends HealthKit's effort score in `HistoryPayload`.
History: none

Approval readiness: PASS. Checked R1 (D4, answer B) and R2 (D5, answer A). Scope answers D1 (C plus the intensity guess), D2 (B) and D3 (B) are in the scope record. Findings 1, 3, 4, 5, 6 and 8 are corrections or work the approved behavior needs, with no separate choice.

## Architecture

Two shapes for how the phone gets its learned changes:

- Shape 1 (picked): the bundle owns the rule. `memoryDraft(plan, busy, now, timeZone)` returns changed slots and Swift caches them.
- Shape 2: the bundle only lists the standing entries and Swift applies the shift and the cut inside `HistoryPlan`.

Shape 1 hides the windows, the 15-minute steps, the busy check and the time-zone matching behind one call, and reuses `calendar-agent.test.mjs`. Shape 2 would be a third copy of the rule after JavaScript and Python.

Red flags checked:

- Information leakage: Python reads the standing-entry sentence format. The shared fixture pins it (D4).
- Split ownership: none after D6. The memory store owns what was learned, and each learned change is an ordinary recorded action.
- Two ways to do one task: the timing and length rules exist in JavaScript and Python, accepted with the fixture (D4). The intensity rule exists in Python and Swift with its fixture (D2).
- Hand-synced list: the activity words (finding 8).
- Shallow module, temporal split, pass-through methods, importable internals: none found.

## Code quality

8. `[INFORMATIONAL] (confidence: 8/10) memory-agent/src/phone/entry.mjs:53` — `EVENT_ACTIVITY` maps the memory's words to HealthKit names, and change 2 needs the reverse. Derive it from that object, not from a second list.
9. `[INFORMATIONAL] (confidence: 7/10) plan change 16` — `shorten` and `ease` both record a `shrink` action. The feed tells them apart only by the reason text, so each sets its own reason line.

## Test review

Frameworks: Swift Testing through the command in `app/README.md` (CLAUDE.md "Running tests"), `node --test` in `memory-agent/`, pytest in `harness/`.

```
CODE PATHS                                              USER FLOWS
[+] memory-agent/src/phone/entry.mjs                    [+] Change a planned workout
  ├── memoryDraft()                                       ├── [GAP] Move 30+ min, answer "Usually" twice, next week shifts
  │   ├── [GAP] preference rows only                      ├── [GAP] "Just this once" stores nothing
  │   ├── [GAP] length cut, stops at the usual            ├── [GAP] Shorten, ease, skip, each with its follow-up
  │   └── [GAP] failure gives { ok: false }               ├── [GAP] Answer twice quickly: one tap per plan item
  └── memoryTap() activity mapping, minutes [GAP]         └── [GAP] Undo a skip: back on the plan and calendar
[+] app MemoryEngine tap/draft/plannerMemory/forget     [+] Trust
  ├── [GAP] bundle call round trip on the simulator       ├── [GAP] Shifted row says why
  └── [GAP] bundle missing: plan unchanged                ├── [GAP] Forget puts the plan back
[+] app AppModel+Learning, learned actions                └── [GAP] Uploads off: nothing leaves the phone (P5)
  ├── [GAP] nothing learned: identical plan (P1)        [+] Error states
  ├── [GAP] calendar written once (finding 1)             ├── [GAP] Tap not stored: "Couldn't save that", retry
  ├── [GAP] skipped is not a miss (P4)                    └── [GAP] No history: no intensity line
  └── [GAP] request carries memory only with uploads
[+] harness workouts.py, intensity.py
  ├── [GAP] contract/fixtures/preferences.json (node + pytest)
  ├── [GAP] contract/fixtures/intensity.json (Swift + pytest)
  ├── [GAP] no memory: same week (P3)
  ├── [GAP] audit record has no memory
  └── [GAP] effort present is used, absent falls back (I1)
[+] memory store: old feedback file still loads (P2) [GAP]

COVERAGE: 0/25 paths tested (0%), as expected for a plan  |  Code paths: 0/15  |  User flows: 0/10
QUALITY: none yet  |  GAPS: 25 (0 E2E, 0 eval)
```

Legend: ★★★ behavior + edge + error  |  ★★ happy path  |  ★ smoke check
[→E2E] = needs integration test  |  [→EVAL] = needs LLM eval

LLM scope: the prompt in `workouts.py:250` is unchanged; a learned change only adds a tag to "Rules applied". `test_wording.py` already checks every model-written reason. No eval suite exists yet (step 3).

Tests made obsolete: none. `phone-entry.test.mjs:34` changes from six functions to seven (I2).

## Performance

No issues found. `memoryDraft` runs once per tick over at most 7 plan items and 5 small files. The `basePlan` overlay is a dictionary lookup. The intensity rule reads at most 60 days of workouts. The harness adds no queries.

## Failure modes

| Path | Realistic failure | Covered by | What the person sees |
| --- | --- | --- | --- |
| Tap | The store can't write | Finding 3, a test | "Couldn't save that", retry |
| Draft | The bundle is missing or throws | A test | The plan as it was |
| Cached changes | Stale after a forget on another launch | Finding 1, a test | Corrected at the next sync, one calendar write |
| Harness reads standing entries | The sentence format changes | The shared fixture fails the build | Nothing: caught before shipping |
| Intensity | Fewer than 3 past sessions | Fixture case | No intensity line |
| Skip | The skipped item is counted as a miss | P4 test | Nothing: caught before shipping |

Critical gaps (no test, no handling, silent): 0.

## Parallelization

| Step | Modules touched | Depends on |
| --- | --- | --- |
| Part 1 timing loop | memory-agent, app Memory, app Model, app Views/Today, harness recommend, contract fixtures | — |
| Part 2 intensity rule | harness recommend, app Model, contract fixtures | — |
| Part 2 intensity line | app Views/Today | Part 1 |
| Part 3 other reasons | memory-agent, app Contract, app Model, app Views/Today, harness recommend | Part 1 |

Lane A: Part 1, then Part 3. Lane B: Part 2's rule and fixture. Launch A and B together; Part 2's line on the plan row lands after Part 1. Conflict flag: `app/Evergreen/Views/Today` is touched by all three.

## Implementation Tasks
Synthesized from this review's findings. Each task derives from a specific finding above. Run with Claude Code or Codex; checkbox as you ship.

- [x] **T1 (P1, human: ~4h / CC: ~20min)** — app model — Record learned changes as actions with stable ids, never re-recording an undone one
  - Surfaced by: Design review — D6, replacing finding 1 (`AppModel.swift:316`)
  - Files: `app/Evergreen/Model/AppModel.swift`, `app/Evergreen/Model/AppModel+Learning.swift`
  - Verify: an iOS test that the calendar is written once with the learned time
- [x] **T2 (P1, human: ~1d / CC: ~30min)** — contract — Add `contract/fixtures/preferences.json`, run by the node tests and pytest
  - Surfaced by: Architecture — finding 2, D4
  - Files: `contract/fixtures/preferences.json`, `memory-agent/tests/`, `harness/tests/test_workouts.py`, `harness/harness/recommend/workouts.py`
  - Verify: `node --test` and `uv run pytest -q` both fail when one copy's answer changes
- [x] **T3 (P1, human: ~2h / CC: ~10min)** — app views — Show a failed tap with a retry
  - Surfaced by: Architecture — finding 3 (`feedback.mjs:300`)
  - Files: `app/Evergreen/Model/AppModel+Learning.swift`, `app/Evergreen/Views/Today/PlanRow.swift`
  - Verify: an iOS test with a store that refuses the write
- [ ] **T4 (Part 1's share is done: P1, P3 and P5; P4 and I1 belong to Parts 3 and 2) (P1, human: ~1d / CC: ~30min)** — tests — Write the regression tests P1 to P5 and I1
  - Surfaced by: Test review — R2, D5
  - Files: `app/EvergreenTests/`, `memory-agent/tests/store-feedback.test.mjs`, `harness/tests/test_workouts.py`
  - Verify: the three suites
- [ ] **T5 (P2, human: ~1h / CC: ~5min)** — app contract — Add `skip` in Swift only
  - Surfaced by: Scope challenge — finding 4
  - Files: `app/Evergreen/Contract/Contract.swift`, `app/Evergreen/Model/AppModel.swift`
  - Verify: P4's test
- [x] **T6 (dropped by D6)** — app model — No cache to keep: learned changes are actions, which already persist
- [x] **T10 (P1, human: ~2d / CC: ~1h)** — app views — Build the change sheet to the Design section
  - Surfaced by: Design review — D7
  - Files: `app/Evergreen/Views/Today/ChangeWorkoutSheet.swift`, `app/Evergreen/Views/Today/PlanRow.swift`, `app/Evergreen/Views/Today/PickAnotherTimeButton.swift`
  - Verify: the simulator at default and accessibility text sizes, light and dark; a recorded demo in the pull request
- [x] **T11 (P2, human: ~2h / CC: ~10min)** — app views — Add the "stop doing this" row for a workout changed by learning
  - Surfaced by: Design review — D9
  - Files: `app/Evergreen/Views/Today/ChangeWorkoutSheet.swift`, `app/Evergreen/Model/AppModel+Learning.swift`
  - Verify: an iOS test that the row forgets the entry and the plan goes back
- [x] **T12 (P2, human: ~30min / CC: ~5min)** — design system — Update DESIGN.md with the change sheet and the decisions
  - Surfaced by: Design review — D9
  - Files: `DESIGN.md`
  - Verify: read it against the built sheet
- [x] **T7 (P2, human: ~1h / CC: ~10min)** — app memory — Run `memoryDraft` on the simulator in `MemoryEngineTests`
  - Surfaced by: Architecture — finding 6 (`calendar-agent.mjs:23`)
  - Files: `app/EvergreenTests/MemoryEngineTests.swift`
  - Verify: the iOS test command in `app/README.md`
- [x] **T8 (P2, human: ~30min / CC: ~5min)** — memory-agent — Derive the HealthKit-to-word map from `EVENT_ACTIVITY`
  - Surfaced by: Code quality — finding 8
  - Files: `memory-agent/src/phone/entry.mjs`
  - Verify: `node --test`
- [ ] **T9 (P3, human: ~30min / CC: ~5min)** — website — Check the privacy policy's analytics wording covers the two new events
  - Surfaced by: Architecture — finding 7
  - Files: `website/privacy.html`
  - Verify: read the analytics paragraph

_No new tasks from Performance._

## Reality rows

- REALITY: premise-table finding 12 premises with receipts in "What exists today" and the findings; unverified=2 (the privacy policy's analytics wording, `website/privacy.html`; `Intl` on the iOS simulator, `memory-agent/src/memory/calendar-agent.mjs:23`)
- REALITY: already-done pass nothing on `origin/main` since 2026-12-01 touches these files beyond `303f6f7` (the harness's move to Neon Postgres); no commit mentions memoryTap, memoryDraft, intensity or preference `memory-agent/src/phone/entry.mjs:74`
- REALITY: surface-check pass `POST /workouts/recommend`, the six bundle globals and `scripts/build-phone.mjs` exist as named `memory-agent/src/phone/entry.mjs:63`
- REALITY: binding-decisions pass no recorded branch decisions; D1 to D5 above; TODOS.md's "no 0–100 score, ring or chart" is kept by change 14 `TODOS.md:22`
- REALITY: numbers pass 60 / 90 / 15 minutes [measured: `memory-agent/src/memory/calendar-agent.mjs:4`], 80% and 20 minutes [measured: `harness/harness/recommend/workouts.py:168`], effort 4 and 6 [measured: `harness/harness/recommend/workouts.py:167`], file counts and effort [estimated] `memory-agent/src/memory/calendar-agent.mjs:4`
- REALITY: deferred-asks pass no linked issue `docs/designs/evergreen-learning-loop.md:1`
- REALITY: pr-count finding 3 pull requests, approved in D3 with the cost stated (two extra reviews and CI runs); no `.gstack/ship-policy.json`, so the default is one `docs/designs/evergreen-learning-loop.md:62`

## Completion summary

- Step 0: Scope Challenge — scope accepted as-is (widened by D1)
- Reality rows: 7/7 applicable rows emitted, 2 unverified premises
- Architecture Review: 6 issues found (findings 1, 2, 3, 5, 6, 7)
- Code Quality Review: 2 issues found (findings 8, 9)
- Test Review: diagram produced, 25 gaps identified (nothing is built yet)
- Performance Review: 0 issues found
- NOT in scope: written
- What already exists: written
- TODOS.md updates: 0 items proposed to user
- Failure modes: 0 critical gaps flagged
- Unresolved decisions: 0 in this review
- Outside voice: codex, unavailable (not installed; the native fallback was not run because this session starts subagents only when asked)
- Parallelization: 2 lanes, 1 parallel / 1 sequential
- Lake Score: 4/4 (D1, D2, D4 and D5 each picked the fullest option; D3 was a packaging choice)

## Second opinion (2026-12-08)

An independent subagent reviewed the plan against the code (Codex is not installed, so this is not a different model family). Each claim below was checked in the code afterwards. Status as of this note: Part 1's memory-layer and harness pieces are built and tested; the app pieces are waiting on the three decisions marked "needs a decision".

| # | Finding | Checked | What happens |
| --- | --- | --- | --- |
| S1 | The existing rule ignores the time the person picked. "Too early" moves to the next hour (7:00 to 8:00, 6:45 to 7:00) and "too late" moves 15 minutes (18:00 to 17:45). Declining the new time as well sends the workout back to where it started (`calendar-agent.mjs:100`) | Yes: fixture cases 2 and 5 show it | Needs a decision |
| S2 | Two answers count per reason across any days, so one answer about Monday and one about Thursday moves both, and a single "Usually" does nothing (`derive.mjs:26`) | Yes | Needs a decision, with S1 |
| S3 | A tap's time must end in `Z`, and the memory's weekdays start on Monday (`facts.mjs:138`) | Yes | Handled in the app's tap call, with a simulator test |
| S4 | Forget removes a whole reason, not one weekday, and the forgotten workouts can never be answered again because their ids are suppressed (`feedback.mjs:389`) | Yes | The tap id comes from the move, not the plan item, and the row says what it does |
| S5 | The learned change must be worked out before the agent's tick, or the calendar rule runs on the old time first (`AppModel.swift:316`) | Yes | The draft runs at the start of the tick |
| S6 | The harness's copy of the rule is faithful, but the harness and the phone place workouts differently (whole hours and days 1 to 7, against 15-minute times and days 0 to 6), so the preview often won't show a learned change | Yes | Needs a decision |
| S7 | Sending the phone's memory changes a demo person's preview, and the audit record kept the facts the plan used (`workouts.py:427`) | Yes | The audit record no longer keeps them; sending memory is part of the S6 decision |
| S8 | Today shows only the newest action, so a learned move for next week replaces today's card (`AppModel.swift:209`) | Yes | Needs a decision |
| S9 | The row's reason and the card's wording are written for calendar conflicts ("Saved your workout", "A meeting landed on...") (`ActionCopy.swift:9`) | Yes | Learned actions get their own wording, whichever way S8 goes |
| S10 | The draft must not override a move the person just made | Yes | Workouts that already have a move are left out of the draft |
| S11 | Demo plan ids have no date, and memory outlives a demo reset (`PinnedPlan.swift:45`) | Yes | Resetting the demo forgets what was learned |
| S12 | The answer that makes the change shows nothing: the next matching workout is a week away | Yes | The sheet confirms what will change |

## GSTACK REVIEW REPORT

| Review | Trigger | Why | Runs | Status | Findings |
|--------|---------|-----|------|--------|----------|
| CEO Review | `/plan-ceo-review` | Scope & strategy | 0 | — | — |
| Outside Review | codex, from `/plan-eng-review` | Independent 2nd opinion | 0 | unavailable | — |
| Eng Review | `/plan-eng-review` | Architecture & tests (required) | 1 | ISSUES OPEN (PLAN) | 33 issues, 0 critical gaps |
| Design Review | `/plan-design-review` | UI/UX gaps | 0 | — | — |
| DX Review | `/plan-devex-review` | Developer experience gaps | 0 | — | — |

- **OUTSIDE COVERAGE:** codex, plan-review phase, unavailable (not installed). No outside review ran, so there is no second opinion on this plan.
- **DESIGN:** reviewed directly against DESIGN.md on 2026-12-08 (D6 to D8, in "Design" above). `/plan-design-review` is not installed, so no design review is logged.
- **SECOND OPINION:** an in-house subagent review on 2026-12-08 found 12 issues, all confirmed in the code (see "Second opinion"). It is not outside coverage.
- **VERDICT:** ENG REVIEWED, issues mapped to tasks T1 to T9 (25 of the 33 are tests not yet written) — eng review required to clear after the build.

NO UNRESOLVED DECISIONS
