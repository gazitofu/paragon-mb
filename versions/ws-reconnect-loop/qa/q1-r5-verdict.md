verdict: FAIL

# Q-1 r5 확인 · ws-reconnect-loop

2026-12-14 · `fix/ws-reconnect-loop` · HEAD `beadb104158ed3b59b5e0d732a133a208ab7956b`. 판정 범위는 T-07의 AC-15 단위 검사, 팝오버 배선, 직접 영향 여정이다. `4f09990..HEAD`의 App·Tests 변경 3개를 검토했다. 계약과 검사 범위는 [plan.md:55](../plan.md#L55), [plan.md:77](../plan.md#L77), [plan.md:88](../plan.md#L88), [Q-1-r5-qa.md:13](../orders/Q-1-r5-qa.md#L13)에 따른다.

AC-15 단위 검사와 두 red 대조는 **PASS**. 전체 r5의 **FAIL**은 발주가 명시한 빠른 재열림 순서에서 메인 가드가 닫힌 회차의 토스트 해제까지 건너뛰는 코드 경로에 근거한다. 같은 경로에서 기존 호스팅 컨트롤러를 재사용하므로 재열림 시 뷰 로컬 상태의 초기화도 보장하지 않는다. 그 순서의 실기기 발생 여부는 미검증이다.

## AC-15 판정

12-14 15:07 Debug macOS arm64 전수 로그에서 XCTest 케이스 식별자별 시작과 결과를 대조했다. AppTests 35건 통과, 실패·스킵·중복·누락 0건이다. r4의 28건과 이번 01–07이 모두 포함된다. PMCore 소스·테스트·패키지 변경은 0개이며 r4 전수 104건 통과 증거를 이월했다. [r5 AppTests 명령·대상:1](evidence/r5/apptests.log#L1) · [r5 컴파일:84](evidence/r5/apptests.log#L84) · [r5 전수 결과:496](evidence/r5/apptests.log#L496) · [r4 AppTests:267](evidence/r4/apptests.log#L267) · [r4 PMCore:261](evidence/r4/swift-test.log#L261).

| 축 | 판정과 실제 단정 | 근거 |
| --- | --- | --- |
| 01 처음 콘텐츠 없음 | PASS. 새 팝오버의 `hasContent == false`와 팩토리 0회를 단정한다. | [테스트:8](../../../Tests/AppTests/PopoverContentHostTests.swift#L8) · [로그:434](evidence/r5/apptests.log#L434) |
| 02 부착 1회와 320×360 | PASS. 첫 부착의 실제 콘텐츠 존재, 팩토리 1회, `popover.contentSize == 320×360`을 단정한다. 두 번째 부착 뒤에도 팩토리 1회와 동일 컨트롤러(`===`)를 단정한다. | [테스트:17](../../../Tests/AppTests/PopoverContentHostTests.swift#L17) · [로그:436](evidence/r5/apptests.log#L436) |
| 03 자기 didClose | PASS. 자기 객체로 알림 1회 게시 후 콘텐츠 없음과 훅 정확히 1회를 단정한다. 훅에 진입했을 때 이미 콘텐츠가 없었는지도 실제 속성으로 읽는다. | [테스트:35](../../../Tests/AppTests/PopoverContentHostTests.swift#L35) · [로그:438](evidence/r5/apptests.log#L438) |
| 04 다른 팝오버 무시 | PASS. 별도 팝오버 알림 뒤 콘텐츠 존재, 같은 컨트롤러 유지, 훅 0회를 단정한다. | [테스트:52](../../../Tests/AppTests/PopoverContentHostTests.swift#L52) · [로그:440](evidence/r5/apptests.log#L440) |
| 05 새 인스턴스 재부착 | PASS. 자기 didClose 뒤 재부착 시 팩토리 누적 2회와 실제 컨트롤러가 이전 객체와 다름(`!==`)을 단정한다. | [테스트:67](../../../Tests/AppTests/PopoverContentHostTests.swift#L67) · [로그:442](evidence/r5/apptests.log#L442) |
| 06 VM 토스트 해제 | PASS. UUID 임시 목록과 모의 서비스를 사용한다. 실제 VM 삭제 직후 토스트가 존재하고, `dismissUndoToast()`를 연결한 합성 didClose 뒤 `nil`임을 단정한다. 운영 훅은 배선에서 확인했다. | [테스트:82](../../../Tests/AppTests/PopoverContentHostTests.swift#L82) · [로그:444](evidence/r5/apptests.log#L444) |
| 07 호스트 해제 | PASS. 호스트 약참조가 `nil`이고 후속 알림에도 훅 호출이 0회다. 토큰 제거 호출 자체는 코드로 확인했다. | [테스트:105](../../../Tests/AppTests/PopoverContentHostTests.swift#L105) · [로그:446](evidence/r5/apptests.log#L446) · [호스트:44](../../../App/PopoverContentHost.swift#L44) |

- **no-detach PASS.** 15:08:05의 선택 실행 7건 중 예측대로 03·05만 실패했다. 03에서 콘텐츠가 남고 훅에서 읽은 부착 상태가 `true`였다. 05에서 팩토리 호출이 1회에 그치고 컨트롤러가 그대로였다. XCTest의 실패 4회는 두 케이스의 실패 단정 합계다. [수탁 예측:114](../orders/T-07-popover.result.md#L114) · [대조 로그:1177](evidence/r5/red-no-detach.log#L1177).
- **no-object PASS.** 15:08:22의 선택 실행 7건 중 예측대로 04만 실패했다. 타 객체 알림에 콘텐츠가 사라져 존재·동일성 단정이 깨졌고, 훅은 기대 0회에 비해 1회 호출됐다. 실패 단정은 3회다. [수탁 예측:115](../orders/T-07-popover.result.md#L115) · [대조 로그:1168](evidence/r5/red-no-object.log#L1168).

## 배선 · 메인 수정

- **열기·닫기 배선 PASS.** App의 해당 `show` 호출 1곳은 버튼 유효성 확인 후 열기 분기의 `attach()` 바로 다음에 있다. `attach()`는 기존 컨트롤러를 확인하거나 non-optional 팩토리 결과를 넣으므로 소스상 콘텐츠가 `nil`인 채 `show`로 가는 경로는 0곳이다. 좌클릭 닫기는 기존 `performClose(nil)`, 바깥 클릭 닫기는 기존 `.transient`다. 제품 코드에서 콘텐츠를 `nil`로 하는 `detach()` 호출은 해당 팝오버의 didClose 관찰 블록 1곳이다. 최초 열림에서만 `hasStarted`를 세우고 `viewModel.start()`를 호출하는 코드와 우클릭 분기·메뉴·설정·종료·로그인 항목 경로는 기준 커밋과 동일하다. [StatusBarController:21](../../../App/StatusBarController.swift#L21) · [StatusBarController:76](../../../App/StatusBarController.swift#L76) · [StatusBarController:99](../../../App/StatusBarController.swift#L99) · [PopoverContentHost:18](../../../App/PopoverContentHost.swift#L18) · [PopoverContentHost:32](../../../App/PopoverContentHost.swift#L32).
- **관찰 해제·메인 액터 PASS.** 두 클래스와 팩토리·닫힘 훅이 `@MainActor`에 격리된다. 알림은 지정 팝오버 객체로 필터링하고 `.main`에서 받아 `MainActor.assumeIsolated` 안에서 상태를 읽고 변경한다. 콜백은 호스트를 약하게 참조한다. 호스트가 소유하는 토큰 래퍼의 `deinit`에 `removeObserver(token)`이 있다. [StatusBarController:8](../../../App/StatusBarController.swift#L8) · [PopoverContentHost:3](../../../App/PopoverContentHost.swift#L3) · [PopoverContentHost:18](../../../App/PopoverContentHost.swift#L18) · [PopoverContentHost:44](../../../App/PopoverContentHost.swift#L44).
- **닫힘 완료·다음 닫힘 PASS(코드).** 재열림 없이 닫힘이 끝나면 `isShown == false`이므로 알림 처리에서 분리 뒤 훅을 호출한다. 최종 소스의 03·05·06 통과는 표시하지 않은 실 `NSPopover`에 합성 알림을 보내 이 분기를 확인한 증거다. 재열림 뒤 지연 알림의 `isShown == true`에서는 보이는 패널을 보존한다. 가드는 관찰을 해제하거나 닫힘 처리를 소진하지 않는다. 다시 열린 팝오버가 다음에 정상적으로 닫히면 같은 객체의 새 didClose에서 `isShown == false`로 분리된다. 가드가 분리를 영구히 막는 상태는 코드에 없다. [PopoverContentHost:18](../../../App/PopoverContentHost.swift#L18) · [테스트의 합성 알림:133](../../../Tests/AppTests/PopoverContentHostTests.swift#L133) · [최종 로그:438](evidence/r5/apptests.log#L438) · [Apple isShown](https://developer.apple.com/documentation/appkit/nspopover/isshown) · [Apple didCloseNotification](https://developer.apple.com/documentation/appkit/nspopover/didclosenotification).
- **빠른 재열림의 닫힘 훅 FAIL(코드).** 발주가 상정한 순서인 삭제 → 닫기 시작 → 이전 didClose 처리 전에 재열림 → `isShown == true`인 상태로 이전 didClose 수신을 대입했다. 재열림의 `attach()`는 앞서 붙인 컨트롤러를 그대로 쓴다. 가드는 `detach()`와 `onDidClose()` 양쪽보다 앞에 있어 닫힌 회차의 훅 호출은 0회다. 당시 토스트가 살아 있다면 해제는 기존 뷰의 타이머 등에 맡겨져 재열린 패널에 남을 수 있다. plan은 닫힐 때 토스트를 해제하며 재열 때 이전 토스트를 표시하지 않는다고 명시한다. [발주:10](../orders/Q-1-r5-qa.md#L10) · [plan:55](../plan.md#L55) · [StatusBarController:23](../../../App/StatusBarController.swift#L23) · [StatusBarController:84](../../../App/StatusBarController.swift#L84) · [PopoverContentHost:22](../../../App/PopoverContentHost.swift#L22) · [PopoverContentHost:34](../../../App/PopoverContentHost.swift#L34) · [PanelRootView:36](../../../App/Views/PanelRootView.swift#L36).

## 영향 범위

- **정상 재열림의 뷰 로컬 상태 PASS(코드).** 분리 뒤 새 호스트에서 hover는 `false`, 틱 하이라이트는 `0`, 스켈레톤 펄스는 `false`에서 시작해 `onAppear`로 동작한다. V3 포커스는 새 뷰의 `@FocusState`에 있고 표시 시 다시 입력 필드에 준다. 빠른 재열림에서 기존 호스팅 컨트롤러를 재사용하는 흐름에는 이 초기화를 보장하는 코드가 없다. [PopoverContentHost:34](../../../App/PopoverContentHost.swift#L34) · [WatchlistRowView:12](../../../App/Views/WatchlistRowView.swift#L12) · [WatchlistView:56](../../../App/Views/WatchlistView.swift#L56) · [AddSymbolView:7](../../../App/Views/AddSymbolView.swift#L7) · [AddSymbolView:62](../../../App/Views/AddSymbolView.swift#L62).
- **V3 진행 중 재열기 PASS(코드).** 같은 `WatchlistViewModel`의 `addViewModel`로 V3를 다시 그린다. 입력값, 로딩·오류 상태, 조회 작업은 자식 VM에 있다. 닫는 동안 성공하면 기존 등록 경로에서 목록을 저장하고 V3를 끝낸다. 조회가 계속되거나 실패하면 재열 때 그 시점의 VM 상태를 읽는다. [StatusBarController:17](../../../App/StatusBarController.swift#L17) · [PanelRootView:22](../../../App/Views/PanelRootView.swift#L22) · [WatchlistViewModel:144](../../../App/ViewModels/WatchlistViewModel.swift#L144) · [AddSymbolViewModel:16](../../../App/ViewModels/AddSymbolViewModel.swift#L16) · [AddSymbolViewModel:65](../../../App/ViewModels/AddSymbolViewModel.swift#L65).
- **삭제 직후 닫기. 정상 닫힘 PASS, 빠른 재열림 FAIL(코드).** 삭제와 저장은 VM에서 즉시 처리한다. 정상 didClose의 `dismissUndoToast()`는 토스트만 비우므로 재열 때 삭제 결과는 유지된다. 마지막 종목 삭제 시에도 VM의 `.empty`가 유지되고 토스트는 사라진다. 빠른 재열림에는 위 닫힘 훅 누락이 적용된다. [WatchlistViewModel:171](../../../App/ViewModels/WatchlistViewModel.swift#L171) · [WatchlistViewModel:200](../../../App/ViewModels/WatchlistViewModel.swift#L200) · [PanelRootView:22](../../../App/Views/PanelRootView.swift#L22) · [PopoverContentHost:22](../../../App/PopoverContentHost.swift#L22).
- **인증 실패 배너 상태에서 재열기 PASS(코드).** 닫힘 훅은 VM의 인증 상태를 변경하지 않는다. 재열 때 같은 VM의 최신 목록·시세·화면 상태를 다시 구독하고, `.authFailed`가 유지된 경우 헤더가 인증 배너를 우선 선택한다. 닫힌 사이 기존 시세·복구 이벤트가 상태를 바꾸면 최신 상태를 반영한다. [WatchlistViewModel:20](../../../App/ViewModels/WatchlistViewModel.swift#L20) · [WatchlistViewModel:108](../../../App/ViewModels/WatchlistViewModel.swift#L108) · [WatchlistView:21](../../../App/Views/WatchlistView.swift#L21) · [MarketStatusHeader:11](../../../App/Views/MarketStatusHeader.swift#L11) · [MarketStatusHeader:104](../../../App/Views/MarketStatusHeader.swift#L104).

## 새로 발견

- 두 red 사본을 직접 비교했다. 배선과 테스트는 최종본과 바이트 단위로 같고 두 사본에는 뒤에 추가된 메인 가드가 없다. 최종 호스트에서 그 가드와 해당 주석을 제외하면, 각 사본에는 각각 `self.detach()` 제거와 `object: nil` 변경만 남는다. 두 red는 수탁 구현의 분리·객체 필터 검출력을 입증한다. 메인 가드의 빠른 재열림 분기는 별도 실동작 증거가 필요하다. [수탁 결과:108](../orders/T-07-popover.result.md#L108) · [no-detach 실행 경로:2](evidence/r5/red-no-detach.log#L2) · [no-object 실행 경로:2](evidence/r5/red-no-object.log#L2).

## 미검증

- **게이트 ② 장중 실측.** AC-14의 T-07 이후 Release 닫힘 CPU 5분 평균 < 5%, 소켓·시세·연타·footprint와 AC-15의 닫힘 중 장중 10초 `sample` 내 `WatchlistRowView.body` 0회. plan 2차 기록은 T-07 전 빌드의 기준선이다. [plan:76](../plan.md#L76) · [plan:98](../plan.md#L98).
- **네이티브 실동작.** 메뉴바와 바깥 클릭의 실 didClose 타이밍, 빠른 재열림 시 이전 didClose와 `isShown`이 겹치는지, 그때의 토스트·로컬 상태와 마지막 닫힘 뒤 분리를 직접 관측하지 않았다. 게이트 ②에서 삭제 직후 닫기·재열기·다시 닫기를 수행하며 각 didClose의 `isShown`, 콘텐츠 유무와 토스트 유무를 확인하면 해당 분기를 닫을 수 있다. [발주:14](../orders/Q-1-r5-qa.md#L14) · [수탁 결과:126](../orders/T-07-popover.result.md#L126).
