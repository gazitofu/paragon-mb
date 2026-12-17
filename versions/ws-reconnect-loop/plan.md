---
unit: ws-reconnect-loop
branch: fix/ws-reconnect-loop
base: main d9bb407 (v0.1.0 + 앱 아이콘)
status: released  # planning → ready-to-build → building → built → released
decisions_resolved: true  # D-NN 0 (사용자 2026-12-07 «수정 진행 (A)» = 진단 보고의 수정안 승인)
released_at: 2026-12-17 (main d8ec8f2 · 태그 v0.1.1 · origin push · dist/PARAGON-v0.1.1.dmg · /Applications 교체 설치 · 로그인 항목 재등록 = 사용자 직접 · 공개 push 전 작성자 · 로그 실명 가림 재작성 → 이 문서의 해시는 재작성 전 값 · 대응표 sha-map.txt)
---

## 근거
- 증상 (사용자 보고 2026-12-07): /Applications 설치본 PID 893 (2026-11-16 11:21 기동) CPU 117% · footprint 16.4G (피크 26.7G) · 열린 소켓 0 · 스레드 생성·소멸 반복.
- 샘플 `/private/tmp/PARAGON-MB_2026-12-07_103318_5Rt9.sample.txt`: 재연결 체인 루트 41/41 = `closure #1 in KISWebSocketClient.startReceiver()` · `open()` ↔ `scheduleReconnect()` 수백 단 중첩 · 최상위 핫스팟 `-[__NSURLSessionLocal removeUnresumedTask:]` → `NSHashTable` 순회 (resume 전 취소된 URLSession 태스크 대량 생성·해제). 12-01 `cpu_resource.diag` 같은 꼴 (footprint 17.54G).
- 소스 = 아카이브 `gdrive:project-archive/paragon-mb` (sha256 d17eb8b0… 일치) 에서 2026-12-07 복원. 마지막 소스 커밋 06-05 13:03 · 설치본 빌드 06-05 14:43 (시각 근거로 같은 소스 추정 · 바이너리 대조 안 함).
- 기준선 (fix 브랜치 d9bb407 · 2026-12-07): `swift test` PMCore 74/0 · `xcodebuild test` AppTests 20/0.
- AsyncStream 실측 (scratchpad probe · Swift 6.4.2): 소비 Task 취소 → 스트림 영구 종료 (이후 `yield` = terminated · 새 소비자 0건). 동시 소비자 2 = 크래시 없음 · 원소 분배.

## 결함 (현행 실측)
1. `KISWebSocketClient.swift:123` `try? await Task.sleep` · 취소된 Task 에서 즉시 반환 → 대기 0. 같은 Task 의 approval REST 도 즉시 취소 실패 → 소켓 0 · 순수 CPU 회전. 수신 Task 를 취소하는 곳 = `disconnect()` :66. `KISRESTClient.swift:85` ThrottleQueue 같은 꼴.
2. :87 + :143 · 구독 전송 실패 시 `open()` catch 와 수신 루프가 각각 재연결 → 실패 1회에 체인 2개 (회차마다 배증).
3. :72–131 · `open` ↔ `scheduleReconnect` 상호 재귀 · 성공 전엔 반환 안 함 → async 프레임 누적 (메모리 선형 증가).
4. :49 `connect()` · `startReceiver()` 가 기존 소켓·수신 Task 를 닫지 않음 · 수신 루프가 매 반복 `self.task` 를 다시 읽어 남의 소켓을 읽음. `QuoteService.start` 가 새로고침·장 전환·NWPath 복구마다 재호출.
5. 재시도 상한 · 안정 연결 판정 없음.
6. `QuoteService.swift:83` `stop()` 이 이벤트 소비 Task (`wsTask`) 를 취소 → `ws.events` 영구 종료 → 첫 장 마감 (또는 마지막 종목 삭제) 뒤로는 앱 재시작 전까지 WS 이벤트 (시세 · 연결 상태) 가 UI 에 안 옴.

트리거 interleaving 은 샘플로 확정 불가 (취소된 수신 Task 가 `running == true` 로 살아남은 경로 · stop/start 겹침 추정). 확정안은 interleaving 에 의존하지 않는다.

## 의도
재연결은 연결 시도마다 루프 1개가 소유하고 (재귀 · 별도 수신 Task 없음), 취소되면 진행 중 I/O 가 끝나는 대로 재시도 · 연결 생성 없이 끝나며, 연속 실패 상한에서 멈춘다. 멈추면 UI 가 «실시간 연결 끊김 + 다시 시도» 를 보이고, 새로고침 · 네트워크 복구 · 장 시작 전환이 루프를 다시 띄운다. 장 마감 뒤에도 다음 실시간 시작에서 이벤트가 다시 흐른다.

## 확정안
### KISWebSocketClient (T-01)
- 전송 seam: `protocol KISWebSocketConnection: AnyObject, Sendable { send(_:) async throws · receive() async throws -> String · close() }` + `typealias KISWebSocketConnector = @Sendable () -> KISWebSocketConnection`. 실구현 `URLSessionKISWebSocketConnection(session:url:)` (생성 시 `resume`). 기존 `init(session:approvalKeyProvider:)` 호출 형태 유지 (선언은 기본 인자를 더한 `init(session:url:policy:approvalKeyProvider:)` · QuoteService 무변경 호출) + 테스트용 `init(connector:policy:random:approvalKeyProvider:)`.
- 정책 `KISReconnectPolicy` (값 타입): `standard` = base 2s · max 30s · jitter ±20% · 연속 실패 상한 8 · 안정 연결 60s. `delay(afterFailure n:random:)` = min(min(base·2^(n−1), max) · (1 + jitter·(2r−1)), max) · 상한 구간에서도 지터 유지 (24–30 s) · 지수 30 상한 (pow 폭주 방지). (T-05 결과 «구현 의심» AC-11 → 이 식으로 확정 · 2026-12-07)
- `connect(codes:)` = 기존 루프·소켓 정리 (generation +1 · cancel · close) 후 새 루프 1개. 호출 횟수와 무관하게 재시도 권한을 가진 (현재 세대) 루프 ≤ 1 · 취소된 옛 루프는 진행 중인 I/O 가 끝나면 상태 변경 · 재시도 · 연결 생성 없이 종료. 새로고침이 죽은 소켓을 강제로 갈아끼우는 현행 의미 유지.
- `disconnect()` = generation +1 · 루프 cancel · 소켓 close. 이벤트 방출 0.
- 루프: `while isCurrent(gen)` { 시도 1회 = approval 발급 → connector() → 구독 envelope 순차 송신 → 같은 Task 안에서 receive 반복 } → 끊기면 `isCurrent` 재확인 (아니면 상태 변경 없이 return) → 연결 상태 방출 (`.disconnected` 는 직전 방출이 false 가 아닐 때 1회) → 실패 계수 (구독 성공 + 가동 ≥ 안정 연결 → 1 로 리셋, 그 외 +1) → 상한이면 `.gaveUp` 방출 · 루프 nil · return → `try await Task.sleep` (catch = return).
- `isCurrent(gen)` = `gen == generation && !Task.isCancelled`. 모든 await 뒤 재확인. 루프는 자기 소켓 지역 참조만 닫고 `connection === conn` 일 때만 비운다.
- `Event` 에 `.gaveUp` 추가. `.connected` = H0STCNT0 rt_cd "0" (현행). PINGPONG echo · raw 파싱 · `setSubscriptions` (연결 있을 때만 · approval 1회 발급 · 추가 tr_type "1" · 제거 "2") 현행 유지 · 발급 전과 송신마다 세대 · 연결 재확인 (교체된 연결로 송신 0). 진단 계수 `attemptCount` (읽기 전용).

### KISRESTClient ThrottleQueue (T-02)
- `waitIfNeeded() async throws` · 진입 시 · sleep 뒤 취소 확인 · `try await Task.sleep` (테스트용 `sleep` 주입 seam) · 취소면 throw 하고 `lastCallAt` 갱신 안 함. 호출 3곳 `try await`. 테스트용으로 actor 를 internal 로.

### QuoteService (T-03)
- 이벤트 펌프 (`wsTask`) 는 서비스 수명 동안 1회만 생성 (`startEventPumpIfNeeded`) · `stop()` 은 `ws.disconnect()` 만 (펌프 취소 금지 · 근거 = AsyncStream 실측).
- `.gaveUp` → `QuoteUpdate.error(.realtimeGaveUp)` (ServiceError 새 case).
- `start()` 가 장 외면 `ws.disconnect()` (장 외 WS 0 보장).
- `runEpoch` (start · stop 마다 +1): REST 대기 뒤 옛 `start()` 는 WS 를 열지도 닫지도 않음. 테스트용 `now` 주입.
- 테스트용 internal init (`ws:` 주입) · `beginRealtime` internal.

### WatchlistViewModel · 배너 (T-04)
- `@Published private(set) var realtimeGaveUp`. `.error(.realtimeGaveUp)` → true · state 가 `.normal`/`.wsDisconnected`/`.loading` 이면 `.wsDisconnected` (authFailed · empty 유지). `.connection(true)` · `refresh()` → false.
- `MarketStatusHeader`: state `.wsDisconnected` + `realtimeGaveUp` → 새 Kind `.wsGaveUp` = 문구 «실시간 연결 끊김» + «다시 시도» 버튼 (→ `refresh()`) · 경고 색 (wsDisconnected 와 같음). 배지 현행.
- 화면 변경은 이 배너 1종 · 진단 보고의 수정안 («연결 끊김 + 다시 시도 배너») 승인으로 게이트 ① 갈음 · 게이트 ② 에서 실물 확인.

### StatusBarController · 팝오버 콘텐츠 수명 (T-07 · 게이트 ② 2차 결함)
- 근거: 팝오버가 닫혀 있어도 `NSHostingController(PanelRootView)` 가 붙어 있어 시세 틱마다 SwiftUI 갱신 · 레이아웃이 돈다 (Release sample: `WatchlistRowView.body` · `NSHostingView.layout()` · `MarketStatusHeader`). AC-14 CPU 계약 위반 → 이번 작업에서 끝낸다.
- 패널 SwiftUI 콘텐츠는 팝오버가 보이는 동안만 붙인다: 열기 직전 새 `NSHostingController(PanelRootView)` 부착 · `NSPopover.didCloseNotification` (그 팝오버 객체만) 에서 `contentViewController = nil`. 크기 320×360 유지. 수명 관리는 작은 `@MainActor` 타입 (`PopoverContentHost` · 콘텐츠 팩토리 주입) 으로 분리해 단위 검사.
- 화면 상태 정본은 VM (목록 · 상태 · 배너 · 종목 추가 V3) 이라 다시 열어도 그대로. 뷰 로컬 상태 (hover · 틱 하이라이트 · 스켈레톤 펄스 · 입력 포커스) 는 열 때 초기값.
- 닫힐 때 되돌리기 토스트 해제 (`dismissUndoToast()`): 자동 해제 타이머가 뷰 `.task` 라 분리 뒤엔 멈춤 → 다시 열 때 낡은 토스트가 뜨는 것을 막는다. 되돌리기 기회는 패널이 보이는 동안 (≤ 3 s) 으로 한정.
- 닫힘 애니메이션 중 재열림 (didClose 수신 시점에 팝오버가 다시 보임): 분리만 생략 (보이는 패널 · 뷰 로컬 상태 유지) · 닫힘 훅 (토스트 해제) 은 didClose 마다 정확히 1회 · 다음 닫힘에서 분리. «보이는가» 판정은 테스트용 주입 seam (기본 = `popover.isShown`). (Q-1 r5 FAIL 반영 · T-07b)

## 수용 기준
- [x] AC-01 연속 실패 (approval 실패 · 송신 실패 각각) 시 시도 수 = 상한에서 정지 · `.gaveUp` 1회 · 이후 대기 총합 3배 관측 동안 추가 시도 0 · 활성 루프 0.
- [x] AC-02 시도 1회당 connector 호출 ≤ 1 (approval 실패 시 0 · 시도별로 approval_i ≤ 생성_i < approval_{i+1} 교대) · 동시에 열린 (close 안 된) 연결 ≤ 1.
- [x] AC-03 시도 간 간격 ≥ 정책 대기 (지터 0 · 허용 오차 −10 ms · 시도 시작 = approval 호출 시각 기준).
- [x] AC-04 대기 중 (첫 실패 확인 뒤) `disconnect()` → 즉시 `connect()` 를 50회 반복해도 동시 연결 ≤ 1 · 회차마다 새 루프 첫 재시도 간격 ≥ 정책 대기 · 마지막 `connect()` 이후 시도 수 = 상한에서 정지 · 마지막 루프 시도 간격 AC-03 충족 (취소 경로 대기 0 회귀 방지).
- [x] AC-05 `disconnect()` 후 추가 시도 0 (`attemptCount` · approval 호출 · 연결 생성 모두 불변) · `.gaveUp` · `.disconnected` 방출 0.
- [x] AC-06 정상 경로: 구독 성공 응답 → `.connected` · 체결 raw (46필드 × N) → `.quote` N건 · PINGPONG 원문 echo · 구독 envelope 에 approval_key · tr_type "1" · tr_key · `setSubscriptions` 추가 "1" / 제거 "2" · 연결 없을 때 송신 0.
- [x] AC-07 안정 연결 (≥ 안정 연결 시간) 뒤 끊김은 실패 계수 리셋 (상한 넘는 총 시도에도 `.gaveUp` 없음) · 구독 성공 후 곧 끊기는 반복은 실패로 세어 상한에서 정지.
- [x] AC-08 실소켓: `URLSessionKISWebSocketConnection` 으로 닫힌 로컬 포트 (`ws://127.0.0.1:1`) 에 붙이면 AC-01 · AC-02 성립 (`.gaveUp` 시점과 관측창 끝의 시도 수 동일 · `.gaveUp` 방출 순간 (`onEmit` seam) 시각 ≥ 마지막 연결 close 시각 · 방출 순간 연결 생성 수 = 상한 = 조기 방출 없음).
- [x] AC-09 QuoteService: 실시간 시작 → `.connection(true)` 수신 → `stop()` → 다시 실시간 시작 → `.connection(true)` 다시 수신. `.gaveUp` → `.error(.realtimeGaveUp)`. 장중 `start()` 의 REST 대기 중 `stop()` → 연결 생성 0 · 장 외 `start()` 가 REST 대기 중일 때 더 새 장중 `start()` 가 연 연결을 옛 호출이 닫지 않음.
- [x] AC-10 VM: `.error(.realtimeGaveUp)` → state `.wsDisconnected` · `realtimeGaveUp` true · isRefreshing false · `.connection(true)` · `refresh()` 로 false. `refresh()` 직후 (`.loading`) 정지 → `.wsDisconnected`. REST 조회 실패 (`loadFailed`) 와 겹치면 기존 배너 우선순위 (인증 > 네트워크 > WS 끊김) 대로 «네트워크 연결을 확인해 주세요» + «다시 시도» (같은 refresh 경로 · 선택 함수 `MarketStatusHeader.bannerKind` 표 검사). 배너는 `MarketStatusHeader` ImageRenderer 스냅숏 2장 (재연결 중 · 정지) 으로 문구 «실시간 연결 끊김» + «다시 시도» 버튼 · 경고 색 확인 (`versions/ws-reconnect-loop/qa/`).
- [x] AC-11 정책 순수 함수: 지터 0 수열 n=1…9 = 2 · 4 · 8 · 16 · 30 · 30 · 30 · 30 · 30 · random 0/1 = ×0.8 / ×1.2 (상한 30) · n=1000 = 30 (유한).
- [x] AC-12 ThrottleQueue: 취소된 Task 에서 (진입 전 취소 · 대기 중 취소 · sleep 정상 완료 뒤 복귀 전 취소 각각) `waitIfNeeded` 가 CancellationError · 다음 정상 호출이 대기 없이 통과 (lastCallAt 미갱신).
- [x] AC-06d 교체 (`connect` · `disconnect`) 뒤에는 앞 연결의 구독 변경이 발급 · 송신 0 (변경 작업 진입 전 교체 · 발급 대기 중 교체 · 송신 사이 교체 각각).
- [x] AC-13 회귀: PMCore 74 · AppTests 20 전부 통과 · Debug 빌드 성공.
- [x] AC-14 실기기 (게이트 ② · 장중 · 사용자): 앱 실행 → 시세 수신 · ESTABLISHED WS 소켓 (ops.koreainvestment.com:21000) ≤ 1 · 새로고침 10회 연타 뒤 소켓 ≤ 1 · 5분 관측 CPU 평균 < 5% (Release 빌드 · 팝오버 닫힘 상태 · 열림 상태는 참고치로 기록) · footprint 증가 추세 없음.
- [x] AC-15 팝오버 콘텐츠 수명 (T-07): 단위 = 처음 콘텐츠 없음 · 부착 시 팩토리 1회 · 크기 320×360 · 자기 팝오버 didClose → 콘텐츠 nil + 닫힘 훅 1회 · 다른 팝오버 알림 무시 · 재부착 = 새 인스턴스 · 닫힘 훅이 VM 되돌리기 토스트 해제 · didClose 시점에 보이면 (재열림) 콘텐츠 유지 + 훅 1회 · 그 뒤 보이지 않는 didClose 에서 분리. 실측 (게이트 ②) = 닫힌 상태 장중 10 s `sample` 에서 `WatchlistRowView.body` 0회.

## 작업 분해
- T-01 KISWebSocketClient 재작성 (seam · 정책 · 단일 루프) · 메인 (동시성 판단 밀집 · 이 결함 부류 자체).
- T-02 ThrottleQueue 취소 전파 · 메인.
- T-03 QuoteService 펌프 1회 · stop · gaveUp 매핑 · 장 외 해제 · 메인.
- T-04 VM `realtimeGaveUp` · 배너 · 메인.
- T-05 테스트: PMCore `KISReconnectPolicyTests` · `KISWebSocketClientTests` (AC-01–07) · `KISWebSocketIntegrationTests` (AC-08) · `ThrottleQueueTests` (AC-12) · `QuoteServiceRealtimeTests` (AC-09) · AppTests `WatchlistViewModelRealtimeTests` (AC-10) · GPT-6.2-sol 위임 (발주문 `versions/ws-reconnect-loop/orders/`).
- T-06 문서: CHANGELOG Unreleased fix 2줄 · `docs/architecture.md:116` KISWebSocketClient 설명 · :164 Event 계약 (`.gaveUp`) · 메인.
- T-07 팝오버 닫힘 동안 패널 분리 (`PopoverContentHost` · StatusBarController 배선 · AppTests) · GPT-6.2-sol 위임 (`orders/T-07-popover.md`) · CHANGELOG fix 1줄은 메인.
- T-07b 재열림 중 didClose: 분리만 생략 · 훅은 항상 · `isShown` 주입 seam + AppTests · GPT-6.2-sol 위임 (`orders/T-07b-popover.md`).

## 검사 · QA
- Q-1 r1 (2026-12-07 · `qa/q1-verdict.md`): FAIL · F-01–07. 수정 = F-02 · F-03 · F-04 · F-05 (제품) + F-06 (T-05b 테스트 보강). F-01 = 계약 문언 정정 + Follow-up. F-07 = 변경 없음 (SECTION/MARK 영어 표제는 repo 기존 관례 `git show main:Sources/PMCore/Network/KISWebSocketClient.swift` · 생성자는 기본 인자로 기존 호출 호환). r2 범위 = F-01–07 과 영향 범위만.
- Q-1 r2 (2026-12-07 · `qa/q1-r2-verdict.md`): FAIL · F-01 · F-03 · F-07 PASS. F-04 = 기존 배너 우선순위 유지로 계약 해석 (AC-10 문언 보강 · `bannerKind` 분리 · `AlertBanner` internal). F-05 = `sleep` 주입 seam + 결정적 테스트. F-02 = 진입 전 교체 순서를 테스트 타깃 actor 확장으로 강제. F-06 (AC-08) = `.gaveUp` 수신 ≥ 마지막 close 단정. 의도 절 · 클래스 요약의 «즉시» 문언 정정. 테스트는 T-05c 위임. r3 범위 = r2 FAIL 축 (F-02 · F-04 · F-05 · AC-08) 과 영향 범위만.
- Q-1 r3 (2026-12-07 · `qa/q1-r3-verdict.md`): FAIL · F-02 · F-04 · F-05 · 영향 범위 PASS. AC-08 = 수신 시각으로는 «방출 → close → 수신» 순서를 못 거름 → 테스트 init 전용 `onEmit` 방출 관측 seam (모든 방출을 `publish` 단일 경로로) · 테스트는 T-05d 위임. r4 범위 = AC-08 과 seam 영향 범위만.
- Q-1 r4 (2026-12-07 · `qa/q1-r4-verdict.md`): **PASS** · AC-08 · seam 영향 범위. 최종 실행 증거 `qa/evidence/r4/` (PMCore 104/0 · 반복 3회 30/0 · AppTests 28/0). 남은 미검증 = AC-14 (게이트 ②).
- 태스크마다: `swift build` (T-01–03) · `swift test` 전수.
- 여정 묶음 Q-1 (자동 · 수탁 실행 + 메인 샌드박스 밖 층): `swift test` 전수 (AC-01–09 · 11–13) · AC-08 실소켓 · `xcodebuild test` AppTests (AC-10 · 13) 는 메인.
- QA 판정: GPT-6.2-sol (`gpt-6.2-sol`) · 입력 = 이 plan · `git diff main...` · 테스트 로그 · 결과 = `versions/ws-reconnect-loop/qa/q1-verdict.md`.
- 게이트 ② (사용자 · 장중): AC-14 · 메인이 pid 기준 `nettop -n -m tcp -p PID` · `ps` · `footprint` 수집.
- 게이트 ② 1차 (2026-12-08 · Debug 빌드 pid 26726 · 09:35–15:45): 루프 재발 없음 (CPU 팝오버 직후 20% → 0% · footprint 146MB → 40MB 안정). 사용자 «시세 정상 · 배너 없음». 그러나 nettop에 `:21000` 흐름이 한 번도 안 잡힘 (09:54 REST 9443 흐름만 · 이후 무활동) → 실시간 연결 미확인, AC-14 보류. `lsof`·`netstat`은 이 앱의 소켓을 못 봄 (REST 흐름 존재 중 0 표시) · 측정은 nettop으로 한다. 원 진단의 «소켓 0»도 같은 착시일 수 있음.
- 게이트 ② 2차 (2026-12-14 · 장중): Debug pid 26726 (6일 연속) = `:21000` Established 1 · 수신 증가 · footprint 57–62MB · 14:40:53–56 새로고침 연타 (로그 sendAction) 뒤 옛 연결 cancel → 새 연결 1 (C483 → C491) · 동시 Established ≤ 1. CPU 5분 6.33% · 1분 7.87% (팝오버 닫힘 확인 = CGWindowList onscreen false). Release (c646242 · pid 38010 · 14:50:38–14:58) = 팝오버 닫힘 7분 CPU **8.78%** (max 19.2%) · `:21000` 1개 유지 · footprint 39–44MB (14:55 순간 144MB 1회 · 추세 없음). 원인 = 닫힌 팝오버의 SwiftUI 갱신 (sample) → AC-14 FAIL (CPU) · T-07 · AC-15. 새로고침 10회 연타는 Release 에서 미수행 (재계측 때 포함). 연타 중 REST 32건이 3갈래 동시 발사 = ThrottleQueue 재진입 Follow-up 실관측.
- Q-1 r5 (2026-12-14 · `qa/q1-r5-verdict.md`): FAIL · AC-15 단위 7건 · red 2종 · 배선 · 정상 닫힘 · 영향 여정 PASS. FAIL = 메인 리뷰 수정 (`isShown` 가드) 이 재열림 중 didClose 에서 닫힘 훅 (토스트 해제) 까지 건너뜀 → T-07b. 재열림 시 기존 패널 재사용 (로컬 상태 유지) 은 확정안에 명시. r6 범위 = 이 분기와 영향 범위만.
- Q-1 r6 (2026-12-14 · `qa/q1-r6-verdict.md`): **PASS** · r5 FAIL 축 · 영향 범위. 실행 증거 `qa/evidence/r6/` (AppTests 38/0 · red 2종 08–10 실패). PMCore 변경 0 (r4 증거 유효). 남은 미검증 = AC-14 런타임 · AC-15 장중 `sample` (게이트 ②).
- 게이트 ② 3차 (2026-12-15 · Release 247dda1 · pid 57594 · 증거 `qa/evidence/g2e/` · 수정 전 기준 `qa/evidence/g2c/`): 09:21:02 맥 깨어남 → 09:21:17 네트워크 복구 → 09:21:24 `:21000` 자동 재수립 (클릭 없음 · NWPath 복구 경로 실관측). 09:22:05 아이콘 클릭 · 09:22:08 새로고침 약 1회 (sendAction 9줄 · 12-14 보정 1회 ≈ 6줄) → WS 52358 → 52362 교체 · 팝오버는 09:22:14 전 닫힘. 닫힘 8.8분 (09:22:28–09:31:17) CPU 평균 **0.34%** (max 2.9% · n=241 · 수정 전 8.78%) · `:21000` Established 54/54 샘플 정확히 1 · footprint 42–43MB (09:22:24 순간 163MB 1회 · 10 s 뒤 47MB · 수정 전에도 같은 꼴 144MB). 열림 참고치 = 09:22:05–26 CPU 3.2–18.3% (열기 + 새로고침 REST). 닫힌 상태 10 s sample `WatchlistRowView.body` 0 · `NSHostingView.layout` 0 (수정 전 같은 검사 14 · 13 → 검출기 유효). 새로고침 10회 연타는 미수행 (약 1회) → AC-14 해당 항목만 미검증 · 보강 계측 g2f (새 WS 포트 등장 시 0.6 s 간격 nettop · sendAction ≥ 30 세션 뒤 닫힘 5분 · sample).
- 게이트 ② 3차 보강 (2026-12-15 · `qa/evidence/g2f/`): 연타 세션 미포착 (15:30 종료). 09:51 세션 = 새로고침 약 2–3회 · WS 52362 → 52480 교체 · 동시 Established 최대 1 (48 샘플) · 13:53 세션 = 약 1회 · 최대 1 (50 샘플). **감지기 결함**: `winlist` 는 화면에 있는 창을 `onscreen=1` 로 찍는데 계측 스크립트는 `onscreen=true` 를 셌다 → g2c · g2e · g2f 의 `popover_open` · `pop` 계수는 항상 0 (무효). 원시 출력 `onscreen=false` 를 직접 본 수동 확인만 유효. g2e 닫힘 근거 재구성 = 09:22:05 이후 09:51:03 까지 상태 항목 클릭 0건 (로그 `trackMouse`) · 09:35 원시 출력 `layer=25 onscreen=false` (닫힘) · CPU 가 09:22:28 부터 유휴 (콘텐츠 부착 상태 비용 8.78% 와 대비). 닫힌 시각 직접 증거는 없음 → 4차에서 고친 감지기로 직접 확인. g2c 의 «닫힘» 도 같은 감지기 근거라 무효이나 수정 전 코드는 열림 · 닫힘과 무관하게 콘텐츠가 붙어 있어 8.78% = 부착 상태 비용으로는 유효.
- 게이트 ② 4차 (2026-12-16 · `qa/evidence/g2g/` · 고친 감지기): 연타 세션 미포착 (15:30 종료). 실사용 세션 10개 (아이콘 클릭 9 · 새로고침 0–약 4회/세션 · 10:21 세션 sendAction 25 = 약 4회) 전부 `:21000` 동시 Established 최대 1. 감지기 유효 확인 = 클릭 있는 9 세션 모두 `pop=1` 표본 (열림 8–24 s) · 닫힌 뒤 `pop=0`. 닫힘 5분 CPU · sample 은 연타 세션 뒤에만 돌게 짜여 있어 미측정 → 5차 g2h 에서 사용자 조작 없이 측정.
- 게이트 ② 5차 (2026-12-17 · `qa/evidence/g2h/` · `g2i/`): 닫힘 직접 증거 = 09:34–09:39 감지기 30/30 닫힘 · CPU 0.34% (max 3.6%) · `:21000` 1 · footprint 46–48MB · sample 전후 닫힘 · `WatchlistRowView.body` 0. 연타 = 1차 11:22:29–42 약 27회 · 2차 11:28:54–11:29:27 약 85회 · 두 번 모두 옛 WS cancel → 0.6 · 1.2 s 뒤 새 WS start (unified log 연속 · 겹침 0) · 표본 최대 1. 1차 뒤 닫힘 5분 CPU 0.20%. 2차 중 열림 sample = `WatchlistRowView.body` 27 (열림 양성 대조). 연타 중 HTTP 500 = 1차 17/272 · 2차 120/852 (실사용 ≤ 약 4회 세션에서는 0) → Follow-up.
- Q-1 r7 (2026-12-17 · `qa/q1-r7-verdict.md` · 발주 `orders/Q-1-r7-runtime.md`): **PASS** · AC-14 (정상 소켓 · 연타 · 닫힘 CPU · footprint) · AC-15 실측 · 측정 타당성 (장중 · 시세 흐름 · pid · 바이너리 UUID). HTTP 500 = 기존 Follow-up 분류. 미검증 = 500 응답 본문 (EGW00201 여부) · 배너 실제 노출 시간 · 관측창 밖 장시간 footprint.

## /release (GO 별도 · 옛 이름 /ship)
- main 머지 · CHANGELOG `[0.1.1]` · 태그 `v0.1.1` · `tools/make-dmg.sh` · /Applications 교체 설치 · 로그인 항목 유지 여부 확인. GO = 사용자 2026-12-07 «2번 (게이트 ②) 통과 뒤 진행» (원격 push 는 이 GO 범위 밖 · 별도 확인).

## Follow-ups
- Q-1 r2: REST 대기 중이던 옛 `start()` 의 초기 시세 · 오류 방출은 epoch 검사보다 앞섬 (WS 열기 · 닫기와 무관 · 옛 `.authFailed` 1회가 새 화면에 닿을 수 있음).
- Q-1 F-01: 취소에 응답하지 않는 approval 발급기 (현행 URLSession 은 응답함) 가 끼면 옛 루프 Task 가 그 I/O 시간만큼 남음 · 재시도 · 연결은 만들지 않음. 필요 시 `connect()` 가 옛 루프 종료를 기다리는 방식 검토.
- ThrottleQueue 재진입: 대기 중 다른 호출이 같은 lastCallAt 을 보고 함께 통과할 수 있음 (현행 · 범위 밖 · EGW00201 관측 시 직렬화). 2026-12-14 실관측: 새로고침 연타 시 `start()` 3개가 겹쳐 0.6 s 마다 3건 동시 발사 (초당 5건 · KIS 실전 한도 아래). 2026-12-17 실관측: 연타 약 27회 → HTTP 500 17/272 · 약 85회 → 120/852 (REST 동시 최대 6) · 본문 미확인 (EGW00201 추정) · 화면 영향 = 실패마다 네트워크 배너가 켜지고 다음 시세 (장중 WS 틱 포함) 에 꺼짐 · 장 외 연타는 마지막 이벤트가 실패면 배너가 남을 수 있음. 다음 유닛 후보 = REST 직렬화 (진행 중 `start()` 의 REST 취소 또는 큐 단일 소비자).
- KIS 앱키 상태 확인 (루프가 approval 발급 요청을 실제로 얼마나 보냈는지 불명).
- 로그인 항목: 2026-12-07 사용자 지시로 제거 (옛 v0.1.0 재기동 방지). 앱은 메뉴 토글 때만 SMAppService 등록 (자동 재등록 없음) · /ship 설치 뒤 재등록은 사용자 판단.
- 장 마감 시 wsDisconnected 배너가 다음 날까지 남는 현행 동작 (범위 밖).
- 재열림 분기 네이티브 관측: 닫힘 애니메이션 중 재열림 시 AppKit didClose 순서 · `isShown` 을 실기기로 본 적 없음 (단위 08–10 은 주입 증거). 실측하려면 종목 삭제가 필요해 게이트 ② 에서 제외 · 영향 = 토스트 표시 시점뿐.
