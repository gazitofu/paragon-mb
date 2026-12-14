너가 수탁 QA (GPT-6.2-sol) 다. 하위 위임 · 서브에이전트 · collab 생성 0, 직접 판정한다.
역할 = 한정 수탁 (`~/.codex/AGENTS.md` «한정 수탁»). 판정만 한다. 제품 코드 · 테스트 · plan.md · CHANGELOG 수정 금지. 쓰기 허용 = 결과 파일 1개.

# Q-1 r6 재확인 — ws-reconnect-loop (r5 FAIL 축 «재열림 중 didClose» 와 그 영향 범위만 · 새 전수 리뷰 아님)

## 0. 입력 (읽기 전용 · 보호 입력)
- r5 판정문: `versions/ws-reconnect-loop/qa/q1-r5-verdict.md` («빠른 재열림의 닫힘 훅 FAIL» · «정상 재열림의 뷰 로컬 상태» 항).
- plan: «StatusBarController · 팝오버 콘텐츠 수명» 절의 «닫힘 애니메이션 중 재열림» 줄 · AC-15 문언 · §검사 «Q-1 r5» 줄.
- 변경: `git -C /Users/gazitofu/Developer/PARAGON-MB diff beadb10..HEAD -- App Tests` · 발주 · 결과 `orders/T-07b-popover.md` · `orders/T-07b-popover.result.md`.
- 실행 증거 (이미 실행됨 · 재실행 금지 · 샌드박스 `xcodebuild` 불가): `qa/evidence/r6/apptests.log` (HEAD 전수) · `qa/evidence/r6/red-skip-hook.log` · `qa/evidence/r6/red-always-detach.log` (수탁 사본 `/private/tmp/paragon-t07b.Hgz3qIju/red-*` · `-only-testing:PARAGON-MBTests/PopoverContentHostTests`).

## 1. 검사 축
- r5 FAIL 축: didClose 마다 훅 정확히 1회 (보임 여부 무관) · 보이면 분리 생략 · 그 뒤 보이지 않는 didClose 에서 분리 · 재열림 시 기존 패널 재사용과 뷰 로컬 상태 유지가 plan 문언과 일치하는지 · 테스트 08–10 이 이를 실제로 단정하는지 · red 2종 실패가 예측과 맞는지.
- 영향 범위: 기본 `isPopoverShown` (nil → `popover.isShown`) 으로 운영 경로가 r5 PASS 판정과 같은지 (StatusBarController 호출 무변경) · 01–07 회귀 없음 · 클로저 캡처 · 격리 (순환 참조 · 메인 액터).
- AC-14 런타임 · AC-15 장중 `sample` · 네이티브 재열림 타이밍은 게이트 ② 몫 · «미검증» 에만 적는다.

## 2. 종료 조건
- 결과 파일 `/Users/gazitofu/Developer/PARAGON-MB/versions/ws-reconnect-loop/qa/q1-r6-verdict.md`: 첫 줄 `verdict: PASS` 또는 `verdict: FAIL` · «r5 FAIL 축 판정» (근거 파일:줄) · «영향 범위» · «새로 발견 (범위 밖이면 Follow-up 후보로만 · 판정에 넣지 않음)» · «미검증».
- 결과 파일은 실행기 종료 메시지 파일 (`q1-r6-verdict.last.md`) 과 다르다.
- 판정 중 입력이 바뀐 것을 발견하면 (git status) 멈추고 «입력 변경» 으로 기록한다.
