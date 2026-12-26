extends TestCase
## LINT-04 (AC-12.14) and LINT-10 (CLK-13's automatable part), static checks over src/.
## - LINT-04: in every .tscn, text, placeholder_text, tooltip_text and accessibility_name are empty or an
##   UPPER_SNAKE key; every literal tr("KEY") in every script is in en.csv or a pending_*.csv.
## - LINT-10: DebugClock is built only behind OS.is_debug_build() or inside a dev/ tool folder; the dev
##   flags parse to nothing in release; Main adds the F3 overlay only in debug builds. Phase 9: the store
##   build leaves src/**/dev out (architecture §17), so a game file reaches it only by path, and only
##   inside `if OS.is_debug_build()`. A release-export run of the same rule waits for Phase 5 (D-052 does
##   not waive it; it is the export check).
## Dev tools under src/**/dev/ show developer text and are never player-facing.

const SRC: String = "res://src"
const CATALOGS: PackedStringArray = [
	"res://src/i18n/en.csv", "res://src/i18n/pending_core.csv", "res://src/i18n/pending_ui.csv",
	"res://src/i18n/pending_view.csv",
]
const SCENE_PROPS: PackedStringArray = ["text", "placeholder_text", "tooltip_text", "accessibility_name"]


func test_lint_04_scene_text_is_keys_and_every_tr_key_exists() -> void:
	var keys: Dictionary[String, bool] = _catalog_keys()
	check(keys.size() > 600, "the catalog loaded (%d keys)" % keys.size())
	var key_re := RegEx.create_from_string("^[A-Z][A-Z0-9_]*$")
	var prop_re := RegEx.create_from_string("^(%s) = \"(.*)\"$" % "|".join(SCENE_PROPS))
	var bad: PackedStringArray = PackedStringArray()
	var scenes: PackedStringArray = QaFiles.find(SRC, ".tscn")
	for path: String in scenes:
		if path.contains("/dev/"):
			continue
		for line: String in FileAccess.get_file_as_string(path).split("\n"):
			var m: RegExMatch = prop_re.search(line.strip_edges())
			if m == null:
				continue
			var value: String = m.get_string(2)
			if value != "" and (key_re.search(value) == null or not keys.has(value)):
				bad.append("%s: %s = \"%s\"" % [path, m.get_string(1), value])
	var tr_re := RegEx.create_from_string("\\btr\\(\\s*&?\"([^\"]+)\"")
	var used: int = 0
	for path: String in QaFiles.find(SRC, ".gd"):
		if path.contains("/dev/"):
			continue
		for m: RegExMatch in tr_re.search_all(FileAccess.get_file_as_string(path)):
			used += 1
			var key: String = m.get_string(1)
			if key_re.search(key) == null or not keys.has(key):
				bad.append("%s: tr(\"%s\") is not a catalog key" % [path, key])
	check(scenes.size() >= 3, "scanned %d scenes and %d tr() literals" % [scenes.size(), used])
	check(bad.is_empty(), "LINT-04:\n    " + "\n    ".join(bad.slice(0, 12)))


func test_lint_10_time_controls_are_debug_only() -> void:
	var bad: PackedStringArray = PackedStringArray()
	for path: String in QaFiles.find(SRC, ".gd"):
		if path.ends_with("/debug_clock.gd") or path.contains("/dev/"):
			continue
		var lines: PackedStringArray = FileAccess.get_file_as_string(path).split("\n")
		for i: int in lines.size():
			# Phase 5: T2's DeviceProbe prints the AC-35 capture lines (b0d5bbe), debug builds only.
			if lines[i].contains("DebugClock.new(") or lines[i].contains("DevOverlay.new(") \
					or lines[i].contains("DeviceProbe.new("):
				var guarded: bool = false
				for j: int in range(maxi(0, i - 3), i):
					guarded = guarded or lines[j].contains("OS.is_debug_build()")
				if not guarded:
					bad.append("%s:%d builds a debug time control outside OS.is_debug_build()" % [path, i + 1])
	check(bad.is_empty(), "LINT-10:\n    " + "\n    ".join(bad))
	var flags: String = FileAccess.get_file_as_string("res://src/core/dev/dev_flags.gd")
	check(flags.contains("if not OS.is_debug_build():"), "DevFlags.parse() returns nothing in release builds")
	var main: String = FileAccess.get_file_as_string("res://src/main/main.gd")
	check(main.contains("const DEV_OVERLAY: String = \"res://src/core/dev/dev_overlay.gd\"\n"), "Main names the F3 overlay by path")
	check(main.contains("\tif OS.is_debug_build() and ResourceLoader.exists(DEV_OVERLAY):\n"
		+ "\t\tadd_child((load(DEV_OVERLAY) as GDScript).new() as Node)\n"), "Main adds the F3 overlay only in debug builds")
	# Phase 5 (AC-31.6, AC-35.5): T1's --qa-save-loop hook saves in a tight loop, so it must refuse to run in a
	# release build even if something calls it directly. Checked once the hook exists (T1's 39b58f2).
	var session: String = FileAccess.get_file_as_string("res://src/core/game_session.gd")
	var at: int = session.find("func start_qa_save_loop(")
	if at >= 0:
		var body: String = session.substr(at, 400).get_slice("\n", 1)
		check(body.contains("if not OS.is_debug_build()"), "start_qa_save_loop() returns at once in release builds")


## Phase 9: anything under src/**/dev loaded by path (the overlay, the probe, any later one) follows the same rule
## as DevOverlay.new( above: only inside a debug check. preload() and a scene that uses a dev file never pass,
## because both need the file at parse time and the store build doesn't have it.
func test_lint_10_dev_files_are_loaded_only_in_debug_builds() -> void:
	var sources: Dictionary[String, String] = {}
	for suffix: String in [".gd", ".tscn", ".tres"]:
		for path: String in QaFiles.find(SRC, suffix):
			if not path.contains("/dev/"):
				sources[path] = FileAccess.get_file_as_string(path)
	var used: PackedStringArray = PackedStringArray()
	var bad: PackedStringArray = _dev_path_uses(sources, used)
	check(bad.is_empty(), "LINT-10:\n    " + "\n    ".join(bad))
	check("res://src/main/main.gd" in used and "res://src/view/world.gd" in used,
		"the rule saw Main load the overlay and World load the probe (%s)" % ", ".join(used))


## The rule catches what it is for: each of these must be refused, and the last one accepted.
func test_lint_10_the_dev_load_rule_has_teeth() -> void:
	const D: String = "const P: String = \"res://src/view/dev/x.gd\"\n"
	var refused: Dictionary[String, String] = {
		"no check at all": D + "func a() -> void:\n\tadd_child(load(P).new())\n",
		"after the check's block": D + "func a() -> void:\n\tif OS.is_debug_build():\n\t\tpass\n\tadd_child(load(P).new())\n",
		"a check that can be skipped": D + "func a() -> void:\n\tif OS.is_debug_build() or b:\n\t\tadd_child(load(P).new())\n",
		"a check turned around": D + "func a() -> void:\n\tif not OS.is_debug_build():\n\t\tadd_child(load(P).new())\n",
		"the else branch": D + "func a() -> void:\n\tif OS.is_debug_build():\n\t\tpass\n\telse:\n\t\tadd_child(load(P).new())\n",
		"a path in place": "func a() -> void:\n\tload(\"res://src/view/dev/x.gd\")\n",
		"a path in parts": "func a() -> void:\n\tload(\"res://src/view/\" + \"dev/x.gd\")\n",
		"preload, even in a check": "func a() -> void:\n\tif OS.is_debug_build():\n\t\tpreload(\"res://src/view/dev/x.gd\")\n",
	}
	for why: String in refused:
		check(not _dev_path_uses({"res://src/a.gd": refused[why]}, PackedStringArray()).is_empty(), "refused: %s" % why)
	check(not _dev_path_uses({"res://src/a.tscn": "[ext_resource path=\"res://src/view/dev/x.gd\"]"},
		PackedStringArray()).is_empty(), "refused: a scene that uses a dev file")
	check(not _dev_path_uses({"res://src/a.gd": D, "res://src/b.gd": "func b() -> void:\n\tload(A.P)\n"},
		PackedStringArray()).is_empty(), "refused: another file's path const")
	check(_dev_path_uses({"res://src/a.gd": D + "func a() -> void:\n\tif OS.is_debug_build() and ResourceLoader.exists(P):\n"
		+ "\t\tvar s: GDScript = load(P)\n\t\tif s:\n\t\t\tadd_child(s.new())\n"}, PackedStringArray()).is_empty(), "accepted: inside the check")


## Every line of `sources` ({path: text}) that reaches a file under a dev/ folder outside a debug check. `used`
## collects the paths of the files that reach one at all. A const that only holds a path is no use; its name is.
func _dev_path_uses(sources: Dictionary[String, String], used: PackedStringArray) -> PackedStringArray:
	var path_re := RegEx.create_from_string("\"[^\"]*\\bdev/[^\"]*\"")
	var const_re := RegEx.create_from_string("^\\s*const\\s+(\\w+)\\s*(?::\\s*\\w+\\s*)?:?=\\s*\"[^\"]*\\bdev/[^\"]*\"\\s*$")
	var names: PackedStringArray = PackedStringArray()
	for path: String in sources:
		for line: String in sources[path].split("\n"):
			var m: RegExMatch = const_re.search(line)
			if m != null and not m.get_string(1) in names:
				names.append(m.get_string(1))
	var name_re: RegEx = null if names.is_empty() else RegEx.create_from_string("\\b(?:%s)\\b" % "|".join(names))
	var bad: PackedStringArray = PackedStringArray()
	for path: String in sources:
		var lines: PackedStringArray = sources[path].split("\n")
		for i: int in lines.size():
			var line: String = lines[i]
			if line.strip_edges().begins_with("#") or const_re.search(line) != null:
				continue
			var m: RegExMatch = path_re.search(line)
			if m == null and name_re != null:
				m = name_re.search(line)
			if m == null:
				continue
			if not path in used:
				used.append(path)
			if not path.ends_with(".gd") or line.contains("preload("):
				bad.append("%s:%d needs a dev file at parse time, and the store build has none" % [path, i + 1])
			elif not _in_debug_check(lines, i, m.get_start()):
				bad.append("%s:%d uses a dev file outside `if OS.is_debug_build()`" % [path, i + 1])
	return bad


## True when line `at` (from column `col`) runs only in a debug build: the line's own `if`, or one it is nested in,
## starts with OS.is_debug_build() and has no `or`.
func _in_debug_check(lines: PackedStringArray, at: int, col: int) -> bool:
	const CHECK: String = "if OS.is_debug_build()"
	var own: String = lines[at].substr(0, col).strip_edges()
	if own.begins_with(CHECK + " and ") and not lines[at].contains(" or "):
		return true
	var depth: int = _indent(lines[at])
	for i: int in range(at - 1, -1, -1):
		var text: String = lines[i].strip_edges()
		if text.is_empty() or text.begins_with("#") or _indent(lines[i]) >= depth:
			continue
		depth = _indent(lines[i])
		if (text == CHECK + ":" or text.begins_with(CHECK + " and ")) and not text.contains(" or "):
			return true
	return false


func _indent(line: String) -> int:
	return line.length() - line.lstrip("\t").length()


static func _catalog_keys() -> Dictionary[String, bool]:
	var keys: Dictionary[String, bool] = {}
	for path: String in CATALOGS:
		var lines: PackedStringArray = FileAccess.get_file_as_string(path).split("\n")
		for i: int in range(1, lines.size()):
			var key: String = lines[i].get_slice(",", 0).strip_edges()
			if key != "":
				keys[key] = true
	return keys
