너가 수탁 (GPT-6.2-sol) 이다. 하위 위임 · 서브에이전트 · collab 생성 0, 직접 구현한다.
역할 = 한정 수탁 (`~/.codex/AGENTS.md` «한정 수탁»). 이 발주 범위만 집행한다. plan.md status · AC 체크박스 · 다른 태스크 · 커밋은 건드리지 않는다.

# T-05d 테스트 보강 — ws-reconnect-loop (Q-1 r3 AC-08)

## 0. 환경 · 계약
- repo: `/Users/gazitofu/Developer/PARAGON-MB` · 브랜치 `fix/ws-reconnect-loop` · 트리 clean (이 발주문 커밋 직후).
- 입력 (읽기 전용): `versions/ws-reconnect-loop/plan.md` AC-08 문언 · `versions/ws-reconnect-loop/qa/q1-r3-verdict.md` AC-08 행 · `Sources/PMCore/Network/KISWebSocketClient.swift` (테스트 init 의 `onEmit:` = 방출 순간 · actor 위 동기 호출 · 모든 방출은 `publish`).
- 수정 허용 경로: `Tests/PMCoreTests/KISWebSocketIntegrationTests.swift` · `Tests/PMCoreTests/KISWebSocketClientTests.swift` · 필요하면 `Tests/PMCoreTests/Support/FakeWebSocket.swift` · 결과 파일 `versions/ws-reconnect-loop/orders/T-05d-tests.result.md`.
- 제품 코드 수정 금지 · 기존 단정 삭제 · 완화 금지 (보강만). 주석 · 메시지 한국어만. 네트워크 · 설치 · `xcodebuild` 금지. `swift test` 샌드박스 형식은 `orders/T-05-tests.result.md` «실행 명령과 출력» 그대로. 실소켓 테스트는 샌드박스에서 실패 · 제외가 정상 (메인이 밖에서 실행).
- 결과 파일은 실행기 종료 메시지 파일 (`T-05d-tests.last.md`) 과 다르다.

## 1. 항목
1. `testAC08_closedLoopbackPort_stopsAtThreeRealConnections`: 클라이언트 생성에 `onEmit:` 을 넘겨 `.gaveUp` 방출 순간의 (a) `ContinuousClock.now` (b) `tracker.created.count` (c) 세 번째 연결의 `closedAt` 을 잠금 기록한다. 단정: 방출 1회 · (a) ≥ 세 번째 연결 `closedAt` · (b) == 3 · (c) 가 nil 아님. 기존 수신 시각 단정과 나머지 단정은 그대로 둔다.
2. 같은 관측을 가짜 연결로 샌드박스에서 돌릴 수 있게 `KISWebSocketClientTests` 의 상한 정지 테스트 하나 (`testAC01_AC02_sendAlwaysFails_stopsAtCapAndClosesEachConnection`) 에도 `onEmit` 으로 방출 순간의 연결 생성 수 == 4 · 마지막 연결 `isClosed` 를 단정한다 (`KISWebSocketClientTests.swift` 수정 허용).

## 2. 대조 (red)
- `git archive HEAD | tar -x -C <임시 디렉터리>` 사본에서만 `runLoop` 의 상한 분기를 조기 방출 변형으로 바꾼다: 실패 계수를 올린 직후 `failures + 1 >= policy.maxConsecutiveFailures` 이면 (= 마지막 시도 전) `publish(.gaveUp)` 을 먼저 부르고 원래 상한 분기의 `publish(.gaveUp)` 은 지운다 (시도 수는 그대로 상한). 항목 2 테스트가 실패하는 출력 원문을 결과 파일에 남긴다. 사본은 끝나고 지운다.

## 3. 마지막 확인
- `swift test` 전수 (Keychain · 실소켓 제외 가능) 끝 30줄 원문 · 항목 2 테스트 5회 반복.
- 결과 파일 절: «변경 파일» · «실행 명령과 출력» · «대조 (red)» · «막힘» · «구현 의심».
