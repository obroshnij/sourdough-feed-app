class_name HandHold
extends RefCounted
## One press on a counter button (ux-design §25.6), 6D. T2's src/view/hand_feed_hold.gd runs the same numbers
## for a press on a prop, with the same constant names, so a hold feels the same on a button and in 3D.
##
## A press under TAP_MAX_MS that moved nothing is a tap: release() returns the tap's amount (TAP_G grams for
## Pour out and Water, one circle for Stir, nothing for Flour, whose tap opens the tray). Held longer, the gram
## ops move RATE_START_G_S until HOLD_FAST_MS into the press, then RATE_FAST_G_S; Stir turns one circle per
## STIR_CIRCLE_S. The first TAP_MAX_MS of a press move nothing (the dead zone), then the prop's approach
## (`lead_ms`, T2's WorldView.prop_lead_s()), so the first gram lands as the stream shows. Near a limit the rate
## eases down (ux §25.8, §25.11): the caller passes the grams left, and over the last LIMIT_EASE_G (SCRAPE_EASE_G
## before the scrape) the rate falls to LIMIT_RATE_G_S, linear in grams, as HandFeedView does for a gesture
## (QA-P6-50). At the limit the caller calls stop() and nothing more moves until the next press. No targets and
## no catches in 6D (D-115).

const TAP_MAX_MS: int = 250
## A tap moves 10 pt or less (ux §25.4).
const TAP_SLOP_PT: float = 10.0
const TAP_G: float = 1.0
## The first second of a pour (from its first gram) moves at the start rate.
const HOLD_FAST_MS: int = 1000
const RATE_START_G_S: float = 10.0
const RATE_FAST_G_S: float = 30.0
## Stir held: one circle per this long (ux §25.6).
const STIR_CIRCLE_S: float = 0.75
## Limits (ux §25.11): the rate eases to LIMIT_RATE_G_S over the last LIMIT_EASE_G (SCRAPE_EASE_G at the scrape),
## linear in grams. The same names and numbers as T2's HandFeedView.
const LIMIT_RATE_G_S: float = 3.0
const LIMIT_EASE_G: float = 10.0
const SCRAPE_EASE_G: float = 5.0
## The ops a press drives (JarDraft's).
const GRAM_OPS: Array[StringName] = [JarDraft.OP_POUR_OUT, JarDraft.OP_POUR_FLOUR, JarDraft.OP_POUR_WATER]
const TAP_OPS: Array[StringName] = [JarDraft.OP_POUR_OUT, JarDraft.OP_POUR_WATER, JarDraft.OP_STIR]

## The clock, in ms. Tests replace it to script a long hold without waiting.
var now_ms: Callable = Time.get_ticks_msec
## A press is down.
var held: bool = false
## The op the press drives: a GRAM_OPS id or JarDraft.OP_STIR.
var op: StringName = &""
## What this press moved: grams, or circles for Stir.
var moved: float = 0.0
## A limit stopped this press.
var stopped: bool = false
## The prop's approach after the dead zone, in ms (set once the press is a hold). The start rate's second counts
## from the first gram.
var lead_ms: int = 0
## The lead was asked for this press.
var lead_set: bool = false
## The last release was a tap.
var was_tap: bool = false

var _start_ms: int = 0
var _last_ms: int = 0


func press(for_op: StringName) -> void:
	held = true
	op = for_op
	moved = 0.0
	stopped = false
	was_tap = false
	lead_ms = 0
	lead_set = false
	_start_ms = int(now_ms.call())
	_last_ms = _start_ms


## True once the press has lasted past a tap.
func is_holding() -> bool:
	return held and int(now_ms.call()) - _start_ms >= TAP_MAX_MS


## The amount to propose since the last call: grams, or circles for Stir. `left_g` is how many grams the gram op
## has left before its limit, and `ease_g` how far from the limit its rate starts to ease (0: no easing). The rate
## is the one at the start of the pull, eased by the grams left then.
func pull(left_g: float = INF, ease_g: float = 0.0) -> float:
	if not held or stopped:
		return 0.0
	var now: int = int(now_ms.call())
	var first_ms: int = _start_ms + TAP_MAX_MS + lead_ms
	var from_ms: int = maxi(_last_ms, first_ms)
	_last_ms = now
	if now <= from_ms:
		return 0.0
	var amount: float = 0.0
	if op == JarDraft.OP_STIR:
		amount = float(now - from_ms) / 1000.0 / STIR_CIRCLE_S
	else:
		var fast_at: int = first_ms + HOLD_FAST_MS
		var slow_ms: int = clampi(fast_at - from_ms, 0, now - from_ms)
		var fast_ms: int = (now - from_ms) - slow_ms
		amount = (RATE_START_G_S * float(slow_ms) + RATE_FAST_G_S * float(fast_ms)) / 1000.0
		amount = eased(amount, float(now - from_ms) / 1000.0, left_g, ease_g)
	moved += amount
	return amount


## `amount` grams moved over `secs` at its own rate, eased near a limit (ux §25.11): over the last `ease_g` grams
## the rate is lerp(LIMIT_RATE_G_S, rate, left_g / ease_g). At or past the limit it's left as is, so the draft
## still clamps it and names its limit.
static func eased(amount: float, secs: float, left_g: float, ease_g: float) -> float:
	if not (secs > 0.0 and ease_g > 0.0 and left_g > 0.0 and left_g < ease_g):
		return amount
	var rate: float = amount / secs
	return minf(amount, lerpf(LIMIT_RATE_G_S, rate, left_g / ease_g) * secs)


## Ends the press. A tap returns its amount (0 for Flour), else 0.
func release() -> float:
	if not held:
		return 0.0
	held = false
	was_tap = int(now_ms.call()) - _start_ms < TAP_MAX_MS and moved <= 0.0 and not stopped
	if not was_tap or not TAP_OPS.has(op):
		return 0.0
	moved = TAP_G if GRAM_OPS.has(op) else 1.0
	return moved


## A limit was reached: the press moves nothing more.
func stop() -> void:
	stopped = true


## Drops the press with no tap (an assist took over, an ending, the background).
func cancel() -> void:
	held = false
	lead_ms = 0
	lead_set = false
	stopped = false
	moved = 0.0
	was_tap = false
