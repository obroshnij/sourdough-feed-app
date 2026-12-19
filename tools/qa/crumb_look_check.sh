#!/usr/bin/env bash
# AC-42.29's look side (test-plan EC-61, art-direction §24.7.6, D-118): art's look_6d_capture.gd twice, with
# --game-6d (the "6d" shots use the game's own starter shader) and without (art's prototype). Then
# tools/qa/crumb_look_metrics.gd measures the game's shots against §24.7.6's rows (CR1 to CR6, W1, LF2, S1) and
# against the prototype's, shot for shot (PORT), which carries the rows art judged on the prototype's sheets (CR7,
# CR9, W2, LF1) over to the game. Every number is a Mac estimate, never a device result. Not part of tests/run.sh.
# Owner: qa-engineer.
#
#   tools/qa/crumb_look_check.sh
#
# Needs a window (the headless renderer draws nothing) and the Mac unlocked and awake. Runs in this checkout's own
# user:// (QA-P6-48). About 40 s. Writes build/qa/looks/<stamp>-mac-estimate/ (gitignored): shots/, sheets/,
# proto/, capture.log, proto.log, metrics.log and summary.txt. Exit 0 on PASS, 1 on FAIL, 2 when it can't run (import, the capture, missing shots).
set -u
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
GODOT="${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}"
TIMEOUT_S=180
case "${1:-}" in
	-h|--help) sed -n '2,13p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
	"") ;;
	*) echo "unknown argument: $1 (try --help)"; exit 2 ;;
esac

OUT="$ROOT/build/qa/looks/$(date +%Y%m%d-%H%M%S)-mac-estimate"
mkdir -p "$OUT/shots" "$OUT/sheets" "$OUT/proto"
SUMMARY="$OUT/summary.txt"

# This checkout's own user:// (QA-P6-48), as tools/qa/layout_matrix.sh and tests/run.sh do. Keep in step.
QA_HOME="$ROOT/.godot/qa_home"
if [ "$(uname -s)" = Darwin ]; then
	QA_REAL_DATA="$HOME/Library/Application Support/Godot"
	QA_DATA="$QA_HOME/Library/Application Support/Godot"
	QA_ENV="HOME=$QA_HOME"
else
	QA_REAL_DATA="${XDG_DATA_HOME:-$HOME/.local/share}/godot"
	QA_DATA="$QA_HOME/share/godot"
	QA_ENV="XDG_DATA_HOME=$QA_HOME/share"
fi
qa_home_setup() {
	local entry name
	mkdir -p "$QA_DATA/app_userdata" || return 1
	[ -d "$QA_REAL_DATA" ] || return 0
	for entry in "$QA_REAL_DATA"/*; do
		[ -e "$entry" ] || continue
		name="$(basename "$entry")"
		[ "$name" = app_userdata ] && continue
		[ -e "$QA_DATA/$name" ] && [ ! -L "$QA_DATA/$name" ] && continue
		ln -sfn "$entry" "$QA_DATA/$name" || return 1
	done
}
if ! qa_home_setup; then
	echo "CRUMB_LOOK_RESULT ERROR no user:// folder for this checkout in $QA_DATA (QA-P6-48)" | tee "$SUMMARY"
	exit 2
fi
godot_qa() { env "$QA_ENV" "$GODOT" "$@"; }

echo "Crumb look check (AC-42.29, art §24.7.6), Mac estimate (not a device result). $(date '+%Y-%m-%d %H:%M')" | tee "$SUMMARY"
echo "godot: $(godot_qa --version 2>/dev/null | head -1)  commit: $(git -C "$ROOT" rev-parse --short HEAD 2>/dev/null)" | tee -a "$SUMMARY"

if ! godot_qa --headless --path "$ROOT" --import > "$OUT/import.log" 2>&1; then
	echo "CRUMB_LOOK_RESULT ERROR import failed (see $OUT/import.log)" | tee -a "$SUMMARY"
	exit 2
fi

# An outer alarm, as in tests/run.sh: SIGALRM survives exec, so a hang exits 142.
perl -e '$t = shift @ARGV; alarm $t; exec @ARGV or die "crumb_look_check.sh: cannot exec $ARGV[0]: $!\n"' \
	"$TIMEOUT_S" env "$QA_ENV" "$GODOT" --path "$ROOT" -s "$ROOT/art/godot/look_6d_capture.gd" -- \
	--looks="$ROOT/art/godot/looks_6d.json" --out="$OUT/shots" --sheets="$OUT/sheets" --game-6d > "$OUT/capture.log" 2>&1
rc=$?
shots=$(grep -c '^SHOT .* err=0' "$OUT/capture.log" | tr -d ' ')
errors=$(grep -cE 'SCRIPT ERROR|Parse Error' "$OUT/capture.log" | tr -d ' ')
echo "capture: exit=$rc shots=$shots script_errors=$errors $(grep -m1 '^ENV ' "$OUT/capture.log")" | tee -a "$SUMMARY"
if [ "$rc" != 0 ] || [ "$shots" = 0 ]; then
	echo "CRUMB_LOOK_RESULT ERROR the capture failed (see $OUT/capture.log)" | tee -a "$SUMMARY"
	exit 2
fi
if ! grep -q '6d_shader=game' "$OUT/capture.log"; then
	echo "CRUMB_LOOK_RESULT ERROR the capture didn't use the game shader for the 6d shots (--game-6d)" | tee -a "$SUMMARY"
	exit 2
fi

perl -e '$t = shift @ARGV; alarm $t; exec @ARGV or die "crumb_look_check.sh: cannot exec $ARGV[0]: $!\n"' \
	"$TIMEOUT_S" env "$QA_ENV" "$GODOT" --path "$ROOT" -s "$ROOT/art/godot/look_6d_capture.gd" -- \
	--looks="$ROOT/art/godot/looks_6d.json" --out="$OUT/proto" > "$OUT/proto.log" 2>&1
prc=$?
pshots=$(grep -c '^SHOT .* err=0' "$OUT/proto.log" | tr -d ' ')
echo "prototype capture: exit=$prc shots=$pshots $(grep -m1 '^ENV ' "$OUT/proto.log")" | tee -a "$SUMMARY"
if [ "$prc" != 0 ] || [ "$pshots" != "$shots" ] || ! grep -q '6d_shader=proto' "$OUT/proto.log"; then
	echo "CRUMB_LOOK_RESULT ERROR the prototype capture failed (see $OUT/proto.log)" | tee -a "$SUMMARY"
	exit 2
fi

godot_qa --headless --path "$ROOT" -s "$ROOT/tools/qa/crumb_look_metrics.gd" -- --shots="$OUT/shots" \
	--proto="$OUT/proto" > "$OUT/metrics.log" 2>&1
mrc=$?
grep -E '^CRUMB_LOOK' "$OUT/metrics.log" | tee -a "$SUMMARY"
if [ "$errors" != 0 ] && [ "$mrc" = 0 ]; then
	echo "CRUMB_LOOK_RESULT FAIL $errors script errors in the capture (Mac estimate)" | tee -a "$SUMMARY"
	mrc=1
fi
echo "sheets for the manual rows: $OUT/sheets" | tee -a "$SUMMARY"
exit "$mrc"
