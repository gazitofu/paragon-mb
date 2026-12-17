# T-05c 테스트 보강 결과

`fix/ws-reconnect-loop` · 기준 HEAD `682fa5ad9c6dc37dd24a71c201ae763adce427d4` · 2026-12-07 KST

## 변경 파일

| 파일 | 보강 내용 | 신규 테스트 |
| --- | --- | ---: |
| `Tests/PMCoreTests/ThrottleQueueTests.swift` | 두 번째 큐 호출의 실제 대기가 정상 완료된 뒤 현재 Task를 취소한다. 세 번째 호출의 지연도 확인한다. | 1 |
| `Tests/PMCoreTests/KISWebSocketClientTests.swift` | 동기 액터 확장으로 구독 변경 작업 진입 전 해제·교체 순서를 강제한다. | 2 |
| `Tests/PMCoreTests/Support/FakeWebSocket.swift` | `StreamRecorder`에 이벤트 값별 단조 시계 수신 시각을 추가했다. 기존 `recorded`와 `waitFor` API를 유지했다. | 0 |
| `Tests/PMCoreTests/KISWebSocketIntegrationTests.swift` | 기존 통합 테스트에 세 번째 연결의 첫 `close()` 완료와 정지 이벤트 수신 시각의 비교를 추가했다. | 0 |
| `Tests/AppTests/WatchlistViewModelRealtimeTests.swift` | 조회 실패를 동반한 재연결 정지 여정과 배너 입력 20행을 추가했다. | 2 |

기존 단정은 5개 테스트 파일에서 모두 유지했다. 착수 시 추적 파일은 깨끗했고, 이미 존재하던 미추적 실행기 종료 메시지 파일 `versions/ws-reconnect-loop/orders/T-05c-tests.last.md`는 착수·종료 시 SHA-256이 동일했다.

## 실행 명령과 출력

**SwiftPM 테스트 · 종료 0 · 출력 끝 30줄 원문**

이전 T-05와 같은 샌드박스 명령 형식을 사용했다. Keychain 5건과 실소켓 1건을 제외한 98건이 통과했다. SwiftPM은 제외한 실소켓 테스트의 소스도 컴파일했다.

```sh
CLANG_MODULE_CACHE_PATH=/private/tmp/paragon-t05c.zTKOS6a0/module-cache swift test --build-system native --scratch-path /private/tmp/paragon-t05c.zTKOS6a0/build --manifest-cache local --disable-sandbox --skip 'KeychainStoreTests|KISWebSocketIntegrationTests'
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
Test Suite 'TokenManagerTests' passed at 2026-12-07 13:57:32.279.
	 Executed 5 tests, with 0 failures (0 unexpected) in 0.001 (0.002) seconds
Test Suite 'WatchlistStoreTests' started at 2026-12-07 13:57:32.279.
Test Case '-[PMCoreTests.WatchlistStoreTests testLoadCorruptFileReturnsEmpty]' started.
Test Case '-[PMCoreTests.WatchlistStoreTests testLoadCorruptFileReturnsEmpty]' passed (0.004 seconds).
Test Case '-[PMCoreTests.WatchlistStoreTests testLoadMissingFileReturnsEmpty]' started.
Test Case '-[PMCoreTests.WatchlistStoreTests testLoadMissingFileReturnsEmpty]' passed (0.001 seconds).
Test Case '-[PMCoreTests.WatchlistStoreTests testOverwriteReplacesPrevious]' started.
Test Case '-[PMCoreTests.WatchlistStoreTests testOverwriteReplacesPrevious]' passed (0.006 seconds).
Test Case '-[PMCoreTests.WatchlistStoreTests testSaveCreatesIntermediateDirectory]' started.
Test Case '-[PMCoreTests.WatchlistStoreTests testSaveCreatesIntermediateDirectory]' passed (0.002 seconds).
Test Case '-[PMCoreTests.WatchlistStoreTests testSaveEmptyThenLoad]' started.
Test Case '-[PMCoreTests.WatchlistStoreTests testSaveEmptyThenLoad]' passed (0.002 seconds).
Test Case '-[PMCoreTests.WatchlistStoreTests testSaveLoadRoundTripPreservesOrder]' started.
Test Case '-[PMCoreTests.WatchlistStoreTests testSaveLoadRoundTripPreservesOrder]' passed (0.002 seconds).
Test Suite 'WatchlistStoreTests' passed at 2026-12-07 13:57:32.296.
	 Executed 6 tests, with 0 failures (0 unexpected) in 0.016 (0.017) seconds
Test Suite 'PMCorePackageTests.xctest' passed at 2026-12-07 13:57:32.296.
	 Executed 98 tests, with 0 failures (0 unexpected) in 10.580 (10.589) seconds
Test Suite 'Selected tests' passed at 2026-12-07 13:57:32.296.
	 Executed 98 tests, with 0 failures (0 unexpected) in 10.580 (10.590) seconds
[KISQuoteParser] sign 모순: code=005930 signField=2 expected=5 change=-4500 → signed 채택
```

**신규 오프라인 테스트 5회 반복**

AC-06d-entry 2건과 AC-12c 1건을 같은 빌드에서 매회 실행했다. 여섯 실행 로그(전수 1회와 반복 5회)의 통과 줄에서 세 테스트 이름을 각각 확인했다.

```sh
CLANG_MODULE_CACHE_PATH=/private/tmp/paragon-t05c.zTKOS6a0/module-cache swift test --build-system native --scratch-path /private/tmp/paragon-t05c.zTKOS6a0/build --manifest-cache local --disable-sandbox --skip-build --filter 'testAC06d_entry_|testAC12c_'
```

- 1회차 · 종료 0
  ```text
  	 Executed 3 tests, with 0 failures (0 unexpected) in 0.938 (0.939) seconds
  ```
- 2회차 · 종료 0
  ```text
  	 Executed 3 tests, with 0 failures (0 unexpected) in 0.930 (0.932) seconds
  ```
- 3회차 · 종료 0
  ```text
  	 Executed 3 tests, with 0 failures (0 unexpected) in 0.935 (0.936) seconds
  ```
- 4회차 · 종료 0
  ```text
  	 Executed 3 tests, with 0 failures (0 unexpected) in 1.040 (1.042) seconds
  ```
- 5회차 · 종료 0
  ```text
  	 Executed 3 tests, with 0 failures (0 unexpected) in 0.935 (0.937) seconds
  ```

**AppTests 모듈 생성 및 타입 검사 · 각 종료 0**

macOS 13.0과 Swift 5 언어 모드로 앱 소스 4개를 모듈화한 뒤 실시간 테스트와 모의 서비스 정의 파일을 타입 검사했다. 경고 8건은 기존 `WatchlistViewModelRefreshTests.swift`의 불필요한 `await`에서 나왔다.

```sh
paragon_scratch=/private/tmp/paragon-t05c.zTKOS6a0
paragon_modules="$paragon_scratch/build/arm64-apple-macosx/debug/Modules"
paragon_platform=/Applications/Xcode.app/Contents/Developer/Platforms/MacOSX.platform/Developer
swiftc -target arm64-apple-macosx13.0 -swift-version 5 \
  -parse-as-library -emit-module -enable-testing -module-name PARAGON_MB \
  -module-cache-path "$paragon_scratch/app-module-cache" -I "$paragon_modules" \
  -emit-module-path "$paragon_scratch/PARAGON_MB.swiftmodule" \
  App/DesignTokens.swift App/ViewModels/AddSymbolViewModel.swift \
  App/ViewModels/WatchlistViewModel.swift App/Views/MarketStatusHeader.swift
swiftc -target arm64-apple-macosx13.0 -swift-version 5 \
  -typecheck -F "$paragon_platform/Library/Frameworks" -I "$paragon_platform/usr/lib" \
  -module-cache-path "$paragon_scratch/app-module-cache" -I "$paragon_modules" -I "$paragon_scratch" \
  Tests/AppTests/WatchlistViewModelRealtimeTests.swift Tests/AppTests/WatchlistViewModelRefreshTests.swift
```

## 대조 (red)

`git archive HEAD | tar -x -C /private/tmp/paragon-t05c.zTKOS6a0/red`로 사본을 만들고, 수정한 테스트 파일 5개를 덮은 뒤 `cmp`로 원본 작업 트리와 일치함을 확인했다. 대조는 한 번에 가드 한 줄만 제거했다. 두 차례 대조 사이에 REST 파일을 보관한 원본 바이트로 복원했다. 실행 뒤 WS 파일까지 복원해 두 제품 파일과 테스트 파일을 다시 비교하고 임시 사본·대조 빌드·대조 모듈 캐시를 삭제했다.

### AC-12c · sleep 뒤 취소 확인 제거

사본의 `Sources/PMCore/Network/KISRESTClient.swift:98`에서 `try await sleep(...)` 바로 다음 `try Task.checkCancellation()`만 삭제했다. 종료 1. 두 번째 호출에서 `CancellationError`가 빠졌고, 세 번째 호출의 진입부터 반환까지 0.301608625초로 상한 0.05초를 넘었다.

```sh
cd /private/tmp/paragon-t05c.zTKOS6a0/red
CLANG_MODULE_CACHE_PATH=/private/tmp/paragon-t05c.zTKOS6a0/red-module-cache swift test --build-system native --scratch-path /private/tmp/paragon-t05c.zTKOS6a0/red-build --manifest-cache local --disable-sandbox --filter 'testAC12c_'
```

```text
Test Suite 'Selected tests' started at 2026-12-07 13:58:07.350.
Test Suite 'PMCorePackageTests.xctest' started at 2026-12-07 13:58:07.351.
Test Suite 'ThrottleQueueTests' started at 2026-12-07 13:58:07.351.
Test Case '-[PMCoreTests.ThrottleQueueTests testAC12c_cancelAfterSleep_throwsAndDoesNotAdvanceThrottle]' started.
/private/tmp/paragon-t05c.zTKOS6a0/red/Tests/PMCoreTests/ThrottleQueueTests.swift:101: error: -[PMCoreTests.ThrottleQueueTests testAC12c_cancelAfterSleep_throwsAndDoesNotAdvanceThrottle] : failed - 대기를 정상 완료한 직후 취소된 호출은 취소 오류를 던져야 합니다
/private/tmp/paragon-t05c.zTKOS6a0/red/Tests/PMCoreTests/ThrottleQueueTests.swift:109: error: -[PMCoreTests.ThrottleQueueTests testAC12c_cancelAfterSleep_throwsAndDoesNotAdvanceThrottle] : XCTAssertLessThan failed: ("0.301608625 seconds") is not less than ("0.05 seconds") - 취소된 두 번째 호출이 세 번째 호출을 지연하면 안 됩니다
Test Case '-[PMCoreTests.ThrottleQueueTests testAC12c_cancelAfterSleep_throwsAndDoesNotAdvanceThrottle]' failed (0.619 seconds).
Test Suite 'ThrottleQueueTests' failed at 2026-12-07 13:58:07.970.
	 Executed 1 test, with 2 failures (0 unexpected) in 0.619 (0.619) seconds
Test Suite 'PMCorePackageTests.xctest' failed at 2026-12-07 13:58:07.970.
	 Executed 1 test, with 2 failures (0 unexpected) in 0.619 (0.619) seconds
Test Suite 'Selected tests' failed at 2026-12-07 13:58:07.970.
	 Executed 1 test, with 2 failures (0 unexpected) in 0.619 (0.620) seconds
Note: Some test targets reported failures:
  - PMCorePackageTests (XCTest)
```

### AC-06d-entry · 승인 키 발급 전 가드 제거

사본의 `Sources/PMCore/Network/KISWebSocketClient.swift:279`에서 `sendSubscriptionChange`의 첫 `guard stillCurrent() else { return }`만 삭제했다. 종료 1. 해제에서는 총 발급 수가 기대 1회에서 2회로, 교체에서는 관측창 발급 증가가 기대 1회에서 2회로 늘었다. 송신 직전 가드는 유지된 조건이다.

```sh
cd /private/tmp/paragon-t05c.zTKOS6a0/red
CLANG_MODULE_CACHE_PATH=/private/tmp/paragon-t05c.zTKOS6a0/red-module-cache swift test --build-system native --scratch-path /private/tmp/paragon-t05c.zTKOS6a0/red-build --manifest-cache local --disable-sandbox --filter 'testAC06d_entry_'
```

```text
Test Suite 'Selected tests' started at 2026-12-07 13:58:28.946.
Test Suite 'PMCorePackageTests.xctest' started at 2026-12-07 13:58:28.946.
Test Suite 'KISWebSocketClientTests' started at 2026-12-07 13:58:28.946.
Test Case '-[PMCoreTests.KISWebSocketClientTests testAC06d_entry_disconnectBeforeSubscriptionChange_doesNotIssueOrSend]' started.
/private/tmp/paragon-t05c.zTKOS6a0/red/Tests/PMCoreTests/KISWebSocketClientTests.swift:299: error: -[PMCoreTests.KISWebSocketClientTests testAC06d_entry_disconnectBeforeSubscriptionChange_doesNotIssueOrSend] : XCTAssertEqual failed: ("2") is not equal to ("1") - 해제 뒤 진입한 구독 변경은 승인 키를 발급하면 안 됩니다
Test Case '-[PMCoreTests.KISWebSocketClientTests testAC06d_entry_disconnectBeforeSubscriptionChange_doesNotIssueOrSend]' failed (0.342 seconds).
Test Case '-[PMCoreTests.KISWebSocketClientTests testAC06d_entry_reconnectBeforeSubscriptionChange_onlyIssuesForNewConnection]' started.
/private/tmp/paragon-t05c.zTKOS6a0/red/Tests/PMCoreTests/KISWebSocketClientTests.swift:317: error: -[PMCoreTests.KISWebSocketClientTests testAC06d_entry_reconnectBeforeSubscriptionChange_onlyIssuesForNewConnection] : XCTAssertEqual failed: ("2") is not equal to ("1") - 새 연결의 초기 구독에만 승인 키를 발급해야 합니다
Test Case '-[PMCoreTests.KISWebSocketClientTests testAC06d_entry_reconnectBeforeSubscriptionChange_onlyIssuesForNewConnection]' failed (0.310 seconds).
Test Suite 'KISWebSocketClientTests' failed at 2026-12-07 13:58:29.599.
	 Executed 2 tests, with 2 failures (0 unexpected) in 0.652 (0.652) seconds
Test Suite 'PMCorePackageTests.xctest' failed at 2026-12-07 13:58:29.599.
	 Executed 2 tests, with 2 failures (0 unexpected) in 0.652 (0.652) seconds
Test Suite 'Selected tests' failed at 2026-12-07 13:58:29.599.
	 Executed 2 tests, with 2 failures (0 unexpected) in 0.652 (0.653) seconds
Note: Some test targets reported failures:
  - PMCorePackageTests (XCTest)
```

## AC ↔ 테스트 대응표 (보강분)

| AC · Q-1 r2 | 테스트 | 관측과 결과 |
| --- | --- | --- |
| AC-12c · F-05 | `testAC12c_cancelAfterSleep_throwsAndDoesNotAdvanceThrottle` | 제한 300 ms. 두 번째 호출만 sleeper가 실제 대기를 마친 뒤 취소하고 정상 반환한다. 큐에서 `CancellationError`를 받아 첫 호출 반환 시각 +310 ms 이후에 시도한 세 번째 호출이 50 ms 미만으로 끝났다. 전수 1회 및 반복 5회 통과. 가드 제거 시 취소·시간 단정 실패. |
| AC-06d-entry · F-02 해제 | `testAC06d_entry_disconnectBeforeSubscriptionChange_doesNotIssueOrSend` | `.connected`와 체결 2건 수신 뒤 동기 액터 메서드로 구독 집합 갱신과 해제를 연달아 실행했다. 300 ms 뒤 앞 연결의 송신 호출·승인 발급 수가 모두 불변임을 확인했다. 전수 1회 및 반복 5회 통과. 가드 제거 시 발급 수 단정 실패. |
| AC-06d-entry · F-02 교체 | `testAC06d_entry_reconnectBeforeSubscriptionChange_onlyIssuesForNewConnection` | 같은 방식으로 교체를 먼저 실행했다. 300 ms 뒤 앞 연결의 송신 호출은 불변, 전체 승인 발급은 정확히 1회 증가, 새 연결의 첫 송신은 종목 `035420`의 초기 구독(`tr_type=1`, `tr_id=H0STCNT0`)임을 확인했다. 전수 1회 및 반복 5회 통과. 가드 제거 시 발급 증가 단정 실패. |
| AC-08 · F-06 | `testAC08_closedLoopbackPort_stopsAtThreeRealConnections` | 같은 `ContinuousClock`으로 시도 순서상 세 번째 연결의 최초 `close()` 완료 시각과 스트림 소비자가 받은 첫 `.gaveUp` 시각을 기록한다. 수신 시각 ≥ 닫힘 시각을 단정한다. 컴파일 통과 · 실소켓 미실행. |
| AC-10c · F-04 여정 | `testAC10c_loadFailureThenGaveUp_duringRefreshShowsNetworkError` | 시작·시세·끊김 뒤 새로고침으로 `.loading` 및 `loadFailed=false`를 확인한다. 조회 실패 적용을 확인한 뒤 재연결 정지를 보내 `.wsDisconnected`, 플래그 3개, `.networkError` 선택을 단정한다. 타입 검사 통과 · 미실행. |
| AC-10c · F-04 표 | `testAC10c_bannerKind_matchesAllTwentyInputs` | 상태 5종과 불리언 2종의 데카르트 곱에 해당하는 서로 다른 20행을 확인했다. 기대값은 리터럴로 고정했다. 타입 검사 통과 · 미실행. |

## 막힘

- 메인 실행 범위는 Keychain 5건, AC-08 실소켓 1건, AC-10c AppTests 2건이다. AC-08의 새 단정은 기록된 수신 시각과 연결 래퍼의 `close()` 완료 시각을 비교한다. 이벤트 스트림 소비 스케줄링 때문에 방출과 수신 사이에 지연이 생길 수 있으며, OS 소켓 종료 시각은 계측 범위 밖이다.

## 구현 의심

실행한 AC-06d-entry·AC-12c와 AC-08·AC-10c 소스 대조에서 제품과 현행 계약의 불일치는 관측되지 않았다. AC-08 실소켓과 AC-10c 실행 판정은 메인 검증에 남아 있다.
