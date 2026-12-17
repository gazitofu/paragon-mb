너가 수탁 (GPT-6.2-sol) 이다. 하위 위임 · 서브에이전트 · collab 생성 0, 직접 구현한다.
역할 = 한정 수탁 (`~/.codex/AGENTS.md` «한정 수탁»). 이 발주 범위만 집행한다. plan.md status · AC 체크박스 · 다른 태스크 · 커밋은 건드리지 않는다.

# T-07 팝오버 닫힘 동안 패널 분리 — ws-reconnect-loop (게이트 ② 2차 결함 · AC-15)

## 0. 환경 · 계약
- repo: `/Users/gazitofu/Developer/PARAGON-MB` · 브랜치 `fix/ws-reconnect-loop` · 트리 clean (이 발주문 커밋 직후).
- 입력 (읽기 전용): `versions/ws-reconnect-loop/plan.md` «StatusBarController · 팝오버 콘텐츠 수명 (T-07)» 절 · AC-15 문언 · `App/StatusBarController.swift` · `App/Views/PanelRootView.swift` · `App/ViewModels/WatchlistViewModel.swift` (`dismissUndoToast()`) · 기존 AppTests 형식 `Tests/AppTests/WatchlistViewModelRealtimeTests.swift`.
- 결함 실측: 팝오버가 닫혀 있어도 `popover.contentViewController` (= `NSHostingController(PanelRootView)`) 가 붙어 있어 시세 틱마다 SwiftUI 갱신 · 레이아웃이 돈다 (Release 7분 평균 CPU 8.78% · sample 핫스팟 `WatchlistRowView.body` · `NSHostingView.layout()`).
- 수정 허용 경로: 새 파일 `App/PopoverContentHost.swift` · `App/StatusBarController.swift` · 새 파일 `Tests/AppTests/PopoverContentHostTests.swift` · 결과 파일 `versions/ws-reconnect-loop/orders/T-07-popover.result.md`.
- Xcode 프로젝트는 폴더 동기화 그룹 (`project.yml` · xcodegen 산출물 미추적) 이라 새 파일 등록 작업 불필요.
- 그 밖의 제품 코드 · 뷰 · VM · PMCore 수정 금지. 주석 · 테스트 메시지 한국어만. 네트워크 · 설치 · `xcodebuild` 금지 (샌드박스 불가 · 메인이 밖에서 AppTests 실행). `swift test` (PMCore) 는 회귀 확인용으로 실행 가능 · Keychain · 실소켓 테스트는 샌드박스에서 실패 · 제외가 정상.
- 결과 파일은 실행기 종료 메시지 파일 (`T-07-popover.last.md`) 과 다르다.

## 1. 구현
1. `App/PopoverContentHost.swift`: `@MainActor final class PopoverContentHost`.
   - `init(popover: NSPopover, contentSize: NSSize, makeContent: @escaping @MainActor () -> NSViewController, onDidClose: @escaping @MainActor () -> Void)`.
   - 생성 시 `popover.contentViewController` 는 건드리지 않는다 (호출 측이 nil 로 둔 상태 전제) · `NotificationCenter.default` 에서 `NSPopover.didCloseNotification` 을 **그 popover 객체만** 관찰 (`object: popover`). 관찰 토큰은 deinit 에서 해제.
   - `attach()`: 콘텐츠가 없을 때만 `makeContent()` 로 새 컨트롤러를 만들어 `popover.contentViewController` 에 넣고 `popover.contentSize = contentSize`. 이미 붙어 있으면 아무것도 안 한다 (팩토리 재호출 0).
   - `detach()`: `popover.contentViewController = nil`.
   - didClose 처리: `detach()` 후 `onDidClose()` 1회. 알림 블록은 메인 큐에서 받아 `MainActor.assumeIsolated` 등으로 격리 위반 없이 호출 (Swift 6 경고 · 오류 0 · 기존 빌드 설정 그대로).
   - `var hasContent: Bool { popover.contentViewController != nil }` (테스트 · 진단용).
2. `App/StatusBarController.swift`:
   - init 에서 `popover.contentViewController = NSHostingController(...)` 즉시 부착을 지우고 `PopoverContentHost(popover: popover, contentSize: NSSize(width: 320, height: 360), makeContent: { [viewModel] in NSHostingController(rootView: PanelRootView(viewModel: viewModel)) }, onDidClose: { [weak viewModel] in viewModel?.dismissUndoToast() })` 를 소유 프로퍼티로 둔다 (기존 `popover.contentSize` 줄은 host 로 일원화).
   - `togglePopover()` 의 열기 분기: `popover.show(...)` 직전에 `contentHost.attach()`. 닫기 분기 (`performClose`) 는 그대로 (분리는 didClose 알림 한 경로로만).
   - `hasStarted` · `viewModel.start()` · 컨텍스트 메뉴 · 설정 · 종료 · 로그인 항목 동작 무변경.
   - 클래스 문서 주석의 «팝오버 콘텐츠는 NSHostingController 로 호스팅» 문장에 «보이는 동안만 부착 (닫힘 = 분리 · 시세 틱 렌더링 0)» 을 더한다.

## 2. 테스트 `Tests/AppTests/PopoverContentHostTests.swift` (`@testable import PARAGON_MB` · `@MainActor`)
실 `NSPopover` 를 쓰되 화면에 띄우지 않는다 (`show` 호출 0). 닫힘은 `NotificationCenter.default.post(name: NSPopover.didCloseNotification, object: popover)` 로 흉내낸다. 팩토리는 호출 수를 세는 클로저 · 콘텐츠는 빈 `NSViewController()` (view 는 `NSView(frame:)` 지정).
1. 생성 직후 `hasContent == false` · 팩토리 0회.
2. `attach()` → `hasContent == true` · 팩토리 1회 · `popover.contentSize == 320×360`. 다시 `attach()` → 팩토리 여전히 1회 · 같은 인스턴스 (`===`).
3. 자기 팝오버 didClose 알림 → `hasContent == false` · `onDidClose` 1회.
4. 다른 `NSPopover` 객체의 didClose 알림 → 콘텐츠 유지 · `onDidClose` 0회.
5. 닫힘 뒤 `attach()` → 팩토리 2회 · 이전 인스턴스와 다름 (`!==`).
6. 닫힘 훅 배선: `WatchlistViewModel` 을 기존 AppTests 방식으로 만들고 되돌리기 토스트를 띄운 상태 (`undoToast != nil` · 기존 삭제 경로 사용) 에서 host 의 `onDidClose` 를 `{ vm.dismissUndoToast() }` 로 준 뒤 didClose 알림 → `undoToast == nil`. (StatusBarController 자체는 시스템 상태바를 만들므로 테스트에서 생성하지 않는다.)
7. host 해제 뒤 (변수 nil · autoreleasepool) 알림을 보내도 크래시 · 훅 호출 0 (관찰 해제 확인).

## 3. 대조 (red)
- `git archive HEAD | tar -x -C <임시 디렉터리>` 사본에서만, 이 발주 구현을 적용한 뒤 `PopoverContentHost` 의 didClose 처리에서 `detach()` 호출을 지운 변형과 `object: popover` 를 `object: nil` 로 바꾼 변형을 각각 만든다. 샌드박스에서 AppTests 를 못 돌리면 각 변형에서 실패해야 할 테스트 번호와 이유를 결과 파일 «대조 (red)» 에 적는다 (메인이 밖에서 확인).

## 4. 마지막 확인
- `swift build` · `swift test` (PMCore 회귀 · Keychain · 실소켓 제외 가능) 끝 30줄 원문.
- 앱 타깃 컴파일을 샌드박스에서 확인할 수 없으면 «막힘» 에 그렇게 적는다 (추측으로 통과 표시 금지).
- 결과 파일 절: «변경 파일» · «실행 명령과 출력» · «대조 (red)» · «막힘» · «구현 의심».
