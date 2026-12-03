extends CoreCase
## Phase 5 build and debug seams: --qa-save-loop is inert outside debug builds (QA's SAVE-22 hook), its
## output lines, the license files the credits page reads (ux-design §21.4) and the debug device report.
## Owner: T1.

const OFL_FILES: Array[String] = ["res://assets/fonts/figtree/OFL.txt", "res://assets/fonts/fraunces/OFL.txt"]
const PLUGIN_LICENSE: String = "res://ios/plugins/NotificationSchedulerPlugin.LICENSE.txt"
const PLUGIN_LICENSE_SOURCE: String = "res://third_party/godot-notification-scheduler/LICENSE"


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
	check_eq(seen, 2, "both iOS presets")


func test_the_engine_license_data_is_there_and_the_device_report() -> void:
	check(Engine.get_license_text().length() > 500, "Godot's license text")
	check(Engine.get_copyright_info().size() > 1, "the copyright entries")
	check(Engine.get_license_info().size() > 1, "the license texts")
	var s := GameSession.new()
	s.setup(FakeClock.new(T0), SaveStore.new(fresh_dir("p5_report")))
	var lines: PackedStringArray = s.print_device_report(false)
	check_eq(lines.size(), 3, "three lines")
	check(lines[0].begins_with("[device] notifications: singleton false, backend stand-in"), "desktop: the stand-in")
	check(lines[1].begins_with("[device] licenses: license text "), "license counts")
	s.free()
	check_eq(GameSession.masked_path("/var/mobile/Containers/Data/Application/0A1B2C3D-0000-4E5F-8A9B-0123456789AB/Documents"),
		"/var/mobile/Containers/Data/Application/<id>/Documents", "the container id is masked")
	check_eq(GameSession.masked_path("/Users/someone/Library/Application Support/Godot/app_userdata/Sourdough"),
		"~/Library/Application Support/Godot/app_userdata/Sourdough", "a home folder is masked")


## The iOS privacy manifest (PrivacyInfo.xcprivacy) must agree with "Data Not Collected". Godot 4.7.2 writes it from
## the preset: no tracking, no collected data types, and its own required-reason APIs (file timestamps DDA9.1 and
## C617.1, system boot time 35F9.1, disk space E174.1 and 85F4.1). The notification plugin adds NSUserDefaults for
## its own cache: reason CA92.1, which is bit value 4 of privacy/user_defaults_access_reasons in 4.7.2 (1 gives
## 1C8F.1 and 2 gives AC6B.1, checked by export, Phase 5).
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
		check(not bool(cfg.get_value(opts, "privacy/tracking_enabled", false)), "%s: no tracking" % name)
		check(str(cfg.get_value(opts, "privacy/tracking_domains", "")).replace("[]", "").replace("PackedStringArray()", "")
			.strip_edges().is_empty(), "%s: no tracking domains" % name)
		for key: String in cfg.get_section_keys(opts):
			if key.begins_with("privacy/collected_data/") and key.ends_with("/collected"):
				check(not bool(cfg.get_value(opts, key, false)), "%s: %s stays off" % [name, key])
	check_eq(seen, 2, "both iOS presets")
