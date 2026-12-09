# Preference

What the person can say, and what the memory does with it. Step 1 of the learning loop (`docs/designs/evergreen-learning-loop.md`) uses the two timing reasons.

- The person moves a planned workout in the app. The app then asks "Usually, or just this once?".
- "Usually" is one tap: `memoryTap` with `action: "declined"`, the reason and `picked`, the time of day the person moved the workout to ("08:30"). "Just this once" stores nothing. A move alone is never read as a preference.
- A move to a later time on the same day is `too_early`. A move to an earlier time is `too_late`.
- The tap line keeps the picked time: `Declined 1 run suggested for Wed 07:00 as too early, moved to 08:30 (recommendation rec_...)`.
- One answer is enough. For each weekday and hour, the latest answer with a picked time is in effect (`usualTimes`). The feedback file keeps that line when it folds older ones.
- `memoryDraft` moves a planned workout that starts in such a weekday and hour to the picked time, on the same day. The move must stay between 06:00 and 22:00 and clear of busy times and other planned workouts. When the new hour has its own usual time, that one applies next.
- Forget (`memoryForget` with `what: "usual"`, the weekday and the hour) deletes those answers. The plan goes back.

The store still counts two declines with the same reason as a standing entry. Step 1 does not read standing entries. `too_long`, `too_hard` and `not_today` are stored when sent. Nothing reads them yet.
