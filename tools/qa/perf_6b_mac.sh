#!/usr/bin/env bash
# PERF-6B-mac (test-plan §7, architecture §15.9): frame times with the jar held at full zoom while it turns,
# in a Mac window. Every number is a Mac estimate, never a device result. Owner: qa-engineer.
#
#   tools/qa/perf_6b_mac.sh                 60 s at 3x after 10 s at 1x, the at_peak fixture
#   tools/qa/perf_6b_mac.sh --seconds=20    a shorter 3x capture
#
# Needs a window: the Mac unlocked and awake (a locked Mac stalls a windowed run, test-plan §9.3).
# Writes build/qa/perf/<stamp>-mac-estimate/ (gitignored): held_6b.csv in PerfLog's columns, run.log and
# summary.txt. Exit 0 on PASS, 1 on FAIL, 2 when it can't run (no 6B view, a crash, the timeout).
set -u
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
GODOT="${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}"
FIXTURE="res://tests/unit/ui/fixtures/at_peak.json"
SECONDS_3X=60
TIMEOUT_S=300

for a in "$@"; do
	case "$a" in
		--seconds=*) SECONDS_3X="${a#--seconds=}" ;;
		--fixture=*) FIXTURE="${a#--fixture=}" ;;
		-h|--help) sed -n '2,10p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
		*) echo "unknown argument: $a (try --help)"; exit 2 ;;
	esac
done

OUT="$ROOT/build/qa/perf/$(date +%Y%m%d-%H%M%S)-mac-estimate"
mkdir -p "$OUT"
SUMMARY="$OUT/summary.txt"
echo "PERF-6B-mac, Mac estimate (not a device result). $(date '+%Y-%m-%d %H:%M')" | tee "$SUMMARY"
echo "godot: $("$GODOT" --version 2>/dev/null | head -1)  fixture: $FIXTURE  3x seconds: $SECONDS_3X" | tee -a "$SUMMARY"
echo "machine: $(sysctl -n machdep.cpu.brand_string 2>/dev/null)  load: $(sysctl -n vm.loadavg 2>/dev/null)" | tee -a "$SUMMARY"

if ! "$GODOT" --headless --path "$ROOT" --import > "$OUT/import.log" 2>&1; then
	echo "PERF_6B_RESULT ERROR import failed (see $OUT/import.log)" | tee -a "$SUMMARY"
	exit 2
fi

# An outer alarm, as in tests/run.sh: SIGALRM survives exec, so a hang exits 142.
perl -e '$t = shift @ARGV; alarm $t; exec @ARGV or die "perf_6b_mac.sh: cannot exec $ARGV[0]: $!\n"' \
	"$TIMEOUT_S" "$GODOT" --path "$ROOT" res://tests/perf/held_capture.tscn -- \
	--perf-log="$OUT/held_6b.csv" --fixture="$FIXTURE" --seconds="$SECONDS_3X" > "$OUT/run.log" 2>&1
rc=$?
grep -E '^PERF_6B' "$OUT/run.log" | tee -a "$SUMMARY"
errors=$(grep -cE 'SCRIPT ERROR|Parse Error|^ERROR:' "$OUT/run.log" | tr -d ' ')
echo "exit=$rc engine_errors=$errors csv=$OUT/held_6b.csv" | tee -a "$SUMMARY"
if ! grep -qE '^PERF_6B_RESULT' "$OUT/run.log"; then
	echo "PERF_6B_RESULT ERROR no result line (exit $rc), see $OUT/run.log" | tee -a "$SUMMARY"
	exit 2
fi
exit "$rc"
