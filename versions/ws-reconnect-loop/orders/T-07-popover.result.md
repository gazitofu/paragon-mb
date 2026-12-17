# T-07 팝오버 닫힘 동안 패널 분리

기준은 `fix/ws-reconnect-loop`의 `4f09990d6aee5483815977ac3b271a5e535b1115`와 plan의 T-07·AC-15다. 착수 시 작업 트리는 clean이었다.

## 변경 파일

- `App/PopoverContentHost.swift` · 열기 전 최초 부착과 닫힘 알림 시 분리를 맡는다. 지정한 팝오버의 알림을 메인 큐에서 받아 분리한 뒤 훅을 호출한다.
- `App/StatusBarController.swift` · 열기 직전에 320×360 패널을 부착하고 닫힘 훅에 `dismissUndoToast()`를 연결했다.
- `Tests/AppTests/PopoverContentHostTests.swift` · 실제 `NSPopover`와 모의 닫힘 알림으로 발주 항목 1–7의 XCTest를 작성했다. VM 검사는 임시 목록과 기존 서비스·도달성 모의 객체로 실제 종목 삭제 경로를 사용한다.
- `versions/ws-reconnect-loop/orders/T-07-popover.result.md` · 실행 결과와 대조 사본을 기록한다.

## 실행 명령과 출력

### `swift build` · 종료 0 · 전체 출력 23줄

```sh
CLANG_MODULE_CACHE_PATH=/private/tmp/paragon-t07.Ve3o25ff/module-cache swift build --build-system native --scratch-path /private/tmp/paragon-t07.Ve3o25ff/build --cache-path /private/tmp/paragon-t07.Ve3o25ff/cache --manifest-cache local --disable-sandbox
```

```text
warning: /Users/gazitofu/Library/org.swift.swiftpm/configuration is not accessible or not writable, disabling user-level cache features.
warning: /Users/gazitofu/Library/org.swift.swiftpm/security is not accessible or not writable, disabling user-level cache features.
Building for debugging...
[0/2] Write sources
[1/2] Write swift-version--58304C5D6DBC2206.txt
[3/18] Compiling PMCore WatchlistStore.swift
[4/18] Compiling PMCore NetworkPathReachability.swift
[5/18] Compiling PMCore KISWebSocketClient.swift
[6/18] Compiling PMCore KISQuoteParser.swift
[7/18] Compiling PMCore KISEnvironment.swift
[8/18] Compiling PMCore QuoteService.swift
[9/18] Compiling PMCore PriceDirection.swift
[10/18] Compiling PMCore TokenManager.swift
[11/18] Compiling PMCore MarketClock.swift
[12/18] Compiling PMCore Policy.swift
[13/18] Compiling PMCore Quote.swift
[14/18] Compiling PMCore Symbol.swift
[15/18] Compiling PMCore MarketStatus.swift
[16/18] Compiling PMCore KeychainStore.swift
[17/18] Emitting module PMCore
[18/18] Compiling PMCore KISRESTClient.swift
Build complete! (2.94s)
warning: '--build-system native' has been deprecated and will be removed in a future release; please report an issue at https://github.com/swiftlang/swift-package-manager/issues if you are unable to adopt the default build system.
```

### `swift test` · 종료 0 · 마지막 30줄

실행한 PMCore 테스트 98개가 모두 통과했다. Keychain과 실소켓을 사용하는 `KeychainStoreTests`, `KISWebSocketIntegrationTests`는 제외했다.

```sh
CLANG_MODULE_CACHE_PATH=/private/tmp/paragon-t07.Ve3o25ff/module-cache swift test --build-system native --scratch-path /private/tmp/paragon-t07.Ve3o25ff/build --cache-path /private/tmp/paragon-t07.Ve3o25ff/cache --manifest-cache local --disable-sandbox --skip 'KeychainStoreTests|KISWebSocketIntegrationTests'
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
Test Suite 'TokenManagerTests' passed at 2026-12-14 15:04:27.830.
	 Executed 5 tests, with 0 failures (0 unexpected) in 0.001 (0.001) seconds
Test Suite 'WatchlistStoreTests' started at 2026-12-14 15:04:27.830.
Test Case '-[PMCoreTests.WatchlistStoreTests testLoadCorruptFileReturnsEmpty]' started.
Test Case '-[PMCoreTests.WatchlistStoreTests testLoadCorruptFileReturnsEmpty]' passed (0.003 seconds).
Test Case '-[PMCoreTests.WatchlistStoreTests testLoadMissingFileReturnsEmpty]' started.
Test Case '-[PMCoreTests.WatchlistStoreTests testLoadMissingFileReturnsEmpty]' passed (0.001 seconds).
Test Case '-[PMCoreTests.WatchlistStoreTests testOverwriteReplacesPrevious]' started.
Test Case '-[PMCoreTests.WatchlistStoreTests testOverwriteReplacesPrevious]' passed (0.018 seconds).
Test Case '-[PMCoreTests.WatchlistStoreTests testSaveCreatesIntermediateDirectory]' started.
Test Case '-[PMCoreTests.WatchlistStoreTests testSaveCreatesIntermediateDirectory]' passed (0.002 seconds).
Test Case '-[PMCoreTests.WatchlistStoreTests testSaveEmptyThenLoad]' started.
Test Case '-[PMCoreTests.WatchlistStoreTests testSaveEmptyThenLoad]' passed (0.001 seconds).
Test Case '-[PMCoreTests.WatchlistStoreTests testSaveLoadRoundTripPreservesOrder]' started.
Test Case '-[PMCoreTests.WatchlistStoreTests testSaveLoadRoundTripPreservesOrder]' passed (0.001 seconds).
Test Suite 'WatchlistStoreTests' passed at 2026-12-14 15:04:27.857.
	 Executed 6 tests, with 0 failures (0 unexpected) in 0.027 (0.027) seconds
Test Suite 'PMCorePackageTests.xctest' passed at 2026-12-14 15:04:27.857.
	 Executed 98 tests, with 0 failures (0 unexpected) in 10.752 (10.757) seconds
Test Suite 'Selected tests' passed at 2026-12-14 15:04:27.857.
	 Executed 98 tests, with 0 failures (0 unexpected) in 10.752 (10.759) seconds
[KISQuoteParser] sign 모순: code=005930 signField=2 expected=5 change=-4500 → signed 채택
```

### 앱 소스와 AppTests 정적 확인

다음 명령들은 프로젝트의 macOS 13 타깃을 지정했다. 첫 명령은 Swift 6 완전 동시성 검사에서 종료 0, 출력 0줄이었다.

```sh
swiftc -typecheck -swift-version 6 -strict-concurrency=complete -warnings-as-errors -target arm64-apple-macosx13.0 -module-cache-path /private/tmp/paragon-t07.Ve3o25ff/host-swift6-cache App/PopoverContentHost.swift
```

앱 소스 전체의 테스트용 모듈 및 arm64 Mach-O 오브젝트 생성은 각각 종료 0이었다. 첫 모듈 생성 시도는 SwiftUI 매크로 하위 샌드박스의 `sandbox_apply: Operation not permitted`로 종료 1이었다. 이후 컴파일러의 하위 프로세스 샌드박스 설정만 명령행에서 조정했다. 두 성공 로그의 경고는 변경 범위 밖 `App/AppDelegate.swift:26,32,47`의 `KISRESTClient` 캡처 경고 각 3건이다.

```sh
swiftc -Xfrontend -disable-sandbox -emit-module -enable-testing -swift-version 5 -target arm64-apple-macosx13.0 -module-name PARAGON_MB -module-cache-path /private/tmp/paragon-t07.Ve3o25ff/app-module-cache -I /private/tmp/paragon-t07.Ve3o25ff/build/arm64-apple-macosx/debug/Modules -emit-module-path /private/tmp/paragon-t07.Ve3o25ff/PARAGON_MB.swiftmodule $(rg --files App -g '*.swift' | sort)
swiftc -Xfrontend -disable-sandbox -c -whole-module-optimization -swift-version 5 -target arm64-apple-macosx13.0 -module-name PARAGON_MB -module-cache-path /private/tmp/paragon-t07.Ve3o25ff/app-module-cache -I /private/tmp/paragon-t07.Ve3o25ff/build/arm64-apple-macosx/debug/Modules -o /private/tmp/paragon-t07.Ve3o25ff/PARAGON_MB.o $(rg --files App -g '*.swift' | sort)
```

신규 테스트와 기존 모의 객체가 들어 있는 파일의 타입 검사는 종료 0이었다. 첫 시도의 XCTest 단언 함수 탐색 오류는 Swift XCTest 모듈의 `-I` 경로를 추가해 해결했다. 성공 로그에는 기존 `WatchlistViewModelRefreshTests.swift`의 불필요한 `await` 경고 8건이 있었다. 신규 테스트 파일의 진단은 0건이었다.

```sh
swiftc -typecheck -swift-version 5 -target arm64-apple-macosx13.0 -module-cache-path /private/tmp/paragon-t07.Ve3o25ff/app-tests-cache -I /private/tmp/paragon-t07.Ve3o25ff -I /private/tmp/paragon-t07.Ve3o25ff/build/arm64-apple-macosx/debug/Modules -I /Applications/Xcode.app/Contents/Developer/Platforms/MacOSX.platform/Developer/usr/lib -F /Applications/Xcode.app/Contents/Developer/Platforms/MacOSX.platform/Developer/Library/Frameworks Tests/AppTests/WatchlistViewModelRefreshTests.swift Tests/AppTests/PopoverContentHostTests.swift
```

## 대조 (red)

`git archive HEAD | tar -x -C <임시 사본>`을 변형별로 실행하고 구현 3개 파일을 복사했다. 각 사본에서 제품 코드 한 줄만 변형했다. `cmp`로 배선·테스트 파일 일치, `diff -u`로 호스트의 단일 변경을 확인했다. 아래 결과는 미실행 상태에서 단언을 읽어 도출한 실패 예상이다.

| 임시 사본 | 변형 | 실패 예상과 이유 |
| --- | --- | --- |
| `/private/tmp/paragon-t07.Ve3o25ff/red-no-detach` | 닫힘 처리에서 `self.detach()` 제거 | 3번 `test03_ownDidCloseDetachesBeforeCallingHookOnce`는 훅 진입 시점과 알림 처리 후에도 콘텐츠가 붙어 있어 실패한다. 5번 `test05_attachAfterDidCloseCreatesNewContent`는 기존 부착이 남아 팩토리 호출 1회 및 같은 인스턴스로 실패한다. |
| `/private/tmp/paragon-t07.Ve3o25ff/red-no-object` | 알림 등록의 `object: popover`를 `object: nil`로 변경 | 4번 `test04_ignoresAnotherPopoversDidClose`는 다른 팝오버 알림으로 콘텐츠가 분리되고 훅도 1회 호출되어 실패한다. |

## 막힘

- Xcode 앱 타깃의 빌드·링크와 AppTests 실행은 발주의 `xcodebuild` 금지에 따라 미검증이다. 위의 소스 컴파일과 타입 검사는 완료했다. 메인에서 정상본과 두 대조 사본의 AppTests를 실행한다.
- 로컬 미추적 생성물 `PARAGON-MB.xcodeproj/project.pbxproj`의 소스 그룹은 개별 파일 참조를 사용한다. 기존 생성물에는 신규 파일 두 개가 빠져 있다. 메인 실행 전에 기존 `project.yml`로 `xcodegen generate`가 필요하다.
- AC-15의 장중 10초 `sample`에서 닫힌 팝오버의 `WatchlistRowView.body` 0회 및 AC-14 Release CPU는 게이트 ② 실측 항목이다. 이번 세션에서 미측정이다.

## 구현 의심

- 관찰 토큰은 호스트가 소유한 `CloseObservation`의 `deinit`이 해제한다. 메인 액터 격리에서 토큰을 꺼내지 않고 정리할 수 있게 했다. 7번 테스트는 호스트 해제와 후속 알림에서 훅 호출 0회를 검사한다. 토큰 제거 호출은 소스에서 확인했다.
- 테스트가 보내는 알림은 합성이다. 현행화할 Xcode 프로젝트에서 AppTests를 실행하고, 게이트 ②에서 메뉴바 토글과 바깥 클릭으로 닫은 뒤 다시 열어 실제 AppKit 알림과 패널을 확인한다.
