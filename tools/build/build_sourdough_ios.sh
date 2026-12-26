#!/usr/bin/env bash
# Builds the SourdoughIOS plugin (architecture §18.1, ADR-021, D-128) from native/ios/sourdough_ios/ against the
# Godot 4.7.2 engine headers, and writes ios/plugins/SourdoughIOS.debug.xcframework and .release.xcframework.
#
#   tools/build/build_sourdough_ios.sh            # check the source archive, extract, generate headers, build both
#   tools/build/build_sourdough_ios.sh --check    # build into a temp folder and compare with the committed binaries
#
# Needs: Xcode (xcrun, the iPhoneOS SDK, libtool, xcodebuild) and python3. Never downloads anything. The source is the
# user-approved godot-4.7.2-stable.tar.xz (D-128), 47,744,300 bytes, kept outside the repo:
#   GODOT_SRC_ROOT (default ~/dev/godot-4.7.2-src) holds download/godot-4.7.2-stable.tar.xz. The script checks its size
#   and SHA-256 against the values below before it extracts anything, extracts only the folders the plugin's headers
#   need (7.7 MB) to $GODOT_SRC_ROOT/extract/, and writes the generated headers to $GODOT_SRC_ROOT/gen/.
# Flags follow Godot 4.7.2's own iOS template build (platform/ios/detect.py and SConstruct): arm64, iOS 14.0,
#   gnu++17, no exceptions, ARC, hidden visibility. The debug library adds DEBUG_ENABLED and -O2 (template_debug),
#   the release library -O3 (template_release). DEBUG_ENABLED changes Object's layout, so each library must match its
#   template. Paths are mapped out of the objects (-ffile-prefix-map), so no local folder name ends up in the binary.
# Reproducible: two runs give byte-identical libraries (ZERO_AR_DATE=1); --check proves it against the committed ones.
# Exit codes: 0 done (or --check identical), 1 build failed or --check differs, 2 missing or wrong source archive.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
GODOT_SRC_ROOT="${GODOT_SRC_ROOT:-$HOME/dev/godot-4.7.2-src}"
TARBALL="$GODOT_SRC_ROOT/download/godot-4.7.2-stable.tar.xz"
TARBALL_SIZE=47744300
TARBALL_SHA256=a18ce0ccec3ecc40b0dd6c4f5132ca934e9fb7c2979717940ff32aee1eb35481
SRC="$GODOT_SRC_ROOT/extract/godot-4.7.2-stable"
GEN="$GODOT_SRC_ROOT/gen"
PLUGIN_SRC="$ROOT/native/ios/sourdough_ios"
NAME=SourdoughIOS
MIN_IOS=14.0

MODE=build
case "${1:-}" in
	"") ;;
	--check) MODE=check ;;
	-h | --help) awk 'NR == 1 { next } /^#/ { sub(/^# ?/, ""); print; next } { exit }' "$0"; exit 0 ;;
	*) echo "ERROR: unknown option '$1'. Use --check or --help."; exit 2 ;;
esac

# ---------- 1. the source archive: present, the right size and the right SHA-256 ----------
if [[ ! -f "$TARBALL" ]]; then
	echo "ERROR: $TARBALL is missing. This script never downloads; the user approves the download (D-128)."
	exit 2
fi
size="$(stat -f %z "$TARBALL")"
[[ "$size" == "$TARBALL_SIZE" ]] || { echo "ERROR: $TARBALL is $size bytes, expected $TARBALL_SIZE."; exit 2; }
sum="$(shasum -a 256 "$TARBALL" | awk '{print $1}')"
[[ "$sum" == "$TARBALL_SHA256" ]] || { echo "ERROR: SHA-256 of $TARBALL is $sum, expected $TARBALL_SHA256."; exit 2; }
echo "Source: godot-4.7.2-stable.tar.xz, $size bytes, SHA-256 ${sum:0:16}… OK"

# ---------- 2. extract only what the headers need (once) ----------
PARTS=(core platform/ios/platform_config.h platform/ios/platform_thread.h drivers/apple_embedded/platform_config.h
	drivers/apple/thread_apple.h misc/utility/color.py methods.py platform_methods.py version.py LICENSE.txt COPYRIGHT.txt)
MARK="$SRC/.sourdough_extract_ok"
if [[ ! -f "$MARK" ]]; then
	rm -rf "$SRC"
	mkdir -p "$GODOT_SRC_ROOT/extract"
	members=()
	for p in "${PARTS[@]}"; do members+=("godot-4.7.2-stable/$p"); done
	tar -xJf "$TARBALL" -C "$GODOT_SRC_ROOT/extract" "${members[@]}"
	printf '%s\n' "$TARBALL_SHA256" >"$MARK"
	echo "Extracted: ${PARTS[*]} ($(du -sh "$SRC" | awk '{print $1}'))"
else
	[[ "$(cat "$MARK")" == "$TARBALL_SHA256" ]] || { echo "ERROR: $SRC came from another archive; delete it and rerun."; exit 2; }
	echo "Extracted: already there ($(du -sh "$SRC" | awk '{print $1}'))"
fi

# ---------- 3. generated headers (Godot's own generators, run without SCons) ----------
rm -rf "$GEN"
python3 -I "$ROOT/tools/build/gen_godot_headers.py" "$SRC" "$GEN" | sed 's/^/Generated: /'

# ---------- 4. compile, archive, xcframework ----------
SDK="$(xcrun --sdk iphoneos --show-sdk-path)"
WORK="$(mktemp -d "${TMPDIR:-/tmp}/sourdough_ios.XXXXXX")"
trap 'rm -rf "$WORK"' EXIT
CXXFLAGS=(-x objective-c++ -std=gnu++17 -fno-exceptions -fobjc-arc -arch arm64 "-miphoneos-version-min=$MIN_IOS"
	-isysroot "$SDK" -fvisibility=hidden -ffp-contract=off -fmessage-length=0 -fpascal-strings -fblocks
	-Wno-ambiguous-macro -Wall
	-DIOS_ENABLED -DAPPLE_EMBEDDED_ENABLED -DUNIX_ENABLED -DCOREAUDIO_ENABLED -DTHREADS_ENABLED -DNDEBUG
	"-ffile-prefix-map=$ROOT=." "-ffile-prefix-map=$SRC=godot" "-ffile-prefix-map=$GEN=godot-gen"
	-I "$GEN" -I "$SRC" -I "$SRC/platform/ios")
OUT="$WORK/out"
mkdir -p "$OUT"
for target in debug release; do
	defs=()
	if [[ "$target" == debug ]]; then defs=(-DDEBUG_ENABLED -O2); else defs=(-O3); fi
	mkdir -p "$WORK/$target"
	xcrun --sdk iphoneos clang++ "${CXXFLAGS[@]}" "${defs[@]}" \
		-c "$PLUGIN_SRC/sourdough_ios.mm" -o "$WORK/$target/sourdough_ios.o" 2>"$WORK/$target.log" || {
		cat "$WORK/$target.log"; echo "ERROR: compile ($target) failed"; exit 1; }
	# The SDK's libc++ warns that iOS 14.0 is below its own floor; Godot's templates target 14.0 too. Anything else
	# is shown.
	grep -v -E "no longer supported by libc\+\+|^[0-9]+ warnings? generated\.$|^ *[0-9]+ \| |^ *\| *\^|^In file included from|availability.h" \
		"$WORK/$target.log" | grep -E "warning|error" || true
	ZERO_AR_DATE=1 xcrun libtool -static -no_warning_for_no_symbols -o "$WORK/$target/$NAME.a" "$WORK/$target/sourdough_ios.o"
	xcodebuild -create-xcframework -library "$WORK/$target/$NAME.a" -output "$OUT/$NAME.$target.xcframework" >/dev/null
	lib="$OUT/$NAME.$target.xcframework/ios-arm64/$NAME.a"
	[[ -f "$lib" ]] || { echo "ERROR: xcframework ($target) has no ios-arm64/$NAME.a"; exit 1; }
	# The two init functions the export calls, and the frameworks the library needs (Foundation and UIKit only).
	for sym in __Z18sourdough_ios_initv __Z20sourdough_ios_deinitv; do
		nm -gU "$lib" | grep -q " T $sym$" || { echo "ERROR: $target library lacks $sym"; exit 1; }
	done
	classes="$(nm -u "$lib" | sed -n 's/^_OBJC_CLASS_\$_//p' | sort -u | tr '\n' ' ')"
	echo "Built: $NAME.$target.xcframework, $(stat -f %z "$lib") bytes, SHA-256 $(shasum -a 256 "$lib" | cut -c1-16)…, ObjC classes used: $classes"
	if grep -a -q -E "NSURLSession|NSURLConnection|CFNetwork|nw_connection|$HOME" "$lib"; then
		echo "ERROR: $target library holds a network API name or a local path"; exit 1
	fi
done

# ---------- 5. install, or compare (--check) ----------
if [[ "$MODE" == check ]]; then
	rc=0
	for target in debug release; do
		new="$OUT/$NAME.$target.xcframework"
		old="$ROOT/ios/plugins/$NAME.$target.xcframework"
		if diff -rq "$new" "$old" >/dev/null 2>&1; then
			echo "Check: $NAME.$target.xcframework identical to the committed one"
		else
			echo "Check: $NAME.$target.xcframework DIFFERS from the committed one"; rc=1
		fi
	done
	exit $rc
fi
for target in debug release; do
	rm -rf "$ROOT/ios/plugins/$NAME.$target.xcframework"
	cp -R "$OUT/$NAME.$target.xcframework" "$ROOT/ios/plugins/"
done
echo "Installed: ios/plugins/$NAME.debug.xcframework and $NAME.release.xcframework"
