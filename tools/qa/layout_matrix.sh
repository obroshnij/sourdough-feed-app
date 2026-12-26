#!/bin/bash
# QA, Phase 5 (test-plan §9.3, AC-37): layout checks for the four iPhone sizes in a Mac window, at each
# device's point size and safe areas. The iOS simulator can't render (D-044), so these are Mac estimates,
# never device results. Each windowed Godot run (tests/layout/layout_capture.tscn) checks the main screen and
# the counter (6D), the environment, inspect, settings and journal sheets, prints a LAYOUT line per view and a CHECK FAIL
# line per broken rule, and saves a PNG per view plus a contact sheet.
# Phase 6A (D-086): the main view also checks the info line (on screen, no overlap, not squeezed, its numbers
# equal the snapshot's), and every sheet checks the line never covers its panel.
# D-109 (the user's call): the default is a small and a large phone at the default text size, the SE 3 and the
# 17 Pro Max at 100%. D-128 (Phase 8, the system text size) adds the SE 3 at 150%, the smallest screen at the
# largest step, so the default is 3 boots: iphone_se_3 at 1.0, iphone_17_pro_max at 1.0, iphone_se_3 at 1.5.
# The 17e, the 17 Pro and the other sizes still run by hand: --runs= names device:text pairs, and --devices=
# or --texts= alone runs every device at every text size, as before.
#
# QA-P6-27: the driver's tap parses the press and the release in the same frame, so the real cursor moving or
# the window losing focus can't cancel it, and each sheet view waits for the sheet's own open state. There is
# no retry: a tap that opens nothing fails its view, and its LAYOUT_TAP line (what the button heard, the frame
# times) is copied here. The TAPS line counts every sheet tap and names the slowest frame in any of them.
#
# Each device and text size gets its own fresh boot, so every row is the first open of each sheet from the
# same fixture. In one boot, later rows depended on earlier ones (an inspect sheet opened before is shorter,
# and a stale place band only showed when 125% came first), so row results changed with the run order.
#
# Usage, from the repo root (the Mac must be awake and unlocked; a window opens for each run, and a run on a
# locked Mac stalls):
#   tools/qa/layout_matrix.sh [--runs=iphone_se_3:1.0,iphone_17_pro_max:1.0,iphone_se_3:1.5]   (the default)
#                             [--devices=iphone_se_3,iphone_17_pro_max]   (or add iphone_17e,iphone_17_pro)
#                             [--texts=1.0]   (or 1.0,1.25,1.5) [--fixture=res://tests/unit/ui/fixtures/at_peak.json]
#                             [--scale=auto|1|2]
#   --devices= and --texts= run every device at every text size; one given alone pairs with the other's
#   D-109 default (iphone_se_3,iphone_17_pro_max or 1.0). --runs= wins over both.
# Output: build/qa/layout/<stamp>-mac-estimate/ (gitignored): <device>_t<pct>.log, <device>_t<pct>_<view>.png,
# contact_<device>_t<pct>.png when ffmpeg is installed, and summary.txt.
# Exit 0 when every view passes, 1 when a check fails, 2 when a run crashes or the import fails.
set -u

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
GODOT="${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}"
FFMPEG="${FFMPEG:-/opt/homebrew/bin/ffmpeg}"
DEFAULT_RUNS="iphone_se_3:1.0,iphone_17_pro_max:1.0,iphone_se_3:1.5"
RUNS=""
DEVICES=""
TEXTS=""
FIXTURE="res://tests/unit/ui/fixtures/at_peak.json"
SCALE="auto"
VIEWS="main counter environment inspect settings journal held lid_off held_coach"

for a in "$@"; do
	case "$a" in
		--runs=*) RUNS="${a#--runs=}" ;;
		--devices=*) DEVICES="${a#--devices=}" ;;
		--texts=*) TEXTS="${a#--texts=}" ;;
		--fixture=*) FIXTURE="${a#--fixture=}" ;;
		--scale=*) SCALE="${a#--scale=}" ;;
		-h|--help) sed -n '2,33p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
		*) echo "unknown argument: $a (try --help)"; exit 2 ;;
	esac
done

# The runs as device:text pairs. Without --runs, --devices or --texts it is DEFAULT_RUNS (D-109 plus D-128).
if [[ -z "$RUNS" ]]; then
	if [[ -z "$DEVICES" && -z "$TEXTS" ]]; then
		RUNS="$DEFAULT_RUNS"
	else
		IFS=',' read -r -a DEV_LIST <<< "${DEVICES:-iphone_se_3,iphone_17_pro_max}"
		IFS=',' read -r -a TEXT_LIST <<< "${TEXTS:-1.0}"
		for d in "${DEV_LIST[@]}"; do
			for t in "${TEXT_LIST[@]}"; do
				RUNS="${RUNS:+$RUNS,}$d:$t"
			done
		done
	fi
fi
IFS=',' read -r -a RUN_LIST <<< "$RUNS"
for r in "${RUN_LIST[@]}"; do
	if [[ "$r" != *:* || -z "${r%%:*}" || -z "${r#*:}" ]]; then
		echo "bad run \"$r\": each run is device:text, like iphone_se_3:1.5"
		exit 2
	fi
done

OUT="$ROOT/build/qa/layout/$(date +%Y%m%d-%H%M%S)-mac-estimate"
mkdir -p "$OUT"
SUMMARY="$OUT/summary.txt"

# This checkout's own user:// (QA-P6-48, test-plan R-11), the same folder tests/run.sh uses: every worktree has
# the same project name, so a run here and a run in another checkout would read and write the same saves. Godot
# on macOS ignores XDG_DATA_HOME, so Godot sees HOME as .godot/qa_home (git ignores .godot/), whose Godot folder
# links every entry of the real one except app_userdata. Keep this in step with run.sh's qa_home_setup.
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
	echo "FAIL no user:// folder for this checkout in $QA_DATA (QA-P6-48)"
	exit 2
fi
godot_qa() { env "$QA_ENV" "$GODOT" "$@"; }

echo "Layout matrix, Mac estimate (not a device result). $(date '+%Y-%m-%d %H:%M')" | tee "$SUMMARY"
echo "godot: $(godot_qa --version 2>/dev/null | head -1)  fixture: $FIXTURE  runs: $RUNS  scale: $SCALE" | tee -a "$SUMMARY"
echo "user:// in $QA_DATA/app_userdata (QA-P6-48)" | tee -a "$SUMMARY"

if ! godot_qa --headless --path "$ROOT" --import > "$OUT/import.log" 2>&1; then
	echo "FAIL import (see $OUT/import.log)" | tee -a "$SUMMARY"
	exit 2
fi

# One fresh windowed boot for one device at one text size. Adds to the totals.
run_one() {
	local d="$1" t="$2" pct="$3"
	local log="$OUT/${d}_t${pct}.log"
	godot_qa --path "$ROOT" res://tests/layout/layout_capture.tscn -- --device="$d" --out="$OUT" \
		--texts="$t" --fixture="$FIXTURE" --scale="$SCALE" > "$log" 2>&1
	local rc=$?
	grep -E '^(LAYOUT_ENV|LAYOUT |CHECK FAIL|NOTE )|^LAYOUT_TAP .* opened=false' "$log" | tee -a "$SUMMARY"
	local result errors views bad taps lost slow at
	result=$(grep -E '^LAYOUT_RESULT' "$log" | tail -1)
	errors=$(grep -cE 'SCRIPT ERROR|Parse Error|^ERROR:' "$log" | tr -d ' ')
	if [[ -z "$result" ]]; then
		echo "CRASH $d t$pct: no LAYOUT_RESULT line (exit $rc), see $log" | tee -a "$SUMMARY"
		crashed=$((crashed + 1))
		return
	fi
	echo "$result t$pct exit=$rc engine_errors=$errors" | tee -a "$SUMMARY"
	views=$(sed -n 's/.* views=\([0-9]*\).*/\1/p' <<< "$result")
	bad=$(grep -cE "^LAYOUT $d t[0-9]+ [a-z_]+ FAIL" "$log" | tr -d ' ')
	total_views=$((total_views + views))
	failed_views=$((failed_views + bad))
	taps=$(sed -n 's/.* taps=\([0-9]*\).*/\1/p' <<< "$result")
	lost=$(sed -n 's/.* taps_lost=\([0-9]*\).*/\1/p' <<< "$result")
	slow=$(sed -n 's/.* tap_frame_max_ms=\([0-9]*\).*/\1/p' <<< "$result")
	at=$(sed -n 's/.* tap_frame_max_ms=[0-9]* at=\([^ ]*\).*/\1/p' <<< "$result")
	total_taps=$((total_taps + ${taps:-0}))
	lost_taps=$((lost_taps + ${lost:-0}))
	if [[ ${slow:-0} -gt $slowest_tap ]]; then
		slowest_tap=${slow:-0}
		slowest_at=$at
	fi
}

# A contact sheet of one device's views at one text size, when ffmpeg is installed.
contact_sheet() {
	local d="$1" pct="$2"
	[[ -x "$FFMPEG" ]] || return
	local inputs=() v f n
	for v in $VIEWS; do
		f="$OUT/${d}_t${pct}_${v}.png"
		[[ -f "$f" ]] && inputs+=(-i "$f")
	done
	n=$(( ${#inputs[@]} / 2 ))
	if [[ $n -ge 2 ]]; then
		"$FFMPEG" -loglevel error -y "${inputs[@]}" -filter_complex "hstack=inputs=$n" \
			"$OUT/contact_${d}_t${pct}.png" || echo "WARN contact sheet failed for $d t$pct"
	fi
}

crashed=0
failed_views=0
total_views=0
total_taps=0
lost_taps=0
slowest_tap=0
slowest_at=none
for r in "${RUN_LIST[@]}"; do
	d="${r%%:*}"
	t="${r#*:}"
	pct=$(awk -v t="$t" 'BEGIN { printf "%d", t * 100 + 0.5 }')
	run_one "$d" "$t" "$pct"
	contact_sheet "$d" "$pct"
done

echo "TAPS: $total_taps sheet taps, $lost_taps opened nothing, slowest frame in a tap ${slowest_tap} ms ($slowest_at)" | tee -a "$SUMMARY"
echo "RESULT: $([[ $crashed -eq 0 && $failed_views -eq 0 ]] && echo PASS || echo FAIL) ($total_views views, $failed_views failed, $crashed crashed) Mac estimate. Output: $OUT" | tee -a "$SUMMARY"
if [[ $crashed -gt 0 ]]; then exit 2; fi
if [[ $failed_views -gt 0 ]]; then exit 1; fi
exit 0
