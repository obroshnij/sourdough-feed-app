extends SliceCase
## Phase 4, AC-27 (D-068: the richer journal is what exists now) through the real Session:
## - AC-27.1 a chapter per starter: entries keep their starter's id, and a new starter starts a new chapter.
## - AC-27.3 unlock milestone lines: one line per unlock, in Unlocks.EARNED order, never twice, and unlocks
##   (and their lines) are per player, so a new starter neither loses nor repeats them.

const CATALOG: String = "res://src/i18n/en.csv"


func test_ac_27_1_and_27_3_unlock_lines_and_a_chapter_per_starter() -> void:
	if not require(&"p4_contracts"):
		return
	var h: SliceHarness = phone("ac27")
	var st: StarterState = SliceHarness.mature()
	st.maturity = 0.329  # one 1:1:1 feed after a real peak reaches steady (0.33)
	h.seed_save(st)
	var s: GameSession = h.launch()
	var old_id: String = s.get_starter().id
	# 6D (D-116, D-117, progression §3): the flours are lessons, open from the first feed, and a white-only feed
	# gives rye's and hydration's lessons at the old steady moment, so the lines below keep their order.
	if _T1.landed(&"p6d_core"):
		check(s.is_unlocked(&"rye"), "rye is open from the first feed (a lesson, not an unlock)")
	else:
		check(not s.is_unlocked(&"rye"), "rye is closed before steady")
	check(h.apply(FeedAction.from_ratio(1.0, 1.0, &"white_bread")).ok, "the feed that reaches steady")
	check(s.get_starter().maturity >= Unlocks.STEADY, "maturity reached steady (%.4f)" % s.get_starter().maturity)
	h.play(10 * HOUR)
	var lines: Array[String] = _unlock_lines(h)
	var steady: Array[String] = ["window_sill", "rye", "hydration", "consistency", "development"]
	for id: String in steady + ["whole_wheat"]:
		check_eq(lines.count(id), 1, "one journal line for %s" % id)
	var order: Array[String] = []
	for id: String in lines:
		if steady.has(id):
			order.append(id)
	check_eq(order, steady, "the steady unlocks are journaled in Unlocks.EARNED order")
	check(not lines.has("spelt") and not lines.has("proofing_box"), "nothing from mature yet")
	var catalog: String = FileAccess.get_file_as_string(CATALOG)
	for e: JournalEntry in h.journal_of(&"milestone"):
		if String(e.data.get("milestone", "")) in ["unlock", "lesson"]:
			check(catalog.contains("\n%s," % e.text_key), "%s is in en.csv" % e.text_key)
			check(catalog.contains("\n%s," % String(e.data.get("body_key", ""))), "%s is in en.csv" % e.data.get("body_key", ""))
	h.apply(FeedAction.from_ratio(1.0, 1.0, &"white_bread"))
	h.play(HOUR)
	check_eq(_unlock_lines(h).size(), lines.size(), "a later feed adds no unlock line")
	# Lose this starter by neglect (moldy about 8.9 d after a feed at the counter), discard, start again.
	s = h.reopen_at(h.clock.now_unix() + 10 * DAY)
	if not check(s.get_starter().moldy, "10 days unfed: moldy"):
		return
	check(h.apply(DiscardStarterAction.to_empty_jar()).ok, "discard")
	check(h.apply(StartAgainAction.new("Crumb")).ok, "start again")
	var new_id: String = s.get_starter().id
	check(s.is_unlocked(&"rye") and s.is_unlocked(&"window_sill"), "unlocks are per player: still open")
	h.play(HOUR)
	check_eq(_unlock_lines(h).size(), lines.size(), "the new starter repeats no unlock line")
	var after: bool = false
	var mixed: int = 0
	for e: JournalEntry in s.get_journal():
		if e.starter_id == new_id:
			after = true
		elif after and e.kind != &"memorial":
			mixed += 1
	check(after, "the new starter has its own chapter")
	check_eq(mixed, 0, "no old-starter entry after the new chapter starts")
	var old_left: int = 0
	for e: JournalEntry in s.get_journal():
		if e.starter_id == old_id:
			old_left += 1
	check(old_left > lines.size(), "the old chapter is kept (%d entries)" % old_left)
	# AC-27.4 (D-070): the Day one page is for a starter adopted through the tour or the skip path (one each:
	# int/ac13_onboarding). This phone's first starter was seeded, not adopted, and a "Start again" starter's
	# first feed writes none either.
	check(h.apply(FeedAction.from_ratio(1.0, 1.0, &"white_bread")).ok, "the new starter's first feed")
	var day_one: Array[String] = []
	for e: JournalEntry in s.get_journal():
		if e.kind == &"milestone" and String(e.data.get("milestone", "")) == "day_one":
			day_one.append(e.starter_id)
	check_eq(day_one.size(), 0, "no Day one page for a seeded or a Start again starter (%s)" % str(day_one))


## The unlock lines' ids in journal order. From p6d_core (D-117, progression §3) the flours and `hydration` write a
## lesson line instead ({"milestone": "lesson", "lesson": id}), in the same EARNED order, so both count.
static func _unlock_lines(h: SliceHarness) -> Array[String]:
	var out: Array[String] = []
	for e: JournalEntry in h.journal_of(&"milestone"):
		var kind: String = String(e.data.get("milestone", ""))
		if kind == "unlock" or kind == "lesson":
			out.append(String(e.data.get(kind, "")))
	return out
