너가 수탁 (GPT-6.2-sol) 이다. 하위 위임 · 서브에이전트 · collab 생성 0, 직접 구현한다.
역할 = 한정 수탁 (`~/.codex/AGENTS.md` «한정 수탁»). 이 발주 범위만 집행한다. plan.md status · AC 체크박스 · 다른 태스크 · 커밋은 건드리지 않는다.

# T-05b 테스트 보강 — ws-reconnect-loop (Q-1 r1 F-02 · F-03 · F-04 · F-05 · F-06)

## 0. 환경 · 계약
- repo: `/Users/gazitofu/Developer/PARAGON-MB` · 브랜치 `fix/ws-reconnect-loop` · HEAD 0c54e70 · 트리 clean.
- 입력 (읽기 전용): `versions/ws-reconnect-loop/plan.md` (§확정안 · §수용 기준 · §검사 · QA 의 Q-1 r1 줄) · `versions/ws-reconnect-loop/qa/q1-verdict.md` (F-02–F-06 의 재현 순서) · 제품 코드 `Sources/PMCore/Network/KISWebSocketClient.swift` · `Sources/PMCore/Network/KISRESTClient.swift` · `Sources/PMCore/Service/QuoteService.swift` (`runEpoch` · `now` seam · internal init) · `Sources/PMCore/Auth/TokenManager.swift` (재진입: 동시 `validToken` 은 fetcher 를 따로 호출) · `App/ViewModels/WatchlistViewModel.swift`.
- 수정 허용 경로 (T-05 가 만든 파일만): `Tests/PMCoreTests/Support/FakeWebSocket.swift` · `Tests/PMCoreTests/KISWebSocketClientTests.swift` · `Tests/PMCoreTests/KISWebSocketIntegrationTests.swift` · `Tests/PMCoreTests/QuoteServiceRealtimeTests.swift` · `Tests/PMCoreTests/ThrottleQueueTests.swift` · `Tests/AppTests/WatchlistViewModelRealtimeTests.swift` · 결과 파일 `versions/ws-reconnect-loop/orders/T-05b-tests.result.md`.
- 제품 코드 수정 금지 · 기존 단정 삭제 · 완화 금지 (보강만). 구현이 AC 와 어긋나면 «구현 의심» 절에 근거 (파일:줄 · 재현 테스트 이름) 를 적고 테스트는 남긴다.
- 주석 · 테스트 메시지 한국어만. 네트워크 · 설치 · `xcodebuild` 금지. `swift test` 샌드박스 형식은 T-05 결과 파일 «실행 명령과 출력» 그대로 (`CLANG_MODULE_CACHE_PATH=… --build-system native --scratch-path <임시> --manifest-cache local --disable-sandbox`). Keychain 5건 · 실소켓 테스트는 샌드박스에서 실패 · 제외가 정상 (메인이 밖에서 실행).
- 결과 파일은 실행기 종료 메시지 파일 (`T-05b-tests.last.md`) 과 다르다.

## 1. 가짜 보강 (`FakeWebSocket.swift`)
- `FakeApproval` 에 비동기 지연 옵션: 호출 번호별 지연 (예 `delays: [Int: Duration]` · 1부터) 을 주면 그 호출은 해당 시간 `Task.sleep` 후 반환 (sleep 이 취소되면 CancellationError 를 던짐). provider 는 `async` 클로저로. 기존 동작 (지연 없음) 은 그대로.
- 시도 교대 단정 헬퍼: `assertAlternation(approvals: [Instant], creations: [Instant])` = 모든 i 에 대해 approvals[i] ≤ creations[i] 이고 creations[i] < approvals[i+1] (마지막 i 는 앞 조건만) · 개수 같음.

## 2. 보강 항목 (테스트 이름에 AC 번호)
`KISWebSocketClientTests`
1. AC-02: 송신 실패 · 수신 실패 테스트에 `assertAlternation(approval.calledAt, connector.createdAt)` 추가 (시도별 생성 ≤ 1).
2. AC-03: 간격 하한 (10 · 30 · 70 ms) 을 approval 호출 시각 (시도 시작) 기준으로도 단정 · 기존 생성 시각 단정은 유지.
3. AC-04: `testAC04_replacementDuringBackoff…` 를 50회로 · 회차마다 기존 단정 유지 · 마지막 회차는 해제하지 않고 그 루프가 `.gaveUp` 까지 가게 둔 뒤 마지막 `connect` 이후 시도 수 == 4 · approval 기준 간격 AC-03 충족 · 전 구간 `maxConcurrentOpen <= 1`.
4. AC-05: 해제 뒤 관측창 동안 `attemptCount` · `approval.calls` 불변도 단정.
5. AC-06d 신규: (a) `liveScript` 연결 · `.connected` 확인 → approval 다음 호출에 300 ms 지연 → `setSubscriptions` 로 1종목 추가 → 50 ms 뒤 `connect(codes:)` 로 교체 → 600 ms 대기 → 첫 연결 `sent` 수가 교체 직전과 같음 · 두 번째 연결의 `sent` 첫 메시지는 자기 초기 구독. (b) 같은 꼴로 교체 대신 `disconnect()` → 첫 연결 `sent` 불변. (c) 여러 종목 변경 (추가 2 · 제거 1) 중 교체 → 교체 뒤 앞 연결 송신 0.

`KISWebSocketIntegrationTests`
6. AC-08: `.gaveUp` 도착 즉시의 `attemptCount` 를 기록하고 관측창 (≥ 정책 대기 합 3배) 끝 값과 같음을 단정 · approval 을 시각 기록 provider 로 바꿔 생성 시각과 `assertAlternation`.

`QuoteServiceRealtimeTests` (internal init 의 `now:` 사용 · 장중 시각 = 2026-12-08 (화) 10:00 KST · 장 외 = 같은 날 20:00 KST · `MarketClock()` 기본 휴장일에 없음)
7. AC-09b: 장중 `now` · TokenManager fetcher = 300 ms sleep 후 throw (loadInitial 은 `.error(.authFailed)` 내고 반환) · `start(codes:)` 를 Task 로 시작 → 50 ms 뒤 `await service.stop()` → start Task 완료 대기 → 200 ms 더 대기 → 연결 생성 0 · `.connection(true)` 0 · `ws.isLoopActive == false`.
8. AC-09c: `now` 는 1번째 호출 장 외 · 2번째 이후 장중 (잠금 계수) · fetcher 1번째 호출 = 400 ms sleep 후 throw · 2번째 = 즉시 throw · start#1 (장 외) Task 시작 → 50 ms 뒤 start#2 (장중) 를 await → `.connection(true)` 대기 → start#1 Task 완료 대기 → 200 ms 대기 → 연결이 닫히지 않음 (`isClosed == false`) · `ws.isLoopActive == true` · 연결 생성 1.

`ThrottleQueueTests`
9. AC-12b: minInterval 0.3 · 첫 호출 (t0) → t0+0.05 에 Task 로 두 번째 호출 시작 (대기 진입) → t0+0.1 에 취소 → CancellationError 가 취소 뒤 50 ms 안에 · t0+0.31 정상 호출 소요 < 0.05 s.

`Tests/AppTests/WatchlistViewModelRealtimeTests.swift`
10. AC-10b: start → `.quote` (normal) → `.connection(false)` (wsDisconnected) → `.error(.realtimeGaveUp)` → `refresh()` (state `.loading` 확인) → `.error(.realtimeGaveUp)` → state `.wsDisconnected` · `realtimeGaveUp` true · `isRefreshing` false. 기존 `refresh()` 중 정지 테스트는 그대로 둔다.

## 3. 마지막 확인
- `swift test` 전수 (Keychain · 실소켓 제외 가능) 출력 끝 30줄 원문 · 신규 · 보강 테스트 묶음 5회 반복 결과.
- 결과 파일 절: «변경 파일» · «실행 명령과 출력» · «AC ↔ 테스트 대응표 (보강분)» · «막힘» · «구현 의심».
