---
# gstack: design-md-format=spec
name: Evergreen
description: Training that grows with you: an encouraging coach on light, green-tinted neutrals; one pine accent and one typeface belong to the agent, everything else stays still.
colors:
  surface: "#F7F8F6"
  card: "#FFFFFF"
  text: "#15201B"
  text-muted: "#55615B"
  accent: "#1F6F5C"
  on-accent: "#FFFFFF"
  rule: "#E3E7E4"
  success: "#2F7A4F"
  warning: "#8A5A00"
  error: "#B3261E"
  dark-surface: "#0F1513"
  dark-card: "#18201D"
  dark-text: "#EEF2EF"
  dark-text-muted: "#A6B1AC"
  dark-accent: "#5FC2A6"
  dark-on-accent: "#0F1513"
  dark-rule: "#26302C"
typography:
  display:
    fontFamily: General Sans
    fontWeight: 600
    fontSize: 24pt (agent card headline), 30–40pt (onboarding titles)
    letterSpacing: -0.01em
  body:
    fontFamily: SF Pro
    fontSize: 17pt (Dynamic Type .body)
    lineHeight: 22pt
  label:
    fontFamily: SF Pro
    fontSize: 13pt (Dynamic Type .footnote)
  mono:
    fontFamily: SF Pro
    fontFeature: tnum
rounded:
  sm: 8px
  md: 12px
  lg: 20px
  phone: 40px
spacing:
  xs: 4px
  sm: 8px
  md: 16px
  lg: 24px
  xl: 32px
  2xl: 48px
components:
  agent-card:
    backgroundColor: "{colors.card}"
    rounded: "{rounded.lg}"
  button-primary:
    backgroundColor: "{colors.accent}"
    textColor: "{colors.on-accent}"
    rounded: "{rounded.md}"
  button-ghost:
    borderColor: "{colors.rule}"
    textColor: "{colors.text}"
    rounded: "{rounded.md}"
  badge:
    borderColor: "{colors.accent}"
    textColor: "{colors.accent}"
    rounded: "{rounded.sm}"
---

# Evergreen

## Overview

**Creative North Star:** Training that grows with you. No goal required: Evergreen starts from what the person already does, not from a race, a plan or a target. It is an encouraging coach that shows its reasoning: every workout says why it was picked, from Apple Health data (runs, heart rate, training load) and the open time on the calendar ("Easy pace. Your training load is up 18%, so this one stays light."). Shopping is an occasional, helpful extra that protects training, and it always asks first. Its work is recognizable at a glance because it alone gets the accent and the display face.
**Product context:** native iOS personal fitness agent for people without a goal: no race, no plan, no target. It learns each person's normal from what they already do and keeps their week near it, in both directions: after a big week it offers a lower-intensity workout from their own routine (yoga, a swim, an easy ride) in the same slot (the swap); when they drift under their normal it books a short comeback with something they already like (the push, called "the nudge" on the website). Goals stay optional: for someone who does follow a plan (Runna, a coach), it still offers a shorter run before a big jump from their recent longest (the brake), but marketing never leads with plans or races. It started at the Personal Agents Hackathon (2026-11-20); peers are Runna, Google Health Coach, Apple Workout Buddy, WHOOP and Oura. The range plan is docs/designs/evergreen-training-range.md.
**Mode per surface:** Operate for every screen (onboarding, Today).
**Reference sites:** Oura's 2025 "Today" redesign (one daily focus), WHOOP's one-screen home, Gentler Streak (Apple Design Award 2024, humane fitness).
**Key characteristics:**
- only what needs an answer is a card: the run decision, the Sunday pain check-in and the return-plan ask, stacked in that urgency order above the agent's latest action, with the effort question last; once its Undo is gone, an action becomes a plan row with a badge
- pine accent + General Sans appear only on what the agent did
- progress is a sentence, never a ring or chart
- encouraging at the miss: a muted "Next time", never red, guilt or a minus number
- wellness wording: Evergreen says what it changed and why ("a big jump from your longest run", "in range"), never that a run is safe or that it prevents injury
- every workout carries its reason, citing the health data or calendar time behind it
- one character: the pine buddy, a round, friendly pine with dot eyes, rosy cheeks and coral running shoes. It is the mark, the Welcome art (waving hi) and the week's progress (a tier fills per finished workout; it waves when Today opens, walks, and cheers when the week is done). It hops and cheers when an order is placed. No other illustration. Its leaf green, blush and shoe coral are decoration only, never text or UI color

## Colors

**Strategy:** Restrained. One accent means "the agent did this"; neutrals carry a slight green tint derived from it.
**Light or dark:** light by default, because Sam checks the app indoors at a desk and the demo runs on a bright projector; dark mode keeps the same hierarchy with a lighter accent (7.7:1 on dark card), not an inversion.
Warning is used only for the offline label; error only for real failures. Every text pair is 4.5:1 or better.

## Typography

General Sans (Fontshare, ITF Free Font License, 12 static styles + variable) is the agent's voice: first-person headlines ("Saved your workout", "Book a day pass at 24 Hour Fitness?", "Time for new running shoes?") and the Welcome line "Training that grows with you." and the two onboarding titles only. SF Pro with Dynamic Type handles everything else: a justified exception to "no system font as body", because this is a native Operate surface and SF Pro gives Dynamic Type, accessibility and tabular numbers for free. Bundle General Sans Semibold (UIAppFonts) and scale it with UIFontMetrics so it follows Dynamic Type.

## Layout

iPhone portrait only. Single column, 16pt side margins, 24pt between sections. Onboarding: Welcome → Permissions (three Allow rows on one page) → What leaves your phone → training calendars → injury (with the not-medical-advice line) → the backtest. Today: date → cards in urgency order (run decision, pain check-in, return plan, agent's latest action, effort question) → "On your calendar" rows, training-calendar runs among them → "This week: 1 of 3 done", which reads as the range report ("In range 5 of 6 days. 1 swap kept your long run in range.") from Sunday 7 PM through Monday.

## Elevation & Depth

Only the agent card is elevated: 0 2px 8px at 6% ink in light mode; a 1px rule instead of a shadow in dark mode. Rows sit flat on the surface, separated by 1px rules.

## Shapes

20pt continuous radius on the agent card, 12pt on buttons, 8pt on badges. Rows have no radius.

## Components

- **Agent card:** verb (General Sans, accent) · struck-through before → after · one-line reason · one muted line (what it keeps, or the terms) · Undo + Pick another time, or the ask's primary + Not now. VoiceOver reads it as one sentence. The swap uses it: "Swap tonight's run for yoga?" · ~~Run, 5 km~~ → Yoga flow, 45 min · why ("Your training load is up 24% on your usual week.") · "A flow you did 6 times last month." · Swap to yoga + Keep the run. With a plan connected, the brake uses the same card: "Make tomorrow's run 12 km?" · ~~18 km~~ → 12 km · why · "Runna will still say 18 km." · Make it 12 km + Keep 18 km.
- **Question card:** the same card for questions the person answers (morning check, pain check-in): an SF Pro `.headline` in `{colors.text}` and ghost answer buttons (Fresh / Tired / Sore, No / A little / Yes). Three-button rows stack vertically at accessibility sizes.
- **Plan row:** day (with a "Moved" badge when the agent moved it) · activity and length · time on the right. No radius, 1px rules between. A move from what Evergreen learned carries the same badge and its own reason on the row ("Moved to 8:00 AM: you said 7:00 AM is usually too early."); it never takes Today's card. An upcoming workout's second line ends with one word for how hard it will likely feel, from the person's own last workouts of that kind ("likely moderate"), or "usually hard, kept easy" on a day the plan eases. One word only on the row; the change sheet and the week preview say it as a sentence with a talk test ("You could talk in short phrases."), never an effort number. The Watch's line carries the same word. A workout that is shorter or kept easy at the same time carries the "Changed" badge and says why first ("Cut to 25 min: you said 45 min is usually too long."). A skipped workout stays on the list, muted, with "Skipped" where a missed one says "Next time": no strikethrough, never red, and tapping it puts it back.
- **Effort question:** "How hard did it feel?" with Easy, Moderate and Hard as ghost buttons, the question card's rules. On the Done sheet below the points, only when the workout has no rating of the person's own; closing skips it. After an answer, one muted line compares it with the guess ("Harder than your usual Thursday run."). The same question is a Today question card for a recent workout with no rating (last in the stack, with Not now) and a Lock Screen notification after a workout. A failed save is a muted "Couldn’t save that." with Try again.
- **Offer card:** the question card for something the person already told Evergreen another way, last in the stack: "Keep Wednesday runs easy from now on?" after two of their own Hard ratings, "Leave Thursday runs off from now on?" after two skips. One muted line says what it rests on, one ghost button says yes, and Not now puts it off until two more.
- **Change sheet:** tapping an upcoming plan row, or "Pick another time" on the agent card, opens a half-height sheet of flat rows on the surface color with 1px rules, in groups: other times first, then Shorter (two lengths, each with its own word), Easier ("Keep it easy") and Not today ("Skip this one"). A shorter length or "Keep it easy" asks the same kind of question ("Is 45 min usually too long for your Wednesday run?"); a skip asks nothing. After a move of 30 minutes or more on the same day the same sheet asks one optional question ("Is 7:00 AM usually too early on Wednesdays?") with two ghost buttons, stacked at accessibility sizes, then says what will change. A workout Evergreen changed from what it learned also gets one "Put it back" and a "Stop ..." row for each answer behind it. No accent and no General Sans: these are the person's choices, not the agent's. A failed save is a muted line with "Try again", never red.
- **Buttons:** primary = solid accent, ghost = 1px rule; at least 44pt tall; focus ring is 2px accent.
- **Badge:** "Moved", "Changed" (a swap, or a shorter or easier workout at the same time), "Kept" (a kept run) and "Return", accent outline.
- **Demo controls:** floating debug button, toggled from the app's page in iOS Settings. On by default in Debug builds (simulator or phone from Xcode), off in Release. One button per beat: the plan, a meeting moves a workout, rain buys a day pass, shoes near 400 miles.

## Do's and Don'ts

- Do reserve the accent and General Sans for agent actions only.
- Do write progress as a sentence ("2 of 3 this week").
- Do keep the last good screen up with a quiet label instead of a spinner.
- Don't use rings, charts, progress circles or confetti.
- Don't show minus points or red at a missed workout.
- Do stack Today's cards in urgency order; never nest a card inside a card, and never make information a card.
- Don't say "safe", "prevents injury", "lowers your risk" or "injury-proof" anywhere: app, notifications, coach page, App Store or marketing.
- Don't put neon accents or glowing edges on dark surfaces.
- Do lead with what the person already does. Goals, plans and races are optional: never the first question in onboarding, a headline or the hero of a marketing page.
- Do suggest gentler or comeback workouts from the person's own history ("a flow you did 6 times last month"), not a new routine.

## Watch

System font and the dark palette (`{colors.dark-surface}`, `{colors.dark-text}`, `{colors.dark-accent}` for agent actions only), one screen per step, and text-only complications ("5/6", no ring) with VoiceOver labels ("5 of 6 days in range").

## Coach page

The person shares it with anyone they choose (a friend, a partner, a trainer); the website calls it "Share your week". No likes, ranking or comparison. One reading column of about 640 px (full width with 16 px margins on a phone); the light and dark tokens as CSS variables chosen by `prefers-color-scheme`; General Sans only for the runner's name; system body text at 17 px or larger at 4.5:1; no cards, swaps are a plain list between `{colors.rule}` lines; a themed focus ring; plain HTML, except one small script in the link's opening page that reads the token from after the # (so it never reaches server logs); without JavaScript, that page asks to turn it on, and old `/coach/<token>` links still open without it.

## Motion

- **Approach:** minimal-functional
- **Easing:** enter(ease-out) exit(ease-out) move(ease-in-out), always the strong curves: ease-out is `cubic-bezier(0.23, 1, 0.32, 1)`, ease-in-out is `cubic-bezier(0.77, 0, 0.175, 1)`. In the app they are `Theme.Motion`; on the website, `--ease-out`.
- **Duration:** micro 80ms, press 160ms, short 200ms, medium 300ms, long 600ms
- **Functional motion:** only to bridge a change the person just caused: an answered card on Today, a sheet's next question, the end of onboarding. It never plays when a screen opens. Under Reduce Motion it keeps the fade and drops the movement.
- **Press:** primary and ghost buttons dim and shrink to 0.97. Rows only dim.
- **Authored moments:** only the pine buddy, and only from its own body (no confetti, particles or extra art). Each is still under Reduce Motion.
  - **Hi:** arm up (300ms ease-out), about 2.5 swings at 2 per second, arm down (300ms). Welcome loops it after a 1.6s rest; Today waves once when it opens, then walks.
  - **Order placed:** three 500ms hops with arms pumping and a squash on each landing, then one small bounce; a success haptic.
  - **Workout finished:** on the Done sheet, the tier just earned fills from its base to its tip as the buddy lands its first hop.
- Onboarding pages push: the new one slides in as the old one leaves the other way (300ms ease-in-out). Back reverses it. The last page fades into Today.

## Decisions Log

| Date | Decision | Rationale |
|------|----------|-----------|
| 2026-11-19 | Initial design system created | Created by /design-consultation from the office-hours design doc, the plan design review (D4–D17) and fitness-app research |
| 2026-11-20 | Demo trimmed to the canvas beats | Comebacks, points, the Feed and Done sheets, the week view and the Live Activity removed; Today shows the week's rows; the gym day pass kept as a fourth beat |
| 2026-11-20 | Renamed to Rally; cheerleader voice | Asked for a strong, motivating brand. Copy turns first-person and upbeat; visuals, accent rules and the no-guilt rules stay |
| 2026-11-20 | Renamed to Evergreen; tailored-training proposition | Value moves to picking the right, sustainable workout from health data and calendar time, with occasional ask-first shopping. Coach voice that cites its data; pine tree as the one image, including the week's progress |
| 2026-11-20 | Pine buddy mascot | Asked for a cuter brand: an original kawaii pine with running shoes replaces the flat pine |
| 2026-11-20 | Buddy waves hi and celebrates orders | Asked for: the buddy says hi (Welcome, Today) and celebrates a placed order. The first authored motion, kept to the character itself so the no-confetti rule stands |
| 2026-11-22 | Cards stack on Today in urgency order | Founder's answer in the range plan's design review (decisions 1 and 13): several cards are fine; only things that need an answer are cards, and past actions become badged rows |
| 2026-11-22 | Question card, Watch and Coach page | Design review decisions 14 and 15: questions reuse the card with SF Pro and ghost buttons; the watch and the coach page reuse these tokens |
| 2026-11-24 | Overview for the range product; wellness wording | Design review decision 20 and business notes BN3: the product keeps training in range; copy never makes a safety claim |
| 2026-11-26 | Coach link opens with one script | Range plan task T3, founder's answer: the token moves after the # to stay out of request logs, which needs a few lines of JavaScript; the page it opens stays plain HTML |
| 2026-12-05 | No goal required | Founder's direction while reviewing the website mockups: Evergreen is for people without a goal. It learns their normal and keeps the week near it with a gentler swap from their own routine after a big week and a comeback when they've been quiet. The plan brake stays for those who have one but is never the lead; the coach page becomes sharing with anyone |
| 2026-12-07 | Demo clips on the website | Founder asked for demo videos on the homepage, as a carousel with one phone per clip. They are recordings of the app, not new illustration: one plays at a time and only while on screen, there is a Pause button, and nothing plays under Reduce Motion. The controls and the playback line use the text color, so the accent stays the agent's |
| 2026-12-08 | Change sheet and learned moves | Learning loop plan, decisions D7, D9 and D11: the system pop-up for moving a workout becomes a sheet that can ask "usually, or just this once?". A move Evergreen makes from the answer shows on the row with the "Moved" badge and can be put back or stopped in the sheet. It stays off Today's card, which shows only the newest action |
| 2026-12-09 | The intensity word and the effort question | Learning loop Part 2 (D8, D16, D17, D24 to D28, D33): the plan row says how hard a workout will likely feel in one word on Apple Fitness's bands, the sheet and preview add a talk test, and Evergreen asks how hard a finished workout felt (Done sheet, Today card, Lock Screen). Answers are the person's own data: they are kept on the phone, go to Apple Health when allowed and to the planner with the history when uploads are allowed, and Your data can forget them |
| 2026-12-12 | Shorter, Keep it easy, Not today and the offer cards | Learning loop Part 3 (D42 to D46, D52 to D56): length and effort are separate rows because the plan row shows them separately. A skip stays visible as a muted row, so it is as easy to take back as a move. Two Hard ratings or two skips ask once on Today and change nothing without a yes. "Not today" is also on the reminder and the Watch |
| 2026-12-12 | Motion bridges an answer | Founder's go-ahead after an animation audit: "everything else stays still" is about decoration. A change the person causes may be bridged with a short fade or push, and buttons may give a little when pressed. Screens still open without motion |
