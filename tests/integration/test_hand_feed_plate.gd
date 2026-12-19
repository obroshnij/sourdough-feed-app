extends CounterCase
## QA, 6D (test-plan AC-42.25, BT-28; mechanics §16.5; ux §25.7): the usual-range word on the live plate, through
## the Bus ops T2's gestures send (feed_manual(true), feed_op, feed_manual(false)) and T3's CounterNotes on the
## flow's fake clock, read from the plate as drawn (CounterPlate.line_texts()) and from the note slot's keys.
##
## The at_peak jar's culture is at 100%, so a keep of K holds K/2 flour and K/2 water, and the jar's hydration is
## (K/2 + water) / (K/2 + flour). Every case below is worked out by hand from that. The keeps are poured out of
## 150 g by a binary fraction (75, 37.5, 18.75, 9.375 g), so the draft's scaling is exact and an edge is the edge.
## The same edges after a pour-out that leaves float noise (50 g, 10 g) are QA-P6-51, below.
## - Silent inside 1:1 to 1:10 and 60 to 125%, edges included, even from the lid twist.
## - Outside, after the settle: 1:0.5 small_feed, 1:12 big_feed, 55% stiff, 130% runny. Never during a pour or
##   within SETTLE_S (1 s) after it; never while flour or water is 0, except from the lid twist.
## - A tap cycles the _TAP lines (ratio, then hydration, then the words), the words come back after 8 s with no
##   touch or at the next pour, and a tap never shows or hides the controls.

const WORD_KEYS: Array[StringName] = [&"COUNTER_NOTE_SMALL_FEED", &"COUNTER_NOTE_BIG_FEED", &"COUNTER_NOTE_DRY",
	&"COUNTER_NOTE_STIFF", &"COUNTER_NOTE_RUNNY"]
const NOTE_TAP_MIN_PT: float = 44.0


func test_bt_28_silent_inside_the_usual_range_edges_included() -> void:
	if not ready_6d():
		return
	# [keep, flour, water, label]: ratio flour / keep, hydration (keep/2 + water) / (keep/2 + flour).
	var cases: Array[Array] = [
		[75.0, 75.0, 50.0, "1:1 at 78% (the ratio's low edge)"],
		[9.375, 93.75, 80.0, "1:10 at 86% (the ratio's high edge)"],
		[37.5, 37.5, 15.0, "1:1 at 60% (the hydration's low edge)"],
		[37.5, 37.5, 51.5625, "1:1 at 125% (the hydration's high edge)"],
		[18.75, 93.75, 80.0, "1:5 at 87%"],
	]
	for c: Array in cases:
		var tag: String = c[3]
		if not await _mix(float(c[0]), float(c[1]), float(c[2]), tag):
			return
		check(draft().notes().is_empty(), "%s: no note from the draft: %s" % [tag, str(draft().notes())])
		tick_ms(1500)
		check(_words().is_empty(), "%s: no word after the settle: %s" % [tag, str(_slot())])
		await lid(&"closing")
		tick_ms(16)
		check(_words().is_empty(), "%s: none from the lid twist either: %s" % [tag, str(_slot())])
		await _remount()


func test_bt_28_outside_it_shows_after_the_settle_never_during_or_within_1_s() -> void:
	if not ready_6d():
		return
	var cases: Array[Array] = [
		[75.0, 37.5, 30.0, &"COUNTER_NOTE_SMALL_FEED", "1:0.5 at 90%"],
		[9.375, 112.5, 70.0, &"COUNTER_NOTE_BIG_FEED", "1:12 at 64%"],
		[37.5, 37.5, 12.1875, &"COUNTER_NOTE_STIFF", "1:1 at 55%"],
		[37.5, 37.5, 54.375, &"COUNTER_NOTE_RUNNY", "1:1 at 130%"],
	]
	for c: Array in cases:
		var tag: String = c[4]
		if not await _mix(float(c[0]), float(c[1]), float(c[2]), tag, false):
			return
		tick_ms(2000)
		check(_words().is_empty(), "%s: no word during the pour: %s" % [tag, str(_slot())])
		_bus().emit_signal(&"feed_manual", false)
		tick_ms(992)
		check(_words().is_empty(), "%s: no word 992 ms after the pour: %s" % [tag, str(_slot())])
		tick_ms(16)
		var want: Array[StringName] = [c[3]]
		check_eq(_words(), want, "%s: the word shows from 1 s after the pour" % tag)
		await tree.process_frame
		var lines: PackedStringArray = ui.counter.plate.line_texts()
		check(lines.size() >= 2 and lines[lines.size() - 1] == tr(c[3]),
			"%s: the plate draws it as its last line: %s" % [tag, str(lines)])
		# A new pour hides it at once.
		_bus().emit_signal(&"feed_manual", true)
		op(JarDraft.OP_POUR_WATER, 0.5)
		tick_ms(16)
		check(_words().is_empty(), "%s: a new pour hides it: %s" % [tag, str(_slot())])
		_bus().emit_signal(&"feed_manual", false)
		await _remount()


## QA-P6-51: the same inclusive edges after a pour-out whose scaling leaves float noise. 150 g poured out to 50 g
## keeps 50.00000000000001 g, so 50 g of flour reads 0.9999999999999999 and FeedLimits.notes() says small_feed
## while the plate draws "1 : 1 : 1"; 10 g keeps 9.999999999999998 g and 1:10 says big_feed. Spec §22.7: "usual
## 1 to 10, inclusive". sim.py's usual_notes() compares the same way, so the fix belongs in both.
func test_bt_28_qa_p6_51_the_edges_hold_after_a_pour_out() -> void:
	if not ready_6d():
		return
	for c: Array in [[50.0, 50.0, 50.0, "1:1 at 100%"], [10.0, 100.0, 80.0, "1:10 at 81%"]]:
		var tag: String = c[3]
		if not await _mix(float(c[0]), float(c[1]), float(c[2]), tag):
			return
		tick_ms(1500)
		await tree.process_frame
		check(_words().is_empty(), "%s: no word at the edge (plate: %s; draft kept %.14f g): %s" % [tag,
			str(ui.counter.plate.line_texts()), draft().kept_g, str(_slot())])
		await _remount()


func test_bt_28_never_while_flour_or_water_is_0_except_from_the_lid_twist() -> void:
	if not ready_6d():
		return
	for c: Array in [[10.0, 120.0, 0.0, "flour only at 1:12"], [50.0, 0.0, 60.0, "water only"]]:
		var tag: String = c[3]
		if not await _mix(float(c[0]), float(c[1]), float(c[2]), tag):
			return
		check(not draft().notes().is_empty(), "%s: the draft has notes (%s)" % [tag, str(draft().notes())])
		tick_ms(5000)
		check(_words().is_empty(), "%s: no word with a part at 0, even after 5 s: %s" % [tag, str(_slot())])
		await lid(&"closing")
		tick_ms(16)
		var want: Array[StringName] = []
		for n: StringName in draft().notes():
			want.append(CounterNotes.WORD_KEYS[n])
		check(not want.is_empty() and _words() == want, "%s: from the lid twist the words show: %s, want %s" % [
			tag, str(_slot()), str(want)])
		await lid(&"on")
		await _remount()


func test_bt_28_a_tap_cycles_the_lines_and_the_words_come_back() -> void:
	if not ready_6d():
		return
	# 1:0.5 at 130%: keep 60 (30 flour, 30 water), 30 flour, 48 water. (30 + 48) / (30 + 30) = 130%.
	if not await _mix(60.0, 30.0, 48.0, "1:0.5 at 130%"):
		return
	tick_ms(1100)
	var both: Array[StringName] = [&"COUNTER_NOTE_SMALL_FEED", &"COUNTER_NOTE_RUNNY"]
	if not check_eq(_words(), both, "two words, ratio first"):
		return
	var plate: CounterPlate = ui.counter.plate
	var shown: bool = bool(flow.get(&"controls_shown"))
	await tree.process_frame
	await tree.process_frame
	check(plate.note_tappable(), "the words are a button")
	check(plate.note_label.size.y >= NOTE_TAP_MIN_PT, "the words' hit area is at least 44 pt tall (%.1f)" %
		plate.note_label.size.y)
	var line1: Array[StringName] = [&"COUNTER_NOTE_SMALL_FEED_TAP"]
	var line2: Array[StringName] = [&"COUNTER_NOTE_RUNNY_TAP"]
	check(plate.tap_note(), "tap 1")
	check_eq(_slot(), line1, "tap 1: the ratio's line")
	check(plate.tap_note(), "tap 2")
	check_eq(_slot(), line2, "tap 2: the hydration's line")
	check(plate.tap_note(), "tap 3")
	check_eq(_slot(), both, "tap 3: the words again")
	check_eq(bool(flow.get(&"controls_shown")), shown, "the taps never show or hide the controls")
	# The words come back after 8 s with no touch.
	plate.tap_note()
	tick_ms(int(CounterNotes.WORDS_BACK_S * 1000.0) - 32)
	check_eq(_slot(), line1, "still the line just under 8 s")
	tick_ms(48)
	check_eq(_slot(), both, "the words after 8 s with no touch")
	# And at the next pour.
	plate.tap_note()
	_bus().emit_signal(&"feed_manual", true)
	op(JarDraft.OP_POUR_WATER, 0.5)
	_bus().emit_signal(&"feed_manual", false)
	tick_ms(1100)
	check_eq(_slot(), both, "after the next pour, the words, not the line")


# ------------------------------------------------------------------ helpers

## Opens the counter on a fresh at_peak phone and, as one manual stretch (feed_manual true .. false), pours out to
## `keep`, adds `flour` white bread and `water`. With `end` false the stretch stays open (a pour in progress).
func _mix(keep: float, flour: float, water: float, tag: String, end: bool = true) -> bool:
	if not await mount_counter():
		return false
	if not check(await open_counter(), "%s: Feed opens the counter" % tag):
		return false
	await lid_off()
	tick_ms(800)
	_bus().emit_signal(&"feed_manual", true)
	var jar: float = draft().total_g()
	if jar > keep:
		op(JarDraft.OP_POUR_OUT, jar - keep)
	if flour > 0.0:
		op(JarDraft.OP_POUR_FLOUR, flour)
	if water > 0.0:
		op(JarDraft.OP_POUR_WATER, water)
	tick_ms(16)
	if end:
		_bus().emit_signal(&"feed_manual", false)
	var d: JarDraft = draft()
	return check(absf(d.kept_g - keep) < 1e-6 and absf(d.flour_total_g() - flour) < 1e-6
		and absf(d.water_g - water) < 1e-6, "%s: the jar holds %.2f / %.2f / %.2f, got %.2f / %.2f / %.2f" % [
		tag, keep, flour, water, d.kept_g, d.flour_total_g(), d.water_g])


func _slot() -> Array[StringName]:
	return (flow.get(&"notes") as CounterNotes).slot(draft())


## The usual-range words (or their _TAP lines) in the slot now.
func _words() -> Array[StringName]:
	var out: Array[StringName] = []
	for k: StringName in _slot():
		if WORD_KEYS.has(k) or String(k).ends_with("_TAP"):
			out.append(k)
	return out


func _bus() -> Node:
	return tree.root.get_node(^"Bus")


func _remount() -> void:
	if flow != null and flow.is_connected(&"ended", _on_ended):
		flow.disconnect(&"ended", _on_ended)
	endings.clear()
	if ui != null:
		ui.get_parent().queue_free()
		ui = null
	if session != null:
		session.queue_free()
		session = null
	await H.settle(tree, 3)
