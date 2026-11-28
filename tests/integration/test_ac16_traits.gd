extends SliceCase
## AC-16.2: traits change words only (progression §5, CLAUDE.md rule 2). Four phones hold the same starter just
## below `steady` (maturity 0.329) with the same sim seed. Only their 13-day trait ring differs, each scripted
## so a different trait leads. Then every phone plays the same 4-day schedule through the real Session: P1 feeds
## (rye, spelt, 60 and 125%), moves to the window sill, the proofing box and the fridge, smells and inspections.
## The first feed reveals a different trait on each phone, and from then on the starter, its environment, the
## sim RNG and the jar's VisualParams are byte-identical across the four at every checkpoint.

const RNG_SEED: int = 4242


func test_ac_16_2_the_sim_is_byte_identical_whatever_the_trait() -> void:
	if not (ready_for_integration() and require(&"p4_contracts")):
		return
	var phones: Dictionary[StringName, SliceHarness] = {}
	for trait_id: StringName in Traits.IDS:
		phones[trait_id] = _phone_leaning_to(trait_id)
	var schedule: Array[Callable] = _schedule()
	var diverged: PackedStringArray = PackedStringArray()
	for i: int in schedule.size():
		for trait_id: StringName in phones:
			schedule[i].call(phones[trait_id])
		var ref: Dictionary = _sim_bytes(phones[Traits.IDS[0]])
		for trait_id: StringName in phones:
			var got: Dictionary = _sim_bytes(phones[trait_id])
			for part: String in ref:
				if got[part] != ref[part]:
					diverged.append("step %d, %s: %s differs from %s's" % [i, trait_id, part, Traits.IDS[0]])
	var revealed: Array[StringName] = []
	for trait_id: StringName in phones:
		var got_trait: StringName = phones[trait_id].session.get_trait()
		check_eq(got_trait, trait_id, "the scripted trait is revealed")
		check_eq(_trait_events(phones[trait_id]), 1, "%s: trait_revealed once" % trait_id)
		revealed.append(got_trait)
	check_eq(revealed, Traits.IDS, "four runs, four different traits")
	var mature: float = phones[Traits.IDS[0]].session.get_starter().maturity
	check(mature >= Unlocks.STEADY, "the schedule crossed steady (maturity %.3f)" % mature)
	check(diverged.is_empty(), "%d differences:\n    %s" % [diverged.size(), "\n    ".join(diverged.slice(0, 8))])


## The parts of the game that are biology or what the jar shows. Traits may change words (journal, events) and
## the history that scores them, nothing else.
static func _sim_bytes(h: SliceHarness) -> Dictionary:
	var p: Dictionary = h.session.build_payload()
	var snap: StarterSnapshot = h.session.get_snapshot()
	snap.trait_id = &""
	return {
		"starter": SaveCodec.payload_text({"starter": p["starter"]}),
		"environment": SaveCodec.payload_text({"environment": p["environment"]}),
		"rng": SaveCodec.payload_text({"rng": p["rng"]}),
		"visuals": SaveCodec.payload_text({"visuals": h.session.get_visuals().to_dict()}),
		"snapshot": str([snap.state, snap.rise_phase, snap.dormant_cause]),
	}


## A phone at T0 whose last 13 local days each carry one trait's signal (Traits.scores): cool hours for
## patient, warm hours for energetic, two changes a day for sensitive, a comeback a day for resilient.
func _phone_leaning_to(trait_id: StringName) -> SliceHarness:
	var h: SliceHarness = phone("trait_" + String(trait_id))
	var s: StarterState = SliceHarness.mature()
	s.maturity = 0.329
	check_eq(h.seed_save(s, null, RNG_SEED), OK, "%s: seeded" % trait_id)
	var hist := PlayerHistory.new()
	for k: int in range(13, 0, -1):
		var b := DailyBucket.new()
		b.day_key = LocalDay.day_key(T0 - k * DAY, 0)
		b.hours = 24.0
		match trait_id:
			&"patient":
				b.hours_cool = 24.0
			&"energetic":
				b.hours_warm = 24.0
			&"sensitive":
				b.changes = 2
			&"resilient":
				b.comebacks = 1
		hist.daily.append(b)
	# The same payload seed_save writes, with this ring as the history.
	var starter: StarterState = h.disk_starter()
	var env: Variant = h.disk_payload().get("environment", {})
	var rng := RandomNumberGenerator.new()
	rng.seed = RNG_SEED
	var meta := SaveMeta.new()
	meta.created_unix = starter.born_unix
	var payload: Dictionary = {
		"environment": EnvironmentState.from_dict(env).to_dict(), "events": EventLedger.new().to_dict(),
		"history": hist.to_dict(), "journal": [], "memorials": [], "meta": meta.to_dict(),
		"rng": {"sim_seed": str(RNG_SEED), "sim_state": str(rng.state)}, "starter": starter.to_dict(),
	}
	QaTemp.remove(h.dir)
	DirAccess.make_dir_recursive_absolute(h.dir)
	check_eq(SaveStore.new(h.dir).save(payload), OK, "%s: history written" % trait_id)
	h.launch()
	check(not h.session.is_first_run() and h.quarantined().size() <= 1, "%s: the seeded save loads (quarantine %s)"
		% [trait_id, str(h.quarantined())])
	check_eq(h.session.get_starter().maturity, 0.329, "%s: the seeded starter" % trait_id)
	check_eq(Traits.leader(h.session.get_history().daily), trait_id, "%s leads before the reveal" % trait_id)
	check_eq(h.session.get_trait(), &"", "%s: not revealed yet" % trait_id)
	return h


## The same 4 days for every phone. Each step is one Callable(h).
func _schedule() -> Array[Callable]:
	var steps: Array[Callable] = []
	var at: Callable = func(h: SliceHarness, hours_from_t0: float) -> void:
		h.reopen_at(T0 + roundi(hours_from_t0 * HOUR))
	steps.append(func(h: SliceHarness) -> void: _do(h, FeedAction.from_ratio(1.0, 1.0, &"white_bread")))
	steps.append(func(h: SliceHarness) -> void: h.play(3 * HOUR))
	steps.append(func(h: SliceHarness) -> void: _do(h, SmellAction.new()))
	steps.append(func(h: SliceHarness) -> void: _do(h, InspectAction.new(&"consistency")))
	steps.append(func(h: SliceHarness) -> void: _do(h, SetEnvironmentAction.to_location(&"window_sill")))
	steps.append(func(h: SliceHarness) -> void: at.call(h, 12.0))
	steps.append(func(h: SliceHarness) -> void: _do(h, FeedAction.from_preset(1.0, &"rye", 60.0)))
	steps.append(func(h: SliceHarness) -> void: _do(h, SetEnvironmentAction.to_location(&"proofing_box", 28.0)))
	steps.append(func(h: SliceHarness) -> void: h.play(5 * HOUR))
	steps.append(func(h: SliceHarness) -> void: at.call(h, 24.0))
	steps.append(func(h: SliceHarness) -> void: _do(h, FeedAction.from_preset(2.0, &"spelt", 125.0)))
	steps.append(func(h: SliceHarness) -> void: _do(h, SetEnvironmentAction.to_location(&"fridge")))
	steps.append(func(h: SliceHarness) -> void: at.call(h, 60.0))
	steps.append(func(h: SliceHarness) -> void: _do(h, SetEnvironmentAction.to_location(&"counter")))
	steps.append(func(h: SliceHarness) -> void: _do(h, FeedAction.from_ratio(1.0, 1.0, &"whole_wheat")))
	steps.append(func(h: SliceHarness) -> void: h.play_irregular(8 * HOUR))
	steps.append(func(h: SliceHarness) -> void: _do(h, InspectAction.new(&"development")))
	steps.append(func(h: SliceHarness) -> void: at.call(h, 96.0))
	steps.append(func(h: SliceHarness) -> void: _do(h, FeedAction.from_ratio(5.0, 5.0, &"white_bread")))
	steps.append(func(h: SliceHarness) -> void: h.play(2 * HOUR))
	return steps


static func _trait_events(h: SliceHarness) -> int:
	var n: int = 0
	for e: JournalEntry in h.journal_of(&"event"):
		if String(e.data.get("event_id", "")) == "trait_revealed":
			n += 1
	return n


## Every scheduled action must apply, or the four runs would agree only because none of them did anything.
func _do(h: SliceHarness, action: GameAction) -> void:
	var r: ActionResult = h.apply(action)
	check(r.ok, "%s applies (%s)" % [action.kind, r.reason_key])
