# T-07b 재열림 중 팝오버 닫힘 처리

기준은 `fix/ws-reconnect-loop`의 `79c4672d3f728838233fc03bad5c6b8ab4a385f4`다. 착수 시 작업 트리는 깨끗했다. [Q-1 r5의 빠른 재열림 판정](../qa/q1-r5-verdict.md) · [plan의 재열림 계약](../plan.md#L60) · [AC-15](../plan.md#L78).

## 변경 파일

- `PopoverContentHost.swift`에 마지막 기본 인자 `isPopoverShown`을 추가했다. 운영 호출은 `popover.isShown`을 알림 처리 시점에 읽는다. 팝오버가 보이지 않으면 먼저 분리하고, 보이면 기존 패널을 유지한다. 자기 팝오버의 닫힘 알림마다 훅을 한 번 호출한다. [호스트](../../../App/PopoverContentHost.swift#L10) · [운영 호출부](../../../App/StatusBarController.swift#L19).
- `PopoverContentHostTests.swift`에 08–10을 추가했다. 08은 첫 알림 뒤 컨트롤러 동일성과 훅 1회, 09는 한 호스트에서 이어지는 재부착의 팩토리 호출 수와 다음 닫힘 뒤 콘텐츠 `nil` 및 훅 누적 2회, 10은 기존 06의 임시 목록과 모의 서비스를 이용한 VM 토스트 해제 및 동일 컨트롤러 유지를 검사한다. 01–07의 본문은 HEAD와 바이트 단위로 일치했다. [AppTests](../../../Tests/AppTests/PopoverContentHostTests.swift#L122).
- 이 결과 파일에 명령, 출력과 대조 사본 경로를 기록했다.

## 실행 명령과 출력

Swift 6.4.2, `arm64-apple-macosx13.0`에서 T-07 정적 확인의 명령 형식으로 실행했다. 앱 모듈과 오브젝트는 각각 종료 0과 기존 경고 3건, AppTests 두 파일의 타입 검사는 종료 0과 기존 경고 8건이다. 세 로그를 T-07 성공 로그와 각각 `cmp`로 비교해 바이트 단위 일치를 확인했다. 변경 파일 2개에 대한 컴파일러 진단과 네 명령의 오류는 모두 0건이다. 원본 로그를 아래에 연결하고, 코드 블록에는 행 끝 공백을 걷어낸 전체 출력을 실었다.

T-07에서 생성한 PMCore 모듈을 사용했다. `git diff --exit-code 4f09990d6aee5483815977ac3b271a5e535b1115 HEAD -- Package.swift Sources/PMCore Tests/PMCoreTests`는 종료 0, 출력 0줄이었다. 이번 변경 경로에도 PMCore가 없어 `swift test`는 생략했다.

### 호스트 Swift 6 엄격 동시성 타입 검사

~~~sh
swiftc -typecheck -swift-version 6 -strict-concurrency=complete -warnings-as-errors -target arm64-apple-macosx13.0 -module-cache-path /private/tmp/paragon-t07b.Hgz3qIju/host-swift6-cache App/PopoverContentHost.swift
~~~

종료 0, 출력 0줄. [호스트 로그](/private/tmp/paragon-t07b.Hgz3qIju/host-typecheck.log).

### 앱 소스 전체 모듈 및 오브젝트 생성

~~~sh
swiftc -Xfrontend -disable-sandbox -emit-module -enable-testing -swift-version 5 -target arm64-apple-macosx13.0 -module-name PARAGON_MB -module-cache-path /private/tmp/paragon-t07b.Hgz3qIju/app-module-cache -I /private/tmp/paragon-t07.Ve3o25ff/build/arm64-apple-macosx/debug/Modules -emit-module-path /private/tmp/paragon-t07b.Hgz3qIju/PARAGON_MB.swiftmodule $(rg --files App -g '*.swift' | sort)
swiftc -Xfrontend -disable-sandbox -c -whole-module-optimization -swift-version 5 -target arm64-apple-macosx13.0 -module-name PARAGON_MB -module-cache-path /private/tmp/paragon-t07b.Hgz3qIju/app-module-cache -I /private/tmp/paragon-t07.Ve3o25ff/build/arm64-apple-macosx/debug/Modules -o /private/tmp/paragon-t07b.Hgz3qIju/PARAGON_MB.o $(rg --files App -g '*.swift' | sort)
~~~

두 명령 모두 종료 0. 두 출력은 바이트 단위로 일치했다. [앱 모듈 로그](/private/tmp/paragon-t07b.Hgz3qIju/app-emit-module.log) · [앱 오브젝트 로그](/private/tmp/paragon-t07b.Hgz3qIju/app-compile.log).

~~~text
App/AppDelegate.swift:26:30: warning: capture of 'rest' with non-Sendable type 'KISRESTClient' in a '@Sendable' closure; this is an error in the Swift 6 language mode [#SendableClosureCaptures]
24 |         let tokenManager = TokenManager(fetcher: {
25 |             guard let appKey, let appSecret else { throw KISRESTClient.RESTError.missingToken }
26 |             return try await rest.issueToken(appKey: appKey, appSecret: appSecret)
   |                              `- warning: capture of 'rest' with non-Sendable type 'KISRESTClient' in a '@Sendable' closure; this is an error in the Swift 6 language mode [#SendableClosureCaptures]
27 |         })
28 |

App/AppDelegate.swift:32:30: warning: capture of 'rest' with non-Sendable type 'KISRESTClient' in a '@Sendable' closure; this is an error in the Swift 6 language mode [#SendableClosureCaptures]
30 |         let approvalKeyProvider: KISWebSocketClient.ApprovalKeyProvider = {
31 |             guard let appKey, let appSecret else { throw KISRESTClient.RESTError.missingToken }
32 |             return try await rest.issueApprovalKey(appKey: appKey, appSecret: appSecret)
   |                              `- warning: capture of 'rest' with non-Sendable type 'KISRESTClient' in a '@Sendable' closure; this is an error in the Swift 6 language mode [#SendableClosureCaptures]
33 |         }
34 |

App/AppDelegate.swift:47:34: warning: capture of 'rest' with non-Sendable type 'KISRESTClient' in a '@Sendable' closure; this is an error in the Swift 6 language mode [#SendableClosureCaptures]
45 |             do {
46 |                 let token = try await tokenManager.validToken()
47 |                 return try await rest.lookupName(code: code, token: token, appKey: appKey ?? "", appSecret: appSecret ?? "")
   |                                  `- warning: capture of 'rest' with non-Sendable type 'KISRESTClient' in a '@Sendable' closure; this is an error in the Swift 6 language mode [#SendableClosureCaptures]
48 |             } catch let error as KISRESTClient.RESTError {
49 |                 if case .lookupFailed = error { throw SymbolLookupError.invalidCode }

[#SendableClosureCaptures]: <https://docs.swift.org/compiler/documentation/diagnostics/sendable-closure-captures>
~~~

### AppTests 타입 검사

~~~sh
swiftc -typecheck -swift-version 5 -target arm64-apple-macosx13.0 -module-cache-path /private/tmp/paragon-t07b.Hgz3qIju/app-tests-cache -I /private/tmp/paragon-t07b.Hgz3qIju -I /private/tmp/paragon-t07.Ve3o25ff/build/arm64-apple-macosx/debug/Modules -I /Applications/Xcode.app/Contents/Developer/Platforms/MacOSX.platform/Developer/usr/lib -F /Applications/Xcode.app/Contents/Developer/Platforms/MacOSX.platform/Developer/Library/Frameworks Tests/AppTests/WatchlistViewModelRefreshTests.swift Tests/AppTests/PopoverContentHostTests.swift
~~~

종료 0. [AppTests 로그](/private/tmp/paragon-t07b.Hgz3qIju/app-tests-typecheck.log).

~~~text
Tests/AppTests/WatchlistViewModelRefreshTests.swift:112:9: warning: no 'async' operations occur within 'await' expression [#UnnecessaryEffectMarker]
110 |
111 |         // authFailed 상태 주입
112 |         await service.emit(.error(.authFailed))
    |         `- warning: no 'async' operations occur within 'await' expression [#UnnecessaryEffectMarker]
113 |         await drainTasks()
114 |         XCTAssertEqual(vm.state, .authFailed)

Tests/AppTests/WatchlistViewModelRefreshTests.swift:136:9: warning: no 'async' operations occur within 'await' expression [#UnnecessaryEffectMarker]
134 |         await drainTasks()
135 |
136 |         await service.emit(.error(.authFailed))
    |         `- warning: no 'async' operations occur within 'await' expression [#UnnecessaryEffectMarker]
137 |         await drainTasks()
138 |

Tests/AppTests/WatchlistViewModelRefreshTests.swift:159:9: warning: no 'async' operations occur within 'await' expression [#UnnecessaryEffectMarker]
157 |         await drainTasks()
158 |
159 |         await service.emit(.error(.authFailed))
    |         `- warning: no 'async' operations occur within 'await' expression [#UnnecessaryEffectMarker]
160 |         await drainTasks()
161 |

Tests/AppTests/WatchlistViewModelRefreshTests.swift:165:9: warning: no 'async' operations occur within 'await' expression [#UnnecessaryEffectMarker]
163 |         XCTAssertTrue(vm.isRefreshing, "전제: refresh 직후 isRefreshing true")
164 |
165 |         await service.emit(.error(.authFailed))
    |         `- warning: no 'async' operations occur within 'await' expression [#UnnecessaryEffectMarker]
166 |         await drainTasks()
167 |

Tests/AppTests/WatchlistViewModelRefreshTests.swift:187:9: warning: no 'async' operations occur within 'await' expression [#UnnecessaryEffectMarker]
185 |         await service.emit(.quote(code: "005930", quote: sampleQuote))
186 |         await drainTasks()
187 |         await service.emit(.connection(false))
    |         `- warning: no 'async' operations occur within 'await' expression [#UnnecessaryEffectMarker]
188 |         await drainTasks()
189 |         XCTAssertEqual(vm.state, .wsDisconnected, "전제: wsDisconnected 진입")

Tests/AppTests/WatchlistViewModelRefreshTests.swift:212:9: warning: no 'async' operations occur within 'await' expression [#UnnecessaryEffectMarker]
210 |         await service.emit(.quote(code: "005930", quote: sampleQuote))
211 |         await drainTasks()
212 |         await service.emit(.connection(false))
    |         `- warning: no 'async' operations occur within 'await' expression [#UnnecessaryEffectMarker]
213 |         await drainTasks()
214 |

Tests/AppTests/WatchlistViewModelRefreshTests.swift:220:9: warning: no 'async' operations occur within 'await' expression [#UnnecessaryEffectMarker]
218 |
219 |         // quote 없이 .connection(true) 단독 수신 — 행5 단독 복귀 경로
220 |         await service.emit(.connection(true))
    |         `- warning: no 'async' operations occur within 'await' expression [#UnnecessaryEffectMarker]
221 |         await drainTasks()
222 |

Tests/AppTests/WatchlistViewModelRefreshTests.swift:245:9: warning: no 'async' operations occur within 'await' expression [#UnnecessaryEffectMarker]
243 |
244 |         // loadFailed 배너 노출
245 |         await service.emit(.error(.loadFailed))
    |         `- warning: no 'async' operations occur within 'await' expression [#UnnecessaryEffectMarker]
246 |         await drainTasks()
247 |         XCTAssertTrue(vm.loadFailed, "전제: loadFailed==true")

[#UnnecessaryEffectMarker]: <https://docs.swift.org/compiler/documentation/diagnostics/unnecessary-effect-marker>
~~~

## 대조 (red)

~~~sh
git archive HEAD | tar -x -C /private/tmp/paragon-t07b.Hgz3qIju/red-skip-hook
git archive HEAD | tar -x -C /private/tmp/paragon-t07b.Hgz3qIju/red-always-detach
~~~

두 사본에 호스트와 테스트의 최종 구현을 복사한 뒤 호스트의 닫힘 처리만 각각 변형했다. 각 사본의 파일 161개를 HEAD 아카이브와 대조했고 차이는 호스트·테스트 2개였다. 두 사본의 테스트 파일은 구현본과 바이트 단위로 일치했고, 호스트는 `diff -u`에서 의도한 분기 한 곳만 달랐다. 두 변형의 호스트에 위 Swift 6 타입 검사 명령을 각 사본 루트에서 실행해 종료 0, 각각 출력 0줄을 확인했다. [훅 생략 변형 로그](/private/tmp/paragon-t07b.Hgz3qIju/red-skip-hook-typecheck.log) · [항상 분리 변형 로그](/private/tmp/paragon-t07b.Hgz3qIju/red-always-detach-typecheck.log).

아래는 `PARAGON-MBTests/PopoverContentHostTests`의 단언과 변형 코드를 대조한 실패 예상이다. XCTest 실측은 메인 단계에 남아 있다.

| 사본 | 변형 | 실패 예상 |
| --- | --- | --- |
| [red-skip-hook](/private/tmp/paragon-t07b.Hgz3qIju/red-skip-hook) | `guard !shown else { return }`로 보이는 상태에서 훅까지 건너뜀 | **08** 첫 알림의 훅 호출 0회, 기대 1회. **09** 다음 닫힘 뒤 훅 누적 1회, 기대 2회. **10** 닫힘 훅을 건너뛰어 `undoToast`가 남음. |
| [red-always-detach](/private/tmp/paragon-t07b.Hgz3qIju/red-always-detach) | 보임 판정을 생략하고 매번 `detach()` 호출 | **08** 첫 알림 뒤 콘텐츠가 `nil`이라 동일성 단언 실패. **09** 재부착에서 팩토리 호출 수가 1회에서 2회로 증가. **10** 토스트 해제 뒤 콘텐츠가 `nil`이라 동일성 단언 실패. |

## 막힘

- AppTests와 두 red의 `-only-testing` 실행은 발주에 따라 메인 실행 단계에 남아 있다. 사본은 보존했다. 메인은 각 아카이브 사본의 `project.yml`에서 Xcode 프로젝트를 생성한 뒤 실행할 수 있다.
- AC-15의 네이티브 재열림 타이밍과 장중 10초 `sample`은 게이트 ② 실측에 남아 있다.

## 구현 의심

- 테스트 08–10의 보임 상태는 주입값이며 닫힘 알림은 합성이다. 실제 닫힘 애니메이션 중 재열림에서 AppKit의 알림 순서, 패널 유지와 토스트 해제, 뒤이은 닫힘 시 분리를 함께 관측해야 한다.
