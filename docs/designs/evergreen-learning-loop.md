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
- D10 (2026-12-08, after the second opinion): "Usually" teaches the time the person picked, and one answer is enough. The answer's line keeps the picked time, and `memory-agent/src/memory/usual-times.mjs` holds the rule. This replaces the standing-entry rule in changes 1 and 10 and in "Rules and numbers" (both rewritten with Part 1; Part 3 rewritten to match on 2026-12-10).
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
- D41 to D49 (2026-12-11, Part 3 eng review): the original arrangement (D41); Shorter teaches the length the person picks (D42); a length or easy answer covers that weekday's workout of the same activity (D43); "Keep it easy" keeps the length (D44); a skipped workout stays as a muted "Skipped" row with Undo on Today's card (D45); each skip stores a "not today" tap that never becomes a standing entry (D46); Undo forgets it (D47); the regression contract P4, P13 to P17 and I10 to I15 with unit tests (D48); `preference_learned` fires at the first "Usually" answer, built in Part 3 (D49). See the Part 3 eng review record.
- D51 to D57 (2026-12-12, Part 3 CEO review): Scope expansion (D51); two "Hard" ratings offer "keep it easy" (D52); "Not today" on the reminder (D53); two skips offer "leave them off" (D54); "Not today" on the Watch (D55); a guess on each Shorter length (D56); documents approved (D57). See the Part 3 CEO review record.
- Build status (2026-12-08): Part 1 is built across the memory layer, the harness and the app. Tests: memory 520 of 520, harness 210 passed and 1 skipped, iOS 325 of 326. The one iOS failure, `refreshingAccessMarksItChecked()` in `NotificationsNoticeTests`, also times out on `main` without these changes. A rehearsal of the demo then found that the same answer given again after "Stop moving" did not move the workout; that is fixed, and with the wording change of D13 `LearningTests` is at 13 of 13 (the full iOS suite was not run again after these two changes). Checked in the simulator and recorded in `recordings/learning-loop-usual-time.mp4`: the change sheet, the question, the confirmation, the learned move on its row, the "Put it back" and "Stop moving" rows, the Your data list and Forget. Not checked on screen: accessibility text sizes, dark mode. Parts 2 and 3 are not started.
- Build status (2026-12-13): Part 3 is built across the memory layer, the harness and the app. Tests: memory 536 of 536, harness 257 passed and 1 skipped, website 18 of 18, iOS 383 of 383 (with `main` as of PR 60 merged in). Checked in the iPhone simulator and recorded in `recordings/learning-loop-changes.mp4`: Shorter with "Yes, usually", Keep it easy, a skip and its Undo, both offer cards, Your data, the reminder's "Not today" with the phone locked, and the Watch's "Not today" reaching the phone (paired Watch simulator). Today, the offer cards and the change sheet were also checked at the largest accessibility text size in dark mode. Not checked on screen: a Watch tap made while the phone is out of reach, and anything on a real iPhone or Watch.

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
 PlanRow ─► change sheet (D7), under the intensity sentence (Part 2)
   Another time ─ Shorter ─ Keep it easy ─ Skip this one
     (move)       (shrink)    (ease, new)     (skip, new): nothing asked; a "not today" tap, never learned (D46)
        │
        ▼
   "Usually, or just this once?"  ── just this once ──► nothing stored
        │ usually (one answer is enough, D10)
        ▼
   MemoryEngine.tap ─► memory store: "Declined 1 run suggested for Wed 07:00 as too long, cut to 30 min (recommendation rec_…)"
        │                            (", moved to 08:30" Part 1; ", kept easy" Part 3)
        ├──────────────────────────────────────┬──────────────────────────────┐
        ▼                                      ▼                              ▼
   memoryDraft (bundle)               PlannerClient.Request.memory     "Your data":
   new start, new end, easy           (uploads allowed, D18)           each answer with Forget
        │                                      │
        ▼                                      ▼
   one learned action per workout     harness copy of the rule, pinned by
   (badge and reason on the row,      contract/fixtures/preferences.json (D4)
   never Today's card, D11)
        │
        ▼
   Intensity (Part 2): "Usually hard, kept easy this time. You could talk in full sentences."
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

### Part 3: too long, too hard, not today (working plan, rewritten 2026-12-10 against `main` at `ddd11be`)
Parts 1 and 2 are merged (#54, #55), so Part 3 is one pull request from `main`. It follows D10: a "Usually" answer teaches what the person picked, and one answer is enough. It fits Part 2: "Easier" uses the guess's own "kept easy" (D17), and a shorter workout is guessed at its new length. What the old text said and why it changed is in the table after the changes. The Part 3 eng review settled the open parts on 2026-12-11 (D41 to D49, see its record); its tasks are T31 to T39. The Part 3 CEO review (2026-12-12, D51 to D57) added changes 20d to 20h and tasks T40 to T46.

15. Contract (T5): two action kinds in Swift only, `skip` and `ease`, in `AgentAction.Kind` (`Contract.swift:74`). The harness keeps no list of action kinds (finding 4). The plan fold (`AppModel.swift:200`) drops a skipped item and leaves an eased one where it is. `ActionCopy`'s headline and symbol, `AgentCard.isMove` and the row's badge name each kind; an `ease` card has no before → after line, since the slot does not change.
    - A skipped item leaves `plan`, so it leaves the calendar, the notifications, the Watch line and the agent's snapshot. The comeback rule reads only the snapshot's plan (`StandInAgent+Comeback.swift:14`), so a skip is never a miss and never books a comeback (P4). Undo puts it back.
16. `AppModel`: `shorten(_:to:)` records the existing `shrink` kind at the same start with the picked length; `ease(_:)` records `ease`; `skip(_:)` records `skip`. Each is the person's own action, like `move(_:to:)` (`AppModel.swift:446`), with its own reason line (finding 9): "You picked 30 min.", "You asked for an easy one.", "You skipped this one."
    - `isKeptEasy` (`AppModel+Intensity.swift:20`) also counts an `ease` in effect, the person's or a learned one. The row then reads "usually hard, kept easy", the sheet gives the easy talk-test cue, and the Watch line follows (D17, D26, D28).
    - `actionUrgency` (`AppModel+Today.swift:51`) looks for the action's plan item in `plan`, and a skipped item is not there, so today a skip's card would never show its Undo. A skip is matched by its `before` slot instead, and its card keeps Undo until the workout would have started.
    - A skipped workout stays on Today's list and the week as a muted row, "Skipped" in place of "Next time" (no strikethrough, never red); tapping it opens the sheet with only "Put it back" until it would have started (D45). `TodayPlanSection.swift` lists it beside `plan`, and `PlanRow.swift` draws it.
    - `reason(for:)` (`TrainingInsights.swift:90`) puts a shorter or eased workout's own reason first, so a shortened long run never says "you usually go 60 min".
16b. Change sheet (`ChangeWorkoutSheet.swift`): after "Another time", a "Shorter" group with two lengths, an "Easier" row and a "Not today" row (see Design). After a shorter length or "Keep it easy", the sheet asks the same "usually, or just this once?" question; a skip asks nothing.
17. Memory store: a "Usually" answer about length keeps the length the person picked, and one about effort keeps that the workout was kept easy. Each goes after the reason, as Part 1's picked time does (`facts.mjs:164`, `parseTap` at `:390`): `Declined 1 run suggested for Wed 07:00 as too long, cut to 30 min (recommendation rec_...)` and `Declined 1 run suggested for Wed 07:00 as too hard, kept easy (recommendation rec_...)`. Lines without these endings read as before (P2). When the feedback file folds old lines (`foldOld`, `feedback.mjs:281`), it keeps the latest answer of each kind per weekday and activity, as it keeps the latest picked time per weekday and hour, so a "from now on" answer never folds away (P3-R1). The rule sits beside `usualTimes` in `memory-agent/src/memory/usual-times.mjs`: for each weekday and activity, the latest length answer and the latest easy answer are in effect. A length answer keeps the length the person picked (D42); a length or easy answer covers that weekday's workout of the same activity at any time (D43); "Keep it easy" keeps the length (D44).
18. `memoryDraft` (`entry.mjs:112`) returns one change per plan row: the new start (Part 1), the new end (at most the picked length, never longer than planned) and `easy`. `learned` lists every answer in effect with its line, so `plannerMemory` (`MemoryEngine.swift:170`) sends them to the harness (D18). `memoryForget` can forget one weekday and activity's length answer or easy answer.
    - `AppModel+Learning`: at most two learned actions per workout (P3-A2): one for the slot, `learned-<item id>-<HHmm>-<minutes>`, a `move` when the start changed, else a `shrink`; and one `ease`, `learned-<item id>-easy`. `reconcileLearned` (`AppModel.swift:687`) keeps every wanted id for an item and removes the rest, instead of one per item. Each reason names its part: "Cut to 25 min: you said 45 min is usually too long." and "Kept easy: you said your Wednesday run is usually too hard."
    - The "Put it back" and "Stop ..." rows (D9, D11) and Your data's list (`LearnedSection.swift`) cover the new answers: "Wednesday runs: 45 min is usually too long. Planned at 25 min." and "Wednesday runs: usually too hard. Kept easy."
19. Harness (`workouts.py`): reads the same lines (beside `USUAL`, `:133`) and applies them as each session is built, before the taper, readiness, range and load rules, so those still work on the shorter or easier session. A session of that weekday and activity is at most the picked length. A kept-easy one has effort at most 4 and a tag ending "→ easy", so `intensity()` counts it eased (`:288`). `contract/fixtures/preferences.json` gains Part 3 cases run by the node tests and pytest (D4); its 10 timing cases stay as they are.
20. "Not today" skips this one workout and changes no future plan. It asks nothing, and stores one "not today" tap (`Declined 1 run suggested for Thu 18:00 as not today (recommendation rec_...)`), which with uploads allowed stages `recommendation_declined` with reason `not_today`. The store never turns "not today" into a standing entry or `preference_learned` (`feedback.mjs`), so the second skip sends no false "learned" event (D46). Undo of a skip forgets its tap (D47).
20a. `preference_learned` (D49): `memoryTap` (`entry.mjs:89`) stages it with `times_said: 1` at each stored "Usually" answer, a tap whose line carries the person's pick (", moved to", ", cut to", ", kept easy"), with uploads allowed, instead of at the second tap of one reason. A skip stages none.
20d. Ratings offer "keep it easy" (D52): two of the person's own "Hard" ratings (by the person in Evergreen or Apple Fitness, `RatedBy.person`, at 7 or over, D33; never Apple's estimates, P3-R2) in a row on one weekday's workout of one activity, within 4 weeks, show one Today question card after the effort card (`TodayCard`, like `EffortCard.swift`): "Your last two Wednesday runs felt hard. Keep Wednesday runs easy from now on?" with Keep them easy and Not now. Keep them easy stores the same ", kept easy" answer as the sheet (D43, D44); Not now asks again only after two more "Hard" ratings; a workout already kept easy is never asked about. The card sits after the effort card (`TodayUrgency.offer`, `TodayCard.offer`, P3-R5); its answer line uses the latest rated workout's start hour (P3-R3). Not now is kept per persona and cleared on a demo's new day (P3-R6).
20e. "Not today" on the reminder (D53): the reminder 30 minutes before each workout (`Notifier.scheduleReminders`, `Notifier.swift:53`) gets a category with one "Not today" action that doesn't open the app and takes the sheet's skip path (D45 to D47); Undo is on Today's card and the "Skipped" row. Its payload carries the plan item (`NotePayload.planItemId`, P3-R4). A skip that can't be saved is logged and the workout stays planned. The existing categories, and the reminders' text, timing and identifiers, are unchanged (P11, P18).
20f. Two skips offer "leave them off" (D54): two stored skips that stood (D46, D47), for one weekday and activity within 4 weeks, show one Today question card: "You skipped your last two Thursday runs. Leave Thursday runs off from now on?" with Leave them off and Not now. Leave them off stores one answer line ending ", left off" (`Declined 1 run suggested for Thu 18:00 as not today, left off (recommendation rec_...)`); `memoryDraft` returns a `skip` for each matching row, recorded as a learned skip (`learned-<item id>-skip`). The workout shows as the muted "Skipped" row with "Put it back" for that week; the sheet has "Bring back Thursday runs"; Your data says "Thursday runs: left off." with Forget. Never a miss or a comeback. The harness drops a matching session, pinned by fixture cases (D4). Not now asks again only after two more skips. `preference_learned` fires at Leave them off (D49). The answer line uses the latest skipped workout's start hour (P3-R3).
20g. "Not today" on the Watch (D55): the Watch's home screen (`app/EvergreenWatch/WatchHomeView.swift`) gets "Not today" under the next Evergreen workout. A new Watch answer keyed by the plan item, beside the run answers (`handleWatchAnswer`, `AppModel+Watch.swift:67`), takes the sheet's skip path (D45 to D47). `WatchState` gains the next Evergreen workout's plan item id as an optional field, so the widgets still read older states (P3-R7). The run answers and the Watch line are unchanged (P10).
20h. Shorter's lengths show their own guess (D56): each Shorter row adds the phrase of `Intensity.guess` at that length ("25 min · likely easy"); with no guess, only the length. Words only (D8).
20b. Docs: DESIGN.md (the sheet's new rows, the skipped workout, a Decisions Log row); `harness/INTEGRATION.md` (the new answer lines); `memory-agent/docs/PREFERENCE.md` and `PHONE.md` (the tap's endings, `memoryDraft`'s changes, forgetting); `memory-agent/docs/AMPLITUDE.md` (`preference_learned` at the first answer, `not_today` declines).
20c. Tests: Part 3's regression contract (R-P3-7, D48): P4 (T4) and P13 to P17 preserved, I10 to I15 intended, each with a unit test at its owner; the PR carries a recorded simulator demo.

**Part 3 as built (2026-12-12).** Where the build differs from the items above:
- Your data says "Wednesday runs: usually too long. At most 25 min.", "Wednesday runs: usually too hard. Kept easy." and "Thursday runs: left off." The memory keeps the picked length but not the planned one, so the line doesn't name it. The row's reason still does ("Cut to 25 min: you said 45 min is usually too long.").
- A learned move with no cut keeps Part 1's action id (`learned-<item id>-<HHmm>`); the minutes are added only with a cut. So a move someone put back before Part 3 stays put back.
- `memoryDraft` returns the new answers under `answers` (`lengths`, `easy`, `off`) and the stood skips under `skips`; `learned` still holds only the usual times.
- An ending goes only with its own reason ("cut to" with too long, "kept easy" with too hard, "left off" with not today); the store refuses any other pair.
- The skips' 4-week window has no upper bound: a skip is stored with the real time, and a demo's clock can be earlier.
- An offer also needs the plan to have that weekday's workout, so it never asks about something it can't change.
- A return-to-running session and a brake swap can't be skipped (`PlanItem.canChange`), and a return session's reminder has no "Not today": a skip recorded on them would say "Skipped" while they stay on the plan. Found in the review before the pull request.
- The Watch's "Not today" is only for the workout its line names, while that one is still ahead. On a day with two, it never skips the later one.
- A Watch tap made while the phone is out of reach keeps saying "Will sync with your phone" until the phone's state shows it decided (`WatchState.awaits`). The earlier check knew only training-calendar runs, so any other update cleared the label.
- The reminder's "Not today" waits for its stored answer, since the app may be in the background.
- The person's own changes and the offers are in `AppModel+Change.swift`, `AppModel+Offers.swift`, `LearningOffer.swift` and `OfferCard.swift`. Their tests are in `ChangeWorkoutTests.swift`, a new file rather than additions to `LearningTests`.
- The demo controls gain two beats: "What Evergreen noticed" shows both offer cards, and "Not today, from the reminder" sends the reminder for Sam's noon walk right away.
- The "Kept it easy" card names its workout ("Sunday 6:00 PM, 45 min"), since an easy one changes neither its time nor its length.
- Today's card for the person's own shorter workout compares the lengths ("Sun 8:30 AM · 90 min → 45 min"), since its time doesn't change.

**Where the old Part 3 text conflicted with D10 or Part 2.**

| # | Old text | Conflicts with | Now |
| --- | --- | --- | --- |
| K1 | 18: "for a standing 'too long' or 'too hard'" | D10: one answer is enough. Nothing on the phone or in the harness reads standing entries (`usual-times.mjs`, `workouts.py:133`) | One "Usually" answer is in effect (17) |
| K2 | 18: "at most 80% of the minutes it had when declined, never under 20 minutes" | D10: the answer teaches what the person picked. The 80% rule is the kind of fixed step S1 found ignoring the person's choice | The picked length is the cap (17, D42) |
| K3 | 17: "a tap can carry the planned minutes ('Declined 1 45-minute run ...')" | D10's line form puts the person's pick after the reason. "45-minute run" fails `parseTap` (`facts.mjs:390`), the stored-line parser and the harness's `USUAL` regex, which all expect "Declined 1 <activity> suggested for" | ", cut to 30 min" and ", kept easy" after the reason (17) |
| K4 | 19: "the same standing entries shorten the preview's matching sessions" | D10, and Part 2's built route: the harness reads answer lines sent as facts (D18, `MemoryEngine.swift:170`), not standing entries | The harness reads the new lines (19) |
| K5 | 18: "'Too hard' also marks it easy" | Part 2: "easy" now means the guess's `eased` (D17). A plan item has no effort field. The phone's signal is `isKeptEasy` (`AppModel+Intensity.swift:20`) and the harness's is a tag ending "→ easy" (`workouts.py:288`) | An `ease` action feeds `isKeptEasy`; the harness adds the tag (15, 16, 19) |
| K6 | 16: `ease(_:)` recorded as `shrink`, told apart by its reason text (finding 9) | Part 2's P2-A1: the eased signal must not be read from a reason's words | A separate `ease` kind (15) |
| K7 | 18: "'Too hard' also marks it easy" and cuts it to 80% | Part 2 keeps length and intensity apart on the row ("45 min · likely hard"). Shorter changes one and Easier the other | Easier keeps the length (D44) |
| K8 | 15: a skip "can be undone" | Built code: `actionUrgency` drops an action whose item is not in `plan` (`AppModel+Today.swift:51`), so a skip's Undo card never shows | Matched by its `before` slot, and a muted "Skipped" row with "Put it back" (16, D45) |
| K9 | 20: "'Not today' is stored" | Rules: "An answer is stored only on 'Yes, usually'". Two "not today" taps would also make a standing entry and send `preference_learned` with `times_said: 2` (`entry.mjs:89`) though nothing was learned | Stored, never promoted (20, D46) |
| K10 | The loop diagram: "2 of the same reason → standing entry", "Make it shorter" in Part 2's sheet | D10; Part 2 is built without Part 3's rows | Redrawn below |
| K11 | NOT in scope: "Learning the exact time or length the person chose (it needs a new fact kind)" | D10 learned the picked time with an ending on the tap line, no new fact kind | Removed; Part 3 does the same for length |
| K12 | Tests: "two 'Usually' answers change the plan item", "the length cut stops once the usual is short enough" | D10 | Rewritten in Tests |
| K13 | 15: `Contract.swift:70`, fold at `AppModel.swift:183` | Lines moved with Parts 1 and 2 | `Contract.swift:74`, `AppModel.swift:200` |
| K14 | Change 16's sheet had no intensity sentence | Part 2 put the sentence and its cue under the header (built) | Easier's row repeats the easy cue (Design) |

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
- Part 2 added the intensity sentence under the header (built).

Part 3 adds three groups after "Another time" (rewritten 2026-12-10, settled by D42 to D46):

```
Wednesday's run · 7:00 AM · 45 min
Likely hard, like your last 6 runs of about this length. You could say only a few words at a time.
----------------------------------------------
Another time
  ...
Shorter
  35 min · likely moderate      (each with its own guess, D56)
  25 min · likely easy
Easier
  Keep it easy
  You could talk in full sentences.
Not today
  Skip this one
  Nothing is booked in its place.

  after a shorter length or "Keep it easy", the same question:

Is 45 min usually too long for your Wednesday run?      |  Is your Wednesday run usually too hard?
[ Yes, usually ]   [ Just this once ]

  and after "Yes, usually":

Got it. From now on, Wednesday runs are at most 25 min. |  Got it. From now on, Wednesday runs are kept easy.
[ Done ]
```

- "Shorter" offers about three quarters and about half of the planned length, in 5-minute steps, at least 15 minutes, and only lengths under the planned one. With none, there is no Shorter group.
- "Keep it easy" is hidden on a workout already kept easy. Its second line is the easy talk test from Part 2 (D26).
- "Skip this one" asks nothing and closes the sheet; Today's card says "Skipped" with Undo. The workout stays on the list as a muted row with "Skipped" in place of "Next time" (no strikethrough, never red), and tapping it opens the sheet with only "Put it back" (D45).
- A learned change gets the Part 1 rows: "Put it back to 45 min" or "Put it back" and "Stop cutting Wednesday runs" or "Stop keeping Wednesday runs easy". A workout with a learned time and length gets one "Put it back" for both.
- The row badge: "Moved" when the start changed; otherwise the existing "Changed" (DESIGN.md's badge list). No new badge.
- Still no accent and no General Sans in the sheet; all rows at least 44pt; ghost buttons stack at accessibility sizes.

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
- The store still counts two declines with one reason as a standing entry. Nothing reads standing entries, in Part 1 or Part 3.

Part 3 (rewritten 2026-12-10, settled by D42 to D46):

- After a shorter length or "Keep it easy" the question is always asked; there is no minimum, unlike the 30-minute rule for moves. A skip asks nothing.
- One answer is enough. For each weekday and activity, the latest length answer and the latest easy answer are in effect. They can apply to the same workout as a usual time.
- A workout of that activity on that weekday is at most the picked length. It is never made longer, and one already at or under the length is left alone, so it cannot keep shrinking.
- A kept-easy answer makes the workout count as eased (D17); its length does not change.
- Like Part 1, only plan workouts still ahead are changed, and a workout the person or the calendar rule already changed is left alone.
- A skip removes that one workout. It is never a miss, never books a comeback, and can be undone until the workout would have started, from Today's card or its muted "Skipped" row (D45).
- A skip stores one "not today" tap without asking: the one exception to "stored only on 'Yes, usually'". "Not today" never becomes a standing entry or `preference_learned` (D46).
- Forget removes that weekday and activity's answers of that kind, and the plan goes back.

## Privacy

Taps and preferences stay in the phone's memory folder. With uploads allowed, the existing `recommendation_declined` and `preference_learned` Amplitude events are staged (activity, weekday, hour, reason only), the memory text goes to the harness with the planner request, and the harness keeps neither the text nor the facts it used from it (finding S7). The intensity guess on the phone needs no upload.

## Tests (expanded in the review's test section)

- memory-agent: `memoryDraft` through the bundle equals the modules called directly; a failure returns `{ ok: false }`; the activity mapping; a tap with and without a picked length or "kept easy"; a workout already at or under the picked length is left alone (Part 3).
- app: one "Usually" answer changes the plan item and its reason (D10); "Just this once" stores nothing; Forget puts the plan back; the request carries memory only with uploads allowed; the calendar is written once with the learned time; Undo on a learned change puts that workout back and it stays back after the next sync; a skipped workout is not a miss; the intensity fixture.
- harness: answer lines shift (Part 1), shorten and ease (Part 3) matching sessions; no answer, no change; the audit record has no memory; the intensity fixture; sessions carry `intensity`.

## NOT in scope

- An outcomes report over `guardrail_events` (step 2). What it needs recorded first: `evergreen-outcomes-recording.md`.
- Prompt versions and an eval set for model-written reasons (step 3).
- Tuning thresholds or the intensity rule from outcomes (step 4).
- Recording "accepted" when a planned workout is completed: it feeds the outcomes report, not this loop.
- Learning from a single skip: one "not today" changes no future plan; only the answer to the two-skip question does (D54).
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
- [x] **T4 (Part 1's share is done: P1, P3 and P5; P4 and I1 belong to Parts 3 and 2) (P1, human: ~1d / CC: ~30min)** — tests — Write the regression tests P1 to P5 and I1
  - Surfaced by: Test review — R2, D5
  - Files: `app/EvergreenTests/`, `memory-agent/tests/store-feedback.test.mjs`, `harness/tests/test_workouts.py`
  - Verify: the three suites
- [x] **T5 (P2, human: ~1h / CC: ~5min; carried into Part 3's T31 with `ease`)** — app contract — Add `skip` in Swift only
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
- [x] **T9 (P3, human: ~30min / CC: ~5min)** — website — Check the privacy policy's analytics wording covers the two new events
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

# Part 3 eng review record (2026-12-10)

Target: "Part 3: too long, too hard, not today" above, as rewritten on 2026-12-10 against `main` at `ddd11be` (scope gate B, a named plan). Report file: this document. Branch `claude/upbeat-clarke-3b124c`. Parts 1 and 2 are merged (#54, #55).

## Part 3 scope challenge

- What already exists: the person's own action (`move(_:to:)`, `AppModel.swift:446`); the answer line's ending for a picked time (`facts.mjs:168`, `, moved to ${picked}`); the usual-time rule (`usual-times.mjs`) with its harness copy (`workouts.py:133` to `:165`) pinned by `contract/fixtures/preferences.json` (10 cases); Part 2's eased signal (`isKeptEasy`, `AppModel+Intensity.swift:20`; the harness's `→ easy` tag, `workouts.py:288`); the sheet's question, confirmation and failure states (`ChangeWorkoutSheet.swift`); Your data's Forget rows (`LearnedSection.swift`); the `shrink` kind and its fold (`AppModel.swift:210`).
- Minimum change: extend those pieces. The only new things are two Swift action kinds (`skip`, `ease`) and two endings on the answer line.
- Complexity [estimated]: about 20 code files (13 app, 5 memory-agent, `workouts.py`, `preferences.json`) and 4 docs, 0 new types. Over the gate (8 files).
- Search check: no new architectural pattern; not needed. TODOS.md: nothing blocks Part 3. Distribution: no new artifact.
- Prior learnings applied: `planner-text-omits-feedback-lines` (9/10, 2026-12-09), `booked-week-is-on-phone` (9/10, 2026-12-08), `week-count-ignores-external-runs` (9/10, 2026-11-23).
- Not used: a Part 2 CEO plan found from branch `learning-loop-part2`; its decisions are in this document and Part 3 had no CEO review.
- Scope record: feature answers: none proposed (no cuts; D1 asked for all three reasons and D4 already approved the harness copy); structure: A, Original arrangement (D41, 2026-12-11); accepted scope: changes 15 to 20c as rewritten 2026-12-10, about 20 code files [estimated] and 4 docs, 0 new types; pending remedies: R-P3-1, R-P3-2, R-P3-3, R-P3-4, R-P3-5.
- Scope Challenge result: scope accepted as-is. Pending remedies resolved: R-P3-1 by D42, R-P3-2 by D43, R-P3-3 by D44, R-P3-4 by D45, R-P3-5 by D46 (against the recommendation: skips are stored, never promoted).

## Part 3 reality rows

| Premise | Claim | Receipt | Verdict |
| --- | --- | --- | --- |
| 1 | The action kinds have no `skip` or `ease` | `Contract.swift:74` | true |
| 2 | The fold replaces the slot for `move` and `shrink` | `AppModel.swift:210` | true |
| 3 | The comeback rule reads only the snapshot's plan, which is `plan` | `StandInAgent+Comeback.swift:14`, `AppModel.swift:330` | true |
| 4 | An action's card needs its item in `plan` | `AppModel+Today.swift:51` | true |
| 5 | The phone's eased signal is the plan's focus and load | `AppModel+Intensity.swift:20` | true |
| 6 | The row's reason prefers only a learned move | `TrainingInsights.swift:90` | true |
| 7 | The answer line ends ", moved to HH:MM" | `facts.mjs:168`, `parseTap` `:390` | true |
| 8 | The harness's regex needs "moved to" | `workouts.py:133` | true |
| 9 | The harness's eased signal is a "→ easy" or break-in tag | `workouts.py:288` | true |
| 10 | Two taps of one reason stage `preference_learned` with `times_said: 2` | `entry.mjs:89` | true |
| 11 | The planner request carries each answer's line as a fact | `MemoryEngine.swift:170` | true |
| 12 | The preferences fixture has 10 cases | `contract/fixtures/preferences.json` | true [measured] |
| 13 | A real person's planned length is at least 15 min | `HistoryPlan.swift:36` | true |
| 14 | The week's total counts `plan` | `AppModel+Guardrail.swift:233` | true |
| 15 | One learned action per workout | `AppModel.swift:687` | true |
| 16 | One workout per weekday in the real and demo plans | `HistoryPlan.swift:63`, `PinnedPlan.swift:23` | true |
| 17 | Nothing in the harness reads action kinds | no `bookComeback`, `shrink` or `/tick` under `harness/` | true |

- REALITY: premise-table pass 17 premises with receipts; unverified=0 `app/Evergreen/Contract/Contract.swift:74`
- REALITY: already-done pass nothing on `origin/main` implements skip, shorter or easier; the latest learning work is #55 `memory-agent/src/phone/entry.mjs:112`
- REALITY: surface-check pass `memoryDraft`, `memoryTap`, `memoryForget` and `memory-agent/scripts/build-phone.mjs` exist; no new HTTP route `memory-agent/src/phone/entry.mjs:112`
- REALITY: binding-decisions finding D4 (the harness copy of the length cut) and D10 (one answer, the person's pick) bind; the old Part 3 text broke D10 in K1 to K4, K9 and K11, now rewritten `docs/designs/evergreen-learning-loop.md:19`
- REALITY: numbers pass the 15-minute floor [measured: `app/Evergreen/Model/HistoryPlan.swift:36`], effort cap 4 [measured: `harness/harness/recommend/workouts.py:236`], 10 fixture cases [measured], ¾ and ½ lengths [estimated, proposal], file counts [estimated] `app/Evergreen/Model/HistoryPlan.swift:36`
- REALITY: deferred-asks pass no linked issue; D1's too long, too hard and not today are all in Part 3 `docs/designs/evergreen-learning-loop.md:12`
- REALITY: pr-count pass one pull request (D3); no `.gstack/ship-policy.json` `docs/designs/evergreen-learning-loop.md:14`

## Part 3 findings

- P3-F1 `[CRITICAL] (confidence: 9/10) app/Evergreen/Model/AppModel+Today.swift:51` — `guard let id = action.planItemId, let item = plan.first(where: { $0.id == id }), ... else { return nil }`: a skipped item is not in `plan`, so a skip's card, and with it the only Undo, never shows. Change 15 promised "can be undone". Remedy pending: R-P3-4.
- P3-F2 `[CRITICAL] (confidence: 9/10) old change 18` against `memory-agent/src/memory/usual-times.mjs:1` — "A 'Usually' answer can carry the time the person moved the workout to ... One answer is enough." (D10). The old length rule is two answers and a fixed 80% cut. Remedy pending: R-P3-1 (what an answer teaches) and R-P3-2 (which workouts it covers).
- P3-F3 `[CRITICAL] (confidence: 8/10) app/Evergreen/Model/AppModel+Intensity.swift:20` — `focus(for: item) == .easy && insights.keepsEasy`: no action can make a workout eased, and `PlanItem` has no effort field (`Contract.swift:36`). The harness counts only tags (`workouts.py:288`). "Too hard also marks it easy" needs a signal on both sides: the `ease` kind and the harness tag (changes 15, 19), work any answer to R-P3-3 needs. What Easier does to the length: pending R-P3-3.
- P3-F4 `[CRITICAL] (confidence: 8/10) memory-agent/src/phone/entry.mjs:89` — `if (tap.promoted) events.push(buildEvent('preference_learned', ...{ reason: a.reason, times_said: 2 }...`: storing every skip as a "not today" tap would, at the second one, stage a `preference_learned` event though nothing was learned, and it breaks the rule "An answer is stored only on 'Yes, usually'". Remedy pending: R-P3-5.
- P3-F5 `[INFORMATIONAL] (confidence: 9/10) memory-agent/src/store/facts.mjs:390` — the old line form "Declined 1 45-minute run" fails `parseTap`, the stored-line parser and `USUAL` (`workouts.py:133`). Correction, made in change 17 (K3).
- P3-F6 `[INFORMATIONAL] (confidence: 8/10) app/Evergreen/Model/AppModel.swift:687` — `reconcileLearned` keeps one learned action per workout (`$0.actionId != want?.id`). A time answer and a length answer on one workout must be one action. Correction, made in change 18.
- P3-F7 `[INFORMATIONAL] (confidence: 8/10) app/Evergreen/Model/TrainingInsights.swift:90` — `if let learned = learnedMove(for: item) { return learned.reason }`, then the plan's own reason, which for a long run reads "you usually go \(entry.minutes) min". A shortened long run would contradict its row. Correction, made in change 16.
- P3-F8 `[INFORMATIONAL] (confidence: 8/10) app/Evergreen/Views/Today/PlanRow.swift:57` — `Badge(text: "Moved")` for any move or shrink: a shorter workout at the same time would say "Moved". Correction: "Changed" (DESIGN.md's badge list), in Design.
- P3-F9 `[INFORMATIONAL] (confidence: 9/10) app/Evergreen/Model/AppModel+Guardrail.swift:233` — `var weekTotal: Int { plan.count + weekTrainingRuns.count }`: a skip lowers the week's total ("1 of 2 done"). An intended change for R-P3-6.
- P3-F10 `[INFORMATIONAL] (confidence: 7/10) memory-agent/src/phone/entry.mjs:89` — pre-existing from Part 1: under D10 the first "Usually" answer already teaches, but `preference_learned` fires only at the second answer of a reason, across any days, with `times_said: 2`. A TODO choice at the end.

## Part 3 decision ledger

### R-P3-1: what a "too long" answer teaches
Finding: P3-F2, CRITICAL, confidence 9/10, old change 18 against `memory-agent/src/memory/usual-times.mjs:1`, reviewer: eng review (Part 3).
Plan baseline: the original change 18 (2026-12-07, never re-decided): "for a standing 'too long' or 'too hard' on a weekday/hour, the session is at most 80% of the minutes it had when declined, never under 20 minutes". D10 (approved 2026-12-08) made a "Usually" answer teach the time the person picked, one answer being enough. D4 (approved) keeps a harness copy of "the length cut (Part 3)" pinned by the fixture.
Runtime evidence: no length rule exists on either side. The answer line keeps the person's pick (`facts.mjs:168`). The harness's own shortest session is 20 min (`workouts.py:36`); a real person's planned length is at least 15 min (`HistoryPlan.swift:36`).
Comparison grid:

| Choice | Current | A | B |
| --- | --- | --- | --- |
| R-P3-1 what a "too long" answer teaches | old change 18: 80% of the declined length, never under 20 min, after two answers | the length the person picked in the sheet becomes the cap | 80% of the length the workout had when declined, rounded to 5 min, never under 20 min |
| What Shorter offers in the sheet | not built | two lengths, about ¾ and ½ of the planned length, in 5-minute steps, at least 15 min | one row, the 80% length |
| The answer line's ending | none | ", cut to 25 min" (the pick) | ", cut to 35 min" (the 80% length) |
| Keeps shrinking week after week | — | no: a fixed cap | no: a fixed cap |
| Answers needed | two (old text) | one (D10, approved) | one (D10, approved) |
| R-P3-2 which workouts an answer covers | pending | pending | pending |
| R-P3-3 what Easier does | pending | pending | pending |
| D4 harness copy and fixture | approved | unchanged | unchanged |

Question D42:
D42 — When someone shortens a workout and says it's usually too long, what should Evergreen learn?

Project: Evergreen learning loop, Part 3 (docs/designs/evergreen-learning-loop.md, branch claude/upbeat-clarke-3b124c).

ELI10: In Part 1 you decided (D10) that "Usually" teaches exactly the time the person picked, and one answer is enough. The old Part 3 text, written before that, said a "too long" answer cuts the workout to 80% of its length, never under 20 minutes. With the D10 approach, "Shorter" offers two lengths (for a 45-minute run, 35 and 25 minutes), and "Yes, usually" makes the picked one the most that workout will be from then on. With the 80% approach, "Shorter" is one fixed option (35 minutes) and that becomes the cap.

Stakes: this decides what the sheet offers and what the memory keeps. Both stop shrinking after one cut, and both go to the harness through the shared fixture (D4).

Recommendation: A because it is your D10 rule applied to length: the person says the length, and Evergreen does exactly that.

Pros / cons:
A) ✅ the person's own choice, like Part 1 ✅ two lengths to pick from ❌ one more row in the sheet
B) ✅ one tap, one fixed rule ❌ ignores what the person would have picked, the problem D10 fixed for time

Net: A keeps one rule for every "Usually" answer: what the person picked.

Note: options differ in kind, not coverage — no completeness score.
Header: Shorter
Options:
A) The length they pick (recommended)
Shorter offers about three quarters and about half of the planned length (5-minute steps, at least 15 min). "Yes, usually" stores the pick (", cut to 25 min") and that weekday's workout is at most that long from then on; one already shorter is left alone. Human ~1 day / CC ~40 min with the fixture cases. Low risk.
B) 80% of the length
Shorter is one row at 80% of the planned length (5-minute steps, never under 20 min). "Yes, usually" stores that length and it becomes the cap. Human ~1 day / CC ~40 min. Low risk, but the person can't choose how much shorter.

State: approved
Actual answer: A) The length they pick (D42, 2026-12-11)
Accepted scope: Shorter offers about three quarters and about half of the planned length (5-minute steps, at least 15 min, only lengths under the planned one). "Yes, usually" stores the pick as an ending on the answer line (", cut to 25 min"), one answer being enough (D10). A matching workout is at most that long from then on; one already at or under it is left alone, so it never keeps shrinking. The harness copy and the fixture cases follow (D4). Which workouts an answer covers stays pending (R-P3-2); Easier stays pending (R-P3-3).
History: none


### R-P3-2: which workouts a length or easy answer covers
Finding: P3-F2 (its second half), CRITICAL, confidence 9/10, old change 18 ("on a weekday/hour") against `memory-agent/src/memory/usual-times.mjs:10`, reviewer: eng review (Part 3).
Plan baseline: the original change 18: "a standing 'too long' or 'too hard' on a weekday/hour". Part 1 as built keys a time answer on the weekday and hour of the planned start (`slotKey(weekday, hour)`, `usual-times.mjs:10`).
Runtime evidence: the harness places a session at the whole-hour median of the person's history (`workouts.py:180`, `"hour": round(st.median(...))`), the phone at 15-minute steps (`HistoryPlan.swift:38`), so their hours can differ (second opinion S6). A learned move changes the hour of a workout (Part 1). The phone's and the demo's plans have one workout per weekday (`HistoryPlan.swift:63`, `PinnedPlan.swift:23`).
Comparison grid:

| Choice | Current | A | B |
| --- | --- | --- | --- |
| R-P3-2 which workouts a length or easy answer covers | old change 18: that weekday and hour | that weekday's workout of the same activity, at any time | that weekday's workout starting in the same hour (Part 1's key) |
| After a learned move to another hour | — | still covered | covered only because the app stores the hour from before the move |
| The harness's preview shows it | — | whenever weekday and activity match | only when the harness puts the session in the same hour (S6: often not) |
| The question and Your data | — | "Is 45 min usually too long for your Wednesday run?"; "Wednesday runs: 45 min is usually too long. Planned at 25 min." | "Is 45 min usually too long for your Wednesday 7 AM run?"; "Wednesdays around 7 AM: 45 min is usually too long. Planned at 25 min." |
| Forget removes | — | that weekday and activity's answers of that kind | that weekday and hour's answers of that kind |
| Time answers (Part 1) | weekday and hour | unchanged | unchanged |
| R-P3-1 what a "too long" answer teaches | approved, A (D42) | unchanged | unchanged |
| R-P3-3 what Easier does | pending | pending | pending |

Question D43:
D43 — When someone says their Wednesday run is usually too long (or too hard), which future workouts should that cover?

Project: Evergreen learning loop, Part 3 (docs/designs/evergreen-learning-loop.md, branch claude/upbeat-clarke-3b124c).

ELI10: In Part 1 a time answer is tied to the weekday and the hour ("7 AM on Wednesdays is too early"), because the hour is what the person complained about. A length or effort answer is about the workout itself: "my Wednesday run is too long." It can be tied to the Wednesday run at any time of day, or only to a Wednesday run starting at that same hour. The hour matters more than it looks: Part 1 can move that run to 8:30, and the harness's preview often places it at a different hour from the phone.

Stakes: with the hour, the answer can quietly miss its workout: after a learned move, and in the harness's preview. Without it, it covers that weekday's run wherever it sits; each day has one planned workout, so it can't reach a different one.

Recommendation: A because the person's words are about the run, not the hour, and only A shows the change in the harness's preview reliably.

Pros / cons:
A) ✅ follows the workout wherever it moves ✅ the preview shows it ✅ plainer wording ❌ a second key next to Part 1's weekday and hour
B) ✅ the same key as Part 1 ❌ misses the workout when its hour differs, as it often does in the preview

Net: A makes the answer stick to the workout the person meant.

Note: options differ in kind, not coverage — no completeness score.
Header: Which runs
Options:
A) Weekday and activity (recommended)
A length or easy answer covers that weekday's workout of the same activity at any time, on the phone and in the harness's preview. The question and Your data name it that way ("your Wednesday run", "Wednesday runs"); Forget removes that weekday and activity's answers of that kind. Part 1's time answers keep their weekday and hour. Human ~2h / CC ~10 min more in the fixture. Low risk.
B) Weekday and hour
A length or easy answer covers that weekday's workout starting in the same hour, as time answers do; the app stores the hour from before any learned move. The question and Your data name the hour; Forget removes that weekday and hour's answers of that kind. Human ~2h / CC ~10 min. Low risk, but the preview often misses it.

State: approved
Actual answer: A) Weekday and activity (D43, 2026-12-11)
Accepted scope: a length or easy answer covers that weekday's workout of the same activity at any time, on the phone and in the harness's preview. The question and Your data name it that way ("Is 45 min usually too long for your Wednesday run?", "Wednesday runs: 45 min is usually too long. Planned at 25 min."); Forget removes that weekday and activity's answers of that kind. Part 1's time answers keep their weekday and hour. The fixture gains the cases (D4). What Easier does stays pending (R-P3-3).
History: none


### R-P3-3: what "Keep it easy" does
Finding: P3-F3, CRITICAL, confidence 8/10, `app/Evergreen/Model/AppModel+Intensity.swift:20`, reviewer: eng review (Part 3).
Plan baseline: the original changes 16 and 18 (2026-12-07): `ease(_:)` recorded as a `shrink`, and "too hard" cuts the session to 80% and "also marks it easy". Part 2 (approved): an eased session's row reads "usually hard, kept easy" (D17) and the sheet's sentence gives the easy talk test (D26).
Runtime evidence: the harness's own easing cuts and caps: `s["minutes"] = max(MIN_SESSION, round(s["minutes"] * 0.8))`, `s["effort"] = min(s["effort"], 4.0)` (`workouts.py:235`, `:236`). The phone's own "kept easy" keeps the length: "Your usual \(day) \(noun), kept easy: your load is up ..." (`HistoryPlan.swift:114`). `isKeptEasy` reads only the plan's focus and load (`AppModel+Intensity.swift:20`). With D42 and D43, Shorter already sets the length for that weekday's workout.
Comparison grid:

| Choice | Current | A | B |
| --- | --- | --- | --- |
| R-P3-3 what "Keep it easy" does | old text: 80% of the length, and easy | keeps the length; the workout counts as kept easy | 80% of the length (5-minute steps, at least 15 min), and kept easy |
| The row after it | — | "Run · 45 min · usually hard, kept easy" | "Run · 35 min · usually hard, kept easy" |
| A "too hard" answer's line ending | — | ", kept easy" | ", kept easy, cut to 35 min" |
| The harness for a kept-easy session | — | effort at most 4 and a "→ easy" tag, same length | effort at most 4, a "→ easy" tag and 80% of the minutes, as its readiness easing |
| Matches | — | the phone's own "kept easy" (`HistoryPlan.swift:114`) | the harness's readiness easing (`workouts.py:235`) |
| Overlap with Shorter | — | none: Shorter sets the length, Keep it easy the effort | both shorten; an Easier after a Shorter shortens again |
| Hidden when already kept easy | — | yes | yes |
| R-P3-1 what a "too long" answer teaches | approved, A (D42) | unchanged | unchanged |
| R-P3-2 which workouts | approved, A (D43) | unchanged | unchanged |

Question D44:
D44 — When someone taps "Keep it easy" on a workout (or says it's usually too hard), should it also get shorter?

Project: Evergreen learning loop, Part 3 (docs/designs/evergreen-learning-loop.md, branch claude/upbeat-clarke-3b124c).

ELI10: Each plan row shows two things you can now change: how long ("45 min") and how hard ("likely hard"). Shorter changes the length to what the person picks (D42). "Keep it easy" can change only how hard: the row then reads "usually hard, kept easy" and the sheet says "You could talk in full sentences". Or it can also cut the length to 80%, the way the harness eases a session after a poor night. The old text did the second.

Stakes: with a cut, Easier and Shorter overlap, and someone who wants an easy 45 minutes can't get it. Without a cut, a person who finds it too hard and too long taps both.

Recommendation: A because it keeps one control per thing on the row, matches the phone's own "kept easy" (which never changes the length), and leaves length to the answer the person already picks.

Pros / cons:
A) ✅ one change per control ✅ the same as the phone's own "kept easy" ✅ an easy 45 minutes is possible ❌ the harness's readiness easing does cut, so the two easings differ
B) ✅ the same as the harness's readiness easing ❌ overlaps with Shorter ❌ the person can't keep the length

Net: A keeps "how long" and "how hard" as two separate answers.

Note: options differ in kind, not coverage — no completeness score.
Header: Easier
Options:
A) Same length, kept easy (recommended)
"Keep it easy" marks the workout kept easy and keeps its length: the row reads "usually hard, kept easy", the sheet gives the easy talk test. "Yes, usually" stores ", kept easy"; the harness gives that session effort at most 4 and a "→ easy" tag, same length. Human ~1 day / CC ~40 min with the fixture cases. Low risk.
B) 80% and kept easy
"Keep it easy" also cuts the workout to 80% (5-minute steps, at least 15 min), like the harness's readiness easing. "Yes, usually" stores ", kept easy, cut to 35 min"; the harness also cuts that session to 80%. Human ~1 day / CC ~45 min. Low risk, but it overlaps with Shorter.

State: approved
Actual answer: A) Same length, kept easy (D44, 2026-12-11)
Accepted scope: "Keep it easy" records an `ease` action that keeps the workout's length; `isKeptEasy` counts it, so the row reads "usually hard, kept easy" and the sheet gives the easy talk test (D17, D26). The row is hidden on a workout already kept easy. "Yes, usually" stores ", kept easy" for that weekday and activity (D43). The harness gives a matching session effort at most 4 and a tag ending "→ easy", same length, pinned by fixture cases (D4).
History: none


### R-P3-4: where a skipped workout shows, and how it is undone
Finding: P3-F1, CRITICAL, confidence 9/10, `app/Evergreen/Model/AppModel+Today.swift:51`, reviewer: eng review (Part 3).
Plan baseline: the original change 15 (2026-12-07): "A skipped plan item leaves the plan and the calendar, can be undone, and never counts as a miss or books a comeback." Nothing says where the Undo is.
Runtime evidence: an action is a card only while its item is in `plan` (`guard let id = action.planItemId, let item = plan.first(where: { $0.id == id })`, `AppModel+Today.swift:51`), and only the newest action gets a card (`latestAction`, `AppModel.swift:237`). Today's list shows `model.plan` (`TodayPlanSection.swift:32`). A missed workout stays as a muted row with "Next time" (`PlanRow.swift:112`); a moved one stays as a row that opens the sheet again.
Comparison grid:

| Choice | Current | A | B |
| --- | --- | --- | --- |
| R-P3-4 where a skipped workout shows | old change 15: leaves the plan and calendar, "can be undone", no place named | stays on Today's list and the week as a muted row, "Skipped" where "Next time" goes, no strikethrough; tapping it opens the sheet with only "Put it back"; Today's card also says "Skipped" with Undo | leaves Today's list; Today's card says "Skipped" with Undo |
| Undo after a newer action takes the card | — | yes, from the row, until the workout would have started | no |
| Card's Undo (the skip found by its `before` slot) | never shows (P3-F1) | until the workout would have started | until the workout would have started |
| Calendar, notifications, Watch line, agent's plan | — | gone | gone |
| The week's count ("1 of 2 done") | counts `plan` | drops by one (P3-F9) | drops by one (P3-F9) |
| Files beyond the rest of Part 3 [estimated] | — | 2 (`TodayPlanSection.swift`, `PlanRow.swift`) | 0 |
| R-P3-5 whether "not today" is stored | pending | pending | pending |
| D42, D43, D44 | approved | unchanged | unchanged |

Question D45:
D45 — After someone skips a workout, where should it show, and how do they take the skip back?

Project: Evergreen learning loop, Part 3 (docs/designs/evergreen-learning-loop.md, branch claude/upbeat-clarke-3b124c).

ELI10: Skip takes the workout off the plan, the calendar, the notifications and the Watch, so it is never a miss and never books a comeback. The old text said a skip "can be undone", but in today's code the Undo card can't appear for a workout that's no longer on the plan, and only the newest change ever has a card. So a skip on Monday for Thursday would lose its Undo as soon as anything else happened. Either the skipped workout stays on Today's list as a quiet "Skipped" row you can tap to put back, or it disappears and Undo lives only on the card.

Stakes: with B, a skip becomes permanent once a newer change replaces the card, and the person has no way to see what they skipped. With A, two more files change.

Recommendation: A because a skip should be as easy to take back as a move, and a moved workout already stays on the list where it can be changed again.

Pros / cons:
A) ✅ always visible and reversible until it would have started ✅ the same pattern as moved and missed rows ❌ two more files and one more row style
B) ✅ the smallest change ❌ Undo disappears once a newer change takes the card ❌ the skipped workout vanishes from view

Net: A keeps a skip visible and reversible.

Note: options differ in kind, not coverage — no completeness score.
Header: Skipped row
Options:
A) Muted row and card (recommended)
The skipped workout stays on Today's list and the week as a muted row with "Skipped" (no strikethrough, never red); tapping it opens the sheet with only "Put it back" until it would have started. Today's card says "Skipped" with Undo, found by its before slot. Off the calendar, notifications, Watch and the agent's plan. Human ~4h / CC ~20 min. Low risk.
B) Card only
The skipped workout leaves Today's list. Today's card says "Skipped" with Undo, found by its before slot, until the workout would have started or a newer change takes the card. Off the calendar, notifications, Watch and the agent's plan. Human ~2h / CC ~10 min. Low risk, but the Undo can disappear early.

State: approved
Actual answer: A) Muted row and card (D45, 2026-12-11)
Accepted scope: a `skip` action takes the workout off `plan`, so off the calendar, the notifications, the Watch line and the agent's plan (never a miss, never a comeback). It stays on Today's list and the week as a muted row with "Skipped" in place of "Next time" (no strikethrough, never red); tapping it opens the sheet with only "Put it back" until it would have started. Today's card says "Skipped" with Undo, found by the action's `before` slot, until the workout would have started. The week's count drops by one. Adds `TodayPlanSection.swift` and `PlanRow.swift` to the files. Whether "not today" is stored stays pending (R-P3-5).
History: none


### R-P3-5: whether a skip is stored in the memory
Finding: P3-F4, CRITICAL, confidence 8/10, `memory-agent/src/phone/entry.mjs:89`, reviewer: eng review (Part 3).
Plan baseline: the original change 20 (2026-12-07): "'Not today' is stored and skips this one. It changes no future plan in step 1." Part 1's rule (built): "An answer is stored only on 'Yes, usually'."
Runtime evidence: a stored tap stages, with uploads allowed (`sendsMemoryEvents`, `AppModel.swift:371`), `recommendation_declined` with its reason (`entry.mjs:88`), and the second tap of one reason promotes a standing entry and stages `preference_learned` with `times_said: 2` (`entry.mjs:89`). Standing entries live in the preferences file, which the planner text carries in full (`planner-text.mjs:28`) to the harness (D18). Nothing reads "not today" to change a plan.
Comparison grid:

| Choice | Current | A | B |
| --- | --- | --- | --- |
| R-P3-5 a skip in the memory | old change 20: stored as a "not today" tap, standing entries as for any reason | nothing stored; the skip is a recorded action on the phone only | a "not today" tap is stored, never promoted to a standing entry |
| Amplitude, with uploads allowed | — | nothing new | `recommendation_declined` with reason `not_today` per skip |
| `preference_learned` | would fire at the second skip | never for a skip | never for a skip |
| The harness's memory | — | unchanged | each skip as a tap in the feedback file (sent only as a count, `planner-text.mjs:42`) |
| Data for the outcomes report (step 2, not in scope) | — | none yet; skips are in the phone's action log | skips per weekday and hour |
| Part 1's rule "stored only on 'Yes, usually'" | in effect | kept | an exception for skips |
| D42 to D45 | approved | unchanged | unchanged |

Question D46:
D46 — When someone skips a workout ("not today"), should Evergreen's memory store it?

Project: Evergreen learning loop, Part 3 (docs/designs/evergreen-learning-loop.md, branch claude/upbeat-clarke-3b124c).

ELI10: A skip never changes a future plan; that's already settled. The old text still stored each skip in the memory as a "not today" answer. In today's memory code that does two more things: with uploads allowed, each one becomes an analytics event, and the second skip makes a "standing preference" that sends a "preference learned" event, even though nothing was learned. Part 1's rule is to store an answer only when the person says "Yes, usually".

Stakes: storing skips would give a later outcomes report something to count, but it means analytics about when someone skipped, and it breaks Part 1's rule. Not storing keeps the skip on the phone, where Undo already needs it.

Recommendation: A because nothing uses a stored skip yet, it keeps Part 1's rule, and it sends nothing new off the phone.

Pros / cons:
A) ✅ Part 1's rule holds ✅ nothing new leaves the phone ✅ no memory change ❌ no skip data for a later outcomes report
B) ✅ the outcomes report could count skips ❌ an analytics event per skip ❌ an exception to Part 1's rule, and a store change so skips never promote

Net: A stores only what changes a plan, which a skip does not.

Note: options differ in kind, not coverage — no completeness score.
Header: Store skip
Options:
A) Store nothing (recommended)
A skip is a recorded action on the phone only: no tap, no analytics event, no standing entry. Part 1's rule (stored only on "Yes, usually") holds. Human ~0 / CC ~0 beyond the skip itself. Low risk.
B) Store, never promote
Each skip stores a "not today" tap and, with uploads allowed, stages recommendation_declined with reason not_today; the store never turns "not today" into a standing entry or preference_learned. Human ~3h / CC ~15 min with a store test. Low risk, but analytics now records skips.

State: approved
Actual answer: B) Store, never promote (D46, 2026-12-11; against the recommendation)
Accepted scope: each skip stores one "not today" tap (`Declined 1 run suggested for Thu 18:00 as not today (recommendation rec_...)`) and, with uploads allowed, stages `recommendation_declined` with reason `not_today`. The store never turns "not today" into a standing entry or `preference_learned` (a change in `feedback.mjs`, with a store test). No question is asked and no future plan changes. Part 1's rule gains one exception: a skip is stored without "Yes, usually". What an Undo of the skip does to its stored tap is not covered by this answer (P3-A1, Section 1).
History: none


### R-P3-6: what Undo does to a stored skip
Finding: P3-A1, INFORMATIONAL, confidence 8/10, `memory-agent/src/store/feedback.mjs:541`, reviewer: eng review (Part 3, Section 1).
Plan baseline: D46 (approved): each skip stores one "not today" tap and, with uploads allowed, stages `recommendation_declined`. D45 (approved): a skip can be undone until the workout would have started. Neither says what Undo does to the tap.
Runtime evidence: `forgetRecommendation(store, recId)` removes one tap and refuses that id afterwards (`feedback.mjs:541`); Part 1's answers already make a fresh id each time, so a later skip of the same workout is its own tap. The outbox can drop a whole day's pending events (`forgetDay`, `outbox.mjs:214`) but not one event, and the tick that follows a change flushes staged events within about a minute (`syncMemory`, `AppModel.swift:376`), so the skip's event is usually sent before any Undo.
Comparison grid:

| Choice | Current | A | B |
| --- | --- | --- | --- |
| R-P3-6 Undo of a skip and its tap | not specified | Undo forgets that skip's tap (`memoryForget` by its recommendation id) | the tap stays: the person did say "not today" once |
| The memory after an undone skip | — | no "not today" tap for it | a "not today" tap for a workout that went ahead |
| An event already staged or sent | — | stays; no retraction event (none exists for one event) | stays |
| A later skip of the same workout | — | a new tap with a new id | a second tap |
| A failed forget | — | the Undo still happens; the failure is logged in the memory category | — |
| D45, D46 | approved | unchanged | unchanged |

Question D47:
D47 — When someone undoes a skip, should Evergreen also forget the "not today" it stored?

Project: Evergreen learning loop, Part 3 (docs/designs/evergreen-learning-loop.md, branch claude/upbeat-clarke-3b124c).

ELI10: Your D46 answer stores each skip as a "not today" answer in the memory. A skip can be undone until the workout starts (D45), often seconds later after a mis-tap. The memory can then either forget that one "not today", or keep it as something the person did say. Either way the analytics event has usually gone out already; the memory has no way to take back one event.

Stakes: this decides whether the memory, and any later count of skips, includes skips the person took back. The plan is the same either way.

Recommendation: A because an undone skip is usually a change of mind or a mis-tap, and the memory should keep what stood, not what was taken back.

Pros / cons:
A) ✅ the memory holds only skips that stood ✅ uses the existing forget ❌ the analytics event for it remains
B) ✅ nothing more to build ❌ the memory counts skips that never happened

Net: A keeps the memory's "not today" answers true.

Note: options differ in kind, not coverage — no completeness score.
Header: Undo skip
Options:
A) Forget it (recommended)
Undo of a skip also forgets its "not today" tap by its recommendation id; a later skip of the same workout stores a new one. An event already staged or sent stays. A failed forget doesn't block the Undo and is logged. Human ~2h / CC ~10 min with a test. Low risk.
B) Keep it
Undo puts the workout back and the "not today" tap stays in the memory. Human ~0 / CC ~0. Low risk, but the memory keeps skips that were taken back.

State: approved
Actual answer: A) Forget it (D47, 2026-12-11)
Accepted scope: Undo of a skip, from the card or the "Skipped" row, also forgets that skip's "not today" tap by its recommendation id (`memoryForget`, `forgetRecommendation`); a later skip of the same workout stores a new tap with a new id. An event already staged or sent stays. A failed forget doesn't block the Undo and is logged in the memory category. With a test.
History: none


### R-P3-7: Part 3's regression contract
Finding: test review, CRITICAL, confidence 8/10, reviewer: eng review (Part 3, Section 3). Part 3 changes code that existing behavior depends on: the plan fold (`AppModel.swift:200`), the action card (`AppModel+Today.swift:51`), the eased signal (`AppModel+Intensity.swift:20`), `reconcileLearned` (`AppModel.swift:687`), the answer line and its parsers (`facts.mjs:164`, `:390`), the store's standing entries (`feedback.mjs`), `memoryDraft` (`entry.mjs:112`), the harness's session building (`workouts.py:198`) and the shared fixture.
Plan baseline: D5 (approved) preserves P1 to P5 with I1 to I3; P4 ("a planned workout that wasn't skipped is still a miss ... and still books a comeback") was left to Part 3 (T4). D19 and D39 (approved) add P6 to P12 and I4 to I9; D21 pins P3 on the golden weeks. Nothing covers Part 3's other changes.
Runtime evidence: `LearningTests` (15 cases, `LearningTests.swift:46` to `:267`), `preferences-fixture.test.mjs` (the 10 cases, `:12`), `test_workouts.py` (the fixture at `:127`, golden weeks at `:211`), `StandInAgentTests` (misses and comebacks, `:66`), `IntensityTests`, `IntensityContractTests` and `TodayCardTests` cover today's behavior; none asserts it against these changes.
Comparison grid:

| Choice | Current | A | B |
| --- | --- | --- | --- |
| R-P3-7 Part 3 contract | P4 open (T4); nothing else | P4 and P13 to P17 preserved, I10 to I15 intended, each with a unit test at its owner; the PR's recorded simulator demo shows the sheet, a skip and its Undo | the same, plus XCUITest flows for Shorter with "Yes, usually", Keep it easy, and Skip with Undo from the row |
| D5, D19, D21, D39 contracts | approved | carried | carried |
| D41 to D47 | approved | unchanged | unchanged |

Preserve:
- P4 (D5). A planned workout that wasn't skipped is still a miss when not done and still books a comeback. Assert: one skipped and one unskipped workout in the same week; only the unskipped one books a comeback (`StandInAgentTests`).
- P13. Part 1's time answers behave as before. Assert: the 10 timing cases in `preferences.json` pass unchanged on both sides, and `LearningTests` stays green.
- P14. With no length or easy answer, the plan, the calendar and the harness's preview are as today. Assert: the golden weeks (D19, D21) pass untouched; `withNothingLearnedThePlanIsUnchangedAndNothingIsRecorded` stays green.
- P15. Lines written before Part 3 still read, and standing entries for the other four reasons still form. Assert: a feedback file with ", moved to" lines and lines with no ending gives the same index text and standing entries (extends P2).
- P16. A workout with no `ease` action gets Part 2's guess and words exactly as before. Assert: the intensity fixture passes unchanged on both sides; `isKeptEasy` for a workout without an `ease` equals its Part 2 value.
- P17. The slot defense's move and shrink, and their card words, are unchanged. Assert: the existing `defend-` cases in `StandInAgentTests` and `ActionCopy.lead` stay green.

Intended changes:
- I10. The change sheet gains Shorter (two lengths), Keep it easy and Not today, and the length and easy questions (D42 to D44).
- I11. Answer lines can end ", cut to N min" or ", kept easy"; `memoryDraft`'s changes carry `end` and `easy`, matched by weekday and activity (D42, D43, D44).
- I12. A skip takes the workout off the plan, the calendar, the notifications, the Watch and the agent's plan; it shows as a muted "Skipped" row with "Put it back"; the week's count drops by one (D45, P3-F9).
- I13. Each skip stores a "not today" tap and, with uploads allowed, stages `recommendation_declined` with `not_today`; "not today" never becomes a standing entry or `preference_learned`; Undo forgets the tap (D46, D47).
- I14. The harness caps a matching session at the picked length and gives a kept-easy one effort at most 4 and a "→ easy" tag, pinned by new fixture cases (D4, D42 to D44).
- I15. An `ease` in effect makes `isKeptEasy` true: the row reads "usually hard, kept easy", the sheet gives the easy cue, the Watch line follows (D44).

Question D48:
D48 — What must stay the same when Part 3 ships, and how deeply should the new sheet flows be tested?

Project: Evergreen learning loop, Part 3 (docs/designs/evergreen-learning-loop.md, branch claude/upbeat-clarke-3b124c).

ELI10: Part 3 touches code people already rely on: how the week is built, Today's Undo card, Part 1's usual times, Part 2's "kept easy" word, the memory's answer lines and the harness's preview. Before building, we list what must not change (P4 and P13 to P17), what is meant to change (I10 to I15), and a test for each line. One choice is yours: test the sheet's new flows with fast unit tests at each owner, or also with slower UI tests that tap through the sheet like a person would.

Stakes: without the list, a change to Part 1's times, Part 2's words or the comeback rule could ship unnoticed. UI tests catch tap and layout problems that unit tests miss, but they are slower and more brittle; the PR's recorded simulator demo already shows the flows on screen.

Recommendation: A because every flow ends in one owner (`shorten`, `ease`, `skip`, `sayUsually`, `memoryDraft`) that unit tests cover fully, it matches your D39 choice for Part 2, and the recorded demo shows the screens.

Pros / cons:
A) ✅ the full contract with fast, stable tests ✅ the same depth as Part 2 (D39) ✅ the recorded demo covers the visible flows ❌ a tap or layout bug in the sheet is caught only on screen
B) ✅ the same, plus taps through the real sheet ❌ slower, more brittle tests and about an hour more to build

Net: A protects every promise with tests that stay green for the right reasons.

Completeness: A 9/10 (every line unit-tested, flows shown in the demo), B 10/10 (every line tested, flows also driven by UI tests).
Header: Regression
Options:
A) Approve, unit tests (recommended)
Preserve P4 and P13 to P17, accept I10 to I15, each with a unit test at its owner, on top of D5, D19 and D39. The PR's recorded simulator demo shows Shorter with "Yes, usually", Keep it easy, a skip and its Undo. Human ~1 day / CC ~40 min. Low risk.
B) Approve, add UI tests
The same contract, plus XCUITest flows for Shorter with "Yes, usually", Keep it easy, and a skip undone from its row. Human ~2 days / CC ~1.5h. Low risk; a slower suite and more upkeep.

State: approved
Actual answer: A) Approve, unit tests (D48, 2026-12-11)
Accepted scope: preserve P4 and P13 to P17 and accept I10 to I15, each with a unit test at its owner, on top of D5, D19 and D39 (with D21's P3). The PR's recorded simulator demo shows Shorter with "Yes, usually", Keep it easy, a skip and its Undo.
History: none


### R-P3-8: TODO, `preference_learned` at the first "Usually" answer
Finding: P3-F10, INFORMATIONAL, confidence 7/10, `memory-agent/src/phone/entry.mjs:89`, reviewer: eng review (Part 3, TODO choices).
Plan baseline: D10 (approved): one "Usually" answer is enough. Part 1 kept the store's standing entries ("Part 1 does not read standing entries"); D46 stops "not today" from promoting.
Runtime evidence: `if (tap.promoted) events.push(buildEvent('preference_learned', ..., { reason: a.reason, times_said: 2 }, ...))` (`entry.mjs:89`): the event fires only at the second tap of one reason, on any weekdays, though the first answer already changes the plan. Nothing reads standing entries.
Proposed TODO (TODOS.md, new section "Learning loop follow-ups"):

    ### `preference_learned` at the first "Usually" answer
    **What:** Stage `preference_learned` when a "Usually" answer is stored, with `times_said: 1`, instead of at the second tap of one reason.
    **Why:** Since D10 one answer teaches, but the event fires only at the second answer of a reason across any weekdays (`memory-agent/src/phone/entry.mjs:89`), so analytics undercounts learned preferences and dates them late.
    **Context:** The store still promotes two taps of one reason to a standing entry (`feedback.mjs`), which nothing reads since D10; Part 3 (D46) already stops "not today" from promoting. Start in `memoryTap` and `memory-agent/docs/AMPLITUDE.md`; check the privacy wording with task T9.
    **Effort:** S
    **Priority:** P3
    **Depends on:** Part 3 (D46's change in `feedback.mjs`)

Comparison grid:

| Choice | Current | A | B | C |
| --- | --- | --- | --- | --- |
| R-P3-8 the `preference_learned` follow-up | not recorded | added to TODOS.md as P3 | not recorded | built in Part 3: the event fires at each stored "Usually" answer with `times_said: 1` |
| What the event means in analytics | the second answer of a reason | unchanged until the TODO | unchanged | each preference learned, when learned |
| D46, D47 | approved | unchanged | unchanged | unchanged |

Question D49:
D49 — Should the plan record a follow-up so the "preference learned" analytics event fires at the first "Usually" answer?

Project: Evergreen learning loop, Part 3 (docs/designs/evergreen-learning-loop.md, branch claude/upbeat-clarke-3b124c).

ELI10: Since your D10 answer, one "Yes, usually" already changes the plan. But the memory still sends its "preference learned" analytics event only when the same reason is given a second time, on any day, as the old two-answer rule did. So analytics shows fewer learned preferences than people actually taught, and later. Part 3 doesn't need this fixed; it's a note so it isn't forgotten.

Stakes: no change to what people see. Only the analytics count is off until it's fixed. Fixing it now changes what an existing event means, in this pull request.

Recommendation: A because Part 3 works without it, and changing what an analytics event means deserves its own small change with its doc.

Pros / cons:
A) ✅ recorded with where to start ✅ Part 3 stays as decided ❌ the count stays off until then
B) ✅ nothing to track ❌ the undercount is easy to forget
C) ✅ fixed now, in files Part 3 already changes ❌ widens Part 3 and changes an event's meaning mid-stream

Net: A keeps Part 3 focused and leaves a clear starting point.

Note: options differ in kind, not coverage — no completeness score.
Header: TODO event
Options:
A) Add to TODOS.md (recommended)
TODOS.md gets the item above as P3 in a new "Learning loop follow-ups" section. Part 3 is unchanged. Human ~5 min / CC ~2 min. No risk now.
B) Skip
No note. Part 3 is unchanged. No cost; the undercount stays undocumented outside this plan.
C) Build it in Part 3
memoryTap stages preference_learned at each stored "Usually" answer with times_said 1; AMPLITUDE.md and the store test change. Human ~2h / CC ~15 min. Low risk, but it widens this pull request.

State: approved
Actual answer: C) Build it in Part 3 (D49, 2026-12-11; against the recommendation)
Accepted scope: in Part 3, `memoryTap` (`entry.mjs:89`) stages `preference_learned` with `times_said: 1` at each stored "Usually" answer, that is a tap whose line carries the person's pick (", moved to", ", cut to", ", kept easy"), with uploads allowed, instead of at the second tap of a reason. A skip's "not today" tap is not a "Usually" answer and stages none (D46). `memory-agent/docs/AMPLITUDE.md` and the store and phone-entry tests change. Nothing is added to TODOS.md.
History: none


Approval readiness: PASS. Checked the scope record (D41, A, Original arrangement) and R-P3-1 (D42, A), R-P3-2 (D43, A), R-P3-3 (D44, A), R-P3-4 (D45, A), R-P3-5 (D46, B), R-P3-6 (D47, A), R-P3-7 (D48, A), R-P3-8 (D49, C). D4, D5 (P4), D10, D17, D18, D19, D21, D26 and D39 carry forward. P3-F5 to P3-F9, P3-A2, P3-A3, P3-C1 and P3-C2 are corrections or work the approved answers need.

## Part 3 architecture

```
 ChangeWorkoutSheet ──► AppModel.move / shorten / ease / skip ──► ActionRecord (user-…)
   │ Shorter, Keep it easy                         │ skip: memoryTap "not today" (D46, never promoted; Undo forgets it, D47)
   ▼                                               ▼
 "Usually?" ─► MemoryEngine.tap ─► feedback line   plan fold: skip drops the item, ease keeps the slot
   ", cut to 25 min" | ", kept easy" (D42, D44)     ├─► calendar, notifications, Watch, agent snapshot
   ▼                                               └─► Today: card Undo (by before slot), muted "Skipped" row (D45)
 refreshLearned ─► memoryDraft ─► { start, end, easy } per row (weekday+activity, D43)
   ▼
 ≤2 learned actions per workout (slot: move|shrink; ease) ─► isKeptEasy ─► row "usually hard, kept easy"
 plannerMemory ─► answer lines as facts ─► harness: cap minutes, effort ≤4 + "→ easy" tag, before taper/load rules
                                            pinned by contract/fixtures/preferences.json (D4)
```

- P3-A1 `[INFORMATIONAL] (confidence: 8/10) memory-agent/src/store/feedback.mjs:541` — D46 stores each skip, and nothing said what Undo does to it. Settled by D47.
- P3-A2 `[CRITICAL] (confidence: 9/10) app/Evergreen/Model/AppModel.swift:687` — `$0.actionId != want?.id`: one learned action per workout. The first rewrite picked that action's kind by what changed (`move`, else `shrink`, else `ease`), so a workout both moved and kept easy would lose its ease: `isKeptEasy` reads the kind. Correction in change 18: at most two learned actions per workout, one for the slot and one `ease`; `reconcileLearned` keeps every wanted id. No new choice: D44 needs it.
- P3-A3 `[INFORMATIONAL] (confidence: 8/10) memory-agent/src/phone/entry.mjs:55` — hand-synced list: with D43 the harness matches by activity, so it needs the memory's words for HealthKit types (`EVENT_ACTIVITY`) in Python too. The fixture pins it with cases for run, walk and both strength types, so a difference fails the tests. Work D43 and D4 need.
- Design-twice: no new module or boundary. `memoryDraft`'s change gains `end` and `easy`, and `memoryForget` two kinds.
- Red flags: information leakage avoided by the `ease` kind (K6); split ownership none (the memory owns answers, actions own changes); two ways to do one task: the person's and the slot defense's `shrink`, told apart by their id prefixes (`user-`, `defend-`) as today (`ActionCopy.swift:39`); hand-synced list P3-A3.
- Security and privacy: new data leaving the phone, with uploads allowed only: `recommendation_declined` with reason `not_today` (D46), and the length and easy answer lines in the planner request (D18). Task T9 (check the privacy policy's analytics wording) is still open and now covers `not_today` too.
- Production failure per new path: a length or easy answer fails to save (the sheet's "Couldn't save that." with Try again, Part 1); a skip's tap fails to save (the skip still happens; logged); its forget on Undo fails (the Undo still happens; logged); `memoryDraft` fails (the plan as it was); a line the harness can't read (ignored, and the fixture fails first).
- Distribution: no new artifact.

Dispositions: P3-A1 accepted (D47); P3-A2 and P3-A3 accepted as work D44, D43 and D4 need.

## Part 3 code quality

- P3-C1 `[INFORMATIONAL] (confidence: 8/10) app/Evergreen/Views/Today/ChangeWorkoutSheet.swift:17` — the sheet's phases carry a `UsualQuestion`, which only knows too early and too late (`AppModel+Learning.swift:7`). Give it a kind (time, length, easy) so one question type, one `sayUsually` and one set of phases serve all three. Shared-code check: one proven caller today (the time question, `ChangeWorkoutSheet.swift:98`), two proposed (length and easy, changes 16b and 17); a second type would copy the asking, saving, failed and confirmed states.
- P3-C2 `[INFORMATIONAL] (confidence: 8/10) app/Evergreen/Model/HistoryPlan.swift:36` — the 15-minute floor is a literal there and Shorter needs the same floor. Name it once (`HistoryPlan.shortestMinutes`) and use it in both.
- Prior learning applied: ghost-button-fixedsize-overflow (confidence 9/10, from 2026-11-26). The new question's buttons use the sheet's `buttons` helper, which stacks at accessibility sizes.
- Prior learning applied: formatstyle-differs-on-ci (confidence 9/10, from 2026-11-28). Tests of the new questions and reasons compare words and minutes, not clock strings.

Dispositions: P3-C1 and P3-C2 accepted as how the approved behavior is built; no choice.

## Part 3 test review

Frameworks: Swift Testing with the command in `app/README.md` (CLAUDE.md "Running tests"), `node --test` in `memory-agent/`, pytest in `harness/`.

```
CODE PATHS                                                   USER FLOWS
[+] memory-agent facts.mjs: tap line endings                 [+] Change sheet (I10)
  ├── [GAP] ", cut to N min" written and parsed back           ├── [GAP] Shorter: two lengths, none under 15, none ≥ planned
  ├── [GAP] ", kept easy" written and parsed back              ├── [GAP] Shorter → "Yes, usually" → confirmation
  ├── [★★ TESTED] ", moved to HH:MM" (P13)                      ├── [GAP] Keep it easy → question; hidden when already eased
  └── [GAP] old lines without endings (P15)                    ├── [GAP] Just this once / closing stores nothing
[+] feedback.mjs: "not today" never promoted (D46)             ├── [GAP] save fails: "Couldn't save that.", Try again
  ├── [GAP] two skips: no standing entry, no preference_learned└── [GAP] accessibility sizes: answers stacked
  └── [GAP] two "too long" answers still promote (P15)       [+] Skip (I12, I13)
[+] usual-times.mjs: length and easy answers (D42-D44)         ├── [GAP] off plan, calendar, notifications, Watch
  ├── [GAP] latest per weekday+activity wins                   ├── [GAP] muted "Skipped" row; Put it back from the sheet
  ├── [GAP] at most the pick; already shorter left alone       ├── [GAP] card Undo found by before slot, until the start
  ├── [GAP] another activity that day untouched                ├── [GAP] Undo forgets the tap (D47); forget fails: Undo stands
  └── [GAP] time + length + easy on one row                    └── [GAP] week count drops by one
[+] contract/fixtures/preferences.json                       [+] Learned changes on the row
  ├── [★★★ TESTED] 10 timing cases, node + pytest (P13)          ├── [GAP] badge "Changed" / "Moved"; reason first (P3-F7)
  └── [GAP] length, easy, activity-map cases (P3-A3)           ├── [GAP] Put it back, Stop cutting / keeping easy
[+] AppModel shorten / ease / skip, fold, actionUrgency        └── [GAP] Your data lines and Forget for both kinds
  ├── [GAP] skip drops the item; ease keeps the slot         [+] Intensity (I15)
  └── [GAP] skipped ≠ miss, no comeback (P4) [CRITICAL]          ├── [GAP] eased row "usually hard, kept easy", easy cue
[+] AppModel+Learning: ≤2 learned actions (P3-A2)              └── [★★★ TESTED] no ease: Part 2 unchanged (P16)
  ├── [GAP] moved and kept easy: both in effect
  └── [GAP] reconcile keeps both, removes stale ones
[+] harness workouts.py
  ├── [GAP] cap at the pick, before taper/load rules (I14)
  ├── [GAP] kept easy: effort ≤ 4, "→ easy", intensity eased
  └── [★★★ TESTED] golden weeks unchanged without answers (P14)

COVERAGE: 4/30 paths tested (13%)  |  Code paths: 4/18  |  User flows: 0/12 (existing behavior only, as expected for a plan)
QUALITY: ★★★:3 ★★:1  |  GAPS: 26 (0 E2E, 0 eval)
```

Legend: ★★★ behavior + edge + error  |  ★★ happy path  |  ★ smoke check
[→E2E] = needs integration test  |  [→EVAL] = needs LLM eval

Where the tests go (extending existing suites, no new test files): `store-feedback.test.mjs` and `facts-*.test.mjs` (the endings, old lines, "not today" never promoted); `preferences-fixture.test.mjs` with `preferences.json` and `test_workouts.py` (the new cases, both sides; the fixture's change comparison gains `easy` only where present, so the 10 timing cases stay byte-identical); `LearningTests` (shorten, ease, combined learned actions, Your data, Forget); `StandInAgentTests` (P4); `TodayCardTests` (the skip's card and row, the week count); `IntensityTests` (I15, P16); `MemoryEngineTests` (one `memoryDraft` case with an `end` and `easy` on the simulator).

Value cards (critical paths):
- Value: protects=a skipped workout never books a comeback while an unskipped one still does (P4); fails_when=the skip stays in the snapshot's plan or the fold drops the wrong item; why_new=StandInAgentTests covers misses with no skip; seam=none; no_claim=the harness's own tick (none exists)
- Value: protects=a skip's Undo stays reachable until the workout would start (D45); fails_when=actionUrgency looks only in plan, or the row is not listed; why_new=TodayCardTests has no action whose item left the plan; seam=none; no_claim=tap targets on screen (covered by the recorded demo)
- Value: protects=phone and harness cap the same session at the same length and ease it alike (D4, D43, D44); fails_when=either copy or its activity map changes; why_new=the fixture has timing cases only; seam=none; no_claim=the harness's model-written reasons (unchanged prompt)
- Value: protects="not today" never becomes a standing entry or preference_learned (D46); fails_when=syncStanding counts not_today again; why_new=store tests promote every reason today; seam=none; no_claim=Amplitude delivery (outbox mocked)
- Value: protects=a workout both moved and kept easy keeps both (P3-A2); fails_when=reconcileLearned keeps one learned action per workout; why_new=LearningTests has one kind of answer per test; seam=none; no_claim=none beyond protects

LLM scope: the reasons prompt (`workouts.py:317`) is unchanged; the new tags read like the existing ones and `test_wording.py` checks every model-written reason. No eval needed.

Tests made obsolete: none. The fixture test's change comparison widens to include `easy` where present.

Regression contract: D5's P4 is carried here; P13 to P17 and I10 to I15 are approved in R-P3-7 (D48). Test plan artifact: the gstack project folder (`*-claude-upbeat-clarke-3b124c-eng-review-test-plan-20261211-192330.md`).

## Part 3 performance

No issues found. `memoryDraft` still runs once per tick over at most 7 rows and a few small files; the length and easy rule adds one lookup per row. `isKeptEasy` scans the applied actions (tens) once per row. The skipped rows are a filter over the same actions. The harness adds no queries.

## Part 3 NOT in scope

- Learning from a skip: a "not today" tap is stored (D46) but changes no future plan in step 1.
- An outcomes report over the stored skips and ratings (step 2).
- Retracting one analytics event when a skip is undone (D47): the outbox has no single-event retraction.
- Teaching a longer length ("too short") or a harder session: D1's reasons are too long, too hard and not today.
- XCUITest flows for the sheet (D48 chose unit tests and the recorded demo).
- Asking "Usually?" after a skip.

## Part 3 what already exists

- The person's own action and its card (`move(_:to:)`, `AgentCard`): reused for shorten, ease and skip.
- The answer line's ending, the usual-time rule and its harness copy pinned by `preferences.json`: extended with two endings and the length and easy rule, not rebuilt.
- Part 2's eased signal (`isKeptEasy`, the harness's "→ easy" tag) and the talk-test cue: reused for "Keep it easy".
- The sheet's question, confirmation and failure states: one question type with a kind (P3-C1).
- `forgetRecommendation`: reused for Undo of a skip (D47). Your data's Forget rows: extended.

## Part 3 failure modes

| Path | Realistic failure | Covered by | What the person sees |
| --- | --- | --- | --- |
| Length or easy answer | The store can't write | Part 1's failure state, a test | "Couldn't save that." with Try again |
| Skip's tap | The store can't write | A test with a refusing store | Nothing: the skip still happens; logged |
| Undo of a skip | The forget fails | A test (D47) | Nothing: the workout is back; logged |
| Skip | Counted as a miss, or books a comeback | P4 test | Nothing: caught before shipping |
| Skip | Undo unreachable after a newer action | `TodayCardTests` (D45) | The "Skipped" row's Put it back |
| Learned change | Moved and kept easy, one lost | `LearningTests` (P3-A2) | Nothing: caught before shipping |
| Harness | Its copy or activity map drifts | The shared fixture fails the build | Nothing: caught before shipping |
| Analytics | `preference_learned` at the second answer again | A phone-entry test (D49) | Nothing: caught before shipping |

Critical gaps (no test, no handling, silent): 0.

## Part 3 parallelization

| Step | Modules touched | Depends on |
| --- | --- | --- |
| Memory rule, line endings, events | memory-agent (store, memory, phone) | — |
| Fixture and harness copy | contract/fixtures, harness/recommend, harness/tests | the memory rule's line format |
| App contract, fold, card, skipped rows | app Contract, app Model, app Views/Today | — |
| App learning and the sheet | app Memory, app Model, app Views/Today | the memory rule (bundle), the app contract |
| Docs | DESIGN.md, harness/INTEGRATION.md, memory-agent/docs | all of the above |

Lane A: memory rule → fixture and harness. Lane B: app contract, fold, card and skipped rows. Launch A and B together; then the app learning and the sheet after both; docs last. Conflict flag: `AppModel.swift` and `ChangeWorkoutSheet.swift` are touched by lane B and the learning step, so those go one at a time.

## Part 3 implementation tasks
Synthesized from this review's findings. Effort ratios assumed: features about 30x, tests about 50x (human ÷ CC).

- [x] **T31 (P1, human: ~4h / CC: ~15min)** — app contract — `skip` and `ease` kinds, the fold, their card words and the row badge (carries T5)
  - Surfaced by: P3-F3, K6, D44, D45, P3-F8
  - Files: `app/Evergreen/Contract/Contract.swift`, `app/Evergreen/Model/AppModel.swift`, `app/Evergreen/Views/Shared/ActionCopy.swift`, `app/Evergreen/Views/Today/AgentCard.swift`, `app/Evergreen/Views/Today/PlanRow.swift`
  - Verify: P4 and P17 tests
- [x] **T32 (P1, human: ~1d / CC: ~30min)** — app model — `shorten`, `ease`, `skip`; `isKeptEasy` reads `ease`; the skip's card by its before slot; the "Skipped" row; the change's reason first; Undo forgets the skip's tap
  - Surfaced by: P3-F1, P3-F7, P3-F9, D45, D47, I15
  - Files: `app/Evergreen/Model/AppModel.swift`, `AppModel+Today.swift`, `AppModel+Intensity.swift`, `TrainingInsights.swift`, `app/Evergreen/Views/Today/TodayPlanSection.swift`, `PlanRow.swift`
  - Verify: `TodayCardTests`, `IntensityTests`, `StandInAgentTests`
- [x] **T33 (P1, human: ~1.5d / CC: ~45min)** — app views — The sheet's Shorter, Keep it easy and Not today; one question type with a kind; DESIGN.md
  - Surfaced by: D42, D44, D45, P3-C1, P3-C2
  - Files: `app/Evergreen/Views/Today/ChangeWorkoutSheet.swift`, `app/Evergreen/Model/AppModel+Learning.swift`, `app/Evergreen/Model/HistoryPlan.swift`, `DESIGN.md`
  - Verify: the simulator at default and accessibility sizes, light and dark; the recorded demo (T38)
- [x] **T34 (P1, human: ~1.5d / CC: ~45min)** — memory-agent — Line endings, the length and easy rule by weekday and activity, `memoryDraft`'s `end` and `easy`, forget kinds, "not today" never promoted, `preference_learned` at the first answer, the rebuilt bundle
  - Surfaced by: D42, D43, D44, D46, D47, D49, P3-F5
  - Files: `memory-agent/src/store/facts.mjs`, `feedback.mjs`, `memory-agent/src/memory/usual-times.mjs`, `memory-agent/src/phone/entry.mjs`, `app/Evergreen/Resources/Memory/memory-phone.js`, `memory-agent/docs/PREFERENCE.md`, `PHONE.md`, `AMPLITUDE.md`
  - Verify: `cd memory-agent && node --test`
- [x] **T35 (P1, human: ~1d / CC: ~30min)** — app learning — `MemoryEngine`'s new fields; at most two learned actions per workout; Your data, "Put it back" and "Stop ..." rows for the new answers
  - Surfaced by: P3-A2, D43, D44
  - Files: `app/Evergreen/Memory/MemoryEngine.swift`, `app/Evergreen/Model/AppModel+Learning.swift`, `app/Evergreen/Model/AppModel.swift`, `app/Evergreen/Views/Today/LearnedSection.swift`, `ChangeWorkoutSheet.swift`
  - Verify: `LearningTests`, `MemoryEngineTests`
- [x] **T36 (P1, human: ~1d / CC: ~30min)** — contract and harness — Fixture cases for length, easy and the activity map; the harness copy before the taper and load rules; INTEGRATION.md
  - Surfaced by: D4, D42, D43, D44, P3-A3
  - Files: `contract/fixtures/preferences.json`, `harness/harness/recommend/workouts.py`, `harness/tests/test_workouts.py`, `memory-agent/tests/preferences-fixture.test.mjs`, `harness/INTEGRATION.md`
  - Verify: `uv run --directory harness --frozen pytest -q` and `node --test` both fail when one copy's answer changes
- [x] **T37 (P1, human: ~1d / CC: ~40min)** — tests — The regression contract: P4 (carries T4), P13 to P17, I10 to I15
  - Surfaced by: R-P3-7 (D48)
  - Files: `app/EvergreenTests/` (`StandInAgentTests`, `TodayCardTests`, `LearningTests`, `IntensityTests`, `MemoryEngineTests`), `memory-agent/tests/`, `harness/tests/test_workouts.py`
  - Verify: the iOS command in `app/README.md`, pytest, `node --test`
- [x] **T38 (P2, human: ~1h / CC: ~15min)** — demo — A recorded simulator demo in the PR: Shorter with "Yes, usually", Keep it easy, a skip and its Undo
  - Surfaced by: D48
  - Files: `recordings/`
  - Verify: the recording is attached to the pull request
- [x] **T39 (P2, human: ~30min / CC: ~5min)** — website — The privacy policy's analytics wording covers `not_today` declines and `preference_learned` (widens T9)
  - Surfaced by: Section 1 security, D46, D49, T9
  - Files: `website/privacy.html`
  - Verify: read the analytics paragraph; the website's browser tests

_No new tasks from Performance._

## Part 3 unresolved decisions

None. Two answers went against the recommendation and are recorded as given: D46 (skips are stored, never promoted) and D49 (`preference_learned` built in Part 3).

## Part 3 completion summary

- Step 0: Scope Challenge — scope accepted as-is (D41, Original arrangement; no cuts).
- Reality rows: 7/7 applicable rows emitted (`PLAN_REALITY: phase=eng rows=7/7 missing=none unverified=2 verdict=complete`); Part 3's own premise table has 0 unverified, and the check's 2 come from the earlier reviews' rows in this document.
- Architecture Review: 3 issues found (P3-A1 to P3-A3).
- Code Quality Review: 2 issues found (P3-C1, P3-C2).
- Test Review: diagram produced, 26 gaps identified (expected for a plan); test plan artifact saved.
- Performance Review: 0 issues found.
- NOT in scope: written.
- What already exists: written.
- TODOS.md updates: 1 item proposed to the user (D49: built in Part 3 instead).
- Failure modes: 0 critical gaps flagged.
- Unresolved decisions: 0 in this review.
- Outside voice: codex, unavailable (not installed; native fallback not started because subagents start only when the founder asks).
- Parallelization: 2 lanes then 1 sequential step, 2 parallel / 3 sequential.
- Lake Score: 0/1 (D48 scored for completeness; its pick was 9/10). D41 to D47 and D49 differ in kind and are unscored.

# Part 3 CEO review record (2026-12-12)

Target: Part 3 as settled by its eng review (D41 to D49, tasks T31 to T39). Asked for by the founder in D50, before any build. Branch `claude/upbeat-clarke-3b124c`, base `main` at `ddd11be`.

## Part 3 CEO system audit

- State: `main` at #55; this branch changes only this document; no open pull requests; two unrelated stashes (Finder `.DS_Store`). `AppModel.swift` is the most-changed app file of the last 30 days (24 commits).
- UI scope: yes (the change sheet, the skipped row, Your data); Section 11 runs.
- Landscape: [Layer 1] a rating after the workout that adjusts the next week is common (Daptiv, TrainerRoad's post-ride survey), as are "adapt today, then return to the plan" (Runna's "Not Feeling 100%") and a deleted workout that adapts forward (Stryd). [Layer 2] most apps infer from device data, and asking for effort twice is a known annoyance (a Garmin Coach review). [Layer 3] Evergreen's difference is that it asks "usually, or just this once?" and shows what it learned with Forget; Part 3 should not become a second way to ask how hard something felt.
- Prior learnings applied: action-card-needs-item-in-plan (9/10, 2026-12-12), today-multiple-cards-ok (10/10, 2026-11-23).

## Part 3 CEO 0A premise

The pain is real and Part 3 solves it directly: today the only control is "move"; a workout skipped on purpose counts as a miss and books a comeback; and the plan keeps proposing lengths the person never does. Do nothing and the plan keeps chasing people who chose to rest. One gap: "too hard" is learned only when the person taps Easier before a workout; the ratings they give after (Part 2) never reach it.

## Part 3 CEO reality rows

- REALITY: premise-table pass 19 premises (the eng review's 17 plus the 30-minute reminder `app/Evergreen/Notifications/Notifier.swift:53` and the notification categories `app/Evergreen/Notifications/NotificationAction.swift:61`); unverified=0 `app/Evergreen/Notifications/Notifier.swift:53`
- REALITY: already-done pass nothing on `origin/main` since #55 touches Part 3 `memory-agent/src/phone/entry.mjs:112`
- REALITY: surface-check pass no new command or route `memory-agent/src/phone/entry.mjs:112`
- REALITY: binding-decisions finding Part 2's CEO dream state placed "sessions that keep feeling too hard get easier (Part 3, step 4)" in Part 3, which does not read ratings `docs/designs/evergreen-learning-loop.md:1282`
- REALITY: numbers pass about 27 planned changed files plus tests [estimated]; the 30-minute reminder lead [measured: `app/Evergreen/Notifications/Notifier.swift:8`] `app/Evergreen/Notifications/Notifier.swift:8`
- REALITY: deferred-asks pass no linked issue; D1's three reasons are in scope `docs/designs/evergreen-learning-loop.md:12`
- REALITY: pr-count pass one pull request (D3) `docs/designs/evergreen-learning-loop.md:14`

## Part 3 CEO 0C dream state

```
  CURRENT STATE                     THIS PLAN                              12-MONTH IDEAL
  Only "move" exists; "Usually" ->  Shorter, Keep it easy, Not today;  ->  The week fits from what the person says
  teaches a time. A skip on         one answer teaches length or ease      before (the sheet) and how it felt after
  purpose is a miss + comeback.     per weekday+activity, on phone and     (ratings): a run rated Hard twice is offered
  Ratings feed only the guess.      harness; a skip is never a miss.       easier; answers from Lock Screen and Watch;
                                                                           every change visible with Forget.
```

No new approach decision was needed: the eng review settled them (D41 to D49).

## Part 3 CEO decision ledger

| ID and owner | Contract and evidence | Current | Proposed | Status | Exact approval and scope |
|---|---|---|---|---|---|
| C3-MODE (0E) | Mode selection; about 27 planned files [estimated], recommendation SCOPE REDUCTION | — | SCOPE EXPANSION | approved | D51, 2026-12-12: the founder chose "Scope expansion" (actual answer, not auto-decided). Handoff line: "Mode: SCOPE EXPANSION; approved decisions: D41, D42, D43, D44, D45, D46, D47, D48, D49." |
| C3-X1 (0G, scope) | Ratings offer "keep it easy"; reuse the person's ratings (`EffortRating`, `AppModel.rated`), the effort card's pattern (`EffortCard.swift`), D44's ", kept easy" answer | not in plan | add to Part 3 / defer / skip | approved | D52, 2026-12-12: A, Add to Part 3. Two of the person's own "Hard" ratings in a row on one weekday's workout of one activity, within 4 weeks (never Apple's estimates), show one Today question card after the effort card: "Your last two Wednesday runs felt hard. Keep Wednesday runs easy from now on?" with Keep them easy and Not now. Keep them easy stores D44's ", kept easy" answer (D43's weekday and activity); Not now asks again only after two more "Hard" ratings; never asked for a workout already kept easy. Tests: TodayCardTests, LearningTests. |
| C3-X2 (0G, scope) | "Not today" on the workout reminder; reuse `Notifier.scheduleReminders` (`Notifier.swift:53`), `NotificationAction.fixedCategories` (`NotificationAction.swift:61`), the skip path (D45 to D47) | not in plan | add to Part 3 / defer / skip | approved | D53, 2026-12-12: A, Add to Part 3. Reminders get a category with one "Not today" action that doesn't open the app and takes the sheet's skip path (D45 to D47); Undo is on Today's card and the "Skipped" row. A skip that can't be saved is logged and the workout stays planned. Test: a NotifierActionTests case, with P11's categories unchanged. |
| C3-X3 (0G, scope) | Two skips offer "leave them off"; reuse the stored skips (D46, D47), the Today question card (C3-X1), the learned-change machinery (change 18), the harness copy and fixture (D4) | not in plan | add to Part 3 / defer / skip | approved | D54, 2026-12-12: A, Add to Part 3. Two stored skips that stood (D46, D47), for one weekday and activity within 4 weeks, show one Today question card: "You skipped your last two Thursday runs. Leave Thursday runs off from now on?" with Leave them off and Not now. Leave them off stores one answer line ending ", left off" (D43's weekday and activity); each matching workout becomes a learned skip: the muted "Skipped" row with "Put it back" for that week, "Bring back Thursday runs" in the sheet, a Your data line with Forget; never a miss or a comeback. The harness drops a matching session, with fixture cases (D4). Not now asks again only after two more skips. `preference_learned` also fires at Leave them off (D49). Tests: TodayCardTests, LearningTests, the fixture. |
| C3-X4 (0G, scope) | "Not today" on the Watch; the Watch answers only training-calendar runs today (`handleWatchAnswer`, `AppModel+Watch.swift:67`, keyed by `runKey`); the iPhone reminder (D53) shows on the Watch with its buttons when the phone is locked | not in plan | add to Part 3 / defer / skip | approved | D55, 2026-12-12: A, Add to Part 3 (against the recommendation, C). The Watch's home screen gets "Not today" under the next Evergreen workout; a new Watch answer keyed by the plan item takes the sheet's skip path (D45 to D47). Tests: WatchAnswerTests, the Watch simulator. |
| C3-X5 (0G, scope) | Shorter's lengths show their own guess; reuse `Intensity.guess` (`Intensity.swift`) with the shorter length, `rowPhrase` | not in plan | add to Part 3 / defer / skip | approved | D56, 2026-12-12: A, Add to Part 3. Each Shorter row adds the phrase of `Intensity.guess` at that length ("25 min · likely easy"); no guess, no word; words only. Tests: an IntensityTests case, the sheet in the simulator. |
| C3-DOCS (0H) | Working plan (changes 20d to 20h) and the CEO summary `~/.gstack/projects/jonathangoldsmith-TrackerPlusPlus/ceo-plans/2026-12-12-learning-loop-part3.md` | — | approve | approved | D57, 2026-12-12: A, Approve and continue; accepts these document versions only. Spec review unavailable (no subagent started). |
| C3-S1-1 (Section 1) | Demo reset; `forgetStaleDemoLearning` (`AppModel+Learning.swift:143`) forgets usual times only; Part 1 item 11 (S11) | new answer kinds and stored skips would survive a demo's new day | forget every answer kind and every "not today" tap of a demo person on a new day and on switching | approved (required by Part 1 item 11, no new choice) | Correction carried from S11's contract: "A demo person's learning is forgotten on a new day and when the demo switches to them". Test: LearningTests' demo case extended. |
| C3-S4-1 (Section 4) | Undo of a skip right after it; `MemoryEngine` is an actor (`MemoryEngine.swift:9`), separate Tasks reach it in either order | the forget can run before the tap lands, leaving an undone skip's tap | Undo awaits the skip's pending tap before forgetting | approved (required by D47, no new choice) | Correction carried from D47: "Undo of a skip ... also forgets that skip's 'not today' tap". Test: skip then Undo with the tap held back, controlled release. |
| C3-S4-2 (Section 4) | A skip from two places (reminder and sheet, or twice); `AppModel` is `@MainActor` (`AppModel.swift:7`) | not specified | `skip(_:)` does nothing when a skip is already in effect for the item; check and record with no await between | approved (required by D45 and D46: one skip, one tap) | Correction. Test: skip twice gives one action and one tap. |
| C3-OV (outside voice) | codex not installed; native fallback not started (subagents start only when the founder asks) | — | — | unavailable | No completed external review; logged. |
| C3-TODO (closing) | TODO choices | — | none remaining | settled | Every scope proposal was accepted into Part 3 (D52 to D56); no deferrals, so no TODO to ask about. |

Approval readiness: PASS. Checked C3-MODE (D51), C3-X1 (D52, A), C3-X2 (D53, A), C3-X3 (D54, A), C3-X4 (D55, A), C3-X5 (D56, A), C3-DOCS (D57, A); C3-S1-1, C3-S4-1 and C3-S4-2 are corrections required by Part 1 item 11 (S11), D47, and D45 with D46. D41 to D49 carry forward unchanged.

## Part 3 CEO 0F and 0G, scope expansion

**10x check.** Part 3 as decided gives the person three controls and learns from one answer. The 10x version also notices what the person already told it in other ways and asks once: two "Hard" ratings on Wednesday runs, or two skipped Thursdays, become one quiet question ("Keep Wednesday runs easy?", "Leave Thursdays off for now?"). The controls also move to where the workout happens: the reminder 30 minutes before it, and the Watch. The cost is about twice the work, because each addition reuses what exists: the rating store, the stored skips (D46), the reminder notification (`Notifier.swift:50`), the Lock Screen actions (`NotificationAction.swift:63`) and the Watch's answer path.

**Platonic ideal.** The plan never makes the person repeat themselves. Whatever they say, before a workout (Shorter, Keep it easy, Not today), after it (a rating) or by what they do (skipping), turns into at most one question, and one "Yes" changes every matching week, visibly, with Forget. They can answer wherever they are when the workout comes up. Nothing is inferred without asking.

**Delight scan** (each opt-in below, one question each):
1. C3-X1 Two "Hard" ratings on one weekday's workout offer "Keep them easy from now on?".
2. C3-X2 "Not today" on the reminder 30 minutes before a workout.
3. C3-X3 Two skips of one weekday's workout offer "Leave them off for now?".
4. C3-X4 "Not today" on the Watch.
5. C3-X5 Shorter's lengths show their own guess ("25 min · likely moderate").

## currentDecision (C3-X1)
Commitment comparison:

| Commitment | Source/approval or pending | Current | A | B | C |
| --- | --- | --- | --- | --- | --- |
| Offer "keep it easy" from ratings | pending (C3-X1) | no | yes, in Part 3 | later, TODOS.md | no |
| What triggers it | pending | — | the person's own "Hard" on two workouts in a row of one weekday and activity, within 4 weeks; never Apple's estimates | — | — |
| Where it asks | pending | — | one Today question card, after the effort card in the stack, with "Keep them easy" and "Not now" | — | — |
| What "Keep them easy" stores | D44, approved | ", kept easy" from the sheet | the same answer and rule (D43, D44) | unchanged | unchanged |
| After "Not now" | pending | — | asked again only after two more "Hard" ratings | — | — |
| A workout already kept easy | D44, approved | Keep it easy hidden | never asked | unchanged | unchanged |
| What leaves the phone | D18, approved | answer lines with planner memory | unchanged: the answer is a normal ", kept easy" line | unchanged | unchanged |

Question: D52 — C3-X1: When someone rates the same weekday's workout "Hard" twice, should Evergreen offer to keep it easy from then on?
Project: Evergreen learning loop, Part 3 (docs/designs/evergreen-learning-loop.md, branch claude/upbeat-clarke-3b124c).
ELI10: Part 3 learns "too hard" only when someone taps Keep it easy before a workout. But Part 2 already asks after each workout how hard it felt. If someone answers "Hard" for two Wednesday runs in a row, Evergreen can show one card on Today: "Your last two Wednesday runs felt hard. Keep Wednesday runs easy from now on?" "Keep them easy" stores exactly the answer the sheet stores; "Not now" waits for two more. Evergreen never decides this by itself, it asks.
Stakes: this is the "sessions that keep feeling too hard get easier" your Part 2 CEO review placed in Part 3. Without it, ratings only change the guess, and the person has to think to tap Keep it easy.
Recommendation: A because it closes the loop Part 2 started with the answers people already give, and it changes nothing until they say yes.
Pros / cons:
A) ✅ ratings finally change the plan ✅ reuses the effort card and D44's answer ✅ asks, never infers ❌ one more Today card, about a day of work
B) ✅ Part 3 stays as decided ✅ recorded for later ❌ ratings keep changing only the guess
C) ✅ nothing to build ✅ no extra card ❌ the Part 2 CEO ideal stays unmet
Net: A turns the ratings Part 2 collects into the one change people would want from them.
Note: options differ in kind, not coverage — no completeness score.
Header: Hard twice
A) Add to Part 3 (recommended)
Effort M, risk low. Two of the person's own "Hard" ratings in a row on one weekday's workout of one activity, within 4 weeks, show one Today question card: "Keep Wednesday runs easy from now on?" with Keep them easy and Not now. Yes stores D44's ", kept easy" answer; Not now waits for two more. Reuses the effort card and the learned ease. Verified by TodayCardTests and LearningTests. ✅ ratings change the plan ✅ reuse ❌ one more card.
B) Defer to TODOS.md
Effort S (a TODO entry, zero implementation work now), risk low. Part 3 keeps the sheet's Keep it easy only. ✅ Part 3 unchanged ✅ recorded for later ❌ ratings change only the guess until then.
C) Skip
Effort S (zero implementation work), risk low. Ratings never offer to change the plan. ✅ nothing to build ✅ no extra card ❌ the Part 2 CEO ideal stays unmet.

## currentDecision (C3-X2)
Commitment comparison:

| Commitment | Source/approval or pending | Current | A | B | C |
| --- | --- | --- | --- | --- | --- |
| "Not today" on the reminder | pending (C3-X2) | no: the reminder 30 minutes before has no buttons (`Notifier.swift:53`) | yes, in Part 3 | later, TODOS.md | no |
| What it does | D45, D46, D47, approved | the sheet's skip | the same skip: off the plan, a "not today" tap, Undo on Today's card and the "Skipped" row | unchanged | unchanged |
| Opens the app | pending | — | no; answered from the Lock Screen | — | — |
| Other notification categories | P11 (D39), approved | morning check, pain, swap, effort | unchanged; one new category for reminders | unchanged | unchanged |
| Failure | pending | — | a skip that can't be saved is logged and the workout stays planned | — | — |

Question: D53 — C3-X2: Should the reminder 30 minutes before a workout have a "Not today" button?
Project: Evergreen learning loop, Part 3 (docs/designs/evergreen-learning-loop.md, branch claude/upbeat-clarke-3b124c).
ELI10: Evergreen already sends a reminder 30 minutes before each workout ("Run at 6:00 PM, 45 minutes. You planned it, now go get it!"). That is the moment someone decides it's not happening today. A "Not today" button on that reminder skips the workout without opening the app, exactly as the sheet's skip does: never a miss, no comeback, and Undo is on Today later.
Stakes: without it, someone who decides at the reminder has to open the app and find the row, or ignore it and get a miss and a comeback.
Recommendation: A because the reminder is where the decision happens, and it reuses the skip and the Lock Screen buttons the app already has.
Pros / cons:
A) ✅ skip at the moment of decision ✅ reuses the skip and the notification actions ✅ fewer accidental misses ❌ one more notification category to test
B) ✅ Part 3 stays as decided ✅ recorded for later ❌ the reminder stays a one-way nudge
C) ✅ nothing to build ✅ no change to reminders ❌ ignored reminders keep turning into misses
Net: A puts the skip where people actually decide.
Note: options differ in kind, not coverage — no completeness score.
Header: Reminder skip
A) Add to Part 3 (recommended)
Effort S, risk low. Reminders get a category with one "Not today" action that doesn't open the app and takes the sheet's skip path (D45 to D47); Undo is on Today's card and the "Skipped" row. A skip that can't be saved is logged and the workout stays planned. Verified by a NotifierActionTests case, with P11's categories unchanged. ✅ skip at the decision ✅ reuse ❌ one more category.
B) Defer to TODOS.md
Effort S (a TODO entry, zero implementation work now), risk low. Reminders stay as they are. ✅ Part 3 unchanged ✅ recorded for later ❌ skipping needs the app until then.
C) Skip
Effort S (zero implementation work), risk low. Reminders never offer a skip. ✅ nothing to build ✅ reminders unchanged ❌ ignored reminders stay misses.

## currentDecision (C3-X3)
Commitment comparison:

| Commitment | Source/approval or pending | Current | A | B | C |
| --- | --- | --- | --- | --- | --- |
| Repeated skips offer "leave them off" | pending (C3-X3) | no; a skip changes no future plan (change 20) | yes, in Part 3 | later, TODOS.md | no |
| What triggers it | pending | — | two stored "not today" taps that stood (D46, D47) for one weekday and activity within 4 weeks | — | — |
| Where it asks | pending | — | one Today question card, like C3-X1's, with "Leave them off" and "Not now" | — | — |
| What "Leave them off" stores | pending | — | one answer line ending ", left off" for that weekday and activity (D43) | — | — |
| What it changes | pending | — | each matching workout is skipped as a learned action: the muted "Skipped" row with "Put it back" for that week, "Bring back Thursday runs" in the sheet, a Your data line with Forget; never a miss or a comeback | — | — |
| The harness's preview | D4, approved | the same rule on both sides | drops a matching session, with fixture cases | unchanged | unchanged |
| After "Not now" | pending | — | asked again only after two more skips | — | — |
| `preference_learned` | D49, approved | at each "Usually" answer | also at "Leave them off" | unchanged | unchanged |
| NOT in scope "Learning from a skip" | Part 3 eng review | not in scope | moves into scope, by answer only | stays | stays |

Question: D54 — C3-X3: When someone skips the same weekday's workout twice, should Evergreen offer to leave it off from then on?
Project: Evergreen learning loop, Part 3 (docs/designs/evergreen-learning-loop.md, branch claude/upbeat-clarke-3b124c).
ELI10: Your D46 answer stores each skip. If someone skips their Thursday run two weeks running, that probably isn't a one-off. Evergreen can ask once, on Today: "You skipped your last two Thursday runs. Leave Thursday runs off from now on?" "Leave them off" makes every Thursday run show as skipped (never a miss, never a comeback), with "Put it back" for one week and "Bring back Thursday runs" to end it. "Not now" waits for two more skips. This is "Usually" for "Not today": still only on a yes.
Stakes: without it, the plan keeps booking a Thursday run the person keeps skipping, and the stored skips are never used. With it, a learned answer can remove workouts, which is a bigger change than a time or length, so it needs a clear way back.
Recommendation: A because it is the one question the stored skips can answer, it follows the same "ask, then change visibly" rule as every other answer, and it has two ways back.
Pros / cons:
A) ✅ the plan stops booking what the person keeps skipping ✅ D46's stored skips get a use ✅ asks, with Put it back and Bring back ❌ a learned answer can remove workouts ❌ about a day and a half of work across app, memory and harness
B) ✅ Part 3 stays as decided ✅ recorded for later ❌ the plan keeps booking skipped days
C) ✅ nothing to build ✅ skips never change future plans ❌ stored skips have no use until the outcomes report
Net: A completes the "not today" reason the way "too early", "too long" and "too hard" are completed.
Note: options differ in kind, not coverage — no completeness score.
Header: Skipped twice
A) Add to Part 3 (recommended)
Effort M, risk medium. Two stored skips that stood, for one weekday and activity within 4 weeks, show one Today question card: "Leave Thursday runs off from now on?" with Leave them off and Not now. Yes stores a ", left off" answer; each matching workout becomes a learned skip with the "Skipped" row, Put it back, Bring back, and Forget in Your data; the harness drops it too (fixture cases). Verified by TodayCardTests, LearningTests, the fixture. ✅ stops booking skipped days ✅ uses D46 ❌ can remove workouts.
B) Defer to TODOS.md
Effort S (a TODO entry, zero implementation work now), risk low. Skips stay one-offs. ✅ Part 3 unchanged ✅ recorded for later ❌ the plan keeps booking skipped days.
C) Skip
Effort S (zero implementation work), risk low. A skip never changes a future plan. ✅ nothing to build ✅ no learned removals ❌ stored skips stay unused.

## currentDecision (C3-X4)
Commitment comparison:

| Commitment | Source/approval or pending | Current | A | B | C |
| --- | --- | --- | --- | --- | --- |
| "Not today" on the Watch app | pending (C3-X4) | no; the Watch answers only training-calendar runs (`AppModel+Watch.swift:67`) | yes, in Part 3: a button under the next Evergreen workout on the Watch's home screen | later, TODOS.md | no |
| Skip from the wrist at the reminder | D53, approved | the iPhone reminder's "Not today", mirrored to the Watch when the phone is locked | unchanged | unchanged | unchanged |
| What it does | D45 to D47, approved | the sheet's skip | the same skip | unchanged | unchanged |
| Watch answer types | P10 (D39), approved | runs only | a new answer keyed by the plan item, beside the run answers | unchanged | unchanged |

Question: D55 — C3-X4: Should the Watch app itself get a "Not today" button for the next workout?
Project: Evergreen learning loop, Part 3 (docs/designs/evergreen-learning-loop.md, branch claude/upbeat-clarke-3b124c).
ELI10: Your D53 answer puts "Not today" on the reminder 30 minutes before a workout. When the iPhone is locked, that reminder also shows on the Watch with the same button, so most people can already skip from the wrist at the moment it matters. A button inside the Watch app would add skipping at any time from the wrist, but the Watch can only answer training-calendar runs today, so it needs a new kind of answer.
Stakes: small. The mirrored reminder covers the common moment; the Watch app button covers the rest at about a day's work.
Recommendation: C because the reminder from D53 already reaches the wrist with the button, and a second Watch path would be more code for little more reach.
Pros / cons:
A) ✅ skip any time from the wrist ✅ the Watch already shows the next workout ❌ a new answer kind across the Watch link and widgets ❌ about a day of work for a moment D53 mostly covers
B) ✅ recorded if Watch use grows ✅ Part 3 stays smaller ❌ a TODO that may never matter
C) ✅ nothing to build ✅ one skip path from the wrist, the reminder ❌ no skip from the Watch app outside the reminder
Net: C relies on D53's reminder, which already reaches the Watch.
Note: options differ in kind, not coverage — no completeness score.
Header: Watch skip
A) Add to Part 3
Effort M, risk low. The Watch's home screen gets "Not today" under the next Evergreen workout; a new Watch answer keyed by the plan item takes the sheet's skip path (D45 to D47). Verified by WatchAnswerTests and the Watch simulator. ✅ skip any time ✅ next workout already shown ❌ a new answer kind.
B) Defer to TODOS.md
Effort S (a TODO entry, zero implementation work now), risk low. The Watch keeps the mirrored reminder only. ✅ Part 3 smaller ✅ recorded ❌ may never matter.
C) Skip (recommended)
Effort S (zero implementation work), risk low. The mirrored reminder (D53) is the Watch's skip. ✅ nothing to build ✅ one skip path from the wrist ❌ no skip outside the reminder.

## currentDecision (C3-X5)
Commitment comparison:

| Commitment | Source/approval or pending | Current | A | B | C |
| --- | --- | --- | --- | --- | --- |
| Shorter's rows show a guess | pending (C3-X5) | the rows show only lengths ("35 min", "25 min") | each row adds its own guess's phrase ("25 min · likely easy"), from runs of about that length | later, TODOS.md | no |
| The guess rule | D2, D15, D33, approved | `Intensity.guess` with the planned length | unchanged, asked with the shorter length | unchanged | unchanged |
| With no guess | D8, approved | nothing shown | the row shows only its length | unchanged | unchanged |
| Numbers on screen | D8, DESIGN.md, approved | words only | words only | unchanged | unchanged |

Question: D56 — C3-X5: Should each length under Shorter show how hard that shorter workout will probably feel?
Project: Evergreen learning loop, Part 3 (docs/designs/evergreen-learning-loop.md, branch claude/upbeat-clarke-3b124c).
ELI10: Part 2's guess looks at the person's past workouts of about the planned length. A shorter run is usually easier, so Shorter's rows could each carry their own word: "35 min · likely moderate", "25 min · likely easy". It helps someone pick a length that fits how they feel. When there's no guess for a length, the row shows only the length.
Stakes: small: a clearer choice in the sheet, from a rule that already exists. If the person's short and long runs feel the same, both rows show the same word, which adds little.
Recommendation: A because it reuses the guess as is, costs a few lines, and turns Shorter into an informed choice.
Pros / cons:
A) ✅ an informed choice ✅ reuses the guess, words only ❌ often the same word on both rows
B) ✅ recorded for later ✅ Part 3 smaller ❌ a small TODO for a small gain
C) ✅ nothing to build ✅ a plainer sheet ❌ the person picks a length without knowing how it might feel
Net: A adds one word per row for a clearer choice.
Note: options differ in kind, not coverage — no completeness score.
Header: Length guess
A) Add to Part 3 (recommended)
Effort S, risk low. Each Shorter row adds the phrase of Intensity.guess at that length ("25 min · likely easy"); no guess, no word. Verified by an IntensityTests case and the sheet in the simulator. ✅ informed choice ✅ reuse ❌ often the same word.
B) Defer to TODOS.md
Effort S (a TODO entry, zero implementation work now), risk low. Shorter's rows show lengths only. ✅ recorded ✅ smaller ❌ small TODO.
C) Skip
Effort S (zero implementation work), risk low. Shorter's rows show lengths only. ✅ nothing to build ✅ plainer ❌ no hint how it might feel.

## Part 3 CEO 0I temporal interrogation

```
  HOUR 1 (foundations): the answer line's endings in one grammar, after the reason and in this order:
                        ", moved to HH:MM" | ", cut to N min" | ", kept easy" | ", left off"; the D43 key
                        (weekday and activity) for every ending but "moved to"; memoryDraft's change
                        { id, start, end, easy, skip }; the Swift kinds skip and ease.
  HOUR 2-3 (core):      which ratings count for C3-X1 (the person's own, by the rated workout's weekday and
                        activity, the last two both Hard, within 4 weeks); which skips count for C3-X3 (stored
                        "not today" taps still present, D47 having removed undone ones); a learned skip wins
                        over a learned length or ease on the same workout; Not now kept per persona and
                        weekday+activity in UserDefaults (finding 5's place), cleared when the answer is given.
  HOUR 4-5 (integration): the reminder action arrives with the app in the background (reuse Part 2's handling,
                        927e0c4); a reminder already on screen for a workout moved since is matched by plan
                        item id and skipped only while it is still ahead today, else logged and ignored; the
                        delivered reminder is removed after a skip; the Watch needs the next Evergreen
                        workout's plan item id in WatchState; a learned skip changes the harness's load sum.
  HOUR 6+ (polish/tests): the demo reset must forget the new kinds and the stored skips (C3-S1-1); Undo vs. a
                        tap still in flight (C3-S4-1); a double skip (C3-S4-2); the recorded demo; DESIGN.md's
                        two new question cards; accessibility sizes for the cards and the Watch button.
```

Feasibility blockers: none. Pending choices: none; the corrections C3-S1-1, C3-S4-1 and C3-S4-2 are required by earlier answers. Effort for Part 3 with D52 to D56 [estimated]: human ~7 days / CC ~5h.

## Part 3 CEO Section 1, architecture

Current scope: SCOPE EXPANSION (D51). Accepted: D41 to D49 (eng review) and C3-X1 to C3-X5 (D52 to D56); documents approved (D57). Deferred: none. Rejected: none. Pending: none.

```
 ENTRY POINTS                          OWNERS                                  STORES AND OUTPUTS
 Change sheet (Shorter/Easy/Skip) ──┐
 Reminder "Not today" (D53) ────────┼─► AppModel.shorten/ease/skip ──► ActionRecord ─► plan fold ─► calendar, reminders,
 Watch "Not today" (D55) ───────────┘        │ skip: tap "not today"          │                      Watch line, agent
                                             ▼  (D46; Undo forgets, D47)      └─► Today: card Undo, "Skipped" row
 "Usually?" (sheet) ────────────────► MemoryEngine.tap ─► feedback line (moved to | cut to | kept easy | left off)
 Today cards: "Hard twice" (D52),         ▲                    │
   "Skipped twice" (D54) ─────────────────┘                    ▼
   (offers from ratings and stored skips)        memoryDraft ─► { start, end, easy, skip } ─► ≤3 learned actions
                                                               │                                (slot, ease, skip)
                                                               ▼
                                          plannerMemory ─► harness: move, cap, ease, drop (fixture, D4)
```

State of one plan item:
```
 planned ──skip (sheet/reminder/Watch)──► skipped ──Undo / Put it back──► planned
 planned ──learned skip (", left off")──► skipped (learned) ──Put it back──► planned this week (stays undone)
                                                            ──Bring back / Forget──► planned every week
 skipped ──skip again──► (no-op, C3-S4-2)        skipped ──workout starts──► final (Undo gone)
```

- New data flows, four paths each: ratings → "Hard twice" offer (happy: card; nil: no person ratings, no card; empty: one Hard only, no card; error: the answer can't be saved, "Couldn't save that." with Try again). Stored skips → "Skipped twice" offer (the same four, with the memory call failing → no card, logged). Reminder action → skip (nil: the item no longer exists → logged, ignored; error: save fails → logged, the workout stays planned). Watch answer → skip (stale item → `pushWatchState`, false, as run answers do).
- Coupling: the Today cards read the memory's stored skips; `memoryDraft` already runs each tick, so it also returns the two-skip counts (one call, no new coupling). Justified.
- Scale and single points of failure: per person, on the phone; the memory bundle is the one store, as in Part 1.
- Security: no new endpoint; the notification and Watch answers carry a plan item id only.
- Rollback: a TestFlight build; answer lines with new endings are ignored by an older harness (its regex doesn't match), so a harness rollback only drops them from the preview.
- Platform: one answer grammar and one learned-action reconcile now cover time, length, ease and left-off; the outcomes report (step 2) can read them all from the feedback file.

Finding C3-S1-1 `[CRITICAL] (confidence: 9/10) app/Evergreen/Model/AppModel+Learning.swift:143` — `for usual in held { _ = await memory.forgetUsual(personaKey: person, weekday: usual.weekday, hour: usual.hour) }`: a demo's new day forgets usual times only, so the new answer kinds and the stored skips (D46) would survive, and after two rehearsals the "Skipped twice" card would appear in the scripted demo. Disposition: correction required by Part 1 item 11 (S11); in the ledger.

## Part 3 CEO Section 2, error and rescue map

```
  CODEPATH                         | WHAT CAN GO WRONG                      | FAILURE
  ---------------------------------|----------------------------------------|---------------------------
  AppModel.skip (sheet/reminder/W) | the "not today" tap isn't stored       | memoryTap { written: false }
                                   | the item is gone or no longer ahead    | stale item
  Undo of a skip                   | the forget fails                       | memoryForget { ok: false }
  sayUsually (length/easy/off)     | the store refuses the answer           | memoryTap { written: false }
  Today offer cards                | the memory call fails                  | memoryDraft { ok: false }
  memoryDraft (new kinds)          | a line can't be read                   | parse miss (line skipped)
  harness answer lines             | a new ending isn't recognised          | regex miss
  Watch answer                     | the item changed since the Watch saw it| stale item

  FAILURE                    | RESCUED? | RESCUE ACTION                                   | USER SEES
  ---------------------------|----------|-------------------------------------------------|-------------------------
  skip's tap not stored      | Y        | the skip stands; logged (memory category)       | the skip, as asked
  stale item (reminder/Watch)| Y        | ignored; logged; Watch state pushed again       | nothing changes
  forget on Undo fails       | Y        | the Undo stands; logged                         | the workout is back
  answer refused             | Y        | "Couldn't save that." with Try again (Part 1)   | the message, a retry
  offer's memory call fails  | Y        | no card this tick; logged                       | no card
  line can't be read         | Y        | that line is skipped; the fixture fails first   | that answer not applied
  harness regex miss         | Y        | the preview without it; the fixture fails first | preview without the change
```

No gaps: every failure is rescued and either visible or logged. No catch-all handling is proposed.

## Part 3 CEO Section 3, security and threat model

- New attack surface: two notification and Watch answers carrying a plan item id, both local to the person's devices. Threat: a forged answer skipping a workout. Likelihood low (local IPC, the person's own devices), impact low (Undo). Mitigated by validating that the id is a current, upcoming plan item.
- Data leaving the phone, with uploads allowed only: `recommendation_declined` with `not_today` (D46) and `preference_learned` at a "Usually" answer or "Leave them off" (D49, D54) — fixed words, under the Amplitude rule (`AnalyticsEvent.swift:3`); the answer lines with the planner memory (D18). Task T39 checks the privacy wording.
- No secrets, credentials or injection surface; the harness reads answer lines with fixed regexes.

No issues found beyond T39.

## Part 3 CEO Section 4, data flow and interaction edge cases

```
 skip:   input (item id) ─► validate (upcoming, not already skipped) ─► record action ─► tap "not today" ─► fold, calendar
           shadow: stale id → ignore+log | already skipped → no-op (C3-S4-2) | tap fails → skip stands, log
 undo:   input (skip action) ─► undo record ─► await the skip's tap ─► forget by rec id (C3-S4-1)
           shadow: forget fails → Undo stands, log | Undo after start → not offered
 offers: ratings / stored skips ─► count per weekday+activity ─► card ─► answer line ─► learned action
           shadow: no ratings → no card | answer refused → retry | already eased or off → no card
```

Async ordering. Invariant: after Undo of a skip, no "not today" tap for it remains (D47). Operations: skip's tap (Task A, to the `MemoryEngine` actor) and Undo's forget (Task B). Order 1: A lands, then B forgets it — invariant holds. Order 2: B reaches the actor first, finds nothing, then A stores the tap — invariant broken. Nothing in today's code prevents order 2 (separate Tasks, actor order is arrival order). Required mechanism (C3-S4-1): Undo awaits A before B. Regression proof: a fake memory that holds A until released; Undo; release; the tap is gone. A double skip (C3-S4-2): both on the main actor, the check-and-record has no await, so the second sees the first.

| INTERACTION | EDGE CASE | HANDLED? | HOW |
| --- | --- | --- | --- |
| Skip | tapped twice, or from the reminder and the sheet | yes | C3-S4-2 no-op |
| Skip | the workout already started | yes | Skip is offered only for upcoming rows; a late reminder answer is ignored and logged |
| Reminder "Not today" | the workout was moved since | yes | matched by plan item id; skipped only while still ahead today |
| Undo | right after the skip | yes | C3-S4-1 |
| "Hard twice" card | a "Keep it easy" answer already in effect, or the day left off | yes | no card |
| "Skipped twice" card | both cards for one weekday | yes | a left-off answer hides the Hard card |
| Not now | asked again the next tick | yes | Not now kept per persona and weekday+activity |
| Shorter guess | fewer than 3 runs of that length | yes | the guess falls back to all runs, or no word (Part 2 rule) |
| Watch | the phone is unreachable | yes | the existing Watch answer queue (`WatchLink`) delivers later; stale → ignored |

Findings C3-S4-1 `[CRITICAL] (confidence: 8/10) app/Evergreen/Memory/MemoryEngine.swift:9` (`actor MemoryEngine`) and C3-S4-2 `[INFORMATIONAL] (confidence: 8/10) app/Evergreen/Model/AppModel.swift:7` (`@MainActor`): corrections required by D47 and by D45 with D46; in the ledger.

## Part 3 CEO Section 5, code quality

- The two new Today cards are one view with two copies of words, like `PainCheckInCard` and `EffortCard`, and their offers come from one place in `AppModel+Learning`. One question type with a kind already covers the sheet (P3-C1).
- The Watch answer is a new case beside the run answers in `WatchAnswer`, not a second link.
- No method in the plan branches more than 5 times if the line grammar is one parser with one optional ending per kind.

No issues found beyond those already in P3-C1 and P3-C2.

## Part 3 CEO Section 6, tests

The additions' tests were approved with them (D52 to D56: `TodayCardTests`, `LearningTests`, `NotifierActionTests`, `WatchAnswerTests`, an `IntensityTests` case, the fixture), at D48's depth. The corrections add three: the demo reset forgets the new kinds and skips (C3-S1-1), Undo with a held tap (C3-S4-1), a double skip (C3-S4-2).

```
NEW                                   UNIT                                 EDGE / FAILURE
"Hard twice" card (D52)               TodayCardTests: two Hard → card      one Hard, Apple's estimate, already eased → no card; save fails → retry
"Not today" reminder (D53)            NotifierActionTests: action → skip   stale item; save fails; P11 categories unchanged
"Skipped twice" card (D54)            TodayCardTests + LearningTests       undone skips don't count; Not now; Bring back; Forget
learned skip, harness (D54)           fixture (node + pytest)              left off + length on one day; golden weeks unchanged (P14)
Watch skip (D55)                      WatchAnswerTests                     stale item; P10 line unchanged
Shorter guesses (D56)                 IntensityTests                       no guess → length only
demo reset (C3-S1-1)                  LearningTests demo case              a new day forgets every kind and every skip
Undo ordering (C3-S4-1)               a held-tap fake memory               release after Undo → no tap
double skip (C3-S4-2)                 AppModel test                        one action, one tap
```

The 2 a.m. test: a week with a skip, a learned length and a learned skip on different days gives the right plan, calendar and reminders, and the agent books no comeback. The hostile test: skip from the reminder while the sheet is open. Flakiness: none time-based beyond the story clock, which tests set.

## Part 3 CEO Section 7, performance

No issues found. The offers count at most 4 weeks of ratings (tens) and the stored skips returned by the `memoryDraft` call each tick already makes; the Shorter guesses run `Intensity.guess` twice when the sheet opens.

## Part 3 CEO Section 8, observability

- Logs: each rescue in Section 2 logs in the memory or notification category with the plan item id, never the person's data.
- What says it works: `preference_learned` by reason (D49), now including "too long", "too hard" and "not today" (Leave them off); `recommendation_declined` with `not_today`; the Watch skip as `watch_action` with the fixed word "skip" (the existing event, `AnalyticsEvent.swift:32`).
- What says it's broken: the fixture and golden weeks in CI; a demo rehearsal.
- No new dashboard, alert or runbook: the features are local to the phone.

No issues found.

## Part 3 CEO Section 9, deployment and rollout

- No server migration. The app ships through TestFlight; the harness copy deploys with the harness and reads only lines it recognises, so either order is safe.
- No feature flag: every change needs the person's tap, and each has a way back (Undo, Put it back, Bring back, Forget).
- Post-deploy check: the recorded simulator demo (T38) and one real-person week on a device: skip, Shorter with "Usually", the reminder's Not today.

No risks beyond the ordinary.

## Part 3 CEO Section 10, long-term trajectory

- Debt: one more ending in the answer grammar and a hand-synced activity map in Python, both pinned by the fixture (P3-A3).
- Reversibility: 4/5. Every learned change can be forgotten; a skip can be undone until it starts; the one-way part is analytics already sent.
- Next: the outcomes report (step 2) reads the stored answers and skips; drift sentences ("your Wednesday runs have felt easy lately") follow the same ask-once pattern as C3-X1.
- Platform: the ask-once offer card (C3-X1, C3-X3) is the reusable piece for later suggestions.

## Part 3 CEO Section 11, design and UX

```
 Today ─tap row─► change sheet ─Shorter 25 min─► "Is 45 min usually too long…?" ─Yes─► confirmation ─Done─► row "Changed"
                       │                                               └─Just this once─► row "Changed" (this week)
                       ├─Keep it easy─► question ─► row "usually hard, kept easy"
                       └─Skip this one─► sheet closes ─► card "Skipped" + Undo, muted "Skipped" row ─tap─► Put it back
 Lock Screen reminder ─Not today─► (no app) skip ─► next open: card + row
 Today card "Hard twice" ─Keep them easy─► learned ease on every matching week | Not now ─► card gone
 Today card "Skipped twice" ─Leave them off─► learned skip rows | Not now ─► card gone
```

| FEATURE | LOADING | EMPTY | ERROR | SUCCESS | PARTIAL |
| --- | --- | --- | --- | --- | --- |
| Shorter | — | no Shorter group (nothing ≥15 min shorter) | "Couldn't save that." + Try again | confirmation | no guess → length only |
| Skip | — | — | logged; the skip stands | card + muted row | — |
| Offer cards | — | no card | "Couldn't save that." + Try again | thank-you, then gone | — |
| Watch skip | — | no Evergreen workout today → no button | stale → nothing | the line updates | — |

- DESIGN.md fit: the two offer cards are question cards (SF Pro headline, ghost buttons, stacked at accessibility sizes) and sit last in the stack after the effort card (learning today-multiple-cards-ok); the skipped row is muted with no red; no accent or General Sans anywhere new: these are the person's choices.
- Accessibility: the skipped row reads "Thursday's run, skipped. Double-tap to put it back."; the Watch button is at least 44pt.
- Consider running /plan-design-review for a deep design review of this plan before implementation (not installed here). After implementation, run /design-review on the build.

No issues needing a decision.

## Part 3 CEO outside voice and TODO choices

- Outside voice: codex, unavailable (not installed); the native fallback was not started, because subagents start only when the founder asks. No completed external review.
- TODO choices: none remaining. Every proposal was accepted into Part 3; nothing was deferred.

## Part 3 CEO NOT in scope

- Deferred: none.
- Rejected: none.
- Still out of scope from the eng review: retracting one analytics event on Undo (D47), teaching "too short" or "harder", XCUITest flows (D48), asking "Usually?" after a single skip (only the two-skip card asks, D54), the outcomes report (step 2).

## Part 3 CEO what already exists

- The person's ratings (`EffortRating`, `AppModel.rated`, Part 2): reused for the "Hard twice" offer.
- The question card pattern (`PainCheckInCard`, `EffortCard`): reused for both offer cards.
- The reminder 30 minutes before (`Notifier.scheduleReminders`) and the Lock Screen action machinery (`NotificationAction`): extended with one category.
- The Watch answer path (`WatchAnswer`, `WatchLink` with `transferUserInfo`, `handleWatchAnswer`): extended with one answer kind.
- `Intensity.guess`: reused for Shorter's lengths.
- The answer grammar, `memoryDraft`, the learned-action reconcile and the shared fixture (Parts 1 and 3): extended with ", left off" and a skip.

## Part 3 CEO dream state delta

Part 3 with D52 to D56 reaches most of the 12-month ideal: the week now fits from what the person says before a workout (the sheet), how it felt after (two Hard ratings offer "keep it easy") and what they do (two skips offer "leave it off"); they can answer from the Lock Screen and the Watch; every change shows with Forget. Still ahead: weekly drift sentences and the plan setting an intended intensity per session (the outcomes report, step 2), and offers that cover more than one weekday at a time.

## Part 3 CEO error and rescue registry

Section 2's two tables are the registry: 8 codepaths, 7 failure kinds, all rescued; 0 critical gaps.

## Part 3 CEO failure modes registry

```
  CODEPATH              | FAILURE MODE                      | RESCUED? | TEST? | USER SEES?              | LOGGED?
  ----------------------|-----------------------------------|----------|-------|-------------------------|--------
  skip (3 entry points) | tap not stored                    | Y        | Y     | the skip                | Y
  skip                  | done twice                        | Y        | Y     | one skip                | N (no-op)
  reminder / Watch skip | stale item                        | Y        | Y     | nothing changes         | Y
  Undo of a skip        | forget fails                      | Y        | Y     | the workout back        | Y
  Undo of a skip        | forget before the tap lands       | Y        | Y     | the workout back        | N
  offer cards           | answer refused                    | Y        | Y     | "Couldn't save that."   | Y
  offer cards           | memory call fails                 | Y        | Y     | no card                 | Y
  demo reset            | new kinds survive a new day       | Y        | Y     | the scripted demo       | N
  learned skip          | harness copy drifts               | Y        | Y     | nothing (CI fails)      | —
  Shorter guesses       | no guess for a length             | Y        | Y     | the length only         | N
```

0 critical gaps.

## Part 3 CEO scope expansion decisions

- Accepted: C3-X1 "Hard twice" offer (D52), C3-X2 reminder "Not today" (D53), C3-X3 "Skipped twice" offer and learned skip (D54), C3-X4 Watch "Not today" (D55), C3-X5 Shorter's guesses (D56).
- Deferred: none.
- Skipped: none.
- Full record: `~/.gstack/projects/jonathangoldsmith-TrackerPlusPlus/ceo-plans/2026-12-12-learning-loop-part3.md`.

## Part 3 CEO diagrams

System architecture, the item's state machine and data flow with shadow paths are in Sections 1 and 4; the error flow is Section 2's tables; the user flow is Section 11.

```
 DEPLOYMENT SEQUENCE                         ROLLBACK
 1. memory-agent + bundle (T34, T43)         app broken ─► expire the TestFlight build, re-ship the last one
 2. harness copy + fixture (T36, T44)        harness broken ─► redeploy the last harness; an old harness ignores
 3. app build on TestFlight (T31 to T35,       the new endings, so the preview just shows no learned change
    T40 to T42, T45, T46)                    memory lines with new endings stay; an older app can't read them,
 4. recorded demo (T38), privacy (T39)         so never ship an app older than its bundle (one artifact, one build)
```

## Part 3 CEO stale diagram audit

- "The loop" (near the top): updated on 2026-12-10 for D10; it now lacks the two offer cards and the reminder and Watch entry points. Noted here; the build's docs task (T33, T39) updates DESIGN.md, and the loop diagram is redrawn then.
- The Part 2 architecture diagrams: accurate for Part 2.
- The Part 3 eng review's architecture diagram: accurate for D41 to D49; Section 1 above extends it.

## Part 3 CEO implementation tasks
Synthesized from this review's accepted scope and findings, after the eng review's T31 to T39. Effort ratios assumed: features about 30x, tests about 50x, bug fix with regression about 20x (human ÷ CC).

- [x] **T40 (P1, human: ~1.5d / CC: ~45min)** — app — The two offer cards: "Hard twice" (D52) and "Skipped twice" (D54), one card view, offers from one place, Not now per persona and weekday+activity
  - Surfaced by: 0G — C3-X1, C3-X3
  - Files: `app/Evergreen/Model/AppModel+Learning.swift`, `app/Evergreen/Model/AppModel+Today.swift`, `app/Evergreen/Model/TodayCard.swift`, `app/Evergreen/Views/Today/TodayView.swift`, a new offer card view beside `EffortCard.swift`
  - Verify: `TodayCardTests`, `LearningTests`
- [x] **T41 (P1, human: ~4h / CC: ~15min)** — app notifications — "Not today" on the workout reminder
  - Surfaced by: 0G — C3-X2
  - Files: `app/Evergreen/Notifications/NotificationAction.swift`, `Notifier.swift`, `app/Evergreen/Model/AppModel+Notes.swift`
  - Verify: `NotifierActionTests` (P11 unchanged)
- [x] **T42 (P1, human: ~1d / CC: ~30min)** — Watch — "Not today" under the next Evergreen workout
  - Surfaced by: 0G — C3-X4
  - Files: `app/WatchShared/WatchAnswer.swift`, `app/WatchShared/WatchState.swift`, `app/EvergreenWatch/WatchHomeView.swift`, `app/Evergreen/Model/AppModel+Watch.swift`
  - Verify: `WatchAnswerTests`, the Watch simulator (P10 unchanged)
- [x] **T43 (P1, human: ~1d / CC: ~30min)** — memory-agent — ", left off" ending, a skip in `memoryDraft`'s change, the two-skip counts, forgetting it
  - Surfaced by: 0G — C3-X3
  - Files: `memory-agent/src/store/facts.mjs`, `memory-agent/src/memory/usual-times.mjs`, `memory-agent/src/phone/entry.mjs`, the bundle, `memory-agent/docs/PREFERENCE.md`
  - Verify: `cd memory-agent && node --test`
- [x] **T44 (P1, human: ~4h / CC: ~15min)** — harness — Drop a session that is left off; fixture cases
  - Surfaced by: 0G — C3-X3, D4
  - Files: `harness/harness/recommend/workouts.py`, `contract/fixtures/preferences.json`, `harness/tests/test_workouts.py`
  - Verify: `uv run --directory harness --frozen pytest -q`, `node --test`; golden weeks unchanged (P14)
- [x] **T45 (P2, human: ~2h / CC: ~10min)** — app views — Shorter's lengths show their own guess
  - Surfaced by: 0G — C3-X5
  - Files: `app/Evergreen/Views/Today/ChangeWorkoutSheet.swift`
  - Verify: an `IntensityTests` case; the sheet in the simulator
- [x] **T46 (P1, human: ~4h / CC: ~20min)** — app — The corrections: the demo reset forgets every new kind and every skip; Undo awaits the skip's tap; a double skip is a no-op
  - Surfaced by: Sections 1 and 4 — C3-S1-1, C3-S4-1, C3-S4-2
  - Files: `app/Evergreen/Model/AppModel+Learning.swift`, `app/Evergreen/Model/AppModel.swift`
  - Verify: `LearningTests` demo case, a held-tap fake memory test, a double-skip test

T38's recorded demo also shows the reminder's Not today, both offer cards and the Watch button; T33 also adds the offer cards and the skipped row to DESIGN.md.

## Part 3 CEO unresolved decisions

None. Two answers went against the recommendation and are recorded as given: D51 (Scope expansion, recommended Scope reduction) and D55 (the Watch button, recommended Skip).

## Part 3 CEO completion summary

```
  +====================================================================+
  |            MEGA PLAN REVIEW — COMPLETION SUMMARY                   |
  +====================================================================+
  | Mode selected        | SCOPE EXPANSION                             |
  | System Audit         | branch = plan doc only; no open PRs; Part 2 |
  |                      | CEO ideal assigned "too hard gets easier"   |
  | Step 0               | D51 expansion; D52-D56 accepted; D57 docs   |
  | Section 1  (Arch)    | 1 issue found (C3-S1-1)                     |
  | Section 2  (Errors)  | 8 error paths mapped, 0 GAPS                |
  | Section 3  (Security)| 0 issues found, 0 High severity             |
  | Section 4  (Data/UX) | 9 edge cases mapped, 0 unhandled (2 fixes)  |
  | Section 5  (Quality) | 0 issues found                              |
  | Section 6  (Tests)   | Diagram produced, 3 gaps (now tasks)        |
  | Section 7  (Perf)    | 0 issues found                              |
  | Section 8  (Observ)  | 0 gaps found                                |
  | Section 9  (Deploy)  | 0 risks flagged                             |
  | Section 10 (Future)  | Reversibility: 4/5, debt items: 2           |
  | Section 11 (Design)  | 0 issues                                    |
  +--------------------------------------------------------------------+
  | NOT in scope         | written (5 items)                           |
  | What already exists  | written                                     |
  | Dream state delta    | written                                     |
  | Error/rescue registry| 8 rows, 0 CRITICAL GAPS                     |
  | Failure modes        | 10 total, 0 CRITICAL GAPS                   |
  | TODOS.md updates     | 0 items proposed                            |
  | Scope proposals      | 5 proposed, 5 accepted (EXP)                |
  | CEO plan             | written                                     |
  | Outside voice        | codex, unavailable (not installed)          |
  | Lake Score           | N/A (no completeness-scored questions)      |
  | Diagrams produced    | 7 (architecture, state, data flow, error,   |
  |                      | user flow, deployment, rollback)            |
  | Stale diagrams found | 1 ("The loop")                              |
  | Unresolved decisions | 0                                           |
  | Reality rows         | 7/7 rows (PLAN_REALITY), 0 unverified (Part |
  |                      | 3's own; the check counts 2 from earlier)   |
  +====================================================================+
```

# Part 3 eng re-review record (2026-12-12)

Target: the Part 3 CEO review's additions, changes 20d to 20h (D52 to D56), tasks T40 to T46 and the corrections C3-S1-1, C3-S4-1 and C3-S4-2 (scope gate B, a named plan). Asked for by the founder in D58. Report file: this document. D41 to D49 and D51 to D57 are approved.

## Re-review scope challenge (Part 3 additions)

- What already exists: the person's ratings and `RatedBy` (Part 2); the question card pattern (`PainCheckInCard`, `EffortCard`); `TodayUrgency` (`app/Evergreen/Guardrail/TodayUrgency.swift:6`); reminders and `NotePayload`, which gained `workoutId` for Part 2's Lock Screen ask (`NotePayload.swift:11`); the Watch answer queue (`transferUserInfo`, `WatchLink.swift:23`); `Intensity.guess`; the answer grammar and the fold (`feedback.mjs:281`).
- Complexity [estimated]: about 22 files (15 app, 5 memory-agent, `workouts.py`, the fixture) and docs, 1 new type (the offer card view; one type per file, `app/README.md:13`). Over the gate.
- Search: no new pattern. TODOS.md: nothing blocks. Distribution: no new artifact.
- Prior learnings applied: demo-reset-forgets-only-usual-times (9/10, 2026-12-12), memory-actor-task-order (8/10, 2026-12-12), action-card-needs-item-in-plan (9/10, 2026-12-12).
- Scope record: feature answers: none proposed (each addition approved in D52 to D56); structure: A, Original arrangement (D60, 2026-12-12); accepted scope: changes 20d to 20h, T40 to T46 and the three corrections, about 22 files [estimated] and 1 new view; pending remedies: R-P3-9.
- Scope Challenge result: scope accepted as-is.

## Re-review reality rows (Part 3 additions)

- REALITY: premise-table pass 8 premises (the fold's limits, the fold keeping only picked times, `NotePayload.workoutId`, `TodayUrgency`'s order, the Watch queue, the one-type rule, `forgetStaleDemoLearning`, the `MemoryEngine` actor); unverified=0 `memory-agent/src/store/derive.mjs:5`
- REALITY: already-done pass `origin/main` is still at #55 `memory-agent/src/store/feedback.mjs:281`
- REALITY: surface-check pass no new command or route `app/Evergreen/Notifications/NotePayload.swift:11`
- REALITY: binding-decisions finding D42, D44 and D54 promise "from now on", but the fold drops those answers after 30 newer outcomes (P3-R1) `memory-agent/src/store/feedback.mjs:289`
- REALITY: numbers pass FEEDBACK_KEEP 30 and SHOWN_TAPS 5 [measured: `memory-agent/src/store/derive.mjs:5`]; file counts [estimated] `memory-agent/src/store/derive.mjs:6`
- REALITY: deferred-asks pass no linked issue `docs/designs/evergreen-learning-loop.md:12`
- REALITY: pr-count pass one pull request (D3) `docs/designs/evergreen-learning-loop.md:14`

## Re-review findings (Part 3 additions)

- P3-R1 `[CRITICAL] (confidence: 9/10) memory-agent/src/store/feedback.mjs:289` — `const usual = new Map(entries.map(...).filter(([, t]) => t?.picked)...)`: when the feedback file passes 30 outcomes (`FEEDBACK_KEEP`, `derive.mjs:6`), the fold keeps the latest 5 taps of each reason and the latest picked-time answer per weekday and hour, and folds the rest into a count. A length, easy or left-off answer older than that is folded away, and its learned change silently disappears; D46's stored skips make the file fill faster. Correction required by D42, D44 and D54 ("from now on"): the fold also keeps the latest answer of each kind (", cut to", ", kept easy", ", left off") per weekday and activity. Test: a store with one length answer and 31 later outcomes still drafts the cut. In change 17.
- P3-R2 `[INFORMATIONAL] (confidence: 8/10) app/Evergreen/Contract/Contract.swift:50` — `enum RatedBy: String, Codable { case person, apple }`: "the person's own 'Hard'" (D52) means a rating by the person, in Evergreen or in Apple Fitness (`RatedBy.person`), in the hard band (7 or over, D33); Apple's estimates never count. Clarification of D52, in change 20d.
- P3-R3 `[INFORMATIONAL] (confidence: 8/10) memory-agent/src/store/facts.mjs:147` — `slotText(weekday, hour)`: an answer line needs an hour, and the offer cards have no planned slot. The card's answer uses the start hour of the latest rated (C3-X1) or skipped (C3-X3) workout; the rule ignores it (D43). Correction, in changes 20d and 20f.
- P3-R4 `[INFORMATIONAL] (confidence: 8/10) app/Evergreen/Notifications/NotePayload.swift:11` — the reminder's "Not today" needs the plan item: `NotePayload` gains `planItemId`, as it gained `workoutId` for Part 2. Correction, in change 20e.
- P3-R5 `[INFORMATIONAL] (confidence: 8/10) app/Evergreen/Guardrail/TodayUrgency.swift:6` — the offer cards need a place in the order: `TodayUrgency` gains `offer` after `effort`, and `TodayCard` an `offer` case. Correction, in change 20d.
- P3-R6 `[INFORMATIONAL] (confidence: 7/10) app/Evergreen/Model/AppModel+Learning.swift:143` — the offers' Not now state (kept per persona) must also clear on a demo's new day, with C3-S1-1. Correction.
- P3-R7 `[INFORMATIONAL] (confidence: 7/10) app/WatchShared/WatchState.swift:10` — the Watch's "Not today" needs the next Evergreen workout's plan item id in `WatchState`, which the widgets also decode (P2-R5); an optional field keeps older encoded states readable. Correction, in change 20g.

## Re-review decision ledger (Part 3 additions)

### R-P3-9: the additions' regression contract
Finding: test review, CRITICAL, confidence 8/10, reviewer: eng re-review (Part 3 additions). The additions change behavior people already rely on: Today's card stack (`TodayCard.swift`, `TodayUrgency.swift:6`), the reminder notifications (`Notifier.swift:53`), the notification categories (`NotificationAction.swift:61`), the Watch's home screen and answers (`AppModel+Watch.swift:67`, `WatchState.swift:10`), the memory's fold (`feedback.mjs:281`) and the harness's sessions (`workouts.py:198`).
Plan baseline: D39 (approved) preserves P9 to P12; D48 (approved) preserves P4 and P13 to P17 with I10 to I15; D52 to D56 (approved) name a test for each addition. Nothing preserves the reminders' content and timing or the fold's existing behavior.
Runtime evidence: `TodayCardTests`, `NotifierActionTests`, `WatchAnswerTests`, `WidgetTests`, `store-feedback.test.mjs` and the golden weeks cover today's behavior; none asserts it against the additions.
Comparison grid:

| Choice | Current | A | B |
| --- | --- | --- | --- |
| R-P3-9 the additions' contract | P9 to P11 (D39) and the additions' named tests | P9 to P11 carried, P18 and P19 preserved, I16 to I21 intended, each with a unit test at its owner; the PR's recorded demo shows both cards, the reminder's Not today and the Watch button | the same, plus XCUITest flows for both offer cards and a reminder action |
| D39, D48 contracts | approved | carried | carried |
| D52 to D56, D60 | approved | unchanged | unchanged |

Preserve:
- P9 (D39, carried). With nothing to ask, Today shows exactly today's cards. Assert: no offer card without two of the person's "Hard" ratings or two stood skips for one weekday and activity.
- P10 (D39, carried). With no guess, the Watch and widget line is today's; the run answers are unchanged. Assert: `WatchState.Run.line` and the run answers as before; no "Not today" without an Evergreen workout today.
- P11 (D39, carried). The morning check, pain, swap and effort categories are unchanged. Assert: `fixedCategories` keeps their identifiers and actions.
- P18. Reminders keep their text, their timing (30 minutes before) and their identifiers; only a category is added. Assert: `scheduleReminders` gives the same requests as before apart from the category.
- P19. The fold keeps Part 1's picked-time lines and its limits (30 outcomes, 5 per reason) as before. Assert: today's fold tests pass unchanged.

Intended changes:
- I16. Two of the person's own "Hard" ratings in a row for one weekday and activity within 4 weeks show the offer card; Keep them easy gives a learned ease (D52, P3-R2).
- I17. The reminder's Not today skips the workout (D53).
- I18. Two stood skips show the offer card; Leave them off gives a learned skip, and the harness drops the session (D54).
- I19. The Watch's Not today skips the workout (D55).
- I20. Shorter's rows show the guess at that length (D56).
- I21. The fold also keeps the latest length, easy and left-off answer per weekday and activity (P3-R1).

Question D61:
D61 — What must stay the same when the CEO additions ship, and how deeply should their flows be tested?

Project: Evergreen learning loop, Part 3 (docs/designs/evergreen-learning-loop.md, branch claude/upbeat-clarke-3b124c).

ELI10: Your five additions touch things people already use: Today's cards, the reminder before each workout, the notification buttons, the Watch, and how the memory tidies old answers. We list what must not change (P9 to P11 carried from Part 2, plus P18 for the reminders and P19 for the memory's tidying), what is meant to change (I16 to I21), and a test for each. I21 is the fix for a problem this review found: without it, a "from now on" answer would quietly stop working after about 30 newer answers. One choice is yours: fast unit tests at each owner, or also slower UI tests that tap through the two offer cards and a reminder.

Stakes: without the list, a change to Today, the reminders or the memory could ship unnoticed. UI tests catch tap and layout problems unit tests miss, but they are slower and more brittle; the recorded demo already shows the flows.

Recommendation: A because each flow ends in one owner (the offers, `skip`, the fold) that unit tests cover fully, it matches your D39 and D48 choices, and the recorded demo shows the screens.

Pros / cons:
A) ✅ the full contract with fast, stable tests ✅ the same depth as D39 and D48 ✅ the demo covers the visible flows ❌ a tap or layout bug on the new cards is caught only on screen
B) ✅ the same, plus taps through the real cards and a notification ❌ slower, more brittle tests ❌ about 1.5 hours more to build

Net: A protects every promise with tests that stay green for the right reasons.

Completeness: A 9/10 (every line unit-tested, flows shown in the demo), B 10/10 (every line tested, flows also driven by UI tests).
Header: Regression
Options:
A) Approve, unit tests (recommended)
Carry P9 to P11, preserve P18 and P19, accept I16 to I21, each with a unit test at its owner, on top of D39 and D48. The PR's recorded demo shows both offer cards, the reminder's Not today and the Watch button. Human ~1 day / CC ~40 min. Low risk.
B) Approve, add UI tests
The same contract, plus XCUITest flows for both offer cards and a reminder's Not today. Human ~2.5 days / CC ~2h. Low risk; a slower suite and more upkeep.

State: approved
Actual answer: A) Approve, unit tests (D61, 2026-12-12)
Accepted scope: carry P9 to P11 (D39), preserve P18 (reminders' text, timing and identifiers) and P19 (the fold's picked-time lines and limits), accept I16 to I21, each with a unit test at its owner, on top of D39 and D48. The PR's recorded demo shows both offer cards, the reminder's Not today and the Watch button.
History: none


Approval readiness: PASS. Checked the scope record (D60, A, Original arrangement) and R-P3-9 (D61, A). D52 to D56 and D57 carry forward; P3-R1 to P3-R7 are corrections the approved answers need (D42, D44, D52 to D55, D54 for P3-R1; S11 with C3-S1-1 for P3-R6).

## Re-review architecture (Part 3 additions)

```
 ratings (RatedBy.person, ≥7) ──┐                                  ┌─► Keep them easy ─► ", kept easy" ─► learned ease
                                ├─► offers (AppModel+Learning) ─► offer card (TodayUrgency.offer)
 stood "not today" taps ────────┘    (from memoryDraft's counts)   └─► Leave them off ─► ", left off" ─► learned skip
 reminder action (NotePayload.planItemId) ──┐
 Watch answer (WatchState plan item id) ────┼─► AppModel.skip ─► one skip, one tap (C3-S4-2)
 change sheet ──────────────────────────────┘
 foldOld ─► keeps the latest picked time per weekday+hour AND the latest cut / easy / left-off per weekday+activity (P3-R1)
```

- Design-twice: no new module or boundary; the offer card is one new view in the existing card stack.
- Red flags: hand-synced list (the activity map in Python, P3-A3) gains the left-off cases in the fixture; split ownership none (the offers read the memory, the memory owns the answers); information leakage none (the eased and skipped signals are action kinds).
- Production failures per new path: in the Part 3 CEO review's Section 2 (all rescued); plus the fold (P3-R1, now kept) and a stale Watch state (P3-R7, optional field).

Dispositions: P3-R1 to P3-R7 accepted as corrections; no choice.

## Re-review code quality (Part 3 additions)

- One offer card view with two sets of words, its offers computed in one place, like `PainCheckInCard` and `EffortCard`. The fold's "keep the latest per key" grows from one map (picked times) to one map per kind with the same shape; keep it one helper rather than four copies.

No issues needing a decision.

## Re-review test review (Part 3 additions)

```
CODE PATHS                                              USER FLOWS
[+] offers (AppModel+Learning)                          [+] Offer cards
  ├── [GAP] two person Hard → offer; Apple est. → none    ├── [GAP] Keep them easy → learned ease next week
  ├── [GAP] two stood skips → offer; undone → none        ├── [GAP] Leave them off → learned skip, Bring back, Forget
  └── [GAP] Not now until two more; demo reset clears     └── [GAP] Not now → gone until two more
[+] foldOld keeps answers per kind (P3-R1) [GAP]         [+] Not today from elsewhere
[+] reminder category, NotePayload.planItemId [GAP]       ├── [GAP] Lock Screen → skip; stale reminder → nothing
[+] WatchAnswer skip, WatchState id [GAP]                 └── [GAP] Watch → skip; P10 line unchanged
[+] harness: left-off session dropped (fixture) [GAP]   [+] Shorter guesses [GAP]
[+] P9 cards, P11 categories, P18 reminders, P19 fold   [★★ TESTED, existing suites, to stay green]

COVERAGE: 4/17 paths tested (existing behavior only)  |  Code paths: 1/7  |  User flows: 3/10
QUALITY: ★★:4  |  GAPS: 13 (0 E2E, 0 eval)
```

Where the tests go: `TodayCardTests` and `LearningTests` (offers, cards, learned skip, demo reset), `store-feedback.test.mjs` (the fold, P19), `NotifierActionTests` (the reminder, P11, P18), `WatchAnswerTests` and `WidgetTests` (P10, P3-R7), `preferences-fixture.test.mjs` with `test_workouts.py` (left off), `IntensityTests` (Shorter guesses). Value cards: in the test plan artifact (the gstack project folder, `*-claude-upbeat-clarke-3b124c-eng-review-test-plan-20261212-175314.md`). LLM scope: unchanged. Tests made obsolete: none. Regression contract: R-P3-9 (D61).

## Re-review performance (Part 3 additions)

No issues found. The fold keeps at most one extra line per weekday, activity and kind (7 × a few activities × 3 kinds); the offers read tens of ratings and the counts `memoryDraft` already returns.

## Re-review closing (Part 3 additions)

- Outside voice: codex, unavailable (not installed); native fallback not started (subagents start only when the founder asks).
- TODO choices: none.
- NOT in scope: unchanged from the Part 3 CEO review.
- Failure modes: 0 critical gaps (the fold's silent loss is now kept, P3-R1, with a test).
- Parallelization: lane A memory-agent (T43, T47) → harness (T44); lane B app (T40 to T42, T45, T46); `AppModel+Learning.swift` is shared by T40 and T46, so those go one at a time.

## Re-review implementation tasks (Part 3 additions)

T40 to T46 carry forward with the corrections folded in (P3-R2 to P3-R7 into T40, T41, T42 and T46). New:

- [x] **T47 (P1, human: ~3h / CC: ~15min)** — memory-agent — The fold keeps the latest length, easy and left-off answer per weekday and activity
  - Surfaced by: re-review — P3-R1 (`feedback.mjs:289`)
  - Files: `memory-agent/src/store/feedback.mjs`, `memory-agent/tests/store-feedback.test.mjs`
  - Verify: a store with one length answer and 31 later outcomes still drafts the cut; today's fold tests unchanged (P19)
- [x] **T48 (P1, human: ~1d / CC: ~40min)** — tests — The additions' regression contract: P9 to P11 carried, P18, P19, I16 to I21
  - Surfaced by: R-P3-9 (D61)
  - Files: `app/EvergreenTests/` (`TodayCardTests`, `LearningTests`, `NotifierActionTests`, `WatchAnswerTests`, `WidgetTests`, `IntensityTests`), `memory-agent/tests/`, `harness/tests/test_workouts.py`
  - Verify: the iOS command in `app/README.md`, pytest, `node --test`

## Re-review completion summary (Part 3 additions)

- Step 0: Scope Challenge — scope accepted as-is (D60, Original arrangement).
- Reality rows: 7/7 applicable rows emitted, 0 unverified premises of its own.
- Architecture Review: 7 issues found (P3-R1 to P3-R7), 1 critical, all corrections.
- Code Quality Review: 0 issues found.
- Test Review: diagram produced, 13 gaps identified (tests not yet written); test plan artifact saved.
- Performance Review: 0 issues found.
- NOT in scope: written (unchanged). What already exists: written.
- TODOS.md updates: 0 items proposed.
- Failure modes: 0 critical gaps flagged.
- Unresolved decisions: 0 in this review.
- Outside voice: codex, unavailable (not installed; native fallback not started).
- Parallelization: 2 lanes, 1 parallel / 1 sequential.
- Lake Score: 0/1 (D61 picked the 9/10 option).

## GSTACK REVIEW REPORT

| Review | Trigger | Why | Runs | Status | Findings |
|--------|---------|-----|------|--------|----------|
| CEO Review | `/plan-ceo-review` | Scope & strategy | 2 | CLEAR | 5 proposals, 5 accepted, 0 deferred (Part 3, 2026-12-12); Part 2's run: 6 proposals, 6 accepted, 0 deferred |
| Outside Review | codex, from `/plan-eng-review` and `/plan-ceo-review` | Independent 2nd opinion | 6 | unavailable | codex not installed; no completed external review |
| Eng Review | `/plan-eng-review` | Architecture & tests (required) | 4 | ISSUES OPEN (PLAN) | 20 issues, 0 critical gaps (this run: the CEO additions) |
| Design Review | `/plan-design-review` | UI/UX gaps | 0 | — | — |
| DX Review | `/plan-devex-review` | Developer experience gaps | 0 | — | — |

- **SCOPE OF THIS REPORT:** Part 3 on `claude/upbeat-clarke-3b124c`: the eng review (2026-12-11, D41 to D49, T31 to T39), the CEO review (2026-12-12, SCOPE EXPANSION, D51 to D57, T40 to T46) and this eng re-review of the CEO additions (2026-12-12, D60 and D61, T47 and T48). The re-review found that the memory's fold would drop "from now on" answers for length, ease and left-off after 30 newer outcomes (P3-R1, now kept, T47). The Eng row's findings count this run only: Architecture 7, Code Quality 0, Performance 0, test gaps 13. Earlier runs are as recorded in their own sections above.
- **OUTSIDE COVERAGE:** codex, plan-review phase, unavailable for all three Part 3 reviews: not installed. The native subagent fallback was not started, because subagents start only when the founder asks. No second opinion exists for Part 3.
- **DESIGN:** UI scope (the change sheet, the skipped row, two offer cards, a Watch button); `/plan-design-review` was not run (not installed).
- **VERDICT:** CEO CLEARED. Every Part 3 decision is approved (D41 to D61) and the open items are mapped to tasks T31 to T48 (the test gaps are tests not yet written) — eng review required to clear after the build.

NO UNRESOLVED DECISIONS
