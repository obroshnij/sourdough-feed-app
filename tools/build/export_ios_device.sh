#!/usr/bin/env bash
# iOS export for the user's iPhone (D-058): Godot project export, Xcode device build, optional install, launch and log.
#
#   tools/build/export_ios_device.sh                # export + signed device build
#   tools/build/export_ios_device.sh --run          # also install on the iPhone, launch it and capture its console log
#   tools/build/export_ios_device.sh --launch-only  # launch the installed app and capture its log (no export, no build)
#   tools/build/export_ios_device.sh --verify       # export + unsigned device build (CODE_SIGNING_ALLOWED=NO), no Apple ID needed
#   tools/build/export_ios_device.sh --release ...  # the store build, with any of the modes above (Phase 9)
#   tools/build/export_ios_device.sh --release --archive [--build=N]   # a signed .xcarchive to upload from Xcode's Organizer
#   tools/build/export_ios_device.sh --release --archive --verify      # the same archive unsigned, to prove it builds
#
# --release exports the "iOS release" preset with Godot's release template and builds Xcode's Release configuration. It
#   leaves our development files out, drops the shader copies an iPhone never reads (strip_pack.gd), and stops unless
#   check_release.py passes: what is in the pack, whether the pack starts, and what the app says about itself. Its
#   output is in build/ios-release*, beside the debug build's (README.md, "The release build").
# --archive makes build/Sourdough-<version>-<build>.xcarchive and runs check_release.py on it. It never uploads: the user
#   does that in Xcode's Organizer. --build=N sets the build number, which must be new for every upload (default: the
#   preset's application/version). A signed release build or archive registers its id on the Apple account.
#
# Local settings come from tools/build/local.env (gitignored; copy local.env.example). Environment variables win over it,
#   even empty ones: IOS_DEVICE= ignores the file's IOS_DEVICE and detects the phone.
#   IOS_TEAM_ID    Apple team ID. Unset: read from the keychain's Apple Development certificate, then Xcode's account list.
#   IOS_DEVICE     UDID, serial number or name of the iPhone. Unset: the paired physical iPhone in devicectl. With more
#                  than one paired, the script won't guess: it lists them (names masked) and stops with exit 2.
#   IOS_BUNDLE_ID  Development bundle id. Default io.github.obroshnij.sourdough.dev.
#   IOS_RELEASE_BUNDLE_ID  Bundle id for --release. Default: the "iOS release" preset's, the store app's id (D-145). It
#                  installs beside the development app and starts a new game. Another id works for a test install, not for
#                  --archive. The same value as IOS_BUNDLE_ID replaces the development app and keeps its save.
# Other overrides: GODOT; PRESET (default "iOS", shader baker on, D-084; fallback "iOS (no shader baker)", which exports
#   headless and needs no Metal Toolchain; "iOS release" with --release); WAIT_S (seconds of log capture, default 20);
#   IOS_DESTINATION ("device" or "generic"; default "device" with --run, because free provisioning registers only a
#   destination phone, which must be unlocked; "generic/platform=iOS" otherwise); LAUNCH_ARGS (Godot arguments, default
#   --verbose, which prints the "Completed load" line the timing needs).
#
# Privacy: the team ID, UDID, serial number and device name never go into tracked files. Output shows at most their first
# 3 characters plus "…" (less for short values). Raw logs in build/logs/ are not masked: build/ is gitignored, never
# commit or share them.
# Shader baker: the script reads the preset's shader_baker/enabled in export_presets.cfg. With the baker on (preset
#   "iOS", the default) the export runs windowed, without --headless, because the baker needs a rendering device; a Godot window
#   opens on the Mac for about a minute. The baker also needs Xcode's Metal Toolchain (D-072); without it the script
#   stops before the import with exit 2. With the baker off the export runs headless. The import is always headless.
#   A windowed export rewrites project.godot, so the script snapshots it first and puts it back.
# Exit codes: 0 done, 1 failed, 2 bad usage or settings (also: unknown preset, baker on without the Metal Toolchain,
#   several paired iPhones and no IOS_DEVICE), 3 signing not set up (sign in to Xcode).
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
GODOT="${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}"
WAIT_S="${WAIT_S:-20}"
LAUNCH_ARGS="${LAUNCH_ARGS-"--verbose"}"
LOGS="$ROOT/build/logs"
LOCAL_ENV="$ROOT/tools/build/local.env"

MODE=build RELEASE=0 ARCHIVE=0 BUILD_NUMBER=""
for arg in "$@"; do
	case "$arg" in
		--release) RELEASE=1 ;;
		--archive) ARCHIVE=1 ;;
		--build=*)
			BUILD_NUMBER="${arg#--build=}"
			[[ "$BUILD_NUMBER" =~ ^[1-9][0-9]{0,8}$ ]] || { echo "ERROR: --build needs a whole number above 0, for example --build=2."; exit 2; } ;;
		--run | --launch-only | --verify)
			[[ "$MODE" == build ]] || { echo "ERROR: use only one of --run, --launch-only and --verify."; exit 2; }
			case "$arg" in --run) MODE=run ;; --launch-only) MODE=launch ;; --verify) MODE=verify ;; esac ;;
		-h | --help) awk 'NR == 1 { next } /^#/ { sub(/^# ?/, ""); print; next } { exit }' "$0"; exit 0 ;;
		*) echo "ERROR: unknown option '$arg'. Use --release, --archive, --build=N, --run, --launch-only, --verify or --help."; exit 2 ;;
	esac
done
if [[ $RELEASE -eq 0 && ( $ARCHIVE -eq 1 || -n "$BUILD_NUMBER" ) ]]; then echo "ERROR: --archive and --build need --release."; exit 2; fi
if [[ $ARCHIVE -eq 1 ]]; then
	[[ "$MODE" == build || "$MODE" == verify ]] || { echo "ERROR: --archive goes with --verify or alone. An archive is not installed on a phone."; exit 2; }
	IOS_DESTINATION=generic  # an archive is for every iPhone, and needs none here
fi
# TAG names the output folders and logs, so a release build never overwrites a debug one. FLAG is for the hints below.
if [[ $RELEASE -eq 1 ]]; then
	TAG=ios-release CONFIG=Release EXPORT_ARG=--export-release PRESET="${PRESET:-iOS release}" FLAG="--release "
else
	TAG=ios-device CONFIG=Debug EXPORT_ARG=--export-debug PRESET="${PRESET:-iOS}" FLAG=""
fi
OUT="$ROOT/build/$TAG"
[[ "$WAIT_S" =~ ^[0-9]+$ && "$WAIT_S" -gt 0 ]] || { echo "ERROR: WAIT_S must be a whole number of seconds above 0."; exit 2; }
mkdir -p "$OUT" "$LOGS"

# ---------- helpers ----------
nap() { perl -e "select(undef, undef, undef, $1)"; }
# Shows at most the first 3 characters and never more than a third of the value, so a short device name stays hidden.
mask() {
	local s="${1:-}" k
	[[ -n "$s" ]] || { printf '(none)'; return; }
	k=$(( ${#s} / 3 )); (( k > 3 )) && k=3; (( k < 1 )) && k=1
	printf '%s…' "${s:0:$k}"
}
SECRETS=()
# Masks every known identifier in piped text, with the same rule as mask(). Values under 8 characters (a short device
# name) are masked only as whole words, so they don't cut into unrelated text.
scrub() {
	perl -CSDA -pe 'BEGIN { @s = grep { length($_) >= 3 } @ARGV; @ARGV = (); }
		for my $x (@s) { my $k = int(length($x) / 3); $k = 3 if $k > 3; $k = 1 if $k < 1;
			my $m = substr($x, 0, $k) . "\x{2026}";
			if (length($x) < 8) { s/(?<![[:alnum:]])\Q$x\E(?![[:alnum:]])/$m/g } else { s/\Q$x\E/$m/g } }' \
		-- ${SECRETS[@]+"${SECRETS[@]}"}
}
sign_in_help() {
	cat <<EOF
SIGNING NOT SET UP: $1
  1. Open Xcode > Settings > Accounts, click +, choose Apple ID and sign in. A free Personal Team is enough.
     The studio never handles Apple ID credentials (D-058).
  2. On the iPhone, Developer Mode must be on: Settings > Privacy & Security > Developer Mode.
  3. Run tools/build/export_ios_device.sh ${FLAG}--run again. After the first install, trust the developer on the iPhone:
     Settings > General > VPN & Device Management > your Apple ID > Trust. Then run it with --launch-only.
  To prove the export and compile without signing: tools/build/export_ios_device.sh ${FLAG}--verify
EOF
}

# Prints a preset's option (no quotes), or "missing" when no preset has that name.
preset_value() {
	awk -v want="name=\"$1\"" -v key="$2=" '
		/^\[/ { sec = $0; next }
		!found && sec ~ /^\[preset\.[0-9]+\]$/ && $0 == want { found = 1; opts = sec; sub(/\]$/, ".options]", opts); next }
		found && sec == opts && index($0, key) == 1 { val = substr($0, length(key) + 1); gsub(/^"|"$/, "", val) }
		END { print (found ? val : "missing") }' "$ROOT/export_presets.cfg"
}

# ---------- 1. local settings (KEY=value lines; the environment wins) ----------
if [[ -f "$LOCAL_ENV" ]]; then
	while IFS='=' read -r key value || [[ -n "$key" ]]; do
		key="$(printf '%s' "$key" | tr -d '[:space:]')"
		case "$key" in IOS_TEAM_ID | IOS_DEVICE | IOS_BUNDLE_ID | IOS_RELEASE_BUNDLE_ID) ;; *) continue ;; esac
		[[ -z "${!key+x}" ]] || continue  # set in the environment, even to empty: the environment wins
		value="$(printf '%s' "${value:-}" | sed -e 's/\r$//' -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//' -e 's/^"\(.*\)"$/\1/' -e "s/^'\(.*\)'$/\1/")"
		[[ -n "$value" ]] && export "$key=$value"
	done <"$LOCAL_ENV"
	echo "Settings: tools/build/local.env"
else
	echo "Settings: no tools/build/local.env (optional; see local.env.example), using detection and defaults"
fi
IOS_BUNDLE_ID="${IOS_BUNDLE_ID:-io.github.obroshnij.sourdough.dev}"
ID_VAR=IOS_BUNDLE_ID
if [[ $RELEASE -eq 1 ]]; then
	ID_VAR=IOS_RELEASE_BUNDLE_ID
	DEV_BUNDLE_ID="$IOS_BUNDLE_ID"
	STORE_ID="$(preset_value "$PRESET" application/bundle_identifier)"
	[[ "$STORE_ID" != missing ]] || { echo "ERROR: export_presets.cfg has no preset named '$PRESET'."; exit 2; }
	IOS_BUNDLE_ID="${IOS_RELEASE_BUNDLE_ID:-$STORE_ID}"
	if [[ "$IOS_BUNDLE_ID" != "$STORE_ID" ]]; then
		[[ $ARCHIVE -eq 0 ]] || { echo "ERROR: an archive is for the store, whose id is $STORE_ID (D-145). Unset IOS_RELEASE_BUNDLE_ID."; exit 2; }
		echo "Note: IOS_RELEASE_BUNDLE_ID replaces the store id $STORE_ID in this build."
	fi
	VERSION="$(sed -n 's/^config\/version="\(.*\)"$/\1/p' "$ROOT/project.godot")"
	BUILD_NUMBER="${BUILD_NUMBER:-$(preset_value "$PRESET" application/version)}"
	echo "Version: $VERSION, build $BUILD_NUMBER"
	if [[ "$IOS_BUNDLE_ID" == "$DEV_BUNDLE_ID" && "$MODE" != verify ]]; then
		echo "Note: this release build takes the development app's place on the phone, and keeps its save."
	fi
fi
[[ "$IOS_BUNDLE_ID" =~ ^[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)+$ ]] || { echo "ERROR: $ID_VAR '$IOS_BUNDLE_ID' is not a reverse-DNS id."; exit 2; }
echo "Bundle id: $IOS_BUNDLE_ID"

# ---------- 1b. the export preset and its shader baker (not needed for --launch-only) ----------
BAKER=""
if [[ "$MODE" != launch ]]; then
	BAKER="$(preset_value "$PRESET" shader_baker/enabled)"
	case "$BAKER" in true) BAKER=on ;; missing) ;; *) BAKER=off ;; esac
	case "$BAKER" in
		missing) echo "ERROR: export_presets.cfg has no preset named '$PRESET'."; exit 2 ;;
		on)
			if ! xcrun -sdk iphoneos metal --version >/dev/null 2>&1; then
				echo "ERROR: preset '$PRESET' has the shader baker on, which needs Xcode's Metal Toolchain, and it is missing"
				echo "  ('xcrun -sdk iphoneos metal --version' failed; check: xcodebuild -showComponent MetalToolchain). Either:"
				echo "  - export without the baker: PRESET=\"iOS (no shader baker)\" tools/build/export_ios_device.sh ..."
				echo "  - or install it (about 0.84 GB; ask the user first, D-072): xcodebuild -downloadComponent MetalToolchain"
				exit 2
			fi
			MT_BUILD="$(xcodebuild -showComponent MetalToolchain 2>/dev/null | sed -n 's/^Build Version: //p' || true)"
			echo "Preset: $PRESET (shader baker on: windowed export; Metal Toolchain ${MT_BUILD:-installed})"
			;;
		*) echo "Preset: $PRESET (shader baker off: headless export)" ;;
	esac
fi

# ---------- 2. the iPhone (needed to install and launch, and as the signed build's destination) ----------
DEVICECTL="$(xcrun -f devicectl)"
DEV_UDID="" DEV_ID="" DEV_NAME="" DEV_SERIAL="" DEV_ECID="" DEV_MODEL="" DEV_OS="" DEV_MODE="" DEV_PAIRING="" DEV_REALITY=""
if [[ ( "$MODE" != verify && $ARCHIVE -eq 0 ) || "${IOS_DESTINATION:-}" == device ]]; then
	"$DEVICECTL" list devices --json-output "$LOGS/$TAG-devices.json" >/dev/null 2>&1 || true
	if [[ -s "$LOGS/$TAG-devices.json" ]]; then
		# Heredoc to a file, not inside $( ): bash 3.2 misparses heredocs within command substitution.
		python3 -I - "$LOGS/$TAG-devices.json" "${IOS_DEVICE:-}" >"$LOGS/.$TAG-pick" <<'EOF'
import json, sys
devs = json.load(open(sys.argv[1]))["result"]["devices"]
want = sys.argv[2]
def fields(d):
    hw, dp, cp = d.get("hardwareProperties", {}), d.get("deviceProperties", {}), d.get("connectionProperties", {})
    return [str(v or "") for v in (hw.get("udid"), d.get("identifier"), dp.get("name"), hw.get("serialNumber"), hw.get("ecid"),
            hw.get("marketingName") or hw.get("productType"), dp.get("osVersionNumber"), dp.get("developerModeStatus"),
            cp.get("pairingState"), hw.get("reality"))] + [hw.get("platform"), hw.get("deviceType")]
rows = [fields(d) for d in devs]
if want:  # any device devicectl knows, matched by UDID, CoreDevice id, name, serial number or ECID
    hits = [r for r in rows if want in r[:5]]
else:     # the paired physical iPhone; with several paired, list them for the refusal instead of guessing (D-084)
    phones = [r for r in rows if r[9] == "physical" and r[10] == "iOS" and r[11] == "iPhone"]
    paired = [r for r in phones if r[8] == "paired"]
    if len(paired) > 1:
        for r in paired:
            print("\x1f".join(["SEVERAL", r[2], r[5], r[6]]))
        sys.exit(0)
    hits = paired or phones
if hits:
    print("\x1f".join(hits[0][:10]))
EOF
		if grep -q '^SEVERAL' "$LOGS/.$TAG-pick"; then
			echo "ERROR: $(grep -c . "$LOGS/.$TAG-pick") iPhones are paired with this Mac and IOS_DEVICE is unset, so the script won't guess:"
			while IFS=$'\x1f' read -r _ name model os; do echo "  - $model, iOS $os, name $(mask "$name")"; done <"$LOGS/.$TAG-pick"
			echo "  Put the one to use in tools/build/local.env as IOS_DEVICE (its UDID, serial number or name, as"
			echo "  'xcrun devicectl list devices' shows them), or pass IOS_DEVICE=... for one run."
			rm -f "$LOGS/.$TAG-pick"
			exit 2
		fi
		IFS=$'\x1f' read -r DEV_UDID DEV_ID DEV_NAME DEV_SERIAL DEV_ECID DEV_MODEL DEV_OS DEV_MODE DEV_PAIRING DEV_REALITY \
			<"$LOGS/.$TAG-pick" || true
		rm -f "$LOGS/.$TAG-pick"
	fi
fi
SECRETS=("${IOS_TEAM_ID:-}" "$DEV_UDID" "$DEV_ID" "$DEV_NAME" "$DEV_SERIAL" "$DEV_ECID")
if [[ -n "$DEV_UDID" ]]; then
	[[ "$DEV_REALITY" == physical ]] && LABEL="$DEV_MODEL (device)" || LABEL="$DEV_MODEL (simulator)"
	echo "iPhone: $LABEL, iOS $DEV_OS, UDID $(mask "$DEV_UDID"), name $(mask "$DEV_NAME"), Developer Mode ${DEV_MODE:-n/a}, ${DEV_PAIRING:-unknown pairing}"
elif [[ "$MODE" == run || "$MODE" == launch || "${IOS_DESTINATION:-}" == device ]]; then
	if [[ -n "${IOS_DEVICE:-}" ]]; then
		echo "ERROR: devicectl does not know the device in IOS_DEVICE ($(mask "$IOS_DEVICE"))."
	else
		echo "ERROR: no paired iPhone found. Pair it once over USB (tap Trust on the phone), then check: xcrun devicectl list devices"
	fi
	exit 1
elif [[ "$MODE" == verify || $ARCHIVE -eq 1 ]]; then
	echo "iPhone: not needed"
else
	echo "iPhone: none paired (only --run and --launch-only need one)"
fi
if [[ "$MODE" == run || "$MODE" == launch ]]; then
	[[ "$DEV_PAIRING" == paired || "$DEV_REALITY" != physical ]] || { echo "ERROR: the iPhone is not paired (state '$DEV_PAIRING'). Connect it over USB once and tap Trust."; exit 1; }
	[[ "$DEV_MODE" != disabled ]] || { echo "ERROR: Developer Mode is off on the iPhone. Turn it on: Settings > Privacy & Security > Developer Mode (the phone restarts)."; exit 1; }
fi

# ---------- 3. the team (signed builds only) ----------
if [[ "$MODE" == build || "$MODE" == run ]]; then
	if [[ -z "${IOS_TEAM_ID:-}" ]]; then
		python3 -I - >"$LOGS/.$TAG-teams" <<'EOF'
import plistlib, re, subprocess
seen = []
def add(team, source):
    if re.fullmatch(r"[A-Z0-9]{10}", team or "") and team not in [t for t, _ in seen]:
        seen.append((team, source))
# 1. Valid Apple Development signing identities. The team ID is the certificate subject's OU, not the ID in its name.
ids = subprocess.run(["security", "find-identity", "-v", "-p", "codesigning"], capture_output=True, text=True).stdout
valid = set(re.findall(r'\)\s+([0-9A-F]{40})\s+"Apple Development:', ids))
if valid:
    pems = subprocess.run(["security", "find-certificate", "-a", "-Z", "-p", "-c", "Apple Development"], capture_output=True, text=True).stdout
    for sha1, pem in re.findall(r"SHA-1 hash: ([0-9A-F]{40})\s+?.*?(-----BEGIN CERTIFICATE-----.*?-----END CERTIFICATE-----)", pems, re.S):
        if sha1 in valid:
            subj = subprocess.run(["openssl", "x509", "-noout", "-subject"], input=pem, capture_output=True, text=True).stdout
            m = re.search(r"OU\s*=\s*([A-Z0-9]{10})\b", subj)
            if m:
                add(m.group(1), "keychain certificate")
# 2. Teams of Apple IDs signed in to Xcode, which exist before Xcode makes a certificate. The key layout is not
#    documented, so search every dictionary that has a teamID.
try:
    raw = subprocess.run(["defaults", "export", "com.apple.dt.Xcode", "-"], capture_output=True).stdout
    def walk(o):
        if isinstance(o, dict):
            if isinstance(o.get("teamID"), str):
                add(o["teamID"], "Xcode account")
            for v in o.values():
                walk(v)
        elif isinstance(o, list):
            for v in o:
                walk(v)
    walk(plistlib.loads(raw))
except Exception:
    pass
for t, s in seen:
    print(t + "\t" + s)
EOF
		TEAMS="$(cat "$LOGS/.$TAG-teams")"
		rm -f "$LOGS/.$TAG-teams"
		COUNT="$(printf '%s' "$TEAMS" | grep -c . || true)"
		if [[ "$COUNT" -eq 0 ]]; then
			sign_in_help "no Apple development team on this Mac (no Apple Development certificate, no Apple ID in Xcode)."
			exit 3
		elif [[ "$COUNT" -gt 1 ]]; then
			echo "ERROR: several Apple teams found. Put the one to use in tools/build/local.env as IOS_TEAM_ID:"
			while IFS=$'\t' read -r t s; do echo "  $(mask "$t") ($s)"; done <<<"$TEAMS"
			exit 2
		fi
		IOS_TEAM_ID="${TEAMS%%$'\t'*}"
		TEAM_SOURCE="${TEAMS#*$'\t'}"
	else
		TEAM_SOURCE="tools/build/local.env or the environment"
	fi
	[[ "$IOS_TEAM_ID" =~ ^[A-Z0-9]{10}$ ]] || { echo "ERROR: IOS_TEAM_ID must be 10 capital letters or digits (got $(mask "$IOS_TEAM_ID"))."; exit 2; }
	SECRETS[0]="$IOS_TEAM_ID"
	echo "Team: $(mask "$IOS_TEAM_ID") (from $TEAM_SOURCE)"
fi

# ---------- 4. export and build ----------
# --run builds for the paired iPhone itself: free provisioning only registers a destination device, and xcodebuild needs the
# phone unlocked for that. A plain build and --verify use generic/platform=iOS and need no phone.
if [[ "$MODE" == verify ]]; then DD="$ROOT/build/$TAG-unsigned-dd"; else DD="$ROOT/build/$TAG-dd"; fi
if [[ "$MODE" == run ]]; then DEST_KIND="${IOS_DESTINATION:-device}"; else DEST_KIND="${IOS_DESTINATION:-generic}"; fi
case "$DEST_KIND" in
	device) DEST="id=$DEV_UDID" ;;
	generic) DEST="generic/platform=iOS" ;;
	*) echo "ERROR: IOS_DESTINATION must be 'device' or 'generic'."; exit 2 ;;
esac
APP="$DD/Build/Products/$CONFIG-iphoneos/Sourdough.app"
ACTION=(build) WHAT="$CONFIG build"
if [[ $ARCHIVE -eq 1 ]]; then
	XCARCHIVE="$ROOT/build/Sourdough-$VERSION-$BUILD_NUMBER.xcarchive"
	[[ "$MODE" == verify ]] && XCARCHIVE="${XCARCHIVE%.xcarchive}-unsigned.xcarchive"
	APP="$XCARCHIVE/Products/Applications/Sourdough.app"
	ACTION=(-archivePath "$XCARCHIVE" archive) WHAT="$CONFIG archive"
fi

if [[ "$MODE" != launch ]]; then
	cd "$ROOT"
	# build/ is gitignored but sits in the project root: without .gdignore the import scans earlier export output.
	touch "$ROOT/build/.gdignore"
	cp project.godot "$LOGS/project.godot.before-$TAG-export"
	"$GODOT" --headless --path . --import >"$LOGS/$TAG-import.log" 2>&1 \
		|| { echo "ERROR: Godot import failed (log: build/logs/$TAG-import.log)"; exit 1; }
	# The shader baker needs a rendering device, so a baker preset exports windowed (section 1b checked the toolchain).
	if [[ "$BAKER" == on ]]; then EXPORT_FLAGS=(); EXPORT_KIND="windowed, shader baker on"; else EXPORT_FLAGS=(--headless); EXPORT_KIND="headless"; fi
	# Godot's export cache compares only a scene's own file, so after a shader edit it packs the old shader again and
	# never bakes the new one. Clearing it costs about a minute and always bakes what is in the project now.
	if [[ "$BAKER" == on ]]; then rm -rf "$ROOT/.godot/exported"; fi
	T0=$(date +%s)
	set +e
	"$GODOT" ${EXPORT_FLAGS[@]+"${EXPORT_FLAGS[@]}"} --path . "$EXPORT_ARG" "$PRESET" "$OUT/Sourdough.ipa" \
		>"$LOGS/$TAG-export.log" 2>&1
	RC=$?
	set -e
	if ! cmp -s project.godot "$LOGS/project.godot.before-$TAG-export"; then
		cp "$LOGS/project.godot.before-$TAG-export" project.godot
		echo "Note: the export rewrote project.godot; restored it."
	fi
	echo "Godot export ($PRESET, $EXPORT_KIND): exit $RC in $(( $(date +%s) - T0 )) s (log: build/logs/$TAG-export.log)"
	sed 's/\x1b\[[0-9;]*m//g' "$LOGS/$TAG-export.log" | grep -E "^(ERROR|WARNING)" | sort | uniq -c || true
	[[ $RC -eq 0 && -d "$OUT/Sourdough.xcodeproj" ]] || { echo "ERROR: export failed"; exit 1; }
	echo "PCK: $(( $(stat -f %z "$OUT/Sourdough.pck") / 1024 )) KiB"
	if [[ $RELEASE -eq 1 ]]; then
		if [[ "$BAKER" == on ]]; then
			mv "$OUT/Sourdough.pck" "$OUT/Sourdough.full.pck"
			"$GODOT" --headless --path . -s res://tools/build/strip_pack.gd -- \
				--in="$OUT/Sourdough.full.pck" --out="$OUT/Sourdough.pck" >"$LOGS/$TAG-strip.log" 2>&1 \
				|| { echo "ERROR: strip_pack.gd failed (log: build/logs/$TAG-strip.log)"; exit 1; }
			python3 -I tools/build/check_release.py stripped "$OUT/Sourdough.full.pck" "$OUT/Sourdough.pck" || exit 1
			rm -f "$OUT/Sourdough.full.pck"
			echo "PCK without the shader copies: $(( $(stat -f %z "$OUT/Sourdough.pck") / 1024 )) KiB"
		fi
		python3 -I tools/build/check_release.py pack "$OUT/Sourdough.pck" || exit 1
		python3 -I tools/build/check_release.py boot "$OUT/Sourdough.pck" || exit 1
	fi
	if [[ "$BAKER" == on ]]; then
		python3 -I tools/build/check_shader_bake.py "$OUT/Sourdough.pck" || {
			echo "ERROR: the iPhone would compile shaders on its first launch, which takes seconds (tools/build/README.md, Shader baker)."
			exit 1
		}
	fi

	# Godot always writes camera and photo library permission lines, empty ones when the preset sets none. The app uses
	# neither (check_release.py looks for their APIs), and Apple says a purpose string must not be blank.
	for key in NSCameraUsageDescription NSPhotoLibraryUsageDescription; do
		if [[ -z "$(/usr/libexec/PlistBuddy -c "Print :$key" "$OUT/Sourdough/Sourdough-Info.plist" 2>/dev/null)" ]]; then
			/usr/libexec/PlistBuddy -c "Delete :$key" "$OUT/Sourdough/Sourdough-Info.plist" 2>/dev/null || true
		fi
	done

	XB=(xcodebuild -project "$OUT/Sourdough.xcodeproj" -scheme Sourdough -configuration "$CONFIG" -destination "$DEST" -derivedDataPath "$DD")
	[[ $RELEASE -eq 1 ]] && XB+=(CURRENT_PROJECT_VERSION="$BUILD_NUMBER")
	if [[ "$MODE" == verify ]]; then
		XB+=(PRODUCT_BUNDLE_IDENTIFIER="$IOS_BUNDLE_ID" CODE_SIGNING_ALLOWED=NO "${ACTION[@]}")
		XLOG="$LOGS/$TAG-unsigned-xcodebuild.log"
		KIND="unsigned"
	else
		XB+=(-allowProvisioningUpdates)
		[[ "$DEST_KIND" == device ]] && XB+=(-allowProvisioningDeviceRegistration)
		XB+=(DEVELOPMENT_TEAM="$IOS_TEAM_ID" PRODUCT_BUNDLE_IDENTIFIER="$IOS_BUNDLE_ID" CODE_SIGN_STYLE=Automatic)
		# Godot gives the Release configuration the identity "Apple Distribution". Xcode refuses that together with
		# automatic signing, and it can't install on a phone. "Apple Development" is what automatic signing uses, for an
		# archive too: Organizer signs it again for the store when the user uploads it.
		if [[ $RELEASE -eq 1 ]]; then
			XB+=(CODE_SIGN_IDENTITY="Apple Development")
			echo "Signing: this registers $IOS_BUNDLE_ID on the Apple account, if it isn't there yet."
		fi
		XB+=("${ACTION[@]}")
		XLOG="$LOGS/$TAG-xcodebuild.log"
		KIND="signed"
	fi
	[[ "$DEST_KIND" == device ]] && SHOWN_DEST="id=$(mask "$DEV_UDID")" || SHOWN_DEST="$DEST"
	echo "xcodebuild: $KIND $WHAT for $SHOWN_DEST ..."
	T0=$(date +%s)
	set +e
	"${XB[@]}" >"$XLOG" 2>&1
	RC=$?
	set -e
	echo "xcodebuild: exit $RC in $(( $(date +%s) - T0 )) s (log: build/logs/$(basename "$XLOG"))"
	grep -E "error:|\*\* (BUILD|ARCHIVE)" "$XLOG" | head -6 | sed "s#$ROOT/##g" | scrub || true
	if [[ $RC -ne 0 || ! -d "$APP" ]]; then
		if grep -q -E "to be unlocked|Please unlock|Timed out waiting for all destinations|Unable to find a destination|is not connected|is busy" "$XLOG"; then
			echo "DEVICE: xcodebuild could not use the iPhone. Unlock it, keep it unlocked and on the same Wi-Fi (or on the cable) during"
			echo "  the build, then run again. A build without the phone: IOS_DESTINATION=generic (signing needs the phone registered once)."
		elif [[ "$KIND" == signed ]]; then
			if grep -q -E "No Account for Team|No Accounts|There are no accounts|requires a development team|No signing certificate|not signed in|session has expired|Sign in with your Apple ID" "$XLOG"; then
				sign_in_help "Xcode has no signed-in Apple ID for team $(mask "$IOS_TEAM_ID"), or no certificate for it."
				exit 3
			elif grep -q -E "has no devices|no devices from which to generate" "$XLOG"; then
				echo "PROVISIONING: the team has no registered iPhone yet. Unlock the iPhone and run with --run once; that build registers it."
			elif grep -q -E "Failed Registering Bundle Identifier|is not available|cannot be registered" "$XLOG"; then
				echo "PROVISIONING: Apple refused the bundle id '$IOS_BUNDLE_ID'. Set another $ID_VAR in tools/build/local.env."
			fi
		fi
		exit 1
	fi
	echo "App: ${APP#"$ROOT/"} ($(du -sh "$APP" | cut -f1 | tr -d ' '), bundle id $(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$APP/Info.plist"), $(lipo -archs "$APP/Sourdough"))"
	if [[ $ARCHIVE -eq 1 ]]; then
		python3 -I tools/build/check_release.py archive "$XCARCHIVE" --build="$BUILD_NUMBER" \
			|| { echo "ERROR: don't upload ${XCARCHIVE#"$ROOT/"}."; exit 1; }
	elif [[ $RELEASE -eq 1 ]]; then
		python3 -I tools/build/check_release.py app "$APP" --id="$IOS_BUNDLE_ID" --build="$BUILD_NUMBER" || exit 1
	fi
	if [[ $ARCHIVE -eq 1 ]]; then
		[[ "$KIND" == unsigned ]] || codesign -dv "$APP" 2>&1 | grep -E "^(Authority|TeamIdentifier)=" | head -2 | scrub || true
		echo "Archive: ${XCARCHIVE#"$ROOT/"} ($(du -sh "$XCARCHIVE" | cut -f1 | tr -d ' '), $KIND). Nothing was uploaded."
		if [[ "$KIND" == unsigned ]]; then
			echo "It proves the archive builds. Don't upload it: make a signed one without --verify."
		else
			echo "To upload it: open \"${XCARCHIVE#"$ROOT/"}\", then follow tools/build/README.md, \"The release build\"."
		fi
		echo "VERSION $VERSION BUILD $BUILD_NUMBER"
		exit 0
	fi
	if [[ "$KIND" == unsigned ]]; then
		echo "Unsigned: proves the export and the device compile and link. It cannot be installed; sign in to Xcode for --run."
		exit 0
	fi
	codesign -dv "$APP" 2>&1 | grep -E "^(Authority|TeamIdentifier)=" | head -2 | scrub || true
fi
[[ "$MODE" == run || "$MODE" == launch ]] || exit 0

# ---------- 5. install (with --run), launch and capture the console log ----------
if [[ "$MODE" == run ]]; then
	T0=$(date +%s)
	if ! "$DEVICECTL" device install app --device "$DEV_UDID" "$APP" >"$LOGS/$TAG-install.log" 2>&1; then
		echo "ERROR: install failed (log: build/logs/$TAG-install.log):"
		grep -E "ERROR|rror:|Reason" "$LOGS/$TAG-install.log" | head -4 | scrub || true
		grep -q -i "developer mode" "$LOGS/$TAG-install.log" && echo "Turn on Developer Mode: Settings > Privacy & Security > Developer Mode."
		exit 1
	fi
	echo "Installed on $LABEL in $(( $(date +%s) - T0 )) s"
fi

CONSOLE="$LOGS/$TAG-console-$(date +%Y%m%d-%H%M%S).log"
PIDF="$LOGS/.$TAG-devicectl.pid"
rm -f "$PIDF"
LARGS=()
[[ -n "$LAUNCH_ARGS" ]] && read -r -a LARGS <<<"$LAUNCH_ARGS"
LAUNCH_T="$(perl -MTime::HiRes=time -e 'printf "%.3f", time')"
# Godot logs to os_log on iOS. OS_ACTIVITY_DT_MODE mirrors os_log to stderr, which --console streams back (as Xcode does).
# Every captured line gets the Mac's arrival time in front.
(
	DEVICECTL_CHILD_OS_ACTIVITY_DT_MODE=YES "$DEVICECTL" device process launch --device "$DEV_UDID" --terminate-existing \
		--console "$IOS_BUNDLE_ID" -- ${LARGS[@]+"${LARGS[@]}"} 2>&1 &
	echo $! >"$PIDF"
	wait
) 2>/dev/null | perl -MTime::HiRes=time -ne 'BEGIN { $| = 1 } printf "%.3f %s", time, $_' >"$CONSOLE" &
READER=$!
for _ in $(seq 1 50); do [[ -s "$PIDF" ]] && break; nap 0.1; done
DPID="$(cat "$PIDF")"
echo "Launched on $LABEL; capturing the console for up to $WAIT_S s ..."
END=$(( $(date +%s) + WAIT_S ))
while kill -0 "$DPID" 2>/dev/null && [[ $(date +%s) -lt $END ]]; do nap 0.2; done

# devicectl --console waits for the app to exit. Stop the app by its pid (from its own log lines), then let devicectl end.
STOP="the app exited by itself"
if kill -0 "$DPID" 2>/dev/null; then
	APID="$(grep -o -E 'Sourdough\[[0-9]+:' "$CONSOLE" | head -1 | tr -dc '0-9' || true)"
	STOP="log capture stopped after $WAIT_S s"
	if [[ -n "$APID" ]] && "$DEVICECTL" device process terminate --device "$DEV_UDID" --pid "$APID" >"$LOGS/$TAG-terminate.log" 2>&1; then
		STOP="app stopped after $WAIT_S s"
	fi
	for _ in $(seq 1 50); do kill -0 "$DPID" 2>/dev/null || break; nap 0.2; done
	if kill -0 "$DPID" 2>/dev/null; then
		kill -TERM "$DPID" 2>/dev/null || true
		nap 2
		kill -KILL "$DPID" 2>/dev/null || true
		STOP="$STOP; devicectl did not end, so it was killed and the app may still be running"
	fi
fi
wait "$READER" 2>/dev/null || true
rm -f "$PIDF"

# The summary is masked, then each line gets the label (kept out of the masking: a phone may be named like its model).
python3 -I - "$CONSOLE" "$LAUNCH_T" "$FLAG" <<'EOF' | scrub | while IFS= read -r line; do echo "$LABEL: $line"; done
import datetime, re, sys
log, launch, flag = sys.argv[1], float(sys.argv[2]), sys.argv[3]
lines = open(log, errors="replace").read().splitlines()
def find(pattern):
    return next((l for l in lines if re.search(pattern, l)), None)
def mac(line):
    return float(line.split(" ", 1)[0])
def phone(line):
    m = re.match(r"\S+ (\d{4}-\d\d-\d\d \d\d:\d\d:\d\d\.\d+)([+-]\d{4})", line)
    return datetime.datetime.strptime(m.group(1) + m.group(2), "%Y-%m-%d %H:%M:%S.%f%z").timestamp() if m else None
renderer = r"\] ((OpenGL API|Vulkan [\d.]+|Metal [\d.]+) .*)"
r = find(renderer)
print("renderer: %s" % (re.search(renderer, r).group(1) if r else "not found"))
n = lambda tag: sum(1 for l in lines if "] [%s] " % tag in l)
print("script errors %d, engine errors %d, shader errors %d, warnings %d"
      % (n("SCRIPT ERROR"), n("ERROR"), n("SHADER ERROR"), n("WARNING")))
first = find(r"Godot Engine v")
main = find(r"Completed load for: 'res://src/main/main\.tscn'")
for name, line in (("first engine line", first), ("main.tscn loaded", main)):
    print("launch -> %s: %s" % (name, "%d ms (Mac clock, includes the log transfer)" % round((mac(line) - launch) * 1000) if line else "not found"))
if first and main and phone(first) and phone(main):
    print("engine start -> main.tscn loaded: %d ms (phone clock)" % round((phone(main) - phone(first)) * 1000))
if flag:
    print("release build: our [device], [timing], [feed] and [render] lines are not in it, by design")
    misses = len({m.group(1) for m in (re.search(r"Shader cache miss for (\S+)", l) for l in lines) if m})
    print("shaders compiled on the phone: %d (0 is right; needs --verbose in LAUNCH_ARGS)" % misses)
# Session.print_device_report() (debug builds): the notification plugin, the engine's license data and the save folder.
for l in lines:
    if "[device] " in l:
        print(l.split("[device] ", 1)[1].strip())
# T2's view probe (debug builds, src/view/dev/device_probe.gd, AC-35): the first line of each kind, every sheet line.
for tag in ("[timing] first jar frame:", "[render] main ", "[layout] view:"):
    l = next((l for l in lines if tag in l), None)
    if l:
        print(l[l.index(tag):].strip())
for l in lines:
    if "[sheet] " in l:
        print(l[l.index("[sheet] "):].strip())
crash = find(r"App terminated due to signal \d+")
if crash:
    print(crash.split(" ", 1)[1].strip())
if not first:
    for l in [l for l in lines if "ERROR" in l or "rror:" in l][:4]:
        print("  " + l.split(" ", 1)[1][:240])
    text = "\n".join(lines)
    if re.search(r"not been explicitly trusted|Untrusted|invalid code signature", text):
        print("TRUST: on the iPhone open Settings > General > VPN & Device Management, tap your Apple ID's developer app, tap Trust,"
              " then run: tools/build/export_ios_device.sh %s--launch-only" % flag)
    elif re.search(r"[Ll]ocked", text):
        print("LOCKED: unlock the iPhone, then run: tools/build/export_ios_device.sh %s--launch-only" % flag)
EOF
echo "$LABEL: $STOP. Console log: build/logs/$(basename "$CONSOLE")"
grep -q -E "Completed load for: 'res://src/main/main\.tscn'" "$CONSOLE" || exit 1
