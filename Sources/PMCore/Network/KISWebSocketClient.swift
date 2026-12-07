import Foundation

// === SECTION: TRANSPORT ===

/// WS 연결 1개(소켓 1개)의 송수신 계약. 실구현 = URLSessionWebSocketTask 래핑, 테스트 = 가짜 주입.
/// handshake 실패·절단은 send/receive의 throw로 드러난다.
public protocol KISWebSocketConnection: AnyObject, Sendable {
    func send(_ text: String) async throws
    /// 다음 메시지 1건(텍스트). 절단되거나 close() 되면 throw.
    func receive() async throws -> String
    func close()
}

/// 연결 시도마다 새 연결 1개를 만든다.
public typealias KISWebSocketConnector = @Sendable () -> KISWebSocketConnection

/// 실구현: URLSessionWebSocketTask. 생성 즉시 resume(송신은 handshake 완료까지 대기열).
public final class URLSessionKISWebSocketConnection: KISWebSocketConnection, @unchecked Sendable {
    private let task: URLSessionWebSocketTask

    public init(session: URLSession, url: URL) {
        task = session.webSocketTask(with: url)
        task.resume()
    }

    public func send(_ text: String) async throws {
        try await task.send(.string(text))
    }

    public func receive() async throws -> String {
        switch try await task.receive() {
        case .string(let s): return s
        case .data(let d): return String(data: d, encoding: .utf8) ?? ""
        @unknown default: return ""
        }
    }

    public func close() {
        task.cancel(with: .goingAway, reason: nil)
    }
}

// === SECTION: RECONNECT_POLICY ===

/// 재연결 대기·상한 정책(값 타입 — 순수 함수, 테스트 주입).
public struct KISReconnectPolicy: Sendable {
    /// 1회째 실패 뒤 대기(초). 이후 2배씩.
    public var baseDelay: TimeInterval
    /// 대기 상한(초).
    public var maxDelay: TimeInterval
    /// 대기 흔들기 비율(0.2 = ±20%). 동시 재접속 몰림 완화.
    public var jitter: Double
    /// 연속 실패가 이 횟수에 닿으면 루프를 멈추고 `.gaveUp`을 방출한다.
    public var maxConsecutiveFailures: Int
    /// 구독 성공 후 이 시간(초) 이상 유지된 연결이 끊기면 실패 계수를 1로 리셋한다(그보다 짧으면 실패로 셈).
    public var stableConnection: TimeInterval

    public init(baseDelay: TimeInterval, maxDelay: TimeInterval, jitter: Double,
                maxConsecutiveFailures: Int, stableConnection: TimeInterval) {
        self.baseDelay = baseDelay
        self.maxDelay = maxDelay
        self.jitter = jitter
        self.maxConsecutiveFailures = maxConsecutiveFailures
        self.stableConnection = stableConnection
    }

    /// 표준: 2·4·8·16·30초(상한) ±20%, 연속 8회 실패에서 정지, 60초 이상 유지된 연결만 안정으로 본다.
    public static let standard = KISReconnectPolicy(
        baseDelay: 2, maxDelay: 30, jitter: 0.2, maxConsecutiveFailures: 8, stableConnection: 60)

    /// n번째 연속 실패 뒤 대기(초). n ≥ 1, random ∈ [0, 1].
    /// 상한을 먼저 적용한 뒤 지터를 곱하고 다시 상한으로 자른다 — 상한 구간(30초)에서도 흔들기가 남는다(24–30초).
    public func delay(afterFailure n: Int, random: Double) -> TimeInterval {
        let exponent = Double(min(max(n, 1) - 1, 30))           // pow 폭주 방지
        let capped = min(baseDelay * pow(2.0, exponent), maxDelay)
        let r = min(max(random, 0), 1)
        let factor = 1 + jitter * (2 * r - 1)
        return min(capped * factor, maxDelay)
    }
}

// === SECTION: CLIENT ===

/// KIS 실시간 체결 구독 WS 클라이언트.
/// 재연결은 `connect()` 1회당 루프 Task 1개가 소유한다(재귀·별도 수신 Task 없음). 취소된 루프는 진행 중인 I/O가
/// 끝나는 대로 상태 변경·재시도·연결 생성 없이 끝나고, 연속 실패 상한에서 `.gaveUp`을 방출하고 멈춘다. 파싱은 KISQuoteParser 위임(경계 규칙 ②③).
/// ⚠️ approval_key 발급 로직은 이 타입 외부(approvalKeyProvider 주입) — 조립 루트(AppDelegate)가 담당.
public actor KISWebSocketClient {

    // === SECTION: EVENT_ENUM ===

    /// QuoteService 계약 경계.
    public enum Event: Sendable {
        case connected
        case disconnected
        /// 연속 실패 상한 도달 — 루프 정지. 다시 `connect()`해야 재개한다.
        case gaveUp
        case quote(code: String, quote: Quote)
    }

    /// approval_key 발급 클로저. 연결 시도마다 1회 호출(KIS 호출마다 새 키 발급, 별도 제한 미관측).
    public typealias ApprovalKeyProvider = @Sendable () async throws -> String

    // === SECTION: STATE_FIELDS ===

    private let connector: KISWebSocketConnector
    private let approvalKeyProvider: ApprovalKeyProvider
    private let policy: KISReconnectPolicy
    private let random: @Sendable () -> Double

    private var loop: Task<Void, Never>?
    /// connect/disconnect마다 +1. 옛 루프는 자기 세대가 아니면 상태를 건드리지 않고 끝난다.
    private var generation = 0
    private var connection: KISWebSocketConnection?
    private var subscribed: Set<String> = []
    /// 마지막으로 방출한 연결 상태(.connected=true / .disconnected=false). 같은 끊김 연속 방출 방지.
    private var lastEmittedConnected: Bool?

    /// 누적 연결 시도 수(진단·테스트 관측용).
    public private(set) var attemptCount = 0
    /// 현재 세대의 재연결 루프가 있는지(진단·테스트 관측용). 취소된 옛 루프는 진행 중인 I/O가 끝나는 대로
    /// 상태 변경·재시도·연결 생성 없이 끝나며 여기에 세지 않는다.
    public var isLoopActive: Bool { loop != nil }

    public let events: AsyncStream<Event>
    private let emit: AsyncStream<Event>.Continuation
    /// 테스트 seam: 방출 순간(yield 직전 · actor 위 동기)에 호출. 운영 init 은 nil.
    private let onEmit: (@Sendable (Event) -> Void)?

    // === SECTION: INIT ===

    public init(session: URLSession = .shared,
                url: URL = KISEnvironment.webSocketURL,
                policy: KISReconnectPolicy = .standard,
                approvalKeyProvider: @escaping ApprovalKeyProvider) {
        // ⚠️ 평문 ws — Info.plist ATS 예외(ops.koreainvestment.com) 필요(T9).
        self.init(connector: { URLSessionKISWebSocketConnection(session: session, url: url) },
                  policy: policy,
                  random: { Double.random(in: 0...1) },
                  approvalKeyProvider: approvalKeyProvider)
    }

    /// 테스트 seam: 전송·정책·난수·방출 관측 주입.
    public init(connector: @escaping KISWebSocketConnector,
                policy: KISReconnectPolicy,
                random: @escaping @Sendable () -> Double,
                approvalKeyProvider: @escaping ApprovalKeyProvider,
                onEmit: (@Sendable (Event) -> Void)? = nil) {
        self.onEmit = onEmit
        self.connector = connector
        self.policy = policy
        self.random = random
        self.approvalKeyProvider = approvalKeyProvider
        var cont: AsyncStream<Event>.Continuation!
        // makeStream은 macOS 14+ — 클로저 패턴으로 macOS 13 호환
        self.events = AsyncStream<Event> { cont = $0 }
        self.emit = cont
    }

    // === SECTION: CONNECTION ===

    /// 모든 이벤트 방출의 단일 경로(방출 순간 관측 seam 포함).
    private func publish(_ event: Event) {
        onEmit?(event)
        emit.yield(event)
    }

    /// 재연결 루프 (재)시작. 기존 루프·소켓은 정리하고 새 루프 1개만 남긴다(호출 횟수와 무관하게 활성 루프 ≤ 1).
    /// 새로고침이 죽은 소켓을 새 소켓으로 갈아끼우는 경로이기도 하다.
    public func connect(codes: Set<String> = []) {
        subscribed = codes
        tearDown()
        let gen = generation
        loop = Task { await self.runLoop(gen) }
    }

    /// 활성 구독 집합 교체. 연결이 있으면 추가분 subscribe·제거분 unsubscribe envelope 전송,
    /// 없으면 다음 연결 시도에서 집합 전체를 구독한다.
    public func setSubscriptions(_ codes: Set<String>) {
        let added = codes.subtracting(subscribed)
        let removed = subscribed.subtracting(codes)
        subscribed = codes
        guard let conn = connection, !(added.isEmpty && removed.isEmpty) else { return }
        let gen = generation
        Task { await self.sendSubscriptionChange(added: added, removed: removed, conn: conn, gen: gen) }
    }

    /// 루프·소켓 정리. 이벤트는 방출하지 않는다.
    public func disconnect() {
        tearDown()
    }

    private func tearDown() {
        generation += 1
        loop?.cancel(); loop = nil
        connection?.close(); connection = nil
    }

    // MARK: - Reconnect loop

    private func isCurrent(_ gen: Int) -> Bool {
        gen == generation && !Task.isCancelled
    }

    private func runLoop(_ gen: Int) async {
        var failures = 0
        while isCurrent(gen) {
            attemptCount += 1
            let outcome = await runConnection(gen)
            // 취소·교체됐으면 아무 상태도 바꾸지 않고 끝낸다(새 루프가 소유권을 가짐).
            guard isCurrent(gen) else { return }

            if lastEmittedConnected != false {
                lastEmittedConnected = false
                publish(.disconnected)
            }

            if outcome.subscribed && outcome.uptime >= policy.stableConnection {
                failures = 1        // 안정 연결 뒤 끊김 = 새 실패 연쇄의 1회째
            } else {
                failures += 1
            }

            if failures >= policy.maxConsecutiveFailures {
                loop = nil
                publish(.gaveUp)
                return
            }

            let delay = policy.delay(afterFailure: failures, random: random())
            do {
                try await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
            } catch {
                return              // 취소 = 종료. 대기를 건너뛰고 재시도하는 경로는 없다.
            }
        }
    }

    private struct ConnectionOutcome {
        var subscribed = false
        var uptime: TimeInterval = 0
    }

    /// 연결 1회: approval 발급 → 소켓 → 구독 envelope → 같은 Task에서 수신 반복. 끊기면 반환한다.
    private func runConnection(_ gen: Int) async -> ConnectionOutcome {
        var outcome = ConnectionOutcome()

        let approvalKey: String
        do {
            approvalKey = try await approvalKeyProvider()
        } catch {
            return outcome
        }
        guard isCurrent(gen) else { return outcome }

        let conn = connector()
        connection = conn
        var subscribedAt: ContinuousClock.Instant?

        do {
            for code in subscribed.sorted() {
                try await conn.send(Self.subscribeEnvelope(approvalKey: approvalKey, code: code, trType: "1"))
                guard isCurrent(gen) else { break }
            }
            while isCurrent(gen) {
                let text = try await conn.receive()
                guard isCurrent(gen) else { break }
                if await handle(text, via: conn), subscribedAt == nil {
                    subscribedAt = .now
                }
            }
        } catch {
            // 절단·handshake 실패 — 아래에서 정리하고 루프가 판단한다.
        }

        conn.close()
        if connection === conn { connection = nil }
        if let at = subscribedAt {
            outcome.subscribed = true
            outcome.uptime = Self.seconds(ContinuousClock.now - at)
        }
        return outcome
    }

    private func sendSubscriptionChange(added: Set<String>, removed: Set<String>,
                                        conn: KISWebSocketConnection, gen: Int) async {
        // 교체·해제된 연결로는 발급도 송신도 하지 않는다(송신마다 재확인 — Q-1 F-02).
        func stillCurrent() -> Bool { gen == generation && connection === conn }
        guard stillCurrent() else { return }
        let changes = added.sorted().map { ($0, "1") } + removed.sorted().map { ($0, "2") }
        do {
            let approvalKey = try await approvalKeyProvider()
            for (code, trType) in changes {
                guard stillCurrent() else { return }
                try await conn.send(Self.subscribeEnvelope(approvalKey: approvalKey, code: code, trType: trType))
            }
        } catch {
            // 실패는 무시: 연결이 죽었다면 수신이 끊김을 감지하고, 재연결 시 subscribed 전체를 구독한다.
        }
    }

    // === SECTION: RECEIVER ===

    /// 수신 메시지 1건 처리. 구독 성공 응답이면 true.
    private func handle(_ text: String, via conn: KISWebSocketConnection) async -> Bool {
        if text.hasPrefix("{") {
            // JSON 제어 응답(구독 확인 / PINGPONG)
            return await handleJSON(text, via: conn)
        }
        // raw 체결 프레임: `암호화flag|tr_id|건수|본문`
        handleRaw(text)
        return false
    }

    private func handleJSON(_ text: String, via conn: KISWebSocketConnection) async -> Bool {
        guard let json = Self.decodeJSON(text),
              let header = json["header"] as? [String: Any],
              let trID = header["tr_id"] as? String
        else { return false }

        switch trID {
        case "PINGPONG":
            // keep-alive: 동일 메시지 echo 회신(미회신 시 서버 절단 추정). 실패하면 다음 receive가 절단을 알린다.
            try? await conn.send(text)
            return false

        case "H0STCNT0":
            // 구독 응답 — SUBSCRIBE SUCCESS 시 .connected emit
            let body = json["body"] as? [String: Any]
            let rt = (body?["rt_cd"] as? String) ?? ""
            guard rt == "0" else { return false }
            lastEmittedConnected = true
            publish(.connected)
            return true

        default:
            return false
        }
    }

    private func handleRaw(_ text: String) {
        // raw 형식: `암호화flag|tr_id|건수|본문` (실측 API_SPEC.md §H0STCNT0)
        let parts = text.components(separatedBy: "|")
        guard parts.count >= 4 else { return }
        // parts[0]=flag(0=평문) parts[1]=tr_id parts[2]=건수 parts[3]=본문
        guard parts[1] == "H0STCNT0" else { return }
        guard let count = Int(parts[2].trimmingCharacters(in: .whitespaces)), count > 0 else { return }
        let body = parts[3]

        // 파싱 위임: KISQuoteParser.parseExecutionChunked(경계 규칙 ②③)
        let records = KISQuoteParser.parseExecutionChunked(body: body, count: count)
        // 길이 불일치(46 배수 아님) 시 KISQuoteParser가 빈 배열 반환 — 해당 메시지 drop.
        for record in records {
            publish(.quote(code: record.code, quote: record.quote))
        }
    }

    // MARK: - Helpers

    static func subscribeEnvelope(approvalKey: String, code: String, trType: String) throws -> String {
        let envelope: [String: Any] = [
            "header": [
                "approval_key": approvalKey,
                "custtype": "P",
                "tr_type": trType,          // "1"=구독 "2"=해지
                "content-type": "utf-8",
            ],
            "body": ["input": ["tr_id": "H0STCNT0", "tr_key": code]],
        ]
        let data = try JSONSerialization.data(withJSONObject: envelope)
        return String(decoding: data, as: UTF8.self)
    }

    private static func decodeJSON(_ text: String) -> [String: Any]? {
        guard let d = text.data(using: .utf8) else { return nil }
        return (try? JSONSerialization.jsonObject(with: d)) as? [String: Any]
    }

    private static func seconds(_ d: Duration) -> TimeInterval {
        let c = d.components
        return TimeInterval(c.seconds) + TimeInterval(c.attoseconds) / 1e18
    }
}
