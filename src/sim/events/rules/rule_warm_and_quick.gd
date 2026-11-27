class_name RuleWarmAndQuick
extends EventRule
## warm_and_quick (events-catalog §4.5, game-mechanics §7.4, spec §14.1): at a place warmer than the counter,
## the cycle peaks in at most 0.85 x the time the same feed takes at 22 C. info, 72 h cooldown.
## The reference is PlayerHistory.feed_ref_at_peak_s (T1, Forecast.reference_at_peak_s): the same post-feed
## state, with its own feed_jitter and temp_c set to 22, stepped at the counter until rise_phase enters
## at_peak. Payload: time_unix, the peak time.
##
## Readings (open decisions in the T4 report):
## - Judged on the step rise_phase enters at_peak, against the reference's at_peak start: like for like,
##   and the toast "Peaked early" is true when it shows. The spec's "peak time" (the cycle maximum) is known
##   only once the rise falls. The two differ by 0.05 to 0.15 h (spec §14.1) in both runs.
## - "Warm" is the place's set temperature above the counter's 22 C (spec §14.2: the place, not the lagging
##   temp_c): warm_spot, and proofing_box at any dial setting. At 24 C the peak takes about 0.89 of the 22 C
##   time, so the proofing box fires it only from about 26 C.
## - Once per rise cycle, on top of the cooldown.

const COOLDOWN_S: int = 72 * 3600
## Spec §14.1: at most 0.85 x the 22 C forecast for the same feed.
const QUICK_SHARE: float = 0.85


func _init() -> void:
	id = &"warm_and_quick"
	tier = &"info"
	cooldown_s = COOLDOWN_S


func evaluate(ctx: EventContext) -> SimEvent:
	if ctx.derived.rise_phase != &"at_peak" or ctx.prev_derived.rise_phase == &"at_peak":
		return null
	var counter: Array = SimConstants.LOCATIONS[&"counter"]
	var counter_c: float = counter[0]
	if ctx.env.temperature_c <= counter_c:
		return null
	var reference: int = ctx.history.feed_ref_at_peak_s
	if reference <= 0:
		return null
	var s: StarterState = ctx.state
	if s.since_feed_s > QUICK_SHARE * reference:
		return null
	if RuleFacts.shows_danger(ctx.derived):
		return null
	if RuleFacts.fired_after(ctx.ledger, id, RuleFacts.cycle_start(s)):
		return null
	return make_event(ctx, {"time_unix": s.sim_time_unix})
