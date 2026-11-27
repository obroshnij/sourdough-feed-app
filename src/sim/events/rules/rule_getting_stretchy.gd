class_name RuleGettingStretchy
extends EventRule
## getting_stretchy (events-catalog §4.6, game-mechanics §7.4, progression §2 and §3), P1: `maturity` reaches
## the `steady` threshold (0.33, spec §9, SimConstants.MATURITY_STAGE_MIN). info, one-time per starter.
## Pairs with the stage_steady milestone and the consistency and development chips.
##
## Maturity changes only at a feed (spec §6), so the rule runs on feed actions only. It fires on the first
## feed of this starter with maturity at or above steady. That is the crossing feed. A toast the daily info
## cap blocked comes back on the next feed, and a starter that was already steady before this rule existed
## (an older save) gets it on its next feed (reading, open decisions in the T4 report).

const STEADY_STAGE: int = 1


func _init() -> void:
	id = &"getting_stretchy"
	tier = &"info"
	on_steps = false


func evaluate(ctx: EventContext) -> SimEvent:
	if ctx.last_action == null or ctx.last_action.kind != &"feed":
		return null
	var s: StarterState = ctx.state
	if s.maturity < SimConstants.MATURITY_STAGE_MIN[STEADY_STAGE]:
		return null
	if RuleFacts.shows_danger(ctx.derived):
		return null
	if RuleFacts.fired_for_starter(ctx.ledger, id, s):
		return null
	return make_event(ctx)
