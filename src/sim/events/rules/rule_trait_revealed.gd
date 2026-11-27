class_name RuleTraitRevealed
extends EventRule
## trait_revealed (events-catalog §4.8, progression §5), P1: the dominant trait is first set at stage steady,
## or another trait becomes dominant (drift). info, one-time per trait, per starter. T1's PlayerHistory sets
## dominant_trait, trait_since_unix (the grid time it became dominant) and past_traits: the reveal on the feed
## that reaches steady, a drift at a day roll (a step or an action). So this rule runs on steps too.
## Payload: trait (the id), drift (true when another trait was dominant before) and name (the starter's
## name, for {name}). Session journals it as TRAIT_<ID>_* for a reveal and EVENT_TRAIT_DRIFT_* for a drift.
##
## Readings (open decisions in the T4 report):
## - It fires on the first step or action at or after trait_since_unix that admits it, so a toast the daily
##   info cap or warning signs held back still comes, once.
## - Foreground only (background false). The catalog gives it no _AWAY line, so it never becomes a return
##   summary row. A drift that happens while the player is away is told by a toast on the first live step.
## - "One-time per trait": a drift back to a trait this starter already had is not announced again.
## - Traits change wording only (progression §5), so nothing here touches the sim.


func _init() -> void:
	id = &"trait_revealed"
	tier = &"info"
	background = false


func evaluate(ctx: EventContext) -> SimEvent:
	if not ctx.app_foreground:
		return null
	var h: PlayerHistory = ctx.history
	var since: int = h.trait_since_unix
	if h.dominant_trait == &"" or since <= 0 or ctx.now_unix < since:
		return null
	if ctx.ledger.last_fired_unix.get(id, 0) >= since:
		return null
	if h.past_traits.has(h.dominant_trait):
		return null
	if RuleFacts.shows_danger(ctx.derived):
		return null
	return make_event(ctx, {
		"trait": String(h.dominant_trait),
		"drift": not h.past_traits.is_empty(),
		"name": ctx.state.name,
	})
