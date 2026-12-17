너가 수탁 QA (GPT-6.2-sol) 다. 하위 위임 · 서브에이전트 · collab 생성 0, 직접 판정한다.
역할 = 한정 수탁 (`~/.codex/AGENTS.md` «한정 수탁»). 판정만 한다. 제품 코드 · 테스트 · plan.md · CHANGELOG 수정 금지. 쓰기 허용 = 결과 파일 1개.

# Q-1 판정 — ws-reconnect-loop (여정 묶음 Q-1: 재연결 루프 · 실시간 재개 · 정지 배너)

## 0. 입력 (읽기 전용 · 보호 입력)
- plan: `/Users/gazitofu/Developer/PARAGON-MB/versions/ws-reconnect-loop/plan.md` (§결함 1–6 · §확정안 · §수용 기준 AC-01–13. AC-14 는 사용자 게이트 ② 몫 · 판정 대상 아님).
- 변경: `git -C /Users/gazitofu/Developer/PARAGON-MB diff main...HEAD` (브랜치 `fix/ws-reconnect-loop`).
- 실행 증거 (이미 실행됨 · 같은 명령 재실행 금지 · 의심되는 축만 개별 테스트 1회 허용 · 샌드박스 안 실행 형식 = T-05 결과 파일 «실행 명령과 출력» 의 `CLANG_MODULE_CACHE_PATH=… swift test --build-system native --scratch-path <임시> --manifest-cache local --disable-sandbox --filter <이름>` (Keychain · 실소켓 테스트는 샌드박스에서 실패하는 것이 정상)):
  - 수탁 T-05 결과: `versions/ws-reconnect-loop/orders/T-05-tests.result.md`
  - 메인 실행 로그 (샌드박스 밖 · 최종 코드 1147e76 기준 · 문서 커밋 1cb7818 은 코드 무변경): `versions/ws-reconnect-loop/qa/evidence/` (swift-test.log = 전수 95 · integration.log = AC-08 · swift-test-repeat.log = 시간 의존 묶음 3회 · apptests.log = AppTests 25)
  - 배너 스냅숏: `versions/ws-reconnect-loop/qa/ws-gaveup-banner.png` · `ws-reconnecting-banner.png`
- 결함 근거 샘플 (참고): `/private/tmp/PARAGON-MB_2026-12-07_103318_5Rt9.sample.txt`

## 1. 검사 축
A. AC-01–13 각각: 대응 테스트 이름 · 증거 줄 (로그 파일:줄) · PASS / FAIL / 미검증. 테스트가 AC 문언보다 약하면 (문턱 완화 · 단정 누락 · 시나리오 불일치) FAIL 로 본다.
B. 결함 1–6 이 새 코드에서 닫혔는지 코드 경로로 판정: `Sources/PMCore/Network/KISWebSocketClient.swift` 의 모든 await 지점마다 ① 취소 · 교체 뒤 대기 없이 재시도하는 경로 ② 활성 루프 · 열린 연결이 2개 이상 되는 경로 ③ 실패가 이어질 때 프레임 · 태스크가 누적되는 경로가 있는지. 있으면 재현 시나리오 (호출 순서) 를 적는다.
C. 회귀: 기존 PMCore 74 · AppTests 20 테스트 파일이 이번 diff 에서 수정되지 않았는지 (`git diff main...HEAD --stat -- Tests/`), 통과 수.
D. 형식 계약: 신규 주석 · 테스트 메시지 한국어만 (가나 `git -C … grep -nP '[\x{3040}-\x{30FF}]' -- Tests/PMCoreTests Tests/AppTests/WatchlistViewModelRealtimeTests.swift` 의 신규 파일 0) · 제품 코드 변경이 plan §확정안 범위 안인지.
E. 배너 스냅숏: 정지 = 문구 «실시간 연결 끊김» + «다시 시도» 버튼 · 경고 색 (재연결 중 스냅숏과 같은 색 계열) · 잘림 없음.

## 2. 종료 조건
- 결과 파일 `/Users/gazitofu/Developer/PARAGON-MB/versions/ws-reconnect-loop/qa/q1-verdict.md`: 첫 줄 `verdict: PASS` 또는 `verdict: FAIL` · 이어서 «AC 표» · «결함 경로 판정 (B)» · «회귀 (C)» · «형식 (D)» · «스냅숏 (E)» · «결함 목록» (심각도 · 파일:줄 · 재현) · «미검증».
- 결과 파일은 실행기 종료 메시지 파일 (`q1-verdict.last.md`) 과 다르다.
- 판정 중 plan.md 등 입력이 바뀐 것을 발견하면 (git status) 판정을 멈추고 «입력 변경» 으로 기록한다.
