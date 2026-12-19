extends TestCase
## LINT-14 (test-plan AC-39.1, AC-39.2; D-087): the feed sheet no longer asks "When will you check next?".
## - AC-39.1: none of the retired keys is in en.csv or a pending CSV, and no code names one. No code names a
##   schedule answer anywhere in src/. t1-core removed the deprecated planner (790aa82), so nothing is
##   allowed by name any more: any hit fails.
## - AC-39.2: no key the feed sheet or B7 can show tells the player when to feed or check next. From 6D (D-115) the
##   counter replaces the sheet: once src/ui/sheets/feed_sheet.gd is gone, every script in src/ui/feed/ is scanned
##   instead, with the COUNTER_ and HAND_ keys, and the counter's own keys anchor the scan.
## Comments are skipped: they may name the history.

const SRC_DIR: String = "res://src"
const CSVS: PackedStringArray = [
	"res://src/i18n/en.csv", "res://src/i18n/pending_core.csv", "res://src/i18n/pending_ui.csv",
	"res://src/i18n/pending_view.csv",
]
## From 8618ed5 (the schedule question) and 8a70e40 (the discard line and the empty info line).
const RETIRED_KEYS: PackedStringArray = [
	"FEED_SCHEDULE_QUESTION", "FEED_OPTION_SOON_TITLE", "FEED_OPTION_LATER_TITLE", "FEED_OPTION_TOMORROW_TITLE",
	"FEED_OPTION_SUB", "FEED_ROUTINE_HINT", "FEED_FIT_TOO_WARM", "FEED_FIT_TOO_COOL", "FEED_STEP_TIMING",
	"FEED_EXACT_BTN", "ONBOARD_FEED_SCHEDULE", "FEED_DISCARD_LINE", "FEED_DISCARD_NONE", "INFO_LINE_EMPTY",
]
const SCHEDULE_TOKENS: PackedStringArray = [
	"&\"soon\"", "&\"tomorrow\"", "ANSWERS", "ANSWER_RATIO", "ANSWER_WINDOW_H", "plan_feed", "FeedPlanner.plan(",
]
const FEED_SHEET: String = "res://src/ui/sheets/feed_sheet.gd"
const ONBOARDING: String = "res://src/ui/overlays/onboarding.gd"
const COUNTER_DIR: String = "res://src/ui/feed"
## The keys the counter builds at run time (its notes, tags, tips and hints), as DYNAMIC_PREFIXES does for the sheet.
const COUNTER_PREFIXES: PackedStringArray = ["COUNTER_", "HAND_"]
## AC-39.2: phrases that tell the player when to feed or check next.
const BANNED: PackedStringArray = [
	"when will you", "check next", "check back", "come back", "next feed", "feed again", "feed it later",
	"feed it tomorrow", "later today", "in a few hours", "tomorrow morning", "tonight",
]
## Allowed by name: their {window} dates the peak, not a feed; the routine note is advice about amounts (D-090).
const EXEMPT: PackedStringArray = ["FORECAST_LINE", "FORECAST_HINT", "FEED_ROUTINE_NOTE"]
## Keys the sheet builds at run time (preview.note_key, fit_key, the tile titles), so the static scan can't see them.
const DYNAMIC_PREFIXES: PackedStringArray = ["FEED_", "ONBOARD_FEED_"]


func test_lint_14a_retired_keys_are_gone() -> void:
	var catalog: Dictionary[String, String] = _catalog()
	check(catalog.size() > 500, "the catalog read (%d keys)" % catalog.size())
	var in_csv: PackedStringArray = PackedStringArray()
	for key: String in RETIRED_KEYS:
		if catalog.has(key):
			in_csv.append(key)
	check(in_csv.is_empty(), "retired keys still in the CSVs: " + ", ".join(in_csv))
	var hits: PackedStringArray = PackedStringArray()
	var files: PackedStringArray = QaFiles.find(SRC_DIR, ".gd")
	files.append_array(QaFiles.find(SRC_DIR, ".tscn"))
	check(files.size() > 50, "src scanned (%d files)" % files.size())
	for path: String in files:
		var n: int = 0
		for line: String in FileAccess.get_file_as_string(path).split("\n"):
			n += 1
			if line.strip_edges().begins_with("#"):
				continue
			var code: String = line.split("##")[0]
			var tokens: PackedStringArray = PackedStringArray(SCHEDULE_TOKENS)
			tokens.append_array(RETIRED_KEYS)
			for token: String in tokens:
				if not code.contains(token):
					continue
				if token in RETIRED_KEYS and not _names_key(code, token):
					continue
				hits.append("%s:%d names %s" % [path, n, token])
	check(hits.is_empty(), "schedule ids or retired keys in code:\n    " + "\n    ".join(hits))


func test_lint_14b_feed_copy_never_says_when_to_feed() -> void:
	var catalog: Dictionary[String, String] = _catalog()
	var keys: PackedStringArray = PackedStringArray()
	var counter: bool = not FileAccess.file_exists(FEED_SHEET)
	var sources: PackedStringArray = [ONBOARDING]
	var prefixes: PackedStringArray = DYNAMIC_PREFIXES.duplicate()
	if counter:
		for f: String in DirAccess.get_files_at(COUNTER_DIR):
			if f.ends_with(".gd"):
				sources.append(COUNTER_DIR.path_join(f))
		prefixes.append_array(COUNTER_PREFIXES)
	else:
		sources.append(FEED_SHEET)
	for path: String in sources:
		check(FileAccess.file_exists(path), path + " exists")
		var rx := RegEx.create_from_string("\"([A-Z][A-Z0-9_]{3,})\"")
		for m: RegExMatch in rx.search_all(FileAccess.get_file_as_string(path)):
			var k: String = m.get_string(1)
			if catalog.has(k) and not keys.has(k):
				keys.append(k)
	for k: String in catalog:
		for prefix: String in prefixes:
			if k.begins_with(prefix) and not keys.has(k):
				keys.append(k)
	if counter:
		check(sources.size() > 5, "the counter's scripts are in the scan: %s" % str(sources))
		for k: String in ["COUNTER_NOTE_ROUTINE", "COUNTER_NOTE_LAST_TIME", "COUNTER_BTN_POUR_OUT", "FEED_BTN_DO_IT"]:
			check(keys.has(k), "the counter's %s is in the scan" % k)
	else:
		check(keys.has("FEED_AMOUNT_QUESTION"), "the sheet's question is in the scan")
	check(keys.has("ONBOARD_FEED_AMOUNT"), "B7's amount coach is in the scan")
	check(keys.has("FEED_FIT_FRIDGE"), "the fridge note is in the scan")
	var hits: PackedStringArray = PackedStringArray()
	for k: String in keys:
		if EXEMPT.has(k):
			continue
		var low: String = catalog[k].to_lower().replace("’", "'")
		for phrase: String in BANNED:
			if low.contains(phrase):
				hits.append("%s says \"%s\": %s" % [k, phrase, catalog[k]])
	print("[lint-14] feed and B7 keys scanned: %d" % keys.size())
	check(hits.is_empty(), "feed or B7 copy says when to feed or check:\n    " + "\n    ".join(hits))


## True when `token` appears as a whole key (not a prefix of a longer key, like FEED_OPTION_SUB in a
## FEED_OPTION_SUBTITLE).
func _names_key(code: String, token: String) -> bool:
	var rx := RegEx.create_from_string("(?<![A-Z0-9_])" + token + "(?![A-Z0-9_])")
	return rx.search(code) != null


func _catalog() -> Dictionary[String, String]:
	var out: Dictionary[String, String] = {}
	for path: String in CSVS:
		if not FileAccess.file_exists(path):
			continue
		var f: FileAccess = FileAccess.open(path, FileAccess.READ)
		var header: bool = true
		while f != null and not f.eof_reached():
			var row: PackedStringArray = f.get_csv_line()
			if header:
				header = false
				continue
			if row.size() >= 2 and row[0].strip_edges() != "":
				out[row[0].strip_edges()] = row[1]
	return out
