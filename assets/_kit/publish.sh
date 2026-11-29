#!/usr/bin/env bash
# publish.sh <work_dir> <category> <prefix> <packed_name> [cols] [spacing]
# Copies built GLBs + renders from a work folder into assets/<category>/, makes the
# overview sheet and the packed all-in-one GLB (git-ignored).
set -e
W="$1"; C="$2"; P="$3"; PACK="$4"; COLS="${5:-5}"; SP="${6:-10}"
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
D="$ROOT/assets/$C"
BL="/c/Program Files/Blender Foundation/Blender 5.3/blender.exe"
mkdir -p "$D/previews"
cp "$W"/${P}*.glb "$D/"
cp "$W"/${P}*_front.png "$W"/${P}*_back.png "$D/previews/"
python "$ROOT/assets/_kit/sheet.py" "$D/previews" "$D/previews/_all.png" --cols "$COLS" --prefix "$P"
(cd "$D" && "$BL" --background --python "$ROOT/assets/_kit/combine.py" -- --dir . --prefix "$P" --out "$PACK" --spacing "$SP" 2>&1 | grep wrote)
grep -qx "$PACK" "$D/.gitignore" 2>/dev/null || echo "$PACK" >> "$D/.gitignore"
