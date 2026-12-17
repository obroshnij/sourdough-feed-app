class_name FeedAmounts
extends RefCounted
## The feed sheet's fixed amounts (D-087, D-090), in the order the sheet shows them. The numbers are data:
## `data/feed_amounts.json`, which Session reads (GameSession.read_feed_amounts) and hands to from_dict().
## builtin() is the same table in code, the fallback when the file is missing or invalid; a test keeps the
## two equal. Pure: no file access here.
##
## The file's shape (version 1):
##   {"version": 1, "default": "<id>", "tour": "<id>",
##    "amounts": [{"id": "<id>", "kept_g": 50, "flour_g": 50, "water_g": 50}, ...]}
## Grams are at standard hydration (100%), so water equals flour. Amounts are listed from the smallest flour
## ratio to the largest. `default` is the first feed's amount (game-designer: `light`), `tour` the onboarding
## B7 sheet's. Ids become copy keys (FEED_AMOUNT_<ID>_TITLE), so they are lowercase snake case.
##
## from_dict() refuses the whole file (null) if any amount would make Mix refuse: every amount, at every
## FeedPlanner.HYDRATION_PRESETS value, must pass FeedAction.validate() for a jar that holds what it keeps.

const FORMAT_VERSION: int = 1
## How far water may differ from flour in the file (grams are at 100% hydration).
const WATER_TOLERANCE_G: float = 0.5
## matches_any(): how far each of keep, flour and water may be from an amount (mechanics §15.6).
const MATCH_TOLERANCE_G: float = 1.0

var amounts: Array[FeedAmount] = []
var default_id: StringName = &""
var tour_id: StringName = &""


## The table in code (D-090): the slice's ratio presets 1:1:1, 1:2:2 and 1:5:5 as grams at 100%, the grams
## FeedAction.from_ratio gives. Must equal data/feed_amounts.json field by field.
static func builtin() -> FeedAmounts:
	var t := FeedAmounts.new()
	t.amounts = [
		FeedAmount.make(&"light", 50.0, 50.0, 50.0),
		FeedAmount.make(&"medium", 30.0, 60.0, 60.0),
		FeedAmount.make(&"hearty", 14.0, 70.0, 70.0),
	]
	t.default_id = &"light"
	t.tour_id = &"light"
	return t


## Parses the file's dictionary. Null when anything is off: a wrong version, a missing or non-number field,
## an id that isn't lowercase snake case or is repeated, default or tour not in the list, water not equal to
## flour, flour ratios not strictly rising, or an amount FeedAction.validate() would refuse at any hydration.
static func from_dict(d: Dictionary) -> FeedAmounts:
	var r := DictReader.new(d)
	var version: int = r.integer("version")
	var rows: Array = r.list("amounts")
	var t := FeedAmounts.new()
	t.default_id = StringName(r.text("default"))
	t.tour_id = StringName(r.text("tour"))
	if not r.ok or version != FORMAT_VERSION or rows.is_empty():
		return null
	var seen: Dictionary[StringName, bool] = {}
	var last_ratio: float = 0.0
	for row: Variant in rows:
		if typeof(row) != TYPE_DICTIONARY:
			return null
		var row_d: Dictionary = row
		var rr := DictReader.new(row_d)
		var a: FeedAmount = FeedAmount.make(StringName(rr.text("id")), rr.num("kept_g"), rr.num("flour_g"),
			rr.num("water_g"))
		if not rr.ok or not is_valid_id(String(a.id)) or seen.has(a.id):
			return null
		if absf(a.water_g - a.flour_g) > WATER_TOLERANCE_G or not is_feedable(a) or a.flour_ratio() <= last_ratio:
			return null
		seen[a.id] = true
		last_ratio = a.flour_ratio()
		t.amounts.append(a)
	if not seen.has(t.default_id) or not seen.has(t.tour_id):
		return null
	return t


## True when Mix would accept this amount at every hydration preset, for a jar that holds what it keeps.
static func is_feedable(a: FeedAmount) -> bool:
	if a.kept_g < 1.0 or a.flour_g <= 0.0:
		return false
	var probe := StarterState.new()
	for h: StringName in FeedPlanner.HYDRATION_IDS:
		var feed: FeedAction = a.action(&"white_bread", FeedPlanner.HYDRATION_PRESETS[h])
		probe.mass_g = maxf(a.kept_g, feed.kept_g)
		if feed.validate(probe, null, null) != &"":
			return false
	return true


## Lowercase snake case: a letter, then letters, digits or underscores.
static func is_valid_id(s: String) -> bool:
	if s.is_empty() or s[0] < "a" or s[0] > "z":
		return false
	for c: String in s:
		if not ((c >= "a" and c <= "z") or (c >= "0" and c <= "9") or c == "_"):
			return false
	return true


func to_dict() -> Dictionary:
	var rows: Array = []
	for a: FeedAmount in amounts:
		rows.append(a.to_dict())
	return {"version": FORMAT_VERSION, "default": String(default_id), "tour": String(tour_id), "amounts": rows}


## The ids in the sheet's order.
func ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for a: FeedAmount in amounts:
		out.append(a.id)
	return out


## The amount with this id, or null.
func find(amount_id: StringName) -> FeedAmount:
	for a: FeedAmount in amounts:
		if a.id == amount_id:
			return a
	return null


## The FeedAction for an amount (FeedAmount.action), or null for an unknown id. Grams only, no forecast.
func action(amount_id: StringName, flour_id: StringName,
		hydration_pct: float = FeedPlanner.SLICE_HYDRATION_PCT, jar_mass_g: float = INF) -> FeedAction:
	var a: FeedAmount = find(amount_id)
	return a.action(flour_id, hydration_pct, jar_mass_g) if a != null else null


## The amount with the largest flour ratio (`hearty`): the routine note never suggests it to a player who
## already chose it (D-090).
func heartiest_id() -> StringName:
	if amounts.is_empty():
		return &""
	var last: FeedAmount = amounts.back()
	return last.id


## 6C (mechanics §15.6, §15.7, D-110): true when the feed is one the quick path would make. For some amount at
## some hydration preset, flour and water are each within 1 g, and the keep is within 1 g or less: less is a
## keep-all of a jar lighter than the amount's keep (D-090), so 32 + 50 + 50 is light. Read from the feed's own
## grams, flour types aside, so a saved last feed needs no extra field. The journal's ratio line and the
## sheet's "Last time" option both use it: a feed that matches nothing (only a hand feed) gets the grams line,
## and "Last time" shows only then.
func matches_any(feed: FeedAction) -> bool:
	if feed == null:
		return false
	for a: FeedAmount in amounts:
		for h: StringName in FeedPlanner.HYDRATION_IDS:
			var x: FeedAction = a.action(feed.main_flour(), FeedPlanner.HYDRATION_PRESETS[h])
			if feed.kept_g <= x.kept_g + MATCH_TOLERANCE_G \
					and absf(feed.flour_total_g() - x.flour_total_g()) <= MATCH_TOLERANCE_G \
					and absf(feed.water_g - x.water_g) <= MATCH_TOLERANCE_G:
				return true
	return false


## The amount a feed is closest to by its flour-to-starter ratio f = flour / kept, hydration and flour type
## aside (D-090). Every amount's own feeds find it at any water. A feed between two amounts goes to the
## nearer on a ratio scale: the boundary is the geometric mean of the two ratios to one decimal, which for
## 1, 2 and 5 is game-designer's f < 1.4 light, f < 3.2 medium, else hearty. default_id for no feed.
func id_for(feed: FeedAction) -> StringName:
	if feed == null or feed.kept_g <= 0.0 or amounts.is_empty():
		return default_id
	# flour / kept in double precision: FeedAction.ratio() is a Vector2 (32-bit), where 1.4 reads below 1.4.
	var f: float = feed.flour_total_g() / feed.kept_g
	for i: int in amounts.size() - 1:
		if f < boundary(i):
			return amounts[i].id
	return heartiest_id()


## The ratio where amount i hands over to amount i + 1: sqrt(f_i * f_(i+1)), rounded to one decimal (a
## division, so 1.4 and 3.2 come out exact).
func boundary(i: int) -> float:
	return roundf(sqrt(amounts[i].flour_ratio() * amounts[i + 1].flour_ratio()) * 10.0) / 10.0
