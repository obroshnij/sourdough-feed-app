class_name LicenseText
extends RefCounted
## License texts for Credits and licenses (ux-design §21.4, D-074). The words come verbatim from the shipped
## files and the Engine's own calls, never from the catalog: legal text can't be reworded (the CLAUDE.md rule 3
## exception). Only the line breaks change, so the hard-wrapped files read well at phone widths:
## - a single line break inside a paragraph becomes a space, and a blank line ends the paragraph;
## - a line that starts a list item (`1.`, `-`, `*`, `(a)`) starts a new paragraph;
## - an all-caps line of 40 characters or fewer that stands alone (the OFL's "PREAMBLE") becomes a heading;
## - a line made only of dashes or equals signs (the OFL's rules) becomes a divider;
## - leading indents are dropped.
## Words, case and punctuation never change.

const HEADING_MAX: int = 40

## A block of a license page: KIND_PARAGRAPH, KIND_HEADING or KIND_RULE, and its text.
const KIND_PARAGRAPH: StringName = &"p"
const KIND_HEADING: StringName = &"h"
const KIND_RULE: StringName = &"rule"

## The files shown verbatim (§21.4). The plugin's LICENSE ships in the iOS presets only (T1).
const FIGTREE_OFL: String = "res://assets/fonts/figtree/OFL.txt"
const FRAUNCES_OFL: String = "res://assets/fonts/fraunces/OFL.txt"
const NOTIF_PLUGIN_LICENSE: String = "res://ios/plugins/NotificationSchedulerPlugin.LICENSE.txt"
## The engine's own entry in Engine.get_copyright_info().
const GODOT_ENTRY: String = "Godot Engine"

static var _list_item: RegEx = null
static var _rule: RegEx = null


## The file's text, or "" when it's missing or empty (an export that left it out). The page then shows the
## row's own line instead, and QA's exported-build check catches it.
static func read_file(path: String) -> String:
	if not FileAccess.file_exists(path):
		push_warning("LicenseText: %s is missing from this build" % path)
		return ""
	return FileAccess.get_file_as_string(path)


## Splits `text` into paragraph, heading and rule blocks, as the header describes.
static func reflow(text: String) -> Array[Dictionary]:
	_compile()
	var out: Array[Dictionary] = []
	var para: PackedStringArray = []
	for raw: String in text.replace("\r\n", "\n").replace("\r", "\n").split("\n"):
		var line: String = raw.strip_edges()
		if line == "":
			_flush(out, para)
			continue
		if _rule.search(line) != null:
			_flush(out, para)
			out.append({"kind": KIND_RULE, "text": ""})
			continue
		if para.is_empty() and is_heading(line):
			out.append({"kind": KIND_HEADING, "text": line})
			continue
		if not para.is_empty() and _list_item.search(line) != null:
			_flush(out, para)
		para.append(line)
	_flush(out, para)
	return out


## An all-caps line of 40 characters or fewer, with at least one letter.
static func is_heading(line: String) -> bool:
	if line.length() > HEADING_MAX or line != line.to_upper() or line == line.to_lower():
		return false
	return true


static func _flush(out: Array[Dictionary], para: PackedStringArray) -> void:
	if para.is_empty():
		return
	out.append({"kind": KIND_PARAGRAPH, "text": " ".join(para)})
	para.clear()


static func _compile() -> void:
	if _list_item != null:
		return
	_list_item = RegEx.create_from_string("^(\\d+[.)]|[-*•]|\\([A-Za-z0-9]{1,4}\\))\\s")
	_rule = RegEx.create_from_string("^[-=_]{3,}$")


## Engine.get_copyright_info()'s entry named `entry_name`, or {} when there is none.
static func copyright_entry(entry_name: String) -> Dictionary:
	for entry: Dictionary in Engine.get_copyright_info():
		if str(entry.get("name", "")) == entry_name:
			return entry
	return {}


## Every entry after Godot's own, by name, in the engine's order (the "Parts inside Godot" list).
static func part_names() -> PackedStringArray:
	var out: PackedStringArray = []
	for entry: Dictionary in Engine.get_copyright_info():
		var n: String = str(entry.get("name", ""))
		if n != GODOT_ENTRY and n != "":
			out.append(n)
	return out


## An entry's copyright lines, each as Godot's own About dialog shows them: "© " and the line.
static func copyright_lines(entry: Dictionary) -> PackedStringArray:
	var out: PackedStringArray = []
	for part: Dictionary in entry.get("parts", []):
		for line: String in part.get("copyright", []):
			var shown: String = "© " + line
			if not out.has(shown):
				out.append(shown)
	return out


## An entry's license lines in order, each once, for example "Expat and Zlib".
static func license_lines(entry: Dictionary) -> PackedStringArray:
	var out: PackedStringArray = []
	for part: Dictionary in entry.get("parts", []):
		var lic: String = str(part.get("license", ""))
		if lic != "" and not out.has(lic):
			out.append(lic)
	return out


## The license names in an entry's license lines that Engine.get_license_info() has a text for, each once.
static func license_names(entry: Dictionary) -> PackedStringArray:
	var info: Dictionary = Engine.get_license_info()
	var out: PackedStringArray = []
	for lic: String in license_lines(entry):
		for word: String in lic.replace("(", " ").replace(")", " ").replace(",", " ").split(" ", false):
			if info.has(word) and not out.has(word):
				out.append(word)
	return out


## The Godot Engine page: its copyright lines, then Engine.get_license_text().
static func godot_blocks() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for line: String in copyright_lines(copyright_entry(GODOT_ENTRY)):
		out.append({"kind": KIND_PARAGRAPH, "text": line})
	out.append_array(reflow(Engine.get_license_text()))
	return out


## One part's page: its copyright lines and license lines, then each named license's full text once, under
## the license's name as a heading. A license with no text in the engine shows only its line.
static func part_blocks(part_name: String) -> Array[Dictionary]:
	var entry: Dictionary = copyright_entry(part_name)
	var out: Array[Dictionary] = []
	for line: String in copyright_lines(entry):
		out.append({"kind": KIND_PARAGRAPH, "text": line})
	for lic: String in license_lines(entry):
		out.append({"kind": KIND_HEADING, "text": lic})
	var info: Dictionary = Engine.get_license_info()
	for lic_name: String in license_names(entry):
		out.append({"kind": KIND_RULE, "text": ""})
		out.append({"kind": KIND_HEADING, "text": lic_name})
		out.append_array(reflow(str(info[lic_name])))
	return out


## A file's page, or `fallback` as one paragraph when the file is missing from the build.
static func file_blocks(path: String, fallback: String) -> Array[Dictionary]:
	var text: String = read_file(path)
	if text.strip_edges() == "":
		var out: Array[Dictionary] = [{"kind": KIND_PARAGRAPH, "text": fallback}]
		return out
	return reflow(text)


## The characters in `blocks`, to pace the layout over frames.
static func char_count(blocks: Array[Dictionary]) -> int:
	var n: int = 0
	for b: Dictionary in blocks:
		n += str(b["text"]).length()
	return n
