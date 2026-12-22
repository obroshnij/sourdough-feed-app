#!/usr/bin/env bash
# PERF-6D-mac (test-plan §7, QA-P6-35, architecture §17.7): one feed at the counter played the way a person plays
# it, with a pause before each move, in a Mac window, by t2-smooth's feed_pace scene. Every number is a Mac
# estimate, never a device result. Owner: qa-engineer.
#
#   tools/qa/perf_6d_mac.sh                  hand, then assist, 4 s pauses, the at_peak fixture
#   tools/qa/perf_6d_mac.sh --modes=hand     one mode
#   tools/qa/perf_6d_mac.sh --pace=1         shorter pauses (under IDLE_AFTER_S, so no cap could drop anyway)
#   tools/qa/perf_6d_mac.sh --max-fps=120    passes T1's debug --max-fps=<n> to the game (a forced feed cap)
#
# Gates (tests/perf/feed_pace_line.gd): 0 cap changes and only the feed's cap (the Session's "feed fps N", which must
# equal D-124's rule from the line's "Hz screen": the screen's rate when it reports 120 Hz or more, at most 120, else
# 60; a --max-fps wins), no prop step over 1.5 m/s (12.5 mm per refresh of a 120 Hz screen when the line has the
# per-refresh step, OD-67; else per frame at the cap, 25 mm at 60 and 12.5 mm at 120), at 120 and up at least 99%
# of frames in one refresh, no jar region change before
# the ending (QA-P6-52, fixed in f32a02b), a run that kept focus (feed_pace gets T1's --ignore-focus-loss).
# Frame times are printed only.
# Needs a window: the Mac unlocked and awake (a locked Mac stalls a windowed run, test-plan §9.3). The game runs on
# user://saves_qa_hand_feed in this checkout's own user:// (QA-P6-48), booted from the fixture, so no real save
# changes. Writes build/qa/perf/<stamp>-mac-estimate/ (gitignored): <mode>.log, <mode>.gate.log and summary.txt.
# Exit 0 on PASS, 1 on FAIL, 2 when it can't run (import, a crash, the timeout, no [feed] line).
set -u
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
GODOT="${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}"
FIXTURE="res://tests/unit/ui/fixtures/at_peak.json"
MODES="hand assist"
PACE=4
TIMEOUT_S=240
MAX_FPS=""

for a in "$@"; do
	case "$a" in
		--modes=*) MODES="${a#--modes=}"; MODES="${MODES//,/ }" ;;
		--pace=*) PACE="${a#--pace=}" ;;
		--fixture=*) FIXTURE="${a#--fixture=}" ;;
		--max-fps=*) MAX_FPS="${a#--max-fps=}" ;;
		-h|--help) sed -n '2,21p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
		*) echo "unknown argument: $a (try --help)"; exit 2 ;;
	esac
done

OUT="$ROOT/build/qa/perf/$(date +%Y%m%d-%H%M%S)-mac-estimate"
mkdir -p "$OUT"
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
	echo "PERF_6D_RESULT ERROR no user:// folder for this checkout in $QA_DATA (QA-P6-48)" | tee "$SUMMARY"
	exit 2
fi
godot_qa() { env "$QA_ENV" "$GODOT" "$@"; }

echo "PERF-6D-mac, Mac estimate (not a device result). $(date '+%Y-%m-%d %H:%M')" | tee "$SUMMARY"
echo "godot: $(godot_qa --version 2>/dev/null | head -1)  fixture: $FIXTURE  modes: $MODES  pace: $PACE s  max-fps: ${MAX_FPS:-none}" | tee -a "$SUMMARY"
echo "machine: $(sysctl -n machdep.cpu.brand_string 2>/dev/null)  load: $(sysctl -n vm.loadavg 2>/dev/null)" | tee -a "$SUMMARY"

if ! godot_qa --headless --path "$ROOT" --import > "$OUT/import.log" 2>&1; then
	echo "PERF_6D_RESULT ERROR import failed (see $OUT/import.log)" | tee -a "$SUMMARY"
	exit 2
fi

worst=0
for mode in $MODES; do
	log="$OUT/$mode.log"
	extra=()
	[ -n "$MAX_FPS" ] && extra=(--max-fps="$MAX_FPS")
	# An outer alarm, as in tests/run.sh: SIGALRM survives exec, so a hang exits 142.
	perl -e '$t = shift @ARGV; alarm $t; exec @ARGV or die "perf_6d_mac.sh: cannot exec $ARGV[0]: $!\n"' \
		"$TIMEOUT_S" env "$QA_ENV" "$GODOT" --path "$ROOT" res://src/view/dev/feed_pace.tscn -- \
		--fixture="$FIXTURE" --qa-hand-feed=open --pace="$PACE" --mode="$mode" --csv="feed_pace_${mode}_${PACE}.csv" \
		--ignore-focus-loss ${extra[@]+"${extra[@]}"} > "$log" 2>&1
	rc=$?
	errors=$(grep -cE 'SCRIPT ERROR|Parse Error' "$log" | tr -d ' ')
	echo "$mode: exit=$rc script_errors=$errors log=$log" | tee -a "$SUMMARY"
	grep -E '^FEED_PACE (no|the lid never)' "$log" | tee -a "$SUMMARY"
	godot_qa --headless --path "$ROOT" -s res://tests/perf/feed_pace_gate.gd -- --log="$log" --mode="$mode" \
		${extra[@]+"${extra[@]}"} > "$OUT/$mode.gate.log" 2>&1
	grc=$?
	grep -E '^PERF_6D' "$OUT/$mode.gate.log" | tee -a "$SUMMARY"
	if [ "$errors" != 0 ] && [ "$grc" = 0 ]; then
		echo "PERF_6D_RESULT FAIL $mode: $errors script errors in the run (Mac estimate)" | tee -a "$SUMMARY"
		grc=1
	fi
	if [ "$rc" != 0 ] && [ "$grc" = 0 ]; then
		echo "PERF_6D_RESULT ERROR $mode: the run exited $rc" | tee -a "$SUMMARY"
		grc=2
	fi
	[ "$grc" -gt "$worst" ] && worst=$grc
done
case "$worst" in
	0) echo "PERF_6D_RESULT PASS all modes (Mac estimate)" | tee -a "$SUMMARY" ;;
	1) echo "PERF_6D_RESULT FAIL (Mac estimate), see $OUT" | tee -a "$SUMMARY" ;;
	*) echo "PERF_6D_RESULT ERROR, see $OUT" | tee -a "$SUMMARY" ;;
esac
exit "$worst"
