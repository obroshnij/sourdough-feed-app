extends CoreCase
## Phase 5 build and debug seams: --qa-save-loop is inert outside debug builds (QA's AC-31.6 hook), its
## output lines, the license files the credits page reads (ux-design §21.4) and the debug device report.
## Owner: T1.

const OFL_FILES: Array[String] = ["res://assets/fonts/figtree/OFL.txt", "res://assets/fonts/fraunces/OFL.txt"]
const PLUGIN_LICENSE: String = "res://ios/plugins/NotificationSchedulerPlugin.LICENSE.txt"
const PLUGIN_LICENSE_SOURCE: String = "res://third_party/godot-notification-scheduler/LICENSE"


class FakeSizeBackend extends NativeBridgeBackend:
	func is_supported() -> bool:
		return true


	func text_size_category() -> String:
		return "UICTContentSizeCategoryL"


func before_each() -> void:
	I18nLoader.load_all()


func test_qa_save_loop_is_inert_outside_debug_builds() -> void:
	var args: PackedStringArray = ["--qa-save-loop", "--fixture=res://x.json", "--time-scale=60"]
	var release: DevFlags = DevFlags.parse_args(args, false)
	check(not release.qa_save_loop, "a release build ignores --qa-save-loop")
	check(release.fixture == "" and release.time_scale == 1.0, "and every other flag")
	var debug: DevFlags = DevFlags.parse_args(args, true)
	check(debug.qa_save_loop and debug.fixture == "res://x.json" and debug.time_scale == 60.0, "a debug build reads them")
	var session_src: String = FileAccess.get_file_as_string("res://src/core/game_session.gd")
	check_eq(session_src.count("if OS.is_debug_build() and _flags.qa_save_loop:"), 2,
		"start() picks the QA folder and starts the loop only in a debug build")
	check(session_src.contains("func start_qa_save_loop() -> bool:\n\tif not OS.is_debug_build()"),
		"the loop itself refuses in a release build")
	var flags_src: String = FileAccess.get_file_as_string("res://src/core/dev/dev_flags.gd")
	check(flags_src.contains("static func parse() -> DevFlags:\n\tif not OS.is_debug_build():"),
		"parse() reads no arguments in a release build (LINT-10)")


func test_the_qa_lines() -> void:
	var clock := FakeClock.new(T0)
	var dir: String = fresh_dir("p5_qa_lines")
	var s := GameSession.new()
	s.setup(clock, SaveStore.new(dir))
	s.boot()
	check_eq(s.qa_loaded_line(), "QA_KILL_SAVE loaded ok=false source=none count=0 quarantined=0", "a first launch")
	check(s.apply(AdoptStarterAction.new("Bramble", &"skip")).ok, "adopt")
	s.on_background()
	s.free()
	var report: SaveLoadReport = SaveStore.new(dir).load_latest()
	var meta: Dictionary = report.payload.get("meta", {})
	var count: int = int(meta.get("save_count", -1))
	check(count > 0, "the save has a count")
	var t := GameSession.new()
	t.setup(clock, SaveStore.new(dir))
	t.boot()
	check_eq(t.qa_loaded_line(), "QA_KILL_SAVE loaded ok=true source=save.json count=%d quarantined=0" % count,
		"a relaunch names the file and its count")
	check(t.start_qa_save_loop(), "the loop starts in a debug build")
	check(not t.start_qa_save_loop(), "once")
	t._qa_save_burst()
	t.shutdown()
	var after: Dictionary = SaveStore.new(dir).load_latest().payload.get("meta", {})
	check(int(after.get("save_count", 0)) > count + 1, "a burst saves many times through the real path")
	t.free()


func test_the_license_files_ship() -> void:
	for p: String in OFL_FILES:
		var text: String = FileAccess.get_file_as_string(p)
		check(text.contains("SIL OPEN FONT LICENSE"), "%s is the OFL text" % p)
	var shipped: PackedByteArray = FileAccess.get_file_as_bytes(PLUGIN_LICENSE)
	check(not shipped.is_empty(), "the plugin license copy exists")
	check_eq(shipped, FileAccess.get_file_as_bytes(PLUGIN_LICENSE_SOURCE), "byte-for-byte the plugin's LICENSE")
	check(shipped.get_string_from_utf8().begins_with("MIT License"), "the MIT text")
	var cfg := ConfigFile.new()
	check_eq(cfg.load("res://export_presets.cfg"), OK, "presets load")
	var seen: int = 0
	for section: String in cfg.get_sections():
		if not cfg.has_section_key(section, "platform"):
			continue
		var opts: String = section + ".options"
		var platform: String = str(cfg.get_value(section, "platform", ""))
		var filter: String = str(cfg.get_value(section, "include_filter", ""))
		check(filter.contains("assets/fonts/*/OFL.txt"), "%s ships the OFL texts" % cfg.get_value(section, "name"))
		if platform == "iOS":
			seen += 1
			check(filter.contains("ios/plugins/*.LICENSE.txt"), "%s ships the plugin license" % cfg.get_value(section, "name"))
			check(bool(cfg.get_value(opts, "plugins/NotificationSchedulerPlugin", false)),
				"%s links the notification plugin" % cfg.get_value(section, "name"))
	check_eq(seen, 3, "every iOS preset, the release one too")


func test_the_engine_license_data_is_there_and_the_device_report() -> void:
	check(Engine.get_license_text().length() > 500, "Godot's license text")
	check(Engine.get_copyright_info().size() > 1, "the copyright entries")
	check(Engine.get_license_info().size() > 1, "the license texts")
	var s := GameSession.new()
	s.setup(FakeClock.new(T0), SaveStore.new(fresh_dir("p5_report")))
	var lines: PackedStringArray = s.print_device_report(false)
	check_eq(lines.size(), 4, "four lines")
	check(lines[0].begins_with("[device] notifications: singleton false, backend stand-in"), "desktop: the stand-in")
	check(lines[1].begins_with("[device] licenses: license text "), "license counts")
	check_eq(lines[3], "[device] native bridge: supported false, text size category ", "desktop: the bridge's stand-in")
	s.use_native_bridge(NativeBridge.new(FakeSizeBackend.new()))
	check_eq(s.print_device_report(false)[3],
		"[device] native bridge: supported true, text size category UICTContentSizeCategoryL", "what a working plugin gives")
	s.free()
	check_eq(GameSession.masked_path("/var/mobile/Containers/Data/Application/0A1B2C3D-0000-4E5F-8A9B-0123456789AB/Documents"),
		"/var/mobile/Containers/Data/Application/<id>/Documents", "the container id is masked")
	check_eq(GameSession.masked_path("/Users/someone/Library/Application Support/Godot/app_userdata/Sourdough"),
		"~/Library/Application Support/Godot/app_userdata/Sourdough", "a home folder is masked")


## The iOS privacy manifest (PrivacyInfo.xcprivacy) must agree with "Data Not Collected". Godot 4.7.2 writes it from
## the preset: no tracking, no collected data types, and the engine's required-reason APIs. Phase 9 declares only what
## is true for us: file timestamps C617.1 (bit value 2), system boot time 35F9.1 (1) and disk space E174.1 (1).
## Godot's own defaults add DDA9.1 and 85F4.1, which are for showing file times and disk space to the player, and the
## game shows neither. The notification plugin adds NSUserDefaults for its own cache: reason CA92.1, which is bit value
## 4 of privacy/user_defaults_access_reasons in 4.7.2 (1 gives 1C8F.1 and 2 gives AC6B.1, checked by export, Phase 5).
## check_release.py compares the built app's manifest with the APIs in its binary.
func test_the_privacy_manifest_options() -> void:
	var cfg := ConfigFile.new()
	check_eq(cfg.load("res://export_presets.cfg"), OK, "presets load")
	var seen: int = 0
	for section: String in cfg.get_sections():
		if str(cfg.get_value(section, "platform", "")) != "iOS":
			continue
		seen += 1
		var opts: String = section + ".options"
		var name: String = str(cfg.get_value(section, "name"))
		check_eq(int(cfg.get_value(opts, "privacy/user_defaults_access_reasons", 0)), 4, "%s: NSUserDefaults, CA92.1" % name)
		check_eq(int(cfg.get_value(opts, "privacy/file_timestamp_access_reasons", 0)), 2, "%s: file times, C617.1" % name)
		check_eq(int(cfg.get_value(opts, "privacy/system_boot_time_access_reasons", 0)), 1, "%s: boot time, 35F9.1" % name)
		check_eq(int(cfg.get_value(opts, "privacy/disk_space_access_reasons", 0)), 1, "%s: disk space, E174.1" % name)
		check(not bool(cfg.get_value(opts, "privacy/tracking_enabled", false)), "%s: no tracking" % name)
		check(str(cfg.get_value(opts, "privacy/tracking_domains", "")).replace("[]", "").replace("PackedStringArray()", "")
			.strip_edges().is_empty(), "%s: no tracking domains" % name)
		for key: String in cfg.get_section_keys(opts):
			if key.begins_with("privacy/collected_data/") and key.ends_with("/collected"):
				check(not bool(cfg.get_value(opts, key, false)), "%s: %s stays off" % [name, key])
	check_eq(seen, 3, "every iOS preset, the release one too")


## D-076 (art §23): both iOS presets use art's icon master and the flat launch_bg launch screen, and the boot
## splash and clear color are the same launch color, so Godot's logo never shows at launch. The files live in a
## .gdignore folder: the iOS export reads them raw (checked by export, Phase 5: Icon-1024.png is the master byte for
## byte). Phase 8 (D-130): the launch color moves from the oat #C2B79E to direction B's #B1B4B5 in one step (art's
## launch_fill.png and icon, T1's presets and project.godot, T3a's UiPalette.LAUNCH_BG).
func test_the_icon_and_launch_screen() -> void:
	const LAUNCH: Color = Color(0.6941176, 0.7058824, 0.7098039, 1)
	const ICON: String = "res://assets/icons/app/app_icon_1024.png"
	const FILL: String = "res://assets/icons/app/launch_fill.png"
	check(FileAccess.file_exists(ICON) and FileAccess.file_exists(FILL), "art's files are there")
	check(Color.html("#B1B4B5").is_equal_approx(LAUNCH), "the launch color is B's launch_bg #B1B4B5")
	var cfg := ConfigFile.new()
	check_eq(cfg.load("res://export_presets.cfg"), OK, "presets load")
	var seen: int = 0
	for section: String in cfg.get_sections():
		if str(cfg.get_value(section, "platform", "")) != "iOS":
			continue
		seen += 1
		var opts: String = section + ".options"
		var name: String = str(cfg.get_value(section, "name"))
		check_eq(str(cfg.get_value(opts, "icons/icon_1024x1024", "")), ICON, "%s: the icon master" % name)
		check_eq(str(cfg.get_value(opts, "storyboard/custom_image@2x", "")), FILL, "%s: launch @2x" % name)
		check_eq(str(cfg.get_value(opts, "storyboard/custom_image@3x", "")), FILL, "%s: launch @3x" % name)
		check(bool(cfg.get_value(opts, "storyboard/use_custom_bg_color", false)), "%s: a custom launch color" % name)
		var bg: Variant = cfg.get_value(opts, "storyboard/custom_bg_color", Color.BLACK)
		check(bg is Color and (bg as Color).is_equal_approx(LAUNCH), "%s: the launch color is #B1B4B5" % name)
	check_eq(seen, 3, "every iOS preset, the release one too")
	check(not bool(ProjectSettings.get_setting("application/boot_splash/show_image", true)), "no boot logo")
	var splash: Variant = ProjectSettings.get_setting("application/boot_splash/bg_color", Color.BLACK)
	check(splash is Color and (splash as Color).is_equal_approx(LAUNCH), "the boot splash is #B1B4B5")
	var clear: Variant = ProjectSettings.get_setting("rendering/environment/defaults/default_clear_color", Color.BLACK)
	check(clear is Color and (clear as Color).is_equal_approx(LAUNCH), "and so is the clear color")


## T3's launch and erase cover tells T2 when it lifts (ux-design §21.2 and §21.11).
func test_the_bus_has_the_screen_cover_signal() -> void:
	var bus: Script = load("res://src/core/bus.gd")
	var found: Dictionary = {}
	for s: Dictionary in bus.get_script_signal_list():
		if s["name"] == "screen_cover":
			found = s
	if check(not found.is_empty(), "Bus.screen_cover exists"):
		var args: Array = found["args"]
		check_eq(args.size(), 2, "two arguments")
		if args.size() == 2:
			check_eq([args[0]["name"], args[0]["type"], args[1]["name"], args[1]["type"]],
				["covered", TYPE_BOOL, "secs", TYPE_FLOAT], "covered: bool, secs: float")
