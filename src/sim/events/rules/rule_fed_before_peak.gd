class_name RuleFedBeforePeak
extends EventRule
## fed_before_peak (events-catalog §4.4, game-mechanics §2.4 and §7.4): `consecutive_early_feeds` reaches 3.
## A feed is early when `rise_phase` was freshly_fed, developing or active at feed time
## (PlayerHistory.feed_timing_class reads rise_phase, not the label). nudge, 72 h cooldown.
## Fires on the feed action itself: PlayerHistory.record_action has already counted that feed.
##
## Readings (open decisions in the T4 report):
## - "Reaches 3" fires on any early feed while the run is 3 or more, so a nudge the daily cap (2) or the
##   cooldown blocked comes back on the next early feed of the same run. The 72 h cooldown keeps it to one
##   per run in practice (test-plan EC-04: 12 feeds 10 minutes apart fire it once).
## - No `expires_if`: the card's lesson ("each peak comes later") stays true after the next feed, and
##   EventScheduler has no condition for "the early run ended".

const COOLDOWN_S: int = 72 * 3600
## events-catalog §4.4 and game-mechanics §7.4: three early feeds in a row.
const EARLY_FEEDS: int = 3


func _init() -> void:
	id = &"fed_before_peak"
	tier = &"nudge"
	cooldown_s = COOLDOWN_S
	on_steps = false


func evaluate(ctx: EventContext) -> SimEvent:
	if ctx.last_action == null or ctx.last_action.kind != &"feed":
		return null
	if ctx.history.consecutive_early_feeds < EARLY_FEEDS:
		return null
	if RuleFacts.shows_danger(ctx.derived):
		return null
	return make_event(ctx)
