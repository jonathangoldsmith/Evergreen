import Foundation
import Testing
@testable import Evergreen

/// `POST /evidence` spends Senso credits, so the harness wants the shared
/// secret: the client is off without one and carries it when on. No network.
struct EvidenceClientTests {
    @Test func offWithoutAURLOrASecret() {
        let bare = RecommendClientTests.bare
        #expect(EvidenceClient.configured(defaults: RecommendClientTests.defaults([:]), bundle: bare) == nil)
        #expect(EvidenceClient.configured(
            defaults: RecommendClientTests.defaults(["evidence_url": "https://example.com"]), bundle: bare) == nil)
        #expect(EvidenceClient.configured(
            defaults: RecommendClientTests.defaults(["harness_secret": "s3cret"]), bundle: bare) == nil)
    }

    @Test func aURLAndASecretTurnItOn() throws {
        let client = try #require(EvidenceClient.configured(
            defaults: RecommendClientTests.defaults(["evidence_url": " https://example.com ",
                                                     "harness_secret": " s3cret "]),
            bundle: RecommendClientTests.bare))
        #expect(client.baseURL.absoluteString == "https://example.com")
        #expect(client.secret == "s3cret")
    }
}
