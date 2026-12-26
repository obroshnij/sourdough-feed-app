#!/usr/bin/env bash
# The one command that says whether a branch is green. Owner: qa-engineer.
# Contract: docs/test-plan.md §1 (R-0 to R-9) and architecture.md §12.
#
#   tests/run.sh                    lints, then --import, then every tests/**/test_*.gd, then the export lint
#   tests/run.sh -- --filter=save   arguments after -- go to tests/run_tests.gd (R-7)
#   tests/run.sh --strict           a skipped test or lint counts as a failure, and the export lint also checks
#                                   the baked iOS pack (a Godot window opens for about 20 s; phase exit gate)
#   tests/run.sh --selftest         prove the runner catches every known false pass (R-9)
#
# Environment: GODOT (engine binary), RUN_TIMEOUT_S (outer timeout per Godot call, default 1200). History:
# 300 until the Phase 3 exit (suite about 210 s on the Mac), then 600. On 2026-12-05 the suite took 619 s and
# 632 s on the Mac (703 tests), so 600 killed healthy runs mid-suite; 1200 keeps about 2x headroom (R-6).
# RUN_SHARDS (default 4, OD-57, Phase 7): without --filter, tests/perf/ runs alone first (R-2), then the other
# files run in RUN_SHARDS Godot processes at once, each with its own user:// folder; RUN_SHARDS=1 runs them in one
# process as before. Most of the suite waits on frame caps and timers, not the CPU, so shards cut the wall time.
# GODOT_WINDOW_LOCK: a mkdir lock the strict export lint waits for before its window (check_export_licenses.py).
# Exit 0 only when every step passed. The last line is always "RUN: PASS ..." or "RUN: FAIL ...".
# Written for the bash 3.2 that ships with macOS.

set -u

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
GODOT="${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}"
# The license lint (tools/qa/check_export_licenses.py) runs the same engine through this variable.
export GODOT
RUN_TIMEOUT_S="${RUN_TIMEOUT_S:-1200}"
RUN_SHARDS="${RUN_SHARDS:-4}"
RESULT_RE='^RESULT: ([0-9]+) passed, ([0-9]+) failed, ([0-9]+) skipped$'
# The engine's exit report (leaks), which 4.7.2 can print on stdout after RESULT, for example "ERROR: 39 RID
# allocations of type ... were leaked at exit.". runner_last_line skips it, so it never hides RESULT; the leak
# guard judges it instead. Any other line after RESULT still fails the run (case r6_output_after_result).
EXIT_REPORT_RE='leaked at exit|still in use at exit|in use exist at exit|^[[:space:]]+at: '
# Set when the first --import crashed and the retry succeeded. Shown on the RUN line, never hidden.
IMPORT_NOTE=""
# Set when tests/perf/ failed and its one retry passed (OD-39). Shown on the RUN line, never hidden.
PERF_NOTE=""

MODE=main
STRICT="${RUN_STRICT:-0}"
RUNNER_ARGS=()
while [ $# -gt 0 ]; do
  case "$1" in
    --selftest) MODE=selftest ;;
    --strict) STRICT=1 ;;
    --) shift; RUNNER_ARGS=("$@"); break ;;
    -h|--help) sed -n '2,19p' "$0"; exit 0 ;;
    *) echo "run.sh: unknown option $1 (see --help)"; echo "RUN: FAIL bad arguments"; exit 2 ;;
  esac
  shift
done

WORK="$(mktemp -d "${TMPDIR:-/tmp}/sourdough_run.XXXXXX")"
trap 'rm -rf "$WORK"' EXIT

# QA-P6-48: each checkout gets its own user:// folder. Every worktree has the same project name, so runs in
# different worktrees at the same time wrote into one user:// and read each other's saves. On macOS Godot puts
# user:// under $HOME/Library/Application Support (it ignores XDG_DATA_HOME there, checked on 4.7.2), so every
# Godot that run.sh starts sees HOME as .godot/qa_home in this checkout (git ignores .godot/). Its Godot folder
# links each entry of the real one (editor settings, export templates and so on), except app_userdata. Elsewhere
# XDG_DATA_HOME does the same job. Child processes (the kill tests' children) inherit it. No tracked file
# changes, and the game's real user:// is never touched. Only Godot's own calls get it; the lints keep HOME.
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

# Makes a Godot data folder (default: the checkout's, QA_DATA) and refreshes its links. An entry Godot already made
# there for real is kept as it is.
qa_home_setup() {
  local data="${1:-$QA_DATA}" entry name
  mkdir -p "$data/app_userdata" || return 1
  [ -d "$QA_REAL_DATA" ] || return 0
  for entry in "$QA_REAL_DATA"/*; do
    [ -e "$entry" ] || continue
    name="$(basename "$entry")"
    [ "$name" = app_userdata ] && continue
    [ -e "$data/$name" ] && [ ! -L "$data/$name" ] && continue
    ln -sfn "$entry" "$data/$name" || return 1
  done
}

# OD-57: shard I's home (its own user://, like QA_HOME's), and the env line and data folder that go with it.
shard_home() { echo "$ROOT/.godot/qa_home_s$1"; }
shard_env() {
  if [ "$(uname -s)" = Darwin ]; then echo "HOME=$(shard_home "$1")"; else echo "XDG_DATA_HOME=$(shard_home "$1")/share"; fi
}
shard_data() {
  if [ "$(uname -s)" = Darwin ]; then echo "$(shard_home "$1")/Library/Application Support/Godot"
  else echo "$(shard_home "$1")/share/godot"; fi
}
if ! qa_home_setup; then
  echo "FAIL run.sh could not make this checkout's user:// folder in $QA_DATA"
  echo "RUN: FAIL no user:// folder for this checkout (QA-P6-48)"
  exit 1
fi

# The runner's own last line in FILE, past the engine's exit report (EXIT_REPORT_RE).
runner_last_line() {
  grep -vE "$EXIT_REPORT_RE" "$1" | tail -n 1 | tr -d '\r'
}

# Runs Godot with an outer alarm. SIGALRM survives exec, so a hang exits 142 (R-6).
# Never use --quit-after as a watchdog: it exits 0 on a hang.
godot_timed() {
  local limit="$1"; shift
  env "${GODOT_ENV:-$QA_ENV}" perl -e '$t = shift @ARGV; alarm $t; exec @ARGV or die "run.sh: cannot exec $ARGV[0]: $!\n"' \
    "$limit" "$GODOT" "$@"
}

# True when an --import exit code means the engine died by a signal: 129 to 159, except our own
# timeout (142, SIGALRM) and a person stopping the run (130 SIGINT, 143 SIGTERM).
import_crashed() {
  local code="$1"
  [ "$code" -ge 129 ] && [ "$code" -le 159 ] && [ "$code" -ne 142 ] && [ "$code" -ne 130 ] && [ "$code" -ne 143 ]
}

# Copies a crashed import's log where it outlives the run (build/ is gitignored) and prints the path.
# CRASH_LOG_DIR overrides the folder (the self-test cases point it into the work folder).
keep_crash_log() {
  local dest_dir="${CRASH_LOG_DIR:-$ROOT/build/logs}" dest
  mkdir -p "$dest_dir"
  dest="$dest_dir/import_crash_$(date +%Y%m%d_%H%M%S)_$$.txt"
  cp "$1" "$dest"
  echo "$dest"
}

# True when every failure in the runner output OUT (N of them, from its RESULT line) is a test in
# tests/perf/. Any other failure means no retry: the run has failed for a reason load can't explain.
only_perf_failed() {
  local out="$1" n="$2" all perf
  all="$(grep -c '^FAIL ' "$out")"
  perf="$(grep -c '^FAIL res://tests/perf/' "$out")"
  [ "$perf" -gt 0 ] && [ "$perf" -eq "$all" ] && [ "$perf" -eq "$n" ]
}

# OD-39 (director, 2026-11-27), on the same terms as R-0's import retry: heavy load from other processes
# can push even the fastest of 7 timed runs over budget with no code change (test-plan §7). When the only
# failures are in tests/perf/, run tests/perf/ once more in a fresh process (where R-2 already runs it
# first). Both runs print. A pass replaces the perf results and sets PERF_NOTE for the RUN line; a second
# failure fails the gate. Updates SUITE_P, SUITE_F, SUITE_S. Returns 0 when the retry passed.
retry_perf() {
  local dir="$1" quiet="$2" limit="$3" out="$4"
  local rout="$WORK/perf_retry_out.txt" rerr="$WORK/perf_retry_err.txt" code line pp pf ps
  pp="$(grep -c '^PASS res://tests/perf/' "$out")"
  pf="$(grep -c '^FAIL res://tests/perf/' "$out")"
  ps="$(grep -c '^SKIP res://tests/perf/' "$out")"
  echo "WARN $pf timed test(s) in tests/perf/ failed; retrying only tests/perf/ once in a fresh process (OD-39)"
  if [ "$quiet" = 1 ]; then
    godot_timed "$limit" --headless --path "$dir" -s res://tests/run_tests.gd -- --filter=res://tests/perf/ \
      >"$rout" 2>"$rerr"
    code=$?
    cat "$rout" "$rerr"
  else
    godot_timed "$limit" --headless --path "$dir" -s res://tests/run_tests.gd -- --filter=res://tests/perf/ \
      2>"$rerr" | tee "$rout"
    code=${PIPESTATUS[0]}
    cat "$rerr" >&2
  fi
  line="$(runner_last_line "$rout")"
  if [ $code -eq 0 ] && [[ "$line" =~ $RESULT_RE ]] && [ "${BASH_REMATCH[2]}" -eq 0 ] \
      && [ "${BASH_REMATCH[1]}" -gt 0 ]; then
    SUITE_P=$((SUITE_P - pp + ${BASH_REMATCH[1]}))
    SUITE_F=$((SUITE_F - pf))
    SUITE_S=$((SUITE_S - ps + ${BASH_REMATCH[3]}))
    PERF_NOTE="perf retried after load"
    echo "PASS tests/perf/ on the retry ($line): perf retried after load"
    return 0
  fi
  echo "FAIL tests/perf/ failed again on the retry (exit $code): $line"
  return 1
}

# run_suite DIR IMPORT(1|0) QUIET(1|0) LIMIT [runner args...]
# Imports DIR (R-0), runs its tests/run_tests.gd, and judges the result (R-6).
# Sets SUITE_P, SUITE_F, SUITE_S. Returns 0 pass, 1 fail, 2 skipped (no project.godot).
run_suite() {
  local dir="$1" do_import="$2" quiet="$3" limit="$4"; shift 4
  local out="$WORK/suite_out.txt" err="$WORK/suite_err.txt" code line
  SUITE_P=0; SUITE_F=0; SUITE_S=0
  rm -f "$out" "$err" "$WORK/perf_retry_out.txt" "$WORK/perf_retry_err.txt"
  if [ ! -f "$dir/project.godot" ]; then
    echo "SKIP godot: no project.godot in $dir (it arrives with T1's contracts commit)"
    return 2
  fi
  if [ "$do_import" = 1 ]; then
    godot_timed "$limit" --headless --path "$dir" --import >"$WORK/import.txt" 2>&1
    code=$?
    if import_crashed "$code"; then
      # An engine crash, not our code: 4.7.2 once aborted in a worker thread on a fresh clone's first
      # import (libmalloc double free, test-plan §1). Retry once, keep the first log, and say so.
      local first_log
      first_log="$(keep_crash_log "$WORK/import.txt")"
      echo "WARN godot --import crashed (signal $((code - 128)), exit $code), retrying once. First log: $first_log"
      tail -n 30 "$WORK/import.txt" | sed 's/^/    /'
      IMPORT_NOTE="import retried after signal $((code - 128))"
      godot_timed "$limit" --headless --path "$dir" --import >"$WORK/import.txt" 2>&1
      code=$?
      if import_crashed "$code"; then
        echo "FAIL godot --import crashed again (signal $((code - 128)), exit $code)"
        tail -n 30 "$WORK/import.txt"
        return 1
      fi
    fi
    if [ $code -ne 0 ]; then
      [ $code -eq 142 ] && echo "TIMEOUT: --import killed after ${limit} s" \
                        || echo "FAIL godot --import exited $code"
      tail -n 30 "$WORK/import.txt"
      return 1
    fi
  fi
  if [ "$quiet" = 1 ]; then
    godot_timed "$limit" --headless --path "$dir" -s res://tests/run_tests.gd -- "$@" >"$out" 2>"$err"
    code=$?
    cat "$out" "$err"
  else
    # stderr goes to a file (and is printed after the run) so the leak guard below can read it.
    godot_timed "$limit" --headless --path "$dir" -s res://tests/run_tests.gd -- "$@" 2>"$err" | tee "$out"
    code=${PIPESTATUS[0]}
    cat "$err" >&2
  fi
  judge_run "$out" "$err" "$code" "$limit" "$dir" "$quiet"
}

# judge_run OUT ERR CODE LIMIT [DIR QUIET]: R-6's verdict on one runner process from its stdout and stderr files
# and exit code. With DIR, a run whose only failures are in tests/perf/ gets OD-39's one retry. Sets SUITE_P,
# SUITE_F, SUITE_S. Returns 0 pass, 1 fail.
judge_run() {
  local out="$1" err="$2" code="$3" limit="$4" dir="${5:-}" quiet="${6:-1}" line
  SUITE_P=0; SUITE_F=0; SUITE_S=0
  line="$(runner_last_line "$out")"
  if [ $code -eq 142 ]; then
    echo "TIMEOUT: the runner was killed after ${limit} s (a hang, or a runtime error in _init)"
    return 1
  fi
  if [[ ! "$line" =~ $RESULT_RE ]]; then
    echo "FAIL no RESULT line at the end of the output (exit $code): the runner did not finish, or failed to parse"
    return 1
  fi
  SUITE_P="${BASH_REMATCH[1]}"; SUITE_F="${BASH_REMATCH[2]}"; SUITE_S="${BASH_REMATCH[3]}"
  if [ -n "$dir" ] && [ "$SUITE_F" -gt 0 ] && [ $code -eq 1 ] && only_perf_failed "$out" "$SUITE_F"; then
    retry_perf "$dir" "$quiet" "$limit" "$out" && code=0
  fi
  if [ "$SUITE_F" -gt 0 ] || [ $code -ne 0 ]; then
    [ $code -eq 0 ] && echo "FAIL the runner exited 0 but reported $SUITE_F failures"
    [ "$SUITE_F" -eq 0 ] && echo "FAIL the runner exited $code but reported 0 failures"
    return 1
  fi
  if [ "$SUITE_P" -eq 0 ]; then
    echo "FAIL no test passed: an empty run is a failure"
    return 1
  fi
  # Leak guard (D-063, OD-34): Godot reports leaks only at exit, after RESULT, on stderr and sometimes stdout
  # (the DummyTexture RID line). Under --strict any
  # "leaked at exit" or "still in use at exit" line fails the run, so a new leak shows in the commit that
  # adds it. Without --strict it is a WARN.
  local leaks retry_out="" retry_err=""
  [ -n "$dir" ] && { retry_out="$WORK/perf_retry_out.txt"; retry_err="$WORK/perf_retry_err.txt"; }
  leaks="$(cat "$out" "$err" $retry_out $retry_err 2>/dev/null \
    | grep -E 'leaked at exit|still in use at exit' | head -n 3 | tr '\n' ' ')"
  if [ -n "$leaks" ]; then
    if [ "${CASE_STRICT:-$STRICT}" = 1 ]; then
      echo "FAIL leaked at exit under --strict (D-063): $leaks"
      return 1
    fi
    echo "WARN leaked at exit (this fails --strict, D-063): $leaks"
  fi
  return 0
}

# run_sharded DIR N [runner args...] (OD-57): imports and runs tests/perf/ alone in a fresh process (R-2, with OD-39's
# retry), then the other files in N runner processes at once (--shard=i/N), each with its own user:// folder, and
# judges each process as run_suite does. Prints each shard's output when all are done, then the slowest tests of
# the whole run. Sets SUITE_P, SUITE_F, SUITE_S to the sums. Returns 0 when every process passed.
run_sharded() {
  local dir="$1" n="$2"; shift 2
  local rc=0 p=0 f=0 s=0 i started now code
  started=$(date +%s)
  echo "-- tests/perf/ alone, then $n shards at once (RUN_SHARDS, OD-57)"
  run_suite "$dir" 1 0 "$RUN_TIMEOUT_S" --filter=res://tests/perf/ "$@" || rc=1
  p=$SUITE_P; f=$SUITE_F; s=$SUITE_S
  for i in $(seq 1 "$n"); do
    if ! qa_home_setup "$(shard_data "$i")"; then
      echo "FAIL run.sh could not make shard $i's user:// folder in $(shard_data "$i")"; return 1
    fi
  done
  for i in $(seq 1 "$n"); do
    (
      GODOT_ENV="$(shard_env "$i")"
      t0=$(date +%s)
      godot_timed "$RUN_TIMEOUT_S" --headless --path "$dir" -s res://tests/run_tests.gd -- --shard="$i/$n" "$@" \
        >"$WORK/shard_$i.out" 2>"$WORK/shard_$i.err"
      echo "$? $(( $(date +%s) - t0 ))" >"$WORK/shard_$i.code"
    ) &
  done
  wait
  for i in $(seq 1 "$n"); do
    read -r code secs <"$WORK/shard_$i.code"
    echo "-- shard $i of $n (user:// in $(shard_data "$i")/app_userdata, ${secs} s)"
    cat "$WORK/shard_$i.out"
    cat "$WORK/shard_$i.err" >&2
    judge_run "$WORK/shard_$i.out" "$WORK/shard_$i.err" "$code" "$RUN_TIMEOUT_S" || rc=1
    p=$((p + SUITE_P)); f=$((f + SUITE_F)); s=$((s + SUITE_S))
  done
  now=$(date +%s)
  echo "SLOWEST tests of the whole run (ms, from each PASS line):"
  cat "$WORK/suite_out.txt" "$WORK"/shard_*.out 2>/dev/null \
    | sed -nE 's/^PASS (res:[^ ]+) \([0-9]+ checks\) in ([0-9]+) ms$/\2 \1/p' | sort -rn | head -n 10 \
    | sed 's/^/    /'
  echo "SHARDS: perf alone, then $n shards; $p passed, $f failed, $s skipped in $((now - started)) s wall"
  SUITE_P=$p; SUITE_F=$f; SUITE_S=$s
  return $rc
}

# ------------------------------------------------------------------ lints (python, repo root)

LINT_P=0; LINT_F=0; LINT_S=0

# run_lint NAME SCRIPT_REL ARGS...: runs a python3 tool from the repo root, exit 0 = pass.
run_lint() {
  local name="$1" script="$2"; shift 2
  local log="$WORK/lint_$name.txt" code
  if ! command -v python3 >/dev/null 2>&1; then
    echo "SKIP lint $name: python3 not found"; LINT_S=$((LINT_S + 1)); return
  fi
  if [ ! -f "$ROOT/$script" ]; then
    echo "FAIL lint $name: $script is missing"; LINT_F=$((LINT_F + 1)); return
  fi
  (cd "$ROOT" && python3 -I "$script" "$@") >"$log" 2>&1
  code=$?
  if [ $code -eq 0 ]; then
    echo "PASS lint $name: $(tail -n 1 "$log")"; LINT_P=$((LINT_P + 1))
  else
    echo "FAIL lint $name: python3 -I $script $* exited $code"; sed 's/^/    /' "$log"
    LINT_F=$((LINT_F + 1))
  fi
}

# The committed DIFF-01 traces must equal a fresh run of the reference model. Catches a
# sim.py change that nobody regenerated the traces for (test-plan §2.2). The same goes for
# QA's free-feed table (tests/golden/free_feed_ref.json, test-plan §3C.10), which
# tools/qa/free_feed_ref.py writes from sim.py's notes, hydration and dry factor.
lint_golden_fresh() {
  local fresh="$WORK/fresh_traces" committed="$ROOT/tests/golden/reference_traces"
  local table="$WORK/free_feed_ref.json" committed_table="$ROOT/tests/golden/free_feed_ref.json"
  if ! command -v python3 >/dev/null 2>&1; then
    echo "SKIP lint golden-fresh: python3 not found"; LINT_S=$((LINT_S + 1)); return
  fi
  if (cd "$ROOT" && python3 -I tools/sim-reference/sim.py trace "$fresh") >"$WORK/golden.txt" 2>&1 \
      && diff -rq "$fresh" "$committed" >"$WORK/golden_diff.txt" 2>&1 \
      && (cd "$ROOT" && python3 -I tools/qa/free_feed_ref.py "$table") >>"$WORK/golden.txt" 2>&1 \
      && cmp "$table" "$committed_table" >>"$WORK/golden_diff.txt" 2>&1; then
    echo "PASS lint golden-fresh: tests/golden/reference_traces and free_feed_ref.json equal a fresh sim.py run"
    LINT_P=$((LINT_P + 1))
  else
    echo "FAIL lint golden-fresh: tests/golden/reference_traces or free_feed_ref.json differs from a fresh run of" \
      "python3 -I tools/sim-reference/sim.py trace or python3 -I tools/qa/free_feed_ref.py"
    sed 's/^/    /' "$WORK/golden.txt" "$WORK/golden_diff.txt" | tail -n 30
    LINT_F=$((LINT_F + 1))
  fi
}

# AC-22.1 to AC-22.3 (OD-38): sound-designer's offline check of assets/audio (files, peaks, loudness,
# edges, the 2 MB budget). It needs numpy. Since D-082 the set is WAV only, so ffmpeg is no longer required
# here (OD-55): verify_audio.py still exits non-zero by itself if an Ogg comes back and ffmpeg is missing.
# A missing tool FAILS this lint, never skips it (director, 2026-11-27). The first python3 on PATH that can import numpy in -I mode
# runs it: on this Mac /usr/bin/python3 (3.9) has no numpy and /opt/homebrew/bin/python3 does.
lint_audio() {
  local script="art/audio/scripts/verify_audio.py" log="$WORK/lint_audio.txt" py="" cand code
  if [ ! -f "$ROOT/$script" ]; then
    echo "FAIL lint audio: $script is missing"; LINT_F=$((LINT_F + 1)); return
  fi
  for cand in $(which -a python3 2>/dev/null); do
    if "$cand" -I -c 'import numpy' >/dev/null 2>&1; then py="$cand"; break; fi
  done
  if [ -z "$py" ]; then
    echo "FAIL lint audio: no python3 on PATH can import numpy in -I mode (verify_audio.py needs it)"
    LINT_F=$((LINT_F + 1)); return
  fi
  (cd "$ROOT" && "$py" -I "$script") >"$log" 2>&1
  code=$?
  if [ $code -eq 0 ]; then
    echo "PASS lint audio: $(tail -n 1 "$log") ($py)"; LINT_P=$((LINT_P + 1))
  else
    echo "FAIL lint audio: $py -I $script exited $code"; sed 's/^/    /' "$log" | tail -n 40
    LINT_F=$((LINT_F + 1))
  fi
}

# ------------------------------------------------------------------ self-test (R-9)
#
# Each tests/runner_selftest/cases/<case>/ holds:
#   expect           "pass" or "fail": what run.sh must conclude
#   expect_output    optional, one fixed string per line that must appear in the output,
#                    so a case can't "fail" for the wrong reason
#   no_control       optional: don't add runner_selftest/test_control.gd (a passing test)
#   project/         files copied over a fresh project (base_project.godot as project.godot,
#                    plus the real tests/run_tests.gd and tests/lib/), so it can override them
#   include          optional, repo-relative paths copied into the project (for example a lint)
#   dot_godot/       optional, copied to .godot/ (a stale cache)
#   args, env        optional runner args (one per line) and KEY=VALUE lines for the run
#   timeout          optional outer timeout in seconds (default 60)
#   without_import   optional "pass" or "fail": the outcome when R-0's --import is skipped.
#                    Proves the import step is what makes the case come out right.

selftest_case() {
  local case_dir="$1" do_import="$2" expect="$3"
  local name proj limit log rc got
  name="$(basename "$case_dir")"
  proj="$WORK/case_${name}_$do_import"
  log="$WORK/case_${name}_$do_import.log"
  rm -rf "$proj"; mkdir -p "$proj/tests"
  cp "$ROOT/tests/runner_selftest/base_project.godot" "$proj/project.godot"
  cp "$ROOT/tests/run_tests.gd" "$proj/tests/"
  cp -R "$ROOT/tests/lib" "$proj/tests/lib"
  [ -f "$case_dir/no_control" ] || cp "$ROOT/tests/runner_selftest/test_control.gd" "$proj/tests/"
  if [ -f "$case_dir/include" ]; then
    while IFS= read -r rel || [ -n "$rel" ]; do
      [ -z "$rel" ] && continue
      mkdir -p "$proj/$(dirname "$rel")"; cp -R "$ROOT/$rel" "$proj/$rel"
    done <"$case_dir/include"
  fi
  [ -d "$case_dir/project" ] && cp -R "$case_dir/project/." "$proj/"
  [ -d "$case_dir/dot_godot" ] && cp -R "$case_dir/dot_godot" "$proj/.godot"
  limit=60; [ -f "$case_dir/timeout" ] && limit="$(tr -d ' \n' <"$case_dir/timeout")"
  (
    [ -f "$case_dir/env" ] && { set -a; . "$case_dir/env"; set +a; }
    CASE_STRICT="${RUN_STRICT:-0}"
    args=()
    if [ -f "$case_dir/args" ]; then
      while IFS= read -r a || [ -n "$a" ]; do [ -n "$a" ] && args+=("$a"); done <"$case_dir/args"
    fi
    run_suite "$proj" "$do_import" 1 "$limit" ${args[@]+"${args[@]}"}
    rc=$?
    if [ $rc -eq 0 ] && [ "${RUN_STRICT:-0}" = 1 ] && [ "$SUITE_S" -gt 0 ]; then
      echo "FAIL strict: $SUITE_S skipped"; rc=1
    fi
    exit $rc
  ) >"$log" 2>&1
  rc=$?
  got=fail; [ $rc -eq 0 ] && got=pass
  if [ "$got" != "$expect" ]; then
    echo "  WRONG $name (import=$do_import): expected run.sh to $expect, it said $got"
    sed 's/^/      /' "$log" | tail -n 25
    return 1
  fi
  if [ "$do_import" = 1 ] && [ -f "$case_dir/expect_output" ]; then
    while IFS= read -r want || [ -n "$want" ]; do
      [ -z "$want" ] && continue
      if ! grep -qF -- "$want" "$log"; then
        echo "  WRONG $name: $got as expected, but the output lacks: $want"
        sed 's/^/      /' "$log" | tail -n 25
        return 1
      fi
    done <"$case_dir/expect_output"
  fi
  return 0
}

run_selftest() {
  local ok=0 bad=0 case_dir name expect
  echo "Runner self-test: each case is a throwaway project run through run.sh's own judge."
  for case_dir in "$ROOT"/tests/runner_selftest/cases/*/; do
    case_dir="${case_dir%/}"; name="$(basename "$case_dir")"
    expect="$(tr -d ' \n' <"$case_dir/expect")"
    if selftest_case "$case_dir" 1 "$expect"; then
      if [ -f "$case_dir/without_import" ] \
          && ! selftest_case "$case_dir" 0 "$(tr -d ' \n' <"$case_dir/without_import")"; then
        bad=$((bad + 1)); continue
      fi
      local note=""; [ -f "$case_dir/without_import" ] && note=", and $(tr -d ' \n' <"$case_dir/without_import") without --import"
      echo "  ok    $name: run.sh said $expect$note"
      ok=$((ok + 1))
    else
      bad=$((bad + 1))
    fi
  done
  if [ $bad -eq 0 ] && [ $ok -gt 0 ]; then
    echo "RUN: PASS selftest: $ok of $ok cases came out as expected"
    return 0
  fi
  echo "RUN: FAIL selftest: $bad of $((ok + bad)) cases came out wrong"
  return 1
}

# ------------------------------------------------------------------ main

if [ "$MODE" = selftest ]; then
  run_selftest
  exit $?
fi

echo "== lints"
run_lint copy tools/i18n/check_copy.py .
run_lint catalog tools/i18n/build_catalog.py . --check
run_lint sim-vectors tools/sim-reference/sim.py vectors
# AC-01.1 and D-031: the jar GLB's node contract and triangle budgets (art's checker, about 0.02 s).
run_lint glb art/blender/scripts/verify_glb.py assets/3d/jar_v0.glb
lint_golden_fresh
lint_audio

# OD-57: shard unless the run is filtered or updates goldens (those stay one process, as before).
SHARD_OK=1
for a in ${RUNNER_ARGS[@]+"${RUNNER_ARGS[@]}"}; do
  case "$a" in --filter=*|--update-golden|--shard=*) SHARD_OK=0 ;; esac
done
if [ "$SHARD_OK" = 1 ] && [ "$RUN_SHARDS" -gt 1 ] 2>/dev/null; then
  echo "== godot tests (user:// in $QA_DATA/app_userdata for tests/perf/, one folder per shard, QA-P6-48)"
  run_sharded "$ROOT" "$RUN_SHARDS" ${RUNNER_ARGS[@]+"${RUNNER_ARGS[@]}"}
else
  echo "== godot tests (user:// in $QA_DATA/app_userdata, QA-P6-48)"
  run_suite "$ROOT" 1 0 "$RUN_TIMEOUT_S" ${RUNNER_ARGS[@]+"${RUNNER_ARGS[@]}"}
fi
SUITE_RC=$?

# AC-29.3, OD-49 (approved in D-078): every font OFL text and third-party LICENSE ships, byte for byte, in
# both iOS presets' exported pack (SIL OFL 1.1, condition 2). It exports with Godot, so it runs after the
# suite's --import. About 5 s on the Mac.
echo "== export lint"
if [ "$STRICT" = 1 ]; then
  run_lint licenses tools/qa/check_export_licenses.py --baked
else
  run_lint licenses tools/qa/check_export_licenses.py
fi

STATUS=PASS
GODOT_SUMMARY="godot $SUITE_P passed, $SUITE_F failed, $SUITE_S skipped"
[ $SUITE_RC -eq 2 ] && GODOT_SUMMARY="godot SKIPPED (no project.godot)"
[ $SUITE_RC -eq 1 ] && STATUS=FAIL
[ $LINT_F -gt 0 ] && STATUS=FAIL
if [ "$STRICT" = 1 ] && [ $((SUITE_S + LINT_S)) -gt 0 -o $SUITE_RC -eq 2 ]; then
  echo "FAIL --strict: skips are failures"; STATUS=FAIL
fi
RUN_NOTE=""
[ -n "$IMPORT_NOTE" ] && RUN_NOTE="; $IMPORT_NOTE"
[ -n "$PERF_NOTE" ] && RUN_NOTE="$RUN_NOTE; $PERF_NOTE"
echo "RUN: $STATUS ($GODOT_SUMMARY; lints $LINT_P passed, $LINT_F failed, $LINT_S skipped$RUN_NOTE)"
[ "$STATUS" = PASS ]
