너가 수탁 (GPT-6.2-sol) 이다. 하위 위임 · 서브에이전트 · collab 생성 0, 직접 구현한다.
역할 = 한정 수탁 (`~/.codex/AGENTS.md` «한정 수탁»). 이 발주 범위만 집행한다. plan.md status · AC 체크박스 · 다른 태스크 · 커밋은 건드리지 않는다.

# T-07b 재열림 중 didClose 처리 — ws-reconnect-loop (Q-1 r5 FAIL · AC-15)

## 0. 환경 · 계약
- repo: `/Users/gazitofu/Developer/PARAGON-MB` · 브랜치 `fix/ws-reconnect-loop` · 트리 clean (이 발주문 커밋 직후).
- 입력 (읽기 전용): `versions/ws-reconnect-loop/qa/q1-r5-verdict.md` «빠른 재열림의 닫힘 훅 FAIL» · plan «StatusBarController · 팝오버 콘텐츠 수명» 절의 «닫힘 애니메이션 중 재열림» 줄 · AC-15 문언 · 현행 `App/PopoverContentHost.swift` (메인 가드가 `detach()` 와 `onDidClose()` 둘 다 앞에서 막음).
- 수정 허용 경로: `App/PopoverContentHost.swift` · `Tests/AppTests/PopoverContentHostTests.swift` · 결과 파일 `versions/ws-reconnect-loop/orders/T-07b-popover.result.md`.
- `StatusBarController` 호출 형태는 바꾸지 않는다 (새 인자는 기본값으로 운영 경로 무변경). 주석 · 테스트 메시지 한국어만. 네트워크 · 설치 · `xcodebuild` 금지 (메인이 밖에서 AppTests 실행). 앱 소스 · 테스트 타입 검사는 `orders/T-07-popover.result.md` «앱 소스와 AppTests 정적 확인» 명령 형식 그대로.
- 결과 파일은 실행기 종료 메시지 파일 (`T-07b-popover.last.md`) 과 다르다.

## 1. 구현
1. `PopoverContentHost.init` 에 마지막 인자 `isPopoverShown: (@MainActor () -> Bool)? = nil` 추가 (nil = `popover.isShown`). 내부 판정은 이 한 경로로만.
2. didClose 처리: 보이지 않으면 `detach()` · 보이면 분리 생략 (재열림 패널 유지) · 그 다음 `onDidClose()` 는 **항상 1회**. 주석은 이 의미로 고친다 (plan 문언과 같게).

## 2. 테스트 추가 (기존 01–07 유지 · 삭제 · 완화 금지)
- 08 `isPopoverShown` 을 `true` 로 주입 · `attach()` 뒤 자기 didClose → 콘텐츠 유지 (같은 인스턴스 `===`) · 훅 1회.
- 09 같은 host 에서 이어서: 08 상태 뒤 `attach()` → 팩토리 호출 수 불변 (재열림은 기존 패널 재사용) · 주입값을 `false` 로 바꾼 뒤 다시 didClose → 콘텐츠 nil · 훅 누적 2회.
- 10 VM 배선: T-07 06 방식으로 VM 토스트를 띄우고 `isPopoverShown` = `true` 상태의 didClose → `undoToast == nil` · 콘텐츠 유지.

## 3. 대조 (red)
- `git archive HEAD | tar -x -C <임시 디렉터리>` 사본 2개에 이 발주 구현을 적용한 뒤 각각: (a) 현행처럼 가드가 훅까지 막는 변형 (`guard !shown else { return }` 을 훅 앞에 둠) · (b) 보임 판정을 무시하고 항상 `detach()` 하는 변형. 실패해야 할 테스트 번호와 이유를 «대조 (red)» 에 적는다 (메인이 밖에서 `-only-testing` 으로 확인). 사본 경로를 적고 지우지 않는다.

## 4. 마지막 확인
- 앱 소스 · AppTests 타입 검사 출력 원문 (진단 0 확인). PMCore 는 변경 0 이라 `swift test` 불필요.
- 결과 파일 절: «변경 파일» · «실행 명령과 출력» · «대조 (red)» · «막힘» · «구현 의심».
