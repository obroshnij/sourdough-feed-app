extends CounterCase
## QA, 6D (test-plan AC-42.4, BT-27; mechanics §16.5; ux §25.8, §25.11): only the two physical limits, through
## T3's hold buttons (HandFeedFlow.press() and tick() on the fake clock, as the bar's button_down calls it) and
## through what T2's gestures send (Bus.feed_op deltas between feed_manual(true) and (false)), on T1's Session.
##
## - Adding stops with the total at exactly 200 g, a pour-out with it at exactly 5 g, on jars of 3 to 230 g. A jar
##   at or over 200 g takes no flour or water but still a pour-out; a jar at or under 5 g pours nothing.
## - Each stop of a press sends feed_bound once, and shows COUNTER_NOTE_FULL or _SCRAPE for 3 s. No toast, and
##   the bar's buttons stay enabled.
## - Nothing else stops at any ratio or hydration (1:0.1 to 1:50, 0 to 1,000% water), and no note blocks the lid:
##   every such jar commits on the player's lid.
## - The rate eases over the last grams (ux §25.11: to 3 g/s over the last 10 g, 5 g at the scrape).
## The gestures' own easing and feed_bound are the view's (T2's unit tests and int/hand_feed_input).

const JARS: Array[float] = [3.0, 5.0, 5.5, 50.0, 150.0, 195.0, 199.5, 200.0, 230.0]
const STEP_MS: int = 16
const HOLD_MAX_MS: int = 30_000
const EXACT: float = 1e-9


func test_bt_27_held_buttons_stop_at_200_g_and_at_5_g_on_every_jar() -> void:
	if not ready_6d():
		return
	for jar: float in JARS:
		if not await mount_counter(FIXTURE, false, DEVICE, {}, jar):
			return
		var tag: String = "%.1f g" % jar
		if not check_close(session.get_starter().mass_g, jar, 0.0, EXACT, "%s: the jar boots at its grams" % tag):
			await _remount()
			continue
		check(await open_counter(), "%s: Feed opens the counter" % tag)
		await lid_off()
		tick_ms(800)
		# Water held until it stops.
		var w: Dictionary = await _hold(&"water")
		var d: JarDraft = draft()
		if jar < SimConstants.JAR_CAPACITY_G:
			check_close(d.total_g(), SimConstants.JAR_CAPACITY_G, 0.0, EXACT, "%s: water stops at exactly 200 g" % tag)
		else:
			check_eq(float(w["moved"]), 0.0, "%s: a jar at or over 200 g takes no water" % tag)
		_check_stop(w, &"COUNTER_NOTE_FULL", tag + " water")
		# Flour held on the full jar: nothing more, and its own feed_bound.
		var f: Dictionary = await _hold(&"flour")
		check_eq(float(f["moved"]), 0.0, "%s: a full jar takes no flour" % tag)
		_check_stop(f, &"COUNTER_NOTE_FULL", tag + " flour")
		# Pour-out held until it stops.
		var o: Dictionary = await _hold(&"pour_out")
		d = draft()
		# After the water the jar holds max(jar, 200) g, so every jar pours down to the scrape.
		check_close(d.total_g(), SimConstants.SCRAPE_G, 0.0, EXACT, "%s: the pour-out stops at exactly 5 g" % tag)
		_check_stop(o, &"COUNTER_NOTE_SCRAPE", tag + " pour-out")
		# The notes go after 3 s; the lid still commits.
		tick_ms(int(CounterNotes.LIMIT_S * 1000.0) + 100)
		var after: Array[StringName] = (flow.get(&"notes") as CounterNotes).slot(draft())
		check(not after.has(&"COUNTER_NOTE_SCRAPE"), "%s: the note goes after 3 s (%s)" % [tag, str(after)])
		var ended: Array[Dictionary] = await lid_on()
		check(ended.size() == 1 and ended[0]["ending"] == JarDraft.ENDING_APPLIED,
			"%s: the player's lid commits after both stops: %s" % [tag, str(ended)])
		await _remount()


func test_bt_27_a_jar_at_or_under_5_g_pours_nothing() -> void:
	if not ready_6d():
		return
	for jar: float in [3.0, 5.0]:
		if not await mount_counter(FIXTURE, false, DEVICE, {}, jar):
			return
		var tag: String = "%.0f g" % jar
		check(await open_counter(), "%s: Feed opens the counter" % tag)
		await lid_off()
		tick_ms(800)
		var o: Dictionary = await _hold(&"pour_out")
		check_eq(float(o["moved"]), 0.0, "%s: the pour-out moves nothing" % tag)
		check_close(draft().total_g(), jar, 0.0, EXACT, "%s: the jar keeps its grams" % tag)
		_check_stop(o, &"COUNTER_NOTE_SCRAPE", tag)
		await _remount()


## AC-42.4 / ux §25.11: "The rate eases to 3 g/s over the last 10 g (5 g for the scrape)". Linear in grams, so the
## last gram before 200 g takes about 0.24 s and the last before 5 g about 0.19 s; at the hold's 30 g/s with no
## easing they take 0.03 s.
func test_bt_27_a_held_button_eases_over_the_last_grams() -> void:
	if not ready_6d() or not await mount_counter():
		return
	check(await open_counter(), "Feed opens the counter")
	await lid_off()
	tick_ms(800)
	var w: Dictionary = await _hold(&"water")
	var last_ms: int = _ms_for_last_gram(w["trace"] as Array, SimConstants.JAR_CAPACITY_G, true)
	check(last_ms >= 200, "the last gram before 200 g takes at least 200 ms (eased to 3 g/s), took %d ms" % last_ms)
	var o: Dictionary = await _hold(&"pour_out")
	var last_out: int = _ms_for_last_gram(o["trace"] as Array, SimConstants.SCRAPE_G, false)
	check(last_out >= 150, "the last gram before 5 g takes at least 150 ms (eased), took %d ms" % last_out)


func test_bt_27_nothing_else_stops_at_any_ratio_or_hydration() -> void:
	if not ready_6d():
		return
	# [jar, pour-out to, flours, water]: each lands in full, sets no limit and commits on the lid.
	var cases: Array[Array] = [
		[150.0, 5.0, 0.5, 0.0, "1:0.1, flour only"],
		[150.0, 5.0, 1.0, 10.0, "1:0.2 at 1,000% water"],
		[150.0, 5.0, 0.0, 50.0, "water only"],
		[3.0, 3.0, 150.0, 47.0, "1:50 on a 3 g jar"],
		[150.0, 100.0, 50.0, 0.0, "1:0.5, no water"],
		[150.0, 10.0, 120.0, 70.0, "1:12 at 58%"],
	]
	for c: Array in cases:
		var tag: String = c[4]
		if not await mount_counter(FIXTURE, false, DEVICE, {}, float(c[0])):
			return
		check(await open_counter(), "%s: Feed opens the counter" % tag)
		await lid_off()
		tree.root.get_node(^"Bus").emit_signal(&"feed_manual", true)
		var out: float = float(c[0]) - float(c[1])
		if out > 0.0:
			op(JarDraft.OP_POUR_OUT, out)
		if float(c[2]) > 0.0:
			op(JarDraft.OP_POUR_FLOUR, float(c[2]))
		if float(c[3]) > 0.0:
			op(JarDraft.OP_POUR_WATER, float(c[3]))
		op(JarDraft.OP_STIR_TO, 1.0)
		tree.root.get_node(^"Bus").emit_signal(&"feed_manual", false)
		var d: JarDraft = draft()
		check_eq(d.last_limit, &"", "%s: no limit" % tag)
		check_close(d.flour_total_g(), float(c[2]), 0.0, EXACT, "%s: all the flour went in" % tag)
		check_close(d.water_g, float(c[3]), 0.0, EXACT, "%s: all the water went in" % tag)
		tick_ms(2000)
		var ended: Array[Dictionary] = await lid_on()
		check(ended.size() == 1 and ended[0]["ending"] == JarDraft.ENDING_APPLIED,
			"%s: no note blocks the lid, it applies: %s" % [tag, str(ended)])
		await _remount()


# ------------------------------------------------------------------ helpers

## Holds a bar button the way the bar does it (press on button_down, release on button_up), ticking the fake
## clock until the press stops or HOLD_MAX_MS pass. Returns {moved, stopped, bounds (feed_bound count), toast,
## dimmed (any bar button), trace: [[ms, total], ...]}.
func _hold(button: StringName) -> Dictionary:
	bus_heard.clear()
	var hold: HandHold = flow.get(&"hold") as HandHold
	var before: float = draft().total_g()
	flow.call(&"press", button)
	var trace: Array = [[0, before]]
	var t: int = 0
	while t < HOLD_MAX_MS and hold.held and not hold.stopped:
		tick_ms(STEP_MS, STEP_MS)
		t += STEP_MS
		trace.append([t, draft().total_g()])
	await tree.process_frame
	var dimmed: bool = false
	for b: CounterBarButton in ui.counter.bar.buttons():
		dimmed = dimmed or b.dimmed
	var notes_keys: Array[StringName] = (flow.get(&"notes") as CounterNotes).slot(draft())
	var out: Dictionary = {"moved": absf(draft().total_g() - before), "stopped": hold.stopped,
		"bounds": heard(&"feedback").count(&"feed_bound"), "toast": toast_text(), "dimmed": dimmed,
		"note": notes_keys.duplicate(), "trace": trace, "ms": t}
	flow.call(&"release", button)
	tick_ms(STEP_MS, STEP_MS)
	return out


func _check_stop(h: Dictionary, note: StringName, tag: String) -> void:
	check(bool(h["stopped"]), "%s: the press stops (%d ms)" % [tag, int(h["ms"])])
	check_eq(int(h["bounds"]), 1, "%s: feed_bound once" % tag)
	check(note in (h["note"] as Array), "%s: the plate shows %s, got %s" % [tag, note, str(h["note"])])
	check_eq(String(h["toast"]), "", "%s: no toast" % tag)
	check(not bool(h["dimmed"]), "%s: the bar's buttons stay enabled" % tag)


## The ms between the total last being a gram short of `limit` and reaching it.
static func _ms_for_last_gram(trace: Array, limit: float, up: bool) -> int:
	var reach: int = -1
	var from: int = -1
	for row: Array in trace:
		var g: float = float(row[1])
		var left: float = (limit - g) if up else (g - limit)
		if left >= 1.0:
			from = int(row[0])
		if left <= EXACT and reach < 0:
			reach = int(row[0])
	if reach < 0 or from < 0:
		return -1
	return reach - from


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
