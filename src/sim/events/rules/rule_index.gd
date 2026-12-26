class_name RuleIndex
extends RefCounted
## Every event rule (events-catalog §2), one instance each. T1's `EventRules.registry()` returns this list.
## The order is the tie-break when two rules fire on one step. It follows the return summary's keep priority
## (game-mechanics §8): attention, milestone, peak, hunger and hooch, other info, then ambient.
##
## The 8 slice rules keep D-048's relative order. Where the Phase 4 rules go, and why (D-061):
## - waking_up: just before first_rise, because first_rise yields to it for the same starter. A restart from
##   the fridge (mechanics §8.2) gets the wake toast for its first rise, not two toasts.
## - getting_stretchy, trait_revealed, first_acetone: milestones (ReturnSummary.EVENT_CLASS), after
##   first_rise. getting_stretchy and the trait reveal come on the same feed (stage steady), in that order.
## - After back_to_strength, the other info outcomes: warm_and_quick (judged at at_peak, like
##   back_to_strength), then off_to_nap. Then the fed_before_peak nudge. A nudge has its own daily cap, so its
##   place only matters against other nudges, and hungry_again can't fire on the feed that fires it.
## - big_bubble: after the Phase 4 rules. It is ambient, the first thing dropped from a summary.
## - stage_mature, stage_seasoned (D-073, Phase 5): appended at the very end, so no earlier rule moves. Both
##   are feed-only info toasts, so their place only matters against the other toasts of the same feed.
## - rose_over_top (D-128, Phase 8): appended after the stage toasts, so no earlier rule moves. It is "other info"
##   in the return summary (ReturnSummary.EVENT_CLASS's default).
## Rules that fire only on an action (on_steps false) or only in the foreground (background false) are left
## out of catch-up's step loop by EventRules.step_registry() (D-061, PERF-03).


static func all() -> Array[EventRule]:
	var rules: Array[EventRule] = [
		RuleMoldFound.new(),
		RuleWarningSigns.new(),
		RuleWakingUp.new(),
		RuleFirstRise.new(),
		RuleGettingStretchy.new(),
		RuleTraitRevealed.new(),
		RuleFirstAcetone.new(),
		RulePeakNow.new(),
		RulePeakedWhileAway.new(),
		RuleHungryAgain.new(),
		RuleHoochForming.new(),
		RuleBackToStrength.new(),
		RuleWarmAndQuick.new(),
		RuleOffToNap.new(),
		RuleFedBeforePeak.new(),
		RuleBigBubble.new(),
		RuleStageToast.new(&"mature"),
		RuleStageToast.new(&"seasoned"),
		RuleRoseOverTop.new(),
	]
	return rules
