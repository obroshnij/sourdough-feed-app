extends TestCase
## LINT-COLOR (test-plan §2.7 and §3D.10, architecture §18.10 U0, D-128): every color in src/ui comes from the
## theme. Outside src/ui/theme/, no .gd, .tscn or .tres may hold a color literal: `Color(...)`, a named constant
## (`Color.WHITE`), `Color8(...)`, a static constructor (`Color.from_hsv(...)`, `Color.html(...)`, a QA addition)
## or a 6-digit hex (`#2f193b`, also the first six of an 8-digit one). The bare type name is fine
## (`var c: Color`, `-> Color`). The sanctioned paths are UiPalette's named colors, `UiPalette.faded()`,
## `UiPalette.NO_TINT` and `UiPalette.CLEAR`. GDScript comments are stripped, strings are kept, so a hex
## in a string counts and a comment that names a color doesn't.

const UI_DIR := "res://src/ui"
const THEME_DIR := "res://src/ui/theme/"
const EXTS: PackedStringArray = ["gd", "tscn", "tres"]
const FIX := "use a UiPalette color, UiPalette.faded(), NO_TINT or CLEAR (src/ui/theme/ui_palette.gd)"

const RULES: Array[Array] = [
	["\\bColor\\s*\\(", "Color("],
	["\\bColor\\.[A-Z]", "Color.CONSTANT"],
	["\\bColor8\\b", "Color8"],
	["\\bColor\\.(from_\\w+|html|hex|hex64)\\s*\\(", "Color constructor"],
	["#[0-9a-fA-F]{6}", "hex color"],
]


func test_lint_color_ui_has_no_color_literals_outside_theme() -> void:
	var files: PackedStringArray = ui_files()
	check(files.size() > 30, "src/ui scanned outside theme/ (%d files)" % files.size())
	var rules: Array[Array] = QaCode.compile(RULES)
	var found: PackedStringArray = PackedStringArray()
	for path: String in files:
		var text: String = FileAccess.get_file_as_string(path)
		if path.get_extension() == "gd":
			text = QaCode.strip_gd_comments(text)
		found.append_array(QaCode.hits(path, text, rules))
	check(found.is_empty(), "color literals in src/ui outside theme/; %s:\n%s" % [FIX, "\n".join(found)])


## The scan catches every literal form, skips comments, and leaves the type name and the palette alone.
func test_lint_color_catches_literals_and_skips_the_type_name() -> void:
	var gd: String = "\n".join(PackedStringArray([
		"var a: Color = Color(1, 0, 0)",
		"var b := Color.WHITE",
		"var c := Color8(255, 0, 0)",
		"var d := Color.html(\"#2f193b\")",
		"var e: Color = UiPalette.INK",
		"func f(c: Color) -> Color:",
		"var g := UiPalette.faded(UiPalette.INK, 0.5)",
		"# Color(1, 0, 0) and #2f193b only in a comment",
		"var h := ColorRect.new()",
		"var i := my_Color(1)",
		"modulate = UiPalette.NO_TINT",
		"var j := Color.from_hsv(0.5, 1.0, 1.0)",
		"const K := \"#92C9D6\"",
		"var l := UiPalette.CLEAR  # was Color.TRANSPARENT",
		"var m: Array[Color] = [UiPalette.INK]",
		"var n := Color(\"#fff\")",
	]))
	var got: PackedStringArray = QaCode.hits("s.gd", QaCode.strip_gd_comments(gd), QaCode.compile(RULES))
	check_eq(_where(got), ["s.gd:1 Color(", "s.gd:2 Color.CONSTANT", "s.gd:3 Color8",
		"s.gd:4 Color constructor, hex color", "s.gd:12 Color constructor", "s.gd:13 hex color", "s.gd:16 Color("],
		"every literal form counts; the type name, the palette and comments don't")
	var tscn: String = "theme_override_colors/font_color = Color(0.2, 0.1, 0.2, 1)\nuid=\"uid://b2f193bab\""
	check_eq(_where(QaCode.hits("s.tscn", tscn, QaCode.compile(RULES))), ["s.tscn:1 Color("],
		"a scene's color override counts; a uid is not a hex color")


## Every .gd, .tscn and .tres under src/ui outside theme/.
static func ui_files() -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for path: String in QaCode.find_all(UI_DIR, EXTS):
		if not path.begins_with(THEME_DIR):
			out.append(path)
	return out


static func _where(hit_lines: PackedStringArray) -> Array:
	var out: Array = []
	for h: String in hit_lines:
		out.append(h.get_slice(": ", 0))
	return out
