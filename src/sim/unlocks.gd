class_name Unlocks
extends RefCounted
## What the player can pick (progression.md §3). Unlocks pace information, not power. They are per player:
## they survive a lost starter (PlayerHistory.unlocks is never reset by a new starter). Pure.
##
## Always open: white_bread, counter, warm_spot, fridge, height, bubbles, surface, and 100% hydration.
## Earned (canonical ids, plus `hydration` for the 60 and 125% presets):
##   whole_wheat    the first real-time peak (a feed, then at_peak)
##   window_sill    a fridge wake, or stage steady
##   rye, hydration, consistency, development    stage steady
##   spelt, proofing_box    stage mature
## The skip path ("I've kept a starter before") opens everything at once (game-design §3).
## Each new unlock writes one journal line (UNLOCK_<ID>_TOAST, body UNLOCK_<ID>_BODY); consistency and
## development share UNLOCK_INSPECT_*.
## 6D (D-116, D-117, progression §3): the flours and `hydration` are LESSONS. They are open from the first feed
## (is_open()), and the record in `unlocks` now means "the lesson was given". A flour lesson comes at the first feed
## where it is at least LESSON_SHARE of the feed's flour (lesson_flours()), or at the old moment above, whichever
## comes first; `hydration` only at the old moment. Its line is LESSON_<ID>_LINE with body LESSON_<ID>_BODY.
## Old entries keep the UNLOCK_<ID>_* keys they were saved with.

const BASE: Array[StringName] = [
	&"white_bread", &"counter", &"warm_spot", &"fridge", &"height", &"bubbles", &"surface",
]
## Earned ids in the order they are journaled when several open at once.
const EARNED: Array[StringName] = [
	&"whole_wheat", &"window_sill", &"rye", &"hydration", &"consistency", &"development", &"spelt",
	&"proofing_box",
]
const STEADY: float = 0.33
const MATURE: float = 0.50
## progression §3: open from the first feed, with a lesson instead of an unlock line.
const LESSONS: Array[StringName] = [&"whole_wheat", &"rye", &"hydration", &"spelt"]
## progression §3: a flour's lesson comes at the first feed where it is at least this share of the flour.
const LESSON_SHARE: float = 0.10


static func is_open(unlocks: Dictionary[StringName, int], id: StringName) -> bool:
	return BASE.has(id) or LESSONS.has(id) or unlocks.has(id)


static func is_lesson(id: StringName) -> bool:
	return LESSONS.has(id)


## progression §3 (a): the flour lessons a committed feed gives now, in EARNED order: each lesson flour that is
## at least LESSON_SHARE of the feed's flour and whose lesson wasn't given. Empty for an adjust (no flour).
static func lesson_flours(unlocks: Dictionary[StringName, int], feed: FeedAction) -> Array[StringName]:
	var out: Array[StringName] = []
	if feed == null or not feed.is_feed():
		return out
	var total: float = feed.flour_total_g()
	for id: StringName in EARNED:
		if not LESSONS.has(id) or not SimConstants.FLOUR_IDS.has(id) or unlocks.has(id):
			continue
		if float(feed.flour_g.get(id, 0.0)) / total >= LESSON_SHARE - 1e-9:
			out.append(id)
	return out


## The earned ids whose conditions hold now and that aren't open yet, in EARNED order. `maturity` is the
## current starter's; `peaks` and `fridge_wakes` say whether it ever peaked or left the fridge cold.
static func due(unlocks: Dictionary[StringName, int], maturity: float, has_peaked: bool,
		had_fridge_wake: bool) -> Array[StringName]:
	var out: Array[StringName] = []
	for id: StringName in EARNED:
		if unlocks.has(id):
			continue
		var ok: bool = false
		match id:
			&"whole_wheat":
				ok = has_peaked
			&"window_sill":
				ok = had_fridge_wake or maturity >= STEADY
			&"rye", &"hydration", &"consistency", &"development":
				ok = maturity >= STEADY
			&"spelt", &"proofing_box":
				ok = maturity >= MATURE
		if ok:
			out.append(id)
	return out


## The journal line for an unlock: UNLOCK_<ID>_TOAST. consistency and development share UNLOCK_INSPECT.
static func toast_key(id: StringName) -> StringName:
	if is_lesson(id):
		return StringName("LESSON_%s_LINE" % String(id).to_upper())
	return StringName("UNLOCK_%s_TOAST" % _key_part(id))


static func body_key(id: StringName) -> StringName:
	if is_lesson(id):
		return StringName("LESSON_%s_BODY" % String(id).to_upper())
	return StringName("UNLOCK_%s_BODY" % _key_part(id))


static func _key_part(id: StringName) -> String:
	if id == &"consistency" or id == &"development":
		return "INSPECT"
	return String(id).to_upper()
