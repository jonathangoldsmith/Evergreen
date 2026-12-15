# TestFlight

How to put a build on TestFlight, and what to tell testers. Checked against `main` on 2026-12-14; no build has been uploaded yet.

## Before the first upload (the founder, once)

1. In App Store Connect, create the app: platform iOS, bundle ID `com.evergreentraining.app`, name Evergreen (or the closest free one). If the bundle ID isn't in the list, do Product → Archive in Xcode first: automatic signing registers it.
2. Create an internal testing group with only yourself in it.

## Each upload

1. **Server first.** If the app sends a new kind of event, deploy the server before the build (`harness/README.md`).
2. Start from a clean copy of `main`, not the main checkout, which can be on an old branch. Copy `app/Secrets.xcconfig` in: without it the build sends no analytics.
3. Raise `CURRENT_PROJECT_VERSION` in all four targets. App Store Connect refuses a number it has seen. The first build is 0.1 (1).
4. Check that it builds, with no signing:

   ```
   xcodebuild archive -project app/Evergreen.xcodeproj -scheme Evergreen -configuration Release -destination 'generic/platform=iOS' -archivePath /tmp/Evergreen.xcarchive CODE_SIGNING_ALLOWED=NO
   ```
5. In Xcode: Product → Archive, then Distribute App → TestFlight & App Store. Xcode signs it and switches push notifications to production.
6. Processing takes Apple a few minutes. `ITSAppUsesNonExemptEncryption` is already NO, so it doesn't ask about encryption: the app uses only HTTPS and hashing. Change it if that ever stops being true.

## Check it yourself before inviting anyone

On your own iPhone and Watch, with the TestFlight build:

- [ ] A fresh install ends on your own week, not a demo one. The demo button isn't there.
- [ ] Close the app, lock the iPhone and finish a Watch workout. Open the app: the week is unchanged and the workout counts.
- [ ] Close the app, lock the iPhone and tap "Not today" on a reminder. Open the app: that workout shows as skipped.
- [ ] "Not today" on the Watch, with the iPhone nearby and then out of reach.
- [ ] Rate a workout from the Lock Screen. The rating shows in Apple Health after the app is opened.
- [ ] Two days later, `harness/scripts/outcomes.py` shows your planned workouts.

## What to Test (paste into TestFlight)

> Thanks for trying Evergreen. It plans your training around your real week and adjusts it as it learns about you.
>
> Please allow Apple Health and Calendar when it asks. Without Health it can't see that you did a workout. If you're new to training, it starts you with two short walks a week.
>
> Over the next two weeks:
> • Do your workouts as normal, and tell it how hard they felt.
> • When one doesn't suit you, tap it and change it: shorter, easier, another time or not today.
> • If it asks whether that's usual, answer honestly. Then see whether the following week fits better.
>
> Tell us when a plan feels wrong, when it changes something you didn't expect, and anything confusing. A screenshot helps: take one, tap Done, then Share Beta Feedback.
>
> Evergreen suggests training changes. It isn't medical advice; see a physio or doctor for pain or injury. Purchases are demos: nothing is ever charged.

## For Apple's review (external testers only)

> Evergreen reads workouts, heart rate, sleep, resting heart rate and heart rate variability from Apple Health to plan a week of training, and writes one thing back: how hard a workout felt, when the person says so. There is no account or login. With no workouts in Apple Health, the app plans two short walks, so every screen can be reviewed without any data. Purchases shown in the app are demonstrations and charge nothing. Privacy policy: https://evergreenwellness.app/privacy
