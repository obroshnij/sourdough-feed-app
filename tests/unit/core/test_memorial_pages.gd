extends CoreCase
## AC-27.5: each loss writes one memorial page with the stats and epitaph of narrative §9.3, and the journal
## caps (SAVE-13) never drop a memorial page. Played through a real Session. Owner: T1.

const H: int = 3600
const DAY: int = 86400
const MEMORIAL_KEYS: Array[StringName] = [&"MEMORIAL_TITLE", &"MEMORIAL_DATES", &"MEMORIAL_STAT_DAYS",
	&"MEMORIAL_STAT_FEEDS", &"MEMORIAL_STAT_PEAKS", &"MEMORIAL_STAT_BEST", &"MEMORIAL_STAT_TRAIT",
	&"MEMORIAL_CAUSE_UNFED", &"MEMORIAL_TIP"]


## What one loss looked like from outside the memorial, recorded just before the discard.
class Loss:
	var starter_id: String = ""
	var name: String = ""
	var born_unix: int = 0
	var discard_unix: int = 0
	var feeds: int = 0
	var peaks: int = 0
	var best_rise: float = 0.0
	var trait_id: StringName = &""
	## Whole warm days from the last feed to mold, from a separate run of the sim (narrative §9.3).
	var unfed_days: int = 0
	var preview: Memorial = null


func before_each() -> void:
	I18nLoader.load_all()


## Steps a copy of the just-fed starter where it sits until mold, counting the steps at 11 C or warmer before
## it (narrative §9.3: fridge days don't count). Independent of PlayerHistory.
static func _warm_days_to_mold(fed: StarterState, env: EnvironmentState) -> int:
	var s: StarterState = fed.copy()
	var warm_s: int = 0
	for i: int in 30 * 1440:
		Sim.step(s, env)
		if s.moldy:
			break
		if s.temp_c >= PlayerHistory.WARM_UNFED_MIN_C:
			warm_s += SimConstants.GRID_S
	@warning_ignore("integer_division")
	return warm_s / DAY


## Feeds `feeds` times, `gap_s` apart (1:f:f white bread), leaves it until moldy, and records the loss.
## Returns null when it didn't mold within 14 days.
func _lose(s: GameSession, clock: FakeClock, feeds: int, f: float, gap_s: int) -> Loss:
	var loss := Loss.new()
	var last_fed: StarterState = null
	var env: EnvironmentState = null
	for i: int in feeds:
		if i > 0:
			clock.advance(gap_s)
		check(s.apply(FeedAction.from_ratio(f, f, &"white_bread")).ok, "feed %d" % (i + 1))
		last_fed = s.get_starter()
		env = s.get_environment()
	loss.unfed_days = _warm_days_to_mold(last_fed, env)
	s.on_background()
	clock.advance(14 * DAY)
	s.on_resume()
	if not check_eq(s.get_snapshot().state, &"moldy", "moldy after 14 days unfed"):
		return null
	var st: StarterState = s.get_starter()
	loss.starter_id = st.id
	loss.name = st.name
	loss.born_unix = st.born_unix
	loss.discard_unix = clock.now_unix()
	loss.feeds = feeds
	loss.peaks = s.get_history().peaks
	loss.best_rise = s.get_history().best_rise
	loss.trait_id = s.get_trait()
	loss.preview = s.preview_memorial()
	var r: ActionResult = s.apply(DiscardStarterAction.to_empty_jar())
	check(r.ok and r.journal_entry != null and r.journal_entry.kind == &"memorial", "Discard writes the memorial")
	return loss


## Every stat of narrative §9.3 against what the loss recorded.
func _check_page(m: Memorial, loss: Loss, tag: String) -> void:
	check_eq(m.to_dict(), loss.preview.to_dict(), tag + ": the page equals the preview the mold sheet showed")
	check_eq(m.starter_id, loss.starter_id, tag + ": its own starter")
	check_eq(m.name, loss.name, tag + ": MEMORIAL_TITLE {name}")
	check_eq(m.dates_args(), {"start_unix": loss.born_unix, "end_unix": loss.discard_unix},
		tag + ": MEMORIAL_DATES, adoption to discard")
	@warning_ignore("integer_division")
	var together: int = (loss.discard_unix - loss.born_unix) / DAY
	check_eq(m.days_together(), together, tag + ": MEMORIAL_STAT_DAYS")
	check_eq(m.feeds_count, loss.feeds, tag + ": MEMORIAL_STAT_FEEDS")
	check_eq(m.peaks_count, loss.peaks, tag + ": MEMORIAL_STAT_PEAKS")
	check(m.peaks_count >= 1, tag + ": it peaked at least once (%d)" % m.peaks_count)
	check_eq(m.best_rise, loss.best_rise, tag + ": MEMORIAL_STAT_BEST")
	check_between(m.best_rise, 1.5, 3.5, tag + ": the tallest rise is a real one")
	check_eq(m.trait_id, loss.trait_id, tag + ": MEMORIAL_STAT_TRAIT")
	check_eq(m.unfed_days, loss.unfed_days, tag + ": MEMORIAL_CAUSE_UNFED {days}, warm days from the last feed")
	check(m.unfed_days >= 6, tag + ": {days} is at least 6 for a starter fed before it was left (%d)" % m.unfed_days)
	var epitaph: StringName = m.epitaph_key()
	if m.trait_id != &"":
		check_eq(epitaph, StringName("MEMORIAL_EPITAPH_%s" % String(m.trait_id).to_upper()), tag + ": trait epitaph")
	else:
		check_eq(epitaph, StringName("MEMORIAL_EPITAPH_%d" % (1 + posmod(StarterState.seed_of(m.starter_id), 3))),
			tag + ": epitaph 1 + seed % 3")
	var keys: Array[StringName] = MEMORIAL_KEYS.duplicate()
	keys.append(epitaph)
	if m.trait_id != &"":
		keys.append(StringName("TRAIT_%s_NAME" % String(m.trait_id).to_upper()))
	for key: StringName in keys:
		check(TranslationServer.translate(key) != key, tag + ": %s is in the catalog" % key)
	var cause: String = Keys.format(m.cause_key(), m.cause_args())
	# D-142: the line names mold and shows no day count, because the count can be 0. unfed_days is checked above.
	check_eq(m.cause_key(), &"MEMORIAL_CAUSE_UNFED", tag + ": the mold cause line, not the retired one")
	check(cause.contains("mold") and not cause.contains("days") and not cause.contains("{"), tag + ": " + cause)
	var dates: String = Keys.format(&"MEMORIAL_DATES", m.dates_args())
	check(not dates.contains("{"), tag + ": " + dates)


## Memorial journal entries, in journal order.
static func _memorial_entries(journal: Array[JournalEntry]) -> Array[JournalEntry]:
	var out: Array[JournalEntry] = []
	for e: JournalEntry in journal:
		if e.kind == &"memorial":
			out.append(e)
	return out


## Two losses: Bramble grows to stage steady on twice-daily 1:2:2 (a trait is revealed), M.'s spare is fed
## once. Each is then left at the counter until moldy. Returns the losses; `s` ends at the empty jar.
func _two_losses(s: GameSession, clock: FakeClock) -> Array[Loss]:
	var out: Array[Loss] = []
	check(s.apply(AdoptStarterAction.new("Bramble", &"skip")).ok, "adopt")
	var first: Loss = _lose(s, clock, 14, 2.0, 12 * H)
	if first == null:
		return out
	check(first.trait_id != &"", "14 twice-daily 1:2:2 feeds reach steady and reveal a trait (%s)" % first.trait_id)
	out.append(first)
	check(s.apply(StartAgainAction.new("Juniper")).ok, "start again with M.'s spare")
	clock.advance(3 * H)
	var second: Loss = _lose(s, clock, 1, 1.0, 0)
	if second != null:
		out.append(second)
	return out


func test_each_loss_writes_one_page_with_its_stats() -> void:
	if not require(&"p4_contracts"):
		return
	var clock := FakeClock.new(T0 + 8 * H)
	var dir: String = fresh_dir("memorials")
	var s := GameSession.new()
	s.setup(clock, SaveStore.new(dir))
	s.boot()
	var losses: Array[Loss] = _two_losses(s, clock)
	if not check_eq(losses.size(), 2, "two losses"):
		s.free()
		return
	var pages: Array[Memorial] = s.get_memorials()
	check_eq(pages.size(), 2, "one memorial per loss")
	var entries: Array[JournalEntry] = _memorial_entries(s.get_journal())
	check_eq(entries.size(), 2, "one memorial journal entry per loss")
	for i: int in mini(pages.size(), 2):
		_check_page(pages[i], losses[i], "loss %d" % (i + 1))
		if i < entries.size():
			check_eq(entries[i].starter_id, losses[i].starter_id, "loss %d: the entry closes its own chapter" % (i + 1))
			check_eq(entries[i].args, {"name": losses[i].name}, "loss %d: MEMORIAL_TITLE args" % (i + 1))
	check_eq(pages[1].trait_id if pages.size() == 2 else &"x", &"", "the spare never reached steady: no trait")
	# Saved and loaded back unchanged.
	var memorial_dicts: Array = []
	for m: Memorial in pages:
		memorial_dicts.append(m.to_dict())
	s.free()
	var again := GameSession.new()
	again.setup(clock, SaveStore.new(dir))
	again.boot()
	var back: Array = []
	for m: Memorial in again.get_memorials():
		back.append(m.to_dict())
	check_eq(back, memorial_dicts, "the pages survive a relaunch")
	check_eq(_memorial_entries(again.get_journal()).size(), 2, "and so do their journal entries")
	again.free()


func test_the_journal_caps_never_drop_a_memorial_page() -> void:
	if not require(&"p4_contracts"):
		return
	var clock := FakeClock.new(T0 + 8 * H)
	var dir: String = fresh_dir("memorial_caps")
	var s := GameSession.new()
	s.setup(clock, SaveStore.new(dir))
	s.boot()
	var losses: Array[Loss] = _two_losses(s, clock)
	if not check_eq(losses.size(), 2, "two losses"):
		s.free()
		return
	var kept: Array[JournalEntry] = _memorial_entries(s.get_journal())
	var kept_uids: Array[int] = []
	for e: JournalEntry in kept:
		kept_uids.append(e.uid)
	var milestones: int = 0
	for e: JournalEntry in s.get_journal():
		if e.kind == &"milestone":
			milestones += 1
	check(milestones >= 1, "Bramble's Day one page is in the journal (%d)" % milestones)
	# A third starter, fed for real a few times. Then its feed line again and again through Session's own
	# journal path (_make_entry, then _append_journal, which applies the caps to every entry), until the caps
	# have dropped every other line of the first two chapters. A real feed costs a save each (about 25 ms), so
	# 300 of them would add 7 s to the suite for the same cap code.
	check(s.apply(StartAgainAction.new("Rye")).ok, "start again")
	var template: JournalEntry = null
	for i: int in 3:
		clock.advance(4 * H)
		var r: ActionResult = s.apply(FeedAction.from_ratio(1.0, 1.0, &"white_bread"))
		if r.ok and r.journal_entry != null and r.journal_entry.kind == &"feed":
			template = r.journal_entry
	if not check(template != null, "a real feed line to copy"):
		s.free()
		return
	var old_ids: Array[String] = [losses[0].starter_id, losses[1].starter_id]
	var lines: int = 0
	while lines < 2000 and _old_lines(s.get_journal(), old_ids) > 0:
		var e: JournalEntry = s._make_entry(&"feed", template.text_key, template.data.duplicate(true))
		e.args = template.args.duplicate(true)
		s._append_journal(e)
		lines += 1
	check(lines > 200, "the caps bind after hundreds of lines (%d)" % lines)
	s.on_background()
	var journal: Array[JournalEntry] = s.get_journal()
	check_eq(_old_lines(journal, old_ids), 0, "after %d lines the caps dropped every old feed, move and event" % lines)
	var bytes: int = 0
	for e: JournalEntry in journal:
		bytes += e.saved_bytes()
	check(journal.size() <= JournalEntry.CAP and bytes <= JournalEntry.BYTE_CAP,
		"inside SAVE-13's caps: %d entries, %d bytes" % [journal.size(), bytes])
	var still: Array[int] = []
	for e: JournalEntry in _memorial_entries(journal):
		still.append(e.uid)
	check_eq(still, kept_uids, "both memorial pages are still there")
	var still_milestones: int = 0
	for e: JournalEntry in journal:
		if e.kind == &"milestone" and old_ids.has(e.starter_id):
			still_milestones += 1
	check(still_milestones >= 1, "the old chapters' milestone lines stay too (%d)" % still_milestones)
	check_eq(s.get_memorials().size(), 2, "the memorials list is never trimmed")
	s.free()
	var again := GameSession.new()
	again.setup(clock, SaveStore.new(dir))
	again.boot()
	var reloaded: Array[int] = []
	for e: JournalEntry in _memorial_entries(again.get_journal()):
		reloaded.append(e.uid)
	check_eq(reloaded, kept_uids, "and after a relaunch")
	again.free()


## Lines of the old chapters that the caps may drop (everything but memorial and milestone).
static func _old_lines(journal: Array[JournalEntry], old_ids: Array[String]) -> int:
	var n: int = 0
	for e: JournalEntry in journal:
		if old_ids.has(e.starter_id) and e.kind != &"memorial" and e.kind != &"milestone":
			n += 1
	return n
