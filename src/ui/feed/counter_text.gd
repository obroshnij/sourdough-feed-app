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


## [[flour_id, pct], ...], largest first, summing to 100. Empty with no flour.
static func share_pcts(shares: Dictionary[StringName, float]) -> Array[Array]:
	var ids: Array[StringName] = []
	for id: StringName in SimConstants.FLOUR_IDS:
		if shares.get(id, 0.0) > 0.0:
			ids.append(id)
	for id: StringName in shares:
		if not ids.has(id) and shares[id] > 0.0:
			ids.append(id)
	var out: Array[Array] = []
	if ids.is_empty():
		return out
	var base: Dictionary[StringName, int] = {}
	var rest: Dictionary[StringName, float] = {}
	var total: float = 0.0
	for id: StringName in ids:
		total += shares[id]
	var sum: int = 0
	for id: StringName in ids:
		var exact: float = shares[id] / total * 100.0
		var b: int = int(floorf(exact))
		rest[id] = exact - float(b)
		if b < 1:
			# At least 1% for any flour present; it takes no remainder on top.
			b = 1
			rest[id] = -1.0
		base[id] = b
		sum += b
	while sum < 100:
		var best: StringName = ids[0]
		for id: StringName in ids:
			if rest[id] > rest[best]:
				best = id
		base[best] += 1
		rest[best] -= 1.0
		sum += 1
	while sum > 100:
		var big: StringName = ids[0]
		for id: StringName in ids:
			if base[id] > base[big]:
				big = id
		base[big] -= 1
		sum -= 1
	for id: StringName in ids:
		out.append([id, base[id]])
	# Largest first; a stable insertion sort keeps the canonical order on ties.
	for i: int in range(1, out.size()):
		var j: int = i
		while j > 0 and int(out[j][1]) > int(out[j - 1][1]):
			var t: Array = out[j]
			out[j] = out[j - 1]
			out[j - 1] = t
			j -= 1
	return out


## The flour's display name key (narrative's FLOUR_* keys).
static func flour_key(flour_id: StringName) -> StringName:
	return StringName("FLOUR_%s" % Keys.up(flour_id))
