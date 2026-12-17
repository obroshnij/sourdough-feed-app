extends TestCase
## QA, Phase 6A (D-092, ux §22, test-plan AC-38.16): the info line joins the name block, and the plate keeps
## the jar region at 55% of H on the SE at 150% text only if every hint stays on one line. ux measured the
## hint row there at 307 pt for 24 pt Figtree Regular (TypeScale BODY at 150%). This measures the real glyph
## widths of every hint the HUD can show, with the font face and size the Theme uses:
##   - every STATUS_<STATE>_HINT key in en.csv (Keys.status_hint), and
##   - FORECAST_HINT filled with every WINDOW_* key, the way UiRoot._forecast_hint() fills it.
## The windowed layout matrix (layout_capture.gd) checks the same strings against the live hint label, on the
## SE 3 and the 17 Pro Max at 100% by default since D-109 (all 4 sizes and 3 text sizes by flag); this keeps
## the 6A rule, 150% included, in the headless gate. D-109 keeps checks for features already built.

## The catalog and the pending CSVs (a reworded hint may land in a pending file first).
const CSVS: Array[String] = ["res://src/i18n/en.csv", "res://src/i18n/pending_core.csv",
	"res://src/i18n/pending_view.csv", "res://src/i18n/pending_ui.csv"]
## ux §22: the SE's hint row at 150% text, in pt.
const SE_HINT_ROOM_PT: float = 307.0
const LARGEST: float = 1.5


func before_each() -> void:
	I18nLoader.load_all()


func test_every_hint_fits_one_line_on_the_se_at_150_percent() -> void:
	var font: FontVariation = UiFonts.figtree(UiFonts.WEIGHT_REGULAR)
	var size: int = TypeScale.size(TypeScale.Role.BODY, LARGEST)
	check_eq(size, 24, "the hint's size at 150% (ux §22 measured at 24 pt)")
	var keys: PackedStringArray = _keys()
	var hints: Dictionary[String, String] = {}
	for k: String in keys:
		if k.begins_with("STATUS_") and k.ends_with("_HINT"):
			hints[k] = String(TranslationServer.translate(StringName(k)))
	var windows: int = 0
	for k: String in keys:
		if k.begins_with("WINDOW_"):
			windows += 1
			hints["FORECAST_HINT+" + k] = Keys.format(&"FORECAST_HINT", {"window": k})
	check(hints.size() >= 12 + 1, "found the status hints (%d strings in all)" % hints.size())
	check(windows >= 1, "found the WINDOW_* keys (%d)" % windows)
	var widest: float = 0.0
	var widest_id: String = ""
	var over: Array[String] = []
	for id: String in hints:
		var text: String = hints[id]
		check(text != "" and text != id.get_slice("+", 0), "%s translates" % id)
		var w: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		if w > widest:
			widest = w
			widest_id = id
		if w > SE_HINT_ROOM_PT + 0.01:
			over.append("%s \"%s\" %.1f pt" % [id, text, w])
	print("[hint widths] measured: %d, widest %s at %.1f pt of %.0f" % [hints.size(), widest_id, widest, SE_HINT_ROOM_PT])
	check(over.is_empty(), "every hint fits one line in %.0f pt at 24 pt Figtree Regular; over: %s" % [
		SE_HINT_ROOM_PT, "; ".join(over)])


## The first column of each catalog, minus the header rows, without repeats.
func _keys() -> PackedStringArray:
	var out := PackedStringArray()
	for path: String in CSVS:
		if not FileAccess.file_exists(path):
			continue
		var f: FileAccess = FileAccess.open(path, FileAccess.READ)
		if not check(f != null, "%s opens" % path):
			continue
		var header: bool = true
		while not f.eof_reached():
			var row: PackedStringArray = f.get_csv_line()
			if header:
				header = false
				continue
			var key: String = row[0].strip_edges() if row.size() > 0 else ""
			if key != "" and not out.has(key):
				out.append(key)
	return out
