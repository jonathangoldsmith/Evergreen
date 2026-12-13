import Foundation

/// Asks the harness's `POST /workouts/recommend` for the person's next 7 days
/// (harness/INTEGRATION.md, section 6): sessions from their usual week and
/// memory, sized to their training load, sleep and resting heart rate, shoe
/// wear and race taper, each with a reason and citations, plus optional
/// suggestions. Read-only in the app: nothing here touches the plan or the
/// calendar. Uses the same harness URL as `RecommendClient`; every request
/// carries this install's device token, which a real person's id must match (T12).
struct PlannerClient: Sendable {
    let baseURL: URL
    /// Whose device token signs the request: this install's anonymous id, for a demo person too.
    var user = DeviceIdentity.userId
    /// The network and the device token; tests pass fakes.
    var transport: HarnessRequest.Transport = HarnessRequest.urlSession
    var auth: DeviceAuth = .shared

    /// The planner answers in about 2 seconds; model-written reasons can take longer.
    static let timeout: TimeInterval = 12

    static func configured() -> PlannerClient? {
        RecommendClient.configured().map { PlannerClient(baseURL: $0.baseURL) }
    }

    struct Request: Encodable, Equatable {
        struct Shoes: Encodable, Equatable {
            var boughtOn: String
            var startMiles: Int
        }

        var persona: String
        /// The demo clock with the person's UTC offset.
        var now: String
        var shoes: Shoes?
        /// The new pair's arrival day, once an order is placed.
        var newPairArrives: String?
        var raceDate: String?
        var busy: [Busy]
        /// For a real person: this install's anonymous id and their Apple Health history.
        var user: String? = nil
        var history: HistoryPayload? = nil
        /// The phone's memory (D12, D18): `memoryPlannerText`'s text and, as facts, the usual-time lines it
        /// only counts. Sent for anyone with uploads allowed; it replaces the harness's bundled copy.
        var memory: Memory? = nil

        struct Memory: Encodable, Equatable {
            struct Fact: Encodable, Equatable { var text: String; var kind: String? }
            var plannerText: String
            var facts: [Fact]
        }
    }

    enum Failure: Error, Equatable {
        case unreachable
        case refused(status: Int)
        case unreadable
    }

    /// The request for a person's state. Days are local calendar days, like `RecommendClient`'s.
    static func request(
        persona: String, now: Date, demo: DemoConditions?, newPairArrives: Date?, busy: [Busy], cal: Calendar
    ) -> Request {
        var shoes: Request.Shoes?
        if let boughtOn = demo?.shoesBoughtOn {
            shoes = .init(boughtOn: RecommendClient.day(boughtOn, cal), startMiles: demo?.shoesStartMiles ?? 0)
        }
        return Request(
            persona: persona,
            now: RecommendClient.instant(now, cal),
            shoes: shoes,
            newPairArrives: newPairArrives.map { RecommendClient.day($0, cal) },
            raceDate: demo?.raceDate.map { RecommendClient.day($0, cal) },
            busy: busy
        )
    }

    func week(_ body: Request) async throws(Failure) -> WeekPlan {
        var request = URLRequest(url: baseURL.appending(path: "workouts/recommend"), timeoutInterval: Self.timeout)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        let data: Data
        do {
            request.httpBody = try JSONEncoder.contract.encode(body)
            let (answer, status) = try await HarnessRequest.send(request, baseURL: baseURL, user: user,
                                                                 transport: transport, auth: auth)
            if !(200..<300).contains(status) {
                throw Failure.refused(status: status)
            }
            data = answer
        } catch let failure as Failure {
            throw failure
        } catch {
            throw .unreachable
        }
        do {
            return try JSONDecoder.contract.decode(WeekPlan.self, from: data)
        } catch {
            throw .unreadable
        }
    }
}
