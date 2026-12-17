class_name Onboarding
extends Control
## The onboarding tour, beats B1 to B8 (ux-design §14.4, game-design §3, narrative §8), played in the order
## B1, B2, B3, B5, B6, B4, B7, B8 over the live jar. Session's demo seam supplies the tour starter
## (begin_demo() before M.'s note, play_demo() for B6, adoption at B4). One coach mark at a time: "do"
## coaches advance when the player does the thing, "read" coaches on a tap anywhere or after 2.5 s + 70 ms
## per character (at most 7 s; with "Keep messages on screen", only on a tap). While a read coach shows on
## the main screen, a full-screen STOP layer takes that tap. Events wait until the tour ends, and the pill
## shows no "new" dots during it. "Skip tour" sits on every coach mark and the B6 page.
## Skip paths: B1 "I know starters" names on the skip path (every option unlocks) and opens the feed sheet
## with no coaches; a mid-tour skip does the same with open_unlocks off (D-062); after the B6 peak it names
## on the tour path; in B7 and B8 it removes the remaining coaches.
## 6C (mechanics §15.8, ux §24.7): B7 is a coached hand feed. After the two read coaches in the feed sheet, a do
## coach rings By hand; in the feed, one do coach per step sits in the jar band above the step panel, ringing
## the action button on the gram and stir steps (nothing on the lid and band steps, and no Hooch coach). Coaches
## never block "Do it for me", Next or ✕; Skip removes them. "Do it for me" in the sheet still feeds, then B8.
## Reads Session outputs only and changes the game only through Session and the sheets it drives.

## The tour ended (finished, skipped or dropped).
signal ended()

## ux §14.4 timings (s).
const NOTE_DELAY_S: float = 1.6
const NOTE_DELAY_REDUCED_S: float = 0.6
const LOOK_MAX_S: float = 10.0
const LOOK_MIN_S: float = 2.0
const SMELL_AFTER_S: float = 1.5
const HUD_FADE_S: float = 0.3
const COACH_GAP: float = 12.0
## B7's second read coach, ringing the amount tiles (D-087, narrative's key).
const B7_AMOUNT_KEY: StringName = &"ONBOARD_FEED_AMOUNT"
## B7's do coach on the By hand button (ux §24.7).
const B7_BY_HAND_KEY: StringName = &"ONBOARD_FEED_BY_HAND"
## B7's per-step do coaches in the hand feed (ux §24.7). Hooch has none: the tour starter has no hooch.
const HAND_COACH: Dictionary[StringName, StringName] = {
	&"open_lid": &"ONBOARD_HAND_OPEN", &"discard": &"ONBOARD_HAND_DISCARD", &"flour": &"ONBOARD_HAND_FLOUR",
	&"water": &"ONBOARD_HAND_WATER", &"stir": &"ONBOARD_HAND_STIR", &"band": &"ONBOARD_HAND_BAND",
	&"close_lid": &"ONBOARD_HAND_CLOSE",
}
## Read coach in the feed sheet's band: they never block Mix, so they time out like read coaches.
const NONE: Array[StringName] = [&"none"]

var ui: UiRoot = null
var session: GameSession = null
## &"", &"b1" ... &"b8", or &"done".
var beat: StringName = &""
## &"tour" or &"skip": how the starter was named.
var path: StringName = &"tour"
var active: bool = false
var coach: CoachMark = null
var spotlight: Spotlight = null
var catcher: Control = null
var badge: PanelContainer = null
## The B6 demo is playing.
var demo_running: bool = false

var _coach_read: bool = false
## Main-screen coaches go in the card slot, or the toast slot while a card is up; with a sheet open, in the
## jar band above it; in a hand feed, in the jar band above the step panel. &"card", &"toast", &"band" or
## &"panel".
var _slot: StringName = &"card"
var _point: Control = null
var _token: int = 0
var _after_read: Callable = Callable()
var _inspect_seen: bool = false
var _peak: bool = false
var _feed_coaches: bool = true
var _demo_frames: Array[TimeLapseKeyframe] = []
var _demo_t: float = 0.0
var _demo_len: float = 0.0
var _demo_state: StringName = &""
var _resume_page: StringName = &""
var _b2_ms: int = 0
## prepare() ran and the note hasn't started its wait yet.
var _prepared: bool = false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	catcher = Control.new()
	catcher.name = "ReadCatcher"
	catcher.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	catcher.mouse_filter = Control.MOUSE_FILTER_STOP
	catcher.visible = false
	catcher.gui_input.connect(func(ev: InputEvent) -> void:
		var mb: InputEventMouseButton = ev as InputEventMouseButton
		if mb != null and mb.button_index == MOUSE_BUTTON_LEFT and not mb.pressed:
			advance_read())
	add_child(catcher)
	spotlight = Spotlight.new()
	spotlight.name = "Spotlight"
	add_child(spotlight)
	badge = PanelContainer.new()
	badge.name = "TimeLapseBadge"
	badge.theme_type_variation = &"ToastPanel"
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.visible = false
	var badge_label := Label.new()
	badge_label.theme_type_variation = &"ToastLabel"
	badge_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	badge_label.text = tr(&"ONBOARD_TIMELAPSE_BADGE")
	badge.add_child(badge_label)
	add_child(badge)
	coach = CoachMark.new()
	coach.name = "Coach"
	add_child(coach)
	coach.skip_pressed.connect(skip_tour)
	coach.tapped.connect(func() -> void:
		if _coach_read:
			advance_read())
	set_process(false)


## Connects to the UI once (UiRoot._ready). UiRoot sets `session` when it binds one.
func setup(root: UiRoot) -> void:
	ui = root
	var flow: FlowSheet = ui.flow_sheet
	flow.note_choice.connect(_on_note_choice)
	flow.tour_page_done.connect(_on_tour_page_done)
	flow.tour_skip.connect(skip_tour)
	ui.smell_finished.connect(_on_smell_finished)
	ui.feed_sequence_finished.connect(_on_feed_finished)
	ui.hand_flow.step_changed.connect(_on_hand_step)
	ui.hand_flow.ended.connect(_on_hand_ended)
	ui.step_panel.resized.connect(func() -> void:
		if _slot == &"panel" and coach.is_shown():
			_place.call_deferred())
	ui.inspect_sheet.result_shown.connect(func(_r: InspectionReadout) -> void:
		if beat == &"b5":
			_inspect_seen = true
			spotlight.point_at(null))
	ui.sheets.sheet_opened.connect(_on_sheet_opened)
	ui.sheets.sheet_closed.connect(_on_sheet_closed)
	ui.hud.layout_changed.connect(func() -> void:
		if _slot == &"toast" and coach.is_shown():
			_place())
	var bus: Node = get_node_or_null(^"/root/Bus")
	if bus != null:
		# B2 advances when the player has handled the jar: the view's interaction_ended (not the UI's own busy
		# report), at least LOOK_MIN_S into the beat, so the camera's first ease doesn't count.
		bus.connect(&"interaction_ended", func() -> void:
			if beat == &"b2" and not _coach_read and not ui.reporting_busy \
					and Time.get_ticks_msec() - _b2_ms >= int(LOOK_MIN_S * 1000.0 * UiMotion.time_scale):
				_b2_done())
		bus.connect(&"time_lapse_finished", func() -> void:
			if demo_running:
				_demo_end())


# ------------------------------------------------------------------ entry points
## B1 on a first run: the tour starter, then M.'s note after 1.6 s (reduce motion: 0.6 s). No HUD, no bar.
## Under a cover (the launch or erase cover, ux §21.11 and §21.2), UiRoot calls prepare() first, so the jar
## drawn under the cover is B1's, and this starts the note's wait when the cover starts to lift.
func start() -> void:
	if not _prepared:
		prepare()
	await play_note()


## B1's setup without the note: the tour starter, no HUD or bar. It clears any earlier tour state, because
## Erase all data can run mid-tour (after B4).
func prepare() -> void:
	_token += 1
	_prepared = true
	active = true
	beat = &"b1"
	path = &"tour"
	demo_running = false
	_resume_page = &""
	_feed_coaches = true
	_peak = false
	_inspect_seen = false
	set_process(false)
	_hide_coach()
	badge.visible = false
	session.begin_demo()
	ui.flow_sheet.tour_mode = true
	ui.feed_sheet.tour = false
	ui.inspect_sheet.tour_only = &""
	ui.hud.visible = false
	ui.hud.set_tour_allowed(NONE)


## M.'s note page, 1.6 s from now (reduce motion: 0.6 s), unless the tour moved on meanwhile.
func play_note() -> void:
	_prepared = false
	var token: int = _token
	await _wait(NOTE_DELAY_REDUCED_S if UiMotion.reduce else NOTE_DELAY_S)
	if token != _token or beat != &"b1":
		return
	ui.flow_sheet.start_new_game()


## A relaunch after B4 and before the first feed (ux §14.4 "Interruptions"): back to B7 with its coach while
## the starter is still at its peak; otherwise the tour is over.
func resume_if_needed() -> bool:
	var h: PlayerHistory = session.get_history()
	if h.onboarding_path != &"tour" or h.real_feeds > 0 or session.get_snapshot().state != &"at_peak":
		return false
	active = true
	path = &"tour"
	_b7(true)
	return true


## True when the tour lets this bar action through. A dimmed one shakes the coach instead.
func allows(action_id: StringName) -> bool:
	if not active or ui.hud.is_tour_allowed(action_id):
		return true
	coach.shake()
	return false


func on_action(action_id: StringName) -> void:
	if beat == &"b3" and action_id == &"smell":
		_hide_coach()
	elif beat == &"b8" and _coach_read:
		advance_read()


# ------------------------------------------------------------------ beats
func _on_note_choice(tour: bool) -> void:
	ui.flow_sheet.close()
	if tour:
		_b2()
	else:
		path = &"skip"
		_naming(&"skip", true)


func _b2() -> void:
	beat = &"b2"
	_b2_ms = Time.get_ticks_msec()
	ui.hud.visible = true
	ui.hud.modulate.a = 0.0
	var tw: Tween = create_tween()
	tw.tween_property(ui.hud, "modulate:a", 1.0, HUD_FADE_S * UiMotion.time_scale)
	ui.hud.set_tour_allowed(NONE)
	_do(&"ONBOARD_LOOK_COACH", null)
	var token: int = _token
	await _wait(LOOK_MAX_S)
	if token == _token and beat == &"b2" and not _coach_read:
		_b2_done()


func _b2_done() -> void:
	_read(&"ONBOARD_LOOK_DONE", null, _b3)


func _b3() -> void:
	beat = &"b3"
	ui.hud.set_tour_allowed([&"smell"])
	_do(&"ONBOARD_SMELL_COACH", ui.hud.bar_button(&"smell"))


func _on_smell_finished(_card: SmellCardText) -> void:
	if beat != &"b3":
		return
	var token: int = _token
	await _wait(SMELL_AFTER_S)
	if token != _token or beat != &"b3":
		return
	_read(&"ONBOARD_SMELL_AFTER", null, func() -> void:
		ui.card.dismiss(true)
		_b5())


func _b5() -> void:
	beat = &"b5"
	_inspect_seen = false
	ui.hud.set_tour_allowed([&"inspect"])
	ui.inspect_sheet.tour_only = InspectSheet.KINDS[0]
	_do(&"ONBOARD_INSPECT_COACH", ui.hud.bar_button(&"inspect"))


func _on_sheet_opened(sheet_id: StringName) -> void:
	if beat == &"b5" and sheet_id == &"inspect":
		_slot = &"band"
		_place.call_deferred()
		spotlight.point_at(ui.inspect_sheet.chips[InspectSheet.KINDS[0]])
	elif beat == &"b7" and sheet_id == &"feed" and _feed_coaches:
		_feed_reads()


func _on_sheet_closed(sheet_id: StringName) -> void:
	if beat == &"b5" and sheet_id == &"inspect" and _inspect_seen:
		ui.inspect_sheet.tour_only = &""
		_b6()
	elif sheet_id == &"settings" and _resume_page != &"":
		var p: StringName = _resume_page
		_resume_page = &""
		ui.flow_sheet.reshow(p)


func _b6() -> void:
	beat = &"b6"
	_peak = false
	_hide_coach()
	ui.hud.set_tour_allowed(NONE)
	ui.flow_sheet.show_tour_page(&"timelapse")


func _on_tour_page_done(page_id: StringName) -> void:
	if page_id == &"timelapse":
		_play_demo()
	elif page_id == &"handoff":
		_read(&"ONBOARD_HANDOFF_FRIDGE", ui.hud.bar_button(&"environment"), func() -> void:
			ui.hud.set_tour_allowed([])
			_read(&"ONBOARD_HANDOFF_JOURNAL", ui.hud.bar_button(&"journal"), finish))


## B6: the demo plays to the peak. T2 plays the frames; the HUD shows each frame's status with a status tick.
func _play_demo() -> void:
	var res: CatchUpResult = session.play_demo()
	demo_running = true
	_demo_frames = []
	_demo_len = 0.0
	if res != null:
		_demo_frames = res.keyframes
		_demo_len = res.time_lapse_duration_s()
	_demo_t = 0.0
	_demo_state = &""
	badge.visible = true
	_place_badge()
	ui.skip_pill.visible = true
	set_process(true)


func _process(delta: float) -> void:
	if not demo_running:
		set_process(false)
		return
	_demo_t += delta / maxf(UiMotion.time_scale, 0.001)
	_show_demo_frame()
	if _demo_t >= _demo_len:
		_demo_end()


func _show_demo_frame() -> void:
	if _demo_frames.size() < 2:
		return
	var a: float = float(_demo_frames[0].at_unix)
	var b: float = float(_demo_frames[-1].at_unix)
	var u: float = lerpf(a, b, clampf(_demo_t / maxf(_demo_len, 0.001), 0.0, 1.0))
	var frame: TimeLapseKeyframe = _demo_frames[0]
	for f: TimeLapseKeyframe in _demo_frames:
		if float(f.at_unix) <= u:
			frame = f
	if frame.state != _demo_state:
		_demo_state = frame.state
		ui.hud.status_pill.set_status(frame.state, frame.dormant_cause)
		ui.hud.set_hint_override("")
		UiFeedback.send(self, &"status")


## The skip pill during the demo: T2 crossfades to the peak frame.
func skip_demo() -> void:
	if not demo_running:
		return
	var bus: Node = get_node_or_null(^"/root/Bus")
	if bus != null:
		bus.emit_signal(&"time_lapse_skip_requested")
	_demo_end()


func _demo_end() -> void:
	if not demo_running:
		return
	demo_running = false
	set_process(false)
	badge.visible = false
	ui.skip_pill.visible = false
	_peak = true
	ui.apply_snapshot(session.get_snapshot())
	var bus: Node = get_node_or_null(^"/root/Bus")
	if bus != null:
		bus.emit_signal(&"camera_focus_requested", &"height")
	_read(&"ONBOARD_TIMELAPSE_PEAK", null, func() -> void:
		if bus != null:
			bus.emit_signal(&"camera_focus_released")
		_naming(&"tour", false))


## B4 (or the skip paths): naming on `adopt_path`. Adoption ends the demo.
func _naming(adopt_path: StringName, open_unlocks: bool) -> void:
	beat = &"b4"
	_hide_coach()
	ui.hud.set_tour_allowed(NONE)
	var flow: FlowSheet = ui.flow_sheet
	flow.adopt_path = adopt_path
	flow.adopt_open_unlocks = open_unlocks
	flow.restart = false
	flow._presses = 0
	flow.reshow(&"naming")


## After adoption: B7. The tour path keeps its coaches; a skip opens the feed sheet with none.
## True when on_adopted() will open the feed sheet at once (B7 with no coaches: the skip paths).
func adopt_opens_feed() -> bool:
	return active and not (path == &"tour" and _peak)


func on_adopted() -> void:
	if not active:
		return
	ui.flow_sheet.tour_mode = false
	_b7(path == &"tour" and _peak)


func _b7(coaches: bool) -> void:
	beat = &"b7"
	_feed_coaches = coaches
	ui.feed_sheet.tour = true
	if coaches:
		ui.hud.set_tour_allowed([&"feed"])
		_do(&"ONBOARD_FEED_COACH", ui.hud.bar_button(&"feed"))
	else:
		ui.hud.set_tour_allowed([])
		_hide_coach()
		ui.open_sheet(&"feed")


## B7 in the sheet: two read coaches in the jar band, the discard read ringing the amount line, then the
## amount read ringing the tiles (D-087, ux 6A), then the do coach ringing By hand (ux §24.7). None of them
## blocks a finish (no catcher).
func _feed_reads() -> void:
	_slot = &"band"
	_read(&"ONBOARD_FEED_DISCARD", ui.feed_sheet.amount_label, func() -> void:
		if beat == &"b7" and ui.feed_sheet.is_open():
			_read(B7_AMOUNT_KEY, ui.feed_sheet.amount_row(), func() -> void:
				if beat == &"b7" and ui.feed_sheet.is_open() and _feed_coaches:
					_do_in(B7_BY_HAND_KEY, ui.feed_sheet.by_hand_button, &"band")),
		false)


## B7's hand feed: one do coach per step above the step panel (ux §24.7). The coach for a step stays until the
## step changes; "Do it for me" and Next work under it.
func _on_hand_step(step: StringName) -> void:
	if beat != &"b7" or not _feed_coaches or not active:
		return
	var key: StringName = HAND_COACH.get(step, &"")
	if key == &"":
		_token += 1
		_hide_coach()
		return
	var target: Control = ui.step_panel.action_button if HandFeedFlow.ACTION_STEPS.has(step) else null
	_do_in(key, target, &"panel", ui.hand_flow.prompt_args())


## The hand feed ended: its coach goes. Applied goes on through feed_sequence_finished (ONBOARD_FEED_DONE,
## then B8). Any other ending (✕, a refusal, mold or an expired draft) leaves B7 open: the sheet keeps the tour
## amount, and with coaches on, the Feed coach comes back so the tour can go on (ux §24.7).
func _on_hand_ended(ending: StringName, _result: ActionResult, _preview: FeedPreview) -> void:
	if beat != &"b7" or not active:
		return
	_token += 1
	_hide_coach()
	if ending == FeedDraft.ENDING_APPLIED:
		return
	ui.feed_sheet.tour = true
	if _feed_coaches and session != null and session.get_snapshot().can_feed:
		ui.hud.set_tour_allowed([&"feed"])
		_do(&"ONBOARD_FEED_COACH", ui.hud.bar_button(&"feed"))


func _on_feed_finished() -> void:
	if beat != &"b7":
		return
	if not _feed_coaches:
		ui.toast.show_key(&"ONBOARD_SKIP_DONE")
		finish()
		return
	_slot = &"card"
	_read(&"ONBOARD_FEED_DONE", null, _b8)


func _b8() -> void:
	beat = &"b8"
	ui.card.dismiss(true)
	ui.flow_sheet.handoff_window = session.get_forecast_window_key()
	ui.flow_sheet.tour_mode = true
	ui.flow_sheet.show_tour_page(&"handoff")


## The tour ends: coaches go, the bar is fully active, events are released and "new" dots begin.
func finish() -> void:
	_token += 1
	active = false
	beat = &"done"
	demo_running = false
	set_process(false)
	_hide_coach()
	badge.visible = false
	ui.hud.set_tour_allowed([])
	ui.hud.visible = true
	ui.hud.modulate.a = 1.0
	ui.flow_sheet.tour_mode = false
	ui.feed_sheet.tour = false
	ui.inspect_sheet.tour_only = &""
	ui.apply_snapshot(session.get_snapshot())
	ended.emit()


## "Skip tour" (ux §14.4 "Skip paths").
func skip_tour() -> void:
	match beat:
		&"b2", &"b3", &"b5", &"b6":
			if _peak:
				_naming(&"tour", false)
				return
			ui.card.dismiss(true)
			ui.sheets.close_current()
			ui.inspect_sheet.tour_only = &""
			ui.hud.visible = true
			ui.hud.modulate.a = 1.0
			path = &"skip"
			_naming(&"skip", false)
		&"b7", &"b8":
			_token += 1
			_hide_coach()
			if beat == &"b8":
				finish()
			else:
				_feed_coaches = false
				ui.hud.set_tour_allowed([])


## The gear on a tour page: Settings replaces the page, which comes back when Settings closes.
func open_settings_from_page() -> void:
	_resume_page = ui.flow_sheet.page
	ui.flow_sheet.close()
	ui.open_sheet(&"settings")


# ------------------------------------------------------------------ coach marks
func _do(key: StringName, target: Control) -> void:
	_do_in(key, target, &"card")


## A do coach in a given slot, with its text's placeholders (the hand feed's grams).
func _do_in(key: StringName, target: Control, slot: StringName, args: Dictionary = {}) -> void:
	_token += 1
	_coach_read = false
	_after_read = Callable()
	catcher.visible = false
	_slot = slot
	_show_coach(key, target, args)


## A read coach: advances on a tap anywhere (the catcher on the main screen, the mark itself in a sheet's
## band) or after its read time.
func _read(key: StringName, target: Control, then: Callable, block: bool = true) -> void:
	_token += 1
	var token: int = _token
	_coach_read = true
	_after_read = then
	if not ui.sheets.has_open_sheet():
		_slot = &"toast" if ui.card.is_shown() else &"card"
	catcher.visible = block and not ui.sheets.has_open_sheet()
	_show_coach(key, target)
	if Toast.keep_messages:
		return
	await _wait(UiMotion.toast_duration(tr(key)))
	if token == _token and _coach_read:
		advance_read()


func advance_read() -> void:
	if not _coach_read:
		return
	_coach_read = false
	catcher.visible = false
	var next: Callable = _after_read
	_after_read = Callable()
	_hide_coach()
	if next.is_valid():
		next.call()


func _show_coach(key: StringName, target: Control, args: Dictionary = {}) -> void:
	_point = target
	spotlight.point_at(target)
	coach.present(tr(key).format(args) if not args.is_empty() else tr(key), beat != &"b1" and beat != &"b4")
	_place.call_deferred()


func _hide_coach() -> void:
	coach.dismiss()
	spotlight.point_at(null)
	catcher.visible = false


## Never over the starter: the card slot above the bar, the toast slot under the HUD while a card is up, or
## the jar band just above an open sheet (no pointer).
func _place() -> void:
	if ui == null:
		return
	var w: float = minf(CoachMark.MAX_W, size.x - 32.0)
	coach.custom_minimum_size = Vector2(w, 0.0)
	coach.size = Vector2(w, 0.0)
	coach.reset_size()
	var h: float = coach.get_combined_minimum_size().y
	var x: float = (size.x - w) * 0.5
	var y: float
	coach.pointer_dir = 0
	match _slot:
		&"band":
			var s: Sheet = ui.sheets.sheet(ui.sheets.current_id())
			var bottom: float = s.open_top() if s != null else ui.hud.bar_top()
			y = bottom - COACH_GAP - h
		&"panel":
			y = ui.step_panel_top() - COACH_GAP - h
		&"toast":
			# ux §21.6: under the plate, it follows the plate's live edge while the plate's height eases.
			y = ui.hud.plate_live_bottom() + COACH_GAP
		_:
			y = ui.hud.bar_top() - COACH_GAP - CoachMark.POINTER - h
			if _point != null and ui.hud.action_bar.is_ancestor_of(_point):
				coach.pointer_dir = 1
				coach.pointer_x = _point.get_global_rect().get_center().x - get_global_rect().position.x - x
	coach.position = Vector2(x, y)
	coach.queue_redraw()


func _place_badge() -> void:
	badge.reset_size()
	var bs: Vector2 = badge.get_combined_minimum_size()
	badge.position = Vector2((size.x - bs.x) * 0.5, ui.hud.plate_bottom() + COACH_GAP)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds * UiMotion.time_scale).timeout
