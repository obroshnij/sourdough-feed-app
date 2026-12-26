# Build scripts

Owner: T1 (export configuration). See `docs/decisions.md` D-044, D-054, D-058 and D-084.

| Script | What it does | Status |
|---|---|---|
| `export_ios_device.sh` | Exports the iOS Xcode project (Mobile renderer, Metal on the phone) and builds it for a real iPhone with `xcodebuild`. The default preset `iOS` has the shader baker on and exports windowed; the fallback `PRESET="iOS (no shader baker)"` exports headless (see "Shader baker" below). `--run` installs it on the paired iPhone, launches it and saves the console log. `--launch-only` relaunches the installed app and captures the log. `--verify` builds unsigned (`CODE_SIGNING_ALLOWED=NO`) to prove the export and compile without an Apple ID. `--help` lists every setting. | **Works on the user's iPhone 13 Pro** (D-058): signed build, install, launch and log summary. Without an Xcode sign-in the script stops with "SIGNING NOT SET UP" and exit code 3. **Shader baker on by default since 2026-12-05 (D-084)**: measured on the phone, numbers below. |
| `export_ios_device.sh --release` | The store build, with any of the modes above: Godot's release template, Xcode's Release configuration, preset `iOS release`. See "The release build". | **Built and archived unsigned (2026-12-26).** Not signed, installed or uploaded yet. |
| `check_release.py`, `strip_pack.gd` | What a release build must be, and the tool that drops the shader copies an iPhone never reads. `--release` runs both. `python3 -I tools/build/check_release.py` alone is the quick check after a merge. | **Work (2026-12-26).** |
| `export_ios_sim.sh` | Exports the iOS Xcode project and builds it for the iPhone simulator. `--run` installs, launches and captures a screenshot. | **Boot and logic checks only.** No renderer draws on the iOS simulator here (D-044). Since Phase 3 the app loads `main.tscn` with 0 script errors, then crashes about a frame later with SIGSEGV in Godot's `RasterizerCanvasGLES3::_render_items`, because the simulator's OpenGL can't compile shaders or allocate buffers. Before Phase 3 it only showed a blank screen. See the iOS note on `production/board.md`. |
| `retarget_ios_sim_lib.py`, `ios_sim_metal_stubs.m` | **Unofficial workaround.** The stock 4.7.2 iOS template ships an x86_64-only simulator library, while this Mac's only simulator runtime is arm64-only. These rebuild the arm64 *device* library for the simulator platform and stub two Metal constants missing from the simulator SDK. | **Simulator boot checks only. Never use for device or release builds.** Drop them when an official template ships an arm64 simulator library. |
| `build_sourdough_ios.sh`, `gen_godot_headers.py` | Builds our own iOS plugin, `SourdoughIOS` (D-128, ADR-021, architecture §18.1), from `native/ios/sourdough_ios/` into `ios/plugins/SourdoughIOS.debug.xcframework` and `.release.xcframework`. `--check` rebuilds into a temporary folder and compares with the committed libraries. See "The SourdoughIOS plugin" below. | **Works (2026-12-22).** Builds in about 9 s. Two runs give byte-identical libraries. The `--verify` export links it. Not yet run on the iPhone. |
| `export_android_debug.sh` | Exports a debug APK from the prebuilt Android template (no Gradle). `--run` installs it on a running emulator, launches it and captures a screenshot and logcat. | **Deferred to the Android phase (D-054).** Not run since Phase 2, when it worked on the Pixel_9 AVD (Android 16, arm64) with the Vulkan Mobile renderer. The emulator GPU is software (llvmpipe), so its timings are not phone numbers. |

## iPhone builds (`export_ios_device.sh`)

**Local settings.** Copy `local.env.example` to `local.env` in this folder. `local.env` is gitignored. Every setting is optional. The environment wins over the file, even an empty value: `IOS_DEVICE= tools/build/export_ios_device.sh ...` ignores the file's `IOS_DEVICE` for that run and detects the phone.

| Setting | Unset means |
|---|---|
| `IOS_TEAM_ID` | Read from this Mac's Apple Development certificate (the certificate's team field), then from the Apple ID signed in to Xcode. |
| `IOS_DEVICE` | The paired physical iPhone in `xcrun devicectl list devices`. With more than one paired, the script won't guess: it lists them (model, iOS version and masked name) and stops with exit code 2 before any build or install. This Mac has two paired iPhone 13 Pros, so keep `IOS_DEVICE` in `local.env`. A UDID, serial number or name works. |
| `IOS_BUNDLE_ID` | `io.github.obroshnij.sourdough.dev`. The committed presets keep the `com.example.sourdough` placeholder, except `iOS release`, which has the store id. |

| `IOS_RELEASE_BUNDLE_ID` | `io.github.obroshnij.sourdough`, the store app's id, from the `iOS release` preset (D-145). Another id is for a test install only: `--archive` refuses it. |

The team ID and bundle id are passed to `xcodebuild` as `DEVELOPMENT_TEAM` and `PRODUCT_BUNDLE_IDENTIFIER`. They never touch a tracked file, so `git status` stays clean after a run. The exported Info.plist reads the bundle id from `$(PRODUCT_BUNDLE_IDENTIFIER)`.

**Privacy.** The team ID, UDID, serial number and device name are masked in all output: at most the first 3 characters plus "…", and fewer for short values. The raw logs in `build/logs/` are not masked. `build/` is gitignored; never commit or share those logs.

**First run on the iPhone** (the user does steps 1 to 3; the studio never handles Apple ID credentials):

1. Xcode > Settings > Accounts > + > Apple ID. A free Personal Team is enough.
2. On the iPhone, Developer Mode is on (Settings > Privacy & Security > Developer Mode). It already was on 2026-11-27.
3. Unlock the iPhone and keep it unlocked during the build. Then run `tools/build/export_ios_device.sh --run`. With `--run` the build targets the phone itself, so `-allowProvisioningDeviceRegistration` can register it with the free team. A device build waits for the phone and times out after about 60 s if it is locked.
4. The first launch fails until you trust the developer: Settings > General > VPN & Device Management > your Apple ID > Trust. Then run `tools/build/export_ios_device.sh --launch-only`.

**What `--run` prints**, labeled with the phone's model, for example "iPhone 13 Pro (device)": the renderer line, script, engine and shader error counts, launch to first engine line and to `main.tscn` loaded (Mac clock, includes the Wi-Fi log transfer), and engine start to `main.tscn` loaded (phone clock). After `WAIT_S` seconds (default 20) the script stops the app. Open it from the home screen to play. These are real device numbers (D-058). They replace Mac estimates where they exist (D-004).

**How the log is captured.** Godot logs to the unified log (os_log) on iOS, not to stdout. The script launches with `OS_ACTIVITY_DT_MODE=YES`, which copies os_log lines to stderr, as Xcode does. `devicectl ... --console` then streams them back. Every line in `build/logs/ios-device-console-*.log` starts with the Mac arrival time.

**How long an install lasts.** The Apple account is a paid individual one (D-140), and its development profile lasts a year. An app signed by a free Personal Team expires after 7 days; run `--run` again to refresh it.

**Shader baker.** The script reads `shader_baker/enabled` of the `PRESET` in `export_presets.cfg`:

| Preset | Baker | Export | Needs |
|---|---|---|---|
| `iOS` (default, D-084) | on | windowed: a Godot window opens on the Mac for the export, because the baker needs a rendering device | Xcode's Metal Toolchain (D-072). Check: `xcodebuild -showComponent MetalToolchain` says `Status: installed` |
| `iOS (no shader baker)` (fallback) | off | headless, no GPU needed | nothing extra |

The import is always headless. A windowed export rewrites `project.godot`; the script snapshots it first and puts it back ("Note: the export rewrote project.godot; restored it."). A baker preset without the Metal Toolchain stops before the import with exit code 2 and says how to fix it. An unknown `PRESET` also stops with exit code 2. A headless export of a baker preset bakes nothing and says nothing: its pack is byte for byte the no-baker pack (checked 2026-12-05 with `--export-pack`). That is why the script exports baker presets windowed.

**What the baker needs from us (2026-12-26).** Godot looks up a baked shader by a group name (renderer settings and engine code) and a version name (the material's code). A file under any other name is never read and nothing warns. The phone then compiles the shader and keeps it in its own cache, which survives a reinstall, so only the first launch after a shader change is slow. Until 2026-12-26 no 3D shader in our pack ever matched, for three reasons, each now covered:

| Cause | Fix | Check |
|---|---|---|
| The Mac bakes with the Mac's renderer settings. Two of them have other values on phones and are part of the names | `project.godot` sets the phone's values for every platform: `texture_array_reflections=false`, `force_lambert_over_burley=true` | `tests/unit/core/test_shader_bake.gd` |
| The baker visits only materials saved in files. The game builds its own in code | `src/main/shader_bake.tscn` holds one of each. The game never loads it | the same test: it walks the real world and the share card |
| Godot's export cache compares only a scene's own file, so an edited shader was never baked again | `export_ios_device.sh` clears `.godot/exported` first | `check_shader_bake.py`, on every export |

After adding a shader, or a stock material with new modes or flags, run this and commit the scene (the test says so too):

```bash
/Applications/Godot.app/Contents/MacOS/Godot --headless --path . -s res://tools/build/shader_bake.gd -- --write   # "SHADER_BAKE PASS 29 materials in res://src/main/shader_bake.tscn"
```

`check_shader_bake.py` also compares a pack with a `--verbose` log from the phone or the Mac: `python3 -I tools/build/check_shader_bake.py build/ios-device/Sourdough.pck --log <log>`. It fails when that run missed a shader the pack doesn't hold. A Godot upgrade changes the group name, and the check then says so: read the new one from a phone log and update `PHONE_GROUP`.

**Testing a first launch.** An app that was installed before has a warm cache, so 0 misses there proves nothing. A new `IOS_BUNDLE_ID` installs a second app with an empty cache and leaves the real one and its starter alone. Never delete the real app for this: that deletes the starter.

| Mac estimate, not a phone number | Not baked | Baked |
|---|---|---|
| Shaders missed on an empty cache, editor binary | 62 | 1, which only the editor binary asks for |
| The same with the macOS export template | not run | 0 |
| First jar frame, empty cache, first run ever | 10811.0 ms | 2752.1 ms |
| First jar frame, empty cache, second run (macOS keeps its own compiled copies) | 2608.2 ms | 1215.3 ms |
| A whole feed by hand, empty cache | not run | 0 misses, 0 pipelines compiled while drawing, max frame 24.6 ms |
| First Share, empty cache | 173.5 ms | 137.4 ms the first time ever, 43.8 ms after. A warm cache gives 38.0 ms |

The export takes about 70 s on this Mac, and the PCK is 41,779 KiB, up from 16,312 KiB. About half of the baked 3D shaders are 32-bit copies that Godot always adds and Metal never uses. A release build leaves them out (below).

Measured 2026-12-05 (D-084), with a warm shader cache on the phone in both columns, so these launch times say nothing about the baker. Phone lines are "iPhone 13 Pro (device)", iOS 26.6, launch 1 and 2 after a reinstall; build lines are this Mac:

| | `iOS` (baker) | `iOS (no shader baker)` |
|---|---|---|
| Engine start to `main.tscn` loaded, iPhone 13 Pro (device) | 473 / 451 ms | 485 / 534 ms |
| First jar frame, iPhone 13 Pro (device) | 766.0 / 719.7 ms | 736.1 / 851.6 ms |
| Idle `[render]`, iPhone 13 Pro (device) | 30.3 / 30.4 fps, max frame 34.4 / 34.1 ms | 30.5 fps, max frame 34.5 ms |
| Errors on the phone | only the known `mouse_get_position()` engine error | the same |
| Godot export (Mac) | 20 to 25 s, windowed, 222 bake steps | about 5 s, headless |
| PCK | 9,889 KiB | 4,856 KiB |
| `Sourdough.app` (`du -sk`) | 113,380 KiB | 108,348 KiB |

**The 3 `en.csv` lines in a baker export.** It prints `Resource file not found:  (expected type: Translation)`, `Failed loading resource: res://src/i18n/en.csv.` and `Condition "res.is_null()" is true. Returning: p_path` (from `_export_customize`). They appear only when the baker really runs: neither a headless `iOS` export nor a windowed no-baker export prints them. The baker's export step loads each imported resource to look for shaders. `en.csv` uses the `csv_translation` importer, which writes one file per locale (`files=[...]` in `en.csv.import`) and no single `path=`, so loading `res://src/i18n/en.csv` resolves to an empty path and fails. Godot then keeps the file as it is. The pack still has `en.en.translation` byte for byte (37,956 bytes), the game loads that file directly (`src/core/i18n_loader.gd`), and it loads on the phone. They are harmless; nothing in `tools/build/` can stop them.

## The release build (`export_ios_device.sh --release`, Phase 9)

```bash
python3 -I tools/build/check_release.py                 # quick, about 30 s, no window: run it after every merge
tools/build/export_ios_device.sh --release --verify     # unsigned, proves export, compile and every check
tools/build/export_ios_device.sh --release --run        # signed, installs and launches on the iPhone
tools/build/export_ios_device.sh --release --launch-only
tools/build/export_ios_device.sh --release --archive --build=1            # signed .xcarchive for the store, never uploads
tools/build/export_ios_device.sh --release --archive --build=1 --verify   # the same, unsigned, to prove it builds
```

**The store id** is `io.github.obroshnij.sourdough` (D-145). It can't change after the first upload, so the `iOS release` preset, `check_release.py` and `test_release_preset.gd` all pin it. The store app installs beside the development app and starts a new game. The id was registered by hand on developer.apple.com on 2026-12-26. A signed archive doesn't do it: it uses the team's wildcard profile. A new upload needs a new build number (`--build=2`).

| | Debug build | Release build |
|---|---|---|
| Preset, output | `iOS`, `build/ios-device*` | `iOS release`, `build/ios-release*` |
| Godot template and plugin libraries | debug | release |
| Our development files (`src/**/dev`) | in the pack | only `dev_flags.gd`, which reads nothing in a release build |
| Pack | about 41,800 KiB | 26,848 KiB |
| 32-bit shader copies | in the pack | left out: 31 files, 14.5 MiB |
| App, unsigned | 141 MiB | 111 MiB: engine binary 83, pack 26. In an archive 88 MiB, because Xcode strips the binary to 60 |

**What stops a release build** (`check_release.py`, exit 1):

| Step | Checks |
|---|---|
| `stripped` | Only 3D shader copies outside the iPhone's group are gone, each has its twin in the group, and every other file is the same bytes |
| `pack` | Only game folders; no dev, test, spike, capture or tool file; exactly the game's own scenes; none of the dev classes |
| `boot` | The pack starts twice in Godot's macOS release template with an empty home folder: a new game, then its save. No script or engine error |
| `check_shader_bake.py` | Every material is in the group the iPhone asks for |
| `archive` | Only with `--archive`: the id, version and build Organizer reads, one app inside, crash symbols that match it, then the `app` checks |
| `app` | The store id, version, build, release engine, iPhone only, iOS 15.0, SDK, encryption flag, permission lines, privacy manifest against the APIs in the binary, icon opacity, and the pack again |

**Why `boot` matters.** A script that names a missing class doesn't parse, and the store build has no dev classes. So `main.gd` loads the F3 panel and `world.gd` loads the device probe by path, inside a debug check. LINT-10 and `tests/unit/core/test_release_preset.gd` guard that in the gate.

**Why the pack is rewritten.** Godot 4.7.2 always bakes both copies and has no setting for it. `strip_pack.gd` copies the rest with `PCKPacker`, the engine's own pack writer, and refuses a pack format it doesn't know. The two phone logs of 2026-12-26 with shader misses ask for 11 shaders and 1, and all are in the smaller pack.

**Version.** `config/version` in `project.godot` is the only source: the presets leave theirs empty, and saves and the Credits page read the setting. The build number is `application/version` in each iOS preset.

**Reading a release build on the phone.** Our own lines (`[device]`, `[timing]`, `[feed]`, `[render]`, `[share]`) are debug only. What is left: Godot's own log with `--verbose` (engine version, renderer, script and engine errors, each loaded file, each shader it had to compile), which `--run` summarizes, crash reports, and the save files. That the log comes through from a release build is not yet seen on a phone.

**Permission lines.** Godot writes blank camera, microphone and photo library lines, and Apple says a purpose string must not be blank. The script removes the camera and photo library ones, because nothing in the binary asks for them. The microphone line stays with a text (`privacy/microphone_usage_description`, words in `docs/game-copy.md`): the engine's sound code contains the request, though the game never makes it.

**Upload to the store.** `tools/build/export_ios_device.sh --release --archive --build=N` makes `build/Sourdough-<version>-<N>.xcarchive`, checks it and prints the version and build. N must be new for every upload.
Then the user runs `open build/Sourdough-<version>-<N>.xcarchive`, and in Organizer clicks Distribute App, picks App Store Connect and clicks Distribute, signed in with their own Apple ID ([Apple's steps](https://developer.apple.com/documentation/xcode/distributing-your-app-for-beta-testing-and-releases)).

The archive is signed with "Apple Development", which is what automatic signing uses, and Organizer signs it again for the store. The script never uploads and never calls `xcodebuild -exportArchive`. Only the unsigned archive has been made so far.

## The SourdoughIOS plugin (`build_sourdough_ios.sh`)

Our own first-party plugin, in Objective-C++ (`native/ios/sourdough_ios/`). It opens the system share sheet for a picture file and reads the system text size (architecture §18.1 to §18.4). It links only Foundation and UIKit, uses no Photos framework and makes no network call. The `.gdip` in `ios/plugins/` enables it, and every iOS preset turns it on (`plugins/SourdoughIOS=true`). Its `[plist]` adds `NSPhotoLibraryAddUsageDescription`, word for word from `docs/game-copy.md` §3.9.3; `tools/i18n/check_copy.py` fails if the two differ.

```bash
tools/build/build_sourdough_ios.sh           # rebuild ios/plugins/SourdoughIOS.{debug,release}.xcframework
tools/build/build_sourdough_ios.sh --check   # rebuild in a temp folder; "identical to the committed one" twice, exit 0
```

**Source.** It needs the Godot 4.7.2 engine headers and nothing else. The script reads the user-approved archive `~/dev/godot-4.7.2-src/download/godot-4.7.2-stable.tar.xz` (47,744,300 bytes, D-128), checks its size and SHA-256, and extracts only `core/`, four platform headers, four Python files and the two license files (7.7 MB) to `~/dev/godot-4.7.2-src/extract/`. `GODOT_SRC_ROOT` moves that folder. **It never downloads anything.** A missing or wrong archive stops it with exit code 2.

**Generated headers.** Godot generates six headers in its own SCons build (`gdvirtual.gen.h`, `version_generated.gen.h` and others). SCons isn't installed here, so `gen_godot_headers.py` imports Godot's own generator functions from the extracted source and writes them to `~/dev/godot-4.7.2-src/gen/`. The version header says `4.7.2.stable.official`, as the export templates do.

**Flags** follow Godot 4.7.2's own iOS template build (`platform/ios/detect.py` and `SConstruct`), because the plugin's objects must match the template's C++ object layout: arm64, iOS 14.0, `gnu++17`, no exceptions, ARC, hidden visibility. The debug library adds `DEBUG_ENABLED` and `-O2` (like `template_debug`), the release library `-O3` (like `template_release`). `DEBUG_ENABLED` changes `Object`'s layout, so the export must pick the library that matches its template; Godot does that from the `.debug` and `.release` folder names. The SDK prints one libc++ warning that iOS 14.0 is below its floor; Godot's own templates target 14.0 too, and the script hides only that warning.

**Reproducible.** `-ffile-prefix-map` keeps local folder names out of the objects, and `ZERO_AR_DATE=1` zeroes the archive dates. The script fails if a library contains a home folder path or a network API name (`NSURLSession`, `NSURLConnection`, `CFNetwork`, `nw_connection`), and prints the Objective-C classes the library uses.

**Slices.** Device only (`ios-arm64`), like the notification plugin. There is no simulator slice, and the simulator export can't link this plugin; the simulator build is a boot check only anyway (D-044).

**Checked 2026-12-22** (Mac): debug library 63,584 bytes, release 55,440 bytes. `export_ios_device.sh --verify` exported the `iOS` preset (baker on) and built unsigned with `** BUILD SUCCEEDED **`. The exported project's plugin hook calls `notification_scheduler_plugin_init()` then `sourdough_ios_init()`, the app links `sourdough_ios_init` and `sourdough_ios_deinit`, the linked library is the debug one byte for byte, `Info.plist` carries the photo line, and the launch storyboard has the B launch color #B1B4B5. Nothing here ran on the iPhone yet.

## Notes

- The simulator and Android scripts export windowed so their baker presets can run. A windowed export rewrites `project.godot`, and those scripts restore it automatically.
- Shader baker: the "iOS" and "Android" presets keep it on, and their "(no shader baker)" twins have it off. The Android presets are untouched until the Android phase (D-054).
- The Android export reads the JDK from Godot's own editor setting `export/android/java_sdk_path` (`JAVA_HOME` alone isn't enough). D-053 left it empty on this Mac until the Android phase.
- The Android debug keystore lives outside the repo, at `~/Library/Application Support/Godot/keystores/debug.keystore`. No keystore, password, certificate, provisioning profile or signing file is ever committed.
