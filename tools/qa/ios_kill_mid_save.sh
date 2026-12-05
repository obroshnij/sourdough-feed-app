#!/bin/bash
# Kill the app mid-save on the iPhone, repeatably (QA, Phase 5, test-plan MAN-P5.4 and AC-31.6).
#
#   tools/qa/ios_kill_mid_save.sh [--rounds=20]        # on the paired iPhone, over USB or Wi-Fi
#   tools/qa/ios_kill_mid_save.sh --mac [--rounds=20]  # the same loop against a local Godot (Mac estimate)
#   tools/qa/ios_kill_mid_save.sh --help
#
# Needs a debug build with T1's hook `--qa-save-loop` installed (tools/build/export_ios_device.sh --run).
# The hook saves in a tight loop to its own folder, user://saves_qa_kill, never the real save, and prints:
#   QA_KILL_SAVE loaded ok=<true|false> source=<file|none> count=<n> quarantined=<n>   (once, at boot)
#   QA_KILL_SAVE saving                                                              (once, loop started)
#   QA_KILL_SAVE saved <count>                                                       (every 50 saves)
# Each round: launch with the hook, wait for "saving", wait a random 0.3 to 3 s, SIGKILL the app
# (`devicectl device process terminate --kill`), copy the folder to the Mac (`devicectl device copy from
# --domain-type appDataContainer`), and check the files with tools/qa/save_file_check.py: a file must win the
# load order with nothing bad ahead of it, and its count must be at least the last "saved" count seen.
# The next launch's "loaded" line must then match that prediction exactly (ok=true, same source and count,
# quarantined=0). One last launch checks the last round. A free (Personal Team) build is enough: launch,
# terminate and the app container copy work on any development-signed app.
#
# Settings (environment, or IOS_DEVICE and IOS_BUNDLE_ID in tools/build/local.env): IOS_DEVICE (default: the
# first paired physical iPhone), IOS_BUNDLE_ID (default io.github.obroshnij.sourdough.dev), GODOT (for --mac).
# Identifiers are masked in the output. Raw logs and copied files go to build/qa/kill/ (gitignored).
# Exit codes: 0 every round passed, 1 a round failed, 2 bad usage or setup, 4 the hook is missing in this build.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
GODOT="${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}"
LOCAL_ENV="$ROOT/tools/build/local.env"
ROUNDS=20
MODE=device
MIN_MS=300
MAX_MS=3000
for a in "$@"; do
	case "$a" in
	--rounds=*) ROUNDS="${a#--rounds=}" ;;
	--mac) MODE=mac ;;
	--help | -h) sed -n '2,25p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
	*) echo "ERROR: unknown option '$a'. Use --rounds=N, --mac or --help."; exit 2 ;;
	esac
done
[[ "$ROUNDS" =~ ^[0-9]+$ && "$ROUNDS" -ge 1 ]] || { echo "ERROR: --rounds must be a whole number of 1 or more."; exit 2; }
RUN_DIR="$ROOT/build/qa/kill/$(date +%Y%m%d-%H%M%S)-$MODE"
mkdir -p "$RUN_DIR"
CHECK="$ROOT/tools/qa/save_file_check.py"

nap() { perl -e "select(undef, undef, undef, $1)"; }
mask() {
	local s="${1:-}" k
	[[ -n "$s" ]] || { printf '(none)'; return; }
	k=$(( ${#s} / 3 )); (( k > 3 )) && k=3; (( k < 1 )) && k=1
	printf '%s…' "${s:0:$k}"
}
# Waits up to $2 s for a line matching $1 (extended regex) in file $3, and prints the first match.
wait_line() {
	local re="$1" limit="$2" file="$3" end=$(( $(date +%s) + $2 ))
	while [[ $(date +%s) -le $end ]]; do
		if grep -m1 -E "$re" "$file" 2>/dev/null; then return 0; fi
		nap 0.1
	done
	return 1
}

# ---------- target ----------
DEV_UDID="" LABEL="" BUNDLE="" DEVICECTL=""
if [[ "$MODE" == device ]]; then
	if [[ -f "$LOCAL_ENV" ]]; then
		while IFS='=' read -r key value || [[ -n "$key" ]]; do
			key="$(printf '%s' "$key" | tr -d '[:space:]')"
			case "$key" in IOS_DEVICE | IOS_BUNDLE_ID) ;; *) continue ;; esac
			value="$(printf '%s' "${value:-}" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//' -e 's/^"\(.*\)"$/\1/')"
			[[ -z "${!key:-}" && -n "$value" ]] && export "$key=$value"
		done <"$LOCAL_ENV"
	fi
	BUNDLE="${IOS_BUNDLE_ID:-io.github.obroshnij.sourdough.dev}"
	DEVICECTL="$(xcrun -f devicectl)"
	"$DEVICECTL" list devices --json-output "$RUN_DIR/devices.json" >/dev/null 2>&1 || true
	python3 -I - "$RUN_DIR/devices.json" "${IOS_DEVICE:-}" >"$RUN_DIR/.pick" <<'EOF'
import json, sys
try:
    devs = json.load(open(sys.argv[1]))["result"]["devices"]
except Exception:
    devs = []
want = sys.argv[2]
for d in devs:
    hw, dp = d.get("hardwareProperties", {}), d.get("deviceProperties", {})
    ids = [str(v or "") for v in (hw.get("udid"), d.get("identifier"), dp.get("name"), hw.get("serialNumber"))]
    if (want and want in ids) or (not want and hw.get("reality") == "physical" and hw.get("deviceType") == "iPhone"):
        print("%s\t%s" % (hw.get("udid") or d.get("identifier"), hw.get("marketingName") or hw.get("productType")))
        break
EOF
	IFS=$'\t' read -r DEV_UDID DEV_MODEL <"$RUN_DIR/.pick" || true
	rm -f "$RUN_DIR/.pick"
	[[ -n "$DEV_UDID" ]] || { echo "ERROR: no paired iPhone found (xcrun devicectl list devices). Connect it and unlock it."; exit 2; }
	LABEL="$DEV_MODEL (device)"
	echo "Target: $LABEL, UDID $(mask "$DEV_UDID"), bundle id $BUNDLE. Keep the phone unlocked."
else
	# Without the hook, main.tscn would run the normal game on this Mac's real save, so check the source first.
	# KILL_SELFTEST=1 skips this check, only for running the script against a stand-in engine (GODOT=...).
	if [[ "${KILL_SELFTEST:-}" != 1 ]] && ! grep -rq -- 'qa-save-loop' "$ROOT/src"; then
		echo "HOOK MISSING: src/ has no --qa-save-loop flag yet (T1). Nothing was launched."
		exit 4
	fi
	LABEL="Mac estimate"
	MAC_SAVES="$HOME/Library/Application Support/Godot/app_userdata/Sourdough/saves_qa_kill"
	echo "Target: $LABEL, a headless Godot running main.tscn with --qa-save-loop, folder $MAC_SAVES"
fi

# ---------- one launch: start the app with the hook, stream its log to $1 ----------
APP_PID="" STREAM=""
launch() {
	local log="$1"
	: >"$log"
	if [[ "$MODE" == device ]]; then
		( DEVICECTL_CHILD_OS_ACTIVITY_DT_MODE=YES "$DEVICECTL" device process launch --device "$DEV_UDID" \
			--terminate-existing --console "$BUNDLE" -- -- --qa-save-loop >>"$log" 2>&1 ) &
		STREAM=$!
	else
		"$GODOT" --headless --no-header --path "$ROOT" res://src/main/main.tscn -- --qa-save-loop >>"$log" 2>&1 &
		STREAM=$!
		APP_PID=$STREAM
	fi
}
# SIGKILL the app, then wait for the log stream to end.
kill_app() {
	local log="$1"
	if [[ "$MODE" == device ]]; then
		APP_PID="$(grep -o -E 'Sourdough\[[0-9]+:' "$log" | head -1 | tr -dc '0-9' || true)"
		[[ -n "$APP_PID" ]] || { echo "  no app pid in the console log"; return 1; }
		"$DEVICECTL" device process terminate --device "$DEV_UDID" --pid "$APP_PID" --kill >>"$RUN_DIR/terminate.log" 2>&1 || return 1
	else
		kill -9 "$APP_PID" 2>/dev/null || true
	fi
	for _ in $(seq 1 100); do kill -0 "$STREAM" 2>/dev/null || break; nap 0.1; done
	kill -0 "$STREAM" 2>/dev/null && { kill -KILL "$STREAM" 2>/dev/null || true; }
	wait "$STREAM" 2>/dev/null || true
}
# Copies the hook's folder to $1.
pull() {
	local dest="$1"
	rm -rf "$dest"; mkdir -p "$dest"
	if [[ "$MODE" == mac ]]; then
		cp -p "$MAC_SAVES"/save.* "$dest"/ 2>/dev/null || true
		return 0
	fi
	if [[ -z "${SUBDIR:-}" ]]; then
		"$DEVICECTL" device info files --device "$DEV_UDID" --domain-type appDataContainer --domain-identifier "$BUNDLE" \
			--json-output "$RUN_DIR/files.json" >/dev/null 2>&1 || true
		SUBDIR="$(python3 -I -c '
import json, sys
def walk(x):
    if isinstance(x, dict):
        for v in x.values(): yield from walk(v)
    elif isinstance(x, list):
        for v in x: yield from walk(v)
    elif isinstance(x, str) and x.rstrip("/").endswith("saves_qa_kill/save.json"):
        yield x
try:
    hits = list(walk(json.load(open(sys.argv[1]))))
except Exception:
    hits = []
p = hits[0] if hits else ""
i = p.find("Documents/")
print(p[i:].rsplit("/", 1)[0] if i >= 0 else (p.rsplit("/", 1)[0] if p else ""))
' "$RUN_DIR/files.json")"
		[[ -n "$SUBDIR" ]] || SUBDIR="Documents/saves_qa_kill"
	fi
	for f in save.json save.tmp save.prev; do
		"$DEVICECTL" device copy from --device "$DEV_UDID" --domain-type appDataContainer --domain-identifier "$BUNDLE" \
			--source "$SUBDIR/$f" --destination "$dest/$f" >>"$RUN_DIR/copy.log" 2>&1 || true
	done
}

# ---------- rounds ----------
echo "Rounds: $ROUNDS, kill $MIN_MS to $MAX_MS ms after the loop starts. Logs: ${RUN_DIR#"$ROOT/"}"
fails=0 PRED_SRC="" PRED_COUNT=""
for (( r = 1; r <= ROUNDS + 1; r++ )); do
	log="$RUN_DIR/round_$r.log"
	launch "$log"
	if ! loaded="$(wait_line 'QA_KILL_SAVE loaded ' 90 "$log")"; then
		kill_app "$log" || true
		if grep -q -E "Completed load for: 'res://src/main/main.tscn'|Godot Engine" "$log" && ! grep -q QA_KILL_SAVE "$log"; then
			echo "HOOK MISSING: the app started but printed no QA_KILL_SAVE line. Build a debug build with T1's --qa-save-loop."
			exit 4
		fi
		echo "FAIL round $r: no 'loaded' line within 90 s (log: ${log#"$ROOT/"})"; exit 1
	fi
	ok="$(sed -n 's/.*ok=\([a-z]*\).*/\1/p' <<<"$loaded")"
	src="$(sed -n 's/.*source=\([^ ]*\).*/\1/p' <<<"$loaded")"
	cnt="$(sed -n 's/.*count=\([0-9]*\).*/\1/p' <<<"$loaded")"
	qn="$(sed -n 's/.*quarantined=\([0-9]*\).*/\1/p' <<<"$loaded")"
	verdict="ok"
	if [[ $r -gt 1 ]]; then
		[[ "$ok" == true && "$qn" == 0 && "$src" == "$PRED_SRC" && "$cnt" == "$PRED_COUNT" ]] || verdict="FAIL"
	else
		[[ "$qn" == 0 ]] || verdict="FAIL"
	fi
	echo "$LABEL: round $r loaded ok=$ok source=$src count=$cnt quarantined=$qn (predicted ${PRED_SRC:-first run} ${PRED_COUNT:-}) $verdict"
	[[ "$verdict" == ok ]] || fails=$((fails + 1))
	if [[ $r -gt $ROUNDS ]]; then
		kill_app "$log" || true
		break
	fi
	if ! wait_line 'QA_KILL_SAVE saving' 30 "$log" >/dev/null; then
		kill_app "$log" || true
		echo "FAIL round $r: the save loop never started"; exit 1
	fi
	delay_ms=$(( MIN_MS + RANDOM % (MAX_MS - MIN_MS + 1) ))
	nap "$(printf '%d.%03d' $((delay_ms / 1000)) $((delay_ms % 1000)))"
	kill_app "$log" || { echo "FAIL round $r: could not kill the app"; exit 1; }
	last_saved="$(grep -o -E 'QA_KILL_SAVE saved [0-9]+' "$log" | tail -1 | awk '{print $3}')"
	pull "$RUN_DIR/round_$r"
	out="$(python3 -I "$CHECK" "$RUN_DIR/round_$r")" && rc=0 || rc=$?
	PRED_SRC="$(sed -n 's/^WINNER \([^ ]*\) .*/\1/p' <<<"$out")"
	PRED_COUNT="$(sed -n 's/^WINNER .* count=\([0-9]*\) .*/\1/p' <<<"$out")"
	files="$(grep -v '^WINNER' <<<"$out" | awk '{print $1"="$NF}' | tr '\n' ' ')"
	note="killed after ${delay_ms} ms; last 'saved' line ${last_saved:-none}; files $files"
	if [[ $rc -ne 0 || -z "$PRED_COUNT" ]] || { [[ -n "$last_saved" ]] && (( PRED_COUNT < last_saved )); }; then
		echo "$LABEL: round $r FAIL on the Mac check: $note"
		fails=$((fails + 1))
	else
		echo "$LABEL: round $r killed, Mac check ok: winner $PRED_SRC count $PRED_COUNT; $note"
	fi
done
echo "$LABEL: $ROUNDS kills, $fails failed checks. Logs and copied files: ${RUN_DIR#"$ROOT/"}"
[[ $fails -eq 0 ]] && echo "RESULT: PASS" || { echo "RESULT: FAIL"; exit 1; }
