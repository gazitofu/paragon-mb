#!/bin/bash
# g2i = 연타 (11:22:28–42) 뒤 닫힘 5분: top 2 s · 10 s 간격 pop(raw)/footprint/flows · 끝에 닫힘 확인 뒤 10 s sample
P=$1; O=$2; W=/private/tmp/claude-501/s/811489037231/scratchpad/winlist; mkdir -p $O
( top -l 151 -s 2 -pid $P -stats pid,cpu 2>/dev/null | perl -MPOSIX -ne 'BEGIN{$|=1} print strftime("%H:%M:%S ",localtime), $_ if /^'$P'\s/' > $O/top.txt ) &
TP=$!
for i in $(seq 0 29); do ts=$(date +%H:%M:%S)
  nettop -n -m tcp -p $P -L 1 2>/dev/null | grep "<->" | sed "s/^/$ts /" >> $O/flows.txt
  echo "$ts popover_open=$($W $P | grep -c 'layer=25 onscreen=1') raw=[$($W $P | grep layer=25)] footprint=$(footprint $P 2>/dev/null | awk '/phys_footprint:/{print $2,$3}')" >> $O/state.txt
  /bin/sleep 10; done
wait $TP
pb=$($W $P | grep -c 'layer=25 onscreen=1'); sample $P 10 -file $O/sample.txt >/dev/null 2>&1; pa=$($W $P | grep -c 'layer=25 onscreen=1')
{ echo "window $(head -1 $O/state.txt | cut -d' ' -f1) – $(tail -1 $O/state.txt | cut -d' ' -f1)"
  awk '{v=$3; s+=v; k++; if(v>m)m=v} END{printf "cpu_5m avg=%.2f max=%.1f n=%d\n", s/k, m, k}' $O/top.txt
  echo "popover_open_samples $(grep -c 'popover_open=1' $O/state.txt)/30"
  echo "max_est21000_per_sample $(grep ':21000,' $O/flows.txt | grep Established | awk '{print $1}' | sort | uniq -c | awk '{print $1}' | sort -n | tail -1) · samples_with_ws $(grep ':21000,' $O/flows.txt | grep Established | awk '{print $1}' | sort -u | wc -l | tr -d ' ')/30"
  echo "footprint_minmax $(awk '{for(i=1;i<=NF;i++) if($i ~ /^footprint=/){sub("footprint=","",$i); print $i}}' $O/state.txt | sort -n | sed -n '1p;$p' | tr '\n' ' ')"
  echo "sample pop_before=$pb pop_after=$pa rowbody=$(grep -c 'WatchlistRowView.body' $O/sample.txt) hostlayout=$(grep -c 'NSHostingView.layout' $O/sample.txt) header=$(grep -c 'MarketStatusHeader' $O/sample.txt)"; } > $O/result.txt
