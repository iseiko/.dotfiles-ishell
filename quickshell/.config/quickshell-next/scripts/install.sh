#!/usr/bin/env bash
# Makes this shell the one Hyprland starts at login.
#
#   bash scripts/install.sh          # use this shell and this checkout's Hyprland config
#   bash scripts/install.sh --undo   # go back to what was there before
#
# Only symlinks in ~/.config change. The previous Hyprland config and shell stay where they are.

set -euo pipefail

shell_dir="$(dirname "$(dirname "$(readlink -f "$0")")")"
hypr_dir="$(readlink -f "$shell_dir/../../../hypr/.config/hypr" || true)"
cfg="$HOME/.config"
state="${XDG_STATE_HOME:-$HOME/.local/state}/quickshell-next"
saved="$state/previous-hypr"

die() { echo "install: $*" >&2; exit 1; }

# Replaces a symlink in one step
relink() { ln -sfn "$1" "$2.swap" && mv -Tf "$2.swap" "$2"; }

if [ "${1:-}" = "--undo" ]; then
  [ -f "$saved" ] || die "nothing to undo"
  prev="$(cat "$saved")"
  [ -d "$prev" ] || die "$prev no longer exists"
  [ -f "$hypr_dir/matugen-colors.lua" ] && cp -f "$hypr_dir/matugen-colors.lua" "$prev/"
  relink "$prev" "$cfg/hypr"
  [ -L "$cfg/quickshell-next" ] && rm "$cfg/quickshell-next"
  rm "$saved"
  echo "Restored the previous setup. It takes effect at your next login."
  exit 0
fi

[ -f "$hypr_dir/hyprland.lua" ] || die "Hyprland config not found next to $shell_dir"
grep -q 'quickshell-next' "$hypr_dir/hyprland.lua" || die "$hypr_dir/hyprland.lua does not start quickshell-next"
[ -L "$cfg/hypr" ] || die "$cfg/hypr is not a symlink; not touching it"
if [ -e "$cfg/quickshell-next" ] && [ ! -L "$cfg/quickshell-next" ]; then
  die "$cfg/quickshell-next already exists and is not a symlink"
fi

if command -v Hyprland >/dev/null; then
  Hyprland --verify-config -c "$hypr_dir/hyprland.lua" 2>&1 | grep -q 'config ok' \
    || die "Hyprland rejected $hypr_dir/hyprland.lua; nothing was changed"
fi

mkdir -p "$state"
if [ "$(readlink -f "$cfg/hypr")" != "$hypr_dir" ]; then
  readlink -f "$cfg/hypr" > "$saved"
  [ -f "$cfg/hypr/matugen-colors.lua" ] && cp -f "$cfg/hypr/matugen-colors.lua" "$hypr_dir/"
  relink "$hypr_dir" "$cfg/hypr"
fi
relink "$shell_dir" "$cfg/quickshell-next"

echo "Done. The new shell starts at your next login."
echo "Keep $shell_dir where it is: ~/.config now points there."
echo "To undo: bash $shell_dir/scripts/install.sh --undo"
