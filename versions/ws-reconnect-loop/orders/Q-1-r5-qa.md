너가 수탁 QA (GPT-6.2-sol) 다. 하위 위임 · 서브에이전트 · collab 생성 0, 직접 판정한다.
역할 = 한정 수탁 (`~/.codex/AGENTS.md` «한정 수탁»). 판정만 한다. 제품 코드 · 테스트 · plan.md · CHANGELOG 수정 금지. 쓰기 허용 = 결과 파일 1개.

# Q-1 r5 확인 — ws-reconnect-loop (게이트 ② 2차 결함 T-07 · AC-15 단위 부분과 그 영향 범위만 · 새 전수 리뷰 아님)

## 0. 입력 (읽기 전용 · 보호 입력)
- plan: `versions/ws-reconnect-loop/plan.md` «StatusBarController · 팝오버 콘텐츠 수명 (T-07 · 게이트 ② 2차 결함)» 절 · AC-14 · AC-15 문언 · §검사 · QA 의 «게이트 ② 2차» 줄.
- 발주 · 수탁 결과: `orders/T-07-popover.md` · `orders/T-07-popover.result.md`.
- 변경: `git -C /Users/gazitofu/Developer/PARAGON-MB diff 4f09990..HEAD -- App Tests` (r4 PASS 이후 제품 · 테스트 변경은 이것뿐 · 그 앞 커밋 c646242 · 4f09990 은 문서).
- 메인 리뷰 수정 1건 (수탁 결과 뒤): `App/PopoverContentHost.swift` didClose 처리에 `guard !self.popover.isShown else { return }` (닫힘 애니메이션 중 재열림 시 늦은 didClose 가 보이는 패널을 떼지 않음). 단위 테스트는 팝오버를 실제로 띄우지 않으므로 이 분기는 테스트로 덮이지 않음.
- 실행 증거 (이미 실행됨 · 같은 명령 재실행 금지 · 샌드박스에서 `xcodebuild` 불가): 메인 `qa/evidence/r5/apptests.log` (`xcodegen generate` 뒤 `xcodebuild ... test` 전수 · 메인 수정 포함 HEAD) · `qa/evidence/r5/red-no-detach.log` · `qa/evidence/r5/red-no-object.log` (수탁 대조 사본 `/private/tmp/paragon-t07.Ve3o25ff/red-*` 에서 `-only-testing:PARAGON-MBTests/PopoverContentHostTests`). PMCore 는 이번 변경 0 (r4 증거 `qa/evidence/r4/` 유효).

## 1. 검사 축
- AC-15 단위: 7개 테스트가 AC-15 문언 (처음 콘텐츠 없음 · 부착 시 팩토리 1회 · 320×360 · 자기 didClose → nil + 훅 1회 · 다른 팝오버 무시 · 재부착 새 인스턴스 · 닫힘 훅이 VM 되돌리기 토스트 해제) 을 각각 실제로 단정하는지 · red 2종의 실패가 예측 (no-detach → 03 · 05 / no-object → 04) 과 맞는지.
- 배선: `StatusBarController` 가 열기 직전에만 부착하고 (show 전 attach · content nil 로 show 되는 경로 0) 닫힘은 didClose 한 경로로만 분리하는지 · `hasStarted` · `viewModel.start()` · 컨텍스트 메뉴 · 설정 · 종료 · 로그인 항목 동작 무변경 · 관찰 해제 (deinit) · 메인 액터 격리.
- 메인 수정 (`isShown` 가드) 이 다른 축을 깨지 않는지 (정상 닫힘 경로에서 isShown 은 false · 테스트 03/05/06 통과 근거) · 가드 때문에 분리가 영구히 빠지는 경로가 있는지 (재열림 뒤 다음 닫힘에서 다시 didClose 가 오는지 논리로 판정).
- 영향 범위: 뷰 로컬 상태 초기화 (hover · 틱 하이라이트 · 스켈레톤 펄스 · 입력 포커스) 와 토스트 해제가 plan 확정안 서술과 어긋나는 사용자 여정이 있는지 (종목 추가 V3 진행 중 닫고 다시 열기 · 삭제 직후 닫기 · 인증 실패 배너 상태에서 닫고 열기). VM 이 정본인 상태가 다시 열 때 유지되는지 코드로 확인.
- AC-14 의 런타임 축 (CPU · `sample` 0회) 은 장중 게이트 ② 재계측 몫이므로 판정 대상이 아님 · «미검증» 에만 적는다.

## 2. 종료 조건
- 결과 파일 `/Users/gazitofu/Developer/PARAGON-MB/versions/ws-reconnect-loop/qa/q1-r5-verdict.md`: 첫 줄 `verdict: PASS` 또는 `verdict: FAIL` · «AC-15 판정» (축별 판정 · 근거 파일:줄) · «배선 · 메인 수정» · «영향 범위» · «새로 발견 (범위 밖이면 Follow-up 후보로만 · 판정에 넣지 않음)» · «미검증».
- 결과 파일은 실행기 종료 메시지 파일 (`q1-r5-verdict.last.md`) 과 다르다.
- 판정 중 입력이 바뀐 것을 발견하면 (git status) 멈추고 «입력 변경» 으로 기록한다.
