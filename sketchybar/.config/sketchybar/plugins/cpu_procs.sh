#!/bin/bash
# Fill the cpu popup with the busiest processes, click a row to SIGTERM it.
#
# ps only reports a lifetime average CPU, which contradicts the live number on
# the bar, so take two snapshots and diff the process times ourselves.

PATH="/opt/homebrew/bin:/usr/bin:/bin:/usr/sbin:/sbin"
CONFIG_DIR="${CONFIG_DIR:-$HOME/.config/sketchybar}"
source "$CONFIG_DIR/colors.sh" 2>/dev/null

ROWS=${ROWS:-5}
INTERVAL=0.3

snapshot() {
  ps -Ao pid=,time=,rss=,comm= 2>/dev/null
}

snap1=$(snapshot)
sleep "$INTERVAL"
snap2=$(snapshot)

rows=$(awk -v iv="$INTERVAL" -v rows="$ROWS" '
  function secs(t,  a, n) { n = split(t, a, ":"); return (n >= 3 ? a[n-2] * 3600 : 0) + a[n-1] * 60 + a[n] }
  FNR == NR { t1[$1] = secs($2); next }
  {
    pid = $1
    if (pid == 0 || pid == 1) next
    if (!(pid in t1)) next
    d = secs($2) - t1[pid]
    if (d < 0) d = 0
    comm = $4
    for (i = 5; i <= NF; i++) comm = comm " " $i
    n = split(comm, parts, "/")
    comm = parts[n]
    if (comm ~ /^(sketchybar|helper|ps)$/) next
    mem = $3 / 1024
    memstr = (mem >= 1024) ? sprintf("%.1fG", mem / 1024) : sprintf("%.0fM", mem)
    if (length(comm) > 18) comm = substr(comm, 1, 17) "…"
    printf "%s\t%.0f\t%s\t%s\n", pid, d / iv * 100, memstr, comm
  }
' <(printf '%s\n' "$snap1") <(printf '%s\n' "$snap2") |
  sort -t$'\t' -k2,2 -gr | head -n "$ROWS")

if [ "$1" = "--print" ]; then
  printf '%s\n' "$rows"
  exit 0
fi

i=0
while IFS=$'\t' read -r pid cpu memstr comm; do
  [ -z "$pid" ] && continue
  color=$LABEL_COLOR
  if [ "$cpu" -ge 50 ]; then color=$RED
  elif [ "$cpu" -ge 20 ]; then color=$ORANGE
  fi
  sketchybar --set "cpu.proc.$i" drawing=on \
             label="$(printf '%-20s %3s%% %5s  ×' "$comm" "$cpu" "$memstr")" \
             label.color="$color" \
             click_script="kill -TERM $pid 2>/dev/null; sleep 0.3; $CONFIG_DIR/plugins/cpu_procs.sh"
  i=$((i + 1))
done <<<"$rows"

while [ "$i" -lt "$ROWS" ]; do
  sketchybar --set "cpu.proc.$i" drawing=off
  i=$((i + 1))
done
