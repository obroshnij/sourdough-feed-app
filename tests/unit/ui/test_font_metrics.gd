extends TestCase
## Font widths against the 0.47 em rule the copy limits assume (ux-design §17 and §18, D-029).
## Average advance per character, spaces included, over every string in en.csv. The same method gives
## Figtree 0.432 (Regular) and 0.439 (SemiBold), within 0.005 em of ux-designer's CoreText figures (0.427,
## 0.435), so the numbers are comparable.
## Fraunces is the name and sheet-title face, so it is also measured on the 24 name suggestions and
## checked where it is used. Direction B (U2, ux §26.3): Fraunces Black, SOFT 100, opsz 72, at TypeScale NAME
## and SHEET_TITLE. Every suggestion fits the 240 pt name row at 150% (33 pt) without shrinking, and every title
## stays within 2 lines in the narrowest title row at 150% (32 pt).

const RULE_EM: float = 0.47
const NAME_ROW_PT: float = 240.0
## The SE's title row (375 pt) inside the sheet's 20 pt margins, with a 48 pt button at each end (a settings
## page's Back and Close) and the row's 8 pt gaps: 375 - 40 - 48 - 48 - 16.
const TITLE_ROW_TWO_BUTTONS_PT: float = 223.0
## The same row with one button (Close, or the tour's gear): 375 - 40 - 48 - 8.
const TITLE_ROW_ONE_BUTTON_PT: float = 279.0
## Titles only ever shown in a one-button row: the save-recovered notice (a flow card with Close only,
## ui_root.gd). Every other title is checked in the two-button row.
const ONE_BUTTON_TITLES: Array[String] = ["RECOVERED_TITLE"]


func test_figtree_weights_fit_the_rule() -> void:
	var text: String = _catalog_text(false)
	for w: int in [UiFonts.WEIGHT_REGULAR, UiFonts.WEIGHT_SEMIBOLD, UiFonts.WEIGHT_BOLD, UiFonts.WEIGHT_EXTRABOLD]:
		var em: float = avg_em(UiFonts.figtree(w), text)
		print("    Figtree wght %d: %.3f em over %d chars" % [w, em, text.length()])
		check(em < RULE_EM, "Figtree %d averages %.3f em < 0.47" % [w, em])


func test_fraunces_width_and_the_name_row() -> void:
	var face: Font = _theme_face(&"NameLabel")
	var size: int = TypeScale.size(TypeScale.Role.NAME, TypeScale.SCALES.back())
	var all: float = avg_em(face, _catalog_text(false))
	var names: float = avg_em(face, _catalog_text(true))
	var fig_names: float = avg_em(UiFonts.figtree(UiFonts.WEIGHT_SEMIBOLD), _catalog_text(true))
	print("    Fraunces Black opsz %d SOFT %d WONK 0: %.3f em (catalog), %.3f em (names; Figtree SemiBold %.3f)" % [
		UiFonts.FRAUNCES_OPSZ, UiFonts.FRAUNCES_SOFT, all, names, fig_names])
	check(all < RULE_EM, "Fraunces Black averages %.3f em < 0.47 on the catalog" % all)
	var widest: float = 0.0
	for n: String in _names():
		var w: float = face.get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		widest = maxf(widest, w)
		check(w <= NAME_ROW_PT, "'%s' at %d pt is %.1f pt, fits the 240 pt row" % [n, size, w])
	print("    widest suggested name at %d pt: %.1f of 240 pt" % [size, widest])
	# A 16-character name at Fraunces' own name width, at the largest name size:
	var sixteen: float = 16.0 * names * size
	print("    16 chars at the measured name width: %.1f pt (auto-fit to 85%% covers up to %.1f pt)" % [sixteen, NAME_ROW_PT / 0.85])
	check(sixteen <= NAME_ROW_PT / 0.85, "a 16-character name fits after the 85% auto-fit")


func test_sheet_titles_stay_within_two_lines() -> void:
	var face: Font = _theme_face(&"SheetTitleLabel")
	var size: int = TypeScale.size(TypeScale.Role.SHEET_TITLE, TypeScale.SCALES.back())
	var most: int = 0
	var checked: int = 0
	var f: FileAccess = FileAccess.open("res://src/i18n/en.csv", FileAccess.READ)
	f.get_csv_line()
	while not f.eof_reached():
		var row: PackedStringArray = f.get_csv_line()
		if row.size() < 2 or not row[0].ends_with("_TITLE"):
			continue
		var width: float = TITLE_ROW_ONE_BUTTON_PT if ONE_BUTTON_TITLES.has(row[0]) else TITLE_ROW_TWO_BUTTONS_PT
		var lines: int = wrapped_lines(face, size, row[1], width)
		most = maxi(most, lines)
		checked += 1
		check(lines <= 2, "%s '%s' at %d pt wraps to %d lines in %.0f pt" % [row[0], row[1], size, lines, width])
	print("    %d titles at %d pt: at most %d lines" % [checked, size, most])
	check(checked > 40, "measured %d titles" % checked)


## Lines a Label with AUTOWRAP_WORD_SMART gives `text` at `width`.
static func wrapped_lines(font: Font, size: int, text: String, width: float) -> int:
	var p := TextParagraph.new()
	p.width = width
	p.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
	p.add_string(text, font, size)
	return p.get_line_count()


## The face the Theme gives a label type, so the check measures what ships.
static func _theme_face(type: StringName) -> Font:
	var t: Theme = ThemeBuilder.build(UiPalette.new(0.0), 1.0)
	return t.get_font(&"font", type)


static func avg_em(font: Font, text: String) -> float:
	var size: int = 100
	var total: float = 0.0
	var chars: int = 0
	var space: float = font.get_string_size(" ", HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	for word: String in text.split(" ", false):
		total += font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x + space
		chars += word.length() + 1
	return total / (float(maxi(chars, 1)) * size)


func _names() -> PackedStringArray:
	var out := PackedStringArray()
	var f: FileAccess = FileAccess.open("res://src/i18n/en.csv", FileAccess.READ)
	f.get_csv_line()
	while not f.eof_reached():
		var row: PackedStringArray = f.get_csv_line()
		if row.size() > 1 and row[0].begins_with("NAME_SUGGEST_"):
			out.append(row[1])
	return out


func _catalog_text(names_only: bool) -> String:
	if names_only:
		return " ".join(_names())
	var parts := PackedStringArray()
	var f: FileAccess = FileAccess.open("res://src/i18n/en.csv", FileAccess.READ)
	f.get_csv_line()
	while not f.eof_reached():
		var row: PackedStringArray = f.get_csv_line()
		if row.size() > 1:
			parts.append(row[1])
	return " ".join(parts)
