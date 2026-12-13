import Foundation
import Testing
@testable import Evergreen

/// `POST /evidence` spends Senso credits, so the harness wants this install's
/// device token: the client is off without a URL and signs when on. No network.
struct EvidenceClientTests {
    @Test func aURLTurnsItOn() {
        #expect(EvidenceClient.configured(defaults: RecommendClientTests.defaults([:])) == nil)
        #expect(EvidenceClient.configured(defaults: RecommendClientTests.defaults(["evidence_url": " https://example.com "]))?
            .baseURL.absoluteString == "https://example.com")
    }

    @Test func passagesAreAskedForWithTheDeviceToken() async throws {
        let harness = UserDataClientTests.FakeHarness([
            "POST /devices": [(200, #"{"token":"tok-1"}"#)],
            "POST /evidence": [(200, #"{"evidence":[{"source":"Guide","passage":"Replace them."}],"live":true}"#)],
        ])
        let transport: HarnessRequest.Transport = { try await harness.handle($0) }
        let auth = DeviceAuth(account: "test-\(UUID().uuidString)", transport: transport)
        defer { Task { await auth.forget("tok-1", baseURL: UserDataClientTests.base) } }
        let client = EvidenceClient(baseURL: UserDataClientTests.base, user: UserDataClientTests.user,
                                    transport: transport, auth: auth)
        #expect(await client.passages(kind: "shoes", query: "x")?.first?.source == "Guide")
        let sent = try #require(await harness.requests("POST /evidence").first)
        #expect(sent.value(forHTTPHeaderField: "Authorization") == "Bearer tok-1")
        #expect(sent.value(forHTTPHeaderField: "X-Harness-Secret") == nil)
    }
}
