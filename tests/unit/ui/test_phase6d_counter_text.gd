extends TestCase
## Phase 6D's pure UI pieces (ux §25.6, §25.7): the live plate's number formats (CounterText), the note slot's
## priority and timing (CounterNotes) and the button hold's rates (HandHold), on a scripted clock. Owner: T3.

var _ms: int = 0


func before_each() -> void:
	I18nLoader.load_all()
	UiMotion.time_scale = 1.0
	_ms = 1000


func _clock() -> int:
	return _ms


# ------------------------------------------------------------------ CounterText (ux §25.7)
func test_ratio_parts_round_to_what_a_person_reads() -> void:
	check_eq(CounterText.part(0.0), "0", "nothing")
	check_eq(CounterText.part(0.04), CounterText.TINY, "a trace")
	check_eq(CounterText.part(0.5), "0.5", "a half")
	check_eq(CounterText.part(2.0), "2", "whole under 10 shows no decimal")
	check_eq(CounterText.part(2.46), "2.5", "one decimal under 10")
	check_eq(CounterText.part(12.4), "12", "whole from 10 up")
	check_eq(CounterText.ratio(PackedFloat64Array([1.0, 2.0, 2.0])), "1 : 2 : 2", "the usual ratio")
	check_eq(CounterText.ratio(PackedFloat64Array([1.0])), "", "a short array draws nothing")


func test_percent_is_whole_and_capped() -> void:
	check_eq(CounterText.pct(99.5), 100, "half away from zero")
	check_eq(CounterText.pct(-3.0), 0, "never below 0")
	check_eq(CounterText.pct(1.0e9), CounterText.PCT_MAX, "capped")


func test_the_flour_name_key() -> void:
	check_eq(CounterText.flour_key(&"whole_wheat"), &"FLOUR_WHOLE_WHEAT", "the flour's name key")


# ------------------------------------------------------------------ HandHold (ux §25.6)
func test_a_tap_moves_1_g_and_flour_tap_moves_nothing() -> void:
	var h := HandHold.new()
	h.now_ms = _clock
	h.press(JarDraft.OP_POUR_WATER)
	_ms += 100
	check_eq(h.pull(), 0.0, "nothing in the dead zone")
	check_eq(h.release(), HandHold.TAP_G, "a tap is 1 g")
	check(h.was_tap, "and counts as a tap")
	h.press(JarDraft.OP_POUR_FLOUR)
	_ms += 100
	check_eq(h.release(), 0.0, "a Flour tap pours nothing (it opens the tray)")
	h.press(JarDraft.OP_STIR)
	_ms += 100
	check_eq(h.release(), 1.0, "a Stir tap is one circle")


func test_a_hold_ramps_after_a_second_and_waits_for_the_lead() -> void:
	var h := HandHold.new()
	h.now_ms = _clock
	h.press(JarDraft.OP_POUR_OUT)
	_ms += HandHold.TAP_MAX_MS
	check(h.is_holding(), "past the tap time it's a hold")
	h.lead_set = true
	h.lead_ms = 300
	_ms += 300
	check_eq(h.pull(), 0.0, "nothing while the prop comes")
	_ms += 1000
	check_close(h.pull(), HandHold.RATE_START_G_S, 0.0, 0.01, "10 g in the first second")
	_ms += 1000
	check_close(h.pull(), HandHold.RATE_FAST_G_S, 0.0, 0.01, "then 30 g/s")
	check_eq(h.release(), 0.0, "a hold's release adds nothing")
	check(not h.was_tap, "and isn't a tap")
	h.press(JarDraft.OP_STIR)
	_ms += HandHold.TAP_MAX_MS + int(HandHold.STIR_CIRCLE_S * 1000.0)
	check_close(h.pull(), 1.0, 0.0, 0.01, "Stir turns one circle per 0.75 s")


func test_a_hold_eases_linearly_in_grams_over_the_last_grams() -> void:
	# ux §25.11: "The rate eases to 3 g/s over the last 10 g (5 g for the scrape)", linear in grams (QA-P6-50).
	var secs: float = 0.1
	var fast: float = HandHold.RATE_FAST_G_S * secs
	check_close(HandHold.eased(fast, secs, 50.0, HandHold.LIMIT_EASE_G), fast, 0.0, 1e-6, "far from a limit: 30 g/s")
	check_close(HandHold.eased(fast, secs, 10.0, HandHold.LIMIT_EASE_G), fast, 0.0, 1e-6, "full rate at 10 g left")
	check_close(HandHold.eased(fast, secs, 5.0, HandHold.LIMIT_EASE_G), 16.5 * secs, 0.0, 1e-6, "half way at 5 g left")
	check_close(HandHold.eased(fast, secs, 0.001, HandHold.LIMIT_EASE_G), 3.0 * secs, 0.0, 0.001, "about 3 g/s at the end")
	check_close(HandHold.eased(fast, secs, 2.5, HandHold.SCRAPE_EASE_G), 16.5 * secs, 0.0, 1e-6, "the scrape eases over 5 g")
	check_close(HandHold.eased(fast, secs, 0.0, HandHold.LIMIT_EASE_G), fast, 0.0, 1e-6,
		"at the limit the amount is left for the draft to clamp, so it names the limit")
	check_close(HandHold.eased(0.2, secs, 1.0, HandHold.LIMIT_EASE_G), 0.2, 0.0, 1e-6,
		"a hold under 3 g/s never speeds up near a limit")
	var h := HandHold.new()
	h.now_ms = _clock
	h.press(JarDraft.OP_POUR_WATER)
	_ms += HandHold.TAP_MAX_MS + HandHold.HOLD_FAST_MS
	h.pull()
	_ms += 100
	check_close(h.pull(5.0, HandHold.LIMIT_EASE_G), 1.65, 0.0, 0.001, "a pull at 5 g left moves 16.5 g/s")
	check_close(h.moved, 10.0 + 1.65, 0.0, 0.001, "and counts what it moved")


# ------------------------------------------------------------------ CounterNotes (ux §25.7)
func test_the_last_time_note_shows_at_open_until_something_moves() -> void:
	var n := CounterNotes.new()
	n.now_ms = _clock
	n.open(false, {"ratio": "1 : 2 : 2"})
	var d := JarDraft.new()
	check(n.slot(d).has(CounterNotes.LAST_TIME_KEY), "last time's recipe at open")
	n.open(false, {})
	check(not n.slot(d).has(CounterNotes.LAST_TIME_KEY), "not before the first feed ever")


func test_a_limit_note_wins_for_3_s() -> void:
	var n := CounterNotes.new()
	n.now_ms = _clock
	n.open(true, {})
	var d := JarDraft.new()
	n.limit(JarDraft.LIMIT_FULL)
	check_eq(n.slot(d), [CounterNotes.LIMIT_KEYS[JarDraft.LIMIT_FULL]] as Array[StringName], "the limit first")
	check_eq(n.kind, CounterNotes.KIND_LIMIT, "its kind")
	_ms += int(CounterNotes.LIMIT_S * 1000.0) + 10
	n.slot(d)
	check_ne(n.kind, CounterNotes.KIND_LIMIT, "gone after 3 s")
