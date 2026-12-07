verdict: FAIL

# Q-1 r2 판정 · ws-reconnect-loop

검사 축은 r1 F-01–F-07과 r1에서 PASS였던 AC-01 · 06 · 07 · 09 · 11 · 12 · 13의 직접 영향 경로다. r1 `457239b`에서 `fix/ws-reconnect-loop`의 `4a02bce`까지의 diff, `main`의 `d9bb407`, 제공된 실행 로그를 대조했다. 코드 경로와 기존 실행 증거를 함께 확인한 시점에서 판정을 닫았다. 빌드·테스트 명령 재실행은 0회다.

**F-04의 REST 조회 실패 동반 경로에서 정지 배너 계약 위반이 남는다.** F-02와 F-05의 제품 수정은 r1의 호출 순서를 코드에서 차단하지만 해당 경계의 실행 단정이 빠져 있다. F-06은 4개 AC의 관측 누락을 닫았고 AC-08의 정지 이벤트 발행 시점 계수는 여전히 확인할 수 없다.

## r1 결함별 판정 표

로그 경로 `evidence/r2/`는 이 문서 기준이다. 코드·테스트 경로는 repo 루트 기준이다.

| F-ID | 처리 | 판정 | 근거 파일:줄 |
| --- | --- | --- | --- |
| F-01 | 현재 세대의 재시도 권한으로 계약 정정 · 미반환 I/O는 Follow-up | **PASS. Follow-up 수용.** `connect(B)`는 세대 증가와 A 취소 뒤에 B 루프를 만든다. 보류된 A의 발급이 반환되면 성공은 세대 검사에서, 오류는 발급 catch와 루프의 세대 검사에서 끝난다. A는 추가 시도·연결 생성을 시작할 수 없다. 이미 열린 자기 연결의 잔여 정리는 지역 참조에만 하고, 상태·이벤트와 루프 슬롯의 갱신은 현재 세대에만 허용한다. `isLoopActive`는 현재 루프 슬롯을 센다. | `plan.md:34–37,90–91`, `q1-verdict.md:92`, `Sources/PMCore/Network/KISWebSocketClient.swift:119–123,158–164,178–227,235–272,294–324` |
| F-02 | 구독 변경 작업의 발급 전과 각 송신 전 세대·연결 확인 | **FAIL (실행 증거 누락).** 교체가 작업 진입보다 먼저면 발급 전 가드가 반환한다. 발급 또는 첫 송신 대기 중 교체하면 다음 송신을 가드가 차단한다. 테스트 3개는 발급 시작 이후의 해제·교체와 첫 송신 대기 중 교체를 재현했다. 닫힌 연결에도 호출을 세는 `sendCalls`, 발급 수와 생성 수를 단정한다. 교체 뒤 변경 작업이 처음 진입하는 순서는 세 테스트 어디에서도 강제하지 않는다. 이미 시작된 발급의 완료까지는 허용된다. | `q1-verdict.md:93`, `Sources/PMCore/Network/KISWebSocketClient.swift:169–186,275–289`, `Tests/PMCoreTests/KISWebSocketClientTests.swift:285–378,475–482`, `Tests/PMCoreTests/Support/FakeWebSocket.swift:43–55`, `evidence/r2/swift-test.log:123–128`, `../orders/T-05b-tests.result.md:75–82,120,124` |
| F-03 | REST 복귀 뒤 `runEpoch` 확인 | **PASS.** `start()`·`stop()`이 세대를 올린다. REST에서 돌아온 옛 `start()`는 장중 연결과 장 외 해제 양쪽 분기 전에 반환한다. 지연 토큰 요청으로 초기 로드를 보류한 두 테스트는 `stop()` 완료 또는 새 장중 연결 관측이 옛 호출의 완료보다 먼저였음을 단정한다. 200 ms 후 각각 생성·연결 이벤트 0 및 비활성, 생성 1·기존 새 연결 열림·루프 활성까지 단정한다. | `q1-verdict.md:94`, `Sources/PMCore/Service/QuoteService.swift:90–103,115–134,140–144`, `Tests/PMCoreTests/QuoteServiceRealtimeTests.swift:72–144`, `evidence/r2/swift-test.log:212–215` |
| F-04 | `.loading`에서 정지 오류가 오면 `.wsDisconnected` 전환 | **FAIL (r1 제품 경로 잔존).** 기본 경로는 수정됐다. AC-10b가 `정상 시세 → 끊김 → 정지 → refresh → .loading → 다시 정지`를 재현하고 `.wsDisconnected`, `realtimeGaveUp=true`, `isRefreshing=false`를 단정한다. r1에 명시된 개별 REST 조회 실패 동반 경로에서는 `.loadFailed`가 켜진 뒤 정지 이벤트가 와도 그 플래그가 남는다. 헤더가 `.networkError`를 먼저 선택해 버튼은 나오지만 AC-10의 «실시간 연결 끊김» 대신 «네트워크 연결을 확인해 주세요»를 표시한다. AC-10b는 이 분기를 입력하지 않는다. | `q1-verdict.md:95`, `plan.md:50–52,65`, `Sources/PMCore/Service/QuoteService.swift:96–102,123–134`, `App/ViewModels/WatchlistViewModel.swift:108–137,205–215`, `App/Views/MarketStatusHeader.swift:104–108,164–194`, `Tests/AppTests/WatchlistViewModelRealtimeTests.swift:65–82`, `evidence/r2/apptests.log:345–346` |
| F-05 | ThrottleQueue sleep 성공 뒤 취소 재확인 | **FAIL (실행 증거 누락).** r1의 `sleep 성공 → actor 복귀 전 취소` 순서에서는 새 `checkCancellation()`이 `lastCallAt` 쓰기 전에 던진다. AC-12b는 300 ms 제한에서 약 100 ms 시점의 취소와 310 ms 시점의 후속 통과를 검사한다. 이 순서에서는 기존 `try await Task.sleep`도 취소 오류를 낼 수 있다. 테스트가 sleep의 정상 완료와 actor 재개 사이에 취소를 넣지 않아 새 가드의 효과는 정적으로만 확인했다. | `q1-verdict.md:96`, `Sources/PMCore/Network/KISRESTClient.swift:85–95`, `Tests/PMCoreTests/ThrottleQueueTests.swift:46–79`, `evidence/r2/swift-test.log:223–224`, `../orders/T-05b-tests.result.md:115,120` |
| F-06 | AC-02 · 03 · 04 · 05 · 08 관측 단정 보강 | **FAIL (AC-08 발행 시점 관측 누락).** 시도별 생성, 발급 간격, 대기 중 교체 50회, 해제 뒤 카운터 관측과 실연결의 발급·생성 교대까지 보강됐다. AC-08의 시도 수 첫 표본은 발행 후 스트림 기록과 폴링을 거쳐 별도로 읽은 값이다. 아래 표에 각 단정의 도달 범위를 기록했다. | `q1-verdict.md:14–20,97`, `plan.md:57–63`, `Tests/PMCoreTests/KISWebSocketIntegrationTests.swift:21–39`, `Tests/PMCoreTests/Support/FakeWebSocket.swift:175–208,232–247`, `evidence/r2/swift-test.log:101–116,135–139` |
| F-07 | 변경 없음 · 기존 표제 관례와 호출 호환 인정 | **PASS.** `git show main:Sources/PMCore/Network/KISWebSocketClient.swift`에 영어 `SECTION`과 `MARK`가 모두 있다. 기존 초기화 호출은 `url`과 `policy`의 기본값으로 계속 컴파일되며 실제 `QuoteService` 호출 형태가 같다. 이 판정의 호환 범위는 repo의 기존 초기화 소스 호출이다. | `plan.md:32,81`, `main:Sources/PMCore/Network/KISWebSocketClient.swift:9,21,35–38,47,70,209`, `Sources/PMCore/Network/KISWebSocketClient.swift:130–138`, `Sources/PMCore/Service/QuoteService.swift:49–62`, `evidence/r2/apptests.log:52–66,106` |

### F-06 보강 단정 대조

| AC | 판정 | 관측과 근거 |
| --- | --- | --- |
| AC-02 | **PASS** | 승인 실패는 생성 0. 송신·수신 실패는 최고 미종료 연결 수 ≤1, 발급·생성 동수와 각 `발급ᵢ ≤ 생성ᵢ < 발급ᵢ₊₁`을 단정한다. r1의 `[2, 0, 1, 1]` 같은 합계 일치 사례는 교대 검사에서 걸린다. `Tests/PMCoreTests/KISWebSocketClientTests.swift:27–71`, `Tests/PMCoreTests/Support/FakeWebSocket.swift:127–139,164–185`, `evidence/r2/swift-test.log:101–108` |
| AC-03 | **PASS** | 지터 0의 정책 대기 20 · 40 · 80 ms와 허용 오차 −10 ms에서 발급 시작 기준 세 간격의 하한 10 · 30 · 70 ms를 모두 단정한다. 생성 시각 단정도 유지된다. `Tests/PMCoreTests/KISWebSocketClientTests.swift:73–85,506–512`, `Tests/PMCoreTests/Support/FakeWebSocket.swift:164–169,250–254`, `evidence/r2/swift-test.log:109–110` |
| AC-04 | **PASS** | 첫 연결이 닫히고 첫 대기 계산 신호가 기록되면 `disconnect → connect`한다. 50회 모두 교체 전 발급·생성 각 1과 새 루프의 첫 발급 간격 ≥10 ms를 확인한다. 마지막 교체 후 `.gaveUp`, 추가 시도 정확히 4회, 발급 간격 세 하한, 전체 최고 미종료 연결 ≤1을 단정한다. `Tests/PMCoreTests/KISWebSocketClientTests.swift:115–184,506–512`, `evidence/r2/swift-test.log:113–114` |
| AC-05 | **PASS** | 구독 성공을 확인한 연결의 해제 전과 300 ms 관측 뒤에 시도·발급·생성 카운터가 각각 같으며, `.gaveUp`과 추가 `.disconnected`는 0을 단정한다. `Tests/PMCoreTests/KISWebSocketClientTests.swift:186–210`, `evidence/r2/swift-test.log:115–116` |
| AC-08 | **부분 충족 · FAIL** | `URLSessionKISWebSocketConnection`으로 `127.0.0.1:1`에 시도한다. 생성 3, 발급·생성 교대, 래퍼 `close()` 기준 최고 미종료 연결 ≤1, 비활성·정지 1회를 단정한다. 정지를 관측한 직후와 200 ms 뒤(정책 대기 합의 3배인 180 ms 이상)의 시도 수도 비교한다. 첫 읽기는 스트림 소비, 대기 간격을 5 ms로 설정한 폴링, 별도 actor 접근을 거친다. 발행 직후 첫 읽기 전에 3번째 시도가 시작돼도 두 읽기가 모두 3이면 통과한다. 현재 제품은 상한 분기에서 발행하고 즉시 반환한다. `Tests/PMCoreTests/KISWebSocketIntegrationTests.swift:6–39,59–65,89–93`, `Tests/PMCoreTests/Support/FakeWebSocket.swift:193–208,232–247`, `Sources/PMCore/Network/KISWebSocketClient.swift:195–217`, `evidence/r2/swift-test.log:135–139` |

## 영향 범위

아래 PASS는 r1에서 이미 통과한 조건의 회귀 판정이다. AC-12의 추가 경계는 F-05에 기록했다.

| AC | 판정 | 수정 diff가 닿는 경로 및 실행 증거 |
| --- | --- | --- |
| AC-01 | **PASS** | 승인 실패와 송신 실패 각각 상한 4·정지 1·현재 슬롯 비활성, 500 ms 뒤 시도 수 불변을 단정한다. 500 ms는 정책 대기 합의 3배 420 ms 이상이다. 재연결 루프와 초기 송신의 제품 로직에는 r1 이후 변경이 없다. `Tests/PMCoreTests/KISWebSocketClientTests.swift:27–54,488–503`, `evidence/r2/swift-test.log:101–106` |
| AC-06 | **PASS** | 변경된 구독 송신은 정렬된 추가 `1` 다음 제거 `2` 순서를 유지한다. 연결 전후 변경 처리, 구독 성공·거절, 두 틱 시세·원문 PINGPONG echo의 기존 3개 테스트가 통과했다. `Sources/PMCore/Network/KISWebSocketClient.swift:169–175,275–285,294–345`, `Tests/PMCoreTests/KISWebSocketClientTests.swift:212–283,380–393`, `evidence/r2/swift-test.log:117–122` |
| AC-07 | **PASS** | 실패 계수·안정 판정 코드는 r1 이후 변경이 없다. 안정 연결 뒤 10번째 연결까지 지속, 즉시 절단은 4회 상한, 끊김 이벤트 중복 억제의 3개 관련 테스트가 통과했다. `Sources/PMCore/Network/KISWebSocketClient.swift:195–225`, `Tests/PMCoreTests/KISWebSocketClientTests.swift:395–445`, `evidence/r2/swift-test.log:103–104,129–132` |
| AC-09 | **PASS** | `stop()`의 추가 동작은 세대 증가다. 동일 서비스에서 연결 이벤트 1 → 중지·닫힘 → 연결 이벤트 2, 정지 오류 매핑의 기존 2개가 통과했다. 공개 `start()` 경합 두 건도 통과했다. `Sources/PMCore/Service/QuoteService.swift:115–120,140–162`, `Tests/PMCoreTests/QuoteServiceRealtimeTests.swift:27–70`, `evidence/r2/swift-test.log:207–217` |
| AC-11 | **PASS** | 정책 함수와 테스트의 r1 이후 코드 변경 없이 지터 0 수열, 양단과 상한, 큰 실패 계수의 3개 테스트가 통과했다. `Sources/PMCore/Network/KISWebSocketClient.swift:67–78`, `Tests/PMCoreTests/KISReconnectPolicyTests.swift:5–29`, `evidence/r2/swift-test.log:92–99` |
| AC-12 | **PASS (r1 범위)** | 진입 전 취소와 정상 연속 호출의 기존 2개가 통과했다. 추가한 대기 중 취소도 통과했다. `Sources/PMCore/Network/KISRESTClient.swift:85–95`, `Tests/PMCoreTests/ThrottleQueueTests.swift:6–79`, `evidence/r2/swift-test.log:218–226` |
| AC-13 | **PASS** | `main`의 XCTest 클래스·메서드 쌍을 r2 `started`와 `passed`에 대조했다. PMCore 기존 74/74 + 추가 27 = 101/101, AppTests 기존 20/20 + 추가 6 = 26/26, 실패·누락·중복 0이다. Debug 앱·PMCore·AppTests 링크와 `TEST SUCCEEDED`를 확인했다. `evidence/r2/swift-test.log:1–258`, `evidence/r2/apptests.log:2,106,181–190,244,296–383` |

메인 반복 로그의 6줄은 27개·실패 0을 회차마다 두 집계로 기록한 3회분이다. 반복 로그에는 집계만 기재돼 있다. 수탁 보고에는 Keychain 5개와 실소켓 1개를 뺀 95개 전수와 보강 11개 × 5회가 있고, 메인 전수 로그에는 Keychain 5개·실소켓 1개·AC-10b의 실제 통과 줄이 있다. `evidence/r2/swift-test-repeat.log:1–6`, `../orders/T-05b-tests.result.md:16–73,117–120`, `evidence/r2/swift-test.log:135–152,255–258`, `evidence/r2/apptests.log:345–346,372–383`

r2 AppTests 로그가 가리킨 임시 헤더 PNG 두 장을 직접 열었다. 정지 640×132 px와 재연결 중 640×124 px 모두 경고색이며, 정지 화면의 «실시간 연결 끊김»과 «다시 시도»에 잘림이 없다. PNG 픽스처는 정상 시세에서 출발한다. F-04의 REST 실패 동반 분기는 위 헤더 분기 코드로 판정했다. `Tests/AppTests/WatchlistViewModelRealtimeTests.swift:84–108,141–164`, `evidence/r2/apptests.log:333–336`

## 새로 발견

- Follow-up 후보. 정정된 F-01 계약의 예외가 `plan.md` 의도 절과 WS 클래스 요약의 «즉시» 표현에는 반영되지 않았다. 현재 세대에 관한 판정은 확정안 조항을 적용했다. `plan.md:28,34,90–91`, `Sources/PMCore/Network/KISWebSocketClient.swift:84–86,119–123`
- Follow-up 후보. 이미 REST 대기 중인 옛 `start()`의 초기 시세·오류 방출은 epoch 검사보다 앞선다. r2 정지 테스트도 옛 `.authFailed` 전달 1회를 단정한다. 이번 F-03의 WS 열기·닫기 계약에는 영향을 주지 않는다. `Sources/PMCore/Service/QuoteService.swift:90–102,123–134`, `Tests/PMCoreTests/QuoteServiceRealtimeTests.swift:94–103,133–143`

## 미검증

- 취소 비협조형 발급기를 사용한 F-01의 실제 Task 중첩 수명, F-02의 교체 뒤 구독 변경 작업 최초 진입, F-05의 sleep 정상 완료와 actor 복귀 사이 취소는 실행 증거가 없다. F-04의 REST 실패 동반 상태는 라이브 메뉴바에서 재현하지 않았다. AC-08의 `.gaveUp` 발행 순간 계수와 실제 OS 소켓 종료 시점도 관측하지 않았다.
- AC-14의 장중 KIS 실접속, 새로고침 연타 뒤 실제 소켓 최고치, 5분 CPU·footprint, 게이트 ②의 사용자 확인은 이 판 범위 밖이다. `plan.md:70,85`
- 기록 직전 HEAD와 `main`, 보호 입력 7개(plan, r1 판정문, 수탁 결과 2개, r2 로그 3개)의 SHA-256을 착수 값과 대조했다. `git status --porcelain=v1 --untracked-files=all`에서 기록 전 미추적 항목은 착수 때부터 있던 0바이트 실행기 파일 `qa/q1-r2-verdict.last.md` 한 건이다.
