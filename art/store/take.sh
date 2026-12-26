#!/bin/bash
# art/store/take.sh <shot>...  Records video takes of the real game (tests/promo/promo_capture.gd) with Godot's movie
# maker: one PNG per frame at 30 fps and the game's own sound. Each take is packed into build/promo/takes/<shot>.mkv
# (near lossless, plus the driver's marks in <shot>.log) and its raw frames are deleted at once.
# One Godot window at a time on this Mac: set GODOT_LOCK to a folder path and the script waits for it, one take per hold.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
GODOT="${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}"
FFMPEG="${FFMPEG:-/opt/homebrew/bin/ffmpeg}"
W=886
H=1590
RAW="$ROOT/build/promo/raw"
OUT="$ROOT/build/promo/takes"
OVERRIDE="$ROOT/override.cfg"
HELD=""

cleanup() {
  rm -f "$OVERRIDE"
  if [ -n "$HELD" ]; then rmdir "$GODOT_LOCK" 2>/dev/null || true; HELD=""; fi
}
trap cleanup EXIT

[ -e "$OVERRIDE" ] && { echo "TAKE: $OVERRIDE exists already, not touching it" >&2; trap - EXIT; exit 2; }
mkdir -p "$OUT"
# Without it Godot's next import takes every capture for a texture, for minutes.
touch "$ROOT/build/.gdignore"
for shot in "$@"; do
  free_mb=$(df -m "$ROOT" | tail -1 | awk '{print $4}')
  if [ "$free_mb" -lt 1500 ]; then echo "TAKE: only $free_mb MB free, stopped before $shot" >&2; exit 3; fi
  rm -rf "${RAW:?}/$shot"
  mkdir -p "$RAW/$shot"
  if [ -n "${GODOT_LOCK:-}" ]; then
    n=0
    until mkdir "$GODOT_LOCK" 2>/dev/null; do
      sleep 2; n=$((n + 1))
      [ "$n" -gt 300 ] && { echo "TAKE: the Godot window lock stayed taken for 10 min" >&2; exit 4; }
    done
    HELD=1
  fi
  # The movie maker takes its frame size from the project settings, never from the window.
  printf '[display]\nwindow/size/viewport_width=%d\nwindow/size/viewport_height=%d\n' "$W" "$H" > "$OVERRIDE"
  "$GODOT" --path "$ROOT" --write-movie "$RAW/$shot/f.png" --fixed-fps 30 res://tests/promo/promo_capture.tscn -- \
    --shot="$shot" --saves="$ROOT/build/promo/saves" --width=$W --height=$H --safe=20,0 --scale3d=2.0 --ignore-focus-loss \
    > "$RAW/$shot/take.log" 2>&1 &
  pid=$!
  s=0
  while kill -0 "$pid" 2>/dev/null; do
    sleep 1; s=$((s + 1))
    if [ "$s" -ge "${TAKE_MAX_S:-240}" ]; then kill "$pid"; echo "TAKE: $shot ran over its time" >&2; break; fi
  done
  wait "$pid" || true
  rm -f "$OVERRIDE"
  if [ -n "$HELD" ]; then rmdir "$GODOT_LOCK"; HELD=""; fi
  cp "$RAW/$shot/take.log" "$OUT/$shot.log"
  grep -E "PROMO|ERROR" "$OUT/$shot.log" | cut -c1-200 || true
  grep -q "PROMO done" "$OUT/$shot.log" || { echo "TAKE: $shot didn't finish" >&2; exit 5; }
  "$FFMPEG" -v error -y -framerate 30 -i "$RAW/$shot/f%08d.png" -i "$RAW/$shot/f.wav" \
    -c:v libx264rgb -preset fast -crf 4 -c:a pcm_s16le "$OUT/$shot.mkv"
  rm -rf "${RAW:?}/$shot"
  echo "TAKE: $shot, $s s, $(du -h "$OUT/$shot.mkv" | cut -f1 | tr -d ' '), $free_mb MB free before it"
done
