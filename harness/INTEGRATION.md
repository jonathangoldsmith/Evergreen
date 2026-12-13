# Connecting the app to the harness (for Jonathan)

The harness picks Jordan's shoes from real web research and returns the app's own `Purchase` shape. The app stays the agent's hands: Swift keeps approval (Order it / Not now / Cancel order), action ids, folding, break-in runs and the calendar. About 30 minutes of Swift.

**Base URL:** `https://api.evergreenwellness.app`
**Sign-in:** every call carries this install's own device token (`HarnessRequest.send`, section 2). The app has no shared secret: anyone who has the app can read what's inside it. The harness's `HARNESS_SECRET` is for scripts and admin only ([README](README.md#who-may-call-what)).

## 1. Settings (Settings.bundle/Root.plist)

One text field next to `evidence_url`: `recommend_url`, empty for the deployed harness, or another one such as `http://localhost:8000`.

Leave `harness_url` empty: it swaps the *whole* agent. Set `evidence_url` to the same base URL to get live Senso passages in the day-pass beat too.

## 2. Sign in, and RecommendClient.swift

`HarnessRequest.send(request, baseURL:, user:)` signs any request:

1. `DeviceAuth` reads the token from the Keychain. A fresh install has none, so it calls `POST /devices {"user": "usr_…"}` (no secret, `DeviceIdentity.userId`) and keeps the `token` it gets. There's one token per harness, so trying a local one doesn't lose the deployed one's.
2. The request goes out with `Authorization: Bearer <token>`. Without a token it isn't sent.
3. On a 401 (the harness lost the device, or the person deleted their data) it registers again and retries once.

Registering answers 409 for a user who already has a device and 429 past the cap per IP.

```swift
struct RecommendClient: Sendable {
    let baseURL: URL
    var user = DeviceIdentity.userId
    static let timeout: TimeInterval = 6   // the harness answers within 5 s or falls back itself

    static func configured() -> RecommendClient? {
        let d = UserDefaults.standard
        let raw = d.string(forKey: "recommend_url")?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        guard let url = raw.isEmpty ? defaultURL : URL(string: raw), url.scheme?.hasPrefix("http") == true else { return nil }
        return RecommendClient(baseURL: url)
    }

    private struct Request: Encodable {
        struct Shoes: Encodable { var boughtOn: String; var startMiles: Int }
        var persona: String; var now: Date; var shoes: Shoes; var raceDate: String; var mandate: [Mandate]
    }
    struct Response: Decodable { var purchase: Purchase?; var live: Bool; var source: String }

    /// The harness's pick, or nil on any failure or timeout (the caller keeps its own pick).
    func shoes(persona: String, now: Date, boughtOn: Date, startMiles: Int, raceDate: Date,
               mandate: [Mandate], cal: Calendar) async -> Purchase? {
        func day(_ d: Date) -> String {
            let c = cal.dateComponents([.year, .month, .day], from: d)
            return String(format: "%04d-%02d-%02d", c.year!, c.month!, c.day!)
        }
        var request = URLRequest(url: baseURL.appending(path: "shoes/recommend"), timeoutInterval: Self.timeout)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        do {
            request.httpBody = try JSONEncoder.contract.encode(Request(
                persona: persona, now: now, shoes: .init(boughtOn: day(boughtOn), startMiles: startMiles),
                raceDate: day(raceDate), mandate: mandate))
            let (data, status) = try await HarnessRequest.send(request, baseURL: baseURL, user: user)
            guard (200..<300).contains(status) else { return nil }
            return try JSONDecoder.contract.decode(Response.self, from: data).purchase
        } catch {
            return nil
        }
    }
}
```

`boughtOn` and `raceDate` are local calendar days (`YYYY-MM-DD`); `now` is the demo clock as ISO 8601 (`JSONEncoder.contract` already does that). Use the person's calendar, not UTC, for the days.

## 3. Hook it into `shoesPurchase` (StandInAgent+Purchases.swift)

At the top of `shoesPurchase(...)`, before the hard-coded listings:

```swift
if let client = RecommendClient.configured(),
   var picked = await client.shoes(persona: s.persona, now: s.now, boughtOn: boughtOn,
                                   startMiles: demo.shoesStartMiles ?? 0, raceDate: raceDate,
                                   mandate: mandate, cal: cal) {
    picked.id = id                 // keep Swift's stable id: shoes-<boughtOn>
    return picked                  // status already follows the mandate ($ over limit → awaitingApproval)
}
// …otherwise fall through to the current hard-coded pick
```

`shoesPurchase` needs `s.persona`, `boughtOn`, `raceDate` and `demo.shoesStartMiles` passed in; they're all available in `shoesActions`. Everything after this stays as it is: the `purchase-<id>` action, Order it → bought + break-in runs (they use `options.first?.arrives`, which the harness sets), Not now, Cancel order.

The trigger stays Swift's (`shoeMiles ≥ 375` and race within 14 days). If the harness says the pair is fresh it returns no `purchase`, and the client returns nil, so Swift's own pick runs. That's fine for the demo preset (the harness also reads 390 miles there).

## 4. What comes back

```json
{
  "condition": {"km": 628.4, "miles": 390, "percentLife": 97, "status": "replace", "why": "..."},
  "purchase": {
    "id": "shoes-2026-10-22",
    "item": "New Balance Fresh Foam X 1080 v15",
    "merchant": "Demo store, no charge",
    "amountCents": 17000,
    "status": "awaitingApproval",
    "rule": {"id": "ask-first", "text": "Ask me before buying anything else."},
    "noticed": "Your shoes hit 390 miles (97% of their life). Race day is in 9 days. Your high mileage ...",
    "evidence": [{"source": "Running shoe care guide", "passage": "..."},
                 {"source": "Jordan's fit notes", "passage": "..."},
                 {"source": "The Best Running Shoes ... (marathonhandbook.com)", "passage": "..."}],
    "evidenceLive": true,
    "options": [{"name": "New Balance Fresh Foam X 1080 v15", "amountCents": 17000, "arrives": "2026-11-23T00:00:00-08:00"},
                {"name": "Altra Paradigm 8", "amountCents": 10300, "arrives": "...", "lostBecause": "..."}]
  },
  "live": true, "source": "sie", "candidatesFrom": "web-snapshot"
}
```

- **Shoes:** real models from expert reviews found with Nimble this morning; the review page is the last citation. Prices are list prices from the reviews. Delivery is simulated: every pick ships from the "Demo store, no charge" in 3 days.
- **The Why screen:** expect about 15–25 options: the chosen one, about 3 the model compared, and the rest with rule reasons (toe box not confirmed, low cushioning for long runs, carbon plate). Consider showing the first 4–5 and collapsing the rest.
- **Images:** `purchase.imageUrl` (and `options[].imageUrl`) is a product photo from the web, often WebP, which iOS shows natively. To show it, add `var imageUrl: String? = nil` to `Purchase` and `Purchase.Option` in `Contract.swift` (optional, so old payloads still decode), then on the card: `AsyncImage(url: purchase.imageUrl.flatMap(URL.init)) { $0.resizable().scaledToFit() } placeholder: { Color.clear }.frame(height: 120)`. Swift's own fallback pick has no image, so keep the placeholder empty.
- Unknown JSON keys (`condition`, `profile`, `source`, ...) are fine to ignore; only `purchase` matters.

## 5. Check it

```sh
curl -s https://api.evergreenwellness.app/health      # all true
curl -s -X POST https://api.evergreenwellness.app/warm -H "X-Harness-Secret: $SECRET"
```

In the Simulator: Demo → "Jordan: shoes near 400 mi". The card should show the harness's shoe, and Why this pair should show live citations including a review site. Turn Wi-Fi off and repeat: Swift's own Pacer 9 should appear, so the fallback works.

**Before going on stage:** `POST /warm` with the secret, so the first request doesn't wait for a cold model.


## 6. Workout recommendations (optional, after the shoes)

`POST /workouts/recommend` with the same device token returns Jordan's next 7 days as `AgentAction`s you can append like any other action:

```json
{"persona": "jordan", "now": "<demo clock ISO 8601>",
 "shoes": {"boughtOn": "2026-10-22", "startMiles": 267},
 "raceDate": "2026-11-29",
 "newPairArrives": "2026-11-23",
 "busy": [{"start": "...", "end": "..."}]}
```

- `newPairArrives`: send the chosen option's `arrives` date once Order it was tapped; leave it out before.
- `busy`: the same busy times the snapshot already carries.
- Response `actions[]`: `{id, kind: "addWorkout" | "note", title, planItemId, after: {start, end, activityType}, reason, points, createdAt, rules, intensity}`. `rules` is an extra field you can ignore or show on the Why screen. Ids are stable (`wk-<date>-<activity>`), so repeat calls don't duplicate.
- `actions[].intensity`: how hard the session will likely feel, `{effort, word: "easy" | "moderate" | "hard", basedOn, eased}`, or `null` with fewer than 3 past sessions of that activity (and for a race). The rule (the median effort of the same activity in the last 60 days, near the planned length when there are 3 or more) is pinned with the phone's copy by `contract/fixtures/intensity.json`. `eased` is true on a session the plan keeps easy.
- `actions[].evidence`: web citations `{source, passage, url}` for the session's rule; show them on the Why screen.
- `suggestions[]`: up to 2 optional extras from expert guidance, e.g. `{title: "Relaxed strides", minutes: 6, when: "after your Thu run", attachTo: "wk-…", why, source: {title, host, url}, quote, optional: true}`. Show them as "Suggested" (don't book automatically). Fine to ignore for the demo.
- About 1.5 s; `source` is `sie` (model-written reasons) or `rules` (template reasons).


## 7. Send the phone's memory (health data → memory → recommendations)

`MemoryEngine` already rolls the person's health snapshot into memory after every tick. Send that memory with both requests so the harness plans from the phone's own memory instead of its bundled copy:

```json
"memory": {
  "plannerText": "<memoryPlannerText's text>",
  "facts": [{"text": "Fixed slot among recognised activities: running on Tue between 18:00 and 19:00, in 3 of the last 4 weeks.", "kind": "regularity"}]
}
```

- `plannerText`: call the bundle's `memoryPlannerText` (memory-agent/docs/PHONE.md) after the roll.
- `facts`: the fact lines from the `profile` and `rolling` files (`text`, and `kind` if you have it; the harness infers it otherwise).
- The app sends `memory` with `/workouts/recommend` (the Next 7 days preview; `/shoes/recommend` gets none yet) for anyone, demo people included, only with uploads allowed. Its `facts` are the `profile` and `rolling` lines `plannerText` shows, without a `kind`, plus one `preference` line per answer the person gave, since `plannerText` only counts them: a usual time ("Declined 1 run suggested for Wed 07:00 as too early, moved to 08:30 (recommendation rec_…)"), a length (", cut to 25 min"), kept easy (", kept easy") or left off (", left off"). The harness applies them as `workouts.py` builds each session (`usual_times`, `learned_answers`): a usual time moves that weekday and hour's session; a length, kept easy or left off covers that weekday's session of that activity, cutting it to at most that length, giving it effort at most 4 with a "→ easy" tag, or leaving it out. `contract/fixtures/preferences.json` pins this copy against the phone's rule.
- Both routes return `memorySource: "phone"` when they used it, `"bundled"` when they fell back. Fixed slots set the week plan's session times; load, sleep and resting-HR facts go into the reasons and the shoe pick's runner description.
- Shoe wear still reads per-run distances from the persona data, because memory holds counts and minutes, not mileage.


## 8. Age check before purchases (Persona)

When the harness has a Persona key, `/shoes/recommend` returns `identity: {required: true, verified: false, ...}` and keeps the purchase `awaitingApproval`. To unlock:

1. `POST /verify/start {}` with the device token → `{sessionToken, claimType, sandbox}`. The check is about the device's own person, so leave `persona` out (another one is a 403).
2. Open Persona's Relay flow with `sessionToken`: Persona's iOS SDK, or their hosted Relay page in an `SFSafariViewController`. In sandbox you can skip this step for the demo; the claim still passes.
3. When it closes, `POST /verify/check {}` → `{verified: true, method: "document_selfie", ...}`.
4. Tick again, with `user` in the `/shoes/recommend` request: purchases now follow the mandate. (Without `user`, a demo persona's own check counts, and only the shared secret can set that one.) Show "Verified 18+ by Persona" on the Why screen (`identity.verified`, `identity.method`).

`GET /verify/status` reads the state at any time. Only the yes/no claim is stored.


## 9. A real person's own week (Apple Health)

For the person's own week (`persona: "me"`), the app sends two more fields with `/workouts/recommend` (and `/shoes/recommend` when it has their shoes):

```json
"user": "usr_0123456789abcdef",
"history": {
  "workouts": [{"activityType": "Running", "start": "2026-11-17T19:00:00-08:00", "end": "2026-11-17T19:40:00-08:00",
                "avgHeartRate": 150, "distanceKm": 6.67, "indoor": false, "effort": 5, "ratedBy": "person"}],
  "daily": [{"date": "2026-11-19", "sleepMin": 452, "restingHeartRate": 51.5}]
}
```

- `user` is `DeviceIdentity.userId`; `history` is `HistoryPayload` built from `HealthReader`'s last read (60 days of workouts, 28 days of sleep and resting heart rate).
- `effort` (1 to 10) and `ratedBy` are present when the workout has a score: `"person"` for the person's own rating (in Apple Health or answered in Evergreen, which wins), `"apple"` for Apple's estimate. Without a score the harness estimates effort from `avgHeartRate` on the same Apple-style scale.
- The harness keeps the latest history for `user`; later calls without `history` plan from that (`historySource: "stored"`).
- "Your data" on Today reads `GET /users/{user}` and erases with `DELETE /users/{user}`.

