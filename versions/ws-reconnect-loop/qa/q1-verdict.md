verdict: FAIL

# Q-1 판정 · ws-reconnect-loop

판정 축은 AC-01–13, 결함 1–6과 모든 WS `await`, 기존 테스트 회귀, 형식과 변경 범위, 배너 PNG다. 기준은 `fix/ws-reconnect-loop`의 `457239b`와 `main`의 `d9bb407`이다. `1147e76`에서 현재 HEAD까지 `App/`, `Sources/`, `Tests/`, `Package.swift`, `project.yml`의 diff는 비어 있다. 이전 실행은 저장 로그로 대조했고 테스트 명령은 재실행하지 않았다.

## AC 표

**PASS 7 · FAIL 6.** 로그 이름은 이 문서의 `evidence/` 기준이다. 로그의 `passed`는 해당 테스트가 가진 단정의 실행 결과다.

| AC | 대응 테스트 | 실행 증거 | 판정 및 근거 |
| --- | --- | --- | --- |
| AC-01 | `testAC01_approvalAlwaysFails_stopsAtCap`, `testAC01_AC02_sendAlwaysFails_stopsAtCapAndClosesEachConnection` | `swift-test.log:93–98` | **PASS.** 두 경로에서 4회, `.gaveUp` 1회, 루프 슬롯 비활성, 500 ms 뒤 시도와 `.gaveUp` 수 불변을 단정한다. 표본은 지터 0·상한 4이며, 필요한 관측창은 `(20+40+80)×3=420 ms`다. `Tests/PMCoreTests/KISWebSocketClientTests.swift:27–52,331–347`, `Tests/PMCoreTests/Support/FakeWebSocket.swift:223–227` |
| AC-02 | 위 두 AC-01 테스트, `testAC02_receiveAlwaysFails_createsOneConnectionPerAttempt` | `swift-test.log:93–100` | **FAIL.** approval 실패의 생성 0과 송·수신 실패 구간에서 `close()` 미호출 연결의 최고치 ≤1은 단정한다. 시도별 생성 상한은 합계 `4 == 4`로만 비교하므로 `[2, 0, 1, 1]`이고 순차적으로 닫는 경우도 통과한다. 현행 코드의 단일 `connector()` 호출은 B에서 확인했다. `Tests/PMCoreTests/KISWebSocketClientTests.swift:35–67`, `Tests/PMCoreTests/Support/FakeWebSocket.swift:122–129` |
| AC-03 | `testAC03_sendFailures_respectBackoffBetweenConnections` | `swift-test.log:101–102` | **FAIL.** 지터 0의 하한 10·30·70 ms는 정확하다. 단정의 기준점은 시도의 첫 단계인 approval 시작 뒤에 놓인 연결 생성 시각이다. approval을 먼저 재호출하고 connector 앞에서 쉬는 경로도 생성 간격을 통과할 수 있다. `Tests/PMCoreTests/KISWebSocketClientTests.swift:70–80,349–355`, `Tests/PMCoreTests/Support/FakeWebSocket.swift:122–129,145–155`, `plan.md:36,57` |
| AC-04 | `testAC04_fiftyReplacements_keepLastLoopBoundedAndRespectBackoff`, `testAC04_replacementDuringBackoff_doesNotLetOldLoopRetry` | `swift-test.log:103–106` | **FAIL.** 50회 폭주에서는 각 교체가 대기에 들어갔는지 확인하지 않는다. 대기를 겨냥한 별도 테스트는 20회이며 회차마다 첫 간격만 확인한다. 마지막 루프의 전체 상한·간격과 대기 중 교체 50회를 한 시나리오에서 단정하지 않는다. 간격의 관측점도 AC-03과 같다. `Tests/PMCoreTests/KISWebSocketClientTests.swift:82–152` |
| AC-05 | `testAC05_disconnectAfterSubscription_staysQuiet` | `swift-test.log:107–108` | **FAIL.** 300 ms 뒤 추가 연결 생성·`.gaveUp`·`.disconnected`가 각각 0이고 연결이 닫혔음을 확인한다. `attemptCount`와 approval 호출을 관측하지 않아, 새 시도가 approval 단계에서 끝나는 경우를 놓친다. `Tests/PMCoreTests/KISWebSocketClientTests.swift:154–172` |
| AC-06 | `testAC06_rejectedSubscription_doesNotEmitConnected`, `testAC06_setSubscriptions_sendsOnlyChangesWhileConnected`, `testAC06_success_deliversTwoQuotesAndEchoesPingPong` | `swift-test.log:109–114` | **PASS.** 성공 응답의 `.connected` 및 거절 응답의 0건, 46필드×2의 시세 2건과 종목 코드·가격 표본, 원문 echo, 초기 envelope의 필수 키와 값, 추가·제거 각 1건, 미연결 송신 0을 단정한다. `Tests/PMCoreTests/KISWebSocketClientTests.swift:174–260`, `Tests/PMCoreTests/Support/FakeWebSocket.swift:229–246` |
| AC-07 | `testAC07_immediateDropsAfterSubscription_stopAtCap`, `testAC07_stableConnections_resetFailureCount`, `testAC01_AC07_disconnected_deduplicatesFailuresAndAlternatesAfterSuccess` | `swift-test.log:95–96,115–118` | **PASS.** 안정 문턱 150 ms에 유지 200 ms를 주입해 상한 4를 넘겨 10번째 연결까지 도달하고 `.gaveUp` 0을 확인한다. 구독 직후 절단은 4회에서 정지하며 `.connected` 4회, `.gaveUp` 1회다. `Tests/PMCoreTests/KISWebSocketClientTests.swift:262–312` |
| AC-08 | `testAC08_closedLoopbackPort_stopsAtThreeRealConnections` | `integration.log:1–2`, `swift-test.log:121–125` | **FAIL.** `URLSessionKISWebSocketConnection`과 `ws://127.0.0.1:1`을 사용하며, 정책 대기 합의 3배 `(20+40)×3=180 ms`보다 긴 200 ms 뒤에 총 시도·생성 각 3, `.gaveUp` 1, 비활성과 닫힘을 확인한다. `.gaveUp` 직후와 관측창 끝의 시도 수를 각각 재지 않아 조기 방출 후 추가 시도를 가려내지 못한다. 시도별 생성 상한 역시 총합으로만 비교한다. 열린 연결의 최고치는 래퍼의 `close()` 호출 기준이다. `Tests/PMCoreTests/KISWebSocketIntegrationTests.swift:6–35,49–57,81–85` |
| AC-09 | `testAC09_gaveUp_becomesRealtimeGaveUpError`, `testAC09_stopThenBeginRealtime_deliversConnectedAgain` | `swift-test.log:193–199` | **PASS.** 같은 서비스와 스트림에서 `beginRealtime` → 연결 이벤트 1 → `stop()` 및 첫 연결 닫힘 → `beginRealtime` → 누적 연결 이벤트 2를 단정한다. approval 실패의 `.gaveUp` → `.error(.realtimeGaveUp)`도 단정한다. 공개 `start()`의 REST 대기 중 `stop()` 경합은 B의 F-03에 기록했다. `Tests/PMCoreTests/QuoteServiceRealtimeTests.swift:7–50` |
| AC-10 | `testAC10_bannerSnapshots_writeBothPNGs`, `testAC10_connectionAfterGaveUp_restoresNormalState`, `testAC10_gaveUpDuringRefresh_clearsRefreshing`, `testAC10_realtimeGaveUp_marksDisconnected`, `testAC10_refreshAfterGaveUp_clearsFlagAndRestartsService` | `apptests.log:277–291`, E의 PNG 2장 | **FAIL.** 지정 PNG와 정상 시세를 받은 뒤의 정지·복구·새로고침 단정은 통과한다. `refresh()` 중 다시 정지하는 테스트도 `.normal`에서 출발한다. 실제 `.wsDisconnected`에서 새로고침하면 `.loading`으로 바뀌고 정지 오류로도 `.wsDisconnected`에 들어가지 못한다. AC 문언의 상태 단정을 §확정안의 `.normal`·`.wsDisconnected` 조건으로 좁힌 결과다. `Tests/AppTests/WatchlistViewModelRealtimeTests.swift:15–96`, `App/ViewModels/WatchlistViewModel.swift:129–136,205–214`, `plan.md:50–52,64` |
| AC-11 | `testAC11_extremeFailureCounts_stayFiniteAndClampAtBothEnds`, `testAC11_standardPolicyJitter_observesBothEndpointsAndCap`, `testAC11_standardPolicyWithoutJitter_doublesThenCaps` | `swift-test.log:83–91` | **PASS.** 지터 0의 9점 전부, `n=1`의 1.6/2.4 s, `n=5`의 24/30 s, `n=1000, random=0.5`의 유한 30 s를 단정한다. 현행식의 `n=5, random=0`은 `min(2×2⁴,30)×0.8=24 s`다. T-05의 이전 25.6 s 실패는 `1147e76`에서 닫혔다. `Tests/PMCoreTests/KISReconnectPolicyTests.swift:5–29`, `Sources/PMCore/Network/KISWebSocketClient.swift:67–78`, `orders/T-05-tests.result.md:183–188` |
| AC-12 | `testAC12_alreadyCancelledCall_throwsAndDoesNotAdvanceThrottle`, `testAC12_consecutiveNormalCalls_preserveMinimumInterval` | `swift-test.log:200–206` | **PASS.** 이미 취소된 호출이 `CancellationError`를 던지고 정상 후속 호출이 50 ms 이내임을 단정한다. 의도한 호출 시점 250/310 ms에서 취소가 타임스탬프를 갱신했다면 약 240 ms 대기가 추가되는 픽스처다. sleep 성공 뒤 actor 복귀 전 취소 경계는 B의 F-05에 기록했다. `Tests/PMCoreTests/ThrottleQueueTests.swift:6–44`, `orders/T-05-tests.md:56–58` |
| AC-13 | 기존 PMCore 74개 전원, AppTests 20개 전원, Debug 빌드 | `swift-test.log:1–238`, `apptests.log:2,80–114,189,250–326`, `orders/T-05-tests.result.md:21–50` | **PASS.** 기존 테스트 식별자를 건별 교차 대조했다. 최종 Debug 앱과 PMCore 링크, AppTests 실행 완료가 Xcode 로그에 있다. 세부 모집단은 C에 기록했다. |

## 결함 경로 판정 (B)

`Sources/PMCore/Network/KISWebSocketClient.swift`의 `await` 15곳을 전수 확인했다. ①은 취소·교체 뒤 대기 없는 **재연결 시도**, ②는 재시도 권한 또는 종료 전 루프 Task·`close()` 미호출 연결의 중첩, ③은 async 프레임·대기 Task 누적이다. 현재 세대의 재시도 권한과 아직 반환하지 않은 취소 Task를 각각 셌다.

| `KISWebSocketClient.swift` 줄 | ① 재시도 | ② 루프·연결 | ③ 프레임·Task |
| --- | --- | --- | --- |
| 27 `task.send` | 결과나 오류를 호출자에 전달 | 소켓 생성 없음 | 호출자 송신 프레임 1개. 251·280·283·312의 판정 적용 |
| 31 `task.receive` | 결과나 오류를 호출자에 전달 | 소켓 생성 없음 | 호출자 수신 프레임 1개. 255의 판정 적용 |
| 163 `self.runLoop` | 첫 동작인 `while isCurrent`에서 폐기된 세대 탈락 | 단일 핸들. 이전 Task 종료를 기다리기 전에 새 Task가 시작될 수 있음(F-01) | 이전 await가 지연되는 동안 교체 횟수에 따라 미종료 Task 보유 가능 |
| 174 `self.sendSubscriptionChange` | 구독 작업이며 재연결을 호출하지 않음 | 재연결 루프·연결 추가 없음 | 구독 변경당 독립 Task 1개. 취소·대기 수 관리 없음(F-02) |
| 198 `runConnection` | 복귀 직후 `isCurrent` 검증. 실패 시 상한 종료 또는 221의 대기 | 현재 세대만 실패 상태 갱신 | 한 회차가 반환한 뒤 다음 회차를 시작 |
| 221 `Task.sleep` | 오류는 `return`, 성공은 다음 `while isCurrent` 검사 | 대기 전에 소켓을 닫음. 취소된 sleep의 종료 처리와 새 Task가 겹칠 수 있음 | 루프당 sleep 1개. 재귀 없음 |
| 239 `approvalKeyProvider` | 성공 뒤 세대·취소 검사, 오류는 198로 반환 | 구세대는 connector 호출 불가. approval이 반환하기 전 Task 중첩 가능(F-01) | provider가 취소에 응답할 때까지 구세대 프레임 유지 |
| 251 최초 구독 `conn.send` | 성공 뒤 검사, 오류는 지역 연결을 닫은 뒤 198로 반환 | 지역 연결 사용. 교체 시 먼저 `close()` 호출. 송신 완료 전 Task 중첩 가능(F-01) | 코드별 순차 송신, 회차 간 프레임 누적 경로 없음 |
| 255 `conn.receive` | 받은 뒤 검사, 오류는 지역 연결 정리 뒤 198로 반환 | 자기 연결만 수신. 닫힌 뒤 수신이 복귀할 때까지 Task 중첩 가능(F-01) | 수신 1건씩 처리. 기존 별도 수신 Task 없음 |
| 257 `handle` | 복귀 직후 쓸 수 있는 값은 지역 `subscribedAt`이다. 다음 수신 전 `while isCurrent`, 상태 방출 전 200에서 검사 | 이전 연결 참조만 사용 | 아래 JSON·echo의 프레임이 반환하면 반복 |
| 277 구독 변경 `approvalKeyProvider` | 진입 전 검사 없음. 복귀 후 세대·동일 연결 검사, 오류는 종료 | 추가 연결·루프 없음 | 이미 교체된 뒤에도 발급을 시작하거나 앞서 시작한 발급이 살아남을 수 있음(F-02) |
| 280 구독 추가 `conn.send` | 복귀 후 검사 없이 다음 추가·제거 송신 가능. 오류는 종료 | 지역 연결에 고정 | 이미 대기 중인 변경 Task가 끝날 때까지 유지(F-02) |
| 283 구독 제거 `conn.send` | 복귀 후 검사 없이 다음 제거 송신 가능. 오류는 종료 | 지역 연결에 고정 | 280과 동일 |
| 296 `handleJSON` | 결과를 257로 반환 | 수신 루프가 넘긴 연결로 처리 | 메시지당 처리 프레임 1개 |
| 312 PINGPONG `conn.send` | 오류를 무시하고 257로 `false`를 반환. 다음 `receive` 앞에서 세대 검사 | echo가 대기하면 구세대 Task와 새 Task가 겹칠 수 있음(F-01) | echo 완료 전 같은 루프에서 두 번째 수신을 시작하지 않음 |

| plan의 결함 | 코드 경로 판정 |
| --- | --- |
| 1. 취소된 Task의 대기 0 재귀 | **WS 경로 닫힘.** 취소된 sleep은 종료하고 모든 실패는 198–225에서 대기·종료 중 하나를 택한다. REST는 이미 취소된 호출과 sleep 중 취소 오류를 전파한다. sleep이 성공한 뒤 `lastCallAt` 쓰기 전에 취소되는 경계는 F-05에 남는다. |
| 2. 송신·수신 실패의 이중 재연결 | **닫힘.** 최초 송신과 수신은 한 `runConnection`의 같은 Task에서 순차 수행하며 재시도 결정 지점은 하나다. 구독 변경 송신의 catch는 재연결을 시작하지 않는다. `KISWebSocketClient.swift:194–225,249–287` |
| 3. 상호 재귀 프레임 누적 | **원래 경로 닫힘.** 실패만 이어지는 단일 세대에서 회차별 프레임이 반환하므로 시도 수에 비례하지 않는다. 외부 교체·구독 변경이 겹치면 F-01·F-02의 대기 Task가 남을 수 있다. |
| 4. 교체 뒤 여러 루프·소켓 및 남의 소켓 수신 | **부분 닫힘.** `generation` 및 지역 연결 참조로 재시도 권한은 한 세대 이하이며, 새 connector 전 구 연결에 `close()`가 호출된다. 옛 루프는 새 연결을 수신하지 않는다. 종료가 확인된 루프를 한 개로 제한한다는 계약은 F-01에서 깨진다. |
| 5. 재시도 상한·안정 판정 없음 | **닫힘.** 표준 상한 8, 구독 성공부터 단조 시계로 60 s 이상 유지되면 다음 실패 계수 1, 그 외 +1이다. 상한 도달 시 `.gaveUp` 1회 방출 후 반환한다. `KISWebSocketClient.swift:67–69,207–216,247–270` |
| 6. stop 뒤 실시간 이벤트 소실 | **원래 경로 닫힘.** `stop()`은 WS만 닫고 `wsTask`는 한 번 생성된다. `beginRealtime`을 다시 호출하면 이전 스트림에서 연결 이벤트가 두 번째로 전달된다. 사용자 경로에서 REST 처리 중 멈춘 `start()`가 `stop()` 이후 연결을 되살리는 경우는 F-03에 남는다. `Sources/PMCore/Service/QuoteService.swift:84–94,105–109,129–150`, `swift-test.log:196–197` |

## 회귀 (C)

**PASS.** `git diff main...HEAD --stat -- Tests/`는 7개 파일 991줄 추가, 삭제 0이다. `--name-status` 7줄이 모두 `A`다. `main`의 기존 XCTest에서 `(클래스, 메서드)`를 추출해 마지막 전체 실행 로그의 `started`·`passed`와 대조했다. 시작·통과 집합이 일치하고, 기존·신규의 미분류·누락·중복은 모두 0이다.

| 모집단 | 기존 | 신규 | 최종 로그 |
| --- | ---: | ---: | --- |
| PMCore | 74/74 | 21/21 | `swift-test.log:1–238`, 총 95/95, 실패 0. Keychain 5/5는 `:126–138` |
| AppTests | 20/20 | 5/5 | `apptests.log:250–326`, 총 25/25, 실패 0. Debug 실행 명령 `:2`, PMCore 및 앱 링크 `:92–114`, AppTests 링크 `:189` |

`swift-test-repeat.log:1–3`은 21개 실행과 실패 0을 세 차례 기록한다. 해당 파일에는 개별 테스트 이름이나 간격 원시값이 없다. T-05 샌드박스 실행의 Keychain 5건 오류는 최종 전체 로그에서 해소됐고, 당시 AC-11 1건의 계산 실패도 최종 로그에서 해소됐다. `orders/T-05-tests.result.md:84–93,168–188`, `swift-test.log:83–91,126–138`

## 형식 (D)

- **가나 PASS.** 발주문의 `git grep -nP`를 지정 경로에 실행해 일치 0행, 종료 1을 확인했다. 양성 대조는 기존 `Tests/AppTests/WatchlistViewModelRefreshTests.swift:25`의 가나 주석 1행이다.
- **한국어만 FAIL.** 새 테스트의 진단 문구는 한국어다. `SUBSCRIBE SUCCESS`는 발주의 프로토콜 픽스처 값이다. 제품 diff에는 영어만으로 된 신규 주석 `SECTION: TRANSPORT`, `SECTION: RECONNECT_POLICY`, `SECTION: CLIENT`, `MARK: - Reconnect loop`가 있다. `Sources/PMCore/Network/KISWebSocketClient.swift:3,43,82,188`
- **확정안 범위 FAIL.** 제품 변경은 T-01–04의 다섯 파일에서 발생했다. 기존 호출부는 기본 인자로 계속 동작한다. 다만 plan이 유지하라고 지정한 `init(session:approvalKeyProvider:)` 선언을 `init(session:url:policy:approvalKeyProvider:)`로 교체해 제품용 공개 초기화 API에 두 설정 인자를 추가했다. `isLoopActive`는 AC-01 관측값에 해당한다. 구독 변경에서 await 뒤 재확인이 빠진 부분은 F-02에 기록했다. `plan.md:32–52,55`, `Sources/PMCore/Network/KISWebSocketClient.swift:121–144`, `Sources/PMCore/Service/QuoteService.swift:46–58`

## 스냅숏 (E)

**PASS.** 두 PNG를 직접 열었다. `ws-gaveup-banner.png`(640×132 px)는 «실시간 연결 끊김»과 테두리를 포함한 «다시 시도» 버튼을 모두 표시한다. `ws-reconnecting-banner.png`(640×124 px)는 «실시간 연결 끊김 — 재연결 중»을 표시한다. 두 이미지에서 글자나 버튼 잘림이 보이지 않았다. 동일 좌표 `(4,85)`의 배너 배경은 두 PNG 모두 RGBA `(240,230,210,255)`였고 글자 내부 픽셀에도 동일한 `(146,64,14,255)`가 확인됐다. 저장 PNG의 SHA-256은 로그가 가리킨 임시 원본 두 장과 각각 일치한다.

| PNG | SHA-256 |
| --- | --- |
| `ws-gaveup-banner.png` | `e7da242f110dc985ce03bef97b06b5b71edc5a013a733f7b01cace4899d2fab3` |
| `ws-reconnecting-banner.png` | `091cc3797d48c1af0894d17b01deb1705d34127e2c320e25e752b58613e9bbdf` |

촬영은 `.wsDisconnected`와 정지 플래그를 렌더 전후 확인한 320 pt `MarketStatusHeader`, scale 2에서 수행됐다. 버튼의 `refresh()` 연결은 소스로 확인했다. `apptests.log:278–281`, `Tests/AppTests/WatchlistViewModelRealtimeTests.swift:122–144`, `App/Views/MarketStatusHeader.swift:11–17,164–205`

## 결함 목록

P1은 사용자가 보는 정지·중지 여정 위반, P2는 실행 수명 계약·테스트 관측·형식 위반이다. 제품 재현은 코드 경로로 도출한 호출 순서다.

| ID · 심각도 | 근거 | 재현 순서 및 결과 |
| --- | --- | --- |
| F-01 · P2 | `Sources/PMCore/Network/KISWebSocketClient.swift:159–164,182–185,194–200,237–245` | `connect(A)`의 approval을 취소 비협조형 주입 provider로 보류 → `connect(B)` → B의 approval 진입 확인 → A 해제. A와 B의 루프 Task가 동시에 미종료 상태이며 같은 구간을 반복하면 미종료 Task가 교체 횟수만큼 남을 수 있다. A는 해제 후 세대 검사에서 종료하므로 추가 connector나 재시도는 만들지 않는다. `isLoopActive`는 최신 핸들 유무만 반환한다. |
| F-02 · P2 | `Sources/PMCore/Network/KISWebSocketClient.swift:168–185,274–287` | 연결 A에서 구독 집합을 여러 번 바꾸고 각각의 approval을 보류 → `disconnect()` 또는 `connect(B)` → A의 변경 Task들이 취소되지 않고 남는다. 교체 뒤 시작된 Task도 세대 확인 전에 발급기를 호출할 수 있다. 여러 코드 송신의 첫 `send` 완료와 actor 복귀 사이 교체하면 다음 송신도 닫힌 A에 호출된다. 재연결 루프 및 새 연결은 만들지 않는다. |
| F-03 · P1 | `Sources/PMCore/Service/QuoteService.swift:84–94,105–109,129–132`, `App/ViewModels/WatchlistViewModel.swift:170–180,232–244` | 장중 `start`의 REST 로드를 보류 → 장 마감 또는 마지막 종목 삭제로 `stop()` 완료 → REST 응답 반환. 먼저 시작한 호출이 저장해 둔 장 상태와 종목으로 `connect`를 실행해 소켓을 다시 연다. 반대로 장 외 `start`의 REST를 지연시킨 뒤 장중 `start`가 새 소켓을 연 경우, 옛 장 외 분기가 복귀하며 새 소켓을 닫을 수 있다. |
| F-04 · P1 | `App/ViewModels/WatchlistViewModel.swift:129–136,205–214`, `App/Views/MarketStatusHeader.swift:104–108`, `Tests/AppTests/WatchlistViewModelRealtimeTests.swift:38–63` | 정상 시세 → `.connection(false)` → 정지 오류 → «다시 시도»로 `.loading` 진입 → 정상 시세·구독 성공 없이 정지 오류 재수신. `realtimeGaveUp=true`, `isRefreshing=false`가 되지만 상태는 `.loading`이어서 정지 배너가 선택되지 않는다. REST가 실패한 경우 네트워크 오류 배너가 우선된다. |
| F-05 · P2 | `Sources/PMCore/Network/KISRESTClient.swift:85–94`, `Tests/PMCoreTests/ThrottleQueueTests.swift:6–34` | 정상 호출 직후 다음 호출을 제한 대기에 넣음 → sleep이 성공으로 완료됐으나 actor가 복귀하기 전에 해당 Task 취소 → actor 복귀. 진입 시점에만 취소를 직접 검사하므로 취소된 호출이 `lastCallAt`을 갱신할 경로가 남는다. WS 호출자의 세대 가드는 이 경로에서 추가 소켓 생성을 막는다. |
| F-06 · P2 | `Tests/PMCoreTests/KISWebSocketClientTests.swift:27–172,349–355`, `Tests/PMCoreTests/KISWebSocketIntegrationTests.swift:20–34` | AC-02·03·04·05·08의 관측 누락. 시도별 생성 대신 합계, approval 시작 대신 생성 시점, 대기 동기화 없는 50회, 해제 후 시도 대신 연결, 정지 전후 시도 대신 마지막 총계로 단정한다. 표의 각 조건을 깨는 호출 순서가 해당 테스트의 단정을 통과할 수 있다. |
| F-07 · P2 | `Sources/PMCore/Network/KISWebSocketClient.swift:3,43,82,129–144,188`, `plan.md:32` | `main...HEAD` 추가 주석을 읽으면 영어 전용 제목이 나온다. 공개 생성자 선언을 기존 시그니처로 조회하면 `url`·`policy`를 추가한 시그니처만 남아 있다. |

## 미검증

- AC-14와 게이트 ②는 사용자 판정 대상이다. 장중 KIS 실접속, 실제 OS 소켓 종료 시점·최고치, 5분 CPU·footprint는 이 판에서 측정하지 않았다. AC-08의 닫힌 루프백 포트 실행은 공급된 로그의 범위다.
- F-01–F-05의 경합 호출 순서는 정적 경로 판정이다. 최종 로그에는 해당 순서의 실측이 없다. 원본 장애 샘플의 footprint는 16.4G, 피크 26.7G이며 기존 `startReceiver`와 반복 `scheduleReconnect` 스택은 `PARAGON-MB_2026-12-07_103318_5Rt9.sample.txt:18–19,1169–1180`에서 확인했다. 원본 장애를 촉발한 실제 호출 순서는 샘플로 특정할 수 없다.
- E의 관찰 범위는 제공된 헤더 렌더 2장이다. 라이브 메뉴바에서 버튼을 클릭하는 통합 여정은 실행하지 않았다.
- 기록 직전 입력 확인에서 브랜치·HEAD·main과 추적 `App/`, `Sources/`, `Tests/`, `versions/ws-reconnect-loop/`의 `shasum -a 256` 목록 합성 해시(`0335f91ad3ae3081aa27777958b5964d058382efb8ca285e83415701dcc3f9d5`)가 시작 값과 일치했다. 시작 시 미추적 파일은 실행기가 만든 `qa/q1-verdict.last.md` 1개였다.
