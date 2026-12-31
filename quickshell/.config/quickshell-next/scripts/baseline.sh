#!/usr/bin/env bash
# Measures a running Quickshell: memory, CPU, wakeups and GPU, idle and with the launcher open.
#
#   bash scripts/baseline.sh [label] [seconds] [--pid PID] [--no-toggle]
#
# Prints Markdown table rows. Append them to BASELINE.md to keep a record:
#   bash scripts/baseline.sh next 10 >> BASELINE.md

set -u

label="shell"
seconds=10
pid=""
toggle=1
pos=0
while [ $# -gt 0 ]; do
  case "$1" in
    --pid) pid="$2"; shift ;;
    --no-toggle) toggle=0 ;;
    -h|--help) sed -n '2,7p' "$0"; exit 0 ;;
    *) pos=$((pos + 1)); if [ "$pos" = 1 ]; then label="$1"; else seconds="$1"; fi ;;
  esac
  shift
done

if [ -z "$pid" ]; then
  pid="$(pgrep -n -x 'qs|quickshell|\.quickshell-wra' || true)"
fi
if [ -z "$pid" ] || [ ! -r "/proc/$pid/status" ]; then
  echo "baseline: no running Quickshell found" >&2
  exit 1
fi
hypr="$(pgrep -n -x Hyprland || true)"
hz="$(getconf CLK_TCK)"

now_ms() { date +%s%3N; }
status_kb() { awk -v k="$1:" '$1 == k { print $2 }' "/proc/$2/status"; }
ticks() { [ -n "$1" ] && awk '{ print $14 + $15 }' "/proc/$1/stat" 2>/dev/null || echo 0; }
child_ticks() { awk '{ print $16 + $17 }' "/proc/$1/stat"; }
wakeups() { cat /proc/"$1"/task/*/status 2>/dev/null | awk '/^voluntary_ctxt_switches/ { s += $2 } END { print s + 0 }'; }

# GPU time of this process from the DRM fdinfo counters (no root needed)
gpu_ns() {
  cat /proc/"$1"/fdinfo/* 2>/dev/null | awk '
    /^drm-client-id/ { id = $2 }
    /^drm-engine-/ && $3 == "ns" { key = id " " $1; v[key] = $2 }
    END { s = -1; for (k in v) { if (s < 0) s = 0; s += v[k] } printf "%.0f", s }'
}
# Whole-GPU idle residency on Intel, used when per-process counters are unavailable
rc6_file="$(ls /sys/class/drm/card*/gt/gt0/rc6_residency_ms 2>/dev/null | head -n 1)"
rc6() { [ -n "$rc6_file" ] && cat "$rc6_file" || echo -1; }

mib() { awk -v k="$1" 'BEGIN { printf "%.1f", k / 1024 }'; }

measure() {
  local state="$1"
  sleep 1.5
  local t0 c0 k0 w0 h0 g0 r0
  t0=$(now_ms); c0=$(ticks "$pid"); k0=$(child_ticks "$pid"); w0=$(wakeups "$pid")
  h0=$(ticks "$hypr"); g0=$(gpu_ns "$pid"); r0=$(rc6)
  sleep "$seconds"
  local t1 c1 k1 w1 h1 g1 r1
  t1=$(now_ms); c1=$(ticks "$pid"); k1=$(child_ticks "$pid"); w1=$(wakeups "$pid")
  h1=$(ticks "$hypr"); g1=$(gpu_ns "$pid"); r1=$(rc6)

  local span=$((t1 - t0))
  pct() { awk -v d="$1" -v hz="$hz" -v ms="$span" 'BEGIN { printf "%.2f%%", d / hz * 100000 / ms }'; }

  local gpu="n/a"
  if [ "$g0" -ge 0 ] && [ "$g1" -ge 0 ]; then
    gpu="$(awk -v d=$((g1 - g0)) -v ms="$span" 'BEGIN { printf "%.2f%%", d / 1e6 / ms * 100 }')"
  elif [ "$r0" -ge 0 ] && [ "$r1" -ge 0 ]; then
    gpu="$(awk -v d=$((r1 - r0)) -v ms="$span" 'BEGIN { b = 100 - d / ms * 100; if (b < 0) b = 0; printf "%.1f%% (system)", b }')"
  fi

  printf '| %s | %s | %s | %s | %s | %s | %s | %s | %s |\n' \
    "$label" "$state" "$(mib "$(status_kb VmRSS "$pid")")" "$(mib "$(status_kb RssAnon "$pid")")" \
    "$(pct $((c1 - c0)))" "$(pct $((k1 - k0)))" "$(( (w1 - w0) * 1000 / span ))" "$gpu" \
    "$([ -n "$hypr" ] && pct $((h1 - h0)) || echo n/a)"
}

echo "| shell | state | RSS MiB | anon MiB | CPU | children CPU | wakeups/s | GPU | Hyprland CPU |"
echo "|---|---|---|---|---|---|---|---|---|"
measure idle

if [ "$toggle" = 1 ]; then
  if qs ipc --pid "$pid" call launcher toggle >/dev/null 2>&1; then
    trap 'qs ipc --pid "$pid" call launcher toggle >/dev/null 2>&1' EXIT
    measure launcher
  else
    echo "baseline: could not open the launcher over IPC" >&2
  fi
fi
