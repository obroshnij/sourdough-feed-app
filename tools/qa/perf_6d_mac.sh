#!/usr/bin/env bash
# PERF-6D-mac (test-plan §7, QA-P6-35, architecture §17.7): one feed at the counter played the way a person plays
# it, with a pause before each move, in a Mac window, by t2-smooth's feed_pace scene. Every number is a Mac
# estimate, never a device result. Owner: qa-engineer.
#
#   tools/qa/perf_6d_mac.sh                  hand, then assist, 4 s pauses, the at_peak fixture
#   tools/qa/perf_6d_mac.sh --modes=hand     one mode
#   tools/qa/perf_6d_mac.sh --pace=1         shorter pauses (under IDLE_AFTER_S, so no cap could drop anyway)
#   tools/qa/perf_6d_mac.sh --max-fps=120    passes T1's debug --max-fps=<n> to the game (a forced feed cap)
#   tools/qa/perf_6d_mac.sh --modes=stream,close_bubbles   Phase 8's A/B modes (architecture §18.9, below)
#   tools/qa/perf_6d_mac.sh --modes=all      hand, assist, stream and close_bubbles
#
# Phase 8 (D-128, test-plan §7 PERF-P8-STREAM-mac and PERF-P8-BUBBLES-mac): each A/B mode runs its scene through
# tests/perf/perf_switch.tscn with T2's QualityTier debug switch turning the feature off, and as it ships,
# alternating off, on, off, on (--ab-runs=2 pairs by default), after one warm-up run that is thrown away, so a
# first run's pipeline compiles never land in an arm. It runs on
# --rendering-driver vulkan --rendering-method mobile: Metal reads GPU 0 in 4.7.2 (PERF-01b), and the driver
# alone falls back to Forward+, not the phone's Forward Mobile. tests/perf/perf_ab_gate.gd compares the CSVs
# (tests/perf/perf_ab.gd has the bars, the medians and the noise rule):
#   stream          feed_pace's hand feed, dbg_streams_off; frames with a stream: GPU p50 +0.5 ms, CPU p50 +0.2 ms.
#                   Every on run also passes the hand gate above; off runs aren't gated (not what ships).
#   close_bubbles   held_capture at 3x, dbg_close_bubbles_off; held_3x frames: GPU p50 +0.8 ms, no extra draw
#                   calls (--bubbles-seconds=20 per run).
# Until src/view/quality_tier.gd has the switch (T2, wave 2), a mode prints "PERF_6D_RESULT NOT AVAILABLE YET
# <mode>: ..." and runs nothing; the other modes still run and gate as before. A difference over the bar but
# within the runs' own spread prints INCONCLUSIVE: rerun with more --ab-runs.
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
# changes. Writes build/qa/perf/<stamp>-mac-estimate/ (gitignored): <mode>.log, <mode>.gate.log, <mode>.load and
# summary.txt.
#
# Load (D-135, test-plan §7 "A busy Mac"): the frame-time bars move with what else the Mac is doing, so every
# windowed run is watched. Before it and every 2 s during it the script samples load1, the other Godot processes
# and the other processes' CPU (everything outside the run's own process tree; WindowServer and kernel_task are
# left out, they draw the run's window). A PERF_6D_LOAD line per run says quiet or BUSY. A run is BUSY when another
# Godot process ran at any sample, the other processes' CPU reached BUSY_CPU (50%) at any sample, or load1 at the
# start was at or over the Mac's performance core count. Before each windowed run it waits up to --wait-quiet
# (60 s) for no other Godot and the other CPU under BUSY_CPU. The bars never change:
#   - a PASS is a PASS, quiet or busy (load only adds misses);
#   - a quiet FAIL is a FAIL;
#   - a busy FAIL is a FAIL too when any reason is a code path (caps, focus, region, frames, a CPU cut);
#   - a busy FAIL of only the frame-time bars (one refresh, prop step; PERF_6D_FAIL_KIND load) is tried again, up to
#     --tries (3) in all for hand and assist: any try that passes is a PASS, a quiet try that fails is a FAIL, and
#     when every try failed busy the mode is NOISY;
#   - an A/B mode (stream, close_bubbles) with any busy arm after the warm-up is NOISY, pass or fail, with no
#     retries (5 runs each): load in one arm flatters the other, so a busy A/B pass proves nothing (at 686c3ed,
#     close_bubbles' busy arms read GPU p50 off 5.33/5.23 ms, on 4.42/1.41 ms, and "passed"). Its gate's own
#     verdict line is printed as PERF_6D_AB_BUSY. The stream mode's on runs also pass PERF-6D's hand gate, judged
#     as hand's runs are.
#   NOISY is never a PASS: rerun on a quiet Mac. The iPhone is the real gate (OD-65).
#   --busy-cpu=<percent> moves the CPU line (a higher one makes more runs quiet, so stricter).
# Exit 0 on PASS, 1 on FAIL, 2 when it can't run (import, a crash, the timeout, no [feed] line), 3 when every
# mode that ran passed but a requested mode gave no verdict (not available yet, inconclusive, or NOISY).
set -u
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
GODOT="${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}"
FIXTURE="res://tests/unit/ui/fixtures/at_peak.json"
MODES="hand assist"
PACE=4
TIMEOUT_S=240
MAX_FPS=""
AB_DRIVER="vulkan"
AB_RUNS=2
BUBBLES_S=20
TIER_FILE="src/view/quality_tier.gd"
BUSY_CPU=50
TRIES=3
WAIT_QUIET=60
PCORES="$(sysctl -n hw.perflevel0.physicalcpu 2>/dev/null || echo 4)"

for a in "$@"; do
	case "$a" in
		--modes=all) MODES="hand assist stream close_bubbles" ;;
		--modes=*) MODES="${a#--modes=}"; MODES="${MODES//,/ }" ;;
		--ab-driver=*) AB_DRIVER="${a#--ab-driver=}" ;;
		--ab-runs=*) AB_RUNS="${a#--ab-runs=}" ;;
		--bubbles-seconds=*) BUBBLES_S="${a#--bubbles-seconds=}" ;;
		--pace=*) PACE="${a#--pace=}" ;;
		--fixture=*) FIXTURE="${a#--fixture=}" ;;
		--max-fps=*) MAX_FPS="${a#--max-fps=}" ;;
		--busy-cpu=*) BUSY_CPU="${a#--busy-cpu=}" ;;
		--tries=*) TRIES="${a#--tries=}" ;;
		--wait-quiet=*) WAIT_QUIET="${a#--wait-quiet=}" ;;
		-h|--help) sed -n '2,61p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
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
echo "machine: $(sysctl -n machdep.cpu.brand_string 2>/dev/null)  load: $(sysctl -n vm.loadavg 2>/dev/null)  performance cores: $PCORES" | tee -a "$SUMMARY"
echo "busy rule (D-135): another Godot, other CPU ${BUSY_CPU}% or more, or load1 $PCORES or more at the start; tries $TRIES; wait for quiet up to ${WAIT_QUIET} s" | tee -a "$SUMMARY"

if ! godot_qa --headless --path "$ROOT" --import > "$OUT/import.log" 2>&1; then
	echo "PERF_6D_RESULT ERROR import failed (see $OUT/import.log)" | tee -a "$SUMMARY"
	exit 2
fi

# An outer alarm, as in tests/run.sh: SIGALRM survives exec, so a hang exits 142.
run_godot() {
	perl -e '$t = shift @ARGV; alarm $t; exec @ARGV or die "perf_6d_mac.sh: cannot exec $ARGV[0]: $!\n"' \
		"$TIMEOUT_S" env "$QA_ENV" "$GODOT" "$@"
}

# D-135: one load sample. Prints "load1 other_godot other_cpu top_name top_cpu". Everything outside the process tree
# rooted at $1 (0: none) counts as other; WindowServer and kernel_task are left out of the CPU (they draw the run's
# window). ps's %CPU is macOS's decaying average.
load_sample() {
	local root="$1" l1
	l1="$(sysctl -n vm.loadavg 2>/dev/null | awk '{print $2}')"
	ps -Ao pid=,ppid=,pcpu=,comm= | awk -v root="$root" -v l1="${l1:-0}" '
		{ pid[NR] = $1; up[$1] = $2; cpu[NR] = $3
		  c = $4; for (i = 5; i <= NF; i++) c = c " " $i
		  k = split(c, a, "/"); name[NR] = a[k] }
		END {
			g = 0; s = 0; m = 0; t = "none"
			for (i = 1; i <= NR; i++) {
				p = pid[i]; mine = 0
				while (p > 1) { if (p == root) { mine = 1; break }; p = up[p] }
				if (mine) continue
				if (name[i] == "Godot") g++
				if (name[i] == "WindowServer" || name[i] == "kernel_task") continue
				s += cpu[i]
				if (cpu[i] > m) { m = cpu[i]; t = name[i] }
			}
			gsub(/ /, "_", t)
			printf "%s %d %.1f %s %.1f\n", l1, g, s, t, m
		}'
}

# Waits up to WAIT_QUIET s for no other Godot process and the other CPU under BUSY_CPU. Sets WAITED.
wait_quiet() {
	local l1 g cpu top topc
	WAITED=0
	while :; do
		read -r l1 g cpu top topc <<< "$(load_sample 0)"
		if [ "$g" = 0 ] && awk -v c="$cpu" -v b="$BUSY_CPU" 'BEGIN { exit !(c < b) }'; then return; fi
		[ "$WAITED" -ge "$WAIT_QUIET" ] && return
		sleep 5
		WAITED=$((WAITED + 5))
	done
}

# Runs a command in the background with a load sample before it and every 2 s while it runs, into $1. Returns the
# command's exit code. The caller's redirections apply to the command.
run_sampled() {
	local lf="$1"
	shift
	load_sample 0 > "$lf"
	"$@" &
	local pid=$!
	( while kill -0 "$pid" 2>/dev/null; do load_sample "$pid" >> "$lf"; sleep 2; done ) &
	local spid=$!
	wait "$pid"
	local rc=$?
	wait "$spid" 2>/dev/null
	return $rc
}

# Reads a run's load file ($2) and prints its PERF_6D_LOAD line for run $1. Sets BUSY (0 or 1) and counts the run.
RUNS=0
BUSY_RUNS=0
judge_load() {
	local run="$1" lf="$2" line
	line=$(awk -v bcpu="$BUSY_CPU" -v pc="$PCORES" -v waited="${WAITED:-0}" '
		NR == 1 { l0 = $1; g0 = $2; c0 = $3 }
		{ if ($1 > lmax) lmax = $1; if ($2 > gmax) gmax = $2; if ($3 >= cmax) { cmax = $3; top = $4; topc = $5 }; n++ }
		END {
			why = ""
			if (gmax > 0) why = why sprintf("; %d other Godot", gmax)
			if (cmax >= bcpu) why = why sprintf("; other CPU %.0f%% (top %s %.0f%%)", cmax, top, topc)
			if (l0 >= pc) why = why sprintf("; load1 %.2f at the start, %d performance cores", l0, pc)
			printf "%s: load1 %.2f at the start, max %.2f; other Godot %d at the start, max %d; other CPU %.0f%% at the start, max %.0f%% (top %s %.0f%%); %d samples; waited %d s for quiet; %s\n", \
				"RUN", l0, lmax, g0, gmax, c0, cmax, top, topc, n, waited, (why == "" ? "quiet" : "BUSY (" substr(why, 3) ")")
		}' "$lf")
	echo "PERF_6D_LOAD ${line/RUN/$run}" | tee -a "$SUMMARY"
	RUNS=$((RUNS + 1))
	BUSY=0
	case "$line" in *"BUSY ("*) BUSY=1; BUSY_RUNS=$((BUSY_RUNS + 1)) ;; esac
}

# Verdict codes, least to most severe: 0 PASS, 3 not available, 4 inconclusive, 5 NOISY, 1 FAIL, 2 ERROR.
rank() { case "$1" in 0) echo 0 ;; 3|4) echo 1 ;; 5) echo 2 ;; 1) echo 3 ;; *) echo 4 ;; esac; }
worse() { if [ "$(rank "$1")" -ge "$(rank "$2")" ]; then echo "$1"; else echo "$2"; fi; }

# PERF-6D: one feed in feed_pace's window, then its gate. Sets grc (5 for a busy fail of only the frame-time bars)
# and BUSY. $1 mode, $2 log, $3 gate|nogate, then the command that opens the game.
feed_and_gate() {
	local mode="$1" log="$2" gate="$3"
	shift 3
	local extra=()
	[ -n "$MAX_FPS" ] && extra=(--max-fps="$MAX_FPS")
	wait_quiet
	run_sampled "${log%.log}.load" "$@" --fixture="$FIXTURE" --qa-hand-feed=open --pace="$PACE" --mode="$mode" \
		--ignore-focus-loss ${extra[@]+"${extra[@]}"} > "$log" 2>&1
	local rc=$?
	judge_load "$(basename "$log" .log)" "${log%.log}.load"
	local errors
	errors=$(grep -cE 'SCRIPT ERROR|Parse Error' "$log" | tr -d ' ')
	echo "$(basename "$log" .log): exit=$rc script_errors=$errors log=$log" | tee -a "$SUMMARY"
	grep -E '^FEED_PACE (no|the lid never)|^PERF_SWITCH' "$log" | tee -a "$SUMMARY"
	if [ "$gate" = nogate ]; then
		grc=0
		[ "$rc" != 0 ] && grc=2
		return
	fi
	godot_qa --headless --path "$ROOT" -s res://tests/perf/feed_pace_gate.gd -- --log="$log" --mode="$mode" \
		${extra[@]+"${extra[@]}"} > "${log%.log}.gate.log" 2>&1
	grc=$?
	local kind
	kind=$(sed -n 's/^PERF_6D_FAIL_KIND [^ ]* //p' "${log%.log}.gate.log" | tail -1)
	if [ "$grc" = 1 ] && [ "$BUSY" = 1 ] && [ "$kind" = load ]; then
		# D-135: not this mode's verdict yet. The line keeps its reasons under another name, so the summary never
		# shows a FAIL that the verdict below overrules.
		grep -E '^PERF_6D' "${log%.log}.gate.log" | grep -v '^PERF_6D_FAIL_KIND' \
			| sed 's/^PERF_6D_RESULT FAIL /PERF_6D_BUSY_FAIL /' | tee -a "$SUMMARY"
		grc=5
	else
		grep -E '^PERF_6D' "${log%.log}.gate.log" | grep -v '^PERF_6D_FAIL_KIND' | tee -a "$SUMMARY"
	fi
	if [ "$errors" != 0 ] && { [ "$grc" = 0 ] || [ "$grc" = 5 ]; }; then
		echo "PERF_6D_RESULT FAIL $mode: $errors script errors in the run (Mac estimate)" | tee -a "$SUMMARY"
		grc=1
	fi
	if [ "$rc" != 0 ] && { [ "$grc" = 0 ] || [ "$grc" = 5 ]; }; then
		echo "PERF_6D_RESULT ERROR $mode: the run exited $rc" | tee -a "$SUMMARY"
		grc=2
	fi
}

# hand or assist, best of TRIES while every fail is a busy one of only the frame-time bars (D-135). Sets grc.
run_feed_mode() {
	local mode="$1" try=1 log
	while :; do
		log="$OUT/$mode.log"
		[ "$try" -gt 1 ] && log="$OUT/$mode.try$try.log"
		feed_and_gate "$mode" "$log" gate run_godot --path "$ROOT" res://src/view/dev/feed_pace.tscn -- \
			--csv="feed_pace_${mode}_${PACE}_$try.csv"
		[ "$grc" = 5 ] && [ "$try" -lt "$TRIES" ] || break
		try=$((try + 1))
		echo "PERF_6D_RETRY $mode: try $try of $TRIES, the last failed only the frame-time bars on a busy machine" \
			| tee -a "$SUMMARY"
	done
	[ "$grc" = 0 ] && [ "$try" -gt 1 ] && echo "PERF_6D $mode passed on try $try of $TRIES" | tee -a "$SUMMARY"
	[ "$grc" = 5 ] && echo "PERF_6D_RESULT NOISY $mode: $try tries, each failed only the frame-time bars on a busy machine (Mac estimate). Not a PASS" \
		| tee -a "$SUMMARY"
}

# Phase 8: is T2's switch in QualityTier yet? Prints the NOT AVAILABLE line when it isn't.
switch_ready() {
	local mode="$1" name="$2"
	if grep -qw "$name" "$ROOT/$TIER_FILE" 2>/dev/null; then
		return 0
	fi
	echo "PERF_6D_RESULT NOT AVAILABLE YET $mode: $TIER_FILE has no $name (T2 adds it in wave 2, architecture §18.9)" \
		| tee -a "$SUMMARY"
	return 1
}

# The verdict of one A/B: tests/perf/perf_ab_gate.gd on the runs' CSVs. Sets grc (3 not available, 4 inconclusive).
ab_gate() {
	local kind="$1" off="$2" on="$3" busy="${4:-0}"
	godot_qa --headless --path "$ROOT" -s res://tests/perf/perf_ab_gate.gd -- --kind="$kind" --off="$off" --on="$on" \
		> "$OUT/$kind.ab.log" 2>&1
	grc=$?
	if ! grep -q '^PERF_6D_RESULT' "$OUT/$kind.ab.log"; then
		grep -E '^PERF_P8' "$OUT/$kind.ab.log" | tee -a "$SUMMARY"
		echo "PERF_6D_RESULT ERROR $kind: the A/B gate printed no verdict (see $OUT/$kind.ab.log)" | tee -a "$SUMMARY"
		grc=2
		return
	fi
	if [ "$busy" = 1 ]; then
		# D-135: a busy arm can flatter the other, so the A/B's own verdict isn't trusted either way.
		grep -E '^PERF_P8' "$OUT/$kind.ab.log" | tee -a "$SUMMARY"
		sed -n 's/^PERF_6D_RESULT \([A-Z ]*[A-Z]\) \(.*\)$/PERF_6D_AB_BUSY \2: the A\/B said \1, not trusted with a busy arm (D-135)/p' \
			"$OUT/$kind.ab.log" | tee -a "$SUMMARY"
		[ "$grc" != 2 ] && grc=5
	else
		grep -E '^PERF_P8|^PERF_6D_RESULT' "$OUT/$kind.ab.log" | tee -a "$SUMMARY"
	fi
}

AB_GODOT=(run_godot --rendering-driver "$AB_DRIVER" --rendering-method mobile --path "$ROOT")

# The arms' order: a thrown-away warm-up, then off, on, off, on for AB_RUNS pairs.
ab_order() {
	local i
	echo warmup
	for ((i = 1; i <= AB_RUNS; i++)); do echo "off$i on$i"; done
}

# stream: the hand feed with the pour streams off, then as shipped. Every on run also passes PERF-6D's hand gate.
run_stream() {
	switch_ready stream dbg_streams_off || { grc=3; return; }
	local run value csv offs="" ons="" worst_on=0 busy_any=0
	for run in $(ab_order); do
		value=false
		[[ "$run" = off* ]] && value=true
		local gate=nogate
		[[ "$run" = on* ]] && gate=gate
		feed_and_gate hand "$OUT/stream_$run.log" "$gate" "${AB_GODOT[@]}" res://tests/perf/perf_switch.tscn -- \
			--switch=dbg_streams_off="$value" --then=res://src/view/dev/feed_pace.tscn --csv="feed_pace_stream_$run.csv"
		worst_on=$(worse "$grc" "$worst_on")
		[ "$BUSY" = 1 ] && [ "$run" != warmup ] && busy_any=1
		csv=$(sed -n 's/^FEED_PACE done \(.*\), active fps.*/\1/p' "$OUT/stream_$run.log" | tail -1)
		case "$run" in
			off*) offs="${offs:+$offs,}${csv:-missing_$run}" ;;
			on*) ons="${ons:+$ons,}${csv:-missing_$run}" ;;
		esac
	done
	ab_gate stream "$offs" "$ons" "$busy_any"
	grc=$(worse "$grc" "$worst_on")
	[ "$grc" = 5 ] && echo "PERF_6D_RESULT NOISY stream: a busy machine in its runs (Mac estimate). Not a PASS" | tee -a "$SUMMARY"
}

# close_bubbles: held_capture at 3x with the close-up bubbles off, then as shipped.
run_close_bubbles() {
	switch_ready close_bubbles dbg_close_bubbles_off || { grc=3; return; }
	local run value secs offs="" ons="" busy_any=0 rc
	for run in $(ab_order); do
		value=false
		[[ "$run" = off* ]] && value=true
		secs="$BUBBLES_S"
		[ "$run" = warmup ] && secs=3
		wait_quiet
		run_sampled "$OUT/close_bubbles_$run.load" "${AB_GODOT[@]}" res://tests/perf/perf_switch.tscn -- \
			--switch=dbg_close_bubbles_off="$value" --then=res://tests/perf/held_capture.tscn \
			--perf-log="$OUT/close_bubbles_$run.csv" --fixture="$FIXTURE" \
			--seconds="$secs" --base-seconds=3 > "$OUT/close_bubbles_$run.log" 2>&1
		rc=$?
		judge_load "close_bubbles_$run" "$OUT/close_bubbles_$run.load"
		[ "$BUSY" = 1 ] && [ "$run" != warmup ] && busy_any=1
		echo "close_bubbles_$run: exit=$rc log=$OUT/close_bubbles_$run.log" | tee -a "$SUMMARY"
		grep -E '^PERF_SWITCH|^PERF_6B_ENV|^PERF_6B held_3x' "$OUT/close_bubbles_$run.log" | tee -a "$SUMMARY"
		case "$run" in
			off*) offs="${offs:+$offs,}$OUT/close_bubbles_$run.csv" ;;
			on*) ons="${ons:+$ons,}$OUT/close_bubbles_$run.csv" ;;
		esac
	done
	ab_gate close_bubbles "$offs" "$ons" "$busy_any"
	[ "$grc" = 5 ] && echo "PERF_6D_RESULT NOISY close_bubbles: a busy machine in its runs (Mac estimate). Not a PASS" \
		| tee -a "$SUMMARY"
}

worst=0
ran=""
na=""
noisy=""
for mode in $MODES; do
	grc=0
	case "$mode" in
		hand|assist) run_feed_mode "$mode" ;;
		stream) run_stream ;;
		close_bubbles) run_close_bubbles ;;
		*) echo "PERF_6D_RESULT ERROR unknown mode $mode (hand, assist, stream, close_bubbles)" | tee -a "$SUMMARY"
			grc=2 ;;
	esac
	if [ "$grc" = 3 ] || [ "$grc" = 4 ]; then
		na="${na:+$na, }$mode ($([ "$grc" = 3 ] && echo "not available yet" || echo "inconclusive"))"
		continue
	fi
	if [ "$grc" = 5 ]; then
		noisy="${noisy:+$noisy, }$mode"
		continue
	fi
	ran="${ran:+$ran, }$mode"
	worst=$(worse "$grc" "$worst")
done
echo "PERF_6D_MACHINE $BUSY_RUNS of $RUNS windowed runs on a busy machine (D-135; Mac estimate)" | tee -a "$SUMMARY"
if [ -n "$noisy" ] && [ "$worst" = 0 ]; then
	echo "PERF_6D_RESULT NOISY $noisy: no trusted verdict on a busy machine (D-135)${ran:+; PASS $ran}${na:+; NO VERDICT: $na} (Mac estimate). Not a PASS: rerun on a quiet Mac. The iPhone is the gate (OD-65)" \
		| tee -a "$SUMMARY"
	exit 3
fi
case "$worst" in
	0)
		if [ -z "$na" ]; then
			echo "PERF_6D_RESULT PASS all modes (Mac estimate)" | tee -a "$SUMMARY"
		elif [ -n "$ran" ]; then
			echo "PERF_6D_RESULT PASS $ran; NO VERDICT: $na (Mac estimate)" | tee -a "$SUMMARY"
			worst=3
		else
			echo "PERF_6D_RESULT NO VERDICT: $na (Mac estimate)" | tee -a "$SUMMARY"
			worst=3
		fi ;;
	1) echo "PERF_6D_RESULT FAIL (Mac estimate), see $OUT" | tee -a "$SUMMARY" ;;
	*) echo "PERF_6D_RESULT ERROR, see $OUT" | tee -a "$SUMMARY" ;;
esac
exit "$worst"
