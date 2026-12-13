import Foundation
import Testing
@testable import Evergreen

/// The harness's shoe pick (harness/INTEGRATION.md): when the client is on,
/// what it sends, and that the harness's answer decodes as the app's Purchase.
/// No network.
struct RecommendClientTests {
    static func defaults(_ values: [String: String]) -> UserDefaults {
        let defaults = UserDefaults(suiteName: "recommend-\(UUID().uuidString)")!
        for (key, value) in values { defaults.set(value, forKey: key) }
        return defaults
    }

    @Test func theAppUsesTheDeployedHarnessAndATestRunNone() {
        #expect(RecommendClient.configured(defaults: Self.defaults([:]), isTestRun: false)?.baseURL == RecommendClient.defaultURL)
        #expect(RecommendClient.configured(defaults: Self.defaults([:])) == nil)
    }

    @Test func theSettingsURLWinsAndMustBeHTTP() {
        for isTestRun in [true, false] {
            #expect(RecommendClient.configured(defaults: Self.defaults(["recommend_url": " http://localhost:8000 "]),
                                               isTestRun: isTestRun)?.baseURL.absoluteString == "http://localhost:8000")
            #expect(RecommendClient.configured(defaults: Self.defaults(["recommend_url": "ftp://x"]), isTestRun: isTestRun) == nil)
        }
    }

    /// Anyone who has the app can read its Info.plist and its Settings page.
    @Test func theAppCarriesNoHarnessSecret() throws {
        #expect(Bundle.main.object(forInfoDictionaryKey: "HARNESS_SECRET") == nil)
        let settings = try #require(Bundle.main.url(forResource: "Root", withExtension: "plist", subdirectory: "Settings.bundle"))
        #expect(try !String(decoding: Data(contentsOf: settings), as: UTF8.self).contains("harness_secret"))
    }

    /// Jordan's pick is asked for with this install's device token and no shared secret.
    @Test func thePickIsAskedForWithTheDeviceToken() async throws {
        let harness = UserDataClientTests.FakeHarness(["POST /devices": [(200, #"{"token":"tok-1"}"#)],
                                                       "POST /shoes/recommend": [(200, "{}")]])
        let transport: HarnessRequest.Transport = { try await harness.handle($0) }
        let auth = DeviceAuth(account: "test-\(UUID().uuidString)", transport: transport)
        let client = RecommendClient(baseURL: UserDataClientTests.base, user: UserDataClientTests.user,
                                     transport: transport, auth: auth)
        defer { Task { await auth.forget("tok-1", baseURL: UserDataClientTests.base) } }
        let day = Date(timeIntervalSince1970: 1_795_000_000)
        #expect(await client.shoes(persona: "jordan", now: day, boughtOn: day, startMiles: 267, raceDate: day,
                                   mandate: [], cal: Calendar(identifier: .gregorian)) == nil)
        let sent = try #require(await harness.requests("POST /shoes/recommend").first)
        #expect(sent.value(forHTTPHeaderField: "Authorization") == "Bearer tok-1")
        #expect(sent.value(forHTTPHeaderField: "X-Harness-Secret") == nil)
    }

    /// The harness counts delivery from midnight in `now`'s offset, so the phone
    /// sends local time and local days, not UTC.
    @Test func datesGoOutInThePersonsTimeZone() {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "America/Los_Angeles")!
        let evening = cal.date(from: DateComponents(year: 2026, month: 11, day: 19, hour: 18, minute: 45))!
        #expect(RecommendClient.instant(evening, cal) == "2026-11-19T18:45:00-08:00")
        #expect(RecommendClient.day(evening, cal) == "2026-11-19")
    }

    /// The `purchase` from INTEGRATION.md §4, trimmed: offsets on dates, extra keys ignored.
    @Test func theHarnessAnswerDecodesAsAPurchase() throws {
        let json = """
        {"id": "shoes-2026-10-22", "item": "New Balance Fresh Foam X 1080 v15", "merchant": "Demo store, no charge",
         "amountCents": 17000, "status": "awaitingApproval",
         "rule": {"id": "ask-first", "text": "Ask me before buying anything else."},
         "noticed": "Your shoes hit 390 miles (97% of their life). Race day is in 9 days.",
         "evidence": [{"source": "Running shoe care guide", "passage": "Replace every 300 to 500 miles."}],
         "evidenceLive": true,
         "options": [{"name": "New Balance Fresh Foam X 1080 v15", "amountCents": 17000, "arrives": "2026-11-23T00:00:00-08:00"},
                     {"name": "Altra Paradigm 8", "amountCents": 10300, "arrives": "2026-11-23T00:00:00-08:00",
                      "lostBecause": "Less cushion for long runs"}],
         "extra": "ignored"}
        """
        let purchase = try JSONDecoder.contract.decode(Purchase.self, from: Data(json.utf8))
        #expect(purchase.status == .awaitingApproval)
        #expect(purchase.evidenceLive)
        #expect(purchase.options.count == 2)
        #expect(purchase.options[0].arrives == ISO8601DateFormatter().date(from: "2026-11-23T08:00:00Z"))
        #expect(purchase.options[1].lostBecause == "Less cushion for long runs")
        #expect(purchase.photoURL == nil)
    }

    /// The harness sends a product photo on the purchase and on each option; the pick shows it.
    @Test func theHarnessPhotoComesThrough() throws {
        let json = """
        {"id": "shoes-2026-10-22", "item": "ASICS Gel-Cumulus 27", "merchant": "Demo store, no charge",
         "amountCents": 14000, "status": "awaitingApproval",
         "rule": {"id": "ask-first", "text": "Ask me before buying anything else."},
         "noticed": "Your shoes hit 390 miles.", "evidence": [], "evidenceLive": false,
         "imageUrl": "https://example.com/cumulus.jpeg",
         "options": [{"name": "ASICS Gel-Cumulus 27", "amountCents": 14000, "imageUrl": "https://example.com/cumulus.jpeg"},
                     {"name": "Altra Paradigm 8", "amountCents": 10300, "imageUrl": "https://example.com/paradigm.jpg"}]}
        """
        var purchase = try JSONDecoder.contract.decode(Purchase.self, from: Data(json.utf8))
        #expect(purchase.photoURL?.absoluteString == "https://example.com/cumulus.jpeg")
        #expect(purchase.options[1].imageUrl == "https://example.com/paradigm.jpg")

        // Only the option has one: still shown.
        purchase.imageUrl = nil
        #expect(purchase.photoURL?.absoluteString == "https://example.com/cumulus.jpeg")

        // It survives the app's own storage round trip.
        let again = try JSONDecoder.contract.decode(Purchase.self, from: JSONEncoder.contract.encode(purchase))
        #expect(again.options[0].imageUrl == "https://example.com/cumulus.jpeg")
    }
}
