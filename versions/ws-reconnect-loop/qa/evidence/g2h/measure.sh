#!/bin/bash
# g2h (2026-12-17 장중 · Release 247dda1) = 두 갈래
#  A. 닫힘 직접 증거 (사용자 조작 불필요): 고친 감지기 (layer=25 onscreen=1) 로 팝오버가 60 s+ 닫혀 있고 :21000 Established 일 때
#     5분 top (2 s) + 10 s 간격 pop/footprint/flows → 창 내내 pop=0 이면 10 s sample (전후 pop 확인). 중간에 열리면 폐기 후 재시도.
#  B. 새로고침 연타 포착 (g2g 와 같음): 새 :21000 포트 또는 팝오버 열림 → ~0.6 s 간격 세션 · sendAction ≥ 30 이면 burst 로 기록.
# A·B 모두 끝나면 exit 0 · 15:30 이면 exit 3 (끝난 것만 기록).
P=$1; OUT=$2
W=/private/tmp/claude-501/s/811489037231/scratchpad/winlist
mkdir -p $OUT; : > $OUT/sessions.txt; : > $OUT/result.txt
ports_of() { grep ":21000," | sed -E 's/.*:([0-9]+)<->.*/\1/' | sort -u; }
popc() { $W $P | grep -c "layer=25 onscreen=1"; }
until [ "$(date +%Y%m%d%H%M)" -ge 202612170905 ]; do kill -0 $P 2>/dev/null || { echo "app gone before open" >> $OUT/result.txt; exit 1; }; /bin/sleep 60; done
known=$(nettop -n -m tcp -p $P -L 1 2>/dev/null | ports_of)
closed_since=$(date +%s); A=0; B=0; att=0
while :; do
  [ $A -eq 1 ] && [ $B -eq 1 ] && { echo "end $(date +%H:%M:%S) A=done B=done" >> $OUT/result.txt; exit 0; }
  [ "$(date +%H%M)" -ge 1530 ] && { echo "timeout 15:30 A=$A B=$B" >> $OUT/result.txt; exit 3; }
  kill -0 $P 2>/dev/null || { echo "app gone" >> $OUT/result.txt; exit 1; }
  snap=$(nettop -n -m tcp -p $P -L 1 2>/dev/null)
  now=$(echo "$snap" | ports_of)
  new=$(comm -13 <(echo "$known") <(echo "$now"))
  popn=$(popc)
  if [ -n "$new" ] || [ "$popn" -ge 1 ]; then
    # ---- B: 세션 ----
    s0=$(date "+%Y-%m-%d %H:%M:%S"); n=$OUT/s-$(date +%H%M%S); mkdir -p $n
    last=$(date +%s); seen=$(printf "%s\n%s\n" "$known" "$now" | sort -u)
    while [ $(( $(date +%s) - last )) -lt 30 ]; do
      out=$(nettop -n -m tcp -p $P -L 1 2>/dev/null | grep "<->")
      echo "$out" >> $n/flows.txt
      pp=$(popc)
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
    if [ "$na" -ge 30 ] && [ $B -eq 0 ]; then B=1; echo "B burst_session $s0 – $s1 sendAction=$na ws_ports_seen=$nports max_est21000_during=$maxest pop_open_samples=$popseen dir=$n" >> $OUT/result.txt; fi
    known=$(nettop -n -m tcp -p $P -L 1 2>/dev/null | ports_of); closed_since=$(date +%s)
  elif [ $A -eq 0 ] && [ $(( $(date +%s) - closed_since )) -ge 60 ] && echo "$snap" | grep ":21000," | grep -q Established; then
    # ---- A: 닫힘 5분 + sample ----
    att=$((att+1)); c=$OUT/closed-$att; mkdir -p $c; ok=1
    ( top -l 151 -s 2 -pid $P -stats pid,cpu 2>/dev/null | perl -MPOSIX -ne 'BEGIN{$|=1} print strftime("%H:%M:%S ",localtime), $_ if /^'$P'\s/' > $c/top.txt ) &
    TP=$!
    for i in $(seq 0 29); do
      ts=$(date +%H:%M:%S); pp=$(popc)
      nettop -n -m tcp -p $P -L 1 2>/dev/null | grep "<->" | sed "s/^/$ts /" >> $c/flows.txt
      echo "$ts popover_open=$pp raw=[$($W $P | grep 'layer=25' | tr '\n' ' ')] footprint=$(footprint $P 2>/dev/null | awk '/phys_footprint:/{print $2,$3}')" >> $c/state.txt
      [ "$pp" -ge 1 ] && { ok=0; break; }
      /bin/sleep 10
    done
    if [ $ok -eq 0 ]; then kill $TP 2>/dev/null; pkill -P $TP 2>/dev/null; echo "A attempt $att aborted (팝오버 열림 $(date +%H:%M:%S))" >> $OUT/sessions.txt; closed_since=$(date +%s); continue; fi
    wait $TP
    pb=$(popc); sample $P 10 -file $c/sample.txt >/dev/null 2>&1; pa=$(popc)
    if [ "$pb" -ge 1 ] || [ "$pa" -ge 1 ]; then echo "A attempt $att sample 중 열림 → 폐기" >> $OUT/sessions.txt; closed_since=$(date +%s); continue; fi
    A=1
    {
      echo "A closed_window $(head -1 $c/state.txt | cut -d' ' -f1) – $(tail -1 $c/state.txt | cut -d' ' -f1) attempt=$att"
      awk '{v=$3; s+=v; k++; if(v>m)m=v} END{printf "A cpu_closed_5m avg=%.2f max=%.1f n=%d\n", s/k, m, k}' $c/top.txt
      echo "A popover_open_samples $(grep -c 'popover_open=1' $c/state.txt)/$(wc -l < $c/state.txt | tr -d ' ')"
      echo "A max_est21000_per_sample $(grep ':21000,' $c/flows.txt | grep Established | awk '{print $1}' | sort | uniq -c | awk '{print $1}' | sort -n | tail -1)"
      echo "A footprint_minmax $(awk '{for(i=1;i<=NF;i++) if($i ~ /^footprint=/){sub("footprint=","",$i); print $i}}' $c/state.txt | sort -n | sed -n '1p;$p' | tr '\n' ' ')"
      echo "A sample pop_before=$pb pop_after=$pa rowbody=$(grep -c 'WatchlistRowView.body' $c/sample.txt) hostlayout=$(grep -c 'NSHostingView.layout' $c/sample.txt) header=$(grep -c 'MarketStatusHeader' $c/sample.txt)"
    } >> $OUT/result.txt
    known=$(nettop -n -m tcp -p $P -L 1 2>/dev/null | ports_of)
  fi
  /bin/sleep 1
done
