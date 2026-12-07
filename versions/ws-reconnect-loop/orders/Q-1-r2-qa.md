너가 수탁 QA (GPT-6.2-sol) 다. 하위 위임 · 서브에이전트 · collab 생성 0, 직접 판정한다.
역할 = 한정 수탁 (`~/.codex/AGENTS.md` «한정 수탁»). 판정만 한다. 제품 코드 · 테스트 · plan.md · CHANGELOG 수정 금지. 쓰기 허용 = 결과 파일 1개.

# Q-1 r2 재확인 — ws-reconnect-loop (r1 결함 F-01–F-07 과 그 영향 범위만 · 새 전수 리뷰 아님)

## 0. 입력 (읽기 전용 · 보호 입력)
- r1 판정문: `/Users/gazitofu/Developer/PARAGON-MB/versions/ws-reconnect-loop/qa/q1-verdict.md` (F-01–F-07 · 재현 순서).
- plan: `versions/ws-reconnect-loop/plan.md` §검사 · QA 의 «Q-1 r1» 줄 (처리 방침: F-02–05 제품 수정 · F-06 테스트 보강 · F-01 계약 문언 정정 + Follow-up · F-07 변경 없음과 사유) · 보강된 AC-02 · 03 · 04 · 05 · 06d · 08 · 09 · 10 · 12.
- r1 이후 변경: `git -C /Users/gazitofu/Developer/PARAGON-MB diff 457239b..HEAD` (r1 기준 457239b).
- 실행 증거 (이미 실행됨 · 같은 명령 재실행 금지 · 의심 축만 개별 테스트 1회 허용 · 샌드박스 형식 = `orders/T-05-tests.result.md` «실행 명령과 출력»): 수탁 `orders/T-05b-tests.result.md` · 메인 `qa/evidence/r2/` (swift-test.log = 전수 · swift-test-repeat.log · apptests.log).

## 1. 검사 축 (r1 결함별)
- F-02 · F-03 · F-04 · F-05: 수정 코드가 r1 재현 순서를 닫는지 (코드 경로) + 대응 테스트가 그 순서를 실제로 재현 · 단정하는지 + 증거 줄.
- F-06: AC-02 · 03 · 04 · 05 · 08 보강 단정이 r1 이 지적한 관측 누락을 메우는지.
- F-01: 정정된 계약 문언 (§확정안 «재시도 권한을 가진 (현재 세대) 루프 ≤ 1 · 취소된 옛 루프는 진행 중 I/O 가 끝나면 상태 변경 · 재시도 · 연결 생성 없이 종료») 을 코드가 만족하는지. 만족하면 Follow-up 처리 수용 여부.
- F-07: plan 의 «변경 없음» 사유 (repo 기존 관례 · `git show main:Sources/PMCore/Network/KISWebSocketClient.swift` 의 SECTION/MARK 영어 표제 · 생성자 기본 인자 호환) 가 사실인지.
- 영향 범위: 이번 수정이 r1 에서 PASS 였던 AC (01 · 06 · 07 · 09 · 11 · 12 · 13) 를 깨지 않았는지 (증거 로그 통과 수 · 수정 diff 가 닿는 경로만).

## 2. 종료 조건
- 결과 파일 `/Users/gazitofu/Developer/PARAGON-MB/versions/ws-reconnect-loop/qa/q1-r2-verdict.md`: 첫 줄 `verdict: PASS` 또는 `verdict: FAIL` · «r1 결함별 판정 표» (F-ID · 처리 · 판정 · 근거 파일:줄) · «영향 범위» · «새로 발견 (r1 범위 밖이면 Follow-up 후보로만 · 판정에 넣지 않음)» · «미검증».
- 결과 파일은 실행기 종료 메시지 파일 (`q1-r2-verdict.last.md`) 과 다르다.
- 판정 중 입력이 바뀐 것을 발견하면 (git status) 멈추고 «입력 변경» 으로 기록한다.
