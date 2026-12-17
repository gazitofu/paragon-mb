너가 수탁 (GPT-6.2-sol) 이다. 하위 위임 · 서브에이전트 · collab 생성 0, 직접 구현한다.
역할 = 한정 수탁 (`~/.codex/AGENTS.md` «한정 수탁»). 이 발주 범위만 집행한다. plan.md status · AC 체크박스 · 다른 태스크 · 커밋은 건드리지 않는다.

# T-05 테스트 작성 — ws-reconnect-loop

## 0. 환경 · 계약
- repo: `/Users/gazitofu/Developer/PARAGON-MB` · 브랜치 `fix/ws-reconnect-loop` (HEAD = 54aa92c 이후 plan 수정 1건 미커밋 가능). 트리에 `versions/ws-reconnect-loop/plan.md` 수정분이 있으면 메인 소유 · 건드리지 말 것.
- 입력 (읽기 전용): `versions/ws-reconnect-loop/plan.md` (§확정안 · §수용 기준 AC-01–12) · 구현 `Sources/PMCore/Network/KISWebSocketClient.swift` · `Sources/PMCore/Network/KISRESTClient.swift` (ThrottleQueue) · `Sources/PMCore/Service/QuoteService.swift` · `App/ViewModels/WatchlistViewModel.swift` · `App/Views/MarketStatusHeader.swift`.
- 수정 허용 경로 (새 파일만): `Tests/PMCoreTests/KISReconnectPolicyTests.swift` · `Tests/PMCoreTests/KISWebSocketClientTests.swift` · `Tests/PMCoreTests/KISWebSocketIntegrationTests.swift` · `Tests/PMCoreTests/ThrottleQueueTests.swift` · `Tests/PMCoreTests/QuoteServiceRealtimeTests.swift` · `Tests/PMCoreTests/Support/FakeWebSocket.swift` · `Tests/AppTests/WatchlistViewModelRealtimeTests.swift` · 결과 파일 `versions/ws-reconnect-loop/orders/T-05-tests.result.md`.
- 제품 코드 (`Sources/` · `App/`) 수정 금지. 구현이 AC 와 어긋나 보이면 고치지 말고 결과 파일 «구현 의심» 절에 근거 (파일:줄 · 재현 테스트 이름) 를 적는다. 그 테스트는 지우지 말고 남긴다.
- 주석 · 문구 · 테스트 메시지는 한국어만 (일본어 가나 금지 · 기존 `WatchlistViewModelRefreshTests.swift` 의 가나 주석은 따라 쓰지 말 것).
- 네트워크 · 패키지 설치 금지. `xcodebuild` 금지 (샌드박스에서 키체인·testmanagerd 접근 불가 · 메인이 실행). 실행 가능한 검사 = `swift build` · `swift test` (SwiftPM · PMCore). 샌드박스 거부로 실패하면 «막힘» 절에 명령과 출력 원문을 적고 넘어간다.
- 결과 파일은 실행기 종료 메시지 파일 (`T-05-tests.last.md`) 과 다르다. 결과 파일에 직접 쓴다.

## 1. 공통 가짜 (`Tests/PMCoreTests/Support/FakeWebSocket.swift`)
`@testable import PMCore`. lock (NSLock) 으로 보호하는 `@unchecked Sendable` 클래스.
- `FakeConnection: KISWebSocketConnection`
  - `enum Script { case failOnSend; case failOnReceive; case deliver([String], end: End) }` · `enum End { case fail; case hangUntilClosed; case failAfter(TimeInterval) }`.
  - `send`: closed 면 throw · `failOnSend` 면 throw · 아니면 `sent` 에 기록.
  - `receive`: closed 면 throw · `failOnReceive` 면 throw · `deliver` 면 메시지를 순서대로 반환하고 소진 뒤 `end` 대로 (`hangUntilClosed` = `close()` 가 불릴 때까지 대기 후 throw · continuation 사용, close 가 먼저 왔으면 즉시 throw · `failAfter(t)` = t 초 sleep 후 throw, 그 사이 close 되면 즉시 throw).
  - `close()`: closed = true · 대기 중 receive 깨움. 여러 번 불려도 안전.
  - 관측: `sent: [String]` · `isClosed`.
- `FakeConnector`: 생성자에 `[FakeConnection.Script]` (차례로 소비 · 마지막 것을 반복). `make() -> KISWebSocketConnection` 은 연결 생성 · `created` 배열 · 생성 시각 (`ContinuousClock.now`) 기록 · `maxConcurrentOpen` (생성 뒤 아직 close 안 된 연결 수의 최댓값) 갱신. `connector: KISWebSocketConnector { { self.make() } }`.
- `FakeApproval`: `calls` 계수 · 호출 시각 기록 · `fail: Bool` (true 면 throw) · 반환값 `"KEY-\(calls)"`. `provider: KISWebSocketClient.ApprovalKeyProvider`.
- `EventRecorder`: `client.events` 를 Task 로 소비해 lock 배열에 기록. `func waitFor(_ predicate:, timeout:) async -> Bool` (5 ms 간격 폴링) · `count(of:)` 헬퍼 (`.connected` · `.disconnected` · `.gaveUp` · `.quote` 구분 · `Event` 는 Equatable 아님 → switch 로 분류).
- 테스트 정책: `KISReconnectPolicy(baseDelay: 0.02, maxDelay: 0.08, jitter: 0, maxConsecutiveFailures: 4, stableConnection: 0.15)` · `random: { 0.5 }`.
- 픽스처 문자열:
  - 구독 성공: `{"header":{"tr_id":"H0STCNT0","tr_key":"005930","encrypt":"N"},"body":{"rt_cd":"0","msg_cd":"OPSP0000","msg1":"SUBSCRIBE SUCCESS"}}`
  - 구독 실패: 같은 꼴 `rt_cd":"1"`.
  - PINGPONG: `{"header":{"tr_id":"PINGPONG","datetime":"20261207130000"}}`
  - 체결 raw 2건: `"0|H0STCNT0|002|" + (rec1 + rec2).joined(separator: "^")` · rec = 46필드 배열 (기본 `"0"`) · [0] 코드 (`005930` · `000660`) · [2] 현재가 · [3] 부호 · [4] 전일대비 (signed) · [5] 등락률. 필드 의미 근거 = `Tests/PMCoreTests/QuoteParsingTests.swift:35–60` · `Sources/PMCore/Network/KISQuoteParser.swift:16`.

## 2. 테스트 항목 (테스트 이름에 AC 번호를 넣는다 · 예 `testAC01_approvalAlwaysFails_stopsAtCap`)
`KISReconnectPolicyTests` (AC-11)
1. 표준 정책 지터 0 (`jitter` 0 으로 복사본) n=1…9 = 2 · 4 · 8 · 16 · 30 · 30 · 30 · 30 · 30.
2. 표준 정책 n=1 random 0 = 1.6 · random 1 = 2.4 · n=5 random 1 = 30 (상한) · n=5 random 0 = 24.
3. n=1000 · n=Int.max → 30 · 유한 (`isFinite`). n=0 · 음수 → n=1 과 같음.

`KISWebSocketClientTests` (AC-01–07 · 각 테스트 끝에 `await client.disconnect()`)
4. AC-01a approval 항상 실패 → `.gaveUp` 1회 대기 (timeout 3 s) · `attemptCount == 4` · `approval.calls == 4` · connector 생성 0 · `isLoopActive == false` · 이어서 0.5 s 대기 후 `attemptCount` 그대로 · `.gaveUp` 여전히 1.
5. AC-01b connector 가 매번 `failOnSend` → 위와 같음 + connector 생성 4 (AC-02 시도당 1) · `maxConcurrentOpen <= 1` · 생성된 연결 전부 `isClosed`.
6. AC-02 `failOnReceive` 반복 → 생성 수 == `attemptCount` == 4 · `maxConcurrentOpen <= 1`.
7. AC-03 `failOnSend` 반복 → 생성 시각 간격 [g1, g2, g3] ≥ [0.02, 0.04, 0.08] − 0.01.
8. AC-04a 폭주: `failOnSend` 반복 · `for _ in 0..<50 { await client.disconnect(); await client.connect(codes: ["005930"]) }` → `.gaveUp` 대기 (timeout 3 s) · `maxConcurrentOpen <= 1` · 마지막 connect 이후 생성 수 ≤ 4 (폭주 직전 생성 수를 기록해 차로 계산하되, 폭주 중 생성분은 50 이하임을 함께 단정) · 마지막 루프 생성 간격 AC-03 충족 (마지막 4개 생성 시각).
9. AC-04b 대기 중 교체: `failOnSend` 반복 · connect → 첫 실패 뒤 (생성 1 확인) 10 ms → `disconnect()` → 즉시 `connect()` → 이후 15 ms 동안 새 생성 ≤ 1 (새 루프 첫 시도만) · 그 다음 시도는 첫 시도 뒤 ≥ 0.01 s. 이 꼴을 20회 반복해도 `maxConcurrentOpen <= 1`.
10. AC-05 `deliver([구독 성공], end: .hangUntilClosed)` · `.connected` 확인 뒤 `disconnect()` → 0.3 s 동안 생성 수 그대로 · `.gaveUp` 0 · `disconnect` 이후 `.disconnected` 0 (disconnect 직전 이벤트 수를 기록해 비교).
11. AC-06a 정상 경로: codes `["005930"]` · `deliver([구독 성공, PINGPONG, 체결 raw 2건], end: .hangUntilClosed)` → `.connected` 1 · `.quote` 2 (코드 `005930` · `000660`, 005930 의 price 를 픽스처 값과 단정) · `sent[0]` JSON 파싱 → `header.approval_key == "KEY-1"` · `header.tr_type == "1"` · `body.input.tr_id == "H0STCNT0"` · `body.input.tr_key == "005930"` · `sent` 에 PINGPONG 원문 그대로 포함.
12. AC-06b `setSubscriptions`: 위 연결 상태에서 `setSubscriptions(["005930","000660"])` → (waitFor) `sent` 에 tr_type "1" · tr_key "000660" envelope 추가 · 이어서 `setSubscriptions(["000660"])` → tr_type "2" · tr_key "005930". 연결 전 (connect 전) `setSubscriptions` · `disconnect()` 뒤 `setSubscriptions` 는 생성 0 · 새 송신 0.
13. AC-06c 구독 실패 응답 (`rt_cd` "1") 만 오고 `end: .fail` 반복 → `.connected` 0 · 4회에서 `.gaveUp`.
14. AC-07a 안정 연결 리셋: 스크립트 순서 `[S, F, F, S, F, F, S, F, F, H]` · S = `deliver([구독 성공], end: .failAfter(0.2))` · F = `failOnSend` · H = `deliver([구독 성공], end: .hangUntilClosed)` → H 의 `.connected` 까지 대기 (timeout 5 s) · `.gaveUp` 0 · `attemptCount >= 10` (상한 4 초과).
15. AC-07b flapping: `deliver([구독 성공], end: .fail)` 반복 → `.gaveUp` 1 · `attemptCount == 4` · `.connected` 4.
16. `.disconnected` 방출: approval 항상 실패 시 `.disconnected` 정확히 1 (연속 끊김 중복 방출 없음) · 15번 시나리오에서는 `.connected` 와 번갈아 4.

`KISWebSocketIntegrationTests` (AC-08 · 메인이 샌드박스 밖에서 실행)
17. 실 `URLSessionKISWebSocketConnection(session: URLSession(configuration: .ephemeral), url: URL(string: "ws://127.0.0.1:1")!)` 를 감싸 생성 수를 세는 connector · approval = `"KEY"` 고정 · 정책 base 0.02 · max 0.05 · 상한 3 · stable 0.15 → `.gaveUp` (timeout 10 s) · `attemptCount == 3` · 생성 3.

`ThrottleQueueTests` (AC-12 · `KISRESTClient.ThrottleQueue(minInterval:)`)
18. minInterval 0.3: 첫 `waitIfNeeded` (t0) → 0.25 s 뒤 이미 취소된 Task 안에서 `waitIfNeeded` → CancellationError · 소요 < 0.1 s → 0.31 s 시점 (t0 기준) 정상 호출 소요 < 0.05 s (취소 호출이 lastCallAt 을 갱신하지 않았다는 증거).
19. 연속 정상 호출 2회 → 두 번째 소요 ≥ 0.3 − 0.02.

`QuoteServiceRealtimeTests` (AC-09 · `@testable` internal init `QuoteService(rest:tokenManager:ws:appKey:appSecret:)` · `beginRealtime` internal)
20. ws = 가짜 connector (`deliver([구독 성공], end: .hangUntilClosed)` 반복) → `service.updates` 기록 → `await service.beginRealtime(["005930"])` → `.connection(true)` 1 · `await service.stop()` → `await service.beginRealtime(["005930"])` → `.connection(true)` 2 (수정 전 결함 = 2번째 미도달).
21. ws = approval 항상 실패 · 상한 2 → `beginRealtime` → `.error(.realtimeGaveUp)` 도달.
- `rest` = `KISRESTClient()` · `tokenManager` = 항상 throw 하는 fetcher (REST 를 부르지 않는 경로만 시험). `QuoteUpdate` 는 Equatable 아님 → switch 분류.

`Tests/AppTests/WatchlistViewModelRealtimeTests.swift` (AC-10 · 메인이 xcodebuild 로 실행)
- 같은 타깃의 internal `MockQuoteService` · `MockNetworkReachability` (`WatchlistViewModelRefreshTests.swift:8–60`) 재사용. `makeStore` · `drainTasks` · 샘플은 private 이므로 이 파일에 같은 꼴로 다시 둔다 (`WatchlistViewModelRefreshTests.swift:69–94` 참고).
22. start → `.quote` (normal) → `.error(.realtimeGaveUp)` → state `.wsDisconnected` · `realtimeGaveUp` true.
23. 22 다음 `.connection(true)` → `realtimeGaveUp` false · state `.normal`.
24. 22 다음 `refresh()` → `realtimeGaveUp` false · `isRefreshing` true · `service.startCallCount` +1.
25. `refresh()` 로 isRefreshing true 인 상태에서 `.error(.realtimeGaveUp)` → `isRefreshing` false.
26. 스냅숏 (증거 산출 · 단정은 PNG 생성 성공만): 22 상태의 VM 으로 `MarketStatusHeader(viewModel:)` 를 `.frame(width: 320)` · `ImageRenderer` (scale 2) 로 PNG → `FileManager.default.temporaryDirectory/paragon-qa/ws-gaveup-banner.png`. 같은 방법으로 `.connection(false)` 만 받은 상태 (재연결 중) → `ws-reconnecting-banner.png`. 경로를 `print` 한다. `@MainActor`.

## 3. 마지막 확인
- `swift build` · `swift test` 실행 · 출력 끝 30줄을 결과 파일에 원문으로. 기존 74 + 신규 수를 세어 적는다.
- 각 테스트를 5회 반복 실행해 (`swift test --filter KISWebSocketClientTests` 등) 시간 의존 테스트가 흔들리지 않는지 확인 · 흔들리면 여유를 넓히되 AC 문턱 (간격 하한 · 개수 상한) 자체는 완화하지 말고 결과 파일에 기록.
- 결과 파일 `versions/ws-reconnect-loop/orders/T-05-tests.result.md` 절: «변경 파일» · «실행 명령과 출력» · «AC ↔ 테스트 대응표» · «막힘» (샌드박스 거부 등 · 없으면 «없음») · «구현 의심» (없으면 «없음»).
