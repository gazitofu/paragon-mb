너가 수탁 QA (GPT-6.2-sol) 다. 하위 위임 · 서브에이전트 · collab 생성 0, 직접 판정한다.
역할 = 한정 수탁 (`~/.codex/AGENTS.md` «한정 수탁»). 판정만 한다. 제품 코드 · 테스트 · plan.md · CHANGELOG 수정 금지. 쓰기 허용 = 결과 파일 1개.

# Q-1 r4 재확인 — ws-reconnect-loop (r3 FAIL 축 AC-08 과 `onEmit` seam 영향 범위만 · 새 전수 리뷰 아님)

## 0. 입력 (읽기 전용 · 보호 입력)
- r3 판정문: `/Users/gazitofu/Developer/PARAGON-MB/versions/ws-reconnect-loop/qa/q1-r3-verdict.md` (AC-08 행 · 미검증).
- plan: `versions/ws-reconnect-loop/plan.md` AC-08 문언 · §검사 · QA 의 «Q-1 r3» 줄.
- r3 이후 변경: `git -C /Users/gazitofu/Developer/PARAGON-MB diff 1405f8c..HEAD` (r3 기준 1405f8c).
- 실행 증거 (이미 실행됨 · 같은 명령 재실행 금지 · 의심 축만 개별 테스트 1회 허용 · 샌드박스 형식 = `orders/T-05-tests.result.md` «실행 명령과 출력»): 수탁 `orders/T-05d-tests.result.md` (조기 방출 변형 red 포함) · 메인 `qa/evidence/r4/` (swift-test.log = 전수 · swift-test-repeat.log · apptests.log).

## 1. 검사 축
- AC-08: `onEmit` 이 `.gaveUp` 방출 순간 (yield 직전 · actor 위 동기) 에 불리는지 · 그 순간의 시각 ≥ 세 번째 연결 close 시각 · 연결 생성 수 == 상한 단정이 «방출 → close → 수신» 을 포함한 조기 방출을 검출하는지 · 가짜 연결 테스트의 red (마지막 시도 전 방출 변형) 가 실패하는지.
- seam 영향 범위: 모든 방출이 `publish` 단일 경로인지 (`emit.yield` 직접 호출 잔존 0) · 운영 init 경로에서 `onEmit` nil · 이벤트 순서 · 개수가 r3 와 같은지 (증거 로그 통과 수 · r3 PASS 축 회귀 없음).

## 2. 종료 조건
- 결과 파일 `/Users/gazitofu/Developer/PARAGON-MB/versions/ws-reconnect-loop/qa/q1-r4-verdict.md`: 첫 줄 `verdict: PASS` 또는 `verdict: FAIL` · «AC-08 판정» (처리 · 판정 · 근거 파일:줄) · «영향 범위» · «새로 발견 (범위 밖이면 Follow-up 후보로만 · 판정에 넣지 않음)» · «미검증».
- 결과 파일은 실행기 종료 메시지 파일 (`q1-r4-verdict.last.md`) 과 다르다.
- 판정 중 입력이 바뀐 것을 발견하면 (git status) 멈추고 «입력 변경» 으로 기록한다.
