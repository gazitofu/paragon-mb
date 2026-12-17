너가 수탁 QA (GPT-6.2-sol) 다. 하위 위임 · 서브에이전트 · collab 생성 0, 직접 판정한다.
역할 = 한정 수탁 (`~/.codex/AGENTS.md` «한정 수탁»). 판정만 한다. 제품 코드 · 테스트 · plan.md · CHANGELOG · 증거 파일 수정 금지. 쓰기 허용 = 결과 파일 1개.

# Q-1 r7 런타임 판정: ws-reconnect-loop 게이트 ② (AC-14 · AC-15 실측 부분만 · 코드 리뷰 아님)

## 0. 입력 (읽기 전용 · 보호 입력)
- plan: `versions/ws-reconnect-loop/plan.md` 의 AC-14 · AC-15 문언, «StatusBarController · 팝오버 콘텐츠 수명» 절, §검사의 «게이트 ②» 1차–4차 줄 (5차는 아래 증거로만 판정).
- 측정 대상: Release 빌드 247dda1 (`.build/xcdd-rel/.../PARAGON-MB.app`) · pid 57594 · 12-14 기동 뒤 계속 실행. 제품 코드는 247dda1 이후 변경 0 (`git diff 247dda1..HEAD --stat -- App Sources Tests` 로 확인).
- 증거 (메인이 실기기에서 수집 · 재실행 금지 · 샌드박스는 nettop · sample · log 를 못 돌림). 모두 `versions/ws-reconnect-loop/qa/evidence/` 아래:
  - `g2c/` 수정 전 기준 (Release c646242 · 12-14): `result.txt` · `top.txt` · `state.txt` · `flows.txt` · `sample-hits.txt`.
  - `g2e/` 12-15 (247dda1): 닫힘 8.8분 CPU · `sample.txt` · `measure.sh`.
  - `g2f/` 12-15 연타 대기 (미포착) · `g2g/` 12-16 (감지기 수정 뒤 · 미포착 · 실사용 세션 10).
  - `g2h/` 12-17: `result.txt` (A = 닫힘 직접 증거 · B = 연타 세션) · `closed-1/` · `s-*/` 세션 (flows · state · actions) · `http-status.txt` (HTTP 상태 · 12-14 누름 보정) · `measure.sh`.
  - `g2i/` 12-17 1차 연타 직후 닫힘 5분.
    - `sample.txt` 원본은 `/private/tmp/claude-501/s/811489037231/scratchpad/g2i/sample.txt` 이고, 저장소에는 `sample-hits.txt` 만 있다.
    - 이 sample 은 2차 연타 중 팝오버 열림 상태에서 찍혔다 → 열림 양성 대조로 쓴다.
  - `g2h/burst2-ws-lifecycle.txt`: unified log 기반 자료.
    - `:21000` 연결 수명 (start_connect · cancelled) 연속 기록.
    - 2차 연타 (약 85회) 통계와 직후 스냅숏.
- 측정 도구 사실:
  - `winlist` (CGWindowList) 는 화면에 있는 창을 `onscreen=1`, 없으면 `onscreen=false` 로 찍는다.
  - g2c · g2e · g2f 스크립트는 `onscreen=true` 를 세서 `popover_open` · `pop` 값이 항상 0 → 그 값은 무효.
  - g2g 이후 (g2h · g2i 포함) 는 `onscreen=1` 을 센다.
  - 팝오버 창 = `layer=25 w=346 h=386`.
  - 누름 수 추정 = `actions.txt` 의 sendAction 줄. 상태 항목 클릭 1회 = trackMouse 1 + sendAction 1. 새로고침 1회 ≈ 6줄 (`g2h/http-status.txt` 보정 근거).

## 1. 검사 축
1. AC-14 정상 소켓: `:21000` Established 가 표본마다 ≤ 1 (g2e · g2h closed-1 · g2i · 각 세션 state).
2. AC-14 연타:
   - g2h B 세션 (`g2h/s-112229/`) 이 새로고침 ≥ 10회 인지 actions.txt 로 독립 추정한다.
   - 세션 동안과 직후 (g2i) Established ≤ 1 인지 본다.
   - 1차 · 2차 연타 모두 옛 WS cancel 이 새 WS start 보다 앞서 1개로 수렴했는지 본다. 근거 = `burst2-ws-lifecycle.txt` 의 연속 로그 (표본 간격 사이 겹침 여부).
3. AC-14 CPU: «Release · 팝오버 닫힘» 5분 평균 < 5%. 닫힘 상태를 무효가 아닌 증거로 입증해야 한다.
   - 유효 증거 = g2h closed-1 · g2i 의 `onscreen=1` 계수와 raw 열.
   - g2e 는 보조로만 쓴다: 닫힌 시각의 직접 증거가 없고, plan 4차 이전 줄에 근거를 재구성해 두었다.
   - 열림 상태 CPU 는 참고치다.
4. AC-14 footprint: 증가 추세 없음 (순간 값과 추세를 구분).
5. AC-15 실측: 닫힌 상태 (sample 전후 감지기 0) 장중 10 s sample 에서 `WatchlistRowView.body` 0회.
   - 검출기 유효성 = 같은 검사로 수정 전 g2c 가 0보다 큰 값.
   - g2h closed-1 · g2i 의 `sample.txt` 를 직접 grep 한다.
6. 측정 타당성: 장중 (09:00–15:30 KST) 인지 · WS 수신 바이트가 증가 중 (시세 흐름) 이었는지 · 대상 pid · 빌드 일치.
7. 새 관측 분류: `g2h/http-status.txt` 의 연타 중 HTTP 500 17/272.
   - 기준 = plan Follow-ups «ThrottleQueue 재진입» 과 저장소 지침의 분류 기준. 필수 여정 실패 · 데이터 손실 · 명시된 계약 위반이면 이번 작업, 아니면 Follow-up.
   - 화면 영향은 `App/ViewModels/WatchlistViewModel.swift` `apply(_:)` 와 `Sources/PMCore/Service/QuoteService.swift` `loadInitial` · `handle` 을 읽어 판단한다.
   - AC-14 · AC-15 판정과는 분리해 적는다.

## 2. 종료 조건
- 결과 파일 `/Users/gazitofu/Developer/PARAGON-MB/versions/ws-reconnect-loop/qa/q1-r7-verdict.md`. 첫 줄은 `verdict: PASS` 또는 `verdict: FAIL` 이고, 본문에 아래 절을 둔다.
  - «AC-14» · «AC-15 실측»: 축별 판정과 근거 (파일:줄 또는 명령 + 출력).
  - «측정 타당성».
  - «새 관측 분류» (HTTP 500).
  - «미검증».
- 결과 파일은 실행기 종료 메시지 파일 (`q1-r7-verdict.last.md`) 과 다르다.
- 판정 중 입력이 바뀐 것을 발견하면 (git status) 멈추고 «입력 변경» 으로 기록한다.
