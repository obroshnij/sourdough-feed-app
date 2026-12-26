#!/bin/bash
# art/store/build.sh [all|saves|shots|takes|posters|video]  Rebuilds the App Store pictures and the preview video.
# See README.md. Everything lands in build/promo/ (gitignored); the finished files are in build/promo/store/.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
HERE="$ROOT/art/store"
GODOT="${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}"
SAVES="$ROOT/build/promo/saves"
SHOTS="$ROOT/build/promo/shots"
OUT="$ROOT/build/promo/store"
HELD=""
trap 'if [ -n "$HELD" ]; then rmdir "$GODOT_LOCK" 2>/dev/null || true; fi' EXIT

# One still capture: shot name, then extra driver options.
capture() {
  if [ -n "${GODOT_LOCK:-}" ]; then
    until mkdir "$GODOT_LOCK" 2>/dev/null; do sleep 2; done
    HELD=1
  fi
  "$GODOT" --path "$ROOT" res://tests/promo/promo_capture.tscn -- --shot="$1" --saves="$SAVES" --out="$SHOTS" --ignore-focus-loss "${@:2}" \
    > "$ROOT/build/promo/capture_$1.log" 2>&1 || true
  if [ -n "$HELD" ]; then rmdir "$GODOT_LOCK"; HELD=""; fi
  grep -E "PROMO (boot|done)|ERROR" "$ROOT/build/promo/capture_$1.log" | cut -c1-200 || true
  grep -q "PROMO done" "$ROOT/build/promo/capture_$1.log"
}

# Without this file Godot's next import takes every capture for a texture, for minutes.
mkdir -p "$ROOT/build/promo"
touch "$ROOT/build/.gdignore"

saves() { "$GODOT" --headless --path "$ROOT" -s res://tests/promo/make_saves.gd 2>&1 | grep -E "PROMO|ERROR"; }

shots() {
  mkdir -p "$SHOTS"
  capture hero
  capture pour
  capture signs --save=sill_morning_730
  capture rising --save=just_fed
  capture rising --save=rising_1440
  capture bubbles
  capture place --save=sill_evening --to=window_sill
  capture share
}

takes() { "$HERE/take.sh" v_hero v_feed v_rise v_hold v_place v_share v_end; }
posters() { python3 -I "$HERE/compose.py" "$SHOTS" "$OUT"; }
video() { python3 -I "$HERE/cut.py" "$ROOT/build/promo/takes" "$OUT"; }

case "${1:-all}" in
  all) saves; shots; posters; takes; video ;;
  saves|shots|posters|takes|video) "$1" ;;
  *) echo "usage: build.sh [all|saves|shots|takes|posters|video]" >&2; exit 2 ;;
esac
