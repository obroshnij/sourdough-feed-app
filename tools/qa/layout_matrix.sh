#!/bin/bash
# QA, Phase 5 (test-plan §9.3, AC-37): layout checks for the four iPhone sizes in a Mac window, at each
# device's point size and safe areas. The iOS simulator can't render (D-044), so these are Mac estimates,
# never device results. One windowed Godot run per device (tests/layout/layout_capture.tscn) checks the
# main screen and the feed, environment, inspect, settings and journal sheets at each text size, prints a
# LAYOUT line per view and a CHECK FAIL line per broken rule, and saves a PNG per view plus a contact sheet.
#
# Usage, from the repo root (the Mac must be awake with a display; a window opens for each device):
#   tools/qa/layout_matrix.sh [--devices=iphone_se_3,iphone_17e,iphone_17_pro,iphone_17_pro_max]
#                             [--texts=1.0,1.5] [--fixture=res://tests/unit/ui/fixtures/at_peak.json]
#                             [--scale=auto|1|2]
# Output: build/qa/layout/<stamp>-mac-estimate/ (gitignored): <device>.log, <device>_t<100|150>_<view>.png,
# contact_<device>_t<100|150>.png when ffmpeg is installed, and summary.txt.
# Exit 0 when every view passes, 1 when a check fails, 2 when a run crashes or the import fails.
set -u

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
GODOT="${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}"
FFMPEG="${FFMPEG:-/opt/homebrew/bin/ffmpeg}"
DEVICES="iphone_se_3,iphone_17e,iphone_17_pro,iphone_17_pro_max"
TEXTS="1.0,1.5"
FIXTURE="res://tests/unit/ui/fixtures/at_peak.json"
SCALE="auto"
VIEWS="main feed environment inspect settings journal"

for a in "$@"; do
	case "$a" in
		--devices=*) DEVICES="${a#--devices=}" ;;
		--texts=*) TEXTS="${a#--texts=}" ;;
		--fixture=*) FIXTURE="${a#--fixture=}" ;;
		--scale=*) SCALE="${a#--scale=}" ;;
		-h|--help) sed -n '2,15p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
		*) echo "unknown argument: $a (try --help)"; exit 2 ;;
	esac
done

OUT="$ROOT/build/qa/layout/$(date +%Y%m%d-%H%M%S)-mac-estimate"
mkdir -p "$OUT"
SUMMARY="$OUT/summary.txt"
echo "Layout matrix, Mac estimate (not a device result). $(date '+%Y-%m-%d %H:%M')" | tee "$SUMMARY"
echo "godot: $("$GODOT" --version 2>/dev/null | head -1)  fixture: $FIXTURE  texts: $TEXTS  scale: $SCALE" | tee -a "$SUMMARY"

if ! "$GODOT" --headless --path "$ROOT" --import > "$OUT/import.log" 2>&1; then
	echo "FAIL import (see $OUT/import.log)" | tee -a "$SUMMARY"
	exit 2
fi

crashed=0
failed_views=0
total_views=0
IFS=',' read -r -a DEV_LIST <<< "$DEVICES"
for d in "${DEV_LIST[@]}"; do
	log="$OUT/$d.log"
	"$GODOT" --path "$ROOT" res://tests/layout/layout_capture.tscn -- --device="$d" --out="$OUT" \
		--texts="$TEXTS" --fixture="$FIXTURE" --scale="$SCALE" > "$log" 2>&1
	rc=$?
	grep -E '^(LAYOUT_ENV|LAYOUT |CHECK FAIL)' "$log" | tee -a "$SUMMARY"
	result=$(grep -E '^LAYOUT_RESULT' "$log" | tail -1)
	errors=$(grep -cE 'SCRIPT ERROR|Parse Error|^ERROR:' "$log" | tr -d ' ')
	if [[ -z "$result" ]]; then
		echo "CRASH $d: no LAYOUT_RESULT line (exit $rc), see $log" | tee -a "$SUMMARY"
		crashed=$((crashed + 1))
		continue
	fi
	echo "$result exit=$rc engine_errors=$errors" | tee -a "$SUMMARY"
	views=$(sed -n 's/.* views=\([0-9]*\).*/\1/p' <<< "$result")
	bad=$(grep -cE "^LAYOUT $d t[0-9]+ [a-z]+ FAIL" "$log" | tr -d ' ')
	total_views=$((total_views + views))
	failed_views=$((failed_views + bad))
	if [[ -x "$FFMPEG" ]]; then
		IFS=',' read -r -a TEXT_LIST <<< "$TEXTS"
		for t in "${TEXT_LIST[@]}"; do
			pct=$(awk -v t="$t" 'BEGIN { printf "%d", t * 100 + 0.5 }')
			inputs=()
			for v in $VIEWS; do
				f="$OUT/${d}_t${pct}_${v}.png"
				[[ -f "$f" ]] && inputs+=(-i "$f")
			done
			n=$(( ${#inputs[@]} / 2 ))
			if [[ $n -ge 2 ]]; then
				"$FFMPEG" -loglevel error -y "${inputs[@]}" -filter_complex "hstack=inputs=$n" \
					"$OUT/contact_${d}_t${pct}.png" || echo "WARN contact sheet failed for $d t$pct"
			fi
		done
	fi
done

echo "RESULT: $([[ $crashed -eq 0 && $failed_views -eq 0 ]] && echo PASS || echo FAIL) ($total_views views, $failed_views failed, $crashed crashed) Mac estimate. Output: $OUT" | tee -a "$SUMMARY"
if [[ $crashed -gt 0 ]]; then exit 2; fi
if [[ $failed_views -gt 0 ]]; then exit 1; fi
exit 0
