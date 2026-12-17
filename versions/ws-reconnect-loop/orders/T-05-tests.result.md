# T-05 테스트 작성 결과

## 변경 파일

| 파일 | 내용 | 신규 테스트 |
| --- | --- | ---: |
| `Tests/PMCoreTests/Support/FakeWebSocket.swift` | 잠금으로 보호하는 가짜 연결·커넥터·승인 발급기, 이벤트 기록기, 시세 픽스처 | 0 |
| `Tests/PMCoreTests/KISReconnectPolicyTests.swift` | 지수 대기·지터·경계값 | 3 |
| `Tests/PMCoreTests/KISWebSocketClientTests.swift` | 실패 상한·동시 연결·취소·구독·안정 연결·이벤트 순서 | 13 |
| `Tests/PMCoreTests/KISWebSocketIntegrationTests.swift` | 닫힌 로컬 포트에 대한 실 WebSocket 시도 | 1 |
| `Tests/PMCoreTests/QuoteServiceRealtimeTests.swift` | 중지 후 이벤트 재수신·정지 오류 매핑 | 2 |
| `Tests/PMCoreTests/ThrottleQueueTests.swift` | 취소 전파·다음 호출의 대기·정상 호출 간격 | 2 |
| `Tests/AppTests/WatchlistViewModelRealtimeTests.swift` | 연결 정지·복구·새로고침·배너 PNG 두 장 | 5 |

PMCore는 기존 74개 + 신규 21개로 총 95개다. AppTests는 기존 20개 + 신규 5개로 총 25개다.

## 실행 명령과 출력

SwiftPM 모듈 캐시와 빌드 산출물은 임시 디렉터리에 뒀다. `--disable-sandbox`는 중첩된 SwiftPM 매니페스트 샌드박스에만 적용했고, 명령은 기존 Codex 샌드박스 안에서 실행했다.

**PMCore Debug 빌드 · 종료 0 · 출력 끝 30줄 이내 원문**

```sh
CLANG_MODULE_CACHE_PATH=/private/tmp/paragon-t05.zvB9o9c8/module-cache swift build --build-system native --scratch-path /private/tmp/paragon-t05.zvB9o9c8/build --manifest-cache local --disable-sandbox
```

```text
warning: /Users/gazitofu/Library/org.swift.swiftpm/configuration is not accessible or not writable, disabling user-level cache features.
warning: /Users/gazitofu/Library/org.swift.swiftpm/security is not accessible or not writable, disabling user-level cache features.
warning: /Users/gazitofu/Library/Caches/org.swift.swiftpm is not accessible or not writable, disabling user-level cache features.
Building for debugging...
[0/2] Write sources
[1/2] Write swift-version--58304C5D6DBC2206.txt
[3/18] Compiling PMCore QuoteService.swift
[4/18] Compiling PMCore NetworkPathReachability.swift
[5/18] Compiling PMCore WatchlistStore.swift
[6/18] Compiling PMCore KISQuoteParser.swift
[7/18] Compiling PMCore KISWebSocketClient.swift
[8/18] Compiling PMCore KISEnvironment.swift
[9/18] Compiling PMCore Symbol.swift
[10/18] Compiling PMCore PriceDirection.swift
[11/18] Compiling PMCore Quote.swift
[12/18] Compiling PMCore Policy.swift
[13/18] Compiling PMCore MarketStatus.swift
[14/18] Compiling PMCore KeychainStore.swift
[15/18] Compiling PMCore MarketClock.swift
[16/18] Emitting module PMCore
[17/18] Compiling PMCore TokenManager.swift
[18/18] Compiling PMCore KISRESTClient.swift
Build complete! (3.27s)
warning: '--build-system native' has been deprecated and will be removed in a future release; please report an issue at https://github.com/swiftlang/swift-package-manager/issues if you are unable to adopt the default build system.
```

**SwiftPM 테스트 · 종료 1 · 출력 끝 30줄 원문**

```sh
CLANG_MODULE_CACHE_PATH=/private/tmp/paragon-t05.zvB9o9c8/module-cache swift test --build-system native --scratch-path /private/tmp/paragon-t05.zvB9o9c8/build --manifest-cache local --disable-sandbox --skip KISWebSocketIntegrationTests
```

```text
Test Case '-[PMCoreTests.TokenManagerTests testInvalidateForcesRefetch]' started.
Test Case '-[PMCoreTests.TokenManagerTests testInvalidateForcesRefetch]' passed (0.000 seconds).
Test Case '-[PMCoreTests.TokenManagerTests testRefetchesWhenExpired]' started.
Test Case '-[PMCoreTests.TokenManagerTests testRefetchesWhenExpired]' passed (0.000 seconds).
Test Case '-[PMCoreTests.TokenManagerTests testRefetchesWithinRefreshMargin]' started.
Test Case '-[PMCoreTests.TokenManagerTests testRefetchesWithinRefreshMargin]' passed (0.000 seconds).
Test Suite 'TokenManagerTests' passed at 2026-12-07 13:16:58.062.
	 Executed 5 tests, with 0 failures (0 unexpected) in 0.002 (0.003) seconds
Test Suite 'WatchlistStoreTests' started at 2026-12-07 13:16:58.062.
Test Case '-[PMCoreTests.WatchlistStoreTests testLoadCorruptFileReturnsEmpty]' started.
Test Case '-[PMCoreTests.WatchlistStoreTests testLoadCorruptFileReturnsEmpty]' passed (0.018 seconds).
Test Case '-[PMCoreTests.WatchlistStoreTests testLoadMissingFileReturnsEmpty]' started.
Test Case '-[PMCoreTests.WatchlistStoreTests testLoadMissingFileReturnsEmpty]' passed (0.003 seconds).
Test Case '-[PMCoreTests.WatchlistStoreTests testOverwriteReplacesPrevious]' started.
Test Case '-[PMCoreTests.WatchlistStoreTests testOverwriteReplacesPrevious]' passed (0.026 seconds).
Test Case '-[PMCoreTests.WatchlistStoreTests testSaveCreatesIntermediateDirectory]' started.
Test Case '-[PMCoreTests.WatchlistStoreTests testSaveCreatesIntermediateDirectory]' passed (0.005 seconds).
Test Case '-[PMCoreTests.WatchlistStoreTests testSaveEmptyThenLoad]' started.
Test Case '-[PMCoreTests.WatchlistStoreTests testSaveEmptyThenLoad]' passed (0.004 seconds).
Test Case '-[PMCoreTests.WatchlistStoreTests testSaveLoadRoundTripPreservesOrder]' started.
Test Case '-[PMCoreTests.WatchlistStoreTests testSaveLoadRoundTripPreservesOrder]' passed (0.003 seconds).
Test Suite 'WatchlistStoreTests' passed at 2026-12-07 13:16:58.122.
	 Executed 6 tests, with 0 failures (0 unexpected) in 0.058 (0.059) seconds
Test Suite 'PMCorePackageTests.xctest' failed at 2026-12-07 13:16:58.122.
	 Executed 94 tests, with 6 failures (4 unexpected) in 5.481 (5.492) seconds
Test Suite 'Selected tests' failed at 2026-12-07 13:16:58.122.
	 Executed 94 tests, with 6 failures (4 unexpected) in 5.481 (5.492) seconds
[KISQuoteParser] sign 모순: code=005930 signField=2 expected=5 change=-4500 → signed 채택
Note: Some test targets reported failures:
  - PMCorePackageTests (XCTest)
```

실소켓 1개를 제외해 기존 74개와 신규 20개를 실행했다. 기존 69개와 신규 19개 통과, 기존 Keychain 5개와 신규 AC-11 1개 실패다.

**신규 오프라인 테스트 5회 반복**

```sh
CLANG_MODULE_CACHE_PATH=/private/tmp/paragon-t05.zvB9o9c8/module-cache swift test --build-system native --scratch-path /private/tmp/paragon-t05.zvB9o9c8/build --manifest-cache local --disable-sandbox --skip-build --filter 'KIS(ReconnectPolicy|WebSocketClient)Tests|QuoteServiceRealtimeTests|ThrottleQueueTests'
```

- 1회차 · 종료 1
  ```text
  	 Executed 20 tests, with 1 failure (0 unexpected) in 5.240 (5.244) seconds
  ```
- 2회차 · 종료 1
  ```text
  	 Executed 20 tests, with 1 failure (0 unexpected) in 5.264 (5.269) seconds
  ```
- 3회차 · 종료 1
  ```text
  	 Executed 20 tests, with 1 failure (0 unexpected) in 5.441 (5.445) seconds
  ```
- 4회차 · 종료 1
  ```text
  	 Executed 20 tests, with 1 failure (0 unexpected) in 5.319 (5.323) seconds
  ```
- 5회차 · 종료 1
  ```text
  	 Executed 20 tests, with 1 failure (0 unexpected) in 5.485 (5.490) seconds
  ```

매회 같은 AC-11 단정 1건이 실패했다. 시간 의존 테스트를 포함한 나머지 19개는 매회 통과했고 발주의 간격 하한과 횟수 상한을 적용했다.

## AC ↔ 테스트 대응표

| AC | 테스트 | 판정 |
| --- | --- | --- |
| AC-01 | `testAC01_approvalAlwaysFails_stopsAtCap`, `testAC01_AC02_sendAlwaysFails_stopsAtCapAndClosesEachConnection`, `testAC01_AC07_disconnected_deduplicatesFailuresAndAlternatesAfterSuccess` | 통과. 상한 4회, 정지 1회, 활성 루프 없음, 정지 뒤 500밀리초 동안 추가 시도 없음 |
| AC-02 | `testAC01_approvalAlwaysFails_stopsAtCap`, `testAC01_AC02_sendAlwaysFails_stopsAtCapAndClosesEachConnection`, `testAC02_receiveAlwaysFails_createsOneConnectionPerAttempt` | 통과. 승인 실패 시 생성 0회, 송신·수신 실패 시 각 4회, 동시 열림 최대 1개 |
| AC-03 | `testAC03_sendFailures_respectBackoffBetweenConnections` | 통과. 연결 생성 시각으로 연속 간격 하한 10·30·70밀리초 확인 |
| AC-04 | `testAC04_fiftyReplacements_keepLastLoopBoundedAndRespectBackoff`, `testAC04_replacementDuringBackoff_doesNotLetOldLoopRetry` | 통과. 50회 교체의 마지막 연결 구간을 분리해 계수·간격을 확인했다. 첫 송신 실패 뒤 대기 중 교체는 20회 반복했고, 교체 뒤 15밀리초 창과 첫 재시도 간격을 검사했다. |
| AC-05 | `testAC05_disconnectAfterSubscription_staysQuiet` | 통과. 연결 해제 뒤 300밀리초 동안 추가 연결·정지 이벤트·끊김 이벤트 없음 |
| AC-06 | `testAC06_success_deliversTwoQuotesAndEchoesPingPong`, `testAC06_setSubscriptions_sendsOnlyChangesWhileConnected`, `testAC06_rejectedSubscription_doesNotEmitConnected` | 통과. 체결 2건, 확인 메시지 원문 응답, 구독 메시지와 추가·해지 송신, 연결 밖 송신 없음, 실패 응답의 연결 이벤트 없음 |
| AC-07 | `testAC07_stableConnections_resetFailureCount`, `testAC07_immediateDropsAfterSubscription_stopAtCap`, `testAC01_AC07_disconnected_deduplicatesFailuresAndAlternatesAfterSuccess` | 통과. 안정 연결을 거치며 열 번째 구독 성공, 즉시 끊김은 네 번째에서 정지, 연결·끊김 순서 확인 |
| AC-08 | `testAC08_closedLoopbackPort_stopsAtThreeRealConnections` | SwiftPM 테스트 타깃 컴파일 성공. 실소켓 미실행 |
| AC-09 | `testAC09_stopThenBeginRealtime_deliversConnectedAgain`, `testAC09_gaveUp_becomesRealtimeGaveUpError` | 통과. 중지 뒤 두 번째 연결 이벤트 수신, 정지 오류 매핑 |
| AC-10 | `testAC10_realtimeGaveUp_marksDisconnected`, `testAC10_connectionAfterGaveUp_restoresNormalState`, `testAC10_refreshAfterGaveUp_clearsFlagAndRestartsService`, `testAC10_gaveUpDuringRefresh_clearsRefreshing`, `testAC10_bannerSnapshots_writeBothPNGs` | AppTests 미실행. PNG 생성 및 배너 문구·색·버튼 육안 확인 미검증 |
| AC-11 | `testAC11_standardPolicyWithoutJitter_doublesThenCaps`, `testAC11_standardPolicyJitter_observesBothEndpointsAndCap`, `testAC11_extremeFailureCounts_stayFiniteAndClampAtBothEnds` | 2개 통과, 1개 실패. 5회째 지터 하한에서 기대 24초, 실측 25.6초 |
| AC-12 | `testAC12_alreadyCancelledCall_throwsAndDoesNotAdvanceThrottle`, `testAC12_consecutiveNormalCalls_preserveMinimumInterval` | 통과. 취소 호출은 100밀리초 미만, 310밀리초 시점의 정상 호출은 50밀리초 미만, 연속 정상 호출 간격은 280밀리초 이상 |

## 막힘

**기본 `swift build` · 종료 1 · 출력 원문**

```text
warning: /Users/gazitofu/Library/org.swift.swiftpm/configuration is not accessible or not writable, disabling user-level cache features.
warning: /Users/gazitofu/Library/org.swift.swiftpm/security is not accessible or not writable, disabling user-level cache features.
warning: /Users/gazitofu/Library/Caches/org.swift.swiftpm is not accessible or not writable, disabling user-level cache features.
error: 'paragon-mb': Invalid manifest (compiled with: ["/Applications/Xcode.app/Contents/Developer/Toolchains/XcodeDefault.xctoolchain/usr/bin/swiftc", "-vfsoverlay", "/var/folders/4d/t8svh5m97q57329kmg6jf5f40000gn/T/TemporaryDirectory.UlBjV2/vfs.yaml", "-L", "/Applications/Xcode.app/Contents/Developer/Toolchains/XcodeDefault.xctoolchain/usr/lib/swift/pm/ManifestAPI", "-lPackageDescription", "-Xlinker", "-rpath", "-Xlinker", "/Applications/Xcode.app/Contents/Developer/Toolchains/XcodeDefault.xctoolchain/usr/lib/swift/pm/ManifestAPI", "-target", "arm64-apple-macosx14.0", "-plugin-path", "/Applications/Xcode.app/Contents/Developer/Toolchains/XcodeDefault.xctoolchain/usr/lib/swift/host/plugins/testing", "-sdk", "/Applications/Xcode.app/Contents/Developer/Platforms/MacOSX.platform/Developer/SDKs/MacOSX27.2.sdk", "-F", "/Applications/Xcode.app/Contents/Developer/Platforms/MacOSX.platform/Developer/Library/Frameworks", "-I", "/Applications/Xcode.app/Contents/Developer/Platforms/MacOSX.platform/Developer/usr/lib", "-L", "/Applications/Xcode.app/Contents/Developer/Platforms/MacOSX.platform/Developer/usr/lib", "-swift-version", "5", "-I", "/Applications/Xcode.app/Contents/Developer/Toolchains/XcodeDefault.xctoolchain/usr/lib/swift/pm/ManifestAPI", "-sdk", "/Applications/Xcode.app/Contents/Developer/Platforms/MacOSX.platform/Developer/SDKs/MacOSX27.2.sdk", "-package-description-version", "5.9.0", "/Users/gazitofu/Developer/PARAGON-MB/Package.swift", "-o", "/var/folders/4d/t8svh5m97q57329kmg6jf5f40000gn/T/TemporaryDirectory.oc5PRZ/paragon-mb-manifest"])
<unknown>:0: error: error opening '/Users/gazitofu/.cache/clang/ModuleCache/Swift-18Y2CYADWFGX0.swiftmodule' for output: /Users/gazitofu/.cache/clang/ModuleCache/Swift-18Y2CYADWFGX0.swiftmodule: Operation not permitted
<unknown>:0: error: unable to load standard library for target 'arm64-apple-macosx14.0'
```

**캐시 경로만 옮긴 빌드 · 종료 1 · 명령과 출력 원문**

```sh
CLANG_MODULE_CACHE_PATH=/private/tmp/paragon-t05.zvB9o9c8/module-cache swift build --scratch-path /private/tmp/paragon-t05.zvB9o9c8/build --manifest-cache local
```

```text
warning: /Users/gazitofu/Library/org.swift.swiftpm/configuration is not accessible or not writable, disabling user-level cache features.
warning: /Users/gazitofu/Library/org.swift.swiftpm/security is not accessible or not writable, disabling user-level cache features.
warning: /Users/gazitofu/Library/Caches/org.swift.swiftpm is not accessible or not writable, disabling user-level cache features.
error: 'paragon-mb': Invalid manifest (compiled with: ["/Applications/Xcode.app/Contents/Developer/Toolchains/XcodeDefault.xctoolchain/usr/bin/swiftc", "-vfsoverlay", "/var/folders/4d/t8svh5m97q57329kmg6jf5f40000gn/T/TemporaryDirectory.2oNyO9/vfs.yaml", "-L", "/Applications/Xcode.app/Contents/Developer/Toolchains/XcodeDefault.xctoolchain/usr/lib/swift/pm/ManifestAPI", "-lPackageDescription", "-Xlinker", "-rpath", "-Xlinker", "/Applications/Xcode.app/Contents/Developer/Toolchains/XcodeDefault.xctoolchain/usr/lib/swift/pm/ManifestAPI", "-target", "arm64-apple-macosx14.0", "-plugin-path", "/Applications/Xcode.app/Contents/Developer/Toolchains/XcodeDefault.xctoolchain/usr/lib/swift/host/plugins/testing", "-sdk", "/Applications/Xcode.app/Contents/Developer/Platforms/MacOSX.platform/Developer/SDKs/MacOSX27.2.sdk", "-F", "/Applications/Xcode.app/Contents/Developer/Platforms/MacOSX.platform/Developer/Library/Frameworks", "-I", "/Applications/Xcode.app/Contents/Developer/Platforms/MacOSX.platform/Developer/usr/lib", "-L", "/Applications/Xcode.app/Contents/Developer/Platforms/MacOSX.platform/Developer/usr/lib", "-swift-version", "5", "-I", "/Applications/Xcode.app/Contents/Developer/Toolchains/XcodeDefault.xctoolchain/usr/lib/swift/pm/ManifestAPI", "-sdk", "/Applications/Xcode.app/Contents/Developer/Platforms/MacOSX.platform/Developer/SDKs/MacOSX27.2.sdk", "-package-description-version", "5.9.0", "/Users/gazitofu/Developer/PARAGON-MB/Package.swift", "-o", "/var/folders/4d/t8svh5m97q57329kmg6jf5f40000gn/T/TemporaryDirectory.uWDzSC/paragon-mb-manifest"])
sandbox-exec: sandbox_apply: Operation not permitted
```

**기존 Keychain 테스트 5개 · 최종 테스트 출력의 오류 줄 원문**

```text
/Users/gazitofu/Developer/PARAGON-MB/Tests/PMCoreTests/KeychainStoreTests.swift:43: error: -[PMCoreTests.KeychainStoreTests testDeleteMissingIsIdempotent] : XCTAssertNoThrow failed: threw error "unexpectedStatus(-50)"
/Users/gazitofu/Developer/PARAGON-MB/Sources/PMCore/Auth/KeychainStore.swift:43: error: -[PMCoreTests.KeychainStoreTests testDeleteRemoves] : failed: caught error: "unexpectedStatus(-50)"
/Users/gazitofu/Developer/PARAGON-MB/Tests/PMCoreTests/KeychainStoreTests.swift:27: error: -[PMCoreTests.KeychainStoreTests testGetMissingReturnsNil] : XCTAssertNil failed: threw error "unexpectedStatus(-50)"
/Users/gazitofu/Developer/PARAGON-MB/Sources/PMCore/Auth/KeychainStore.swift:43: error: -[PMCoreTests.KeychainStoreTests testSetThenGet] : failed: caught error: "unexpectedStatus(-50)"
/Users/gazitofu/Developer/PARAGON-MB/Sources/PMCore/Auth/KeychainStore.swift:43: error: -[PMCoreTests.KeychainStoreTests testUpsertUpdatesInPlace] : failed: caught error: "unexpectedStatus(-50)"
```

이 환경에서 Security API가 `-50`을 반환했다. 원인 확정과 샌드박스 밖 결과 확인은 남아 있다.

- AC-08은 발주에서 메인 세션 실행으로 지정했다. 이 세션에서는 네트워크 금지 조건에 따라 `swift test` 실행 범위에서 제외했다.
- AC-10은 메인 세션의 Xcode 테스트와 PNG 확인이 남아 있다. 현재 생성된 Xcode 프로젝트는 테스트 소스를 개별 등록하며 새 파일은 `project.yml:53`의 `Tests/AppTests`에서 재생성할 때 등록된다. 스냅숏 테스트는 실행 환경의 임시 디렉터리에 `paragon-qa/ws-gaveup-banner.png`와 `paragon-qa/ws-reconnecting-banner.png`를 쓰고 경로를 출력한다.

## 구현 의심

- **AC-11 · 발주 기대값과 확정 공식의 불일치.** `testAC11_standardPolicyJitter_observesBothEndpointsAndCap`의 `n=5, random=0`은 발주의 24초를 단정한다(테스트 파일 17행). `Sources/PMCore/Network/KISWebSocketClient.swift:72–77`과 `versions/ws-reconnect-loop/plan.md:33`의 계산은 `min(2 × 2⁴ × 0.8, 30) = 25.6`초다. 24초는 30초로 제한한 뒤 0.8을 곱하는 계산이다. 양의 지터 상한과 첫 회의 양 끝값 단정은 통과했다.

```text
/Users/gazitofu/Developer/PARAGON-MB/Tests/PMCoreTests/KISReconnectPolicyTests.swift:17: error: -[PMCoreTests.KISReconnectPolicyTests testAC11_standardPolicyJitter_observesBothEndpointsAndCap] : XCTAssertEqualWithAccuracy failed: ("25.6") is not equal to ("24.0") +/- ("1e-09")
```
