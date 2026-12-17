verdict: PASS

게이트 ②의 AC-14와 AC-15 실측 판정이다. 시각은 KST이며 `evidence/` 경로는 이 파일 기준이다.

## AC-14

**정상 소켓 · PASS.** pid 57594의 nettop에서 원격 `:21000`이고 상태가 `Established`인 흐름을 표본별로 셌다. `TimeWait`와 REST `:9443`는 집계 대상에서 제외했다.

| 원본 | 표본 | Established 0 | Established 1 | 표본별 최대 |
| --- | ---: | ---: | ---: | ---: |
| `evidence/g2e/flows.txt:1–57` 및 `state.txt:1–54` | 54 | 0 | 54 | 1 |
| `evidence/g2h/closed-1/flows.txt:1–30` | 30 | 0 | 30 | 1 |
| `evidence/g2i/flows.txt:1–30` | 30 | 0 | 30 | 1 |
| `evidence/g2f/s-*/state.txt` 2세션 | 98 | 0 | 98 | 1 |
| `evidence/g2g/s-*/state.txt` 10세션 | 645 | 7 | 638 | 1 |
| `evidence/g2h/s-*/state.txt` 6세션 | 407 | 5 | 402 | 1 |

위 세션 표본은 `state.txt` 한 줄을 한 표본으로 사용했다. 같은 세션의 `flows.txt`에서 집계한 Established 줄 수가 해당 상태 표본의 Established 합과 18개 세션 모두 일치했다.

**연타 · PASS.** 1차 B 세션의 `grep -c 'sendAction:' evidence/g2h/s-112229/actions.txt`는 **166**, `grep -c 'trackMouse' …`는 **1**이다. 11:22:28.481의 상태 항목 클릭은 두 로그가 같은 시각에 찍혔다. 이 클릭의 sendAction 1줄을 빼면 11:22:29.524–11:22:42.512에 165줄이다. 12-14 보정의 약 6줄/회로 나누면 27.5, 즉 약 27회로 요구치 10회를 넘는다. 이 값은 물리 클릭 수의 추정치다. (`actions.txt:1–167`, `evidence/g2h/http-status.txt:15–24`)

- 1차 연타 중과 직후 B 세션의 80표본은 1개 79회, 0개 1회였다. 전환 전 60694는 11:22:48.173670에 Established, 11:22:48.772117에 TimeWait였다. 새 60740이 11:22:49.374028에 Established일 때 옛 포트는 TimeWait였다. 이어진 g2i에서 60740은 30/30표본에 1개였다. (`evidence/g2h/s-112229/state.txt:1–80` 및 `flows.txt:209–230`, `evidence/g2i/flows.txt:1–30`)
- 표본 사이의 순서는 unified log 연결 ID로 확인했다. 1차에서 C122 `cancelled` 11:22:48.545 → C147 첫 `start_connect` 11:22:49.156으로 **0.611초** 차이다. 2차에서 C147 `cancelled` 11:29:34.502 → C274 첫 `start_connect` 11:29:35.689로 **1.187초** 차이다. 같은 ID의 후속 start 줄은 같은 연결로 셌다. 두 교체 모두 기록된 연결 수명이 겹치지 않았고, 2차 약 85회 직후 11:29:52에도 Established 1개(60875)로 수렴했다. 2차 누름 수는 수집본의 sendAction 514줄에 같은 보정식을 적용한 추정치다. (`evidence/g2h/burst2-ws-lifecycle.txt:2–13`)

**닫힘 CPU · PASS.** g2h A의 09:34:18–09:39:17 및 g2i의 11:23:55–11:28:50 각각 30/30표본에서 `popover_open=0`이고, raw에 `layer=25 onscreen=false … w=346 h=386`가 있었다. 집계기는 열림을 `onscreen=1`로 세며 g2g에서 상태 항목 클릭이 있던 9개 세션 모두 `pop=1`을 검출했다. (`evidence/g2h/measure.sh:11,50–62`, `evidence/g2i/measure.sh:4–11`, 두 폴더의 `state.txt:1–30`, `evidence/g2g/s-*/state.txt`)

- g2h A의 5분 벽시계 창 09:34:19–09:39:19에서 pid 57594의 `top.txt` 3열 산술평균은 **0.34%**(46.6/138, 최대 3.6%)로 기준 **< 5%**를 충족한다. `top`의 명목 151표본 전체는 09:34:19–09:39:48에 걸쳤고 전체 평균은 **0.33%**(49.6/151, 최대 3.6%)였다. 이후 10초 sample도 전후 닫힘을 확인했다. (`evidence/g2h/closed-1/top.txt:1–151`, `evidence/g2h/result.txt:1–6`)
- 1차 연타 후 g2i의 닫힘 4분 55초는 **0.20%**(28.2/140, 최대 6.2%)였다. 직후 2차 팝오버 열림·연타 구간의 11표본은 **13.85%**(152.3/11, 최대 21.1%)였다. `g2i/result.txt:2`의 1.20%는 두 구간을 합친 값이다. (`evidence/g2i/top.txt:1–151`, `evidence/g2h/burst2-ws-lifecycle.txt:12–14`)
- g2e는 보조 증거다. plan의 저부하 구간 내 저장된 09:22:28–09:31:06의 평균은 0.34%(82.3/241, 최대 2.9%)였다. g2c의 수정 전 렌더링 비용은 첫 top 표본을 뺀 210표본에서 평균 8.78%, 최대 19.2%였다. g2c·g2e·g2f에서 `onscreen=true`를 센 닫힘 계수는 무효다. g2e는 클릭 간격과 09:35 raw를 근거로 닫힘을 재구성한 회차다. (`evidence/g2e/top.txt:31–271` 및 `measure.sh:19,25`, `evidence/g2c/top.txt:2–211`, `evidence/g2f/measure.sh:22`, `../plan.md:103–105`)

**Footprint · PASS.** 노출된 관측창에서 `phys_footprint`의 지속 증가 추세는 관찰되지 않았다. g2h A 30표본은 46–48 MB, 시작·끝 48→47 MB, 전·후반 중앙값 48→47 MB였다. g2i 30표본은 51–56 MB, 시작·끝 및 전·후반 중앙값 모두 51 MB였다. g2i 11:27:49의 56 MB는 이후 52→51 MB로 돌아왔고 2차 연타 직후는 52 MB였다. 보조 g2e의 163 MB도 다음 표본 47 MB, 이후 43 MB로 복귀했다. g2c 144 MB는 수정 전의 일시 피크였다. 서로 다른 시각의 관측창 간 기저값 차이는 남아 있다. (`evidence/g2h/closed-1/state.txt:1–30`, `evidence/g2i/state.txt:1–30`, `evidence/g2h/burst2-ws-lifecycle.txt:13`, `evidence/g2e/state.txt:7–54`, `evidence/g2c/state.txt:29–33`)

## AC-15 실측

**PASS.** 12-17 09:39:48 시작, pid 57594의 g2h A 원본은 1,297줄이고 call graph가 있다. 수집기의 `sample 10` 직전과 직후 감지기 값은 각각 0이다. 두 원본에 대해 `grep -Fc`로 심볼 문자열이 들어간 줄을 직접 셌다. (`evidence/g2h/measure.sh:60–62`, `evidence/g2h/result.txt:6`, `evidence/g2h/closed-1/sample.txt:1–24`)

| 입력 | 팝오버 | `WatchlistRowView.body` | `NSHostingView.layout` | `MarketStatusHeader` |
| --- | --- | ---: | ---: | ---: |
| `evidence/g2h/closed-1/sample.txt` 원본 | 전후 0 | **0** (grep exit 1) | 0 | 0 |
| `/private/tmp/claude-501/s/811489037231/scratchpad/g2i/sample.txt` 원본 | 전후 1 | **27** (exit 0) | 15 | 35 |

g2i는 11:29:13.951에 시작해 2차 연타 중에 찍힌 동일 빌드의 열림 양성 대조다. 수정 전 양성 대조는 `grep -E '^[0-9]+:' evidence/g2c/sample-hits.txt | grep -Fc 'WatchlistRowView.body'`로 재집계해 **14줄**을 확인했다. 로그 요약 머리글은 집계에서 제외했다. g2c의 닫힘 여부는 감지기 결함으로 판정 근거에서 제외한다. (`evidence/g2i/result.txt:6`, `evidence/g2i/sample-hits.txt:1–4`, `evidence/g2c/sample-hits.txt:1–3,17–30`, `../plan.md:104`)

## 측정 타당성

- **장중 · PASS.** 12-15 g2e는 09:21–09:31, 12-16 g2g 실사용 세션은 09:40–15:19, 12-17 g2h A와 두 연타 및 g2i는 09:34–11:30 사이였다. 두 10초 sample의 원본 헤더는 각각 09:39:48.236 +0900 및 11:29:13.951 +0900이다. 채택한 창과 12-14 g2c 기준은 지정 장중 09:00–15:30 KST 안에 있다. (`evidence/g2e/result.txt:1–3`, `evidence/g2g/sessions.txt:1–10`, `evidence/g2h/result.txt:1–8`, `evidence/g2h/burst2-ws-lifecycle.txt:1–14`, 각 sample 헤더 12행, `evidence/g2c/result.txt:1–5`)
- **시세 흐름 · PASS.** 동일 로컬 포트의 Established `bytes_in`을 비교했다. g2h A의 60413은 **212,841→818,765 B**(+605,924), g2i의 60740은 **106,610→383,970 B**(+277,360)로 각각 연속 29구간 모두 증가했다. 1차 B에서도 교체 전 60694는 392,530→412,539 B, 새 60740은 2,493→21,374 B였다. A의 10초 sample에도 WS 수신 후 `handleRaw` 및 `AsyncStream.Continuation.yield` 스택이 잡혔다. (`evidence/g2h/closed-1/flows.txt:1–30` 및 `sample.txt:131–135`, `evidence/g2i/flows.txt:1–30`, `evidence/g2h/s-112229/flows.txt:1,209,230,348`)
- **대상 pid·빌드 · PASS.** g2e, g2h A, g2i의 sample 헤더가 pid 57594와 기동 시각 12-14 15:24:17.182 +0900으로 일치한다. `dwarfdump --uuid .build/xcdd-rel/Build/Products/Release/PARAGON-MB.app/Contents/MacOS/PARAGON-MB`의 arm64 UUID **8D246D0A-5874-3950-956A-0A2E64341968**이 세 원본의 Binary Images와 일치한다. `git diff 247dda1..HEAD --stat -- App Sources Tests`는 출력 0줄, HEAD는 `026437a`다. (`evidence/g2e/sample.txt:2,13,262`, `evidence/g2h/closed-1/sample.txt:2,13,153`, g2i 원본 2·13·16896행)
- 착수 및 기록 직전 `git status --porcelain=v1 -uall` 출력 0줄, HEAD 동일. 저장소 밖 g2i 원본의 SHA-256도 재대조해 일치했다.

## 새 관측 분류

**Follow-up · ThrottleQueue 재진입 관련 관측.** 1차 연타 주변 11:22:20–11:23:30에 HTTP 500은 **17/272 (6.25%)**였다. 분모는 101 1건, 200 254건, 500 17건이며 101을 빼면 **17/271 (6.27%)**다. 500은 11:22:35–41에 몰렸고 초별 건수 합도 17이다. 2차 연타에서도 500 120건이 집계됐다. 응답 본문과 요청별 결과가 없어 EGW00201 및 정확한 원인은 미확인이다. (`evidence/g2h/http-status.txt:1–14`, `evidence/g2h/burst2-ws-lifecycle.txt:11–13`, `../plan.md:110–113`)

시세 조회 실패가 나면 `loadInitial`은 해당 종목의 `.loadFailed`를 내보내고 다음 종목을 계속 조회한다. VM의 `apply`는 기존 시세를 유지하며 `loadFailed=true`로 네트워크 배너를 노출할 수 있다. 장중 최신 `start`는 초기 조회가 끝나면 WS 경로로 진행한다. `handle`은 WS 연결과 시세를 별개 이벤트로 전달하고, `.connection(true)`는 스피너와 재연결 정지를 해제한다. 이후 REST 또는 WS `.quote`가 도착하면 해당 종목 시세를 갱신하고 `loadFailed`를 내린다. (`../../../Sources/PMCore/Service/QuoteService.swift:90–103,123–135,156–162`, `../../../App/ViewModels/WatchlistViewModel.swift:108–138`)

수집된 두 연타에서 WS가 1개로 복구됐고 1차 교체 뒤 수신 바이트도 증가했다. 제공 증거에서 필수 여정 실패, 데이터 손실, 게이트 계약 위반을 확인할 수 없으므로 기존 Follow-up으로 판정한다. 실제 네트워크 배너의 노출 및 지속 시간은 화면 자료가 없어 미검증이다. (`/Users/gazitofu/Vault/appdev/CLAUDE.md:25`, `../plan.md:77–78,113`)

## 미검증

- 12-17의 관측창 밖 장시간 footprint 기울기, 로그에 드러나지 않는 커널 상태의 연속 추적, 개별 시세가 화면에 반영된 시점은 미측정이다. 2차는 연결 수명 로그와 직후 스냅숏이 판정 근거다.
- HTTP 500의 응답 본문·요청별 귀속·실제 화면 영향, 물리 누름의 정확한 횟수는 미확인이다.
- AC-15 단위 계약과 닫힘 애니메이션 중 재열림의 네이티브 didClose 순서는 이번 런타임 판정 범위 밖이다. (`../plan.md:60,78,102,117`)
