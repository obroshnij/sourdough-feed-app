class_name RuleFirstRise
extends EventRule
## first_rise (events-catalog §3.1, game-mechanics §7.4): after the first real-time feed of this starter,
## `rise` crosses RISE_NOTICEABLE (1.25, spec §14.1) upward. info, one-time per starter.
## "Real-time feed" means the cycle's feed happened on this starter's own clock (at or after born_unix),
## so the preset's and the B6 demo's cycles never count. The first such cycle that reaches 1.25 fires.
## It yields to waking_up (Phase 4, listed just before it): when this starter's first rise was its wake
## from the fridge, waking_up told that rise, so it never fires for that starter (one toast per rise).

const WAKING_UP: StringName = &"waking_up"


func _init() -> void:
	id = &"first_rise"
	tier = &"info"


func evaluate(ctx: EventContext) -> SimEvent:
	# Inlined crossing test: this runs on every grid step of a catch-up.
	var s: StarterState = ctx.state
	if s.rise < RuleFacts.RISE_NOTICEABLE or ctx.prev_state.rise >= RuleFacts.RISE_NOTICEABLE:
		return null
	if RuleFacts.shows_danger(ctx.derived):
		return null
	if RuleFacts.feed_unix(s) < Sim.grid(s.born_unix):
		return null
	if RuleFacts.fired_for_starter(ctx.ledger, id, s) or RuleFacts.fired_for_starter(ctx.ledger, WAKING_UP, s):
		return null
	return make_event(ctx)
