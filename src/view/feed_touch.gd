class_name FeedTouch
extends RefCounted
## The 6D counter's touch classifier (ux §25.4, architecture §17.7). Pure: positions in pt and times in ms come
## in as arguments (the QA seam, test-plan §3C.10), so a test drives it with no scene and no clock.
##
## One press at a time. A press on a target either stays a tap or turns manual:
## - A tap is a release within TAP_MS that moved SLOP_PT or less.
## - Hold verbs (a bag, the jug, the spoon) turn manual after HOLD_MS still, or on a move past SLOP_PT.
## - Drag verbs (the jar, the lid) turn manual only on a move past SLOP_PT. Held still STILL_TAP_MS, they count
##   as a tap once while the finger is down.
## - The scale, the bowl, the counter and the wall never turn manual.
## On the jar the first SLOP_PT of movement picks the verb: within 45 degrees of horizontal it tips the jar, else
## it moves the band.

const TAP_MS: int = 250
const SLOP_PT: float = 10.0
const HOLD_MS: int = 250
const STILL_TAP_MS: int = 500

## What a call reports: nothing, the press turned manual, a tap, or the manual gesture ended.
const NONE: StringName = &""
const MANUAL: StringName = &"manual"
const TAP: StringName = &"tap"
const END: StringName = &"end"

const VERB_TIP: StringName = &"tip"
const VERB_BAND: StringName = &"band"

const JAR: StringName = &"jar"
const LID: StringName = &"lid"
const SPOON: StringName = &"spoon"
const JUG: StringName = &"jug"
const SCALE: StringName = &"scale"
const BOWL: StringName = &"bowl"
const COUNTER: StringName = &"counter"
const BAG_PREFIX: String = "bag_"

## The press's target, &"" when none is down.
var target: StringName = &""
var press_pt: Vector2 = Vector2.ZERO
var press_ms: int = 0
## Where the finger is now, and the farthest it went from the press.
var at_pt: Vector2 = Vector2.ZERO
var far_pt: float = 0.0
var manual: bool = false
## The still hold's tap went out (once per press).
var held_tap: bool = false
## On the jar: VERB_TIP or VERB_BAND once picked.
var verb: StringName = &""


## A bag target's id for a flour (bag_white_bread ...).
static func bag_target(flour_id: StringName) -> StringName:
	return StringName(BAG_PREFIX + String(flour_id))


## The flour of a bag target, or &"".
static func bag_flour(t: StringName) -> StringName:
	var s: String = String(t)
	return StringName(s.substr(BAG_PREFIX.length())) if s.begins_with(BAG_PREFIX) else &""


static func is_hold_target(t: StringName) -> bool:
	return t == SPOON or t == JUG or String(t).begins_with(BAG_PREFIX)


static func is_drag_target(t: StringName) -> bool:
	return t == JAR or t == LID


func down() -> bool:
	return target != &""


## A finger lands on `t` (a target id) at `pos_pt`, at `ms`.
func press(t: StringName, pos_pt: Vector2, ms: int) -> void:
	target = t
	press_pt = pos_pt
	at_pt = pos_pt
	press_ms = ms
	far_pt = 0.0
	manual = false
	held_tap = false
	verb = &""


## The finger moved. MANUAL when this move turned the press manual.
func move(pos_pt: Vector2, ms: int) -> StringName:
	if not down():
		return NONE
	at_pt = pos_pt
	far_pt = maxf(far_pt, pos_pt.distance_to(press_pt))
	if manual or far_pt <= SLOP_PT:
		return poll(ms)
	if not (is_hold_target(target) or is_drag_target(target)):
		return NONE
	if target == JAR:
		var d: Vector2 = pos_pt - press_pt
		verb = VERB_TIP if absf(d.x) >= absf(d.y) else VERB_BAND
	manual = true
	return MANUAL


## Time passed with the finger down: MANUAL when a hold verb's still hold reaches HOLD_MS, TAP when a drag verb's
## still hold reaches STILL_TAP_MS (once).
func poll(ms: int) -> StringName:
	if not down() or manual or far_pt > SLOP_PT:
		return NONE
	var held: int = ms - press_ms
	if is_hold_target(target) and held >= HOLD_MS:
		manual = true
		return MANUAL
	if is_drag_target(target) and held >= STILL_TAP_MS and not held_tap:
		held_tap = true
		return TAP
	return NONE


## The finger lifted (or the touch was canceled: no tap then). END for a manual gesture, TAP for a quick still
## release, else NONE.
func release(pos_pt: Vector2, ms: int, canceled: bool = false) -> StringName:
	if not down():
		return NONE
	at_pt = pos_pt
	far_pt = maxf(far_pt, pos_pt.distance_to(press_pt))
	var out: StringName = NONE
	if manual:
		out = END
	elif not canceled and not held_tap and ms - press_ms <= TAP_MS and far_pt <= SLOP_PT:
		out = TAP
	target = &""
	manual = false
	verb = &""
	return out


## Drops the press with no event (the feed ended, the app went away).
func cancel() -> void:
	target = &""
	manual = false
	verb = &""
