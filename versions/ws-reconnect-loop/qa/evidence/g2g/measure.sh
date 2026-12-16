#!/bin/bash
# g2g (2026-12-16) = g2f + 팝오버 감지 수정 (원시 출력은 onscreen=1 · 이전 grep 'onscreen=true' 는 항상 0) · 팝오버 열림도 세션 트리거 · 닫힌 뒤에만 sample
# 게이트 ② 보강: 새로고침 연타 (AC-14 «10회 연타 뒤 소켓 ≤ 1») 자동 포착 · Release 247dda1
# 트리거 = 새 :21000 로컬 포트 등장 (새로고침 · 재시작마다 WS 교체). 세션 = 새 포트가 30 s 끊길 때까지 ~0.6 s 간격 nettop.
# 세션 sendAction ≥ 30 (12-14 보정: 1회 ≈ 6줄 → ≈ 5회+) 이면 닫힘 5분 관측 (top 2 s · flows/footprint/popover 10 s) + 10 s sample 뒤 종료.
# 그보다 짧은 세션 (NWPath 복구 · 단발 새로고침) 은 sessions.txt 에 남기고 계속 대기. 15:30 에 종료.
P=$1; OUT=$2
W=/private/tmp/claude-501/s/811489037231/scratchpad/winlist
mkdir -p $OUT; : > $OUT/sessions.txt; : > $OUT/result.txt
ports_of() { grep ":21000," | sed -E 's/.*:([0-9]+)<->.*/\1/' | sort -u; }
until [ "$(date +%Y%m%d%H%M)" -ge 202612160900 ]; do kill -0 $P 2>/dev/null || { echo "app gone before open" >> $OUT/result.txt; exit 1; }; /bin/sleep 60; done
known=$(nettop -n -m tcp -p $P -L 1 2>/dev/null | ports_of)
while :; do
  [ "$(date +%H%M)" -ge 1530 ] && { echo "timeout 15:30 (연타 세션 미포착)" >> $OUT/result.txt; exit 3; }
  kill -0 $P 2>/dev/null || { echo "app gone" >> $OUT/result.txt; exit 1; }
  now=$(nettop -n -m tcp -p $P -L 1 2>/dev/null | ports_of)
  new=$(comm -13 <(echo "$known") <(echo "$now"))
  popn=$($W $P | grep -c "layer=25 onscreen=1")
  if [ -n "$new" ] || [ "$popn" -ge 1 ]; then
    s0=$(date "+%Y-%m-%d %H:%M:%S"); n=$OUT/s-$(date +%H%M%S); mkdir -p $n
    last=$(date +%s); seen=$(printf "%s\n%s\n" "$known" "$now" | sort -u)
    while [ $(( $(date +%s) - last )) -lt 30 ]; do
      out=$(nettop -n -m tcp -p $P -L 1 2>/dev/null | grep "<->")
      echo "$out" >> $n/flows.txt
      pp=$($W $P | grep -c 'layer=25 onscreen=1')
      echo "$(date +%H:%M:%S) pop=$pp est21000=$(echo "$out" | grep ':21000,' | grep -c Established)" >> $n/state.txt
      cur=$(echo "$out" | ports_of)
      if [ -n "$(comm -13 <(echo "$seen") <(echo "$cur"))" ]; then last=$(date +%s); seen=$(printf "%s\n%s\n" "$seen" "$cur" | sort -u); fi
      [ "$pp" -ge 1 ] && last=$(date +%s)
      /bin/sleep 0.5
    done
    s1=$(date "+%Y-%m-%d %H:%M:%S")
    sb=$(date -v-15S -j -f "%Y-%m-%d %H:%M:%S" "$s0" "+%Y-%m-%d %H:%M:%S")
    /usr/bin/log show --start "$sb" --end "$s1" --predicate "processID == $P" --style compact 2>/dev/null | grep -E "sendAction|trackMouse" > $n/actions.txt
    na=$(grep -c "sendAction" $n/actions.txt)
    maxest=$(awk '{split($3,a,"="); print a[2]}' $n/state.txt | sort -n | tail -1)
    nports=$(cat $n/flows.txt | ports_of | wc -l | tr -d ' ')
    popseen=$(grep -c "pop=1" $n/state.txt)
    echo "session $s0 – $s1 sendAction=$na ws_ports_seen=$nports max_est21000=$maxest pop_open_samples=$popseen dir=$n" >> $OUT/sessions.txt
    known=$(nettop -n -m tcp -p $P -L 1 2>/dev/null | ports_of)
    if [ "$na" -ge 30 ]; then
      ( top -l 151 -s 2 -pid $P -stats pid,cpu 2>/dev/null | perl -MPOSIX -ne 'BEGIN{$|=1} print strftime("%H:%M:%S ",localtime), $_ if /^'$P'\s/' > $n/top.txt ) &
      TP=$!
      for i in $(seq 0 29); do
        ts=$(date +%H:%M:%S)
        nettop -n -m tcp -p $P -L 1 2>/dev/null | grep "<->" | sed "s/^/$ts /" >> $n/flows-after.txt
        echo "$ts popover_open=$($W $P | grep -c 'layer=25 onscreen=1') footprint=$(footprint $P 2>/dev/null | awk '/phys_footprint:/{print $2,$3}')" >> $n/state-after.txt
        /bin/sleep 10
      done
      wait $TP
      k=0; while [ "$($W $P | grep -c 'layer=25 onscreen=1')" -ge 1 ] && [ $k -lt 120 ]; do /bin/sleep 5; k=$((k+1)); done
      pop_now=$($W $P | grep -c "layer=25 onscreen=1")
      sample $P 10 -file $n/sample.txt >/dev/null 2>&1
      {
        echo "burst_session $s0 – $s1 sendAction=$na ws_ports_seen=$nports max_est21000_during=$maxest pop_open_samples=$popseen dir=$n"
        awk '{c=$3; s+=c; k++; if(c>m)m=c} END{printf "cpu_after_5m avg=%.2f max=%.1f n=%d\n", s/k, m, k}' $n/top.txt
        echo "max_est21000_after_per_sample $(grep ':21000,' $n/flows-after.txt | grep Established | awk '{print $1}' | sort | uniq -c | awk '{print $1}' | sort -n | tail -1)"
        echo "popover_open_after $(grep -c 'popover_open=1' $n/state-after.txt)/30"
        echo "footprint_after_minmax $(awk '{sub("footprint=","",$3); print $3}' $n/state-after.txt | sort -n | sed -n '1p;$p' | tr '\n' ' ')"
        echo "final_sample popover_open=$pop_now rowbody=$(grep -c 'WatchlistRowView.body' $n/sample.txt) hostlayout=$(grep -c 'NSHostingView.layout' $n/sample.txt)"
        echo "end $(date +%H:%M:%S)"
      } >> $OUT/result.txt
      exit 0
    fi
  fi
  /bin/sleep 1
done
