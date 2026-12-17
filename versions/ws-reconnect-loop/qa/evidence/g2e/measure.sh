#!/bin/bash
# 게이트 ② 재계측 (T-07 수정본 Release): 첫 WS 뒤 9분간 CPU(2s·시각)·흐름/팝오버/footprint(10s) + 끝에 닫힌 상태 10s sample
P=$1; S=$2; OUT=$S/g2e
mkdir -p $OUT; : > $OUT/flows.txt; : > $OUT/state.txt; : > $OUT/top.txt
until [ "$(date +%Y%m%d%H%M)" -ge 202612150900 ]; do kill -0 $P 2>/dev/null || { mkdir -p $OUT; echo "app gone before open" > $OUT/result.txt; exit 1; }; /bin/sleep 60; done
t0=$(date +%s)
while :; do
  nettop -n -m tcp -p $P -L 1 2>/dev/null | grep -q ":21000,.*Established" && break
  kill -0 $P 2>/dev/null || { echo "app gone" > $OUT/result.txt; exit 1; }
  [ $(( $(date +%s) - t0 )) -gt 23400 ] && { echo "timeout: no WS by 15:30" > $OUT/result.txt; exit 2; }
  /bin/sleep 3
done
echo "ws_first_seen $(date +%H:%M:%S)" > $OUT/result.txt
( top -l 271 -s 2 -pid $P -stats pid,cpu 2>/dev/null | perl -MPOSIX -ne 'BEGIN{$|=1} print strftime("%H:%M:%S ",localtime), $_ if /^'$P'\s/' > $OUT/top.txt ) &
TP=$!
for i in $(seq 0 53); do
  ts=$(date +%H:%M:%S)
  nettop -n -m tcp -p $P -L 1 2>/dev/null | grep "<->" | sed "s/^/$ts /" >> $OUT/flows.txt
  pop=$($S/winlist $P | grep -c "layer=25 onscreen=true")
  fp=$(footprint $P 2>/dev/null | awk '/phys_footprint:/{print $2,$3}')
  echo "$ts popover_open=$pop footprint=$fp" >> $OUT/state.txt
  /bin/sleep 10
done
wait $TP
pop_now=$($S/winlist $P | grep -c "layer=25 onscreen=true")
sample $P 10 -file $OUT/sample.txt >/dev/null 2>&1
echo "final_sample popover_open=$pop_now rowbody=$(grep -c 'WatchlistRowView.body' $OUT/sample.txt) hostlayout=$(grep -c 'NSHostingView.layout' $OUT/sample.txt)" >> $OUT/result.txt
echo "end $(date +%H:%M:%S)" >> $OUT/result.txt
