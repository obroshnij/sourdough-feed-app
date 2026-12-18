class_name FeedRecipe
extends RefCounted
## "Do it for me" (D-115; mechanics §16.3; architecture §17.4; data-models §4.3): the first feed ever and the
## routine note's ratio, plus the repeat plan. The numbers are data: `data/feed_recipe.json`, which Session reads
## (GameSession.read_feed_recipe) and hands to from_dict(). builtin() is the same recipe in code, the fallback
## when the file is missing or invalid; a test keeps the two equal. Pure: no file access here.
##
## The file's shape (version 1):
##   {"version": 1,
##    "first_feed": {"kept_g": 50, "flour_g": {"white_bread": 50}, "water_g": 50, "hooch_choice": "pour_off"},
##    "routine_big_ratio": 3.2}
## Replaces FeedAmounts, which T1's removal commit deletes.

const FORMAT_VERSION: int = 1
## The flour an unknown flour id's grams go to (mechanics §16.3). Defensive only: every canonical flour is on the
## counter from the first feed (D-116).
const FALLBACK_FLOUR: StringName = &"white_bread"
## The least grams of each flour in the plan (mechanics §16.3).
const FLOUR_MIN_G: float = 1.0
## The jar a valid first_feed must fit (data-models §4.3): a new starter's 50 g.
const FIRST_JAR_G: float = 50.0
## Below this, two gram amounts are the same (the keep-all test).
const SAME_G: float = 1e-6

## "Do it for me" before any feed with flour, and the B7 tour feed: keep 50 g, 50 g white_bread, 50 g water,
## pour off any hooch (the old `light`).
var first_feed: FeedAction = null
## Flour / kept. The routine note shows when the last feed was under it. Traits keeps its own 3.2 in code
## (progression §5), and a test pins the two equal.
var routine_big_ratio: float = 3.2


## The recipe in code (mechanics §16.3, game-designer's numbers). Must equal data/feed_recipe.json field by field.
static func builtin() -> FeedRecipe:
	var r := FeedRecipe.new()
	var a := FeedAction.new()
	a.kept_g = 50.0
	a.flour_g = {&"white_bread": 50.0}
	a.water_g = 50.0
	a.hooch_choice = &"pour_off"
	r.first_feed = a
	r.routine_big_ratio = 3.2
	return r


## Parses the file's dictionary. Null when anything is off: a wrong version, a missing or non-number field, a
## first_feed that isn't a feed with flour, a non-canonical flour id, a negative amount, an unknown hooch choice,
## a first_feed FeedLimits.check() refuses on a FIRST_JAR_G jar, or routine_big_ratio not above 0.
static func from_dict(d: Dictionary) -> FeedRecipe:
	var r := DictReader.new(d)
	var version: int = r.integer("version")
	var feed_d: Dictionary = r.dict("first_feed")
	var ratio: float = r.num("routine_big_ratio")
	if not r.ok or version != FORMAT_VERSION or not (ratio > 0.0):
		return null
	var feed: FeedAction = FeedAction.from_dict(feed_d)
	if feed == null or not is_plain_feed(feed):
		return null
	var jar := StarterState.new()
	jar.mass_g = FIRST_JAR_G
	jar.hooch = 0.0
	if FeedLimits.check(feed, jar) != &"":
		return null
	var out := FeedRecipe.new()
	out.first_feed = feed
	out.routine_big_ratio = ratio
	return out


## True when every flour id is canonical, every amount is a finite number at or above 0 (flours above 0), and
## the hooch choice is one FeedAction knows.
static func is_plain_feed(a: FeedAction) -> bool:
	if a.flour_g.is_empty() or not FeedAction.HOOCH_CHOICES.has(a.hooch_choice):
		return false
	if not (is_finite(a.kept_g) and a.kept_g > 0.0 and is_finite(a.water_g) and a.water_g >= 0.0):
		return false
	for id: StringName in a.flour_g:
		var g: float = a.flour_g[id]
		if not SimConstants.FLOURS.has(id) or not is_finite(g) or g <= 0.0:
			return false
	return true


func to_dict() -> Dictionary:
	return {
		"version": FORMAT_VERSION,
		"first_feed": first_feed.journal_facts() if first_feed != null else {},
		"routine_big_ratio": routine_big_ratio,
	}


## The plan "Do it for me" lands (mechanics §16.3, architecture §17.4). `last` is PlayerHistory.last_feed, null
## for the first feed ever. `avail_g` is the jar after the plan's hooch choice (mass_g, less the visible hooch on
## a pour-off). Never null:
## 1. Start from `last` or first_feed. An unknown flour id's grams go to FALLBACK_FLOUR; empty flours are dropped.
## 2. The jar holds less than the keep: keep all of it, and scale each flour and the water by avail / keep.
## 3. Over capacity: scale keep, flours and water down together to fit.
## 4. Whole grams, rounded half away from zero. Keep-all stays the jar's exact grams, so nothing is poured out.
##    The keep is at most avail_g and at least min(scrape_g, avail_g); each flour at least FLOUR_MIN_G.
## 5. Rounding never pushes the total past capacity: whole grams come off the water first, then the largest
##    flour (down to FLOUR_MIN_G), then the keep (down to its floor).
## The hooch choice is last time's (first_feed's for the first feed).
func repeat(last: FeedAction, avail_g: float, capacity_g: float, scrape_g: float) -> FeedAction:
	var base: FeedAction = last if last != null else first_feed
	if base == null:
		base = FeedRecipe.builtin().first_feed
	var keep: float = maxf(base.kept_g, 0.0)
	var water: float = maxf(base.water_g, 0.0)
	var flours: Dictionary[StringName, float] = {}
	for id: StringName in base.flour_g:
		var g: float = base.flour_g[id]
		if not (g > 0.0):
			continue
		var to: StringName = id if SimConstants.FLOURS.has(id) else FALLBACK_FLOUR
		var before: float = flours.get(to, 0.0)
		flours[to] = before + g
	var avail: float = maxf(avail_g, 0.0)
	# 2. The jar holds less than the keep.
	if keep > avail and keep > 0.0:
		var s: float = avail / keep
		keep = avail
		water *= s
		for id: StringName in flours:
			flours[id] *= s
	# 3. Over capacity.
	var total: float = keep + water + _sum(flours)
	if total > capacity_g and total > 0.0:
		var s: float = maxf(capacity_g, 0.0) / total
		keep *= s
		water *= s
		for id: StringName in flours:
			flours[id] *= s
	# 4. Whole grams.
	var keep_floor: float = minf(maxf(scrape_g, 0.0), avail)
	if keep >= avail - SAME_G:
		keep = avail
	else:
		keep = minf(roundf(keep), avail)
	keep = maxf(keep, keep_floor)
	water = maxf(roundf(water), 0.0)
	for id: StringName in flours:
		flours[id] = maxf(roundf(flours[id]), FLOUR_MIN_G)
	# 5. Never past capacity.
	var over: float = ceilf(keep + water + _sum(flours) - capacity_g - SAME_G)
	if over > 0.0:
		var off: float = minf(over, water)
		water -= off
		over -= off
	while over > 0.0:
		var big: StringName = _largest(flours)
		if big == &"" or flours[big] <= FLOUR_MIN_G:
			break
		var off: float = minf(over, flours[big] - FLOUR_MIN_G)
		flours[big] -= off
		over -= off
	if over > 0.0:
		keep = maxf(keep - over, keep_floor)
	var a := FeedAction.new()
	a.kept_g = keep
	a.flour_g = flours
	a.water_g = water
	a.hooch_choice = base.hooch_choice if FeedAction.HOOCH_CHOICES.has(base.hooch_choice) else &"pour_off"
	return a


static func _sum(m: Dictionary[StringName, float]) -> float:
	var t: float = 0.0
	for id: StringName in m:
		t += m[id]
	return t


## The flour with the most grams that is still above FLOUR_MIN_G; ties go to the canonical order. &"" for none.
static func _largest(m: Dictionary[StringName, float]) -> StringName:
	var big: StringName = &""
	var most: float = FLOUR_MIN_G
	for id: StringName in SimConstants.FLOUR_IDS:
		if m.has(id) and m[id] > most:
			most = m[id]
			big = id
	return big
