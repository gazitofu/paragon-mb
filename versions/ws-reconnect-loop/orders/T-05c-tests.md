너가 수탁 (GPT-6.2-sol) 이다. 하위 위임 · 서브에이전트 · collab 생성 0, 직접 구현한다.
역할 = 한정 수탁 (`~/.codex/AGENTS.md` «한정 수탁»). 이 발주 범위만 집행한다. plan.md status · AC 체크박스 · 다른 태스크 · 커밋은 건드리지 않는다.

# T-05c 테스트 보강 — ws-reconnect-loop (Q-1 r2 F-02 · F-04 · F-05 · AC-08)

## 0. 환경 · 계약
- repo: `/Users/gazitofu/Developer/PARAGON-MB` · 브랜치 `fix/ws-reconnect-loop` · 트리 clean (이 발주문 커밋 직후).
- 입력 (읽기 전용): `versions/ws-reconnect-loop/plan.md` (AC-06d · 08 · 10 · 12 문언 · §검사 · QA 의 «Q-1 r2» 줄) · `versions/ws-reconnect-loop/qa/q1-r2-verdict.md` (F-02 · F-04 · F-05 · AC-08 행) · 제품 코드 `Sources/PMCore/Network/KISRESTClient.swift` (`ThrottleQueue(minInterval:sleep:)`) · `Sources/PMCore/Network/KISWebSocketClient.swift` (`setSubscriptions` · `connect` · `disconnect` 는 동기 actor 메서드 · 구독 변경은 내부 Task 로 발급 · 송신) · `App/Views/MarketStatusHeader.swift` (`static func bannerKind(state:loadFailed:realtimeGaveUp:)` · `AlertBanner.Kind`) · `App/ViewModels/WatchlistViewModel.swift`.
- 수정 허용 경로: `Tests/PMCoreTests/Support/FakeWebSocket.swift` · `Tests/PMCoreTests/KISWebSocketClientTests.swift` · `Tests/PMCoreTests/KISWebSocketIntegrationTests.swift` · `Tests/PMCoreTests/ThrottleQueueTests.swift` · `Tests/AppTests/WatchlistViewModelRealtimeTests.swift` · 결과 파일 `versions/ws-reconnect-loop/orders/T-05c-tests.result.md`.
- 제품 코드 수정 금지 · 기존 단정 삭제 · 완화 금지 (보강만). 구현이 AC 와 어긋나면 «구현 의심» 절에 근거를 적고 테스트는 남긴다.
- 주석 · 테스트 메시지 한국어만. 네트워크 · 설치 · `xcodebuild` 금지. `swift test` 샌드박스 형식은 `orders/T-05-tests.result.md` «실행 명령과 출력» 그대로. Keychain 5건 · 실소켓 테스트는 샌드박스에서 실패 · 제외가 정상 (메인이 밖에서 실행).
- 결과 파일은 실행기 종료 메시지 파일 (`T-05c-tests.last.md`) 과 다르다.

## 1. 항목 (테스트 이름에 AC 번호)
1. AC-12c (`ThrottleQueueTests`): `ThrottleQueue(minInterval: 0.3, sleep:)` 에 «요청 시간만큼 실제로 잔 뒤 현재 Task 를 취소하고 정상 반환» 하는 sleeper 를 준다 (`withUnsafeCurrentTask { $0?.cancel() }`). 이 동작은 두 번째 호출에서만 켠다 (호출 번호 잠금 계수 · 그 외 호출은 일반 `Task.sleep`). 첫 호출 (t0) → 두 번째 호출이 CancellationError → t0 + 0.31 s 에 세 번째 정상 호출이 0.05 s 미만으로 통과 (lastCallAt 미갱신).
2. AC-06d-entry (`KISWebSocketClientTests`): 테스트 파일 안에 `extension KISWebSocketClient` 로 동기 메서드 두 개를 둔다. 하나는 `setSubscriptions(_:)` 직후 같은 메서드 안에서 `disconnect()`, 다른 하나는 `setSubscriptions(_:)` 직후 `connect(codes:)`. actor 격리로 구독 변경 Task 는 교체 뒤에만 시작한다 (진입 전 교체 순서 강제). 각각 `liveScript` 연결 · `.connected` 확인 뒤 호출하고 300 ms 관측:
   (a) 해제: 앞 연결 `sendCalls` 불변 · approval 호출 수 불변.
   (b) 교체: 앞 연결 `sendCalls` 불변 · approval 호출 수 증가 = 정확히 1 (새 연결 초기 구독분) · 새 연결의 첫 송신 = 자기 초기 구독.
3. AC-08 (`KISWebSocketIntegrationTests`): `TrackedConnection` 에 close 시각을 기록하고, `StreamRecorder` 에 값별 수신 시각 기록을 더한다 (기존 API 유지 · 추가만). `.gaveUp` 수신 시각 ≥ 마지막 (3번째) 연결의 close 시각을 단정한다 (조기 방출 검출). 기존 단정은 그대로 둔다.
4. AC-10c (`WatchlistViewModelRealtimeTests`):
   (a) 여정: start → `.quote` (normal) → `.connection(false)` (wsDisconnected) → `refresh()` (`.loading` · loadFailed false 확인) → `.error(.loadFailed)` → `.error(.realtimeGaveUp)` → state `.wsDisconnected` · `realtimeGaveUp` true · `loadFailed` true · `isRefreshing` false · `MarketStatusHeader.bannerKind(state: vm.state, loadFailed: vm.loadFailed, realtimeGaveUp: vm.realtimeGaveUp) == .networkError`.
   (b) 표: `bannerKind` 입력 조합 (state ∈ {empty, loading, normal, wsDisconnected, authFailed} × loadFailed × realtimeGaveUp = 20행) 전수의 기대값 = authFailed 이면 `.authFailed` > loadFailed 이면 `.networkError` > wsDisconnected 이면 gaveUp 여부로 `.wsGaveUp` / `.wsDisconnected` > 그 외 nil. 이 줄의 우선순위를 테스트 안에서 독립적으로 다시 계산하지 말고 기대값 표를 리터럴로 쓴다.

## 2. 대조 (red)
- 1 · 2 는 제품 가드가 없을 때 실패함을 보인다. repo 를 고치지 말고 `git archive HEAD | tar -x -C <임시 디렉터리>` 사본에서만 (1) `KISRESTClient.swift` sleep 뒤 `try Task.checkCancellation()` 줄 삭제, (2) `KISWebSocketClient.swift` `sendSubscriptionChange` 진입부 `guard stillCurrent() else { return }` (발급 전 첫 가드) 삭제 → 해당 테스트 실패 출력 원문을 결과 파일에 남긴다. 사본은 끝나고 지운다.

## 3. 마지막 확인
- `swift test` 전수 (Keychain · 실소켓 제외 가능) 끝 30줄 원문 · 신규 테스트 묶음 5회 반복 결과.
- AC-10c 는 타입 검사까지만 (실행은 메인).
- 결과 파일 절: «변경 파일» · «실행 명령과 출력» · «대조 (red)» · «AC ↔ 테스트 대응표 (보강분)» · «막힘» · «구현 의심».
