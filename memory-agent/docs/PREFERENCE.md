# Preference

What the person can say, and what the memory does with it. Step 1 of the learning loop (`docs/designs/evergreen-learning-loop.md`) uses all five reasons: the two timing reasons (Part 1), and too long, too hard and not today (Part 3).

- The person moves a planned workout in the app. The app then asks "Usually, or just this once?".
- "Usually" is one tap: `memoryTap` with `action: "declined"`, the reason and `picked`, the time of day the person moved the workout to ("08:30"). "Just this once" stores nothing. A move alone is never read as a preference.
- A move to a later time on the same day is `too_early`. A move to an earlier time is `too_late`.
- The tap line keeps the picked time: `Declined 1 run suggested for Wed 07:00 as too early, moved to 08:30 (recommendation rec_...)`.
- One answer is enough. For each weekday and hour, the latest answer with a picked time is in effect (`usualTimes`). The feedback file keeps that line when it folds older ones.
- `memoryDraft` moves a planned workout that starts in such a weekday and hour to the picked time, on the same day. The move must stay between 06:00 and 22:00 and clear of busy times and other planned workouts. When the new hour has its own usual time, that one applies next.
- Forget (`memoryForget` with `what: "usual"`, the weekday and the hour) deletes those answers. The plan goes back.

Part 3: length, effort and a skipped day.

- After Shorter, "Usually" is `memoryTap` with `too_long` and `cut`, the length the person picked (25). After Keep it easy it is `too_hard` with `easy: true`. Each ending only goes with its own reason; anything else is refused.
- The tap line keeps what was picked after the reason: `..., cut to 25 min (recommendation rec_...)`, `..., kept easy (...)`, `..., left off (...)`, in that order after any `, moved to 08:30`.
- These answers cover that weekday's workout of that activity at any time (`answersInEffect`); "strength" covers both HealthKit strength types. For each weekday and activity the latest answer of each kind is in effect, and the feedback file keeps it when it folds older lines.
- `memoryDraft` cuts a matching workout to at most the picked length (never longer, and one already shorter is left alone), marks it `easy`, or marks it `skip` when the answer is "left off"; a skip wins over the others.
- A skip ("Not today") is `not_today` with nothing picked. It changes no plan and never becomes a standing entry. `memoryDraft` returns the skips that stood in the last 4 weeks (`skips`, with their ids), so the app can ask "Leave Thursday runs off from now on?" after two; that answer is `not_today` with `off: true`. Undoing a skip forgets its tap (`what: "recommendation"`).
- Forget (`memoryForget` with `what: "answer"`, `kind` length, easy or off, the weekday and `activityType`) deletes those answers. The plan goes back.

Events, when the host sends them (`AMPLITUDE.md`): every tap stages `recommendation_declined` with its reason, a skip included. Each stored "Usually" answer also stages `preference_learned` with `times_said: 1`, since one answer is enough. A skip never does.

The store still counts two declines with the same reason as a standing entry, except "not today". Nothing reads standing entries.
