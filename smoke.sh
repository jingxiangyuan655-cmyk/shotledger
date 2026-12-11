#!/bin/sh
# Run against Node's actual CLI, not just MoonBit's in-memory test functions.
set -eu
cd "$(dirname "$0")"
scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT HUP INT TERM
moon build --target js
cli=$(find _build -type f -name 'shotledger.js' -path '*/build/*' -print -quit)
[ -n "$cli" ] || { echo 'Cannot find built ShotLedger CLI' >&2; exit 1; }

node "$cli" --help > "$scratch/help"
grep -q 'scene|camera|light' "$scratch/help"

node "$cli" examples/shotlist.csv > "$scratch/scene"
grep -q '共 4 镜，预计 57 分钟' "$scratch/scene"
grep -q '## S01｜2 镜 · 27 分钟' "$scratch/scene"

node "$cli" examples/shotlist.csv camera > "$scratch/camera"
grep -q '## A侧面｜2 镜 · 35 分钟' "$scratch/camera"

node "$cli" - light < examples/shotlist.csv > "$scratch/light"
grep -q '## 街灯｜2 镜 · 30 分钟' "$scratch/light"

status=0
node "$cli" "$scratch/missing.csv" > "$scratch/stdout" 2> "$scratch/stderr" || status=$?
[ "$status" -eq 2 ] && [ ! -s "$scratch/stdout" ]
grep -q '无法读取 CSV' "$scratch/stderr"

status=0
printf '无效内容\n' | node "$cli" - > "$scratch/stdout" 2> "$scratch/stderr" || status=$?
[ "$status" -eq 2 ] && [ ! -s "$scratch/stdout" ]
grep -q '表头和至少一个镜头' "$scratch/stderr"
echo 'ShotLedger CLI smoke checks passed'
