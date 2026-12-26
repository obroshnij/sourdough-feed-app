extends CoreCase
## Phase 9: the store build's preset. "iOS release" is "iOS" without our development files, the version comes from
## project.godot alone, and no game script names a class the release pack doesn't have. tools/build/check_release.py
## checks the exported pack and app; this catches the same mistakes in the gate, without an export. Owner: T1.

const RELEASE: String = "iOS release"
const DAILY: String = "iOS"
## D-145. The store knows the app by this id, so it can't change after the first upload.
const STORE_ID: String = "io.github.obroshnij.sourdough"
## The one file under src/**/dev that ships: Session reads DevFlags in every build, and it parses to nothing in release.
const SHIPS: PackedStringArray = ["res://src/core/dev/dev_flags.gd"]


func test_the_release_preset_is_the_daily_one_without_dev_files() -> void:
	var daily: Dictionary = _preset(DAILY)
	var release: Dictionary = _preset(RELEASE)
	if not check(not daily.is_empty() and not release.is_empty(), "both presets exist"):
		return
	for key: String in ["name", "runnable", "export_path", "exclude_filter", "application/bundle_identifier"]:
		check(daily.has(key) and release.has(key), "both have %s" % key)
		daily.erase(key)
		release.erase(key)
	check_eq(release, daily, "every other setting is the same, so what we test daily is what ships")


func test_only_the_release_preset_has_the_store_id() -> void:
	for p: Dictionary in _presets():
		var id: String = str(p.get("application/bundle_identifier" if p["platform"] == "iOS" else "package/unique_name", ""))
		check_eq(id, STORE_ID if p["name"] == RELEASE else "com.example.sourdough", "%s: its id" % p["name"])


func test_the_release_preset_leaves_every_dev_file_out() -> void:
	var release: Dictionary = _preset(RELEASE)
	var filters: PackedStringArray = str(release.get("exclude_filter", "")).replace(" ", "").split(",")
	var dev: int = 0
	for path: String in _files("res://src"):
		var skipped: bool = false
		for f: String in filters:
			skipped = skipped or path.trim_prefix("res://").matchn(f)
		if path.contains("/dev/") and not path in SHIPS and not path.ends_with(".uid"):
			dev += 1
			check(skipped, "%s stays out of the store build" % path)
		elif not path.contains("/dev/") or path in SHIPS:
			check(not skipped, "%s ships" % path)
	check(dev >= 10, "saw the dev files (%d)" % dev)
	for f: String in ["tests/*", "build/*"]:
		check(f in filters, "%s stays out too" % f)


## A script that names a missing class doesn't parse, whichever branch runs, so the store build would start without
## that script. Game code reaches a dev file by path, inside a debug check (LINT-10), and never by class name.
func test_no_game_file_names_a_class_the_store_build_lacks() -> void:
	var classes: PackedStringArray = PackedStringArray()
	var class_re := RegEx.create_from_string("(?m)^class_name (\\w+)")
	for path: String in _files("res://src"):
		if path.ends_with(".gd") and path.contains("/dev/") and not path in SHIPS:
			var m: RegExMatch = class_re.search(FileAccess.get_file_as_string(path))
			if m != null:
				classes.append(m.get_string(1))
	check(classes.has("DevOverlay") and classes.has("DeviceProbe"), "knows the dev classes (%s)" % ", ".join(classes))
	var name_re := RegEx.create_from_string("\\b(%s)\\b" % "|".join(classes))
	var string_re := RegEx.create_from_string("\"[^\"]*\"")
	for path: String in _files("res://src"):
		if not path.ends_with(".gd") or (path.contains("/dev/") and not path in SHIPS):
			continue
		var lines: PackedStringArray = FileAccess.get_file_as_string(path).split("\n")
		for i: int in lines.size():
			var code: String = string_re.sub(lines[i], "\"\"", true).get_slice("#", 0)
			var m: RegExMatch = name_re.search(code)
			if m != null:
				check(false, "%s:%d names %s, which the store build doesn't have" % [path, i + 1, m.get_string(1)])


func test_the_version_has_one_source() -> void:
	var version: String = str(ProjectSettings.get_setting("application/config/version", ""))
	check(RegEx.create_from_string("^\\d+\\.\\d+\\.\\d+$").search(version) != null, "three whole numbers (%s)" % version)
	check_eq(SaveMeta.current_version(), version, "a save carries it")
	check_eq(SaveMeta.new().app_version, version, "a new save too")
	var builds: Dictionary = {}
	for p: Dictionary in _presets():
		var ios: bool = p["platform"] == "iOS"
		check_eq(str(p.get("application/short_version" if ios else "version/name", "unset")), "",
			"%s takes the version from project.godot" % p["name"])
		builds[str(p.get("application/version" if ios else "version/code", ""))] = true
	check_eq(builds.keys().size(), 1, "one build number in every preset (%s)" % ", ".join(builds.keys()))


## Godot writes a blank microphone line when a preset sets none, and Apple refuses blank ones. The words are
## narrative's (docs/game-copy.md); check_copy.py compares them, and only this sees a preset without the option.
func test_every_ios_preset_has_the_microphone_line() -> void:
	var seen: int = 0
	for p: Dictionary in _presets():
		if p["platform"] == "iOS":
			seen += 1
			check_eq(str(p.get("privacy/microphone_usage_description", "")), "Sourdough never uses the microphone.",
				"%s: the line iOS would show" % p["name"])
	check_eq(seen, 3, "every iOS preset")


func _preset(preset: String) -> Dictionary:
	for p: Dictionary in _presets():
		if p["name"] == preset:
			return p
	return {}


## Every preset, its options merged into it.
func _presets() -> Array[Dictionary]:
	var cfg := ConfigFile.new()
	check_eq(cfg.load("res://export_presets.cfg"), OK, "presets load")
	var out: Array[Dictionary] = []
	for section: String in cfg.get_sections():
		if not cfg.has_section_key(section, "platform"):
			continue
		var p: Dictionary = {}
		for s: String in [section, section + ".options"]:
			for key: String in cfg.get_section_keys(s):
				p[key] = cfg.get_value(s, key)
		out.append(p)
	return out


func _files(dir: String) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for file: String in DirAccess.get_files_at(dir):
		out.append(dir.path_join(file))
	for sub: String in DirAccess.get_directories_at(dir):
		out.append_array(_files(dir.path_join(sub)))
	return out
