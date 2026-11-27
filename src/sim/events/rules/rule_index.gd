class_name RuleIndex
extends RefCounted
## Every event rule (events-catalog §2), one instance each. T1's `EventRules.registry()` returns this list.
## The order is the tie-break when two rules fire on one step. It follows the return summary's keep priority
## (game-mechanics §8): attention, milestone, peak, hunger and hooch, other info, then ambient.
##
## The 8 slice rules keep D-048's relative order. Where the Phase 4 rules go, and why:
## - waking_up: just before first_rise, because first_rise yields to it for the same starter. A restart from
##   the fridge (mechanics §8.2) gets the wake toast for its first rise, not two toasts.
## - getting_stretchy, first_acetone: milestones (ReturnSummary.EVENT_CLASS), after first_rise.
## - back_to_strength, then the other info outcomes: off_to_nap and warm_and_quick (pending T1's Phase 4
##   contracts), then the fed_before_peak nudge. A nudge has its own daily cap, so its place only matters
##   against other nudges, and hungry_again can't fire on the feed that fires it.
## - big_bubble: last. It is ambient, the first thing dropped from a summary.


static func all() -> Array[EventRule]:
	var rules: Array[EventRule] = [
		RuleMoldFound.new(),
		RuleWarningSigns.new(),
		RuleWakingUp.new(),
		RuleFirstRise.new(),
		RuleGettingStretchy.new(),
		RuleFirstAcetone.new(),
		RulePeakNow.new(),
		RulePeakedWhileAway.new(),
		RuleHungryAgain.new(),
		RuleHoochForming.new(),
		RuleBackToStrength.new(),
		RuleFedBeforePeak.new(),
		RuleBigBubble.new(),
	]
	return rules
