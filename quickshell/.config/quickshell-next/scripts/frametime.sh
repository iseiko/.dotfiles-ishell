#!/usr/bin/env bash
# Opens, morphs and closes panels in a loop and reports frame pacing plus the CPU split between
# the shell and Hyprland. This is the input for the "own compositor?" decision in BASELINE.md.
#
#   bash scripts/frametime.sh [rounds]

set -u
here="$(dirname "$(dirname "$(readlink -f "$0")")")"
rounds="${1:-10}"
ipc() { qs -p "$here" ipc call "$@"; }

if ! ipc perf stats >/dev/null 2>&1; then
  echo "frametime: quickshell-next is not running from $here" >&2
  exit 1
fi

pid="$(qs -p "$here" list -j 2>/dev/null | grep -m1 '"pid"' | grep -o '[0-9]*')"
hypr="$(pgrep -n -x Hyprland || true)"
hz="$(getconf CLK_TCK)"
refresh="$(hyprctl monitors -j 2>/dev/null | awk -F'[:,]' '/"refreshRate"/ { printf "%d", $2 + 0.5; exit }')"
refresh="${refresh:-60}"

ticks() { [ -n "$1" ] && awk '{ print $14 + $15 }' "/proc/$1/stat" 2>/dev/null || echo 0; }

ipc perf close
sleep 0.6
ipc perf reset "$refresh"
s0=$(ticks "$pid"); h0=$(ticks "$hypr"); t0=$(date +%s%3N)

for _ in $(seq "$rounds"); do
  ipc launcher toggle; sleep 0.5
  ipc wifi toggle;     sleep 0.12   # interrupt mid-flight
  ipc calendar toggle; sleep 0.5
  ipc perf close;      sleep 0.5
done

s1=$(ticks "$pid"); h1=$(ticks "$hypr"); t1=$(date +%s%3N)
pct() { awk -v d="$1" -v hz="$hz" -v ms=$((t1 - t0)) 'BEGIN { printf "%.1f%%", d / hz * 100000 / ms }'; }

echo "refresh:  ${refresh} Hz"
echo "frames:   $(ipc perf stats)"
echo "shell:    $(pct $((s1 - s0))) CPU"
echo "hyprland: $(pct $((h1 - h0))) CPU"
