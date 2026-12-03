class_name RuleStageToast
extends EventRule
## stage_mature and stage_seasoned (D-073, progression §4.1, events-catalog §4.10 and §4.11): one info toast when
## a feed leaves the starter exactly at that maturity stage. One instance per stage. Feed-only (on_steps
## false) and foreground-only (background false), so catch-up never runs it (D-061).
##
## Maturity changes only inside Sim.feed (spec §6) and never falls (spec §9), so a stage is only ever reached
## at a live feed. Due on a feed when the stage after the feed is exactly this one, the state shows no danger
## (CLAUDE.md rule 5) and this starter hasn't had it admitted (RuleFacts.fired_for_starter). A toast the daily
## info cap blocked is due again on the next feed, like getting_stretchy, and stops being due at the next
## stage. Steady has no toast: getting_stretchy tells that feed.
##
## The toast's copy is MILESTONE_STAGE_<S>_TOAST (SimEvent.key_for). Session writes no event line for it: the
## stage line Session writes on the same feed is the record.

## The stages that toast, in order.
const STAGES: Array[StringName] = [&"mature", &"seasoned"]

var stage: StringName = &""


func _init(stage_id: StringName = &"mature") -> void:
	stage = stage_id
	id = StringName("stage_%s" % stage_id)
	tier = &"info"
	on_steps = false
	background = false


func evaluate(ctx: EventContext) -> SimEvent:
	if ctx.last_action == null or ctx.last_action.kind != &"feed":
		return null
	var s: StarterState = ctx.state
	if s.empty or SimConstants.maturity_stage(s.maturity) != stage:
		return null
	if RuleFacts.shows_danger(ctx.derived):
		return null
	if RuleFacts.fired_for_starter(ctx.ledger, id, s):
		return null
	return make_event(ctx)
