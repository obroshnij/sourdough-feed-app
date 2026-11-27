class_name RuleBigBubble
extends EventRule
## big_bubble (events-catalog §4.7, game-mechanics §7.4, spec §14.1, D-030): on the step `rise_phase` enters
## `near_peak`, if this cycle's stored per-feed draw `feed_u` is at least 0.85. No RNG of its own: the sim's
## feed_u decides, and VisualMapper draws the bubble from the same test (VisualMapper.BIG_BUBBLE_U), so the
## jar shows what the toast says (CLAUDE.md rule 2). info, 48 h cooldown, which also keeps it to 1 a day.
## Payload: time_unix (for {time}) and variant, the toast number 1 + (feed_count % 3) for
## EVENT_BIG_BUBBLE_TOAST_<variant> (events-catalog §4.7, game-copy §1.4), from this starter's accepted feeds.
##
## Readings (open decisions in the T4 report):
## - Foreground only. The toast says the bubble "just" popped, and the catalog gives no EVENT_BIG_BUBBLE_AWAY
##   line, so an offline bubble would leave the return summary a row with no copy. The jar still shows the
##   bubble on return. If narrative adds an _AWAY line, drop the foreground test.
## - Once per rise cycle: the bubble is "the cycle's big bubble" (data-models §7), even if a move to a warmer
##   place sends the phase back to active and into near_peak again.

const COOLDOWN_S: int = 48 * 3600
const VARIANTS: int = 3


func _init() -> void:
	id = &"big_bubble"
	tier = &"info"
	cooldown_s = COOLDOWN_S
	background = false


func evaluate(ctx: EventContext) -> SimEvent:
	if not ctx.app_foreground:
		return null
	if ctx.derived.rise_phase != &"near_peak" or ctx.prev_derived.rise_phase == &"near_peak":
		return null
	var s: StarterState = ctx.state
	if s.feed_u < VisualMapper.BIG_BUBBLE_U:
		return null
	if RuleFacts.shows_danger(ctx.derived):
		return null
	if RuleFacts.fired_after(ctx.ledger, id, RuleFacts.cycle_start(s)):
		return null
	return make_event(ctx, {
		"time_unix": s.sim_time_unix,
		"variant": 1 + ctx.history.real_feeds % VARIANTS,
	})
