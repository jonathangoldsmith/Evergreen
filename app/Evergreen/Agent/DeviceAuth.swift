import Foundation

/// This install's own harness token (eng review D7, task E9), the app's only
/// credential: it carries no shared secret. Registered once (`POST /devices`,
/// open and capped per IP), kept in the Keychain, and sent as a bearer token on
/// every harness call.
actor DeviceAuth {
    static let shared = DeviceAuth()

    private let account: String
    private let transport: HarnessRequest.Transport
    private var registering: [String: Task<String?, Never>] = [:]

    /// The app's one token by default; tests use their own Keychain account and
    /// a fake transport (eng review D3, task E3).
    init(account: String = "harness_device_token", transport: @escaping HarnessRequest.Transport = HarnessRequest.urlSession) {
        self.account = account
        self.transport = transport
    }

    /// The saved token, or a new one from the harness; nil if it can't register.
    func token(baseURL: URL, user: String) async -> String? {
        let item = item(for: baseURL)
        if let saved = item.read() { return saved }
        if let running = registering[item.account] { return await running.value }
        let transport = transport
        let task = Task { await Self.register(baseURL: baseURL, user: user, transport: transport) }
        registering[item.account] = task
        let token = await task.value
        registering[item.account] = nil
        if let token { item.write(token) }
        return token
    }

    /// After a 401 for `refused`: the harness lost the device (a cold start without the database, or
    /// a DELETE). Keeps a token another call has renewed since, because a user registers only once.
    func forget(_ refused: String, baseURL: URL) {
        let item = item(for: baseURL)
        if item.read() == refused { item.delete() }
    }

    /// One token per harness: trying a local one (the Shoes URL in Settings) keeps the deployed
    /// harness's, which couldn't be registered a second time.
    private func item(for baseURL: URL) -> KeychainItem {
        let host = baseURL.host() ?? ""
        guard host != RecommendClient.defaultURL.host() else { return KeychainItem(account: account) }
        return KeychainItem(account: "\(account)@\(host):\(baseURL.port ?? 0)")
    }

    private static func register(baseURL: URL, user: String, transport: HarnessRequest.Transport) async -> String? {
        var request = URLRequest(url: baseURL.appending(path: "devices"), timeoutInterval: 10)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try? JSONEncoder().encode(["user": user])
        guard let (data, response) = try? await transport(request),
              (response as? HTTPURLResponse)?.statusCode == 200,
              let answer = try? JSONDecoder().decode([String: String].self, from: data)
        else { return nil }
        return answer["token"]
    }
}
