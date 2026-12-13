import Foundation

/// The one way the phone calls the harness (eng review D2 task E4, and D7
/// task E9): this install's device token as a bearer header, on every route.
/// On a 401 it registers again once and retries.
enum HarnessRequest {
    /// How a request reaches the network; tests pass a fake (eng review D3, task E3).
    typealias Transport = @Sendable (URLRequest) async throws -> (Data, URLResponse)

    static let urlSession: Transport = { try await URLSession.shared.data(for: $0) }

    /// The answer and its status. Throws when the network fails or this install can't get a
    /// device token (offline, or over the cap); then the request, which may hold health data,
    /// isn't sent at all.
    static func send(_ request: URLRequest, baseURL: URL, user: String,
                     transport: Transport = urlSession, auth: DeviceAuth = .shared) async throws -> (Data, Int) {
        guard let token = await auth.token(baseURL: baseURL, user: user) else {
            throw URLError(.userAuthenticationRequired)
        }
        let answer = try await attempt(request, token: token, transport: transport)
        guard answer.1 == 401 else { return answer }
        await auth.forget(token, baseURL: baseURL)
        guard let renewed = await auth.token(baseURL: baseURL, user: user) else { return answer }
        return try await attempt(request, token: renewed, transport: transport)
    }

    private static func attempt(_ request: URLRequest, token: String, transport: Transport) async throws -> (Data, Int) {
        var request = request
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        let (data, response) = try await transport(request)
        return (data, (response as? HTTPURLResponse)?.statusCode ?? 0)
    }
}
