verdict: PASS

# Q-1 r4 판정 · ws-reconnect-loop

- 검사 축은 r3의 F-06 / AC-08과 `onEmit`이 운영 경로에 미치는 영향이다.
- 종료 기준은 방출 시점 단정, 조기 방출 변형의 실패, 운영 방출 경로 및 r3 통과 테스트의 회귀 여부 확인이다.
- 비교 기준은 r3 `1405f8c`, 판정 대상은 `1ad3eb54508a36b501cdaa5b5bf639bffecf618a`다. 테스트 근거는 저장된 r4 실행 기록을 사용했다.

## AC-08 판정

| 처리 | 판정 | 근거 파일:줄 |
| --- | --- | --- |
| 방출 순간 관측 | **PASS.** 연결 시도의 `conn.close()`가 반환된 뒤 `runLoop`가 상한을 판단해 `publish(.gaveUp)`을 호출한다. actor에 격리된 동기 `publish`는 `onEmit?(event)`의 반환 직후 같은 값을 `emit.yield(event)`에 넘긴다. 두 호출 사이에 중단점이 없다. | `Sources/PMCore/Network/KISWebSocketClient.swift:88,143–166,205–228,256–282` |
| 실소켓 상한과 close 순서 | **PASS.** `ws://127.0.0.1:1`에서 상한 3으로 실행한 테스트 1건이 통과했다. 방출 콜백이 단조 시계 시각, 생성된 연결 수, 세 번째 연결의 내부 `close()`가 처음 반환한 직후의 시각을 값으로 저장한다. 단정은 방출 1회, 생성 수 3, 세 번째 close 시각 존재, 방출 시각 ≥ close 시각이다. 기존 단정도 수신 직후와 200 ms 관측창 끝의 시도 수가 모두 3, 동시 열린 연결 ≤ 1, 전 연결 close, 루프 종료를 확인한다. 정책 대기 합은 20 + 40 = 60 ms이며 관측창 200 ms는 그 3배인 180 ms를 넘는다. | `versions/ws-reconnect-loop/plan.md:56–57,63,83–85`, `Tests/PMCoreTests/KISWebSocketIntegrationTests.swift:7–26,34–70,86–97,110–125`, `versions/ws-reconnect-loop/qa/evidence/r4/swift-test.log:139–143` |
| r3 결함의 검출 | **PASS.** 세 번째 연결 생성 전 방출은 콜백에 저장된 생성 수가 3 미만이다. 세 번째 연결 생성 뒤에도 `방출 → close → 수신`이면 방출 시점에 저장한 세 번째 `closedAt`이 `nil`이므로 `XCTUnwrap`에서 실패한다. 나중에 연결을 닫고 이벤트를 수신해도 저장된 값은 바뀌지 않는다. 이 두 번째 경우의 검출은 소스로 확인했다. | `versions/ws-reconnect-loop/qa/q1-r3-verdict.md:19,39`, `Tests/PMCoreTests/KISWebSocketIntegrationTests.swift:19–25,54–70,110–125` |
| 가짜 연결 조기 방출 변형 | **PASS.** 정상 테스트는 상한 4에서 방출 1회·방출 순간 생성 수 4·마지막 연결 닫힘을 단정했고 수탁 반복 5/5 및 메인 전수에서 통과했다. 마지막 시도 전으로 방출을 옮긴 변형은 테스트 1건이 실패하고 종료 코드 1을 기록했다. 새 단정의 실패는 `KISWebSocketClientTests.swift:66`에 실제 3, 기대 4로 찍혔다. 관측창 끝에는 네 번째 시도까지 진행한 로그가 있으며, 실패 단정 4건 중 1건이 새 방출 시점 단정이다. | `Tests/PMCoreTests/KISWebSocketClientTests.swift:41–67,504–511,545–560`, `Tests/PMCoreTests/Support/FakeWebSocket.swift:252–256`, `versions/ws-reconnect-loop/orders/T-05d-tests.result.md:54–112`, `versions/ws-reconnect-loop/qa/evidence/r4/swift-test.log:100–102` |

## 영향 범위

- **방출 경로와 운영 init PASS.** `KISWebSocketClient`의 r3 직접 방출 4곳은 r4의 `publish` 호출 4곳과 1:1로 대응한다. `emit.yield`는 `publish` 내부 1곳이며 우회 호출은 0곳이다. 제품 호출처 `QuoteService`의 `session:` init은 위임 init의 `onEmit = nil` 기본값을 사용한다. r4 소스를 읽어 `onEmit` 추가와 `publish` 치환을 되돌린 문자열을 만들고 r3 파일과 일치함을 확인했다. 운영에서 각 이벤트의 값과 호출 위치, `.disconnected` 중복 억제, 상한 분기의 `.gaveUp` 1회, 성공 응답·체결 레코드 순서와 반복 횟수가 보존된다. `Sources/PMCore/Service/QuoteService.swift:48–65`, `Sources/PMCore/Network/KISWebSocketClient.swift:125–166,205–228,260–271,315–355`.
- **자동 회귀 PASS.** XCTest 원문에서 타깃별 클래스·메서드의 `started`와 `passed`를 집계했다. r3와 r4의 전수 실행은 각각 PMCore 104/104와 AppTests 28/28이며 양 차수의 테스트 식별자와 등장 횟수가 일치한다. 두 차수의 전수 로그에서 실패·누락·중복·스킵은 각각 0건이다. r4 반복 로그는 3회에 각각 30건 통과·실패 0을 기록한다. r4 전수에서 WS 단위 18건, 실소켓 1건, QuoteService 실시간 4건이 통과했다. 기존 PASS 축 F-02의 두 진입 전 취소·교체 테스트, F-04의 두 AC-10c 테스트, F-05의 대기 직후 취소 테스트도 각각 통과했다. `versions/ws-reconnect-loop/qa/evidence/r3/swift-test.log:8–263`, `versions/ws-reconnect-loop/qa/evidence/r3/apptests.log:144–227`, `versions/ws-reconnect-loop/qa/evidence/r4/swift-test.log:9–264` (F-02 125–128, F-05 229–230), `versions/ws-reconnect-loop/qa/evidence/r4/swift-test-repeat.log:1–3`, `versions/ws-reconnect-loop/qa/evidence/r4/apptests.log:267–351` (F-04 311–314).

## 새로 발견

지정된 두 축에서 추가 결함을 관측하지 않았다.

## 미검증

- 정상 실행 로그에서 단정 통과를 확인했다. 테스트가 기록한 방출·close 시각의 원값과 두 시각의 차는 로그에 없다. `closedAt`은 내부 구현이 `URLSessionWebSocketTask.cancel`을 호출하고 반환한 직후의 시각이다. 커널의 소켓 종료 시각은 미측정이다. `Sources/PMCore/Network/KISWebSocketClient.swift:38–40`, `Tests/PMCoreTests/KISWebSocketIntegrationTests.swift:121–125`, `versions/ws-reconnect-loop/qa/evidence/r4/swift-test.log:139–143`.
- 세 번째 연결이 이미 생성된 상태에서 close 전에 방출하는 변형은 실행 증거가 없다. 저장된 red는 마지막 시도 전 방출을 검증했고, 3개가 이미 생성된 경우는 관측 시점과 단정의 소스 대조로 판정했다. 반복 로그에는 회차별 집계만 있다. `versions/ws-reconnect-loop/orders/T-05d-tests.result.md:86–123`, `versions/ws-reconnect-loop/qa/evidence/r4/swift-test-repeat.log:1–3`.
- 메뉴바 실화면·다시 시도 버튼 클릭, 장중 KIS, 실제 소켓 수·5분 CPU/footprint와 게이트 ② 사용자 확인은 이번 판의 미검증 항목이다. `versions/ws-reconnect-loop/qa/q1-r3-verdict.md:40–41`, `versions/ws-reconnect-loop/plan.md:87`.

기록 직전에 HEAD·브랜치·`git status --porcelain=v1 --untracked-files=all`를 착수값과 대조했다. 착수 시 미추적 파일은 실행기 종료 메시지 `versions/ws-reconnect-loop/qa/q1-r4-verdict.last.md` 1건이었다. 보호 입력과 판정에 사용한 소스·로그 16개를 같은 HEAD의 Git blob과 바이트 단위로 대조했다. 일치하지 않은 파일은 0개였다.
