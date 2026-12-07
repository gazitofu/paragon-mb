# T-05b 테스트 보강 결과

## 변경 파일

| 파일 | 보강 내용 | 신규 테스트 |
| --- | --- | ---: |
| `Tests/PMCoreTests/Support/FakeWebSocket.swift` | 발급 호출 번호별 비동기 지연과 시각 기록, 발급·생성 교대 단정, 닫힌 연결을 포함한 송신 호출 계수와 첫 연결 송신 보류 | 0 |
| `Tests/PMCoreTests/KISWebSocketClientTests.swift` | 송·수신 실패의 시도별 생성과 발급 간격, 대기 중 교체 50회, 해제 뒤 계수, 구독 변경 경합 세 가지 | 3 |
| `Tests/PMCoreTests/KISWebSocketIntegrationTests.swift` | 재연결 정지 관측 직후와 관측창 끝의 시도 수, 실연결 생성과 발급 호출 교대 | 0 |
| `Tests/PMCoreTests/QuoteServiceRealtimeTests.swift` | 고정 장 시각과 지연 토큰 실패를 주입한 `start()` 경합 두 가지 | 2 |
| `Tests/PMCoreTests/ThrottleQueueTests.swift` | 대기 중 취소 오류 지연과 다음 정상 호출 지연 | 1 |
| `Tests/AppTests/WatchlistViewModelRealtimeTests.swift` | 끊김과 정지 뒤 새로고침이 `.loading`에 있을 때 정지 이벤트 재수신 | 1 |

실행 기준은 `fix/ws-reconnect-loop`의 `30e6e27`이다. 발주에 기재된 `0c54e70`과의 커밋 차이는 발주문 추가 1건이고, 제품 코드·테스트·plan·판정문 입력은 착수 때 일치했다. 시작 시 미추적 파일 `T-05b-tests.last.md`는 실행기용 0바이트 파일이었다. 산출물은 이 결과 파일과 위 테스트 파일 6개다.

## 실행 명령과 출력

**SwiftPM 전수 · 종료 0 · 95개 통과 · 출력 끝 30줄 원문**

Keychain 5개와 실소켓 1개를 제외했다. 실소켓 테스트 소스는 최초 SwiftPM 빌드에서 컴파일됐다. 모듈 캐시와 빌드 경로는 임시 디렉터리를 사용했다.

```sh
CLANG_MODULE_CACHE_PATH=/private/tmp/paragon-t05b.f78G5HUb/module-cache swift test --build-system native --scratch-path /private/tmp/paragon-t05b.f78G5HUb/build --manifest-cache local --disable-sandbox --skip 'KeychainStoreTests|KISWebSocketIntegrationTests'
```

```text
Test Case '-[PMCoreTests.TokenManagerTests testFetchesOnceWhenValid]' started.
Test Case '-[PMCoreTests.TokenManagerTests testFetchesOnceWhenValid]' passed (0.000 seconds).
Test Case '-[PMCoreTests.TokenManagerTests testInvalidateForcesRefetch]' started.
Test Case '-[PMCoreTests.TokenManagerTests testInvalidateForcesRefetch]' passed (0.000 seconds).
Test Case '-[PMCoreTests.TokenManagerTests testRefetchesWhenExpired]' started.
Test Case '-[PMCoreTests.TokenManagerTests testRefetchesWhenExpired]' passed (0.000 seconds).
Test Case '-[PMCoreTests.TokenManagerTests testRefetchesWithinRefreshMargin]' started.
Test Case '-[PMCoreTests.TokenManagerTests testRefetchesWithinRefreshMargin]' passed (0.000 seconds).
Test Suite 'TokenManagerTests' passed at 2026-12-07 13:38:28.140.
	 Executed 5 tests, with 0 failures (0 unexpected) in 0.001 (0.001) seconds
Test Suite 'WatchlistStoreTests' started at 2026-12-07 13:38:28.140.
Test Case '-[PMCoreTests.WatchlistStoreTests testLoadCorruptFileReturnsEmpty]' started.
Test Case '-[PMCoreTests.WatchlistStoreTests testLoadCorruptFileReturnsEmpty]' passed (0.002 seconds).
Test Case '-[PMCoreTests.WatchlistStoreTests testLoadMissingFileReturnsEmpty]' started.
Test Case '-[PMCoreTests.WatchlistStoreTests testLoadMissingFileReturnsEmpty]' passed (0.001 seconds).
Test Case '-[PMCoreTests.WatchlistStoreTests testOverwriteReplacesPrevious]' started.
Test Case '-[PMCoreTests.WatchlistStoreTests testOverwriteReplacesPrevious]' passed (0.005 seconds).
Test Case '-[PMCoreTests.WatchlistStoreTests testSaveCreatesIntermediateDirectory]' started.
Test Case '-[PMCoreTests.WatchlistStoreTests testSaveCreatesIntermediateDirectory]' passed (0.002 seconds).
Test Case '-[PMCoreTests.WatchlistStoreTests testSaveEmptyThenLoad]' started.
Test Case '-[PMCoreTests.WatchlistStoreTests testSaveEmptyThenLoad]' passed (0.002 seconds).
Test Case '-[PMCoreTests.WatchlistStoreTests testSaveLoadRoundTripPreservesOrder]' started.
Test Case '-[PMCoreTests.WatchlistStoreTests testSaveLoadRoundTripPreservesOrder]' passed (0.001 seconds).
Test Suite 'WatchlistStoreTests' passed at 2026-12-07 13:38:28.153.
	 Executed 6 tests, with 0 failures (0 unexpected) in 0.012 (0.013) seconds
Test Suite 'PMCorePackageTests.xctest' passed at 2026-12-07 13:38:28.153.
	 Executed 95 tests, with 0 failures (0 unexpected) in 9.485 (9.492) seconds
Test Suite 'Selected tests' passed at 2026-12-07 13:38:28.153.
	 Executed 95 tests, with 0 failures (0 unexpected) in 9.485 (9.492) seconds
[KISQuoteParser] sign 모순: code=005930 signField=2 expected=5 change=-4500 → signed 채택
```

**신규·보강 오프라인 테스트 11개 · 최종 5회 반복**

```sh
CLANG_MODULE_CACHE_PATH=/private/tmp/paragon-t05b.f78G5HUb/module-cache swift test --build-system native --scratch-path /private/tmp/paragon-t05b.f78G5HUb/build --manifest-cache local --disable-sandbox --skip-build --filter 'testAC01_AC02_|testAC02_|testAC03_|testAC04_replacementDuringBackoff_|testAC05_|testAC06d_|testAC09[bc]_|testAC12b_'
```

| 회차 | 종료 코드 | `Selected tests` 집계 원문 |
| ---: | ---: | --- |
| 1 | 0 | `Executed 11 tests, with 0 failures (0 unexpected) in 6.083 (6.085) seconds` |
| 2 | 0 | `Executed 11 tests, with 0 failures (0 unexpected) in 6.168 (6.170) seconds` |
| 3 | 0 | `Executed 11 tests, with 0 failures (0 unexpected) in 6.019 (6.021) seconds` |
| 4 | 0 | `Executed 11 tests, with 0 failures (0 unexpected) in 6.138 (6.140) seconds` |
| 5 | 0 | `Executed 11 tests, with 0 failures (0 unexpected) in 6.275 (6.277) seconds` |

초기 반복의 4회차에 AC-04 1개가 두 단정에서 실패했다. 2회차의 교체 직전에 기존 루프의 발급과 생성이 각각 2회 관측됐다. 첫 생성 시각 기준 10밀리초를 기다리던 픽스처를 첫 실패 뒤 정책 대기 계산 신호를 확인하고 바로 교체하도록 바꿨다. 회차별 횟수와 간격 단정은 유지하고 전수와 5회 반복을 다시 실행했다.

**F-02 수정 전 대조 · 종료 1 · 예상한 단정 1건 실패**

`b3dad31`의 제품 소스를 임시 디렉터리에 추출하고 보강한 웹소켓 테스트와 가짜 연결을 넣어 실행했다. 교체 전에 첫 변경 송신까지 3번 호출됐고, 교체 뒤 이전 연결로 한 번 더 호출돼 총 4번이었다.

```sh
cd /private/tmp/paragon-t05b.f78G5HUb/before-f02
CLANG_MODULE_CACHE_PATH=/private/tmp/paragon-t05b.f78G5HUb/module-cache swift test --build-system native --scratch-path /private/tmp/paragon-t05b.f78G5HUb/before-f02-build --manifest-cache local --disable-sandbox --filter 'testAC06d_reconnectDuringMultipleChanges_'
```

**AppTests 정적 검사 · 종료 0**

`swiftc -frontend -parse`로 수정 파일을 확인했다. 아래 명령으로 앱 관련 소스 4개에서 테스트용 모듈을 만들고 실시간 테스트와 그 모의 서비스가 정의된 파일을 타입 검사했다. 경고는 기존 `WatchlistViewModelRefreshTests.swift`의 불필요한 `await` 8건이었다.

```sh
paragon_scratch=/private/tmp/paragon-t05b.f78G5HUb
paragon_modules="$paragon_scratch/build/arm64-apple-macosx/debug/Modules"
paragon_platform=/Applications/Xcode.app/Contents/Developer/Platforms/MacOSX.platform/Developer
swiftc -parse-as-library -emit-module -enable-testing -module-name PARAGON_MB \
  -module-cache-path "$paragon_scratch/app-module-cache" -I "$paragon_modules" \
  -emit-module-path "$paragon_scratch/PARAGON_MB.swiftmodule" \
  App/DesignTokens.swift App/ViewModels/AddSymbolViewModel.swift \
  App/ViewModels/WatchlistViewModel.swift App/Views/MarketStatusHeader.swift
swiftc -typecheck -F "$paragon_platform/Library/Frameworks" -I "$paragon_platform/usr/lib" \
  -module-cache-path "$paragon_scratch/app-module-cache" -I "$paragon_modules" -I "$paragon_scratch" \
  Tests/AppTests/WatchlistViewModelRealtimeTests.swift Tests/AppTests/WatchlistViewModelRefreshTests.swift
```

## AC ↔ 테스트 대응표 (보강분)

| AC | 테스트 | 관측과 결과 |
| --- | --- | --- |
| AC-02 | `testAC01_AC02_sendAlwaysFails_stopsAtCapAndClosesEachConnection`, `testAC02_receiveAlwaysFails_createsOneConnectionPerAttempt` | 통과. 각 경로에서 발급·생성 동수와 `발급ᵢ ≤ 생성ᵢ < 다음 발급`을 단정했다. |
| AC-03 | `testAC03_sendFailures_respectBackoffBetweenConnections` | 통과. 발급과 생성 각각으로 연속 세 간격의 하한 10·30·70밀리초를 확인했다. |
| AC-04 | `testAC04_replacementDuringBackoff_doesNotLetOldLoopRetry` | 통과. 첫 송신 실패 뒤 대기 중 교체 50회. 회차별 첫 재시도 간격과 기존 단정을 확인했다. 마지막 교체부터 정지까지 시도 4회와 발급 간격 하한 10·30·70밀리초, 전체 동시 연결 최고치 1 이하를 확인했다. |
| AC-05 | `testAC05_disconnectAfterSubscription_staysQuiet` | 통과. 해제 전부터 해제 후 300밀리초까지 시도·발급·연결 생성 수 불변을 단정했다. |
| AC-06d | `testAC06d_reconnectDuringSubscriptionApproval_keepsOldConnectionQuiet`, `testAC06d_disconnectDuringSubscriptionApproval_keepsOldConnectionQuiet`, `testAC06d_reconnectDuringMultipleChanges_stopsSendingOnOldConnection` | 통과. 300밀리초 발급 지연 중 발급 시작 50밀리초 뒤 교체·해제, 또는 추가 2개·제거 1개 중 첫 송신을 보류한 채 교체했다. 각 조치 뒤 600밀리초 동안 첫 연결의 송신 기록과 전체 호출 수가 불변이었다. 발급 중 교체에서 새 연결 첫 구독의 승인 키·유형·거래 ID·종목을 확인했다. |
| AC-08 | `testAC08_closedLoopbackPort_stopsAtThreeRealConnections` | 컴파일 확인. `.gaveUp` 관측 직후 시도 수와 200밀리초 뒤 시도 수를 비교하고 발급과 생성 교대를 단정한다. 관측창은 정책 대기 합의 3배인 180밀리초 이상이다. 실연결 미실행. |
| AC-09b | `testAC09b_stopDuringIntradayInitialLoad_doesNotOpenConnection` | 통과. 한국 표준시 2026-12-08 10:00, 300밀리초 토큰 요청 대기 중 `stop()`, 첫 `start()` 반환 뒤 200밀리초 관측에서 생성과 연결 참 이벤트 0개, 루프 비활성을 단정했다. |
| AC-09c | `testAC09c_staleAfterHoursStart_doesNotCloseNewIntradayConnection` | 통과. 같은 날 20:00으로 시작한 호출을 400밀리초 지연하고 10:00 장중 호출로 먼저 연결했다. 옛 호출 반환 뒤 200밀리초에도 생성 1개, 연결 열림, 루프 활성을 단정했다. |
| AC-10b | `testAC10b_gaveUpWhileLoading_restoresDisconnectedState` | 타입 검사 통과. 시세 수신·끊김·정지·새로고침 후 `.loading`에서 두 번째 정지 이벤트로 `.wsDisconnected`, 정지 플래그 참, 새로고침 플래그 거짓을 단정한다. AppTests 미실행. |
| AC-12b | `testAC12b_cancelWhileWaiting_throwsPromptlyAndDoesNotAdvanceThrottle` | 통과. 최소 간격 300밀리초, 두 번째 호출 약 50밀리초, 취소 약 100밀리초 조건에서 취소 후 50밀리초 미만 오류 전파와 310밀리초 시점 정상 호출의 50밀리초 미만 통과를 단정했다. |

## 막힘

- Keychain 5개, AC-08 실소켓 1개와 AC-10b AppTests 실행은 메인 세션 확인이 남아 있다. 전체 앱 모듈의 직접 컴파일은 SwiftUI 매크로 서버의 `sandbox_apply: Operation not permitted`에서 막혔으며, 관련 소스만 포함한 위 타입 검사는 통과했다.
- AC-06d는 발급이 이미 시작된 상태와 첫 변경 송신이 진행 중인 상태를 재현했다. 교체 뒤 구독 변경 작업이 처음 실행되는 순서는 미측정이다. AC-12b는 대기 중 취소를 재현했다. Q-1 r1 F-05에 적힌 `sleep` 성공과 액터 복귀 사이 취소 경계는 미측정이다.

## 구현 의심

현행 제품을 실행한 범위에서 AC 불일치 재현 0건. F-02 수정 전 대조에서는 `KISWebSocketClient.swift`의 구독 변경 루프(`b3dad31:274–287`)가 다음 송신 전에 연결을 재확인하지 않아 `testAC06d_reconnectDuringMultipleChanges_stopsSendingOnOldConnection`이 실패했다(`Tests/PMCoreTests/KISWebSocketClientTests.swift:374`). 현행 제품의 세대·연결 확인은 `Sources/PMCore/Network/KISWebSocketClient.swift:275–285`에 있고 같은 단정은 전수와 반복 5회에서 통과했다.

