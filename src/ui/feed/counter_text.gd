class_name CounterText
extends RefCounted
## The counter's number formats (game-mechanics §16.4, ux §25.7, game-copy §7.4), pure and static, so the live
## plate, the "Last time" note and the tests share one rule:
## - a ratio part has one decimal under 10 and is whole from 10 up, rounded half away from zero, with no trailing
##   ".0"; a part above 0 that would round to 0 reads "<0.1";
## - the jar's hydration is a whole percent, capped at PCT_MAX;
## - a blend's shares are whole percents that sum to 100 by largest remainder, at least 1% for any flour present,
##   largest first (ties in the canonical flour order).
## Numbers only: the words around them come from the catalog through tr() at the call site.

const PART_SEP: String = " : "
const JOIN: String = " · "
const TINY: String = "<0.1"
## ux §25.13's guard for the {pct} width (5 characters).
const PCT_MAX: int = 10000


## One ratio part.
static func part(x: float) -> String:
	if not x > 0.0:
		return "0"
	if x < 10.0:
		var t: float = roundf(x * 10.0) / 10.0
		if t <= 0.0:
			return TINY
		if is_equal_approx(t, roundf(t)):
			return str(int(roundf(t)))
		return String.num(t, 1)
	return str(int(roundf(x)))


## "1 : 2 : 2" from JarDraft.ratio_parts() (or any [kept, flour, water] relative to the kept starter).
static func ratio(parts: PackedFloat64Array) -> String:
	if parts.size() < 3:
		return ""
	return PART_SEP.join(PackedStringArray(["1", part(parts[1]), part(parts[2])]))


## The ratio of a whole feed: kept : flour : water relative to its kept grams ("Last time" note).
static func ratio_of(action: FeedAction) -> String:
	if action == null or not action.kept_g > 0.0:
		return ""
	var k: float = action.kept_g
	return ratio(PackedFloat64Array([1.0, action.flour_total_g() / k, action.water_g / k]))


## A whole percent, half away from zero, capped at PCT_MAX.
static func pct(x: float) -> int:
	return clampi(int(roundf(x)), 0, PCT_MAX)


## The flour's display name key (narrative's FLOUR_* keys).
static func flour_key(flour_id: StringName) -> StringName:
	return StringName("FLOUR_%s" % Keys.up(flour_id))
