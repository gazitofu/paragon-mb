너가 수탁 QA (GPT-6.2-sol) 다. 하위 위임 · 서브에이전트 · collab 생성 0, 직접 판정한다.
역할 = 한정 수탁 (`~/.codex/AGENTS.md` «한정 수탁»). 판정만 한다. 제품 코드 · 테스트 · plan.md · CHANGELOG 수정 금지. 쓰기 허용 = 결과 파일 1개.

# Q-1 r3 재확인 — ws-reconnect-loop (r2 FAIL 축 F-02 · F-04 · F-05 · AC-08 과 그 영향 범위만 · 새 전수 리뷰 아님)

## 0. 입력 (읽기 전용 · 보호 입력)
- r2 판정문: `/Users/gazitofu/Developer/PARAGON-MB/versions/ws-reconnect-loop/qa/q1-r2-verdict.md` (F-02 · F-04 · F-05 · F-06/AC-08 행 · «새로 발견»).
- plan: `versions/ws-reconnect-loop/plan.md` §검사 · QA 의 «Q-1 r2» 줄 (처리 방침) · 보강된 AC-06d · 08 · 10 · 12 · 의도 절 · Follow-ups.
- r2 이후 변경: `git -C /Users/gazitofu/Developer/PARAGON-MB diff 4a02bce..HEAD` (r2 기준 4a02bce).
- 실행 증거 (이미 실행됨 · 같은 명령 재실행 금지 · 의심 축만 개별 테스트 1회 허용 · 샌드박스 형식 = `orders/T-05-tests.result.md` «실행 명령과 출력»): 수탁 `orders/T-05c-tests.result.md` (대조 red 출력 포함) · 메인 `qa/evidence/r3/` (swift-test.log = 전수 · swift-test-repeat.log · apptests.log).

## 1. 검사 축
- F-02: 진입 전 교체 순서가 테스트에서 실제로 강제되는지 (actor 확장 · 동기 호출) · 단정 (발급 · 송신 0, 교체 시 발급 +1 = 새 연결 몫) · red 대조가 발급 전 가드 제거에서 실패하는지.
- F-04: plan 의 계약 해석 (REST 실패와 겹치면 기존 배너 우선순위 인증 > 네트워크 > WS 끊김 · 같은 refresh 경로) 이 AC-10 문언과 코드 (`MarketStatusHeader.bannerKind` · `activeBanner`) 에 일치하는지 · 여정 테스트와 20행 표가 그 해석을 단정하는지. 이 해석 자체의 타당성은 판정 대상이 아니다 (메인 결정) · 문언 · 코드 · 테스트 불일치만 본다.
- F-05: sleep 주입 seam 으로 «sleep 정상 완료 뒤 복귀 전 취소» 가 재현되는지 · red 대조 (sleep 뒤 checkCancellation 제거) 에서 실패하는지 · 기본 sleeper 가 기존 `Task.sleep` 과 같은지.
- AC-08: `.gaveUp` 수신 시각 ≥ 마지막 연결 close 시각 단정이 조기 방출을 검출하는지 (수신 시각 기록 위치 · close 시각 기록 위치).
- 영향 범위: r2 이후 diff 가 닿는 경로 (ThrottleQueue 초기화 · `AlertBanner` 접근 수준 · 배너 선택 리팩터 · 테스트 지원 파일) 가 r2 PASS AC 를 깨지 않았는지 (증거 로그 통과 수 · 배너 PNG 2장).
- r2 «새로 발견» 2건은 plan 에 반영 (의도 절 · 클래스 요약 문언 정정 · Follow-up) 되었는지만 확인.

## 2. 종료 조건
- 결과 파일 `/Users/gazitofu/Developer/PARAGON-MB/versions/ws-reconnect-loop/qa/q1-r3-verdict.md`: 첫 줄 `verdict: PASS` 또는 `verdict: FAIL` · «r2 FAIL 축별 판정 표» (축 · 처리 · 판정 · 근거 파일:줄) · «영향 범위» · «새로 발견 (범위 밖이면 Follow-up 후보로만 · 판정에 넣지 않음)» · «미검증».
- 결과 파일은 실행기 종료 메시지 파일 (`q1-r3-verdict.last.md`) 과 다르다.
- 판정 중 입력이 바뀐 것을 발견하면 (git status) 멈추고 «입력 변경» 으로 기록한다.
