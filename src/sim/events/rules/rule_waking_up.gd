class_name RuleWakingUp
extends EventRule
## waking_up (events-catalog §4.3, game-mechanics §7.4 and §8.2, spec §14.1): the first rise after leaving
## the fridge. `rise` crosses RISE_NOTICEABLE (1.25) upward after PlayerHistory.fridge_left_unix, the time a
## cold-dormant jar last left the fridge. A short visit that never chilled it is not a stay, so it doesn't
## arm. info, once per fridge stay (no timed cooldown; test-plan AC-06.5): each stay sets a new
## fridge_left_unix. Pairs with first_wake.
##
## Readings (open decisions in the T4 report):
## - Never while the jar is back in the fridge: "The nap is over" would be wrong there.
## - It comes before first_rise in RuleIndex, and first_rise yields to it for the same starter. A starter
##   whose first rise is its wake from the fridge (the first_restart preset, mechanics §8.2) gets this toast,
##   not two toasts for one rise.


func _init() -> void:
	id = &"waking_up"
	tier = &"info"


func evaluate(ctx: EventContext) -> SimEvent:
	# Inlined crossing test: this runs on every grid step of a catch-up.
	var s: StarterState = ctx.state
	if s.rise < RuleFacts.RISE_NOTICEABLE or ctx.prev_state.rise >= RuleFacts.RISE_NOTICEABLE:
		return null
	var left: int = ctx.history.fridge_left_unix
	if left <= 0 or s.sim_time_unix <= left:
		return null
	if ctx.env.location == &"fridge":
		return null
	if RuleFacts.shows_danger(ctx.derived):
		return null
	if RuleFacts.fired_after(ctx.ledger, id, left):
		return null
	return make_event(ctx)
