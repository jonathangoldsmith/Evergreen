import Foundation

/// Asks the harness's `POST /evidence` for Senso's cited passages behind a
/// purchase. The Senso key stays on the harness; the phone sends a query and
/// the harness's shared secret (the route spends Senso credits, so it's not open).
/// Any failure, or no answer within 3 seconds, means the caller falls back to
/// the bundled passages marked "cached" (eng review D4).
struct EvidenceClient: Sendable {
    let baseURL: URL
    let secret: String

    static let timeout: TimeInterval = 3

    /// The evidence URL from the app's page in iOS Settings (empty means none),
    /// plus the same shared secret `RecommendClient` uses.
    static func configured(defaults: UserDefaults = .standard, bundle: Bundle = .main) -> EvidenceClient? {
        let raw = defaults.string(forKey: "evidence_url")?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        guard let url = URL(string: raw), url.scheme?.hasPrefix("http") == true,
              let secret = RecommendClient.sharedSecret(defaults: defaults, bundle: bundle) else { return nil }
        return EvidenceClient(baseURL: url, secret: secret)
    }

    private struct Request: Encodable {
        var purchaseKind: String
        var query: String
    }

    private struct Response: Decodable {
        var evidence: [Purchase.Evidence]
        var live: Bool
    }

    /// Live passages, or nil when the harness, Senso or the network can't answer in time.
    func passages(kind: String, query: String) async -> [Purchase.Evidence]? {
        var request = URLRequest(url: baseURL.appending(path: "evidence"), timeoutInterval: Self.timeout)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(secret, forHTTPHeaderField: "X-Harness-Secret")
        do {
            request.httpBody = try JSONEncoder.contract.encode(Request(purchaseKind: kind, query: query))
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else { return nil }
            let answer = try JSONDecoder.contract.decode(Response.self, from: data)
            return answer.live && !answer.evidence.isEmpty ? answer.evidence : nil
        } catch {
            return nil
        }
    }
}
