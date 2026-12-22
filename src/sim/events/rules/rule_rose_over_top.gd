class_name RuleRoseOverTop
extends EventRule
## rose_over_top (D-128, P8-OD-1; game-mechanics §17.4, spec v1.4 §23.2 and §23.3): a brim-full starter rose past
## the glass edge and SimConstants.SPILL_LINE_G (5 g) or more has run down the outside since the last action.
## info tier, trigger threshold_cross: it fires on the step where Sim.overflow_g() first reaches the spill line.
## Under 5 g there is only the smear.
## - Once between two actions (feed, adjust or discard), however many rises spill in between: overflow_g never
##   falls between actions (mass_g is fixed, peak_rise only grows), so the crossing happens at most once. An action
##   resets peak_rise and sets mass_g, so its own context never crosses.
## - In catch-up too (background): it goes in the return summary at "other info" priority. No cooldown.
## - No journal line at admission (SimEvent.JOURNAL_AT_NEXT_ACTION_IDS): Session writes one line for the whole
##   total, JOURNAL_LOG_SPILL or _LITTLE, just before the next commit's or discard's own entry.
## - Not suppressed by danger: a spill is a neutral physical fact with no health effect (spec §23.6).
## Payload: time_unix (for {time}) and grams, the overflow at the crossing as a whole number.
## Appended at the end of RuleIndex.all() so no earlier rule's tie order moves.

func _init() -> void:
	id = &"rose_over_top"
	tier = &"info"


func evaluate(ctx: EventContext) -> SimEvent:
	if ctx.state == null or ctx.prev_state == null or ctx.state.empty or ctx.prev_state.empty:
		return null
	if ctx.state.id != ctx.prev_state.id:
		return null
	var before: float = Sim.overflow_g(ctx.prev_state)
	var now: float = Sim.overflow_g(ctx.state)
	if before >= SimConstants.SPILL_LINE_G or now < SimConstants.SPILL_LINE_G:
		return null
	return make_event(ctx, {
		"time_unix": ctx.state.sim_time_unix,
		"grams": roundi(now),
	})
