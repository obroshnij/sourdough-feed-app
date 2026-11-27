class_name RuleFirstAcetone
extends EventRule
## first_acetone (events-catalog §4.1, game-mechanics §7.4): the first smell result whose primary descriptor
## is `acetone` or `alcohol`. info, one-time per player.
##
## Readings (open decisions in the T4 report):
## - "Per player" is the scheduler's per-save `one_time` flag, because the ledger is kept across starters
##   and smell knowledge is the player's (progression §3). It is the only rule that uses `one_time`.
## - It reads the same SmellModel.read() the smell card shows, so the toast always agrees with the card
##   (CLAUDE.md rule 2). Only a smell action fires it; time passing never does.
## - When `musty` is present it is always listed first (spec §13), so a starter at the watch stage, with
##   warning signs or with mold never fires it. The toast says "That's hunger", which would be wrong there.


func _init() -> void:
	id = &"first_acetone"
	tier = &"info"
	one_time = true
	on_steps = false


func evaluate(ctx: EventContext) -> SimEvent:
	if ctx.last_action == null or ctx.last_action.kind != &"smell":
		return null
	if ctx.ledger.once_flags.get(id, false):
		return null
	if RuleFacts.shows_danger(ctx.derived):
		return null
	var primary: StringName = SmellModel.read(ctx.state, ctx.env).primary
	if primary != &"acetone" and primary != &"alcohol":
		return null
	return make_event(ctx)
