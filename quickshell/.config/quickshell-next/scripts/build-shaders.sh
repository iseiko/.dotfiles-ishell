#!/usr/bin/env bash
# Rebuilds the compiled shaders. Only needed after editing shaders/*.frag (needs qt6-shadertools).
set -e
cd "$(dirname "$0")/../shaders"
qsb="$(command -v qsb || command -v qsb-qt6 || echo /usr/lib/qt6/bin/qsb)"
for f in *.frag; do
  "$qsb" --glsl "100 es,120,150" --hlsl 50 --msl 12 -o "$f.qsb" "$f"
done
