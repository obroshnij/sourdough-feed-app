extends SliceCase
## AC-17.9 (spec v1.1 §14, "Risen, then into the fridge"; D-060) through the real Session: fed 1:1:1 white, 4 h on
## the counter, then the fridge. The spec's script gives 1.90x at 2 h and 1.45x at 12 h in the fridge. QA's run of
## tools/sim-reference/sim.py (2026-11-28) gives 1.876 / 1.898 / 1.920 at 2 h and 1.449 / 1.454 / 1.457 at 12 h
## for feed_u 0, 0.5 and 1, so the bounds are the spec's numbers plus its 0.05x drift allowance (§18), for every
## draw. Inspections go through Session.apply(InspectAction) as the chips do, hour by hour, until the rise is back
## under 1.1: while `dormant` with rise >= 1.1 the observation follows `rise_phase` and the meaning is the shared
## INSPECT_ANY_DORMANT_RISEN_MEAN; under 1.1 the `dormant` keys return. `bubbles` reads `none` only once the rise
## is under 1.1 as well. `development` reads the stage, not the rise (spec §14), so it isn't part of this rule.

const KINDS: Array[StringName] = [&"height", &"bubbles", &"surface", &"consistency"]
const RISEN_MEAN: StringName = &"INSPECT_ANY_DORMANT_RISEN_MEAN"


func test_ac_17_9_risen_then_into_the_fridge() -> void:
	if not (ready_for_integration() and require(&"p4_contracts")):
		return
	for draw: float in [0.5, 0.0, 0.9999]:
		var h: SliceHarness = mature_phone("risen_%d" % roundi(draw * 100), SliceHarness.seed_for_draw(draw))
		var tag: String = "feed_u %.2f" % draw
		check(h.apply(feed_111()).ok, tag + ": fed 1:1:1")
		h.play(4 * HOUR)
		check(h.apply(SetEnvironmentAction.to_location(&"fridge")).ok, tag + ": into the fridge")
		h.play(2 * HOUR)
		check_eq(h.state(), &"dormant", tag + ": dormant at 2 h")
		check_eq(h.session.get_snapshot().dormant_cause, &"cold", tag + ": cold")
		var at_2h: float = h.session.get_starter().rise
		check_between(at_2h, 1.90 - TOL_RISE, 1.90 + TOL_RISE, tag + ": rise at 2 h")
		h.play(10 * HOUR)
		check_eq(h.state(), &"dormant", tag + ": dormant at 12 h")
		var at_12h: float = h.session.get_starter().rise
		check_between(at_12h, 1.45 - TOL_RISE, 1.45 + TOL_RISE, tag + ": rise at 12 h")
		print("    AC-17.9 %s: %.3fx at 2 h, %.3fx at 12 h in the fridge" % [tag, at_2h, at_12h])
		if draw != 0.5:
			continue
		# The readouts, hourly from 12 h in the fridge until 6 h after the rise is back under 1.1 (at most 10 days).
		var problems: PackedStringArray = PackedStringArray()
		var risen_reads: int = 0
		var flat_reads: int = 0
		var hours_flat: int = 0
		for hour: int in 10 * 24:
			var s: StarterState = h.session.get_starter()
			var snap: StarterSnapshot = h.session.get_snapshot()
			if snap.state == &"dormant" and not snap.is_warning:
				var risen: bool = s.rise >= 1.1
				for kind: StringName in KINDS:
					var r: ActionResult = h.apply(InspectAction.new(kind))
					var look: InspectionReadout = r.readout as InspectionReadout
					if look == null:
						problems.append("%s at %d h: no readout" % [kind, hour])
						continue
					_judge(look, kind, risen, snap.rise_phase, s.rise, hour, problems)
				if risen:
					risen_reads += 1
				else:
					flat_reads += 1
			if s.rise < 1.1:
				hours_flat += 1
				if hours_flat > 6:
					break
			h.play(HOUR)
		check(risen_reads >= 12, "read while still risen for 12 h or more (%d)" % risen_reads)
		check(flat_reads >= 1, "and read again once back under 1.1 (%d)" % flat_reads)
		print("    AC-17.9 readouts: %d hours risen, %d under 1.1" % [risen_reads, flat_reads])
		check(problems.is_empty(), "%d problems:\n    %s" % [problems.size(), "\n    ".join(problems.slice(0, 10))])


func _judge(look: InspectionReadout, kind: StringName, risen: bool, phase: StringName, rise: float, hour: int,
		problems: PackedStringArray) -> void:
	var where: String = "%s at %d h (rise %.3f, %s)" % [kind, hour, rise, phase]
	var obs: String = String(look.text_key)
	if risen:
		if look.meaning_key != RISEN_MEAN:
			problems.append("%s: meaning %s, expected %s" % [where, look.meaning_key, RISEN_MEAN])
		if obs.contains("_DORMANT_"):
			problems.append("%s: observation %s is a dormant key while still risen" % [where, obs])
		if kind != &"consistency" and not obs.contains(String(phase).to_upper()):
			problems.append("%s: observation %s doesn't follow the rise phase" % [where, obs])
		if kind == &"bubbles" and look.observations.has(&"none"):
			problems.append("%s: bubbles none while still risen" % where)
	else:
		if look.meaning_key == RISEN_MEAN:
			problems.append("%s: the risen meaning under 1.1" % where)
		if not obs.contains("_DORMANT_"):
			problems.append("%s: observation %s, expected a dormant key under 1.1" % [where, obs])
