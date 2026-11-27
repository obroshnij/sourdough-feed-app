class_name RuleOffToNap
extends EventRule
## off_to_nap (events-catalog §4.2, game-mechanics §7.4): the jar is moved into the fridge from another place.
## info, 24 h cooldown. Pairs with first_nap (journal only). Session skips the move's own journal line when
## this fires (game-copy §11). Payload: time_unix, for the journal's {time}. Action-only (on_steps false).
##
## Readings (open decisions in the T4 report):
## - Choosing the fridge again while the jar is already there is not a move (EventContext.prev_env). The
##   place sheet re-applies the current place when it is tapped again.
## - Not while unhealthy: "it can wait days or weeks" would read as reassurance next to warning signs
##   (CLAUDE.md rule 5). The move is still logged by its own journal line. A moldy jar can't be moved.

const COOLDOWN_S: int = 24 * 3600


func _init() -> void:
	id = &"off_to_nap"
	tier = &"info"
	cooldown_s = COOLDOWN_S
	on_steps = false


func evaluate(ctx: EventContext) -> SimEvent:
	if ctx.last_action == null or ctx.last_action.kind != &"environment":
		return null
	if ctx.env.location != &"fridge" or ctx.prev_env == null or ctx.prev_env.location == &"fridge":
		return null
	if RuleFacts.shows_danger(ctx.derived):
		return null
	return make_event(ctx, {"time_unix": ctx.state.sim_time_unix})
