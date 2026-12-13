# Evergreen: 60-second launch cut (story loop)

A 9:16 cut for Reels, TikTok, Shorts and the top of the website, built to send people to early access. `SCRIPT.md` stays as the hackathon demo: that video was made for judges, and this one is made for people scrolling.

It follows DESIGN.md: it leads with what the person already does, never with a goal or a race; progress is a sentence; a miss is a muted "Next time", never red; and nothing says "safe" or "prevents injury". Card copy is the website's, word for word.

## The loop

People skip finished videos, not boring ones. So one question stays open from the first second to the last.

1. **The stakes.** Anna and her ordinary week of three workouts. The threat is real life: the meeting, the bad night, the week she overdoes it. The clock is the week itself.
2. **The big question, in the first three seconds:** "How many of these three survive the week?" A counter sits in the corner the whole time: **3 of 3**.
3. **The head fake.** Each threat sets up the obvious ending ("there goes that one"), and the counter wobbles. Then the app snaps it back with something the viewer didn't expect. The third one goes further: the workout really is missed, the counter really drops, and only then does the comeback arrive.
4. **The re-hook.** Each fix ends by opening the next threat, so no beat ever feels like the end. The loop closes once, on Sunday: "This week: 3 of 3 done."

## Script (about 60 s)

| Time | On screen | Voiceover |
| --- | --- | --- |
| 0:00–0:04 | Anna's week in the app: three workouts. Counter top right: **3 of 3**. | *(Anna, recorded)* "My ideal workout plan goes out the window the moment it meets the real world." |
| 0:04–0:07 | The counter pulses once. Text: **"Let's count."** | *(new)* "So this week I'm counting. How many of these three make it?" |
| 0:07–0:16 | `website/clips/move.mp4`: a meeting lands on the run. The counter dims to a grey **2 of 3?** Then the card: **Moved your run to 7:30 AM** · ~~Tue, 6:00 PM~~ → Wed, 7:30 AM · "A 6 PM meeting landed on it. You're free before work tomorrow." Counter back to **3 of 3**. | *(new)* "Tuesday, a meeting lands right on my run. I didn't touch anything. It moved the run to the morning, and told me why." |
| 0:16–0:19 | Hard cut to Thursday on the calendar, packed. | *(new)* "Thursday was the one I was worried about. I'd already done more than usual." |
| 0:19–0:31 | `website/clips/swap.mp4`, then hold on the card: **Swap tonight's run for yoga?** · ~~Run, 8 km~~ → Yoga flow, 45 min · "Your training load is up 24% on your 4-week average, and your resting heart rate is 4 bpm above normal." · "You did this flow 6 times last month. Same 6:30 PM slot." | *(new)* "This is where I usually push through. Instead it offered the yoga flow I already do, same time, and showed me why. Still counts." |
| 0:31–0:35 | Saturday. The workout passes untouched. The counter drops for real: **2 of 3**, muted, with "Next time" under it. | *(new)* "And Saturday, I just… didn't." |
| 0:35–0:38 | Hold on the muted counter, one beat of silence. | *(new)* "I figured that was that." |
| 0:38–0:48 | `website/clips/nudge.mp4`, then the card: **Booked a 25-minute bike ride** · Thursday → Sunday, 12:30 PM · "Your lunch hour is open." · Undo · Pick another time. *(Use the real copy the app shows for a Sunday comeback when you record this.)* | *(new)* "Sunday, it found an open lunch hour and booked a short ride I already like. Twenty-five minutes. Undo was right there." |
| 0:48–0:54 | Sunday evening. **This week: 3 of 3 done.** The pine buddy cheers. | *(new)* "Three of three. I didn't plan any of it." |
| 0:54–1:00 | End card: **Training that grows with you. No goal required.** · Get early access · evergreenwellness.app | *(new)* "Evergreen. Training that grows with you. No goal required." |

About 120 words of voiceover.

**One thing to check before recording:** the nudge card on the website is a Thursday lunch ride. For the Sunday beat, screen-record the app producing a real Sunday comeback, or move the missed workout and the comeback earlier in the week so the website clip fits as it is. Don't mock up a card the app wouldn't show.

### Hooks to test

The first two seconds decide most of the views. Record two or three of these and A/B them:

- "Three workouts. One week. Let's see how many survive." (text only, no VO)
- "Every workout plan I've made died by Wednesday. Here's the first week one didn't."
- "I let an app run my week. I didn't tap anything." (strongest for curiosity, but only if the first beat really is zero taps)

## What's reused, and what's new

- **Anna's opening line** is already recorded in `evergreen-demo-3min.mp4` (0:05). Her full stakes run from 0:02 to 0:17. Leave out "tear your meniscus three times" for this cut: right before the product appears, it reads as a promise that Evergreen prevents injury, which DESIGN.md rules out everywhere, marketing included.
- **App footage:** `website/clips/move.mp4`, `swap.mp4` and `nudge.mp4` cover the three beats. `asks.mp4` isn't used.
- **New voiceover:** every other line. One voice (Anna's) for the whole cut keeps it personal.
- **To screen-record:** the counter graphic is new. Build it to DESIGN.md: text only, a sentence-style count, no ring, no red.

## Left out on purpose

- **Shopping** (shoes, the day pass). In the app it's a demo store with no charge, so a launch video shouldn't show a purchase as if it were real. Add it back when purchases are.
- **The age check.** The app doesn't run it.
- **Race or plan framing.** The shoe beat in the hackathon demo is built around a race in nine days, which leads with a goal.
- **Tool names** (SIE, Senso, Superlinked, Amplitude). Judges scored tool use. Scrollers skip it.

## Story loop check of the hackathon demo (`SCRIPT.md`)

Where people outside a judging room would leave, if the 3-minute demo is ever posted as is:

- **0:21.** Anna's stakes (0:02–0:17) are the strongest part of the video. Then "Evergreen is a personal training agent…" answers the question before anything is shown, so the loop closes at 0:21.
- **The handoffs work.** "Jonathan, show them what it does" and "Surya, show them how it shops" each open a new loop. Keep that pattern for anything multi-speaker.
- **1:31–1:51** is a list of steps (rules, then SIE, then an open model, then Senso): no question is open, so this is the skip zone.
- **2:16–2:54** explains Amplitude and memory with nothing at stake, and the video ends on "Thank you!" rather than on Anna's week.
- **Out of date if reused:** "logged to SingleStore" (the harness uses Neon now), "Persona here verifies your age" (the app doesn't run the check), and the race-and-shoes framing (before "No goal required", 2026-12-05).
