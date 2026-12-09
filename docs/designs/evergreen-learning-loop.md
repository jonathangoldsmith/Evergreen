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
- D14 (2026-12-08, Part 2 review): the smaller arrangement. The harness's copy of the intensity rule is an `intensity()` function in `workouts.py`, tested in `test_workouts.py`; the app's is `Model/Intensity.swift` with `IntensityTests.swift`.
- D15 (2026-12-08, Part 2 review): inside the intensity rule, a workout with no effort score is rated from its heart rate on the app's Apple-style scale, on both sides. Training load is unchanged. The founder also asked to "ask the user sometime later their intensity" (R-P2-4).
- D16 (2026-12-08, Part 2 review): the Done sheet asks "How hard did it feel?" when Apple Health has no rating from the person. The answer is kept on the phone as that workout's effort and written to Apple Health, with a new write permission for workout effort.
- D17 (2026-12-08, Part 2 review): on a session the plan eases, the row shows the history's word and the plan's in one line ("usually hard, kept easy"). This amends D8 on eased days only.
- D18 (2026-12-08, Part 2 review): the planner request carries the phone's memory for anyone with uploads allowed, demo people included. The build compares each demo preview with the built-in copy.
- D19 (2026-12-08, Part 2 review): Part 2's regression contract: P6 to P8 preserved and I4 to I6 intended (see R-P2-5), with golden weeks for Jordan, Sam and Alex.
- D20 (2026-12-08, Part 2 review): the harness's `effort()` switches to the Apple-style heart-rate scale for everything in Part 2, so training load agrees on both sides. This widens D15.
- D21 (2026-12-08, Part 2 review): P3 is re-baselined on the D19 golden week recorded with the new scale.
- D23 to D33 (2026-12-09, Part 2 CEO review): scope expansion (D23); added the Lock Screen ask (D24), the felt-vs-guess line (D25), the talk-test cue (D26), the Today card (D27), the word on the Watch (D28) and ratings in Your data (D29); documents approved (D30); a failed rating save shows and retries (D31); an `intensity_rated` analytics event with reworded privacy text (D32); the words use Apple Fitness's bands (D33). See the CEO decision ledger.
- D36 and D37 (2026-12-09, Part 2 eng re-review): the additions keep their planned arrangement (D36); the guess is measured through the history, not an Amplitude event, which supersedes D32 (D37).
- D38 (2026-12-09, Part 2 eng re-review): "Forget ratings" also deletes the effort samples Evergreen saved to Apple Health, so the guess truly falls back.
- D39 (2026-12-09, Part 2 eng re-review): the additions' regression contract, P9 to P12 preserved and I7 to I9 intended, each with a unit test.
- D40 (2026-12-09): ready to implement. Navigation only; the plan is committed on `learning-loop-part2` and the build starts with T13 to T30.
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

### Part 2: the intensity guess (working plan, eng review 2026-12-08; findings P2-F1 to P2-F8 below)
Part 1 merged as #54, so Part 2 is one pull request from `main` on `learning-loop-part2`.

11. `contract/fixtures/intensity.json` (new): cases of (past workouts, planned session, eased or not) to (effort, word, basedOn).
12. The rule, both run against the fixture (D2): an `intensity()` function in `harness/harness/recommend/workouts.py` and `app/Evergreen/Model/Intensity.swift` (D14):
    - Take the person's workouts of the same activity in the last 60 days, each with its effort: HealthKit's score, else from its average heart rate on the app's scale (3 under 135 bpm, 4 for 135 to 149, 5 for 150 to 159, 7 for 160 or over), else 5 (D15). Training load on both sides keeps its own estimate.
    - Use those within 25% of the planned length; with fewer than 3, use all of that activity; with fewer than 3 again, there is no guess.
    - The guess is their median effort, named with Apple Fitness's bands (D33): easy 1 to 3, moderate 4 to 6, hard 7 or over. The planner's own easing (a session of 6 or over eased to at most 4, `workouts.py:207` and `:209`) is a load rule and does not change.
    - A session the plan eases (D17): the rule also returns `eased`. The phone counts a row whose reason says "kept easy"; the harness counts an eased or break-in session (`workouts.py:209`, `:219`). The row then reads "usually hard, kept easy"; with an easy history it reads "likely easy"; with no guess it adds nothing.
13a. Harness (D20): `effort()` (`workouts.py:60`) uses the same Apple-style heart-rate scale for everything (load, the load cap, readiness easing), so the intensity rule and training load share one estimate on both sides. The golden demo weeks are recorded with it, and P3 now checks Jordan's week against its golden file (D21).
13. Harness: each `addWorkout` action from `/workouts/recommend` carries `intensity: { effort, word, basedOn }`. The response lists `actions`, not sessions (`workouts.py:411`).
14. App:
    - `HistoryPayload.Session.effort` is sent (I1, D5). The harness model already accepts it (`models.py:81`); the payload leaves it out today (`HistoryPayload.swift:9`).
    - Change 9 (D12): `PlannerClient.Request.memory`, sent for anyone with uploads allowed, demo people included (D18). It carries `memoryPlannerText`'s text and, as facts, the line of each usual time in effect. The planner text lists the feedback file only as a count (`planner-text.mjs:42`), so without those lines the harness never sees a usual time. The build compares each demo person's preview with the phone's memory against the harness's built-in copy.
    - `AppModel.intensity(for:)` from `model.workouts`. `PlanRow`'s second line gains the muted word ("Run · 45 min · likely moderate"). The change sheet's header and the planner preview (`WeekPlan`, `WeekPlanView`) show the sentence (D8).
    - The sentence never shows an effort number (D8, DESIGN.md "progress is a sentence"): "Likely moderate, like your last 6 runs of about this length." This corrects the example in "The loop", which quoted "averaged effort 5".
14b. The person's own rating (D16): `Workout` notes whether its effort is the person's rating, and `HealthReader.effort` says which score it read. The Done sheet asks "How hard did it feel?" (Easy, Moderate, Hard; closing skips it) when a finished planned workout has no rating of the person's own. The answer (3, 5 or 7) is kept on the phone as that workout's effort and written to Apple Health with `relateWorkoutEffortSample`, after a just-in-time request for write access to workout effort. With access refused, it stays on the phone only. `NSHealthUpdateUsageDescription` (now "Test builds only: adds a month of sample workouts", `project.pbxproj:560`) is rewritten to cover the rating.
14e. The Lock Screen ask (C-X1, D24): after any finished workout with no rating of the person's own and notifications on, `WorkoutObserver` sends one notification, "How hard was your 45-minute run?", with Easy, Moderate and Hard actions (a new category in `NotificationAction.swift`). The answer takes the Done sheet's path; the Health write waits until the app is next open (P7); the Done sheet then skips its question.
14f. Felt against the guess (C-X2, D25): after an answer on the Done sheet, one muted line compares it with the guess made before the workout: "Harder than your usual Thursday run", "Easier than ..." or "About as expected". Nothing shows when there was no guess. The guess is the one the plan showed before the workout, computed from history before that workout.
14g. A cue per word (C-X3, D26): the sentence in the change sheet and the preview adds a talk-test cue: easy "you could talk in full sentences", moderate "in short phrases", hard "only a few words at a time". The row keeps its one word (D8). Wellness wording, checked by `WordingTests`.
14h. A Today card for an unrated workout (C-X4, D27): one answer card for the latest workout from the last 2 days with no rating (from the person, Apple or Evergreen), lowest urgency in the stack, with Easy, Moderate and Hard and a dismiss. It goes away after an answer or a dismiss, and never shows for a workout already answered on the Done sheet or the Lock Screen.
14i. The word on the Watch (C-X5, D28): `WatchState.Run.line` (`app/WatchShared/WatchState.swift:10`) gains "· likely moderate", or "· kept easy" on an eased day, from the same guess as the phone's row. The line wraps on small Watch screens.
14j. Ratings in Your data (C-X6, D29, D38): "What Evergreen has learned" gains "Your ratings: N workouts rated in Evergreen" with "Forget ratings", which deletes the ratings kept on the phone and the effort samples Evergreen saved to Apple Health (it may delete only its own). The guess and training load go back to Apple's data. The footer says "Also removes them from Apple Health."
14k. A rating that fails to save (C-S2-1, D31): `rate` reports failure. The Done sheet and the Today card show "Couldn't save that." with Try again (Part 1's words); a Lock Screen failure is logged in the health category and the workout stays unrated, so the Today card asks later.
14l. Measuring the guess (C-S8-1, D32, reopened by D37): no new analytics event. Each workout in `HistoryPayload` carries its effort (I1) and who rated it (the person, Apple's estimate, or none), so the harness can compare its guesses with real ratings for the outcomes report. The Amplitude rule (`AnalyticsEvent.swift:3`, task T7) and the privacy policy's "no health readings" promise are unchanged; the policy's history list gains effort and who rated it (14c).
14c. Docs: DESIGN.md (the intensity word on the plan row, the Done sheet's question, a Decisions Log row); `harness/INTEGRATION.md` (the request's `memory`, the action's `intensity`); `website/privacy.html` (the history it lists, `privacy.html:57`, gains effort, and the rating written to Apple Health).
14d. Tests (D19, D21): the regression contract in R-P2-5 (P6 to P8, I4 to I6) plus I7, the harness's load on the new scale; golden weeks for Jordan, Sam and Alex in `test_workouts.py`, which P3 now uses; the fixture in pytest and Swift; the rating is asked only without one of the person's own, kept on the phone, written to Health when allowed and kept when not; I1 (effort is sent and the harness uses it); P3 (no memory, the same week); P5 (uploads off, no request); memory only with uploads allowed; no guess, no word.

**Part 2 as built (2026-12-09).** Where the build differs from the items above:
- The Watch word (14i) is on the Watch's today line (`watchTodayLine` in `AppModel+Watch.swift`, through `Intensity.line`), the next Evergreen workout. `WatchState.Run.line` is a training-calendar run, which has no guess, so it is unchanged.
- The Today card (14h) asks about workouts the person did: their Apple Health workouts, and workouts logged in the demo. A demo person's scripted history never asks, so the demo's Today is unchanged (P9). A demo run starting over forgets the ratings of demo workouts; Apple Health workouts keep theirs.
- The Lock Screen ask (14e) covers the person's own Apple Health workouts of 10 minutes or more: the latest that ended in the last 12 hours, once per workout. Demo people get it only from the "Ask on the Lock Screen" beat.
- A rating is one `EffortRating` row per workout (schema V4) and overrides the workout's effort everywhere through `AppModel.rated`, so the guess, training load and `HistoryPayload` read the same value. Each row keeps the ids of the effort samples Evergreen saved in Apple Health, which "Forget ratings" deletes first.
- The memory in change 9 (D18) also sends, as facts without a kind, the profile and rolling lines the planner text shows (`MemoryEngine.factLines`), besides the usual-time lines. The harness reads fixed slots and the load and body facts only from `facts`, and a phone memory replaces its bundled copy, so without them the preview lost its fixed slots. `test_workouts.py` checks each demo week with the memory sent this way against its golden week.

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

# Part 2 eng review record (2026-12-08)

Target: "Part 2: the intensity guess" above (scope gate B, reused from the Part 1 review). Report file: this document. Branch `learning-loop-part2`, from `main` at `1d09fcb` (Part 1 merged as #54).

## Part 2 findings

- P2-F1 `[CRITICAL] (confidence: 9/10) app/Evergreen/Model/TrainingInsights.swift:36` and `harness/harness/recommend/workouts.py:60` — the two sides estimate effort from heart rate differently. The phone: `averageHeartRate >= 160 ? 7 : averageHeartRate >= 150 ? 5 : averageHeartRate >= 135 ? 4 : 3`. The harness: `max(1.0, min(10.0, 1 + (hr - 90) / 10))`. With "the existing heart-rate estimate" on each side, the same history gives two different guesses, and D2's shared fixture cannot pass. Pending.
- P2-F2 `[CRITICAL] (confidence: 8/10) app/Evergreen/Model/HistoryPlan.swift:111` and `workouts.py:207` — the plan can ease a session while the history says hard. The phone's reason reads "Your usual \(day) \(noun), kept easy: your load is up \(percent)%."; the harness sets `s["effort"] = min(s["effort"], 4.0)` and tags it "→ easy". A word from the history median alone could put "likely hard" on a row that says "kept easy". Pending.
- P2-F3 `[INFORMATIONAL] (confidence: 9/10) memory-agent/src/memory/planner-text.mjs:42` — the planner text names the feedback file only as a count (`- feedback.md: N facts`). Change 9 must also send the usual-time lines, or the harness's copy of the rule (`workouts.py:110`) never fires. Correction; the approved behavior (D4, D12) needs it, so no separate choice.
- P2-F4 `[INFORMATIONAL] (confidence: 9/10) app/Evergreen/Agent/HistoryPayload.swift:9` — `Session` has no `effort`; I1 (D5, approved) adds it. Work the approval needs; no choice.
- P2-F5 `[INFORMATIONAL] (confidence: 9/10) workouts.py:207` — the plan cited the cut-offs at `workouts.py:170`, which is `keep_in_range`. Factual correction, made in change 12.
- P2-F6 `[INFORMATIONAL] (confidence: 9/10) workouts.py:411` — the response has `actions`, and `WeekPlan.swift` decodes `actions`; "each session carries intensity" becomes each `addWorkout` action. Factual correction, made in change 13.
- P2-F7 `[INFORMATIONAL] (confidence: 7/10) app/Evergreen/Model/AppModel.swift:249` — the request carries history only `if persona.key.isReal, mayUpload`. The plan does not say whether a demo person's memory is sent too. Sending it replaces the harness's bundled copy for that person (`harness/harness/data/__init__.py:83`), so the demo's preview can change. Pending.
- P2-F8 `[INFORMATIONAL] (confidence: 9/10) "The loop" diagram` — its example sentence "averaged effort 5" shows a number, against D8 and DESIGN.md ("progress is a sentence, never a ring or chart"). Correction, made in change 14.

## Part 2 reality rows

| Premise | Claim | Receipt | Verdict |
| --- | --- | --- | --- |
| 1 | The history payload has no effort | `HistoryPayload.swift:9` | true |
| 2 | The harness model accepts effort | `harness/harness/models.py:81` | true |
| 3 | The heart-rate fallbacks differ | `TrainingInsights.swift:36`, `workouts.py:60` | true |
| 4 | The planner text lists feedback as a count | `planner-text.mjs:42` | true |
| 5 | The harness eases at 6 or over, to 4 | `workouts.py:207`, `:209` | true |
| 6 | The phone's reason can say "kept easy" | `HistoryPlan.swift:111` | true |
| 7 | The response key is `actions` | `workouts.py:411` | true |
| 8 | The phone reads 60 days of workouts | `HealthReader.swift:3` | true |
| 9 | Swift tests read shared fixtures by path | `GuardrailFixtureTests.swift:31` | true |
| 10 | `memoryPlannerText` is in the bundle | `memory-agent/src/phone/entry.mjs:110` | true |
| 11 | A demo person's history covers 60 days | not checked | unverified |

- REALITY: premise-table finding 11 premises, 10 with receipts; unverified=1 (a demo person's history length) `app/Evergreen/Agent/HistoryPayload.swift:9`
- REALITY: already-done pass `origin/main` since 2026-12-07 has only Part 1 (#54) and #53; nothing mentions intensity `harness/harness/recommend/workouts.py:60`
- REALITY: surface-check pass `POST /workouts/recommend` (`harness/api/index.py:212`) and `memoryPlannerText` (`memory-agent/src/phone/entry.mjs:110`) exist
- REALITY: binding-decisions pass D1, D2, D5 (I1), D8 and D12 hold in the working plan; no recorded decisions on the branch `docs/designs/evergreen-learning-loop.md:12`
- REALITY: numbers finding the cut-offs 4 and 6 are [measured: `harness/harness/recommend/workouts.py:207`]; 60 days, 25% and 3 sessions are [estimated] proposals from D1 planning; file counts are [estimated] `harness/harness/recommend/workouts.py:207`
- REALITY: deferred-asks pass no linked issue; the founder's ask in D1 (a good intensity guess from fitness data) is the whole of Part 2 `docs/designs/evergreen-learning-loop.md:12`
- REALITY: pr-count pass one pull request (D3's three parts; Part 1 merged) `docs/designs/evergreen-learning-loop.md:14`

## Part 2 scope challenge

- What already exists: the effort per workout on both sides (`TrainingInsights.load`, `workouts.py:effort`), the usual effort per weekday in the harness (`usual_week`, `workouts.py:154`, never returned), `memoryPlannerText` in the bundle, the shared-fixture pattern (`guardrail.json`, `preferences.json`).
- Search check: no new architectural pattern; the shared fixture has two precedents. Search not needed.
- TODOS: nothing blocks Part 2; nothing in TODOS.md names intensity.
- Complexity [estimated]: original arrangement 18 files (5 new: `intensity.json`, `intensity.py`, `test_intensity.py`, `Intensity.swift`, `IntensityTests.swift`), 2 new modules. Over the gate (8 files, 2 modules).
- Scope record: feature answers: none proposed (no cuts); structure: B, Smaller arrangement (D14, answered 2026-12-08); accepted scope: changes 11 to 16 as written, with the harness rule as `intensity()` in `workouts.py` tested in `test_workouts.py`, 16 files [estimated] and 1 new module (`Intensity`); pending remedies: P2-F1, P2-F2, P2-F7.
- Scope Challenge result: scope accepted as-is (a smaller arrangement that keeps the scope).
- Pending remedies resolved: P2-F1 by D15, P2-F2 by D17, P2-F7 by D18. New scope from the founder: R-P2-4 by D16 (the rating question, also written to Apple Health), so the Scope Challenge result becomes: scope widened by D16, no reductions.

## Part 2 decision ledger

### R-P2-1: the heart-rate fallback inside the intensity rule
Finding: P2-F1, CRITICAL, confidence 9/10, `app/Evergreen/Model/TrainingInsights.swift:36` and `harness/harness/recommend/workouts.py:60`, reviewer: eng review (Part 2).
Plan baseline: change 12 says "HealthKit's score, else the existing heart-rate estimate", which is a different estimate on each side; D2 (approved) requires the same rule on both, pinned by a shared fixture.
Runtime evidence: every bundled demo workout has a heart rate and no effort score, on both sides (`harness/harness/data/personas/jordan.json` 27 of 27, `app/Evergreen/Resources/Personas/jordan.json` 27 of 27; Alex 19 of 19, Sam 8 of 8). At 140 bpm the phone gives 4 (`TrainingInsights.swift:37`) and the harness 6.0 (`workouts.py:64`). The harness's estimate also feeds its load (`workouts.py:71`) and its readiness easing at 6 or over (`workouts.py:207`).
Comparison grid:

| Choice | Current | A | B | C |
| --- | --- | --- | --- | --- |
| R-P2-1 heart-rate fallback in the intensity rule | different per side, pending | Apple-style scale (3, 4, 5, 7; 5 with no heart rate) inside the rule, both sides | the same scale, and the harness's `effort()` switches to it everywhere | none: only workouts with HealthKit's score count |
| Harness training load and readiness easing | linear estimate (`workouts.py:60`) | unchanged | changes for every workout without a score, all demo weeks included | unchanged |
| Phone training load | Apple-style scale (`TrainingInsights.swift:36`) | unchanged | unchanged | unchanged |
| Demo people get a guess | not built | yes, on both sides | yes, on both sides | no, on either side |
| D14 structure | approved, Smaller arrangement | unchanged | unchanged | unchanged |
| R-P2-2 eased sessions | pending | pending | pending | pending |
| R-P2-3 whose memory is sent | pending | pending | pending | pending |

Question D15:
D15 — When a past workout has no effort score, how should the intensity guess rate it?

Project: Evergreen learning loop, Part 2 (docs/designs/evergreen-learning-loop.md, on branch learning-loop-part2).

ELI10: The guess looks at how hard your past runs felt. Apple Watch usually gives each workout an effort score from 1 to 10. When a workout has none, each side estimates it from your average heart rate, but the app and the harness do it differently: at 140 bpm the app says 4 (easy) and the harness says 6 (hard). Every demo workout (Jordan, Sam, Alex) has only a heart rate, so with no fix the row and the preview would disagree for every demo person.

Stakes: D2 says both sides use the same rule and a shared test proves it. That test cannot pass until one heart-rate estimate is chosen. Changing the harness's estimate everywhere also changes its training-load numbers and when it eases a session, which the plan keeps out of scope until it has its own check.

Recommendation: A because it makes the two sides agree on the guess without touching either side's training load, and the scale is the one the app already uses, Apple's own.

Pros / cons:
A) ✅ one guess on both sides, demo people included, and no load numbers move ❌ the harness keeps two heart-rate estimates: one for load, one inside the intensity rule
B) ✅ one heart-rate estimate per side and the same on both ❌ every demo week's load, caps and "→ easy" tags shift in the preview, and that needs its own before-and-after check
C) ✅ the simplest rule, with no estimate at all ❌ no guess for any demo person and none for people whose workouts have no score

Net: A gets the agreement D2 asks for at the cost of a second, small estimate in the harness; B is a bigger change to the planner; C drops the guess where it is most visible.

The options differ in kind (approach), so no completeness score.
Header: HR fallback
Options:
A) Apple scale in the rule (recommended)
Inside the intensity rule only, a workout with no score is rated from its average heart rate on the app's existing scale: 3 under 135 bpm, 4 for 135 to 149, 5 for 150 to 159, 7 for 160 or over, and 5 with no heart rate. Both sides, pinned by the fixture. Training load on both sides is unchanged. Human ~2h / CC ~10 min. Low risk; the harness carries a second estimate, named for the rule.
B) Harness switches everywhere
The same scale, and the harness's `effort()` adopts it for everything, so load, caps and readiness easing use it too. Human ~1 day / CC ~1h with a before-and-after check of the demo weeks. Medium risk: every demo preview shifts, and P3's baseline week must be re-recorded.
C) Scored workouts only
The rule counts only workouts with HealthKit's score; with fewer than 3, no guess. Human ~1h / CC ~5 min. Low risk, but no demo person ever shows a guess, and neither does anyone whose workouts lack a score.

State: approved
Actual answer: A, Apple scale in the rule (D15, 2026-12-08), in the founder's words "lets use the apple scale but also ask the user sometime later their intensity". The second half is a new choice, R-P2-4.
Accepted scope: inside the intensity rule only, on both sides and pinned by the fixture, a workout with no effort score is rated from its average heart rate: 3 under 135 bpm, 4 for 135 to 149, 5 for 150 to 159, 7 for 160 or over, and 5 with no heart rate. Training load on both sides is unchanged.
History: none


### R-P2-4: asking the person how hard a workout felt
Finding: new request in the D15 answer ("also ask the user sometime later their intensity"), reviewer: the founder. Related code: `app/Evergreen/Health/HealthReader.swift:63` (the person's own rating, else Apple's estimate), `app/Evergreen/Views/Done/DoneSheet.swift:6`.
Plan baseline: not in the plan. The guess reads only HealthKit's score or the heart-rate fallback (D15).
Runtime evidence: `HealthReader.effort` already prefers the person's own rating (`workoutEffortScore`) over Apple's estimate (`estimatedWorkoutEffortScore`) but returns one number, so the app cannot tell which it has (`Workout.effort`, `Contract.swift:55`). Apple Watch asks for that rating after a workout. The app reads Apple Health and never writes to it outside the debug sample data (`HealthSampleData.swift:26`). The Done sheet shows after a planned workout is found done, with one "Nice" button (`DoneSheet.swift:26`).
Comparison grid:

| Choice | Current | A | B | C |
| --- | --- | --- | --- | --- |
| R-P2-4 ask how hard it felt | never | in Part 2, on the Done sheet | in Part 2, on the Done sheet | not in Part 2; a TODO for a later part |
| Who is asked | nobody | only when the workout has no rating of the person's own | only when the workout has no rating of the person's own | nobody yet |
| Answers | none | Easy, Moderate, Hard, or close without answering | Easy, Moderate, Hard, or close without answering | none |
| Where the answer is kept | nowhere | on the phone, as that workout's effort (3, 5 or 7) | on the phone, and written to Apple Health as the workout's effort | nowhere |
| New Apple Health permission | none | none | write access to workout effort | none |
| Effect | none | the guess, training load and the harness (through I1) use the answer for that workout | the same, and Apple Fitness and other apps see it | none |
| Files [estimated] | 16 (D14) | about 20 | about 21 | 16 plus TODOS.md |
| D15 heart-rate fallback | approved, A | unchanged | unchanged | unchanged |
| R-P2-2 eased sessions | pending | pending | pending | pending |
| R-P2-3 whose memory is sent | pending | pending | pending | pending |

Question D16:
D16 — How and when should Evergreen ask how hard a workout felt?

Project: Evergreen learning loop, Part 2 (docs/designs/evergreen-learning-loop.md, on branch learning-loop-part2).

ELI10: You asked for the guess to also learn from the person. Apple Watch already asks "how hard was it?" after a workout, and the app already reads that answer first. Some workouts never get one: no watch, a skipped prompt, or a manual entry. Evergreen can ask for just those, on the "Done" screen it already shows after a planned workout: Easy, Moderate or Hard. The answer then counts as that workout's effort, which makes the next guess the person's own.

Stakes: the person's answer is a fact they gave, so it is the best input the guess can have. It also counts in training load for that workout, as Apple's rating does. Writing it to Apple Health would need a new permission prompt.

Recommendation: A because it asks only when Apple has no answer from the person, keeps the answer on the phone with no new permission, and feeds the guess, the load and the harness the same way Apple's own rating does.

Pros / cons:
A) ✅ the guess learns from the person, no double asking for watch users, no new permission ❌ Part 2 grows by about 4 files, and the rating lives only in Evergreen
B) ✅ the same, and the rating also shows in Apple Fitness and other apps ❌ a new Apple Health write permission to ask for and explain
C) ✅ Part 2 stays as planned ❌ the guess keeps learning from Apple's data only until a later part

Net: A adds the person's own answer to the guess at a small cost and no new permission.

Completeness: A 9/10 (the ask, the store and its use, with tests), B 9/10 (the same plus the Health write), C 5/10 (deferred).
Header: Effort ask
Options:
A) Done sheet, kept on phone (recommended)
In Part 2. After a planned workout, when Apple Health has no rating from the person, the Done sheet asks "How hard did it feel?" with Easy, Moderate and Hard; closing it skips the question. The answer is kept on the phone as that workout's effort (3, 5 or 7 on the same scale), so the guess, training load and the harness's history use it. `HealthReader` notes which kind of score it read. About 4 more files. Human ~1 day / CC ~45 min. Low risk.
B) Done sheet, also in Health
As A, and the answer is also written to Apple Health as the workout's effort score, which needs a new write permission for workout effort with its own explanation. About 5 more files. Human ~1.5 days / CC ~1h. Medium risk: one more permission prompt.
C) Later, as a TODO
Part 2 stays as planned. TODOS.md gets the question for a later part. Human ~5 min / CC ~2 min. No risk now; the guess learns only from Apple's data until then.

State: approved
Actual answer: B, Done sheet, also in Health (D16, 2026-12-08).
Accepted scope: in Part 2. After a planned workout, when Apple Health has no rating from the person, the Done sheet asks "How hard did it feel?" with Easy, Moderate and Hard; closing it skips the question. The answer is kept on the phone as that workout's effort (3, 5 or 7) and also written to Apple Health as the workout's effort score, which needs write access to workout effort with its own explanation. The guess, training load and the harness's history use it. `HealthReader` notes which kind of score it read.
History: none


### R-P2-2: the word on a session the plan eases
Finding: P2-F2, CRITICAL, confidence 8/10, `app/Evergreen/Model/HistoryPlan.swift:111` and `harness/harness/recommend/workouts.py:207`, reviewer: eng review (Part 2).
Plan baseline: change 12 makes the guess the median effort of similar past workouts, with nothing about the plan's own easing.
Runtime evidence: the phone's reason reads "Your usual \(day) \(noun), kept easy: your load is up \(percent)%." when the load is up 10% or more (`HistoryPlan.swift:110`). The harness caps an eased session with `s["effort"] = min(s["effort"], 4.0)` and tags it "→ easy" (`workouts.py:209`), and does the same for a break-in run (`workouts.py:219`). Neither side passes that to a guess today.
Comparison grid:

| Choice | Current | A | B | C |
| --- | --- | --- | --- | --- |
| R-P2-2 word on an eased session | not built | at most easy (effort capped at 4), on both sides | the history's word, with "kept easy" next to it ("usually hard, kept easy") | the history's word only |
| Phone signal for "eased" | none | the row's reason says "kept easy" (`HistoryPlan.swift:110`) | the same | none |
| Harness signal for "eased" | none | the session was eased or is a break-in run (`workouts.py:209`, `:219`) | the same | none |
| Fixture | not built | cases carry `eased` | cases carry `eased` | no `eased` field |
| Row can say "likely hard" under "kept easy" | n/a | no | no | yes |
| D15 heart-rate fallback | approved, A | unchanged | unchanged | unchanged |
| D16 rating question | approved, B | unchanged | unchanged | unchanged |
| R-P2-3 whose memory is sent | pending | pending | pending | pending |

Question D17:
D17 — When the plan eases a workout, what should its intensity word say?

Project: Evergreen learning loop, Part 2 (docs/designs/evergreen-learning-loop.md, on branch learning-loop-part2).

ELI10: The guess comes from how hard similar past workouts felt. But the plan sometimes tells you to take one easy: the app's row can already say "Your usual Wednesday run, kept easy: your load is up 12%", and the harness eases a session after a poor night or for new shoes. If your past Wednesday runs were hard, a guess from history alone would put "likely hard" right under "kept easy".

Stakes: one row giving two opposite messages makes both look wrong. The rule needs one line about eased sessions, on both sides, in the shared fixture.

Recommendation: A because the guess is meant to say how intense the workout will be, and when the plan eases it, it will be easy. This is what the harness already does to its own effort number.

Pros / cons:
A) ✅ the row never contradicts itself, and it matches the harness's existing easing ❌ the history's own word is hidden on eased days
B) ✅ shows both what is usual and what is planned ❌ a longer line on the row, and D8 keeps the row to one muted word
C) ✅ the simplest rule ❌ "likely hard" can sit under "kept easy"

Net: A keeps one clear word per row at the cost of hiding the history on eased days, where it matters least.

The options differ in kind (approach), so no completeness score.
Header: Eased days
Options:
A) Eased means easy (recommended)
On both sides, a session the plan eases is at most easy: its guess is capped at 4. The phone counts a row whose reason says "kept easy"; the harness counts an eased or break-in session. The fixture's cases carry `eased`. The sentence says why: "Likely easy: kept easy while your load is up." Human ~2h / CC ~10 min. Low risk.
B) Both, in one line
The row shows the history's word and the plan's: "usually hard, kept easy". The fixture carries `eased`. Human ~3h / CC ~15 min. Low risk, but it changes D8's one muted word into a phrase.
C) History only
The word comes from history alone, eased or not. Human ~0 / CC ~0. Low build risk, but the row can contradict its own reason.

State: approved
Actual answer: B, Both, in one line (D17, 2026-12-08).
Accepted scope: on both sides the rule returns the history's guess and whether the plan eases the session (the phone: a row whose reason says "kept easy"; the harness: an eased or break-in session). The fixture's cases carry `eased`. On an eased session the row's line shows the history's word and the plan's, "usually hard, kept easy", which widens D8's one muted word on eased days only. Reading of the option for two edge cases (open to the founder's correction): when the history's word is already easy, the row shows "likely easy"; with no history guess, the row adds nothing, since its reason already says "kept easy".
History: none


### R-P2-3: whose memory the planner request carries
Finding: P2-F7, INFORMATIONAL, confidence 7/10, `app/Evergreen/Model/AppModel.swift:249`, reviewer: eng review (Part 2).
Plan baseline: change 9 (D12) sends the memory with the planner request when uploads are allowed; it does not say for whom.
Runtime evidence: the request carries history only `if persona.key.isReal, mayUpload` (`AppModel.swift:249`). When a request carries memory, the harness uses it instead of its bundled copy for that person (`harness/harness/data/__init__.py:83`), so a demo person's preview would follow the phone's memory. A demo person's learning is forgotten when their run starts over (Part 1, S11). The harness places workouts on whole hours, so its preview often does not show a learned time (S6).
Comparison grid:

| Choice | Current | A | B |
| --- | --- | --- | --- |
| R-P2-3 memory in the planner request | never sent | real people only, with uploads allowed, like history | everyone, with uploads allowed |
| A demo person's preview | the harness's bundled memory | unchanged | the phone's memory for that person |
| A real person's preview | the bundled copy is not theirs; no memory | their memory, so a usual time can reach the preview | their memory, so a usual time can reach the preview |
| P5, uploads off | nothing leaves | unchanged | unchanged |
| D15, D16, D17 | approved | unchanged | unchanged |

Question D18:
D18 — Whose memory should the planner request carry?

Project: Evergreen learning loop, Part 2 (docs/designs/evergreen-learning-loop.md, on branch learning-loop-part2).

ELI10: Part 2 starts sending what Evergreen has learned on the phone to the harness's planner, so its "Next 7 days" preview can follow a usual time too. The app already sends a real person's Apple Health history only for real people who allowed uploads. For the demo people (Jordan, Sam, Alex), the harness has its own built-in copy of their memory. Sending the phone's copy would replace it.

Stakes: the demo's preview is scripted around the built-in copy, and a demo person's learning is forgotten every new day anyway. A real person gains the most: today the harness has no memory of theirs at all.

Recommendation: A because it follows the rule the app already uses for history, keeps the demo previews as scripted, and gives real people the full benefit.

Pros / cons:
A) ✅ the demo stays as scripted, the same rule as history, real people get the benefit ❌ a learned time never reaches a demo person's preview
B) ✅ a demo can show a learned time in the preview ❌ the demo's preview can drift from its script, and the harness rarely shows the learned time anyway (whole hours, S6)

Net: A keeps one rule for everything that leaves the phone and protects the demo.

The options differ in kind (who), so no completeness score.
Header: Memory sent
Options:
A) Real people only (recommended)
The planner request carries the memory (the planner text and the usual-time lines) only for a real person with uploads allowed, the same rule as history (`AppModel.swift:249`). Demo previews keep the harness's built-in copy. Human ~1h / CC ~5 min. Low risk.
B) Everyone, uploads allowed
The request carries the memory for anyone with uploads allowed, demo people included, so their previews follow the phone's memory instead of the built-in copy. Human ~1h / CC ~5 min plus a check of the demo previews. Medium risk: the scripted demo preview can change.

State: approved
Actual answer: B, Everyone, uploads allowed (D18, 2026-12-08).
Accepted scope: the planner request carries the memory (the planner text and the usual-time lines) for anyone with uploads allowed, demo people included, so their previews follow the phone's memory instead of the harness's built-in copy. The build checks each demo person's preview (Jordan, Sam, Alex) with the phone's memory against the built-in copy and records what changes.
History: none


### R-P2-5: Part 2's regression contract
Finding: test review, CRITICAL, confidence 8/10, reviewer: eng review (Part 2). Part 2 changes behavior people already see: the Done sheet (`DoneSheet.swift:26`), training load for a rated workout (`TrainingInsights.swift:51`), a new Apple Health permission, and the demo previews (D18).
Plan baseline: D5 (approved) preserves P1 to P5 and intends I1 to I3. Nothing covers the Part 2 additions.
Runtime evidence: `StorageV3Tests`, `PlannerClientTests`, `ConsentTests`, `TodayRangeTests` and `test_workouts.py` cover today's behavior; none asserts it against these changes.
Comparison grid:

| Choice | Current | A | B |
| --- | --- | --- | --- |
| R-P2-5 Part 2 contract | none | P6 to P8 preserved, I4 to I6 intended, each with its test | the same, and I5 is pinned by golden weeks for Jordan, Sam and Alex |
| I5 proof (demo previews, D18) | none | the build records each demo week's difference in the pull request | a golden-file test per demo person, which fails on any later drift |
| D5 P1 to P5, I1 to I3 | approved | carried | carried |
| D15 to D18 | approved | unchanged | unchanged |

Preserve:
- P6. A Done sheet for a workout the person already rated is as today: no question, "Nice" closes it. Assert: a completion whose workout carries the person's own rating shows no question.
- P7. No Apple Health write prompt until the person answers the question; someone who never answers never sees it. Assert: a fake store records no authorization request through onboarding, a tick and a Done sheet closed without an answer.
- P8. An unrated workout's training load is unchanged. Assert: `TrainingInsights` for a history with no ratings is identical before and after.

Intended changes:
- I4. A rating from the Done sheet becomes that workout's effort: the guess, training load and the history payload use it (D16).
- I5. With uploads allowed, a demo person's preview uses the phone's memory instead of the harness's built-in copy (D18).
- I6. The plan row's second line gains the word, and on an eased day "usually …, kept easy" (D8, D17).

Question D19:
D19 — What must stay the same when Part 2 ships, and how hard should the demo previews be pinned?

Project: Evergreen learning loop, Part 2 (docs/designs/evergreen-learning-loop.md, on branch learning-loop-part2).

ELI10: Part 2 touches screens people already use: the Done screen, the training-load numbers, a new Apple Health permission and the demo's "Next 7 days" preview. Before building, we list what must not change (P6 to P8), what is meant to change (I4 to I6), and a test for each line. One line needs your call: how firmly to pin the demo previews that your D18 answer lets change.

Stakes: without the list, a change to the Done screen or to load could ship unnoticed. For the demo previews, a written comparison in the pull request shows today's change; a golden test also catches any later drift before a demo.

Recommendation: B because the demo is shown live, the golden weeks cost about 20 more minutes to build, and they catch drift that a one-time comparison cannot.

Pros / cons:
A) ✅ the full contract, with a written comparison of each demo week in the pull request ❌ a later change to the demo previews would go unnoticed
B) ✅ the same, and any later change to a demo preview fails a test ❌ an intended change to a demo week means updating its golden file

Net: B makes the demo previews as safe as the rest of the contract for a small extra cost.

Completeness: A 8/10 (every line tested; the demo weeks checked once), B 10/10 (every line tested, the demo weeks pinned).
Header: Regression
Options:
A) Approve, compare demos once
Preserve P6 to P8 and accept I4 to I6, each with the test named above, on top of D5's contract. For I5, the pull request records each demo person's preview with the phone's memory against the built-in copy. Human ~1 day / CC ~30 min. Low risk; a later drift in a demo preview is caught only on screen.
B) Approve, pin demo weeks (recommended)
The same contract, and I5 gets a golden-file test in `test_workouts.py`: Jordan's, Sam's and Alex's weeks with the phone's memory are saved and compared on every run. Human ~1 day / CC ~50 min. Low risk; an intended change to a demo week means regenerating its golden file.

State: approved
Actual answer: B, Approve, pin demo weeks (D19, 2026-12-08).
Accepted scope: preserve P6 to P8 and accept I4 to I6, each with its test, on top of D5's P1 to P5 and I1 to I3. I5 gets a golden-file test in `test_workouts.py`: Jordan's, Sam's and Alex's weeks with the phone's memory are saved and compared on every run.
History: none


### R-P2-6: TODO, one heart-rate effort scale for training load
Finding: deferred by D15, reviewer: eng review (Part 2). `harness/harness/recommend/workouts.py:60` (linear) against `app/Evergreen/Model/TrainingInsights.swift:36` (Apple-style).
Plan baseline: D15 keeps each side's training load on its own estimate; only the intensity rule shares the Apple-style scale.
Runtime evidence: at 140 bpm the harness counts effort 6.0 and the phone 4, and every bundled demo workout has only a heart rate (R-P2-1). The harness's estimate feeds `signals` (`workouts.py:71`), `usual_week` (`:154`), the load cap and readiness easing (`:207`).
Proposed TODO (TODOS.md, new section "Learning loop follow-ups"):

    ### One heart-rate effort scale for training load
    **What:** The harness's `effort()` uses the phone's Apple-style heart-rate scale, so training load agrees on both sides for workouts without an effort score.
    **Why:** At 140 bpm the harness counts 6 and the phone 4, so loads, caps and easing differ for every heart-rate-only workout, which is every demo workout.
    **Context:** D15 kept load out of Part 2 (the scale is shared only inside the intensity rule). Changing `effort()` (`workouts.py:60`) moves `signals`, `usual_week`, the load cap and readiness easing. Start by running Part 2's golden demo weeks (D19) with the new scale and reading the differences.
    **Effort:** M
    **Priority:** P3
    **Depends on:** Part 2 (the golden demo weeks)

Comparison grid:

| Choice | Current | A | B | C |
| --- | --- | --- | --- | --- |
| R-P2-6 the load scale follow-up | not recorded | added to TODOS.md as P3 | not recorded | built in Part 2 (reopens D15's load boundary) |
| D15 heart-rate fallback | approved, A | unchanged | unchanged | widened: the harness's load also changes |
| D19 golden demo weeks | approved, B | unchanged | unchanged | the golden weeks are recorded with the new load |

Question D20:
D20 — Should the plan record a follow-up to put training load on one heart-rate scale?

Project: Evergreen learning loop, Part 2 (docs/designs/evergreen-learning-loop.md, on branch learning-loop-part2).

ELI10: Your D15 answer gave the intensity guess one shared heart-rate scale, but left training load alone. So the app and the harness still count load differently for workouts with only a heart rate (140 bpm is 4 on the phone and 6 in the harness), and every demo workout is like that. This is a note for later, so it is not forgotten.

Stakes: no change to Part 2 unless you pick C. Without a note, the mismatch stays invisible until a load number looks wrong in a demo.

Recommendation: A because the mismatch is real but Part 2 does not need it fixed, and the golden demo weeks from D19 make the later change safe to check.

Pros / cons:
A) ✅ recorded with its context, safe to do after Part 2 ❌ the two loads stay different until then
B) ✅ nothing to track ❌ the mismatch is easy to forget
C) ✅ fixed now ❌ reopens D15: the harness's load, caps and easing change in this pull request

Net: A keeps Part 2 as decided and leaves a clear starting point for the fix.

The options differ in kind (when), so no completeness score.
Header: Load scale
Options:
A) Add to TODOS.md (recommended)
TODOS.md gets the item above as P3 in a new "Learning loop follow-ups" section. Part 2 is unchanged. Human ~5 min / CC ~2 min. No risk now.
B) Skip
No note. Part 2 is unchanged. No cost; the mismatch is undocumented outside this plan.
C) Build it in Part 2
The harness's `effort()` switches to the Apple-style scale in this pull request, and the golden demo weeks are recorded with it. Human ~1 day / CC ~1h. Medium risk: the preview's loads, caps and easing change for every heart-rate-only workout.

State: approved
Actual answer: C, Build it in Part 2 (D20, 2026-12-08).
Accepted scope: in this pull request the harness's `effort()` (`workouts.py:60`) uses the Apple-style heart-rate scale (3 under 135 bpm, 4 for 135 to 149, 5 for 150 to 159, 7 for 160 or over, 5 with no heart rate) for everything: load, the load cap and readiness easing. The golden demo weeks (D19) are recorded with it. This widens D15: the harness's load changes for every heart-rate-only workout, and the intensity rule needs no separate estimate in the harness (P2-A2 resolved). Conflict with D5's P3 ("Jordan's offline week is identical before and after"): settled by R-P2-7.
History: none


### R-P2-7: P3's baseline after D20
Finding: conflict between approved answers, reviewer: eng review (Part 2). D5 preserves P3: "`/workouts/recommend` without `memory` returns the same sessions, ids and times. Assert: Jordan's offline week is identical before and after." D20 changes the harness's `effort()` for every heart-rate-only workout, and all of Jordan's are (`harness/harness/data/personas/jordan.json`, 27 of 27), so his week's loads, caps and easing, and so possibly its session lengths, change.
Plan baseline: P3 approved in D5; D20 approved; the D19 golden weeks approved.
Runtime evidence: `effort()` feeds `signals` (`workouts.py:71`), `usual_week` (`:154`), the load cap trim (`:230`) and readiness easing (`:207`), which set session minutes.
Comparison grid:

| Choice | Current | A | B |
| --- | --- | --- | --- |
| R-P2-7 P3's baseline | Jordan's week before Part 2 | the D19 golden week with the new scale; P3 then means "without memory, the week matches its golden file" | Jordan's week before Part 2, unchanged |
| D20 harness scale in Part 2 | approved, C | kept | moved back to a TODO (A of D20), since it cannot keep P3 |
| D19 golden demo weeks | approved, B | recorded with the new scale | recorded with today's scale |

Question D21:
D21 — The new load scale changes Jordan's preview week, which an earlier rule promised would stay identical. Which wins?

Project: Evergreen learning loop, Part 2 (docs/designs/evergreen-learning-loop.md, on branch learning-loop-part2).

ELI10: Back in D5 we promised that, with no memory sent, the harness would plan Jordan's week exactly as before. Your D20 answer changes how the harness counts effort for heart-rate-only workouts, and all of Jordan's are, so his week's load numbers, and maybe some session lengths, will change. Both cannot hold.

Stakes: this decides what the regression test protects. With A, the test checks Jordan's week against the new golden file from D19, so later drift is still caught. With B, the old week stays protected and the load change waits.

Recommendation: A because D20 chose the change on purpose and D19's golden weeks already pin the new week, so nothing goes unprotected.

Pros / cons:
A) ✅ D20 ships as chosen, and the golden week still catches any later drift ❌ Jordan's preview week changes once, on purpose
B) ✅ Jordan's week stays exactly as it is ❌ D20 goes back to a TODO, and the two loads keep disagreeing

Net: A keeps your D20 choice and moves P3's check onto the new golden week.

The options differ in kind (which rule wins), so no completeness score.
Header: P3 vs D20
Options:
A) New golden week (recommended)
P3 is re-baselined: without memory, Jordan's week must match its D19 golden file, recorded with the new scale. D20 ships in Part 2. Human ~0 extra / CC ~5 min. Low risk; the week changes once, on purpose, and is pinned after.
B) Keep the old week
P3 stays as approved. D20 becomes the TODO from its option A, and the harness keeps its current scale in Part 2. Human ~0 / CC ~0. No risk to the preview; the load mismatch stays.

State: approved
Actual answer: A, New golden week (D21, 2026-12-08).
Accepted scope: P3 is re-baselined: without memory, Jordan's week must match its D19 golden file, recorded with the new scale. D20 ships in Part 2.
History: P3 as approved in D5 ("Jordan's offline week is identical before and after"), superseded for the harness's scale change only.


Approval readiness: PASS. Checked R-P2-1 (D15, A), R-P2-4 (D16, B), R-P2-2 (D17, B), R-P2-3 (D18, B), R-P2-5 (D19, B), R-P2-6 (D20, C) and R-P2-7 (D21, A); the structure in the scope record (D14, Smaller arrangement). D5's contract carries forward with P3 re-baselined (D21). P2-F3 to P2-F6, P2-F8, P2-A1 to P2-A4 and P2-C1 to P2-C3 are corrections or work the approved answers need.

## Part 2 architecture

```
 PHONE                                                      HARNESS
 model.workouts (Health 60 d, logged, ratings)              history (with effort, I1) + memory (D18)
      │                                                          │
      ▼                                                          ▼
 Intensity.guess(workouts, activity, minutes,               intensity(ws, activity, minutes, now, eased)
                 eased: HistoryPlan.keptEasy(item), now)    eased = readiness ease or break-in (:209, :219)
      │  → { effort, word, basedOn, eased } or nil               │  → action["intensity"] = { effort, word, basedOn, eased }
      ▼                                                          ▼
 PlanRow second line ("· likely moderate",                  WeekPlan.Session.intensity (optional)
   "· usually hard, kept easy")                                  │
 ChangeWorkoutSheet header sentence ◄──── Intensity.sentence ───┘ WeekPlanView sentence
                         (one copy of the words, in Swift)

 RATING (D16)
 completion with no rating of the person's own ─► DoneSheet "How hard did it feel?" Easy | Moderate | Hard | close
      │ answer (3, 5, 7)
      ├─► EffortRating (SwiftData, schema V4) ─► Workout.effort for that workout (guess, load, history payload)
      └─► first answer: request write access to workout effort ─► relateWorkoutEffortSample
                                                    refused or failed: the local rating stays
 PLANNER REQUEST
 mayUpload ─► memory = memoryPlannerText text + usual-time lines as facts (anyone, D18); history with effort (real people)
           bundle call fails ─► the request goes without memory
```

Two shapes for the new `Intensity` boundary:

- Shape 1 (picked): a pure function over the history, `Intensity.guess(...)`, called when a row, the sheet or the preview needs it. It hides the 60-day window, the 25% length band, the fallbacks, the median and the cut-offs behind one call, and the sentence behind `sentence`.
- Shape 2: `HistoryPlan` stores an intensity on each `PlanItem`. `PlanItem` is a contract type sent in the `/tick` snapshot (`Contract.swift:36`), so this leaks a display value into the wire format, and learned or agent moves would need to carry it. Rejected.

Red flags:

- P2-A1 `[INFORMATIONAL] (confidence: 9/10) app/Evergreen/Model/HistoryPlan.swift:110` — information leakage: the phone's "eased" signal must not match the reason's text. `HistoryPlan` gets one predicate, `keptEasy`, which both `reason(for:)` and the intensity read (`entry.focus == .easy && insights.loadChange >= 0.10`, today at `HistoryPlan.swift:110`). Work D17 needs; no choice.
- P2-A2 `[INFORMATIONAL] (confidence: 8/10) harness/harness/recommend/workouts.py:60` — two ways to do one task: with D15 alone the harness would keep its linear estimate for load and add the Apple-style one for the guess. Resolved by D20: `effort()` itself switches to the Apple-style scale, so each side has one estimate. On the phone, the rule calls `TrainingInsights.estimatedEffort` (`TrainingInsights.swift:36`) rather than a copy.
- P2-A3 `[INFORMATIONAL] (confidence: 8/10) app/Evergreen/Model/Storage/EvergreenSchemaV3.swift:7` — the rating needs storage: a new `EffortRating` model (workout id, effort, when) in `EvergreenSchemaV4` with a lightweight stage, as V3 added `ReturnPlanState`. Work D16 needs; `StorageTests` covers the migration.
- P2-A4 `[INFORMATIONAL] (confidence: 8/10) memory-agent/src/phone/entry.mjs:110` — a failed `memoryPlannerText` call must not block the planner: the request goes without memory and the preview still loads. Work change 9 needs.
- Split ownership, shallow module, temporal split, pass-through methods, importable internals: none found. Hand-synced list: the heart-rate scale exists in Swift once and in Python once, pinned by the fixture (D2).

Security and privacy: effort joins the history that leaves the phone (I1, real people with uploads allowed), memory leaves for anyone with uploads allowed (D18), and the rating is written to Apple Health (D16). `website/privacy.html:57` and `NSHealthUpdateUsageDescription` (`project.pbxproj:560`) change in 14b and 14c. The harness keeps neither the memory nor the facts used from it (Part 1). Nothing leaves with uploads off (P5).

Production failures per new path: write access refused or the write fails (the local rating stays; nothing shown, the guess still uses it); the bundle call fails (request without memory); no history for an activity (no word); an old harness without `intensity` (the app decodes it as optional and shows nothing).

Distribution: no new artifact.

## Part 2 code quality

- P2-C1 `[INFORMATIONAL] (confidence: 9/10) app/Evergreen/Views/Done/DoneSheet.swift:26` — prior learning applied: ghost-button-fixedsize-overflow (confidence 9/10, from 2026-11-26). The Done sheet's three answers stack vertically at accessibility sizes, as the change sheet's question does, and never use a fixed width.
- P2-C2 `[INFORMATIONAL] (confidence: 8/10) app/Evergreen/Views/Today/PlanRow.swift:60` — the second line can now read "Run · 45 min · usually hard, kept easy"; it wraps like the reason line (`fixedSize(horizontal: false, vertical: true)`, `PlanRow.swift:67`) rather than truncating.
- P2-C3 `[INFORMATIONAL] (confidence: 7/10) app/Evergreen/Model/HistoryPlan.swift:121` — `median` is private to `HistoryPlan`; the guess needs one too. Two callers and four lines do not justify a shared helper (rubric: no net saving); `Intensity` keeps its own.
- Prior learning applied: formatstyle-differs-on-ci (confidence 9/10, from 2026-11-28). Tests of the sentence compare words, not clock strings.

Dispositions: P2-A1 to P2-A4 and P2-C1 to P2-C3 are work the approved answers need or factual corrections, with no separate choice.

## Part 2 test review

Frameworks: Swift Testing with the command in `app/README.md` (CLAUDE.md "Running tests"), pytest in `harness/`, `node --test` in `memory-agent/`.

```
CODE PATHS                                                   USER FLOWS
[+] contract/fixtures/intensity.json (pytest + Swift)        [+] The plan row
  ├── [GAP] 3+ in the length band: median                      ├── [GAP] the word shows ("· likely moderate")
  ├── [GAP] under 3: all of that activity                      ├── [GAP] no guess: nothing added
  ├── [GAP] under 3 again: no guess                            └── [GAP] eased: "· usually hard, kept easy"; easy history: "· likely easy"
  ├── [GAP] no score: heart-rate scale; none: 5 (D15)        [+] The change sheet and the preview
  ├── [GAP] 60-day edge; other activities ignored              ├── [GAP] header sentence, no effort number (P2-F8)
  ├── [GAP] cut-offs: 4 easy, 5 moderate, 6 hard               └── [GAP] preview sentence; old harness without intensity
  └── [GAP] eased flag passes through (D17)                  [+] The rating (D16)
[+] Intensity.guess / harness intensity()                     ├── [GAP] asked only without the person's own rating
  └── [GAP] same answers as the fixture, both sides            ├── [GAP] closing skips; nothing stored
[+] HistoryPlan.keptEasy                                       ├── [GAP] answer kept; the next guess and load use it
  └── [GAP] the reason and the guess agree (P2-A1)             ├── [GAP] write allowed: related sample written
[+] harness /workouts/recommend                                ├── [GAP] write refused: the local rating stays
  ├── [GAP] each addWorkout action carries intensity           └── [GAP] accessibility sizes: answers stacked
  └── [GAP] effort in history is used (I1)                   [+] What leaves the phone
[+] app requests                                               ├── [GAP] uploads off: nothing (P5)
  ├── [GAP] HistoryPayload encodes effort (I1)                 ├── [GAP] memory for anyone with uploads (D18)
  ├── [GAP] memory: planner text + usual-time lines            └── [GAP] demo previews with the phone's memory (D18)
  └── [GAP] bundle call fails: request without memory
[+] EffortRating, schema V4 [GAP] old store migrates
[+] HealthReader notes the person's own rating [GAP]

COVERAGE: 0/27 paths tested (0%), as expected for a plan  |  Code paths: 0/16  |  User flows: 0/11
QUALITY: none yet  |  GAPS: 27 (0 E2E, 0 eval)
```

Legend: ★★★ behavior + edge + error  |  ★★ happy path  |  ★ smoke check
[→E2E] = needs integration test  |  [→EVAL] = needs LLM eval

Where the tests go: the fixture in `IntensityTests.swift` (new, as `GuardrailFixtureTests.swift:31` reads its fixture) and `harness/tests/test_workouts.py` (D14); `HistoryPlanTests` (keptEasy); `PlannerClientTests` and `ConsentTests` (the request, P5); `StorageV4Tests` (new, as `StorageV3Tests.swift`); `LearningTests` and a new Done-sheet case in `TodayCardTests` (the rating). Value cards for the critical paths are in the test plan artifact.

LLM scope: the reasons prompt (`workouts.py:250`) is unchanged; `intensity` is a separate key. No eval needed.

Tests made obsolete: none.

Regression contract: D5's P1 to P5 and I1 to I3 carry forward. Part 2 adds behavior at risk that D5 did not name (the Done sheet, training load, a Health permission, the demo previews); R-P2-5 settles it.

## Part 2 performance

No issues found. The guess filters at most 60 days of workouts (about 100 rows [estimated]) for each of at most 7 plan rows, and the harness does the same per session; both are in memory. `memoryPlannerText` is one bundle call per planner request, which already makes one network call. The rating adds one SwiftData lookup per workout by id. Compute the row's guess once per plan refresh rather than in each view update.

## Part 2 NOT in scope

- Too long, too hard and not today (Part 3): its own pull request, after this one.
- A heart-rate estimate relative to the person's own range: D20 moves both sides to Apple's fixed scale; a personal range needs its own backtest.
- Showing the guess as a number, score or ring: DESIGN.md and D8 keep it to words.
- Learning the intensity rule's numbers (60 days, 25%, 3 workouts) from outcomes: step 4 of the original list.
- Asking about workouts that were not on the plan: the Done sheet appears only for planned workouts, and Apple Watch already asks after any workout.

## Part 2 what already exists

- Effort per workout on both sides: reused (`TrainingInsights.load`, `workouts.py:effort`); D20 moves the harness onto the phone's scale instead of adding a second estimate.
- The person's own rating first: `HealthReader.effort` (`HealthReader.swift:63`) already prefers it; Part 2 only records which kind it read.
- The planner text: `memoryPlannerText` exists in the bundle (`entry.mjs:110`); Part 2 calls it and adds the usual-time lines it leaves out (P2-F3).
- The shared fixture pattern (`guardrail.json`, `preferences.json`) and the schema-version pattern (`EvergreenSchemaV3.swift`): reused for `intensity.json` and `EvergreenSchemaV4`.
- The Done sheet (`DoneSheet.swift`): extended with the question, not rebuilt.

## Part 2 failure modes

| Path | Realistic failure | Covered by | What the person sees |
| --- | --- | --- | --- |
| The guess | Fewer than 3 past workouts | Fixture case | No word, no sentence |
| The rating | Health write refused or failing | A test with a fake store | Nothing: the rating stays on the phone and counts |
| The rating | Asked again for a rated workout | P6 test | Nothing: caught before shipping |
| The permission | Asked before any answer | P7 test | Nothing: caught before shipping |
| Planner memory | The bundle call fails | A test with a failing bundle | The preview loads without memory |
| Preview | An older harness without `intensity` | A decoding test | Sessions without a sentence |
| Storage | The V3 store fails to migrate to V4 | `StorageV4Tests` | Nothing: caught before shipping |
| Demo weeks | A later change shifts a demo preview | Golden weeks (D19) | Nothing: caught before shipping |

Critical gaps (no test, no handling, silent): 0.

## Part 2 parallelization

| Step | Modules touched | Depends on |
| --- | --- | --- |
| Fixture and harness rule, scale, golden weeks | contract/fixtures, harness/recommend, harness/tests | — |
| App rule and plan row, sheet, preview | app Model, app Views/Today, app Agent (WeekPlan) | the fixture |
| App requests (effort, memory) | app Agent, app Memory, app Model | — |
| The rating | app Health, app Model/Storage, app Views/Done | — |
| Docs | DESIGN.md, harness/INTEGRATION.md, website | all of the above |

Lane A: fixture → harness. Lane B: app rule and views, after the fixture lands. Lane C: app requests. Lane D: the rating. Launch A, C and D together; B after A's fixture; docs last. Conflict flag: `AppModel.swift` is touched by B, C and D, so merge those lanes one at a time.

## Part 2 implementation tasks
Synthesized from this review's findings. Effort ratios assumed: features about 30x, tests about 50x (human ÷ CC).

- [ ] **T13 (P1, human: ~4h / CC: ~15min)** — contract — Add `contract/fixtures/intensity.json`, run by pytest and Swift
  - Surfaced by: D2, D14, D15, D17 (R-P2-1, R-P2-2)
  - Files: `contract/fixtures/intensity.json`, `harness/tests/test_workouts.py`, `app/EvergreenTests/IntensityTests.swift`
  - Verify: both suites fail when one copy's answer changes
- [ ] **T14 (P1, human: ~1.5d / CC: ~45min)** — harness — `intensity()`, `effort()` on the Apple-style scale, `intensity` on each action, golden demo weeks
  - Surfaced by: D14, D20, D21, P2-F5, P2-F6, D19
  - Files: `harness/harness/recommend/workouts.py`, `harness/tests/test_workouts.py`, golden files under `harness/tests/`
  - Verify: `uv run --frozen pytest -q`
- [ ] **T15 (P1, human: ~1d / CC: ~30min)** — app model — `Intensity` (guess and sentence), `HistoryPlan.keptEasy`, `AppModel.intensity(for:)`
  - Surfaced by: P2-A1, D15, D17, P2-F8
  - Files: `app/Evergreen/Model/Intensity.swift`, `app/Evergreen/Model/HistoryPlan.swift`, `app/Evergreen/Model/AppModel.swift`
  - Verify: `IntensityTests`, `HistoryPlanTests`
- [ ] **T16 (P1, human: ~1d / CC: ~30min)** — app views — The word on the plan row, the sentence in the change sheet and the preview
  - Surfaced by: D8, D17, P2-C2
  - Files: `app/Evergreen/Views/Today/PlanRow.swift`, `ChangeWorkoutSheet.swift`, `WeekPlanView.swift`, `app/Evergreen/Agent/WeekPlan.swift`
  - Verify: simulator at default and accessibility sizes, light and dark; a recorded demo in the pull request
- [ ] **T17 (P1, human: ~4h / CC: ~20min)** — app requests — Effort in the history payload; memory in the planner request for anyone with uploads allowed
  - Surfaced by: I1 (D5), P2-F3, P2-F4, P2-A4, D12, D18
  - Files: `app/Evergreen/Agent/HistoryPayload.swift`, `app/Evergreen/Agent/PlannerClient.swift`, `app/Evergreen/Memory/MemoryEngine.swift`, `app/Evergreen/Model/AppModel.swift`
  - Verify: `PlannerClientTests`, `ConsentTests` (P5)
- [ ] **T18 (P1, human: ~1.5d / CC: ~1h)** — app rating — The Done sheet's question, `EffortRating` in schema V4, the rated flag, the just-in-time Health write
  - Surfaced by: D16, P2-A3, P2-C1, R-P2-5 (P6, P7)
  - Files: `app/Evergreen/Views/Done/DoneSheet.swift`, `app/Evergreen/Model/Storage/` (V4, `EffortRating`), `app/Evergreen/Health/HealthReader.swift`, `app/Evergreen/Contract/Contract.swift`, `app/Evergreen.xcodeproj/project.pbxproj` (`NSHealthUpdateUsageDescription`)
  - Verify: `StorageV4Tests`, a Done-sheet test, the simulator
- [ ] **T19 (P1, human: ~1d / CC: ~30min)** — tests — The regression contract: P6 to P8, I4 to I7, and P3 on the golden week
  - Surfaced by: R-P2-5 (D19), R-P2-7 (D21)
  - Files: `app/EvergreenTests/`, `harness/tests/test_workouts.py`
  - Verify: the iOS command in `app/README.md`, pytest
- [ ] **T20 (P2, human: ~2h / CC: ~10min)** — docs — DESIGN.md, `harness/INTEGRATION.md`, the privacy policy
  - Surfaced by: 14c, D16, D18, I1
  - Files: `DESIGN.md`, `harness/INTEGRATION.md`, `website/privacy.html`
  - Verify: read each against the built feature; the website's browser tests

_No new tasks from Performance._

## Part 2 unresolved decisions

None. One reading is open to correction: in D17's answer, an eased row with an easy history reads "· likely easy", and an eased row with no guess adds nothing (R-P2-2).

## Part 2 completion summary

- Step 0: Scope Challenge — scope accepted as-is, widened by D16 (the rating question) and D20 (one heart-rate scale); no reductions. The structure is the smaller arrangement (D14).
- Reality rows: 7/7 applicable rows emitted (`PLAN_REALITY: phase=eng rows=7/7 missing=none unverified=2 verdict=complete`), 2 unverified premises counted by the check.
- Architecture Review: 4 issues found (P2-A1 to P2-A4), all corrections or required work.
- Code Quality Review: 3 issues found (P2-C1 to P2-C3).
- Test Review: diagram produced, 27 gaps identified (expected for a plan); test plan artifact saved.
- Performance Review: 0 issues found.
- NOT in scope: written.
- What already exists: written.
- TODOS.md updates: 1 item proposed to the user (one heart-rate scale), built in Part 2 instead (D20).
- Failure modes: 0 critical gaps flagged.
- Unresolved decisions: 0 in this review.
- Outside voice: codex, unavailable (not installed); the native subagent fallback was not started, because this session starts subagents only when asked.
- Parallelization: 4 lanes, 3 parallel / 1 sequential after the fixture.
- Lake Score: 1/2 (D19 picked a 10/10 option; D16 picked a 9/10 option).

# Part 2 CEO review record (2026-12-08)

Target: "Part 2: the intensity guess" and the Part 2 eng review record above, on `learning-loop-part2` (from `main` at `1d09fcb`, uncommitted). Asked for by the founder after the eng review, for the product side: the Done screen's question and the write to Apple Health (D16), the word on plan rows (D8, D17), memory for demo people (D18), and the harness's load on the Apple-style scale (D20, D21). Review depth: implementation-ready (the default). Report file: this document.

## CEO system audit

- Branch state: only this plan file differs from `main` (641 lines added). Part 1 shipped as #54; the notifications test fix as #53. Two stashes on `main` hold only Finder `.DS_Store` changes.
- Most-touched files in 30 days: `app/README.md` (28), `AppModel.swift` (23), `harness/README.md` (21), `harness/api/index.py` (17), `TodayView.swift` (14), `workouts.py` (9). Part 2 adds to `AppModel.swift` again (lanes B, C and D).
- TODO markers in files Part 2 touches: none in `workouts.py`, `HistoryPlan.swift`, `PlanRow.swift`, `DoneSheet.swift`.
- TODOS.md: no item names intensity, effort ratings or the learning loop.
- Prior learnings applied: demo-workouts-have-no-effort (9/10, 2026-12-09), planner-text-omits-feedback-lines (9/10, 2026-12-09), ghost-button-fixedsize-overflow (9/10, 2026-11-26), storage-deletes-on-migration-failure (9/10, 2026-11-22; since fixed: the store is renamed, never deleted, `app/README.md` Storage).
- UI scope: yes (the plan row, the change sheet, the preview, the Done sheet), so Section 11 runs.

Landscape (web search; Aside is not installed):
- [Layer 1] Asking for perceived effort after a session is standard (TrainingPeaks asks "How did you feel?" and RPE 1 to 10 after each workout; session RPE times minutes is a common load measure).
- [Layer 2] Apple Fitness shows workout effort in bands: 1 to 3 Easy, 4 to 6 Moderate, 7 to 8 Hard, 9 to 10 All Out (Apple developer forums, thread 763539). Third-party apps write effort only as a sample related to the workout, with read and write access; some apps (Bevel) do; developers report missing documentation and one report of Health showing wrong values for an attached score (thread 764884).
- [Layer 3] The plan's word bands (4 and under easy, 6 and over hard) are the planner's internal easing cut-offs, not what the person sees in Apple Fitness for the same workout. A workout Apple calls "4 Moderate" would read "easy" in Evergreen.

## CEO 0A premise

The real problem, in the founder's words (D1): "give a good guess of how intense the workout will be based on the fitness data of the user". Today a plan row says "Run · 45 min" and nothing about how hard; the person learns the intensity only by doing it. The plan solves this directly (a word on each row, a sentence in the sheet and the preview) and adds the person's own rating where Apple has none (D16). Do-nothing cost: the plan stays silent on intensity, and the two sides keep counting load differently for heart-rate-only workouts (D20). The word is a promise about the future made from the past; it is only trusted if it uses the same words as the place the person already sees effort, Apple Fitness (see Layer 3).

## CEO 0B leverage and reality rows

| Sub-problem | Existing code | Reuse |
| --- | --- | --- |
| Effort per past workout | `TrainingInsights.load`, `HealthReader.effort` (own rating first) | reused |
| Heart-rate fallback | `TrainingInsights.estimatedEffort` | reused on both sides (D15, D20) |
| Usual effort per weekday | `usual_week` (`workouts.py:154`) | reused; the guess adds the length band |
| Asking after a workout | `DoneSheet` | extended |
| Shared rule across languages | `guardrail.json`, `preferences.json` | pattern reused |

| Premise | Claim | Receipt | Verdict |
| --- | --- | --- | --- |
| 1 | Apple Fitness shows effort as 1 to 3 Easy, 4 to 6 Moderate, 7 to 8 Hard | forum thread 763539 (community report, not Apple documentation) | unverified |
| 2 | The plan's bands are the planner's easing cut-offs | `harness/harness/recommend/workouts.py:207` | true |
| 3 | The phone already prefers the person's own rating | `app/Evergreen/Health/HealthReader.swift:63` | true |
| 4 | Writing effort needs a sample related to the workout | forum thread 763539; `app/Evergreen/Health/HealthSampleData.swift:54` uses `relateWorkoutEffortSample` | true |
| 5 | Every demo workout is heart-rate only | `harness/harness/data/personas/jordan.json` (27 of 27) | true |

- REALITY: premise-table finding 5 premises, 4 with receipts; unverified=1 (Apple's band names come from a forum report) `app/Evergreen/Health/HealthReader.swift:63`
- REALITY: already-done pass `origin/main` has nothing on intensity or effort ratings since 2026-12-07 `harness/harness/recommend/workouts.py:60`
- REALITY: surface-check pass `relateWorkoutEffortSample` is already called in the app `app/Evergreen/Health/HealthSampleData.swift:54`
- REALITY: binding-decisions pass D1 to D21 hold; no recorded decisions on the branch `docs/designs/evergreen-learning-loop.md:12`
- REALITY: numbers finding the word bands 4 and 6 are [measured: `harness/harness/recommend/workouts.py:207`]; Apple's bands are [estimated] from a forum report; file counts are [estimated] `harness/harness/recommend/workouts.py:207`
- REALITY: deferred-asks pass no linked issue; D1's ask is the whole of Part 2 `docs/designs/evergreen-learning-loop.md:12`
- REALITY: pr-count pass one pull request for Part 2 (no ship policy file; default one per wave) `docs/designs/evergreen-learning-loop.md:14`

## CEO 0C dream state

```
  CURRENT STATE                      THIS PLAN                                12-MONTH IDEAL
  Rows say time and length.   --->   A word per row from the person's    ---> Each session has an intended intensity the
  Intensity only in Apple            history ("likely moderate"), their        plan sets and explains; the person's ratings
  Fitness, after the fact.           own rating fills gaps (Done sheet,        feed back weekly (outcomes report, step 2);
  Phone and harness count            written to Health), both sides count      sessions that keep feeling too hard get
  heart-rate effort apart.           effort the same way.                      easier (Part 3, step 4).
```

The plan moves toward the ideal: the rating question is the first input of the outcomes loop, and one effort scale is its foundation. It stops short of the plan setting an intended intensity per session.

## CEO decision ledger

| ID and owner | Contract and evidence | Current | Proposed | Status | Exact approval and scope |
|---|---|---|---|---|---|
| C-MODE (0E) | Mode selection; about 22 planned files [estimated], recommendation SCOPE REDUCTION | — | SCOPE EXPANSION | approved | D23, 2026-12-08: the founder chose "Scope expansion" (actual answer, not auto-decided). Handoff line: "Mode: SCOPE EXPANSION; approved decisions: D14-D21 (Part 2 eng review)." |
| C-X1 (0G, scope) | Lock Screen ask; reuse `NotificationAction.swift:47`, `Notifier.sendNow` (`Notifier.swift:102`), `WorkoutObserver.swift:13` | not in plan | add to Part 2 / defer / skip | approved | D24, 2026-12-09: A, Add to Part 2. After any finished workout with no rating of the person's own (notifications on), one Lock Screen notification with Easy, Moderate and Hard; the answer takes the Done sheet's path; the Health write waits for the next app open (P7); the Done sheet skips the question once answered. Tests: NotifierActionTests case, WorkoutObserver test. |
| C-X2 (0G, scope) | Felt-vs-expected line; reuse `Intensity.guess` (change 12), the Done sheet (14b) | not in plan | add / defer / skip | approved | D25, 2026-12-09: A, Add to Part 2. After an answer on the Done sheet, one muted line compares it with the guess made before the workout ("Harder than your usual Thursday run" / "Easier than ..." / "About as expected"); nothing when there was no guess. Test: a Done-sheet test with and without a guess. |
| C-X3 (0G, scope) | A cue per word in the sentence; copy in `Intensity.sentence` (change 14) | not in plan | add / defer / skip | approved | D26, 2026-12-09: A, Add to Part 2. The sentence in the sheet and the preview adds the talk-test cue for its word (easy: full sentences; moderate: short phrases; hard: a few words at a time); the row keeps one word. Tests: WordingTests, an IntensityTests case per word. |
| C-X4 (0G, scope) | Today card for an unrated workout; DESIGN.md allows stacked cards for answers (learning today-multiple-cards-ok) | not in plan | add / defer / skip | approved | D27, 2026-12-09: A, Add to Part 2. One answer card on Today for the latest unrated workout from the last 2 days, lowest urgency, gone after an answer or a dismiss; reuses the Today card stack and the rating path. Test: TodayCardTests. |
| C-X5 (0G, scope) | The word on the Watch; `WatchState.Run.line` (`app/WatchShared/WatchState.swift:10`) | not in plan | add / defer / skip | approved | D28, 2026-12-09: A, Add to Part 2. WatchState.Run.line gains "· likely <word>" (or "· kept easy" on an eased day) from AppModel's guess; it wraps on small screens. Tests: WatchAnswerTests, the Watch simulator. |
| C-X6 (0G, scope) | Ratings in Your data with Forget; `LearnedSection.swift` pattern | not in plan | add / defer / skip | approved | D29, 2026-12-09: A, Add to Part 2. "What Evergreen has learned" gains the count of ratings kept on the phone and "Forget ratings", which deletes them (the guess and load fall back to Apple's data); the footer says Health's copies are managed in the Health app. Test: Forget removes the ratings and the guess changes back. |
| C-DOCS (0H) | Working plan and CEO summary | — | approve | approved | D30, 2026-12-09: "Approve and continue"; accepts these document versions only. Spec review unavailable (no subagent started). |
| C-S2-1 (Section 2) | Rating save failure; `AppModel.swift:700` | lost silently | show and retry / log only / leave | approved | D31, 2026-12-09: A, Show it, retry. `rate` reports failure; the Done sheet and the Today card show "Couldn't save that." with Try again; a Lock Screen failure is logged (health category) and the workout stays unrated, so the Today card asks later. Tests: a failing-store test per entry point. |
| C-S8-1 (Section 8) | No measure of guess quality; `website/privacy.html:74` | none | event / defer to outcomes report / skip | reopened, then approved by D37 (eng re-review R-P2-8): measured through the history, no event | Earlier:  D32, 2026-12-09: A, Add the event. `intensity_rated` (activity, source, compared: harder, easier, as expected), staged like `recommendation_declined`, uploads allowed only; `website/privacy.html` reworded to allow it; `memory-agent/docs/AMPLITUDE.md` updated. Tests: an event test, the website tests. |
| C-S11-1 (Section 11) | Word bands vs Apple Fitness; `workouts.py:207`, developer reports | easy ≤4, hard ≥6 | match Apple / keep / check first | approved | D33, 2026-12-09: A, Match Apple Fitness. The guess's words use 1 to 3 easy, 4 to 6 moderate, 7 or over hard, on both sides; the fixture's boundary cases move to 3/4 and 6/7; the answers stay 3, 5, 7; the harness's easing at 6 is unchanged. Verified by the fixture and a Fitness-app check on a device during the build. |
| C-NAV (navigation) | Next step and promotion | — | — | approved | D34, 2026-12-09: run /plan-eng-review next. D35, 2026-12-09: the CEO summary promoted to `docs/designs/learning-loop-part2-ceo.md` (local copy marked PROMOTED). Navigation only; approves no code. |


## CEO 0F and 0G, scope expansion

**10x check.** Part 2 as decided tells the person how hard a workout will probably feel. The 10x version closes the loop in front of them: the guess before, a one-tap rating after (even from the Lock Screen), and a line that says whether it felt as expected. The cost is about twice the work: each addition reuses the guess, the rating store and the Lock Screen actions that already exist (`NotificationAction.swift:47`, `WorkoutObserver.swift:13`).

**Platonic ideal.** Every planned session carries an intensity the person can act on during it ("easy: you could talk in full sentences"), on the phone and on the Watch where the workout happens. Right after any workout, one quiet question takes one tap, wherever the person is. The answer goes to Apple Health and makes the next guess theirs. When the ratings drift from the guesses for a few weeks, the plan says so in a sentence and adjusts (Part 3 and the outcomes report, step 2). Nothing is ever a score.

**Delight scan** (each opt-in below, one question each):
1. C-X1 A Lock Screen "How hard was it?" after any finished workout without the person's own rating.
2. C-X2 "Felt harder than expected" on the Done sheet after a rating.
3. C-X3 A cue with each word ("you could talk in full sentences").
4. C-X4 A Today card for an unrated workout when the notification was missed.
5. C-X5 The word on the Watch's next-run line.
6. C-X6 Your ratings in Your data, with Forget.

## currentDecision (C-X1)
Commitment comparison:

| Commitment | Source/approval or pending | Current | A | B | C |
| --- | --- | --- | --- | --- | --- |
| Ask from the Lock Screen after a workout | pending (C-X1) | no | yes, in Part 2 | later, TODOS.md | no |
| Which workouts | pending | planned only, on the Done sheet (D16) | any finished workout with no rating of the person's own | planned only until then | planned only |
| Where the answer goes | D16, approved | kept on the phone and written to Health | the same path as the Done sheet | unchanged | unchanged |
| Health write prompt | P7 (D19), approved | only after an answer | after an answer, when the app is next open (a notification action cannot show it) | unchanged | unchanged |
| Done sheet question | D16, approved | asked when unrated | skipped when already answered on the Lock Screen | unchanged | unchanged |

Question: D24 — C-X1: Should Evergreen also ask "How hard was it?" from the Lock Screen after a workout?
Project: Evergreen learning loop, Part 2 (docs/designs/evergreen-learning-loop.md, on branch learning-loop-part2).
ELI10: Today's plan asks on the Done screen, which only shows when you open the app after a planned workout. Instead, a few minutes after any workout without a rating of your own, a quiet notification asks "How hard was your 45-minute run?" with Easy, Moderate and Hard buttons, answered without opening the app. This is your "ask the user sometime later", for every workout, not just planned ones.
Stakes: more ratings mean better guesses, sooner. The wake-up after a workout is best-effort (Apple allows about 4 an hour and none after a force-quit), so the Done screen stays as the backup.
Recommendation: A because it reaches people where they are right after the workout, reuses the Lock Screen buttons the app already has, and covers unplanned workouts too.
Pros / cons:
A) ✅ more ratings and better guesses ✅ reuses existing Lock Screen actions ❌ one more notification after each unrated workout
B) ✅ Part 2 stays smaller ✅ the idea is recorded ❌ ratings come only from the Done screen until then
C) ✅ nothing to build ✅ no extra notifications ❌ unplanned workouts never get a rating from Evergreen
Net: A is the cheapest way to get most workouts rated.
Note: options differ in kind, not coverage — no completeness score.
Header: Lock Screen
A) Add to Part 2 (recommended)
Effort M, risk low. After any finished workout with no rating of the person's own (and notifications on), one notification with Easy, Moderate and Hard. The answer takes the Done sheet's path; the Health write waits for the next app open (P7). Reuses NotificationAction and WorkoutObserver. Verified by a NotifierActionTests case and a WorkoutObserver test. ✅ more ratings ✅ reuse ❌ one more notification.
B) Defer to TODOS.md
Effort S (a TODO entry, zero implementation work now), risk low. Part 2 keeps the Done sheet only. ✅ smaller Part 2 ✅ recorded for later ❌ fewer ratings until then.
C) Skip
Effort S (zero implementation work), risk low. No Lock Screen ask. ✅ nothing to build ✅ fewer notifications ❌ unplanned workouts stay unrated by Evergreen.

## currentDecision (C-X2)
Commitment comparison:

| Commitment | Source/approval or pending | Current | A | B | C |
| --- | --- | --- | --- | --- | --- |
| A line after rating | pending (C-X2) | none | "Harder than your usual Thursday run" or "About as expected", in Part 2 | later, TODOS.md | none |
| When it shows | pending | n/a | after an answer, when the guess for that workout existed and the rating differs by a band, or matches | n/a | n/a |
| Uses | D15, D16, D17 approved | the guess and the rating | the guess saved before the workout, the rating | unchanged | unchanged |

Question: D25 — C-X2: After you rate a workout, should Evergreen say how it compared with the guess?
Project: Evergreen learning loop, Part 2 (docs/designs/evergreen-learning-loop.md, on branch learning-loop-part2).
ELI10: You tap "Hard" on the Done screen. Evergreen had guessed "likely moderate". One short line then says "Harder than your usual Thursday run." If it matched, "About as expected." It shows the loop working: the guess, your answer, and what Evergreen learned.
Stakes: without it, the rating disappears into the next guess and the person never sees that it mattered.
Recommendation: A because it is one line on a screen Part 2 already changes, and it makes the learning visible, which is the point of the loop.
Pros / cons:
A) ✅ the person sees the guess and their answer side by side ✅ about 20 lines of code ❌ the guess must be kept as it was before the workout
B) ✅ Part 2 stays smaller ✅ recorded for later ❌ ratings feel unacknowledged until then
C) ✅ nothing to build ✅ a quieter Done screen ❌ the loop stays invisible
Net: A turns a rating into a moment of feedback at very small cost.
Note: options differ in kind, not coverage — no completeness score.
Header: Felt vs guess
A) Add to Part 2 (recommended)
Effort S, risk low. After an answer on the Done sheet, one muted line compares it with the guess made before the workout ("Harder than your usual Thursday run" / "Easier than ..." / "About as expected"); nothing shows when there was no guess. Reuses Intensity.guess. Verified by a Done-sheet test with and without a guess. ✅ visible learning ✅ small ❌ keeps the pre-workout guess.
B) Defer to TODOS.md
Effort S (a TODO entry, zero implementation work now), risk low. ✅ smaller Part 2 ✅ recorded ❌ no feedback until then.
C) Skip
Effort S (zero implementation work), risk low. ✅ nothing to build ✅ quieter screen ❌ the loop stays invisible.

## currentDecision (C-X3)
Commitment comparison:

| Commitment | Source/approval or pending | Current | A | B | C |
| --- | --- | --- | --- | --- | --- |
| A cue with each word | pending (C-X3) | sentence only ("Likely moderate, like your last 6 runs of about this length.") | adds a talk-test cue: easy "you could talk in full sentences", moderate "in short phrases", hard "only a few words at a time" | later, TODOS.md | none |
| Where | D8 approved | sheet and preview sentence | the same places; the row keeps one word | unchanged | unchanged |
| Wording rule | DESIGN.md, approved | wellness wording, never "safe" | wellness wording; `WordingTests` checks it | unchanged | unchanged |

Question: D26 — C-X3: Should each intensity word come with a simple cue for during the workout?
Project: Evergreen learning loop, Part 2 (docs/designs/evergreen-learning-loop.md, on branch learning-loop-part2).
ELI10: "Likely moderate" tells you what to expect, not what to do. A talk test turns it into something to use mid-run: easy means you could talk in full sentences, moderate in short phrases, hard only a few words at a time. It goes in the sheet's and the preview's sentence; the row keeps its one word.
Stakes: a guess you can act on is worth more than one you can only read. Copy only, no new data.
Recommendation: A because it is a few words of copy that make the guess useful during the workout, with no new data or screens.
Pros / cons:
A) ✅ the guess becomes something to act on ✅ copy only ❌ the sentence gets longer
B) ✅ Part 2 stays as is ✅ recorded ❌ the word stays descriptive only
C) ✅ the shortest sentence ✅ nothing to review ❌ no cue for during the workout
Net: A makes the word practical for a few words of copy.
Note: options differ in kind, not coverage — no completeness score.
Header: Talk cue
A) Add to Part 2 (recommended)
Effort S, risk low. The sentence in the sheet and the preview adds the talk-test cue for its word; the row keeps one word (D8). Reuses Intensity.sentence. Verified by WordingTests (wellness wording, no "safe") and an IntensityTests case per word. ✅ actionable ✅ copy only ❌ longer sentence.
B) Defer to TODOS.md
Effort S (a TODO entry, zero implementation work now), risk low. ✅ no change now ✅ recorded ❌ descriptive only until then.
C) Skip
Effort S (zero implementation work), risk low. ✅ shortest sentence ✅ nothing new ❌ no cue.

## currentDecision (C-X4)
Commitment comparison:

| Commitment | Source/approval or pending | Current | A | B | C |
| --- | --- | --- | --- | --- | --- |
| A Today card for an unrated workout | pending (C-X4) | none | a card for the latest workout from the last 2 days with no rating, with the three answers | later, TODOS.md | none |
| Today's cards | learning today-multiple-cards-ok (founder, 2026-11-23) | stacked, ordered by urgency, only for answers | one more answer card, lowest urgency | unchanged | unchanged |
| Overlap | C-X1 approved (D24) | the Lock Screen ask covers any unrated workout when notifications are on | also covers workouts whose notification was missed or turned off | unchanged | unchanged |

Question: D27 — C-X4: Should Today show a small card for a recent workout nobody rated?
Project: Evergreen learning loop, Part 2 (docs/designs/evergreen-learning-loop.md, on branch learning-loop-part2).
ELI10: Some ratings will slip through: notifications off, the wake-up missed, or an unplanned workout with no Done screen. A small card on Today could ask about the latest unrated workout from the last two days, with the same three answers. You allowed stacked cards on Today when they need an answer.
Stakes: it catches the ratings the other two asks miss, at the cost of one more card on the main screen.
Recommendation: B because the Done screen and the Lock Screen ask you added in D24 already cover most workouts; a card on Today is worth adding once the ratings show how many slip through.
Pros / cons:
A) ✅ catches every missed rating ✅ uses the stacked-card pattern you approved ❌ one more card on Today
B) ✅ Today stays calm ✅ recorded, with data to decide later ❌ some workouts go unrated
C) ✅ nothing to build ✅ the calmest Today ❌ missed ratings stay missed
Net: B waits for evidence before adding to the main screen.
Note: options differ in kind, not coverage — no completeness score.
Header: Today card
A) Add to Part 2
Effort M, risk medium (adds to the main screen). One answer card for the latest unrated workout from the last 2 days, lowest urgency, gone after an answer or a dismiss. Reuses the Today card stack and the rating path. Verified by TodayCardTests. ✅ no missed ratings ✅ approved pattern ❌ more on Today.
B) Defer to TODOS.md (recommended)
Effort S (a TODO entry, zero implementation work now), risk low. Revisit once ratings show how many slip through. ✅ calm Today ✅ decide with data ❌ some unrated workouts.
C) Skip
Effort S (zero implementation work), risk low. ✅ nothing to build ✅ calmest Today ❌ missed ratings stay missed.

## currentDecision (C-X5)
Commitment comparison:

| Commitment | Source/approval or pending | Current | A | B | C |
| --- | --- | --- | --- | --- | --- |
| The word on the Watch | pending (C-X5) | "Sun · Long run 18 km at 8:00 AM" (`WatchState.swift:10`) | "… at 8:00 AM · likely moderate"; eased: "· kept easy" | later, TODOS.md | none |
| Where it comes from | change 14, D17 approved | phone only | the same guess the phone row shows | unchanged | unchanged |

Question: D28 — C-X5: Should the Watch show the intensity word on its next-run line?
Project: Evergreen learning loop, Part 2 (docs/designs/evergreen-learning-loop.md, on branch learning-loop-part2).
ELI10: The Watch already shows your next run, like "Sun · Long run 18 km at 8:00 AM". Adding "· likely moderate" puts the guess on your wrist, where the workout happens. On an eased day it says "· kept easy".
Stakes: the guess is most useful just before and during the workout, which is when people look at the Watch, not the phone.
Recommendation: A because the Watch line already exists and this is one extra phrase from the same guess.
Pros / cons:
A) ✅ the guess is where the workout happens ✅ one phrase on an existing line ❌ the Watch line gets longer on small screens
B) ✅ Part 2 stays phone-only ✅ recorded ❌ the Watch stays silent on intensity
C) ✅ nothing to build ✅ the shortest Watch line ❌ the guess never reaches the wrist
Net: A gets the guess to the wrist for one phrase.
Note: options differ in kind, not coverage — no completeness score.
Header: Watch
A) Add to Part 2 (recommended)
Effort S, risk low. `WatchState.Run.line` gains "· likely <word>" (or "· kept easy" on an eased day) from AppModel's guess; it wraps on small Watch screens. Reuses AppModel+Watch. Verified by WatchAnswerTests and the Watch simulator. ✅ on the wrist ✅ tiny change ❌ longer line.
B) Defer to TODOS.md
Effort S (a TODO entry, zero implementation work now), risk low. ✅ phone-only Part 2 ✅ recorded ❌ silent Watch.
C) Skip
Effort S (zero implementation work), risk low. ✅ nothing to build ✅ short line ❌ never on the wrist.

## currentDecision (C-X6)
Commitment comparison:

| Commitment | Source/approval or pending | Current | A | B | C |
| --- | --- | --- | --- | --- | --- |
| Ratings in Your data | pending (C-X6) | not shown | "Your ratings: 12 workouts rated in Evergreen" with "Forget ratings" in "What Evergreen has learned" | later, TODOS.md | none |
| What Forget removes | pending | n/a | the ratings kept on the phone; the ones written to Apple Health stay there, managed in the Health app (said in the footer) | n/a | n/a |
| Your data's purpose | `YourDataView.swift`, DESIGN.md | lists what Evergreen keeps, each removable | the same rule for ratings | unchanged | unchanged |

Question: D29 — C-X6: Should Your data list the ratings Evergreen keeps, with a way to forget them?
Project: Evergreen learning loop, Part 2 (docs/designs/evergreen-learning-loop.md, on branch learning-loop-part2).
ELI10: Your data already shows everything Evergreen keeps and lets you remove it, like the usual times from Part 1. Part 2 adds a new kind of data, your ratings. This adds one line, "Your ratings: 12 workouts rated in Evergreen", with "Forget ratings". Ratings already written to Apple Health stay there and are managed in the Health app, and the line says so.
Stakes: Part 2 starts keeping something new about the person. Your data's promise is that everything kept is visible and removable.
Recommendation: A because it keeps Your data's promise for the new data at very small cost.
Pros / cons:
A) ✅ keeps the "see it, remove it" promise ✅ copies Part 1's Forget pattern ❌ one more line in Your data
B) ✅ Part 2 stays smaller ✅ recorded ❌ ratings are kept but not visible until then
C) ✅ nothing to build ✅ a shorter Your data ❌ breaks the pattern that everything kept is listed
Net: A keeps the privacy promise consistent for a few lines.
Note: options differ in kind, not coverage — no completeness score.
Header: Your data
A) Add to Part 2 (recommended)
Effort S, risk low. "What Evergreen has learned" gains the count of ratings kept on the phone and "Forget ratings", which deletes them (the guess and load fall back to Apple's data); the footer says Health's copies are managed in the Health app. Reuses LearnedSection's pattern. Verified by a LearningTests-style test that Forget removes the ratings and the guess changes back. ✅ privacy promise ✅ reuse ❌ one more line.
B) Defer to TODOS.md
Effort S (a TODO entry, zero implementation work now), risk low. ✅ smaller Part 2 ✅ recorded ❌ invisible ratings until then.
C) Skip
Effort S (zero implementation work), risk low. ✅ nothing to build ✅ shorter page ❌ breaks the listing pattern.

## CEO 0I temporal interrogation

```
  HOUR 1 (foundations):    The fixture (11) and the one rating sink: AppModel.rate(workout, level, source)
                           with source done | lockScreen | today, keyed by workout id (EffortRating, V4).
  HOUR 2-3 (core logic):   Intensity.guess and sentence (bands, D15 fallback, D17 eased, D26 cue);
                           the harness copy and effort() scale (D20); keptEasy (P2-A1).
  HOUR 4-5 (integration):  Lock Screen category and background answer (Notifier.swift:151), Done sheet
                           question and felt line (D16, D25), Today card (D27), Watch line (D28),
                           Your data line (D29), planner request memory and effort (D18, I1).
  HOUR 6+ (polish/tests):  Golden demo weeks (D19, D21), P6 to P8, I4 to I7, AX sizes, dark mode,
                           the Health prompt copy, privacy policy, a recorded demo.
```

Ambiguities the builder would hit, and where they are settled: which rating wins when two arrive (one per workout id, latest wins: Section 4); what the felt line compares against (the guess from history before that workout, computed, not stored: 14f); what a Lock Screen answer does with the Health permission (waits for the next app open: P7, 14e). Feasibility blocker: none. Effort for the whole of Part 2 with the additions [estimated]: human about 2 weeks, CC about 6 to 8 hours.

## CEO Section 1, architecture

```
                         ┌──────────────── PHONE ────────────────────────────────────────────┐
 HealthKit ──workouts──► │ HealthReader (+ rated flag) ─► model.workouts ◄── EffortRating (V4) │
   ▲                     │        │                              │            ▲              │
   │ related effort      │        ▼                              ▼            │ rate(workout, │
   │ sample (D16)        │  Intensity.guess ─► PlanRow word   Done sheet ─────┤  level,       │
   └──── first answer ◄──┤        │            Watch line     Lock Screen ────┤  source)      │
         when allowed    │        │            (WatchState)   Today card ─────┘               │
                         │        ├─► sheet + preview sentence (cue, D26)                      │
                         │        └─► felt line on the Done sheet (D25)                        │
                         │  Your data: usual times + "Your ratings" (Forget)                   │
                         │  planner request: history (effort) + memory (planner text + lines)  │
                         └───────────────────────────────┬────────────────────────────────────┘
                                                         ▼  uploads allowed only (P5)
                         HARNESS /workouts/recommend: effort() Apple scale (D20), intensity()
                         on each action, golden demo weeks (D19, D21)
```

- One owner for ratings: three entry points (Done sheet, Lock Screen, Today card) call one `AppModel.rate`, which writes `EffortRating` and, when allowed, Apple Health. No entry point writes either store itself. Settled by D16 and D24 to D27; no new choice.
- Coupling: the Lock Screen answer arrives through `Notifier`'s delegate (`Notifier.swift:151`), possibly in a background launch; it must reach `AppModel` the way the existing check-in and swap answers do. New coupling, justified by D24.
- Scale: per person, a few ratings a week; nothing grows with users on the phone. The harness adds one median per session.
- Single points of failure: the rating store (SwiftData) for ratings Health refused; HealthKit background delivery for the Lock Screen ask (best-effort, with the Done sheet and Today card as backups).
- Rollback: the harness reverts in one deploy (Vercel); the app reverts with a new build. Effort samples already written to Apple Health stay there; the person can delete them in Health. That part is not reversible by a rollback.

No issues needing a decision in Section 1.

## CEO Section 2, error and rescue map

```
  METHOD/CODEPATH               | WHAT CAN GO WRONG                     | ERROR
  ------------------------------|---------------------------------------|-----------------------------
  AppModel.rate (store)         | SwiftData save fails                  | ModelContext save error
  AppModel.rate (Health)        | write access refused                  | HKError .errorAuthorizationDenied
                                | relate fails                          | HKError (other)
  Lock Screen answer            | app suspended or launched in back-    | none (handled on wake)
                                | ground; delegate before model exists  |
  WorkoutObserver ask           | background delivery late or missing   | none (best-effort)
                                | notifications off                     | UNAuthorizationStatus.denied
  memoryPlannerText             | bundle call returns { ok: false }     | MemoryEngine result
  Intensity.guess               | fewer than 3 workouts                 | none (nil guess)
  harness intensity()           | empty history                         | none (null intensity)

  ERROR                         | RESCUED? | RESCUE ACTION                         | USER SEES
  ------------------------------|----------|---------------------------------------|------------------------------
  ModelContext save error       | N ← GAP  | today: assertionFailure only           | silent loss of the rating
                                |          | (AppModel.swift:700)                   |
  Health write refused          | Y        | keep the local rating (D16)            | nothing; the rating counts
  Health relate fails           | Y        | keep local; log (health category)      | nothing
  Lock Screen in background     | Y        | handled like check-in answers          | nothing
  notifications off             | Y        | Done sheet and Today card ask instead  | the card or sheet
  planner text fails            | Y        | request without memory (P2-A4)         | preview without memory
```

Finding C-S2-1 `[WARNING]` `app/Evergreen/Model/AppModel.swift:700`: a rating that fails to save is lost with no sign (`assertionFailure("Couldn't save the run: \(error)")` does nothing in a release build). Decision pending (D31).

## currentDecision (C-S2-1)
Commitment comparison:

| Commitment | Source/approval or pending | Current | A | B | C |
| --- | --- | --- | --- | --- | --- |
| A rating that fails to save | pending (C-S2-1) | lost silently (`AppModel.swift:700`) | Done sheet and Today card show "Couldn't save that." with Try again; a Lock Screen failure is logged, and the workout stays unrated so the Today card asks again | logged only, no message | unchanged |
| Pattern | Part 1 T3, approved | the change sheet shows "Couldn't save that." with Try again | the same words and button | — | — |
| Other save failures in the app | not in scope | assertionFailure only | unchanged | unchanged | unchanged |

Question: D31 — C-S2-1: What should happen when a rating fails to save?
Project: Evergreen learning loop, Part 2 (docs/designs/evergreen-learning-loop.md, on branch learning-loop-part2).
ELI10: If the phone's store fails to save a rating, today's code would lose it without telling anyone: the app only stops on that error in debug builds. Part 1 already shows "Couldn't save that." with Try again when the change sheet can't save a "usually" answer. The same could apply here. On the Lock Screen there is no screen to show it on, but the workout stays unrated, so the Today card simply asks again.
Stakes: rare, but a lost rating is invisible and the person thinks it counted. Zero silent failures is the review's first rule.
Recommendation: A because it reuses Part 1's exact pattern, and the Today card you added (D27) turns a Lock Screen failure into a second chance for free.
Pros / cons:
A) ✅ no rating is lost silently ✅ reuses Part 1's words and the Today card ❌ a few more lines and a failure test per entry point
B) ✅ the failure is at least in the logs ✅ smallest change ❌ the person still thinks it counted
C) ✅ nothing to build ✅ matches the rest of the app's saves ❌ silent loss
Net: A closes the silent failure using pieces Part 2 already has.
Completeness: A 10/10 (every entry point visible or retried), B 5/10 (logged only), C 3/10 (silent).
Header: Save failure
A) Show it, retry (recommended)
Effort S, risk low. `rate` reports failure; the Done sheet and the Today card show "Couldn't save that." with Try again (Part 1's words); a Lock Screen failure is logged (health category) and the workout stays unrated, so the Today card asks later. Verified by a failing-store test for each entry point. ✅ no silent loss ✅ reuse ❌ three small tests.
B) Log it only
Effort S, risk low. The failure goes to the log; nothing on screen. Verified by a log assertion. ✅ smallest ✅ debuggable ❌ the person is not told.
C) Leave as is
Effort S (zero implementation work), risk medium (silent data loss). ✅ nothing to build ✅ consistent with other saves ❌ ratings can vanish unseen.

## CEO Section 3, security and threat model

| Threat | Likelihood | Impact | Mitigated? |
| --- | --- | --- | --- |
| The Lock Screen ask shows the workout ("How hard was your 45-minute run?") to someone holding the phone | Med | Low | Yes: iOS hides previews per the person's setting; existing notifications already name workouts |
| A forged notification action identifier | Low | Low | Yes: actions are a fixed set in `NotificationAction.swift`; unknown identifiers are ignored |
| Effort and memory leave the phone (I1, D18) | Low | Med | Yes: only with uploads allowed (P5), to Evergreen's planner under the anonymous id; the harness keeps no memory (Part 1) |
| The rating written to Apple Health | Low | Low | Yes: only after the person grants write access to workout effort (P7) |
| Analytics carrying a rating to Amplitude | — | Med | Not planned; the privacy policy promises events "contain no names and no health readings" (`website/privacy.html:74`), see Section 8 |

No High-severity findings.

## CEO Section 4, data flow and interaction edge cases

```
 answer (Done | Lock Screen | Today) ─► rate(workout id, level, source) ─► EffortRating upsert ─► model.workouts effort
      │ nil workout id: ignored           │ unknown level: impossible (3 fixed)     │ save fails: D31
      │ workout gone from Health:         │ duplicate: one row per workout id,      │
      │   rating kept, unused             │   latest answer wins                    └─► Health relate (allowed only)
```

Async ordering. Invariant: one rating per workout id, and the latest answer wins. Operations: a Lock Screen answer (delegate, `Notifier.swift:151`) and a Done-sheet answer for the same workout. Mechanism: both hop to `AppModel` on the main actor and upsert by workout id, so they run one after the other; either order leaves one row holding the later answer. The Health write happens after the store write and relates one sample per answer, so two answers can relate two samples. Regression proof: answer on both entry points in both orders with controlled pause points; assert one row and the later level.

| Interaction | Edge case | Handled? | How |
| --- | --- | --- | --- |
| Done sheet answer | double tap | Yes | the buttons disable after the first tap |
| Lock Screen answer | app killed | Yes | a background launch handles it like check-in answers |
| Lock Screen answer, then Done sheet | rated twice | Yes | the Done sheet skips its question when rated (14e) |
| Today card | the watch's own rating arrives later | Yes | the card hides once the rated flag is set |
| Today card | dismissed | Yes | gone for that workout |
| Felt line | no guess existed | Yes | nothing shown (14f) |
| Forget ratings | then a Done sheet answer | Yes | a new rating starts the count again |

No unhandled edge cases.

## CEO Section 5, code quality

- One entry point, `AppModel.rate(_:level:source:)`, with `source` as an enum (done, lockScreen, today), so the three asks cannot drift.
- `Intensity` holds the bands, the cue words and the sentence in one place; the row, the sheet, the preview, the Watch line and the felt line all read it.
- No new method branches more than five times except `Intensity.guess` (length band, fallback, eased): split into `pastEfforts` and `word(for:)`.

No issues needing a decision.

## CEO Section 6, tests

Carried without asking again: the eng review's contract (D19, D21) and a test per accepted addition (D24 to D29) and per D31 entry point. New paths and their tests:

| Path | Type | Happy | Failure | Edge |
| --- | --- | --- | --- | --- |
| Lock Screen ask (14e) | unit (NotifierActionTests) | answer stored, Done sheet skips | notifications off: no ask | background launch |
| Felt line (14f) | unit | "Harder than …" | no guess: none | equal bands: "About as expected" |
| Talk cue (14g) | unit (WordingTests) | cue per word | — | no guess: no sentence |
| Today card (14h) | unit (TodayCardTests) | shows for an unrated workout | — | hides when Apple's rating arrives |
| Watch line (14i) | unit (WatchAnswerTests) | "· likely moderate" | no guess: unchanged line | eased: "· kept easy" |
| Your ratings (14j) | unit | count and Forget | — | Forget then rate again |
| Save failure (D31) | unit, failing store | message and Try again | Lock Screen: logged, still unrated | — |
| Two answers (Section 4) | unit, ordered | one row, latest wins | — | both orders |

2am Friday test: the golden demo weeks plus the shared fixture. Hostile QA: answer on the Lock Screen with the app killed, then open the Done sheet. Chaos: Health write refused mid-answer. Flakiness: none time-dependent beyond the 2-day Today window, which takes an injected clock.

## CEO Section 7, performance

No issues. The Today card reads the last 2 days of workouts; the Lock Screen ask fires at most once per workout; everything else was covered in the eng review's performance section.

## CEO Section 8, observability

- Logs (approved remedies, no new choice): rating save failures and Health write failures (D31, health category), a planner text failure (P2-A4, memory category), a Lock Screen ask not sent because notifications are off.
- What tells us the feature works: how often the guess matches the person's rating. Nothing measures that today. The only shipped analytics channel, Amplitude, carries a public promise that events "contain no names and no health readings" (`website/privacy.html:74`), and a rating is arguably a health reading.

Finding C-S8-1 `[WARNING]`: no measure of whether the guess is any good. Decision pending (D32).

## currentDecision (C-S8-1)
Commitment comparison:

| Commitment | Source/approval or pending | Current | A | B | C |
| --- | --- | --- | --- | --- | --- |
| Measure guess against rating | pending (C-S8-1) | none | an Amplitude event `intensity_rated` (activity, source, compared: harder, easier or as expected), uploads allowed only | a TODO for the outcomes report (step 2) | none |
| Privacy policy promise | `website/privacy.html:74`, published | "no health readings" in events | reworded to allow how a workout compared with the guess | unchanged | unchanged |
| Approved scope | D24 to D31 | unchanged | unchanged | unchanged | unchanged |

Question: D32 — C-S8-1: How should Part 2 let us see whether the guesses are any good?
Project: Evergreen learning loop, Part 2 (docs/designs/evergreen-learning-loop.md, on branch learning-loop-part2).
ELI10: After Part 2 ships, nobody can tell whether "likely moderate" is usually right. One way is an analytics event each time someone rates a workout, saying only whether it felt harder, easier or as guessed. But Evergreen's privacy policy promises analytics events carry "no health readings", and a rating is close to one. The other way is to measure it properly in the outcomes report (step 2 of the original list), which is already planned.
Stakes: without a measure, the guess can be wrong for months unnoticed. With the event, the published privacy promise has to change first.
Recommendation: B because measuring it well belongs in the outcomes report, and it avoids changing a public privacy promise for a feature that has not shipped yet.
Pros / cons:
A) ✅ a number from day one ✅ reuses the Amplitude staging Part 1 uses ❌ the privacy policy's "no health readings" promise must be reworded
B) ✅ the privacy promise stays as is ✅ recorded with context for step 2 ❌ no measure until the outcomes report
C) ✅ nothing to build ✅ nothing changes ❌ no plan to learn whether the guess works
Net: B keeps the privacy promise and points the measurement at the report built for it.
Note: options differ in kind, not coverage — no completeness score.
Header: Guess quality
A) Add the event
Effort S, risk medium (a public privacy promise changes). `intensity_rated` with activity, source and compared (harder, easier, as expected), staged like `recommendation_declined`, uploads allowed only; `website/privacy.html` reworded; `memory-agent/docs/AMPLITUDE.md` updated. Verified by an event test and the website tests. ✅ early measure ✅ reuse ❌ privacy rewording.
B) Defer to TODOS.md (recommended)
Effort S (a TODO entry, zero implementation work now), risk low. A TODO for the outcomes report: compare guesses with ratings, per activity. ✅ privacy unchanged ✅ recorded ❌ no number until then.
C) Skip
Effort S (zero implementation work), risk low. ✅ nothing to build ✅ nothing changes ❌ no way to learn whether the guess works.

## CEO Section 9, deployment and rollout

- Migration: `EvergreenSchemaV4` adds `EffortRating` with a lightweight stage, as V3 added `ReturnPlanState`; additive and backward-compatible on the phone. `StorageV4Tests` opens a V3 store.
- Order: deploy the harness first. Its request model already accepts `memory` and history `effort` (`harness/harness/models.py:81`); the response gains `intensity`, which the current app ignores. Then ship the app, which decodes `intensity` as optional, so an older harness shows no sentence.
- Risk window: the harness's effort scale (D20) changes previews for heart-rate-only workouts as soon as it deploys, before the new app ships. Intended (D20, D21), and pinned by the golden weeks.
- Rollback: the harness reverts in one Vercel deploy; the app reverts with a new build. Ratings already written to Apple Health stay there. The website's privacy wording (D32) must ship with or before the app that sends `intensity_rated`.
- Feature flag: none. Every new send is already behind the uploads choice (P5), and the Health write behind its own permission (P7).
- Post-deploy check: one real Lock Screen ask on a device, one Health write showing in the Fitness app, the preview for Jordan matching its golden week, and the Amplitude event arriving only with uploads on.

No issues needing a decision.

## CEO Section 10, long-term trajectory

- Debt: the intensity rule lives in Swift and Python, pinned by one fixture (D2); the ratings add a store and a Health write that later parts must keep honest.
- Path dependency: the ratings are the input the outcomes report (step 2) and Part 3's "too hard" need, so Part 2 makes the next steps easier.
- Reversibility: 3 of 5. The code and the store revert, but Health samples written to the person's Health and analytics already sent do not.
- The 1-year question: a new engineer finds one guess (`Intensity`), one rating sink (`rate`), one fixture, and the decisions D14 to D32 in this document.

No issues needing a decision.

## CEO Section 11, design and UX

```
 plan row ─"· likely moderate"─► tap ─► change sheet: "Likely moderate, like your last 6 runs of about
   │                                     this length. You could talk in short phrases."
   │  Watch: "Thu · Run 45 min at 7:00 AM · likely moderate"
   ▼
 workout ─► Lock Screen: "How hard was your 45-minute run?" [Easy] [Moderate] [Hard]
   │            └─ missed ─► Today card (2 days) ─ or ─► Done sheet (planned)
   ▼
 answer ─► "Harder than your usual Thursday run." ─► Your data: "Your ratings: 12 workouts" [Forget]
```

| Feature | Loading | Empty | Error | Success | Partial |
| --- | --- | --- | --- | --- | --- |
| Row word | none (computed) | no guess: nothing | — | word | eased: "usually …, kept easy" |
| Sheet sentence | none | no guess: none | — | sentence and cue | — |
| Done question | — | rated: no question (P6) | "Couldn't save that." Try again (D31) | felt line (D25) | no guess: no felt line |
| Lock Screen ask | — | notifications off: none | logged (D31) | stored | Health write waits (P7) |
| Today card | — | nothing unrated: none | "Couldn't save that." (D31) | gone | dismissed |
| Your ratings | — | "Nothing yet" | — | count, Forget | — |

- DESIGN.md: words only, no numbers or rings; the answers are ghost buttons stacked at accessibility sizes (P2-C1); General Sans stays off the person's own choices.
- Accessibility: each row reads as one VoiceOver sentence with the word; the Lock Screen actions have plain titles.
- Recommendation: consider `/plan-design-review` before building (it is not installed here).

Finding C-S11-1 `[WARNING]`: the plan's bands (4 or under easy, 6 or over hard, `workouts.py:207`) disagree with Apple Fitness, which shows 1 to 3 Easy, 4 to 6 Moderate, 7 to 8 Hard and 9 to 10 All Out (developer reports). A workout Apple's Fitness app labels "4 Moderate" would read "likely easy" in Evergreen. Decision pending (D33).

## currentDecision (C-S11-1)
Commitment comparison:

| Commitment | Source/approval or pending | Current | A | B | C |
| --- | --- | --- | --- | --- | --- |
| Word bands | change 12 (D14 scope record) | easy 4 or under, moderate 5, hard 6 or over | Apple Fitness's: easy 1 to 3, moderate 4 to 6, hard 7 or over | unchanged | unchanged until a device check |
| The three answers' values | D16 | Easy 3, Moderate 5, Hard 7 | unchanged (they sit inside Apple's bands) | unchanged | unchanged |
| The harness's easing cut-off | D20 | eases sessions of 6 or over to at most 4 (`workouts.py:207`) | unchanged (load rule, not a word) | unchanged | unchanged |
| Heart-rate 135 to 149 bpm (rated 4) | D15 | "easy" | "moderate" | "easy" | "easy" until checked |
| Proof | — | — | the fixture's band cases move to 3/4, 6/7 | — | a Fitness-app check on a device, then decide |

Question: D33 — C-S11-1: Should Evergreen's words match the bands Apple Fitness already shows?
Project: Evergreen learning loop, Part 2 (docs/designs/evergreen-learning-loop.md, on branch learning-loop-part2).
ELI10: Apple's Fitness app labels each workout's effort: 1 to 3 Easy, 4 to 6 Moderate, 7 to 8 Hard. Our plan borrowed different cut-offs from the planner's internals: 4 and under easy, 6 and over hard. So a workout Apple calls "4 Moderate" would read "likely easy" in Evergreen, side by side on the same phone. Your three answers (3, 5, 7) already sit inside Apple's bands, so only the words for the guess move.
Stakes: two apps naming the same effort differently makes the guess look wrong even when it is right. The harness's load rule (easing at 6) does not change.
Recommendation: A because the person already learns these words from Apple Fitness, and matching them makes Evergreen's guess read as the same language.
Pros / cons:
A) ✅ the same words as Apple Fitness for the same effort ✅ the fixture just moves its boundary cases ❌ Apple's bands come from developer reports, not Apple's documentation
B) ✅ no change to the plan ✅ matches the planner's own cut-offs ❌ Evergreen and Apple Fitness can disagree on the same workout
C) ✅ confirms Apple's bands first ✅ keeps the plan until then ❌ one more step before building, and the build waits on it
Net: A puts Evergreen's words in the language people already see.
Note: options differ in kind, not coverage — no completeness score.
Header: Word bands
A) Match Apple Fitness (recommended)
Effort S, risk low. The guess's words use 1 to 3 easy, 4 to 6 moderate, 7 or over hard, on both sides; the fixture's boundary cases move to 3/4 and 6/7. The answers stay 3, 5, 7; the harness's easing at 6 is unchanged. Verified by the fixture in Swift and Python and a check against the Fitness app on a device during the build. ✅ one language ✅ small change ❌ bands from developer reports.
B) Keep the plan's bands
Effort S (zero implementation work), risk low. Easy 4 or under, hard 6 or over, as planned. ✅ no change ✅ matches the planner ❌ can disagree with Apple Fitness.
C) Check on a device first
Effort S, risk low. Before building, rate test workouts 3 to 8 in a test build and read Apple Fitness's labels; then decide A or B. ✅ evidence first ✅ plan unchanged until then ❌ the build waits on the check.

## CEO outside voice and TODO choices

- Outside voice: codex, unavailable (not installed). The native fallback needs a subagent, which this session starts only when the founder asks, so no second opinion ran. Recorded in the review log.
- TODO choices: none remain. No addition or finding was deferred (D24 to D29, D32 chose to build).

Approval readiness: PASS. Checked C-MODE (D23), C-X1 (D24), C-X2 (D25), C-X3 (D26), C-X4 (D27), C-X5 (D28), C-X6 (D29), C-DOCS (D30), C-S2-1 (D31), C-S8-1 (D32), C-S11-1 (D33). The eng review's D14 to D21 carry forward unchanged except where D33 renames the bands.

## CEO NOT in scope

- Deferred: none.
- Rejected: none.
- Still out of scope from the plan: Part 3 (too long, too hard, not today), the outcomes report (step 2; D32 adds only one event), a personal heart-rate range, numbers or scores on screen.

## CEO what already exists

Reused: `HealthReader.effort` (own rating first), `TrainingInsights.estimatedEffort`, `DoneSheet`, the Lock Screen categories in `NotificationAction.swift`, `WorkoutObserver`'s background delivery, `WatchState.Run.line`, the Today card stack, `LearnedSection`'s Forget pattern, the memory outbox's Amplitude staging, the shared-fixture pattern. New: `Intensity`, `EffortRating` (V4), `AppModel.rate`, one notification category, one Today card, one analytics event.

## CEO dream state delta

Part 2 now reaches most of the 12-month ideal's first half: a guess on every row and on the wrist, with a cue to act on; a rating after nearly every workout, from wherever the person is; the comparison shown back to them; and a first measure of the guess (D32). Still ahead: the plan setting an intended intensity per session, weekly drift sentences, and acting on drift (Part 3, the outcomes report).

## CEO error and rescue registry

| Codepath | Error | Rescued | Action | User sees |
| --- | --- | --- | --- | --- |
| `AppModel.rate` store | SwiftData save error | Y (D31) | report; retry | "Couldn't save that." Try again |
| `AppModel.rate` Health | write refused | Y | keep local | nothing; the rating counts |
| `AppModel.rate` Health | relate fails | Y | keep local; log | nothing |
| Lock Screen answer | save error | Y (D31) | log; stays unrated | the Today card asks later |
| Lock Screen ask | notifications off | Y | none sent; log | the Done sheet or Today card |
| `memoryPlannerText` | `{ ok: false }` | Y (P2-A4) | request without memory; log | preview without memory |
| `Intensity.guess` | under 3 workouts | Y | nil | no word |
| harness `intensity()` | empty history | Y | null | no sentence |

CRITICAL GAPS: 0.

## CEO failure modes registry

```
  CODEPATH            | FAILURE MODE               | RESCUED? | TEST? | USER SEES?            | LOGGED?
  --------------------|----------------------------|----------|-------|-----------------------|--------
  rate (store)        | save fails                 | Y        | Y     | Couldn't save that.   | Y
  rate (Health)       | refused / relate fails     | Y        | Y     | nothing (counts)      | Y
  Lock Screen ask     | wake missed / notifs off   | Y        | Y     | Today card / Done     | Y
  two answers         | Lock Screen + Done sheet   | Y        | Y     | one rating, latest    | N
  planner memory      | bundle call fails          | Y        | Y     | preview, no memory    | Y
  guess               | thin history               | Y        | Y     | no word               | N
  preview             | old harness, no intensity  | Y        | Y     | no sentence           | N
  analytics           | uploads off                | Y        | Y     | nothing sent (P5)     | N
```

CRITICAL GAPS: 0.

## CEO scope expansion decisions

- Accepted: C-X1 Lock Screen ask (D24), C-X2 felt line (D25), C-X3 talk cue (D26), C-X4 Today card (D27), C-X5 Watch word (D28), C-X6 ratings in Your data (D29).
- Deferred: none.
- Skipped: none.

## CEO diagrams and stale diagram audit

Produced: the 0I sequence, the system architecture (Section 1), the error map (Section 2), the rating data flow (Section 4), the user flow (Section 11). No state machine is new. Deployment order and rollback are in Section 9 as text.

Stale: "The loop" (near the top of this document) still shows two-answer standing entries, "Make it shorter" in Part 2's sheet, and "averaged effort 5" (P2-F8); the Part 2 architecture diagram in the eng review record predates D24 to D29's entry points. Both are noted here rather than redrawn; the build's task T20 updates the docs.

## CEO implementation tasks
Synthesized from this review's accepted additions and findings. Effort ratios assumed: features about 30x, tests about 50x (human ÷ CC). These add to T13 to T20.

- [ ] **T21 (P1, human: ~1d / CC: ~40min)** — app notifications — The Lock Screen ask after any unrated workout
  - Surfaced by: 0G — C-X1 (D24)
  - Files: `app/Evergreen/Notifications/NotificationAction.swift`, `app/Evergreen/Notifications/Notifier.swift`, `app/Evergreen/Health/WorkoutObserver.swift`, `app/Evergreen/Model/AppModel.swift`
  - Verify: a NotifierActionTests case, a background-answer test, one ask on a device
- [ ] **T22 (P1, human: ~4h / CC: ~20min)** — app Done sheet — The felt line and the save-failure message
  - Surfaced by: 0G — C-X2 (D25); Section 2 — C-S2-1 (D31)
  - Files: `app/Evergreen/Views/Done/DoneSheet.swift`, `app/Evergreen/Model/Intensity.swift`
  - Verify: Done-sheet tests with and without a guess, a failing-store test
- [ ] **T23 (P2, human: ~2h / CC: ~10min)** — app copy — The talk-test cue
  - Surfaced by: 0G — C-X3 (D26)
  - Files: `app/Evergreen/Model/Intensity.swift`
  - Verify: WordingTests, IntensityTests
- [ ] **T24 (P1, human: ~1d / CC: ~40min)** — app Today — The card for an unrated workout
  - Surfaced by: 0G — C-X4 (D27); Section 2 (D31)
  - Files: `app/Evergreen/Views/Today/TodayView.swift`, a new card view in `app/Evergreen/Views/Today/`
  - Verify: TodayCardTests, the simulator at accessibility sizes
- [ ] **T25 (P2, human: ~2h / CC: ~10min)** — Watch — The word on the next-run line
  - Surfaced by: 0G — C-X5 (D28)
  - Files: `app/Evergreen/Model/AppModel+Watch.swift`, `app/WatchShared/WatchState.swift`
  - Verify: WatchAnswerTests, the Watch simulator
- [ ] **T26 (P1, human: ~3h / CC: ~15min)** — app Your data — Ratings with Forget
  - Surfaced by: 0G — C-X6 (D29)
  - Files: `app/Evergreen/Views/Today/LearnedSection.swift`, `app/Evergreen/Model/AppModel.swift`
  - Verify: a test that Forget removes the ratings and the guess changes back
- [ ] **T27 (P1, human: ~4h / CC: ~20min)** — analytics and privacy — `intensity_rated` and the reworded policy
  - Surfaced by: Section 8 — C-S8-1 (D32)
  - Files: `memory-agent/src/phone/entry.mjs`, `memory-agent/docs/AMPLITUDE.md`, `app/Evergreen/Memory/MemoryEngine.swift`, `website/privacy.html`
  - Verify: `node --test`, the website's browser tests, the event only with uploads on
- [ ] **T28 (P1, human: ~2h / CC: ~10min)** — contract — The bands on Apple Fitness's scale
  - Surfaced by: Section 11 — C-S11-1 (D33)
  - Files: `contract/fixtures/intensity.json`, `harness/harness/recommend/workouts.py`, `app/Evergreen/Model/Intensity.swift`
  - Verify: the fixture in pytest and Swift; a Fitness-app check on a device
- [ ] **T29 (P1, human: ~3h / CC: ~15min)** — app model — One rating sink with ordering proof
  - Surfaced by: Section 1 and Section 4 — one owner, one rating per workout, latest wins
  - Files: `app/Evergreen/Model/AppModel.swift`, `app/EvergreenTests/`
  - Verify: answers from two entry points in both orders leave one row with the later level

## CEO unresolved decisions

None.

## CEO completion summary

```
  +====================================================================+
  |            MEGA PLAN REVIEW — COMPLETION SUMMARY                   |
  +====================================================================+
  | Mode selected        | SCOPE EXPANSION                             |
  | System Audit         | only the plan differs from main; AppModel  |
  |                      | is the hot file; Apple Fitness bands differ |
  | Step 0               | EXPANSION (D23); 6 additions accepted;      |
  |                      | documents approved (D30)                    |
  | Section 1  (Arch)    | 0 issues found                              |
  | Section 2  (Errors)  | 8 error paths mapped, 1 GAP (closed, D31)   |
  | Section 3  (Security)| 0 issues found, 0 High severity             |
  | Section 4  (Data/UX) | 7 edge cases mapped, 0 unhandled            |
  | Section 5  (Quality) | 0 issues found                              |
  | Section 6  (Tests)   | Diagram produced, 8 gaps                    |
  | Section 7  (Perf)    | 0 issues found                              |
  | Section 8  (Observ)  | 1 gap found (closed, D32)                   |
  | Section 9  (Deploy)  | 2 risks flagged                             |
  | Section 10 (Future)  | Reversibility: 3/5, debt items: 2           |
  | Section 11 (Design)  | 1 issue (closed, D33)                       |
  +--------------------------------------------------------------------+
  | NOT in scope         | written (4 items)                           |
  | What already exists  | written                                     |
  | Dream state delta    | written                                     |
  | Error/rescue registry| 8 rows, 0 CRITICAL GAPS                     |
  | Failure modes        | 8 total, 0 CRITICAL GAPS                    |
  | TODOS.md updates     | 0 items proposed                            |
  | Scope proposals      | 6 proposed, 6 accepted                      |
  | CEO plan             | written                                     |
  | Outside voice        | codex unavailable (not installed)           |
  | Lake Score           | 1/1 recommendations chose complete option   |
  | Diagrams produced    | 5 (sequence, architecture, error map,       |
  |                      | data flow, user flow)                       |
  | Stale diagrams found | 2                                           |
  | Unresolved decisions | 0                                           |
  | Reality rows         | 7/7 rows (PLAN_REALITY), 2 unverified       |
  +====================================================================+
```

# Part 2 eng re-review record (2026-12-09)

Target: the expanded Part 2 (changes 14e to 14l, D33's bands, tasks T21 to T29), scope gate B reused. Report file: this document. Asked for in D34 after the CEO review.

## Re-review findings

- P2-R1 `[CRITICAL] (confidence: 9/10) app/Evergreen/Upload/AnalyticsEvent.swift:3` — D32's Amplitude event carries how the rating compared with the guess, which is derived from the person's answer. The app's rule for Amplitude: "Properties are fixed words, never a distance, a soreness answer, a pain answer or an injury, so a new event can't leak a health value (task T7 tests this list)", and range plan item 9 sends answers through one path, `EventOutbox` to the harness's `guardrail_events` (`docs/designs/evergreen-training-range.md:186`). Meanwhile I1 already sends each workout's effort, ratings included, in the history (I4). Reopens D32. Pending.
- P2-R2 `[CRITICAL] (confidence: 9/10) app/Evergreen/Health/HealthReader.swift:63` — D29 promises "Forget ratings" makes "the guess and load fall back to Apple's data", but D16 writes each rating to Apple Health, and `HealthReader.effort` reads `workoutEffortScore` first ("the person's own rating if they gave one"). After Forget, every rating Health accepted would still count. Pending.
- P2-R3 `[INFORMATIONAL] (confidence: 8/10) app/Evergreen/Views/Today/PainCheckInCard.swift:8` — the Today card (14h) has a pattern to copy: a question card with ghost buttons, one VoiceOver sentence, and a thank-you state. Build the effort card the same way.
- P2-R4 `[INFORMATIONAL] (confidence: 8/10) app/Evergreen/Notifications/NotificationAction.swift:47` — the Lock Screen ask (14e) is one more entry in `fixedCategories`, next to the morning check's three answers; its answer arrives through `Notifier`'s delegate (`Notifier.swift:151`) like theirs.
- P2-R5 `[INFORMATIONAL] (confidence: 7/10) app/WatchShared/WatchState.swift:10` — `WatchState` also feeds the widgets (`pushWidgetState`, `AppModel+Watch.swift:94`); the longer line must wrap or be trimmed there too.

## Re-review reality rows

- REALITY: premise-table finding 5 premises, all with receipts; unverified=0 `app/Evergreen/Upload/AnalyticsEvent.swift:3`
- REALITY: already-done pass nothing new on `origin/main` since the first Part 2 review `docs/designs/evergreen-learning-loop.md:12`
- REALITY: surface-check pass `NotificationAction.fixedCategories`, `Notifier`'s delegate and `PainCheckInCard` exist as named `app/Evergreen/Notifications/NotificationAction.swift:47`
- REALITY: binding-decisions finding D32 reintroduces what range plan item 9 and `AnalyticsEvent` rule out (answers in Amplitude); settled by R-P2-8 `docs/designs/evergreen-training-range.md:186`
- REALITY: numbers pass the 2-day Today window and the bands (1 to 3, 4 to 6, 7 or over) come from D27 and D33 [estimated, developer reports] `docs/designs/evergreen-learning-loop.md:97`
- REALITY: deferred-asks pass no linked issue `docs/designs/evergreen-learning-loop.md:12`
- REALITY: pr-count pass still one pull request for Part 2 `docs/designs/evergreen-learning-loop.md:14`

## Re-review scope challenge

- Complexity [estimated]: the additions touch about 17 files (one new view, the effort card), on top of the first review's 16. Over the gate.
- A smaller arrangement that keeps every commitment: none found. Each addition already lands in the file that owns its screen or rule (the Lock Screen category in `NotificationAction.swift`, the card beside `PainCheckInCard`, the Watch line in `AppModel+Watch.swift`), and the one new view is required by the app's one-type-per-file rule (`app/README.md:13`).

- Scope record: feature answers: none proposed; structure: Original arrangement (D36, 2026-12-09); accepted scope: changes 14e to 14l and D33 as approved, about 17 more files [estimated], 1 new class (the effort card); pending remedies: P2-R1, P2-R2.
- Scope Challenge result: scope accepted as-is.

## Re-review decision ledger

### R-P2-8: how the guess's accuracy is measured (reopens D32)
Finding: P2-R1, CRITICAL, confidence 9/10, `app/Evergreen/Upload/AnalyticsEvent.swift:3`, reviewer: eng re-review.
Plan baseline: D32 (approved 2026-12-09): an Amplitude event `intensity_rated` (activity, source, compared), staged like `recommendation_declined`, with `website/privacy.html` reworded.
Runtime evidence: the Amplitude list is "fixed words, never a distance, a soreness answer, a pain answer or an injury, so a new event can't leak a health value (task T7 tests this list)" (`AnalyticsEvent.swift:3`); range plan item 9 sends answers through `EventOutbox` to `guardrail_events` and lists them on the consent screen (`evergreen-training-range.md:186`); I1 already sends each workout's effort, a rating included (I4), in the history for real people with uploads allowed.
Reason to reopen: contradictory evidence. D32 was asked without the item 9 rule and the T7 test in view.
Comparison grid:

| Choice | Current | A | B | C |
| --- | --- | --- | --- | --- |
| R-P2-8 measuring the guess | D32: Amplitude `intensity_rated` | no new event: each history workout also says who rated its effort (the person, Apple's estimate, none); the harness can compare its guesses with ratings, for the outcomes report | D32 as approved, plus changing the Amplitude rule and its T7 test | `intensity_rated` through `EventOutbox` to `guardrail_events`, with "effort ratings" added to the consent screen's list |
| Privacy policy | "no health readings" in events (`privacy.html:74`) | unchanged; the history list gains effort and who rated it (14c) | reworded | the uploads list gains effort ratings |
| Consent screen (BN2) | lists what is uploaded | unchanged (history is already listed) | unchanged | a new line, and existing people see the list again |
| Amplitude rule and T7 test | answers never sent | unchanged | changed | unchanged |
| Data available on day one | none | yes, on the harness, real people with uploads | yes, in Amplitude | yes, on the harness |

Question D37:
D37 — The analytics event from D32 breaks the app's own privacy rule. How should Evergreen measure the guess instead?

Project: Evergreen learning loop, Part 2 (docs/designs/evergreen-learning-loop.md, on branch learning-loop-part2).

ELI10: In D32 you chose an Amplitude event saying whether a workout felt harder, easier or as guessed. I then found that the app has a firm rule, with a test enforcing it: Amplitude events never carry a person's answers or health values. Answers go to Evergreen's own server instead, and the consent screen lists them. There is a simpler way to get the same measure. Part 2 already sends each workout's effort to the planner with the history. If each workout also says whether the person rated it, the server can compare its guesses with real ratings, starting on day one.

Stakes: the measure you asked for stays; only the route changes. Option B would break a rule other features depend on; option C adds to the consent screen and asks existing people again.

Recommendation: A because it gets the same data with no new event, no change to the privacy promise or the consent screen, and it feeds the outcomes report directly.

Pros / cons:
A) ✅ the measure starts on day one ✅ no new event and no privacy rewording ❌ only for real people who allow uploads, and the comparison is computed later on the server
B) ✅ the event lands in Amplitude dashboards ❌ breaks the "never an answer" rule and its test ❌ the published privacy promise changes
C) ✅ follows the answers path ✅ countable per answer ❌ the consent screen changes and existing people see it again

Net: A keeps your goal and the app's privacy rules with the least change.

Note: options differ in kind, not coverage — no completeness score.
Header: Measure route
Options:
A) Through the history (recommended)
Each workout in `HistoryPayload` also says who rated its effort (the person, Apple's estimate, or none), so the harness can compare its guesses with the person's ratings; no new event, the Amplitude rule and privacy promise unchanged, the history list in the privacy policy gains effort and who rated it. Human ~2h / CC ~10 min. Low risk. Verified by a payload test and a harness test that reads it.
B) Keep D32's event
The Amplitude event as approved, plus a change to `AnalyticsEvent`'s rule and its T7 test, and the reworded privacy policy. Human ~4h / CC ~20 min. Medium risk: a rule other events rely on is loosened.
C) Through the outbox
A typed `intensity_rated` event through `EventOutbox` to `guardrail_events`, with "effort ratings" added to the consent screen's list and a consent version bump so existing people see it. Human ~1d / CC ~45 min. Medium risk: a consent change.

State: approved
Actual answer: A, Through the history (D37, 2026-12-09).
Accepted scope: no new analytics event. Each workout in `HistoryPayload` also says who rated its effort (the person, Apple's estimate, or none), so the harness can compare its guesses with the person's ratings. The Amplitude rule, its T7 test and the privacy policy's "no health readings" promise stay; the privacy policy's history list gains effort and who rated it (14c). Verified by a payload test and a harness test that reads it. Supersedes D32's event and its privacy rewording.
History: D32 (approved 2026-12-09, A: the Amplitude event), reopened for contradictory evidence (P2-R1).


### R-P2-9: what "Forget ratings" does with the copies in Apple Health
Finding: P2-R2, CRITICAL, confidence 9/10, `app/Evergreen/Health/HealthReader.swift:63`, reviewer: eng re-review.
Plan baseline: D29: "Forget ratings" deletes the ratings kept on the phone, "the guess and load fall back to Apple's data", and the footer says Health's copies are managed in the Health app. D16: each rating is also written to Apple Health.
Runtime evidence: `HealthReader.effort` returns "the person's own rating if they gave one, else Apple's estimate", reading `workoutEffortScore` first (`HealthReader.swift:63`). A rating Evergreen wrote to Health is read back as the person's own rating, so after Forget it still counts. An app may delete samples it saved itself.
Comparison grid:

| Choice | Current | A | B | C |
| --- | --- | --- | --- | --- |
| R-P2-9 Forget and Health's copies | D29: local only, but promises the guess falls back | Forget also deletes the effort samples Evergreen wrote to Health | local only; Health's copies keep counting; the promise changes to "ratings Apple Health keeps still count" | local only; `HealthReader` ignores effort samples written by Evergreen once their local rating is forgotten |
| The guess and load after Forget | promised: back to Apple's data | back to Apple's data | unchanged for ratings in Health | back to Apple's data |
| Apple Fitness after Forget | — | Evergreen's ratings gone from Fitness | still shows them | still shows them |
| Footer | "managed in the Health app" | "Also removes them from Apple Health." | "Ratings saved to Apple Health stay there and still count." | "Ratings saved to Apple Health stay there; Evergreen stops using them." |

Question D38:
D38 — When someone taps "Forget ratings", what should happen to the ratings Evergreen saved to Apple Health?

Project: Evergreen learning loop, Part 2 (docs/designs/evergreen-learning-loop.md, on branch learning-loop-part2).

ELI10: In D29 we promised that "Forget ratings" puts the guess back to Apple's data. But in D16 each rating is also saved to Apple Health, and the app reads Health's ratings first, as the person's own. So after Forget, every rating Health kept would still count, and the promise would be false. Evergreen is allowed to delete the ratings it saved to Health itself.

Stakes: "Forget" must mean what it says. Option A removes Evergreen's ratings everywhere; B changes the promise; C keeps them in Health but stops Evergreen using them.

Recommendation: A because Forget then truly forgets, Your data's promise holds, and Evergreen only deletes what it wrote itself.

Pros / cons:
A) ✅ Forget means forget, everywhere ✅ the D29 promise holds as written ❌ the ratings also leave Apple Fitness, which some people may want to keep
B) ✅ simplest, nothing deleted from Health ❌ the promise changes and Forget barely changes the guess
C) ✅ Health keeps them for Fitness ✅ the guess falls back ❌ the app must track which Health samples it wrote and ignore them

Net: A is the honest meaning of "Forget" at small cost.

Completeness: A 10/10 (local and Health copies, both tested), B 4/10 (promise weakened), C 8/10 (Health copies kept but ignored).
Header: Forget scope
Options:
A) Delete from Health too (recommended)
"Forget ratings" deletes the local ratings and the effort samples Evergreen saved to Apple Health; the guess and load go back to Apple's data; the footer says "Also removes them from Apple Health." Human ~3h / CC ~15 min. Low risk: Evergreen deletes only its own samples. Verified by a fake-store test that both copies go and the guess changes back.
B) Keep Health's copies
Forget deletes the local ratings only; ratings saved to Apple Health keep counting; the footer says "Ratings saved to Apple Health stay there and still count." Human ~1h / CC ~5 min. Low risk; Forget does less.
C) Keep, but ignore them
Forget deletes the local ratings; Health keeps its copies for Fitness, and `HealthReader` ignores effort samples Evergreen wrote once forgotten. Human ~4h / CC ~20 min. Medium risk: the app must remember which samples it wrote.

State: approved
Actual answer: A, Delete from Health too (D38, 2026-12-09).
Accepted scope: "Forget ratings" deletes the local ratings and the effort samples Evergreen saved to Apple Health; the guess and load go back to Apple's data; the footer says "Also removes them from Apple Health." Verified by a fake-store test that both copies go and the guess changes back.
History: none


### R-P2-10: the regression contract for the CEO review's additions
Finding: test review, CRITICAL, confidence 8/10, reviewer: eng re-review. The additions change screens and lists people already rely on: Today (`TodayView.swift`), the Watch and widget line (`WatchState.swift:10`, `AppModel+Watch.swift:94`), the Lock Screen categories (`NotificationAction.swift:47`) and the Amplitude list (`AnalyticsEvent.swift:3`).
Plan baseline: D19 (approved) preserves P6 to P8 and intends I4 to I6; D5 carries P1 to P5 and I1 to I3.
Runtime evidence: `TodayCardTests`, `WidgetTests`, `WatchAnswerTests`, `NotifierActionTests` and the T7 event-list test cover today's behavior; none asserts it against the additions.
Comparison grid:

| Choice | Current | A | B |
| --- | --- | --- | --- |
| R-P2-10 contract for the additions | none | P9 to P12 preserved, I7 to I9 intended, each with a unit test at its owner | the same, plus UI tests (XCUITest) for the Today card and the Done sheet answer flows |
| D5, D19 contracts | approved | carried | carried |
| D24 to D38 | approved | unchanged | unchanged |

Preserve:
- P9. With nothing unrated in the last 2 days, Today shows exactly today's cards. Assert: the card stack is unchanged for a history with all workouts rated.
- P10. With no guess, the Watch and widget line is exactly today's. Assert: `WatchState.Run.line` equals the old text when the guess is nil.
- P11. The morning check, pain and swap Lock Screen categories are unchanged. Assert: `NotificationAction.fixedCategories` keeps their identifiers and actions.
- P12. The Amplitude event list is unchanged (D37). Assert: the T7 list test passes untouched.

Intended:
- I7. The harness's load uses the Apple-style scale (D20), pinned by the golden weeks (D19, D21).
- I8. "Forget ratings" deletes Evergreen's effort samples from Apple Health (D38).
- I9. Each history workout carries who rated its effort (D37).

Question D39:
D39 — What must stay the same around the new screens, and how deeply should the answer flows be tested?

Project: Evergreen learning loop, Part 2 (docs/designs/evergreen-learning-loop.md, on branch learning-loop-part2).

ELI10: The additions touch places people already use: Today's cards, the Watch and widget line, the Lock Screen notifications, and the list of analytics events. We write down what must not change (P9 to P12) and what is meant to change (I7 to I9), each with a test. One choice is yours: test the new answer flows with fast unit tests only, or also with slower UI tests that tap through the Today card and the Done screen like a person would.

Stakes: without the list, a change to Today or the Watch could ship unnoticed. UI tests catch layout and tap problems unit tests miss, but they are slower and more brittle.

Recommendation: A because each flow ends in one owner (`rate`, `forgetRatings`) that unit tests cover fully, and the PR's recorded simulator demo already shows the flows on screen.

Pros / cons:
A) ✅ the full contract with fast, stable tests ✅ the recorded demo covers the visible flow ❌ a tap-target or layout bug is caught only on screen
B) ✅ the same, plus taps through the real screens ❌ slower, more brittle tests and about an hour more to build

Net: A protects every promise with tests that stay green for the right reasons.

Completeness: A 9/10 (every line unit-tested, flows shown in the demo), B 10/10 (every line tested, flows also driven by UI tests).
Header: Regression
Options:
A) Approve, unit tests (recommended)
Preserve P9 to P12 and accept I7 to I9, each with a unit test at its owner, on top of D5 and D19. The PR's simulator recording shows the Lock Screen ask, the Today card and the Done screen. Human ~1d / CC ~30 min. Low risk.
B) Approve, add UI tests
The same contract, plus XCUITest flows for the Today card answer and the Done screen answer with the felt line. Human ~2d / CC ~1.5h. Low risk; slower suite and more upkeep.

State: approved
Actual answer: A, Approve, unit tests (D39, 2026-12-09).
Accepted scope: preserve P9 to P12 and accept I7 to I9, each with a unit test at its owner, on top of D5 and D19; the PR's simulator recording shows the Lock Screen ask, the Today card and the Done screen.
History: none


## Re-review architecture

```
 entry points ──► AppModel.rate(workout, level, source) ──► EffortRating (V4) ──► Workout.effort (+ ratedBy)
 (Done sheet,            │ fails: D31 message / log           │                      │
  Lock Screen,           └──► Health relate (allowed, P7)      │                      ├─► Intensity.guess, load
  Today card)                                                  │                      └─► HistoryPayload (effort, ratedBy: D37)
 Your data "Forget ratings" ──► delete EffortRating rows + Evergreen's own Health samples (D38)
 Intensity (bands D33, cue D26) ──► row word, sheet/preview sentence, Watch line (D28), felt line (D25)
```

- One owner per state: `rate` writes ratings; `forgetRatings` deletes them (both stores); `Intensity` names efforts everywhere. No split ownership.
- New red flag checked: hand-synced list. The bands live once in `Intensity` (Swift) and once in `intensity()` (Python), pinned by the fixture (D2, D33).
- Production failure per new path: the Health delete on Forget fails (the local rows are gone; the Health copy would still count): Forget reports failure and keeps the local rows, so nothing is half-forgotten. Covered by D38's test, extended to the failure.

No issues needing a decision.

## Re-review code quality

- `RatingSource` (done, lockScreen, today) and `RatedBy` (person, apple, none) are two small enums, not strings.
- The effort card copies `PainCheckInCard`'s structure (P2-R3); the Lock Screen category sits in `NotificationAction.fixedCategories` (P2-R4).
- The widget reads the same `WatchState.line` (P2-R5): it must wrap or trim, checked in `WidgetTests`.

No issues needing a decision.

## Re-review test review

```
CODE PATHS                                               USER FLOWS
[+] AppModel.rate / forgetRatings                        [+] Rate a workout
  ├── [GAP] upsert, latest wins, both orders (T29)         ├── [GAP] Lock Screen answer, app killed (T21)
  ├── [GAP] save fails: message, Lock Screen log (D31)     ├── [GAP] Done sheet felt line, with and without a guess (T22)
  ├── [GAP] Health write allowed / refused (D16, P7)        └── [GAP] Today card answer and dismiss (T24)
  └── [GAP] Forget deletes both copies; delete fails (D38) [+] See the guess
[+] Intensity bands (D33), cue (D26)                        ├── [GAP] Watch line and widget, eased and no guess (T25)
  └── [GAP] fixture boundaries 3/4 and 6/7 (T28)           └── [GAP] sheet sentence with the cue (T23)
[+] HistoryPayload ratedBy (D37) [GAP]                   [+] Your data
[+] harness reads ratedBy [GAP]                            └── [GAP] count, Forget, rate again (T26)

COVERAGE: 0/15 paths tested (0%), as expected for a plan  |  Code paths: 0/9  |  User flows: 0/6
QUALITY: none yet  |  GAPS: 15 (0 E2E, 0 eval)
```

Legend: ★★★ behavior + edge + error  |  ★★ happy path  |  ★ smoke check
[→E2E] = needs integration test  |  [→EVAL] = needs LLM eval

Tests made obsolete: none. Regression contract: D19's P6 to P8 and I4 to I6 carry forward; the additions put more existing behavior at risk (Today, the Watch and widget line, the notification categories, the Amplitude list). R-P2-10 settles it.

## Re-review performance

No issues. `forgetRatings` deletes at most the person's rated workouts in one Health call; everything else is per workout or per row, in memory.

## Re-review closing

- Outside voice: codex, unavailable (not installed); the native fallback was not started (subagents only when the founder asks).
- TODO choices: none.

Approval readiness: PASS. Checked the scope record (D36, Original arrangement), R-P2-8 (D37, A, supersedes D32), R-P2-9 (D38, A), R-P2-10 (D39, A). D14 to D21 and D23 to D35 carry forward; D32's event is replaced by D37.

## Re-review implementation tasks

T13 to T25 and T28, T29 carry forward unchanged. Changed and new:

- [ ] **T26 (P1, human: ~5h / CC: ~25min)** — app Your data — Ratings with Forget, deleting Evergreen's Health samples too
  - Surfaced by: 0G — C-X6 (D29); re-review — R-P2-9 (D38)
  - Files: `app/Evergreen/Views/Today/LearnedSection.swift`, `app/Evergreen/Model/AppModel.swift`, `app/Evergreen/Health/HealthReader.swift`
  - Verify: a fake-store test that both copies go, the guess changes back, and a failed Health delete keeps the local rows
- [ ] **T27 (P1, human: ~2h / CC: ~10min)** — history and privacy — Who rated each workout's effort, in the history payload; the privacy policy's history list
  - Surfaced by: re-review — R-P2-8 (D37), replacing D32's event
  - Files: `app/Evergreen/Agent/HistoryPayload.swift`, `app/Evergreen/Health/HealthReader.swift`, `harness/harness/models.py`, `website/privacy.html`
  - Verify: a payload test, a harness test that reads `ratedBy`, the T7 event-list test unchanged
- [ ] **T30 (P1, human: ~1d / CC: ~30min)** — tests — The additions' regression contract: P9 to P12 and I7 to I9
  - Surfaced by: re-review — R-P2-10 (D39)
  - Files: `app/EvergreenTests/TodayCardTests.swift`, `WidgetTests.swift`, `WatchAnswerTests.swift`, `NotifierActionTests.swift`
  - Verify: the iOS command in `app/README.md`

## Re-review completion summary

- Step 0: Scope Challenge — scope accepted as-is; Original arrangement (D36).
- Reality rows: 7/7 applicable rows emitted (`PLAN_REALITY: phase=eng rows=7/7 missing=none unverified=2 verdict=complete`), 2 unverified premises counted by the check.
- Architecture Review: 0 issues found.
- Code Quality Review: 0 issues found.
- Test Review: diagram produced, 15 gaps identified (expected for a plan).
- Performance Review: 0 issues found.
- Scope Challenge findings: P2-R1 and P2-R2 (critical, settled by D37 and D38), P2-R3 to P2-R5 (corrections).
- NOT in scope: unchanged. What already exists: unchanged plus `PainCheckInCard`.
- TODOS.md updates: 0 items proposed.
- Failure modes: 0 critical gaps flagged (the failed Health delete on Forget keeps the local rows).
- Unresolved decisions: 0 in this review.
- Outside voice: codex, unavailable (not installed; native fallback not started).
- Parallelization: the first review's four lanes, with the additions in lanes B (views), C (requests) and D (rating); `AppModel.swift` still sequential.
- Lake Score: 1/3 (D38 picked a 10/10 option; D39 picked 9/10 and D37 is unscored; D16 and D19 from earlier are not counted again).

## GSTACK REVIEW REPORT

| Review | Trigger | Why | Runs | Status | Findings |
|--------|---------|-----|------|--------|----------|
| CEO Review | `/plan-ceo-review` | Scope & strategy | 1 | CLEAR | 6 proposals, 6 accepted, 0 deferred |
| Outside Review | codex, from `/plan-eng-review` and `/plan-ceo-review` | Independent 2nd opinion | 3 | unavailable | codex not installed; no completed external review |
| Eng Review | `/plan-eng-review` | Architecture & tests (required) | 2 | ISSUES OPEN (PLAN) | 15 issues, 0 critical gaps |
| Design Review | `/plan-design-review` | UI/UX gaps | 0 | — | — |
| DX Review | `/plan-devex-review` | Developer experience gaps | 0 | — | — |

- **SCOPE OF THIS REPORT:** Part 2 on `learning-loop-part2`: the eng review (2026-12-08, D14 to D21), the CEO review (2026-12-09, D23 to D35, scope expansion) and the eng re-review of the additions (2026-12-09, D36 to D39). The re-review replaced D32's analytics event with the history route (D37) and made Forget delete Evergreen's Health samples (D38). Tasks T13 to T30.
- **OUTSIDE COVERAGE:** codex, plan-review phase, unavailable for all three reviews: not installed. The native subagent fallback was not started, because this session starts subagents only when the founder asks. No second opinion exists for Part 2.
- **DESIGN:** large UI scope; `/plan-design-review` is not installed.
- **VERDICT:** CEO CLEARED. The eng review's open items are mapped to tasks T13 to T30 (the 15 test gaps are tests not yet written) — eng review required to clear after the build.

NO UNRESOLVED DECISIONS
