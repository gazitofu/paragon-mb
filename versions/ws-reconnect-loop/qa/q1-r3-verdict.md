verdict: FAIL

# Q-1 r3 판정 · ws-reconnect-loop

- 검사 축은 r2의 F-02 · F-04 · F-05 · F-06 중 AC-08과 r3 diff의 직접 영향 범위다. r2에서 새로 발견한 두 건은 반영 여부만 확인했다.
- 종료 기준은 소스의 제어 순서, 기존 통과·red 출력, 배너 PNG 두 장의 대조다. 검사 대상은 `fix/ws-reconnect-loop`의 `4a02bce..1405f8cbfaf4aebe3a9a68da863719dba0cc9e1f`다. 이번 판정에서 빌드·테스트 재실행은 0회다.

**AC-08의 조기 방출 검출이 남았다.** 닫힌 로컬 포트 통합 테스트는 통과했고, 현행 제품 소스는 세 번째 `close()` 뒤에 `.gaveUp`을 방출한다. 그러나 닫기 전에 방출하고 닫은 뒤에 소비하는 순서도 현재 시각 단정은 통과한다.

## r2 FAIL 축별 판정 표

`plan.md`는 유닛 루트, `evidence/`와 `q1-r2-verdict.md`는 이 문서의 디렉터리, `orders/`는 유닛 루트 기준이다. 제품과 테스트 경로는 repo 루트 기준이다.

| 축 | 처리 | 판정 | 근거 파일:줄 |
| --- | --- | --- | --- |
| F-02 / AC-06d | 작업 진입 전 해제·교체를 동기 actor 확장으로 강제 | **PASS.** 연결 성공과 시세 2건 수신을 기다린 뒤, 같은 actor의 동기 메서드 안에서 `setSubscriptions` → `disconnect` 또는 `connect`를 중단점 없이 호출한다. 예약된 구독 변경은 격리된 `sendSubscriptionChange`에 진입할 때 이미 옛 세대를 받는다. 300 ms 관측에서 옛 연결의 송신 호출 증가 0, 해제 시 전체 발급 증가 0, 교체 시 전체 발급 증가 1과 새 연결의 첫 송신 `035420`·`H0STCNT0`·`tr_type=1`을 단정한다. `sendCalls`는 닫힌 연결에 들어온 호출도 센다. 발급 전 가드만 제거한 red에서 해제의 전체 발급 수와 교체의 발급 증가량이 각각 기대 1에서 실제 2로 바뀌어 두 테스트가 실패했다. | `plan.md:68,82`, `Sources/PMCore/Network/KISWebSocketClient.swift:160–186,235–253,275–285`, `Tests/PMCoreTests/KISWebSocketClientTests.swift:285–324,500–515,565–576`, `Tests/PMCoreTests/Support/FakeWebSocket.swift:43–55,157–169`, `orders/T-05c-tests.result.md:140–164`, `evidence/r3/swift-test.log:122–131` |
| F-04 / AC-10 | REST 실패와 겹칠 때 인증 > 네트워크 > WS 끊김을 유지 | **PASS.** AC-10 문언과 `activeBanner`가 호출하는 `bannerKind`의 순서가 일치한다. `.networkError`의 문구는 «네트워크 연결을 확인해 주세요»이며, `.networkError`와 `.wsGaveUp`의 «다시 시도»는 헤더의 같은 `viewModel.refresh()`에 연결된다. 여정 테스트는 정상 → 끊김 → 새로고침 `.loading` → REST 실패 반영 → 정지 순서를 확인하고, 최종 `.wsDisconnected` · `loadFailed=true` · `realtimeGaveUp=true` · `isRefreshing=false` · `.networkError`를 단정한다. 리터럴 표를 `5×2×2`로 독립 대조한 결과 고유 조합 20개, 기대값 불일치 0개다. 결과 분포는 인증 4 · 네트워크 8 · WS 재연결 중 1 · WS 정지 1 · 배너 없음 6이다. 두 AC-10c 테스트가 AppTests에서 통과했다. | `plan.md:65,82`, `App/Views/MarketStatusHeader.swift:11–16,104–117,167–201`, `App/ViewModels/WatchlistViewModel.swift:129–137,204–215`, `Tests/AppTests/WatchlistViewModelRealtimeTests.swift:84–137,151–169`, `evidence/r3/apptests.log:187–190` |
| F-05 / AC-12 | sleep 주입으로 정상 대기 직후 취소 재현 | **PASS.** 두 번째 호출의 주입 sleeper는 `Task.sleep`이 성공 반환한 뒤 같은 Task를 취소하고 정상 반환한다. 호출측 가드가 `lastCallAt` 쓰기 전에 `CancellationError`를 던지며, 첫 반환 +310 ms 이후 시작한 세 번째 호출은 반환까지 50 ms 미만을 단정한다. sleep 뒤 가드만 제거한 red에서는 두 번째 호출이 오류 없이 끝났고 세 번째가 0.301608625 s 걸려 두 단정이 모두 실패했다. 제품의 기본 sleeper는 r2와 같은 나노초 값으로 `try await Task.sleep(nanoseconds:)`를 부르며 기본 600 ms와 취소 확인 위치가 유지된다. | `plan.md:41,67,82`, `Sources/PMCore/Network/KISRESTClient.swift:77–108`, `Tests/PMCoreTests/ThrottleQueueTests.swift:81–109`, `orders/T-05c-tests.result.md:113–135`, `evidence/r3/swift-test.log:221–231` |
| F-06 / AC-08 | 세 번째 연결의 최초 `close()`와 `.gaveUp` 수신에 단조 시계 기록 | **FAIL (조기 방출 검출 누락).** `receivedAt`은 소비 Task의 `for await` 본문 첫 줄에서 기록한다. `closedAt`은 래퍼 내부 `underlying.close()`가 반환된 직후 첫 1회 기록한다. `방출 < close < 수신`이면 시각 단정은 통과한다. 세 번째 시도가 이미 시작된 상태에서 이 순서가 발생하면 별도로 읽은 시도 수 두 표본도 모두 3일 수 있다. 메인 실소켓 1건의 통과로 수신 순서 단정이 충족됐음을 확인했다. 방출 순서는 현행 제품 소스에서 `runConnection`의 `close()` → 복귀 → 상한 분기의 `yield(.gaveUp)`으로 확인했다. | `plan.md:63,82`, `Tests/PMCoreTests/KISWebSocketIntegrationTests.swift:6–46,77–101`, `Tests/PMCoreTests/Support/FakeWebSocket.swift:188–209`, `Sources/PMCore/Network/KISWebSocketClient.swift:195–218,262–272`, `orders/T-05c-tests.result.md:182`, `evidence/r3/swift-test.log:138–142` |

## 영향 범위

| 변경 경로 | 판정 및 실행 증거 |
| --- | --- |
| `ThrottleQueue` 초기화 · REST 호출 | **PASS.** 제품 `ThrottleQueue()`는 기본 600 ms와 동일한 대기·예외 전파를 사용한다. 기존 호출 세 곳은 `try await`를 유지한다. 진입 전 취소·정상 연속 호출·대기 중 취소의 기존 3건과 추가 경계 1건이 통과했다. `Sources/PMCore/Network/KISRESTClient.swift:85–108,147,175,203`, `evidence/r3/swift-test.log:221–231` |
| `AlertBanner` 접근 수준 · 배너 선택 리팩터 | **PASS.** `private` → 모듈 `internal`로 바뀐 `AlertBanner`가 AppTests에서 `Kind`를 제공한다. r2의 세 입력 및 분기 순서와 헤더의 배너 생성·버튼 경로가 보존된다. 실시간 VM 테스트의 r2 6건과 신규 2건이 통과했다. `App/Views/MarketStatusHeader.swift:11–16,104–117,167–213`, `evidence/r3/apptests.log:172–192` |
| 테스트 지원 파일 `StreamRecorder` | **PASS (기존 소비 경로).** 수신 순서대로 저장한 튜플에서 `recorded`의 값 배열을 복원하며 `waitFor`와 이벤트 집계는 기존 값 배열을 계속 사용한다. 이를 쓰는 WS 단위 테스트 18건(승인·송수신 실패, 간격·50회 교체·해제, 시세·구독·안정 연결 포함)과 QuoteService 실시간 테스트 4건이 통과했다. AC-08의 방출 시점 단정은 위 표에 기록했다. `Tests/PMCoreTests/Support/FakeWebSocket.swift:188–213,228–244`, `evidence/r3/swift-test.log:99–137,210–220` |
| AC-13 회귀 · Debug | **PASS.** r3 XCTest 로그의 `started`/`passed` 클래스·메서드 쌍을 각각 집계했다. PMCore 104/104 = r2 101 + 신규 3, AppTests 28/28 = r2 26 + 신규 2다. 기준선 `d9bb407`의 PMCore 74·AppTests 20과 r2 통과 테스트가 모두 들어 있고, 실패·누락·중복은 각 0이다. 메인 반복 로그는 회차별 30건·실패 0을 3회 기록했다. 반복 로그는 집계만 남아 있다. Debug 테스트 명령 및 `TEST SUCCEEDED`를 확인했다. `evidence/r2/swift-test.log`, `evidence/r2/apptests.log`, `evidence/r3/swift-test.log:8–263`, `evidence/r3/swift-test-repeat.log:1–3`, `evidence/r3/apptests.log:1–2,144–227` |

r3 AppTests 로그에 적힌 `paragon-qa` 원본 두 장을 직접 열었다. `ws-gaveup-banner.png`(640×132 px)는 경고색 바탕에 «실시간 연결 끊김»과 테두리 있는 «다시 시도» 버튼이 잘림 없이 보인다. `ws-reconnecting-banner.png`(640×124 px)는 같은 경고색 바탕에 «실시간 연결 끊김 — 재연결 중»이 보이고 버튼이 없다. repo의 기존 PNG 두 장과 디코딩한 픽셀을 각각 대조했다. 두 쌍 모두 하단 배너 영역(y=76부터 하단까지, 상단 원점)의 RGBA가 같고, RGB 차이는 상단 시각 표시 영역(x=338–412, y=30–45)에 한정된다. `evidence/r3/apptests.log:173–176`, `Tests/AppTests/WatchlistViewModelRealtimeTests.swift:139–149,196–218`, `qa/ws-gaveup-banner.png`, `qa/ws-reconnecting-banner.png`.

## 새로 발견

- r2의 첫 발견은 반영됐다. 의도 절과 WS 클래스 요약 모두 취소된 루프가 진행 중인 I/O가 끝나는 대로 종료된다고 정정됐다. `q1-r2-verdict.md:53`, `plan.md:27–28,82`, `Sources/PMCore/Network/KISWebSocketClient.swift:84–86`.
- r2의 두 번째 발견은 Follow-ups에 반영됐다. REST를 기다리던 옛 `start()`의 시세·오류 방출이 epoch 확인에 앞서고, 옛 `.authFailed`가 새 화면에 닿을 수 있다는 내용이다. `q1-r2-verdict.md:54`, `plan.md:91–92`.

## 미검증

- AC-08에서 `yield(.gaveUp)` 호출 순간의 시각·시도 수와 커널의 소켓 종료 시점은 실행 로그에 없다. 소스에서 제품의 호출 순서를 확인했고, 검출 누락은 기록 위치와 가능한 실행 순서로 판정했다. 조기 방출 변형 실행은 0회다.
- F-04의 REST 실패 동반 배너는 VM 여정과 선택 함수에서 검증했다. 해당 상태의 메뉴바 실화면 렌더와 사용자 버튼 클릭은 미측정이다. PNG 두 장은 일반 WS 끊김·정지 상태다.
- AC-14의 장중 KIS 연결, 새로고침 연타 뒤 실제 소켓 수, 5분 CPU·footprint, 게이트 ② 사용자 확인은 이 판 범위 밖이다. `plan.md:70,86`.

기록 직전 HEAD와 `git status --porcelain=v1 --untracked-files=all`, 보호 문서·로그 및 PNG 11개의 SHA-256을 열람 시점과 대조했다. 착수부터 있던 미추적 파일은 실행기 종료 메시지 `qa/q1-r3-verdict.last.md` 한 건이다.
