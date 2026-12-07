# T-05d 테스트 보강 결과

## 변경 파일

| 파일 | 변경 내용 |
| --- | --- |
| `Tests/PMCoreTests/KISWebSocketIntegrationTests.swift` | 기존 AC-08 실소켓 테스트에서 동기 `onEmit` 호출마다 `.gaveUp`의 `ContinuousClock.now`, 연결 생성 수, 세 번째 연결의 `closedAt`을 잠금 아래 기록했다. 방출 1회, 생성 수 3개, 닫힘 시각 존재, 방출 시각 ≥ 해당 닫힘 시각을 단정했다. 기존 수신 시각을 비롯한 단정은 그대로 뒀다. |
| `Tests/PMCoreTests/KISWebSocketClientTests.swift` | 기존 상한 정지 테스트에 `.gaveUp` 방출 기록 1회, 그 순간의 연결 생성 수 4개와 마지막 연결의 `isClosed` 단정을 추가했다. |
| `versions/ws-reconnect-loop/orders/T-05d-tests.result.md` | 실행 명령과 원문 출력을 기록했다. |

## 실행 명령과 출력

발주 기준 커밋은 `3406b88f5560b030c211f93e30aca44da8044e47`이다. 착수 시 추적 파일은 깨끗했고, 실행기가 만든 0바이트 `T-05d-tests.last.md`만 미추적 상태로 있었다. 이 파일은 그대로 뒀다. 모듈 캐시와 빌드 산출물은 임시 디렉터리에 뒀다. `--disable-sandbox`는 SwiftPM 매니페스트의 중첩 샌드박스에 적용했다.

**SwiftPM 전수 · Keychain 5개와 실소켓 1개 제외 · 98개 통과 · 종료 0 · 끝 30줄 원문**

```sh
CLANG_MODULE_CACHE_PATH=/private/tmp/paragon-t05d.YuJBFrbS/module-cache swift test --build-system native --scratch-path /private/tmp/paragon-t05d.YuJBFrbS/build --manifest-cache local --disable-sandbox --skip 'KeychainStoreTests|KISWebSocketIntegrationTests'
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
Test Suite 'TokenManagerTests' passed at 2026-12-07 14:11:00.449.
	 Executed 5 tests, with 0 failures (0 unexpected) in 0.001 (0.001) seconds
Test Suite 'WatchlistStoreTests' started at 2026-12-07 14:11:00.449.
Test Case '-[PMCoreTests.WatchlistStoreTests testLoadCorruptFileReturnsEmpty]' started.
Test Case '-[PMCoreTests.WatchlistStoreTests testLoadCorruptFileReturnsEmpty]' passed (0.002 seconds).
Test Case '-[PMCoreTests.WatchlistStoreTests testLoadMissingFileReturnsEmpty]' started.
Test Case '-[PMCoreTests.WatchlistStoreTests testLoadMissingFileReturnsEmpty]' passed (0.001 seconds).
Test Case '-[PMCoreTests.WatchlistStoreTests testOverwriteReplacesPrevious]' started.
Test Case '-[PMCoreTests.WatchlistStoreTests testOverwriteReplacesPrevious]' passed (0.010 seconds).
Test Case '-[PMCoreTests.WatchlistStoreTests testSaveCreatesIntermediateDirectory]' started.
Test Case '-[PMCoreTests.WatchlistStoreTests testSaveCreatesIntermediateDirectory]' passed (0.002 seconds).
Test Case '-[PMCoreTests.WatchlistStoreTests testSaveEmptyThenLoad]' started.
Test Case '-[PMCoreTests.WatchlistStoreTests testSaveEmptyThenLoad]' passed (0.002 seconds).
Test Case '-[PMCoreTests.WatchlistStoreTests testSaveLoadRoundTripPreservesOrder]' started.
Test Case '-[PMCoreTests.WatchlistStoreTests testSaveLoadRoundTripPreservesOrder]' passed (0.002 seconds).
Test Suite 'WatchlistStoreTests' passed at 2026-12-07 14:11:00.467.
	 Executed 6 tests, with 0 failures (0 unexpected) in 0.018 (0.018) seconds
Test Suite 'PMCorePackageTests.xctest' passed at 2026-12-07 14:11:00.467.
	 Executed 98 tests, with 0 failures (0 unexpected) in 10.484 (10.493) seconds
Test Suite 'Selected tests' passed at 2026-12-07 14:11:00.467.
	 Executed 98 tests, with 0 failures (0 unexpected) in 10.484 (10.493) seconds
[KISQuoteParser] sign 모순: code=005930 signField=2 expected=5 change=-4500 → signed 채택
```

**상한 정지 단위 테스트 5회 반복 · 매회 1개 통과 · 종료 0**

```sh
CLANG_MODULE_CACHE_PATH=/private/tmp/paragon-t05d.YuJBFrbS/module-cache swift test --build-system native --scratch-path /private/tmp/paragon-t05d.YuJBFrbS/build --manifest-cache local --disable-sandbox --skip-build --filter 'testAC01_AC02_sendAlwaysFails_stopsAtCapAndClosesEachConnection'
```

- 1회차 · 종료 0

  ```text
  Test Case '-[PMCoreTests.KISWebSocketClientTests testAC01_AC02_sendAlwaysFails_stopsAtCapAndClosesEachConnection]' passed (0.658 seconds).
  ```
- 2회차 · 종료 0

  ```text
  Test Case '-[PMCoreTests.KISWebSocketClientTests testAC01_AC02_sendAlwaysFails_stopsAtCapAndClosesEachConnection]' passed (0.652 seconds).
  ```
- 3회차 · 종료 0

  ```text
  Test Case '-[PMCoreTests.KISWebSocketClientTests testAC01_AC02_sendAlwaysFails_stopsAtCapAndClosesEachConnection]' passed (0.777 seconds).
  ```
- 4회차 · 종료 0

  ```text
  Test Case '-[PMCoreTests.KISWebSocketClientTests testAC01_AC02_sendAlwaysFails_stopsAtCapAndClosesEachConnection]' passed (0.661 seconds).
  ```
- 5회차 · 종료 0

  ```text
  Test Case '-[PMCoreTests.KISWebSocketClientTests testAC01_AC02_sendAlwaysFails_stopsAtCapAndClosesEachConnection]' passed (0.658 seconds).
  ```

## 대조 (red)

`git archive HEAD | tar -x -C /private/tmp/paragon-t05d.YuJBFrbS/red`로 사본을 만들고 보강한 단위 테스트 한 파일을 복사했다. 사본의 `runLoop`에서 실패 계수를 갱신한 직후, 아직 상한 미만이고 `failures + 1 >= policy.maxConsecutiveFailures`이면 `.gaveUp`을 방출하도록 바꿨다. 원래 상한 분기는 방출 호출만 제거하고 정지 처리를 유지했다.

```sh
cd /private/tmp/paragon-t05d.YuJBFrbS/red
CLANG_MODULE_CACHE_PATH=/private/tmp/paragon-t05d.YuJBFrbS/red-module-cache swift test --build-system native --scratch-path /private/tmp/paragon-t05d.YuJBFrbS/red-build --manifest-cache local --disable-sandbox --filter 'testAC01_AC02_sendAlwaysFails_stopsAtCapAndClosesEachConnection'
```

종료 1. 방출 순간에 연결이 3개여서 새 단정 `KISWebSocketClientTests.swift:66`이 실패했다. 기존 단정 3개도 실패했고, 이후 관측 시도 수는 4회였다. 테스트 실행부 출력 원문은 아래와 같다. 대조 사본은 삭제했다.

```text
Test Suite 'Selected tests' started at 2026-12-07 14:10:31.952.
Test Suite 'PMCorePackageTests.xctest' started at 2026-12-07 14:10:31.953.
Test Suite 'KISWebSocketClientTests' started at 2026-12-07 14:10:31.953.
Test Case '-[PMCoreTests.KISWebSocketClientTests testAC01_AC02_sendAlwaysFails_stopsAtCapAndClosesEachConnection]' started.
/private/tmp/paragon-t05d.YuJBFrbS/red/Tests/PMCoreTests/KISWebSocketClientTests.swift:56: error: -[PMCoreTests.KISWebSocketClientTests testAC01_AC02_sendAlwaysFails_stopsAtCapAndClosesEachConnection] : XCTAssertEqual failed: ("3") is not equal to ("4")
/private/tmp/paragon-t05d.YuJBFrbS/red/Tests/PMCoreTests/KISWebSocketClientTests.swift:56: error: -[PMCoreTests.KISWebSocketClientTests testAC01_AC02_sendAlwaysFails_stopsAtCapAndClosesEachConnection] : XCTAssertFalse failed
/private/tmp/paragon-t05d.YuJBFrbS/red/Tests/PMCoreTests/KISWebSocketClientTests.swift:56: error: -[PMCoreTests.KISWebSocketClientTests testAC01_AC02_sendAlwaysFails_stopsAtCapAndClosesEachConnection] : XCTAssertEqual failed: ("4") is not equal to ("3")
/private/tmp/paragon-t05d.YuJBFrbS/red/Tests/PMCoreTests/KISWebSocketClientTests.swift:66: error: -[PMCoreTests.KISWebSocketClientTests testAC01_AC02_sendAlwaysFails_stopsAtCapAndClosesEachConnection] : XCTAssertEqual failed: ("3") is not equal to ("4") - 재연결 정지 방출 순간에 연결이 네 개 생성되어 있어야 합니다
Test Case '-[PMCoreTests.KISWebSocketClientTests testAC01_AC02_sendAlwaysFails_stopsAtCapAndClosesEachConnection]' failed (0.597 seconds).
Test Suite 'KISWebSocketClientTests' failed at 2026-12-07 14:10:32.550.
	 Executed 1 test, with 4 failures (0 unexpected) in 0.597 (0.597) seconds
Test Suite 'PMCorePackageTests.xctest' failed at 2026-12-07 14:10:32.550.
	 Executed 1 test, with 4 failures (0 unexpected) in 0.597 (0.597) seconds
Test Suite 'Selected tests' failed at 2026-12-07 14:10:32.550.
	 Executed 1 test, with 4 failures (0 unexpected) in 0.597 (0.598) seconds
Note: Some test targets reported failures:
  - PMCorePackageTests (XCTest)
```

## 막힘

AC-08 실소켓 테스트는 SwiftPM 테스트 타깃에서 컴파일됐다. 실제 루프백 실행 결과는 메인 샌드박스 밖 실행에 남아 있다. Keychain 테스트 5개는 발주에서 허용한 제외를 적용했다.

## 구현 의심

가짜 연결의 정상 빌드 5회에서 방출 횟수, 연결 생성 수, 마지막 연결 상태 단정은 모두 통과했다. 조기 방출 대조에서 직접 검출된 새 단정은 연결 생성 수였다. 닫힘 순서 단독 대조는 미실측이다.
