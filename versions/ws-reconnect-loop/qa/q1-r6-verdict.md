verdict: PASS

# Q-1 r6 재확인 · ws-reconnect-loop

2026-12-14 · `fix/ws-reconnect-loop` · `beadb10..694dc31118e046bc1d5e4e00c86d47b37c4adb8d`. r5의 재열림 중 `didClose` 결함과 직접 영향만 판정했다. 고정 커밋의 코드, 두 대조 사본, 제공된 r6 XCTest 로그를 대조했다. [r6 발주:12](../orders/Q-1-r6-qa.md#L12) · [plan:101](../plan.md#L101).

## r5 FAIL 축 판정

- **닫힘 훅과 콘텐츠 분리 PASS.** r5의 조기 반환은 재열림 중 분리와 훅을 모두 건너뛰었다. r6은 자기 팝오버의 `didClose`를 받을 때마다 보임 여부를 읽고, `true`이면 분리만 생략하며 `false`이면 먼저 분리한다. 두 경우 모두 공통의 `onDidClose()` 한 곳으로 진행한다. 같은 호스트의 다음 알림도 새로 평가하므로 그때 보이지 않으면 분리된다. plan의 재열림 예외와 AC-15 단위 계약에 일치한다. [r5 판정:31](q1-r5-verdict.md#L31) · [plan:60](../plan.md#L60) · [plan:78](../plan.md#L78) · [호스트:21](../../../App/PopoverContentHost.swift#L21) · [호스트:45](../../../App/PopoverContentHost.swift#L45).
- **기존 패널 재사용과 뷰 로컬 상태 PASS(코드).** `attach()`는 콘텐츠가 이미 있으면 반환한다. 재열림에서 보임 상태로 받은 알림은 그 컨트롤러를 유지하므로 호스트가 패널을 새로 만들어 뷰 로컬 상태를 초기화하는 경로가 없다. 정상 닫힘으로 분리한 뒤 열면 새 `PanelRootView` 호스트가 만들어지는 r5 경로가 유지된다. 08·10의 동일성 단언과 09의 팩토리 단언이 이 수명 계약을 뒷받침한다. [plan:58](../plan.md#L58) · [plan:60](../plan.md#L60) · [r5 판정:35](q1-r5-verdict.md#L35) · [호스트:37](../../../App/PopoverContentHost.swift#L37) · [운영 팩토리:23](../../../App/StatusBarController.swift#L23) · [열기:84](../../../App/StatusBarController.swift#L84).

| 테스트 | 소스에서 확인한 실제 단언 | r6 로그 |
| --- | --- | --- |
| 08 | `true` 주입 후 자기 알림 1회. 알림 전에 꺼낸 컨트롤러와 이후 컨트롤러의 `===`, 훅 1회를 확인한다. | [테스트:122](../../../Tests/AppTests/PopoverContentHostTests.swift#L122) · [통과:289](evidence/r6/apptests.log#L289) |
| 09 | 같은 호스트에서 `true` 알림 뒤 `attach()`를 다시 해도 팩토리 호출 수가 그대로다. `false`로 바꾼 뒤 두 번째 알림에서 콘텐츠 `nil`, 훅 누적 2회를 확인한다. 각 분기의 1회 단언은 08과 03에도 있다. | [테스트:137](../../../Tests/AppTests/PopoverContentHostTests.swift#L137) · [03:35](../../../Tests/AppTests/PopoverContentHostTests.swift#L35) · [통과:291](evidence/r6/apptests.log#L291) |
| 10 | UUID 임시 목록으로 VM에 종목을 넣고 삭제한 뒤 토스트가 생겼음을 먼저 확인한다. `true`에서 자기 알림을 보내 실제 `dismissUndoToast()`가 토스트를 `nil`로 만들고 컨트롤러 `===`가 유지됨을 확인한다. | [테스트:161](../../../Tests/AppTests/PopoverContentHostTests.swift#L161) · [VM:200](../../../App/ViewModels/WatchlistViewModel.swift#L200) · [통과:293](evidence/r6/apptests.log#L293) |

**두 red 대조 PASS.** 두 사본에서 `App`, `Tests`, `Sources`, `Package.swift`, `project.yml`의 HEAD 추적 파일 65개를 바이트 대조했다. 사본별 차이는 호스트의 닫힘 분기 한 곳이었다. 로그의 `-only-testing` 대상과 호스트·테스트 컴파일 경로도 각 사본과 일치한다. 케이스 식별자별 시작·종료를 대조한 결과, 두 실행 각각 10건 중 01–07 통과, 08–10 실패, 스킵·누락·중복 0건이었다. 실패 단언은 각 3개로 수탁 예측과 일치한다. [수탁 예측:147](../orders/T-07b-popover.result.md#L147) · [skip-hook 실행:2](evidence/r6/red-skip-hook.log#L2) · [skip-hook 컴파일:815](evidence/r6/red-skip-hook.log#L815) · [skip-hook 테스트 컴파일:979](evidence/r6/red-skip-hook.log#L979) · [always-detach 실행:2](evidence/r6/red-always-detach.log#L2) · [always-detach 컴파일:779](evidence/r6/red-always-detach.log#L779) · [always-detach 테스트 컴파일:902](evidence/r6/red-always-detach.log#L902).

| 변형 | 로그에서 확인한 실패 | 근거 |
| --- | --- | --- |
| `red-skip-hook` | 08 훅 0회(기대 1회), 09 누적 1회(기대 2회), 10 기존 `UndoToast`가 남아 `XCTAssertNil` 실패. | [08:1184](evidence/r6/red-skip-hook.log#L1184) · [09:1187](evidence/r6/red-skip-hook.log#L1187) · [10:1190](evidence/r6/red-skip-hook.log#L1190) · [집계:1193](evidence/r6/red-skip-hook.log#L1193) |
| `red-always-detach` | 08과 10에서 컨트롤러 동일성 실패, 09에서 재부착 팩토리 누적 2회(기대 1회). | [08:1184](evidence/r6/red-always-detach.log#L1184) · [09:1187](evidence/r6/red-always-detach.log#L1187) · [10:1190](evidence/r6/red-always-detach.log#L1190) · [집계:1193](evidence/r6/red-always-detach.log#L1193) |

## 영향 범위

- **운영 배선과 r5 정상 경로 PASS.** `App`·`Tests` diff는 호스트와 그 테스트 두 파일이다. `StatusBarController`의 기존 호출은 새 인자를 생략한다. 기본 클로저는 생성 시의 Bool을 저장하지 않고 콜백 시 동일 `NSPopover.isShown`을 읽는다. 정상 `false`에서는 r5와 같이 분리 후 훅을 호출한다. `attach()` 직후 `show`, 좌클릭 `performClose`, 바깥 클릭 `.transient`와 VM의 토스트 해제 배선도 r5와 동일하다. [호스트:11](../../../App/PopoverContentHost.swift#L11) · [운영 배선:21](../../../App/StatusBarController.swift#L21) · [토글:84](../../../App/StatusBarController.swift#L84) · [r5 판정:28](q1-r5-verdict.md#L28).
- **01–07 회귀 PASS.** 기준 커밋과 테스트 본문이 바이트 단위로 같다. 공용 팩토리는 기본 `nil`을 넘기므로 01–07은 운영과 같은 기본 분기를 사용한다. 최종 Debug macOS arm64 로그의 5개 XCTest 클래스에서 HEAD 테스트 목록 38개와 시작·종료를 식별자별로 대조했다. 38건 통과, 실패·스킵·누락·중복 0건이며 팝오버 01–10이 모두 포함된다. 03은 분리 후 훅 1회, 05는 새 인스턴스, 06은 VM 토스트 해제, 07은 호스트 약참조 해제와 이후 훅 0회를 각각 확인했다. [테스트:8](../../../Tests/AppTests/PopoverContentHostTests.swift#L8) · [공용 팩토리:186](../../../Tests/AppTests/PopoverContentHostTests.swift#L186) · [실행:2](evidence/r6/apptests.log#L2) · [01–07:274](evidence/r6/apptests.log#L274) · [전수 집계:341](evidence/r6/apptests.log#L341).
- **클로저 캡처와 메인 액터 PASS(코드).** 새 기본 클로저가 캡처하는 객체는 초기화 인자인 `popover`다. 관찰 블록은 호스트를 약하게 잡고 운영 훅은 VM을 약하게 잡는다. 팩토리는 VM을 잡으며, 새 클로저로 호스트에 되돌아오는 강한 참조가 생기지 않는다. 호스트가 소유한 토큰 래퍼의 `deinit`은 관찰을 해제한다. 호스트·호출부와 세 클로저가 `@MainActor`이고, 알림 콜백은 `.main`에서 `MainActor.assumeIsolated` 내부로 들어간 뒤에만 상태를 읽고 분리·훅을 수행한다. 호스트 해제는 07의 로그로도 확인했다. [호스트:3](../../../App/PopoverContentHost.swift#L3) · [콜백:21](../../../App/PopoverContentHost.swift#L21) · [관찰 해제:49](../../../App/PopoverContentHost.swift#L49) · [운영 캡처:23](../../../App/StatusBarController.swift#L23) · [07 통과:287](evidence/r6/apptests.log#L287).

## 새로 발견

검사 범위에서 추가 결함을 발견하지 않았다.

## 미검증

- **AC-14 런타임.** 게이트 ② 장중 Release에서 시세 수신, 새로고침 10회 전후의 ESTABLISHED WS 소켓 수, 닫힌 상태 5분 평균 CPU, footprint 추세를 확인한다. [plan:77](../plan.md#L77) · [게이트:98](../plan.md#L98).
- **AC-15 장중 `sample`.** 게이트 ②에서 닫힌 상태의 10초 `sample`에 `WatchlistRowView.body`가 0회인지 확인한다. [plan:78](../plan.md#L78).
- **네이티브 재열림 타이밍.** 08–10은 보임 값을 주입하고 `didClose`를 게시한 단위 증거다. 실제 메뉴바에서 삭제 직후 닫기 → 애니메이션 중 재열기 → 다시 닫기를 수행해 AppKit 통지 순서와 `isShown`, 토스트 해제, 뷰 로컬 상태, 마지막 분리를 직접 확인하는 일은 게이트 ②에 남아 있다. [알림 픽스처:198](../../../Tests/AppTests/PopoverContentHostTests.swift#L198) · [r6 발주:15](../orders/Q-1-r6-qa.md#L15).
