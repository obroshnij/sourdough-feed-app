class_name UiRoot
extends Control
## The UI layer (architecture.md §3.2 and §9.1). Owns the one Theme, the safe areas, text size, reduce
## motion and the night palette, and wires the HUD, overlays and sheets to the Session and the Bus.
## It reads Session outputs only and changes the game only through Session.apply() (CLAUDE.md rule 2).
## Moments it runs itself: the smell moment (ux §9) and the feed's settle (ux §25.9). The one card above the
## bar (`card`) carries the explainer, smell, feed result, nudge, away summary and discard cards.
## Tests drive it without a Session: apply_snapshot(), set_insets_override(), set_text_scale(),
## set_night_blend(); with one, bind_session().
## 6B, hold the jar (ux §23, architecture §15.6 and §15.8): the view owns the jar and the lid and reports their
## states on the Bus. This layer swaps the hold bar in, sends the hold region, says when holding is allowed,
## shows the "Put lid on" pill, keeps events waiting while the jar is held, holds the mold sheet until the lid
## is on, and runs the two hold coach marks (HoldCoach).
## 6D, free feeding (ux §25, architecture §17, D-115): Feed opens the counter at once (no sheet). HandFeedFlow owns
## the one JarDraft and the commit. While it runs, the counter's live plate replaces the HUD plate, its controls
## replace the action bar, the free region is sent once at the entry, and events, holding and the lid pill wait.
## An applied feed settles 0.6 s after the commit, then the result card shows; an adjust shows its journal line.

signal smell_finished(card: SmellCardText)
signal feed_sequence_finished()
## 6B: the view's Bus.jar_hold_changed, after this layer has applied it (the hold coach listens).
signal hold_changed(state: StringName)

## Feed opens the counter, not a sheet (ux §25.2).
const SHEET_FOR_ACTION: Dictionary[StringName, StringName] = {
	&"inspect": &"inspect", &"environment": &"environment", &"journal": &"journal",
}
const CARD_GAP: float = 12.0
const TOAST_GAP: float = 8.0
## The night palette follows the shared night factor; checked once a minute.
const CLOCK_CHECK_S: float = 60.0
## ux §9: the smell moment is 1.2 s (600 ms with reduce motion); the HUD dims to 60% during it.
const SMELL_S: float = 1.2
const SMELL_REDUCED_S: float = 0.6
const SMELL_HUD_DIM: float = 0.6
## Result cards auto-hide after 8 s unless "keep messages on screen" is on (ux §9).
const CARD_HOLD_S: float = 8.0
## Phase 8 (ux §26.9): the spill event, and the actions that wipe the smear and write its journal line.
const SPILL_EVENT: StringName = &"rose_over_top"
const SPILL_WIPING_ACTIONS: Array[StringName] = [&"feed", &"discard_starter"]

@onready var hud: Hud = $Hud
@onready var card_slot: Control = $Overlays/CardSlot
@onready var card: Card = $Overlays/CardSlot/Explainer
@onready var explainer: Card = $Overlays/CardSlot/Explainer
@onready var toast_slot: Control = $Overlays/ToastSlot
@onready var toast: Toast = $Overlays/ToastSlot/Toast
@onready var skip_pill: SdButton = $Overlays/SkipPill
@onready var sheets: SheetHost = $Sheets
@onready var settings_sheet: SettingsSheet = $Sheets/Settings
@onready var inspect_sheet: InspectSheet = $Sheets/Inspect
@onready var place_sheet: PlaceSheet = $Sheets/Environment
@onready var journal_sheet: JournalSheet = $Sheets/Journal
@onready var flow_sheet: FlowSheet = $Sheets/Flow
@onready var share_sheet: ShareSheet = $Sheets/Share

var session: GameSession = null
var settings: SettingsStore = SettingsStore.new("")
var palette: UiPalette = UiPalette.new()
var text_scale: float = 1.0
var smell_running: bool = false
var feed_running: bool = false
## The return flow (time-lapse, then the away card) holds events until it's done (ux §12).
var return_running: bool = false
## ux §22.1: from the commit to the feed's settle beat the HUD keeps showing the reading from before the feed
## (the sim applied it at the commit, before the jar shows it). The latest snapshot waits here, then lands at the
## settle.
var hud_held: bool = false
var _held_snapshot: StarterSnapshot = null
var presenter: EventPresenter = null
## The onboarding tour (ux §14.4). Drawn above the sheets, so its coach marks can sit in the jar band.
var onboarding: Onboarding = null
## 6B's two one-time coach marks (ux §23.7), drawn above the tour's.
var hold_coach: HoldCoach = null
## ux §14.5: the empty-jar card rises this long after the restart page closes.
const EMPTY_CARD_DELAY_S: float = 0.6
## Safety net if the view never reports the time-lapse's end (T2 owns playback).
const TIME_LAPSE_WAIT_MAX_S: float = 12.0
## ux §21.6: the plate's return (240 ms) and grow (280 ms), with room to spare.
const PLATE_GROW_WAIT_MAX_S: float = 1.5
const READY_POLL_S: float = 0.1

var _insets: SafeInsets = SafeInsets.new()
var _insets_override: SafeInsets = null
var _night_override: float = -1.0
var _region: Rect2 = Rect2()
var _base_region: Rect2 = Rect2()
var _clock: Timer = null
## The feed's one settle beat has been sent (D-083).
var _feed_settled: bool = false
var _ready_poll: Timer = null
var _nudge_uid: int = 0
var _prompt_uid: int = 0
var _prompt_lines: Array[String] = []
var _time_lapse_done: bool = false
## During the time-lapse a tap anywhere skips it (ux §12), so a full-screen catcher sits under the pill.
var _tap_catcher: Control = null

## ux §21.11 and §21.2: the full-screen cover. AUTO shows it on a cold launch with a renderer; a headless run
## draws nothing, so there's nothing to hide there. The UI harness picks ON or OFF before adding UiRoot.
enum CoverMode { AUTO, ON, OFF }
static var launch_cover_mode: CoverMode = CoverMode.AUTO
## The launch cover lifts by then even if the jar hasn't drawn, so nobody waits behind a blank screen.
const COVER_CAP_S: float = 3.0
const COVER_REVEAL_S: float = 0.5
const COVER_REVEAL_REDUCED_S: float = 0.2
const ERASE_COVER_S: float = 0.4
const ERASE_COVER_REDUCED_S: float = 0.2
const ERASE_HOLD_MIN_S: float = 0.3
## ux §21.10: the offer card's body crossfade and button collapse after iOS answers.
const OFFER_BODY_S: float = 0.25
const OFFER_COLLAPSE_S: float = 0.18
## Phase 8 (ux §26.5): the share reminder's offer, a UI-only kind beside the warning alert's &"warning" and &"away".
const SHARE_OFFER: StringName = &"share"
## The offer rises on this Day if the player never shared.
const SHARE_OFFER_DAY: int = 3
## Phase 8 (ux §26.7): the start-over beats. Settings closes, the old chapter closes at 220 ms, naming opens at 600 ms.
const START_OVER_COMMIT_S: float = 0.22
const START_OVER_NAMING_S: float = 0.6
## Phase 8 (architecture §18.3): the kind of a share nudge tap, and how long a cold start's tap waits for the launch
## cover before it is dropped.
const SHARE_NUDGE_KIND: StringName = &"share_nudge"
const SHARE_TAP_WAIT_S: float = 12.0
var cover: ScreenCover = null
## The launch cover is up and hasn't started to lift.
var launch_holding: bool = false
## "Erase everything" was confirmed and the cover hasn't lifted yet.
var erase_running: bool = false
var _erased: bool = false
## The warning alert's offer rose in this run of the app: the share offer waits for another run (ux §26.5).
var alert_offer_this_run: bool = false
## Phase 8 start over (ux §26.7): the STOP layer while it runs, and whether the naming now open is its restart naming.
var start_over_running: bool = false
var _start_over_naming: bool = false
var _stop_layer: Control = null
## The last share nudge tap: &"opened", &"dropped" or &"" (none yet). For tests and the probe.
var last_share_tap: StringName = &""
var _share_tap_token: int = 0
## Frames drawn (RenderingServer.frame_post_draw; processed frames in a headless run).
var _draws: int = 0
var _layout_line: String = ""
## AC-23.2: UI animations report busy to the idle frame cap like T2's view does (Bus.interaction_started
## re-sent every 0.5 s while busy, interaction_ended once when it stops), so Session never drops to 30 fps
## in the middle of a sheet slide or a card fade.
const BUSY_PING_S: float = 0.5
var _busy: bool = false
var _busy_ping: float = 0.0
## True while UiRoot itself sends interaction_started or _ended, so listeners can tell it from the view's.
var reporting_busy: bool = false

## 6B (architecture §15.8): the jar's last Bus.jar_hold_changed state and the lid's last Bus.lid_changed state.
## Nothing is saved: the jar starts on the counter and the lid on, at every launch.
var jar_state: StringName = &"on_counter"
var lid_state: StringName = &"on"
## ux §23.6: if the lid never comes back on, the mold sheet shows anyway after this long, so the loss sheet is
## never stuck. The view closes the lid at once on mold (about 0.8 s), so this should never fire.
const MOLD_LID_WAIT_MAX_S: float = 3.0
## The jar region is the hold region (safe top + 8 to the hold bar's top) from the lift to the set-down.
var _hold_region_on: bool = false
## The last Bus.jar_hold_allowed sent: -1 none yet, 0 false, 1 true.
var _hold_allowed_sent: int = -1
## Bus.jar_hold_requested(false) went out for a queued attention event. Cleared when the jar is back.
var _hold_release_sent: bool = false
## The explainer card's "Show me" moved the camera to a preset (a card moment: no lift until it's dismissed).
var _explainer_focus: bool = false
## When a mold_found sheet started waiting for the lid (ms), or -1.
var _mold_wait_ms: int = -1

## 6D: the feed's flow and the counter's UI (ux §25).
var hand_flow: HandFeedFlow = null
var counter: CounterControls = null
## The feed applied: the settle beat waits this long after the commit (T2's camera and props move first).
const HAND_SETTLE_DELAY_S: float = 0.6
## The counter opens in this frame: the plate stays tucked through it.
var _hand_starting: bool = false
## Fingers down while the counter is open (a touch-down is an interaction, architecture §17).
var _counter_touches: int = 0
## The last journal line the Session appended (an adjust's toast, ux §25.9).
## An expired hand feed shows its toast after the return flow (ux §24.6).
var _hand_expired_toast: bool = false
var _frame_cap_held: bool = false
## The Session's text step was read once (at the first session_ready); after that only the Bus moves it.
var _text_step_followed: bool = false


func _ready() -> void:
	auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	if theme == null:
		theme = load(ThemeBuilder.THEME_PATH) as Theme
	hud.action_requested.connect(_on_action)
	hud.locked_pressed.connect(_on_locked)
	hud.status_pressed.connect(_on_status_pressed)
	hud.readings_pressed.connect(_on_readings_pressed)
	hud.settings_pressed.connect(func() -> void: open_sheet(&"settings"))
	hud.layout_changed.connect(_place_overlays)
	sheets.sheet_opened.connect(_on_sheet_opened)
	sheets.sheet_closed.connect(_on_sheet_closed)
	for sh: Sheet in sheets.sheets():
		sh.height_changed.connect(_on_sheet_height_changed)
	settings_sheet.reduce_motion_toggled.connect(_on_reduce_motion_toggled)
	settings_sheet.toggle_changed.connect(_on_setting_toggled)
	inspect_sheet.camera_focus.connect(func(t: StringName) -> void: _bus_emit(&"camera_focus_requested", t))
	inspect_sheet.camera_release.connect(func() -> void: _bus_emit(&"camera_focus_released"))
	inspect_sheet.feed_requested.connect(func() -> void: open_counter())
	inspect_sheet.hold_requested.connect(_on_pick_it_up)
	hud.hold_bar.nudge_requested.connect(func(a: StringName) -> void: _bus_emit(&"jar_hold_nudge", a))
	hud.hold_bar.put_back_requested.connect(func() -> void: _bus_emit(&"jar_hold_requested", false))
	hud.lid_pill.pressed.connect(func() -> void: _bus_emit(&"lid_requested", false))
	place_sheet.refused.connect(func(k: StringName) -> void: toast.show_key(k))
	card.dismissed.connect(_on_card_dismissed)
	flow_sheet.look_first.connect(func() -> void: inspect_sheet.open_to(&"surface", true))
	flow_sheet.feed_now.connect(func() -> void: open_counter())
	flow_sheet.finished.connect(_on_flow_finished)
	flow_sheet.camera_focus.connect(func(t: StringName) -> void: _bus_emit(&"camera_focus_requested", t))
	flow_sheet.camera_release.connect(func() -> void: _bus_emit(&"camera_focus_released"))
	share_sheet.shared.connect(func() -> void: toast.show_key(&"SHARE_DONE_TOAST"))
	_setup_hand_feed()
	presenter = EventPresenter.new()
	presenter.name = "EventPresenter"
	presenter.is_busy = func() -> bool: return not is_idle()
	presenter.card_up = func() -> bool: return card.is_shown()
	presenter.sheet_up = func() -> bool: return sheets.has_open_sheet()
	presenter.toast_up = func() -> bool: return toast.is_shown()
	presenter.present_toast.connect(_present_event_toast)
	presenter.present_card.connect(_present_event_card)
	presenter.present_sheet.connect(_present_event_sheet)
	presenter.withdraw_shown.connect(_on_event_withdrawn)
	presenter.offer_pending = _offer_kind
	presenter.present_offer.connect(_present_offer)
	presenter.jar_away = func() -> bool: return jar_state != &"on_counter"
	presenter.waits = _event_waits
	presenter.hold_release_needed.connect(_on_hold_release_needed)
	add_child(presenter)
	_ready_poll = Timer.new()
	_ready_poll.wait_time = READY_POLL_S
	_ready_poll.timeout.connect(_refresh_ready)
	add_child(_ready_poll)
	skip_pill.pressed.connect(_on_skip)
	flow_sheet.settings_requested.connect(func() -> void: onboarding.open_settings_from_page())
	onboarding = Onboarding.new()
	onboarding.name = "Onboarding"
	add_child(onboarding)
	onboarding.setup(self)
	hold_coach = HoldCoach.new()
	hold_coach.name = "HoldCoach"
	add_child(hold_coach)
	hold_coach.setup(self)
	toast.link_opened.connect(func() -> void: open_sheet(&"journal"))
	_tap_catcher = Control.new()
	_tap_catcher.name = "TimeLapseTapCatcher"
	_tap_catcher.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_tap_catcher.mouse_filter = Control.MOUSE_FILTER_STOP
	_tap_catcher.visible = false
	_tap_catcher.gui_input.connect(func(ev: InputEvent) -> void:
		var mb: InputEventMouseButton = ev as InputEventMouseButton
		if mb != null and mb.button_index == MOUSE_BUTTON_LEFT and not mb.pressed:
			_on_skip())
	skip_pill.get_parent().add_child(_tap_catcher)
	skip_pill.get_parent().move_child(_tap_catcher, skip_pill.get_index())
	skip_pill.visible = false
	resized.connect(_relayout)
	settings_sheet.store = settings
	settings_sheet.sync_reduce_motion(UiMotion.reduce)
	_clock = Timer.new()
	_clock.wait_time = CLOCK_CHECK_S
	_clock.timeout.connect(_refresh_night)
	add_child(_clock)
	var bus: Node = get_node_or_null(^"/root/Bus")
	# Phase 8 (D-128, architecture §18.4): the text step follows the iPhone's Text Size. The Session reads it at boot
	# and at every return to the app, and says so here only when it changes.
	if bus != null and bus.has_signal(&"text_scale_changed"):
		bus.connect(&"text_scale_changed", _on_text_scale_changed)
	if bus != null and bus.has_signal(&"starter_tapped"):
		bus.connect(&"starter_tapped", func(_where: StringName) -> void: _dismiss_card_on_action())
	if bus != null and bus.has_signal(&"time_lapse_finished"):
		bus.connect(&"time_lapse_finished", func() -> void: _time_lapse_done = true)
	if bus != null and bus.has_signal(&"jar_hold_changed"):
		bus.connect(&"jar_hold_changed", _on_jar_hold_changed)
		bus.connect(&"lid_changed", _on_lid_changed)
	# D-099: the hold bar's Closer and Farther follow the view's zoom limits.
	if bus != null and bus.has_signal(&"jar_hold_zoom_changed"):
		bus.connect(&"jar_hold_zoom_changed", _on_hold_zoom_changed)
	settings_sheet.erase_confirmed.connect(_on_erase_confirmed)
	settings_sheet.start_over_confirmed.connect(_on_start_over_confirmed)
	settings_sheet.start_over_mold.connect(_on_start_over_mold)
	# Phase 8 (ux §26.4): the HUD's Share opens the preview; a locked (moldy) Share sends locked_pressed instead.
	hud.share_pressed.connect(func() -> void: open_share())
	if bus != null and bus.has_signal(&"notification_opened"):
		bus.connect(&"notification_opened", _on_notification_opened)
	_setup_stop_layer()
	_setup_cover()
	var s: GameSession = get_node_or_null(^"/root/Session") as GameSession
	if s != null:
		bind_session(s)
	_relayout()


func _process(delta: float) -> void:
	_report_busy(delta)
	_sync_hold_allowed()
	_refresh_lid_pill()
	if DisplayServer.get_name() == "headless":
		_draws += 1


## Any UI tween running now: a sheet, the card, the toast, the HUD tuck or a coach mark, or a UI moment.
func is_animating() -> bool:
	if feed_running or smell_running or card.is_animating() or toast.is_animating() or hud.is_animating():
		return true
	# A finger on the counter, a hold, an assist or the close stir keep the frame rate up (architecture §17).
	if hand_flow != null and hand_flow.is_active() and (_counter_touches > 0 or hand_flow.is_busy() \
			or hand_flow.hold.held):
		return true
	if onboarding != null and onboarding.coach.is_animating():
		return true
	if hold_coach != null and hold_coach.is_animating():
		return true
	for s: Sheet in sheets.sheets():
		if s.is_animating():
			return true
	return false


func _report_busy(delta: float) -> void:
	var busy: bool = is_animating()
	if busy:
		_busy_ping -= delta
		if not _busy or _busy_ping <= 0.0:
			_busy_ping = BUSY_PING_S
			_emit_busy(&"interaction_started")
	elif _busy:
		_emit_busy(&"interaction_ended")
	_busy = busy


func _emit_busy(signal_name: StringName) -> void:
	reporting_busy = true
	_bus_emit(signal_name)
	reporting_busy = false


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_CLOSE_REQUEST:
			# The flow handles these itself; this also reaches it when only the UI is told (QA's seam). Both
			# suspend() and drop() are safe to run twice.
			if hand_flow != null:
				hand_flow.notification(what)
		NOTIFICATION_APPLICATION_RESUMED:
			if is_node_ready():
				_relayout()
				_refresh_night()
				_refresh_ready.call_deferred()
		NOTIFICATION_WM_GO_BACK_REQUEST:
			# Android back: a sub-page goes back one level, else it closes the open sheet; with none open, save and quit (AC-12.11).
			# In a hand feed it is ✕: the feed stops with nothing changed.
			if hand_flow != null and hand_flow.is_active():
				hand_flow.cancel()
			elif sheets.has_open_sheet():
				var current: Sheet = sheets.sheet(sheets.current_id())
				if current != null and current.dismissable and not current.back_one_level():
					sheets.close_current()
			elif session != null and session.is_booted():
				session.save_and_quit()


# ------------------------------------------------------------------ session
func bind_session(s: GameSession) -> void:
	session = s
	_text_step_followed = false
	for sh: Sheet in sheets.sheets():
		sh.session = s
	s.state_changed.connect(_on_state_changed)
	s.session_ready.connect(_on_session_ready)
	s.resumed.connect(_on_session_ready)
	s.save_failed.connect(func(reason: StringName) -> void: toast.show_key(reason))
	s.action_applied.connect(_on_action_applied)
	presenter.bind(s)
	hand_flow.bind(s)
	onboarding.session = s
	if s.is_booted():
		_on_session_ready(s.get_last_catch_up())


func _on_session_ready(summary: CatchUpResult) -> void:
	# architecture §16.5: an open hand feed resumes at its step, or ends (mold, expired) before anything else.
	if hand_flow.is_active():
		hand_flow.on_resumed(summary)
	var store: SettingsStore = session.get_settings()
	if store != null:
		settings = store
	apply_settings()
	_follow_session_text_step()
	apply_snapshot(session.get_snapshot())
	_refresh_night()
	_refresh_ready()
	_clock.start()
	# The view hears where holding stands on the next frame (after the tour or the return flow has started
	# below), then on every change. A resume sends it again.
	_hold_allowed_sent = -1
	if launch_holding:
		# ux §21.11: the jar drawn under the cover is the caught-up one (B1's on a first run); the launch path
		# starts when the cover starts to lift.
		if session.is_first_run():
			onboarding.prepare()
		await _jar_drawn(COVER_CAP_S)
		_reveal_launch()
	await _start_return_flow(summary)
	if _hand_expired_toast:
		_hand_expired_toast = false
		toast.show_key(&"HAND_TOAST_STOPPED")


func _on_state_changed(snapshot: StarterSnapshot, _visuals: VisualParams) -> void:
	apply_snapshot(snapshot)
	_refresh_ready()


## True when nothing holds the screen: no sheet, no smell moment, no feed sequence, no return flow
## (ux §12 queue rule).
func is_idle() -> bool:
	return not sheets.has_open_sheet() and not smell_running and not feed_running and not return_running \
		and not (onboarding != null and onboarding.active) and not (cover != null and cover.visible) \
		and not hand_feeding() and not start_over_running


## D-050: while a long catch-up runs on its worker thread, the saved state shows and apply() would refuse.
## The action bar stays disabled and quiet (no toast) until the Session is ready.
func _refresh_ready() -> void:
	var ready: bool = session == null or (session.is_booted() and not session.is_catching_up())
	hud.set_actions_enabled(ready)
	_sync_share_button()
	if ready:
		_ready_poll.stop()
	elif _ready_poll.is_stopped():
		_ready_poll.start()


# ------------------------------------------------------------------ launch and return (ux §12, §14)
func _start_return_flow(result: CatchUpResult) -> void:
	if session.recovered_this_launch():
		card.present(&"notice", tr(&"RECOVERED_TITLE"), tr(&"RECOVERED_BODY"), "", [], true, CARD_HOLD_S)
	if session.is_first_run():
		# EC-26: a nameless starter never gets a time-lapse or an away summary; the tour starts instead.
		onboarding.start()
		return
	if session.is_jar_empty():
		# ux §14.5: nothing happened in an empty jar, so no time-lapse and no summary.
		show_empty_card()
		return
	onboarding.resume_if_needed()
	var rs: ReturnSummary = session.get_return_summary()
	if rs.show and rs.prompt != null:
		# A pending attention event: no away card; its rows go on top of the attention sheet (ux §12).
		_prompt_uid = rs.prompt.uid
		_prompt_lines = _away_lines(rs)
	elif rs.show:
		if result != null and result.play_time_lapse and settings.show_time_lapse:
			await _wait_for_time_lapse()
		_present_away(rs)
	_show_discard_card_if_moldy()


## The time-lapse is T2's: hide the HUD, offer Skip, wait for Bus.time_lapse_finished.
func _wait_for_time_lapse() -> void:
	return_running = true
	_time_lapse_done = false
	hud.visible = false
	skip_pill.visible = true
	_tap_catcher.visible = true
	var end_ms: int = Time.get_ticks_msec() + int(TIME_LAPSE_WAIT_MAX_S * 1000.0 * UiMotion.time_scale)
	while not _time_lapse_done and Time.get_ticks_msec() < end_ms:
		await get_tree().process_frame
	skip_pill.visible = false
	_tap_catcher.visible = false
	hud.visible = true
	return_running = false


func _away_lines(rs: ReturnSummary) -> Array[String]:
	var lines: Array[String] = []
	for line: ReturnLine in rs.lines:
		lines.append(session.format_text(line.text_key, line.args))
	return lines


func _present_away(rs: ReturnSummary) -> void:
	var snap: StarterSnapshot = session.get_snapshot()
	var now: String = session.format_text(&"STATUS_A11Y", {
		"word": String(Keys.status_word(snap.state, snap.dormant_cause)),
		"hint": String(Keys.status_hint(snap.state, snap.dormant_cause))})
	card.present(&"away", tr(rs.title_key), "\n".join(_away_lines(rs)), now)


## After "Not yet" (or on a launch while moldy, with no mold sheet waiting): a card that stays above the bar
## until the discard starts (narrative §9.2).
func _show_discard_card_if_moldy() -> void:
	if session == null or session.get_snapshot().can_feed or session.is_jar_empty():
		return
	for e: SimEvent in session.get_pending_events():
		if e.id == &"mold_found":
			return
	var discard := SdButton.new(&"MOLD_BTN_DISCARD", SdButton.Variant.PRIMARY)
	discard.name = "DiscardIt"
	discard.pressed.connect(func() -> void:
		card.dismiss(true)
		flow_sheet.start_discard())
	card.present(&"discard", tr(&"STATUS_MOLDY_WORD"), tr(&"STATUS_MOLDY_HINT"), "", [discard], false)


## ux §14.5: the empty jar's card. It can't be dismissed; "Start again" opens naming with "Pick for me".
func show_empty_card() -> void:
	var again := SdButton.new(&"RESTART_BTN_YES", SdButton.Variant.PRIMARY)
	again.name = "StartAgain"
	again.pressed.connect(func() -> void:
		card.dismiss(true)
		flow_sheet.restart = true
		flow_sheet._presses = 0
		flow_sheet.reshow(&"naming"))
	card.present(&"empty", "", tr(&"EMPTY_JAR_BODY"), "", [again], false)


func _on_flow_finished(outcome: StringName) -> void:
	match outcome:
		&"adopted":
			var line: String = session.format_text(&"NAME_DONE_TOAST", {"name": session.get_starter().name})
			if onboarding.adopt_opens_feed():
				# The skip path opens the counter at once (the plate stays tucked behind it).
				toast.show_text(line)
				onboarding.on_adopted()
			else:
				onboarding.on_adopted()
				# ux §21.6: the plate comes back unnamed, then grows; NAME_DONE_TOAST waits until the grow ends.
				await _wait_for_plate_grow()
				toast.show_text(line)
		&"empty":
			await get_tree().create_timer(EMPTY_CARD_DELAY_S * UiMotion.time_scale).timeout
			if session.is_jar_empty() and not sheets.has_open_sheet():
				show_empty_card()
		&"discarded":
			card.dismiss(true)
			if _start_over_naming:
				# ux §26.7: a start over ends on the new name, not the mold flow's washed jar.
				_start_over_naming = false
				toast.show_text(session.format_text(&"NAME_DONE_TOAST", {"name": session.get_starter().name}))
			else:
				toast.show_key(&"MOLD_DONE_TOAST")
		&"deferred":
			_show_discard_card_if_moldy()


## Waits while the HUD plate's growing variant change is pending or running (ux §21.6), at most
## PLATE_GROW_WAIT_MAX_S, so a toast never hangs if a sheet keeps the plate tucked.
func _wait_for_plate_grow() -> void:
	var end_ms: int = Time.get_ticks_msec() + int(PLATE_GROW_WAIT_MAX_S * 1000.0 * UiMotion.time_scale)
	await get_tree().process_frame
	while hud.is_growing() and Time.get_ticks_msec() < end_ms:
		await get_tree().process_frame


# ------------------------------------------------------------------ events (ux §12)
func _present_event_toast(e: SimEvent) -> void:
	# Every info event is journaled, so its toast links to the journal (ux §12).
	var key: StringName = e.key_for("TOAST")
	var args: Dictionary = e.payload.duplicate()
	if e.id == &"trait_revealed":
		# ux §14.1: the reveal uses the trait's own toast (narrative §7.3); a drift uses the drift line.
		var trait_id: String = str(e.payload.get("trait", ""))
		var drift: bool = bool(e.payload.get("drift", false)) or trait_id.is_empty()
		key = &"EVENT_TRAIT_DRIFT_TOAST" if drift else StringName("TRAIT_%s_REVEAL_TOAST" % trait_id.to_upper())
		args["name"] = session.get_starter().name
	# Phase 8 (ux §26.9, OD-N8): the spill toast has no › chevron and a tap only dismisses it, because its journal
	# line is written at the next action and doesn't exist yet.
	toast.show_text(session.format_text(key, args), &"", e.id != SPILL_EVENT)
	_bus_emit2(&"event_presented", e.id, e.tier)


## ux §26.9: a feed, an adjust (a feed action without flour) or a discard that commits before the spill toast shows
## drops it, not shown late: that action has just wiped the smear and written the spill's journal line.
func _on_action_applied(result: ActionResult) -> void:
	if result == null or not result.ok or not SPILL_WIPING_ACTIONS.has(result.action_kind):
		return
	for i: int in range(presenter.queue.size() - 1, -1, -1):
		if presenter.queue[i].id == SPILL_EVENT:
			presenter.withdraw(presenter.queue[i].uid)


func _present_event_card(e: SimEvent) -> void:
	_nudge_uid = e.uid
	var act := SdButton.new(e.key_for("BTN"), SdButton.Variant.PRIMARY)
	act.name = "EventAct"
	act.pressed.connect(func() -> void:
		_ack_nudge(&"act")
		card.dismiss(true)
		if e.id == &"hungry_again":
			open_counter())
	var later := SdButton.new(e.key_for("DISMISS"), SdButton.Variant.TEXT)
	later.name = "EventLater"
	later.pressed.connect(func() -> void:
		_ack_nudge(&"dismiss")
		card.dismiss(true))
	card.present(&"nudge", tr(e.key_for("TITLE")), session.format_text(e.key_for("BODY"), e.payload), "",
		[later, act], true)
	_bus_emit2(&"event_presented", e.id, e.tier)


## The one-time warning-alert offer (ux §21.10): the nudge card with a TextButton "Not now" above a
## PrimaryButton "Turn on alert". It is marked done when it appears. "Turn on alert" asks through the same
## call as the Settings toggle; iOS's answer crossfades the body (250 ms), collapses the buttons (180 ms) and
## the card leaves on the toast timing. No answer (T1's 10 s fallback): it leaves quietly.
func _present_offer(kind: StringName) -> void:
	if kind == SHARE_OFFER:
		_present_share_offer()
		return
	alert_offer_this_run = true
	SessionSeam.mark_offered(session)
	var body_key: StringName = &"ALERT_OFFER_BODY_WARNING" if kind == &"warning" else &"ALERT_OFFER_BODY_AWAY"
	var no := SdButton.new(&"ALERT_OFFER_NO", SdButton.Variant.TEXT)
	no.name = "OfferNo"
	var yes := SdButton.new(&"ALERT_OFFER_YES", SdButton.Variant.PRIMARY)
	yes.name = "OfferYes"
	no.pressed.connect(func() -> void: card.dismiss(true))
	yes.pressed.connect(_on_offer_yes.bind(yes, no))
	card.stacked = true
	card.present(&"offer", tr(&"ALERT_OFFER_TITLE"), session.format_text(body_key, {"name": session.get_starter().name}),
		"", [no, yes], true)


func _on_offer_yes(yes: SdButton, no: SdButton) -> void:
	for b: SdButton in [yes, no]:
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.focus_mode = Control.FOCUS_NONE
	card.dismissable = false
	SessionSeam.listen(session, &"notification_permission_changed", _on_offer_answer)
	SessionSeam.set_alert(session, true)
	var now: StringName = SessionSeam.permission(session)
	if now == SessionSeam.GRANTED or now == SessionSeam.DENIED:
		_on_offer_answer(now)


func _on_offer_answer(state: StringName) -> void:
	if not card.is_shown() or card.kind != &"offer" or not card.buttons_slot.present:
		return
	if state == SessionSeam.ASKING:
		return
	if state == SessionSeam.GRANTED or state == SessionSeam.DENIED:
		var line: String = tr(&"ALERT_OFFER_ON" if state == SessionSeam.GRANTED else &"ALERT_OFFER_OFF")
		card.crossfade_body(line, OFFER_BODY_S)
		card.collapse_buttons(OFFER_COLLAPSE_S)
		card.dismissable = true
		card.hold_for(UiMotion.toast_duration(line))
	else:
		# The 10 s fallback (T1 clears the ask): the card leaves quietly. It still counts as shown.
		card.dismissable = true
		card.dismiss(true)


# ------------------------------------------------------------------ the share reminder's offer (ux §26.5)
## The presenter's offer poll: the warning alert's offer wins; else the share reminder's when it is due.
func _offer_kind() -> StringName:
	if session == null:
		return &""
	var alert: StringName = SessionSeam.offer_pending(session)
	if alert != &"":
		return alert
	return SHARE_OFFER if share_offer_due() else &""


## The share reminder's offer card is due (ux §26.5, architecture §18.3): once per player (share_offer_seen), after the
## first completed share or from Day 3, never in the run of the app that showed the warning alert's offer, never while
## moldy or empty, in the tour or before naming (share_state() isn't enabled then), and only when iOS can still say
## yes (not asked or allowed: no plugin, or a no, means a reminder could never fire).
func share_offer_due() -> bool:
	if session == null or not session.is_booted() or alert_offer_this_run:
		return false
	var st: SettingsStore = session.get_settings()
	if st == null or st.share_offer_seen or share_state() != &"enabled":
		return false
	if onboarding != null and onboarding.active:
		return false
	var perm: StringName = SessionSeam.permission(session)
	if perm != SessionSeam.NOT_ASKED and perm != SessionSeam.GRANTED:
		return false
	return st.last_share_unix > 0 or session.get_snapshot().day_number >= SHARE_OFFER_DAY


## b_reminder_offer: the nudge card with a TextButton "Not now" above a PrimaryButton "Turn on reminder". It stays
## until answered. "Not now" turns the reminder off; "Turn on reminder" turns it on and asks iOS when iOS hasn't been
## asked, then the body crossfades to SHARE_OFFER_ON or _OFF and the card leaves on the toast timing, as §21.10's does.
## Either answer marks the offer seen (Session.set_share_reminder() and request_share_permission() both do).
func _present_share_offer() -> void:
	var st: SettingsStore = session.get_settings()
	var minutes: int = st.share_time_min if st != null else SettingsStore.new("").share_time_min
	var no := SdButton.new(&"SHARE_OFFER_NO", SdButton.Variant.TEXT)
	no.name = "ShareOfferNo"
	var yes := SdButton.new(&"SHARE_OFFER_YES", SdButton.Variant.PRIMARY)
	yes.name = "ShareOfferYes"
	no.pressed.connect(func() -> void:
		session.set_share_reminder(false)
		card.dismissable = true
		card.dismiss(true))
	yes.pressed.connect(_on_share_offer_yes.bind(yes, no))
	card.stacked = true
	card.present(&"share_offer", tr(&"SHARE_OFFER_TITLE"), session.format_text(&"SHARE_OFFER_BODY",
		{"time": Keys.format_time(minutes * 60, 0), "name": session.get_starter().name}), "", [no, yes], false)


func _on_share_offer_yes(yes: SdButton, no: SdButton) -> void:
	for b: SdButton in [yes, no]:
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.focus_mode = Control.FOCUS_NONE
	SessionSeam.listen(session, &"notification_permission_changed", _on_share_offer_answer)
	if SessionSeam.permission(session) == SessionSeam.NOT_ASKED:
		SettingsSheet.ask_share_permission(session)
	else:
		session.set_share_reminder(true)
	var now: StringName = SessionSeam.permission(session)
	if now != SessionSeam.ASKING:
		_on_share_offer_answer(SessionSeam.DENIED if now == SessionSeam.DENIED else SessionSeam.GRANTED)


func _on_share_offer_answer(state: StringName) -> void:
	if not card.is_shown() or card.kind != &"share_offer" or not card.buttons_slot.present:
		return
	if state == SessionSeam.ASKING:
		return
	if state == SessionSeam.GRANTED or state == SessionSeam.DENIED:
		var line: String = tr(&"SHARE_OFFER_ON" if state == SessionSeam.GRANTED else &"SHARE_OFFER_OFF")
		card.crossfade_body(line, OFFER_BODY_S)
		card.collapse_buttons(OFFER_COLLAPSE_S)
		card.dismissable = true
		card.hold_for(UiMotion.toast_duration(line))
	else:
		# T1's 10 s no-answer clock: the reminder stays on, the card leaves quietly.
		card.dismissable = true
		card.dismiss(true)


# ------------------------------------------------------------------ the share button and the nudge tap (ux §26.4, §26.5)
## The HUD's Share is ready (not dimmed) only when a card can be made now. Hidden, locked and the tour are the HUD's.
## Before the Session boots (the launch cover is up) and without one (the test and driver seams), the HUD keeps its
## own state; session_ready runs _refresh_ready, which syncs it.
func _sync_share_button() -> void:
	if hud != null and session != null and session.is_booted():
		hud.set_share_ready(share_state() == &"enabled")


## A tap on the share nudge (architecture §18.3): the preview opens once the main screen is idle; a cold start waits for
## the launch cover. If the return flow, an attention event, the tour, naming or any other card or sheet is there
## first, the tap is dropped, not queued (ux §26.5). Other kinds (the warning alert) just open the game.
func _on_notification_opened(kind: StringName) -> void:
	if kind != SHARE_NUDGE_KIND:
		return
	_share_tap_token += 1
	var token: int = _share_tap_token
	var end_ms: int = Time.get_ticks_msec() + int(SHARE_TAP_WAIT_S * 1000.0)
	while token == _share_tap_token and Time.get_ticks_msec() < end_ms and _launch_pending():
		await get_tree().process_frame
	# One more frame: the return flow starts as the cover lifts.
	await get_tree().process_frame
	if token != _share_tap_token:
		return
	if _launch_pending() or _share_tap_blocked():
		last_share_tap = &"dropped"
		return
	last_share_tap = &"opened" if open_share() else &"dropped"


## The launch cover is still up, or the Session isn't ready yet.
func _launch_pending() -> bool:
	return launch_holding or (cover != null and cover.visible) or session == null or not session.is_booted() \
		or session.is_catching_up()


## Something that comes before the preview is showing or waiting: the return flow, an attention event, the tour or
## naming, any card or sheet.
func _share_tap_blocked() -> bool:
	return return_running or not is_idle() or card.is_shown() or sheets.has_open_sheet() \
		or (presenter != null and presenter.has_attention()) or (onboarding != null and onboarding.active)


# ------------------------------------------------------------------ start a new starter (ux §26.7)
## A full-screen layer that takes every touch while a start over runs (the STOP layer).
func _setup_stop_layer() -> void:
	_stop_layer = Control.new()
	_stop_layer.name = "StopLayer"
	_stop_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_stop_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	_stop_layer.visible = false
	add_child(_stop_layer)


## "Start a new starter" on the confirm page: at 0 the STOP layer and Settings closes (220 ms); at 220 ms the old
## chapter closes with the cause `retired` (the jar crossfades to the clean empty jar, the turn and place reset in the
## view); at 600 ms restart naming opens, where "Pick for me" confirms in 1 tap and there is no "Not today". A kill
## during naming relaunches to the empty jar with "Start again", as after mold.
func _on_start_over_confirmed() -> void:
	if start_over_running or session == null:
		return
	if not session.can_start_over():
		settings_sheet.close()
		return
	start_over_running = true
	_stop_layer.visible = true
	move_child(_stop_layer, get_child_count() - 1)
	card.dismiss(true)
	toast.dismiss()
	settings_sheet.close()
	var t0: int = Time.get_ticks_msec()
	await get_tree().create_timer(START_OVER_COMMIT_S * UiMotion.time_scale).timeout
	var r: ActionResult = session.apply(DiscardStarterAction.to_empty_jar(DiscardStarterAction.CAUSE_RETIRED))
	if r == null or not r.ok:
		_stop_layer.visible = false
		start_over_running = false
		if r != null and r.reason_key != &"":
			toast.show_key(r.reason_key)
		return
	UiFeedback.send(self, &"discard")
	var wait_ms: int = t0 + int(START_OVER_NAMING_S * 1000.0 * UiMotion.time_scale) - Time.get_ticks_msec()
	if wait_ms > 0:
		await get_tree().create_timer(wait_ms / 1000.0).timeout
	_start_over_naming = true
	flow_sheet.restart = true
	flow_sheet._presses = 0
	flow_sheet.reshow(&"naming")
	_stop_layer.visible = false
	start_over_running = false


## The start-over row while moldy: Settings closes, then today's mold discard flow (§14.5). A mold sheet still waiting
## takes its turn through the presenter; else the confirm page opens, as the discard card's "Discard it" does.
func _on_start_over_mold() -> void:
	settings_sheet.close()
	if session == null:
		return
	for e: SimEvent in session.get_pending_events():
		if e.id == &"mold_found":
			return
	await get_tree().create_timer(START_OVER_COMMIT_S * UiMotion.time_scale).timeout
	card.dismiss(true)
	flow_sheet.start_discard()


func _ack_nudge(choice: StringName) -> void:
	if _nudge_uid > 0 and session != null:
		session.apply(AckEventAction.new(_nudge_uid, choice))
	_nudge_uid = 0


func _present_event_sheet(e: SimEvent) -> void:
	var lines: Array[String] = []
	if e.uid == _prompt_uid:
		lines = _prompt_lines
	_prompt_uid = 0
	_prompt_lines = []
	card.dismiss(true)
	flow_sheet.show_event(e, lines)
	_bus_emit2(&"event_presented", e.id, e.tier)


func _on_event_withdrawn(uid: int) -> void:
	if card.is_shown() and card.kind == &"nudge" and _nudge_uid == uid:
		_nudge_uid = 0
		card.dismiss(true)


# ------------------------------------------------------------------ the cover: launch (§21.11) and erase (§21.2)
func _setup_cover() -> void:
	cover = ScreenCover.new()
	add_child(cover)
	if DisplayServer.get_name() != "headless":
		RenderingServer.frame_post_draw.connect(func() -> void: _draws += 1)
	var on: bool = launch_cover_mode == CoverMode.ON \
		or (launch_cover_mode == CoverMode.AUTO and DisplayServer.get_name() != "headless")
	if not on:
		return
	launch_holding = true
	cover.hold_now()
	_bus_emit2(&"screen_cover", true, 0.0)
	get_tree().create_timer(COVER_CAP_S * UiMotion.time_scale).timeout.connect(_reveal_launch)


## Waits until 2 more frames have drawn (the jar has drawn after the latest change), at most `limit_s`.
func _jar_drawn(limit_s: float) -> void:
	var target: int = _draws + 2
	var until: int = Time.get_ticks_msec() + int(limit_s * 1000.0 * UiMotion.time_scale)
	while _draws < target and Time.get_ticks_msec() < until:
		await get_tree().process_frame


## The launch cover lifts: 500 ms CUBIC EASE_OUT, 200 ms with reduce motion. Touches pass through at once.
func _reveal_launch() -> void:
	if not launch_holding:
		return
	launch_holding = false
	var secs: float = COVER_REVEAL_REDUCED_S if UiMotion.reduce else COVER_REVEAL_S
	_bus_emit2(&"screen_cover", false, secs)
	cover.lift(secs)


## "Erase everything" (ux §21.2): the cover fades in (400 ms SINE, 200 ms with reduce motion as it was before),
## and only then the Session erases, because its signals restyle the UI at once. The cover holds at least
## 300 ms and until B1's jar has drawn, then lifts onto B1 exactly as on a first launch. On an error it fades
## back out onto step 2, which says so in words.
func _on_erase_confirmed() -> void:
	if erase_running:
		return
	erase_running = true
	var secs: float = ERASE_COVER_REDUCED_S if UiMotion.reduce else ERASE_COVER_S
	_bus_emit2(&"screen_cover", true, secs)
	cover.fade_in(secs)
	await cover.covered
	var covered_ms: int = Time.get_ticks_msec()
	_erased = false
	SessionSeam.listen(session, &"data_erased", _on_data_erased)
	var err: Error = SessionSeam.erase(session)
	if err != OK:
		var back: float = COVER_REVEAL_REDUCED_S if UiMotion.reduce else COVER_REVEAL_S
		_bus_emit2(&"screen_cover", false, back)
		cover.lift(back)
		settings_sheet.show_erase_failed()
		erase_running = false
		return
	if not _erased:
		_on_data_erased()
	await _jar_drawn(COVER_CAP_S)
	var hold_until: int = covered_ms + int(ERASE_HOLD_MIN_S * 1000.0 * UiMotion.time_scale)
	while Time.get_ticks_msec() < hold_until:
		await get_tree().process_frame
	# The defaults now (reduce motion off), so the full 500 ms.
	var reveal: float = COVER_REVEAL_REDUCED_S if UiMotion.reduce else COVER_REVEAL_S
	_bus_emit2(&"screen_cover", false, reveal)
	cover.lift(reveal)
	erase_running = false
	onboarding.start()


## Behind the erase cover: Settings closes, every card, toast and queued event goes, the restyle from the
## default settings lands, the HUD and the bar hide and B1 is set up. M.'s note waits for the reveal.
func _on_data_erased() -> void:
	if not erase_running or _erased:
		return
	_erased = true
	sheets.close_current()
	card.dismiss(true)
	toast.dismiss()
	presenter.queue.clear()
	presenter.shown_uid = 0
	_nudge_uid = 0
	_prompt_uid = 0
	_prompt_lines = []
	_time_lapse_done = false
	var store: SettingsStore = session.get_settings() if session != null else null
	if store != null:
		settings = store
	apply_settings()
	if session != null:
		apply_snapshot(session.get_snapshot())
		onboarding.prepare()


## AC-35.3 (debug builds with a renderer): the safe areas and the plate and bar edges in points, once per change.
func _log_layout() -> void:
	if not OS.is_debug_build() or DisplayServer.get_name() == "headless" or not is_inside_tree():
		return
	var line: String = "[layout] ui: screen %.0fx%.0f pt, safe top %.0f bottom %.0f, plate top %.0f bottom %.0f, bar top %.0f bottom %.0f" % [
		size.x, size.y, _insets.top, _insets.bottom, _insets.hud_top(), hud.plate_bottom(), hud.bar_top(),
		hud.bar_top() + Hud.BAR_HEIGHT]
	if line != _layout_line:
		_layout_line = line
		print(line)


# ------------------------------------------------------------------ test and driver seams
func apply_snapshot(snapshot: StarterSnapshot) -> void:
	if onboarding != null and onboarding.demo_running:
		return
	if hud_held:
		_held_snapshot = snapshot
		return
	hud.set_snapshot(snapshot)
	hud.set_hint_override(_forecast_hint(snapshot))
	_sync_share_button()
	# No "new" dots during the tour or in the unnamed and empty variants (ux §4, §14.4).
	var touring: bool = onboarding != null and onboarding.active
	hud.status_pill.show_new_dot = _is_state_new(snapshot.state) and not touring and hud.variant == &"normal"
	if card.is_shown() and card.kind == &"explainer":
		_show_explainer()
	elif card.is_shown() and card.kind == &"readings":
		_show_readings()


## Holds the HUD's name, pill, hint and info line at what they show now (true), or lands the latest snapshot
## that waited (false). The pill turns freshly_fed and the weight changes together, at the settle (ux §22.1).
func hold_hud(on: bool) -> void:
	hud_held = on
	if on or _held_snapshot == null:
		return
	var snap: StarterSnapshot = _held_snapshot
	_held_snapshot = null
	apply_snapshot(snap)


func set_insets_override(insets: SafeInsets) -> void:
	_insets_override = insets
	_relayout()


## Applies a text step (1.0, 1.25 or 1.5; others snap to the nearest). The Session's step arrives here through
## Bus.text_scale_changed; tests and the layout matrix's --texts= call it directly, and nothing in this layer resets a
## step it was given (a resume no longer reapplies a stored size, D-128).
func set_text_scale(value: float) -> void:
	text_scale = TypeScale.SCALES[TypeScale.index_of(value)]
	settings_sheet.set_text_step(text_scale)
	_rebuild_theme()


func _on_text_scale_changed(step: float) -> void:
	if not is_equal_approx(step, text_scale):
		set_text_scale(step)


## At the first boot or bind only: the step the Session already read (later changes come on the Bus, so a resume
## never undoes a step it was given). Its default (1.0, what the stand-in bridge on desktop and in tests always gives)
## is where this layer starts, so only a larger step needs applying, and a step forced by a test or the layout matrix
## stays.
func _follow_session_text_step() -> void:
	if _text_step_followed:
		return
	_text_step_followed = true
	var step: float = session.text_size_step()
	if not is_equal_approx(step, TypeScale.SCALES[0]):
		_on_text_scale_changed(step)


## 0 day to 1 night. A negative value goes back to following the Session's night factor.
func set_night_blend(value: float) -> void:
	_night_override = value
	_refresh_night()


func set_reduce_motion(on: bool) -> void:
	UiMotion.reduce = on
	settings_sheet.sync_reduce_motion(on)


func insets() -> SafeInsets:
	return _insets


## The space between the HUD plate and the action bar (or the open sheet's top edge), where the camera
## frames the jar (ux-design §2).
func jar_region() -> Rect2:
	return _region


func apply_settings() -> void:
	UiMotion.reduce = settings.reduce_motion
	Toast.keep_messages = settings.keep_messages
	settings_sheet.store = settings
	settings_sheet.sync_toggles(settings)
	settings_sheet.sync_reduce_motion(settings.reduce_motion)


## The share button's state (ux §26.4): &"hidden" (no starter to share: the empty jar, before naming), &"locked"
## (moldy: the button shows its lock and a tap explains), &"waiting" (share_card() is null for another reason, such
## as a catch-up still running: dimmed, a tap does nothing) or &"enabled". The HUD's button is wave 3's.
func share_state() -> StringName:
	if session == null or not session.is_booted():
		return &"waiting"
	var snap: StarterSnapshot = session.get_snapshot()
	if snap == null or snap.empty_jar or session.is_first_run():
		return &"hidden"
	if snap.state == &"moldy":
		return &"locked"
	return &"enabled" if session.share_card() != null else &"waiting"


## Opens the share preview (ux §26.4) and answers whether it opened. Moldy shows SHARE_REASON_MOLD. Nothing opens
## while an attention sheet waits (it wins), or while another flow, sheet or mode is up.
func open_share() -> bool:
	var state: StringName = share_state()
	if state == &"locked":
		toast.show_key(&"SHARE_REASON_MOLD")
		return false
	if state != &"enabled" or not is_idle() or (presenter != null and presenter.has_attention()):
		return false
	open_sheet(&"share")
	return sheets.current_id() == &"share"


func open_sheet(sheet_id: StringName) -> void:
	if sheet_id == &"feed":
		# 6D: there is no feed sheet; every "feed now" opens the counter (ux §25.2).
		open_counter()
		return
	card.dismiss()
	toast.dismiss()
	sheets.open(sheet_id)


# ------------------------------------------------------------------ layout
func _relayout() -> void:
	if not is_node_ready():
		return
	if _insets_override != null:
		_insets = _insets_override
	else:
		_insets = SafeInsets.from_display(get_window().content_scale_factor)
	hud.apply_insets(_insets)
	sheets.set_insets(_insets)
	_place_overlays()
	_log_layout.call_deferred()


func _place_overlays() -> void:
	if not is_node_ready():
		return
	# ux §21.6: during a plate height tween the jar region and the card slot use the plate's end height (one
	# jar_region_changed per change), while the toast slot follows the plate's live edge every frame.
	var top: float = hud.plate_bottom()
	var live: float = hud.plate_live_bottom()
	var bottom: float = hud.bar_top()
	toast_slot.set_anchors_preset(Control.PRESET_TOP_WIDE)
	toast_slot.offset_left = _insets.gutter_left()
	toast_slot.offset_right = -_insets.gutter_right()
	toast_slot.offset_top = live + TOAST_GAP
	toast_slot.offset_bottom = live + TOAST_GAP
	card_slot.set_anchors_preset(Control.PRESET_TOP_WIDE)
	card_slot.offset_left = _insets.gutter_left()
	card_slot.offset_right = -_insets.gutter_right()
	card_slot.offset_top = top + CARD_GAP
	card_slot.offset_bottom = bottom - CARD_GAP
	skip_pill.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	# The preset keeps the old left and right edges. Both at the center, the button grows to each side from there.
	skip_pill.offset_left = 0.0
	skip_pill.offset_right = 0.0
	skip_pill.offset_bottom = -(size.y - bottom) - CARD_GAP
	skip_pill.offset_top = skip_pill.offset_bottom - skip_pill.custom_minimum_size.y
	skip_pill.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_base_region = Rect2(Vector2(0.0, top), Vector2(size.x, maxf(bottom - top, 0.0)))
	_emit_main_region()


## The region the camera frames to now: the open sheet's band, else the hold region while the jar is lifted,
## else the main screen's band between the plate and the bar.
func _emit_main_region() -> void:
	if sheets.has_open_sheet():
		_emit_sheet_region(sheets.current_id())
	elif hand_feeding():
		_emit_region(hand_region())
	elif _hold_region_on:
		_emit_region(hold_region())
	else:
		_emit_region(_base_region)


## The main screen's jar region, between the plate and the bar: the one sent with no sheet open and the jar on
## the counter.
func main_region() -> Rect2:
	return _base_region


## ux §23.2 and architecture §15.5: from safe top + 8 (the plate is tucked) down to the hold bar's top, which
## is the action bar's plate.
func hold_region() -> Rect2:
	var top: float = _insets.hud_top()
	return Rect2(Vector2(0.0, top), Vector2(size.x, maxf(hud.bar_top() - top, 0.0)))


func _emit_region(region: Rect2) -> void:
	if region != _region:
		_region = region
		_bus_emit(&"jar_region_changed", region)


# ------------------------------------------------------------------ theme
func _rebuild_theme() -> void:
	var t: Theme = theme
	if t == null:
		return
	t.merge_with(ThemeBuilder.build(palette, text_scale))


## D-043 and D-049: the palette follows Session.get_night_factor(), the same curve the lights use.
func _refresh_night() -> void:
	var blend: float = _night_override
	if blend < 0.0:
		blend = session.get_night_factor() if session != null and session.is_booted() else 0.0
	if is_equal_approx(blend, palette.night):
		return
	palette = UiPalette.new(blend)
	_rebuild_theme()


# ------------------------------------------------------------------ actions and sheets
func _on_action(action_id: StringName) -> void:
	if feed_running or smell_running:
		return
	if not onboarding.allows(action_id):
		return
	onboarding.on_action(action_id)
	_dismiss_card_on_action()
	if action_id == &"smell":
		start_smell()
	elif action_id == &"feed":
		open_counter()
	elif SHEET_FOR_ACTION.has(action_id):
		open_sheet(SHEET_FOR_ACTION[action_id])


## D-043: a locked button shows its reason. Smell shows the "Best not" card, the others a toast.
func _on_locked(action_id: StringName, reason_key: StringName) -> void:
	if action_id == &"feed" and hand_flow != null:
		# A locked Feed opens no counter: the refusal reads the same as open_counter()'s (QA's seam).
		hand_flow.last_refusal = reason_key
	if action_id == &"smell" and reason_key != Hud.EMPTY_REASON:
		card.present(&"smell", tr(&"SMELL_MOLDY_TITLE"), tr(&"SMELL_MOLDY_BODY"), "", [], true, CARD_HOLD_S)
	else:
		toast.show_key(reason_key)


func _dismiss_card_on_action() -> void:
	if card.is_shown() and card.dismissable:
		card.dismiss()


func _on_card_dismissed(kind: StringName) -> void:
	if kind == &"explainer":
		_explainer_focus = false
		_bus_emit(&"camera_focus_released")
	elif kind == &"nudge":
		# A swipe or tap away counts as "Later" (ux §12).
		_ack_nudge(&"dismiss")


## D-062 and ux §3: the HUD plate tucks away while any sheet is open, and the jar band runs from safe top + 8
## to the sheet's top edge. Re-sent on every open, close and resize (a fit sheet growing).
func _on_sheet_opened(sheet_id: StringName) -> void:
	hud.set_open_action(sheet_id if SHEET_FOR_ACTION.values().has(sheet_id) else &"")
	hud.set_tucked(true)
	_bus_emit(&"sheet_opened", sheet_id)
	_emit_sheet_region(sheet_id)
	_sync_hold_allowed()


func _on_sheet_closed(sheet_id: StringName) -> void:
	if not sheets.has_open_sheet():
		hud.set_open_action(&"")
		# A held jar keeps the plate tucked (ux §23.2), and so does a hand feed (ux §24.3). Normally no sheet can
		# open while either runs.
		if jar_state == &"on_counter" and not hand_feeding():
			hud.set_tucked(false)
		_emit_main_region()
	_bus_emit(&"sheet_closed", sheet_id)
	_sync_hold_allowed()


func _on_sheet_height_changed(sheet_id: StringName) -> void:
	if sheets.current_id() == sheet_id:
		_emit_sheet_region(sheet_id)


## The band between safe top + 8 (the HUD is tucked) and the open sheet's top edge. An opaque full sheet
## covers the jar: the region is sent with zero height, so the view can hide World (AC-23.3, the UI half).
func _emit_sheet_region(sheet_id: StringName) -> void:
	var s: Sheet = sheets.sheet(sheet_id)
	if s == null:
		return
	if s.height_kind == Sheet.Height.FULL:
		_emit_region(Rect2(Vector2(0.0, s.band_top()), Vector2(size.x, 0.0)))
		return
	var top: float = s.band_top()
	_emit_region(Rect2(Vector2(0.0, top), Vector2(size.x, maxf(s.open_top() - top, 0.0))))


# ------------------------------------------------------------------ status explainer
## D-062: the forecast replaces the status hint while freshly_fed, developing or active, with the short
## FORECAST_HINT key (34 max, {window} words, no digits).
const FORECAST_HINT_STATES: Array[StringName] = [&"freshly_fed", &"developing", &"active"]


func _forecast_hint(snapshot: StarterSnapshot) -> String:
	if session == null or not session.is_booted() or not FORECAST_HINT_STATES.has(snapshot.state):
		return ""
	var window: StringName = session.get_forecast_window_key()
	return session.format_text(&"FORECAST_HINT", {"window": String(window)}) if window != &"" else ""


## AC-08.7: the pill's "new" dot, the first time a state shows, until tapped, from the Session's saved
## seen-state record (per player, so a restart doesn't bring it back).
func _is_state_new(state_id: StringName) -> bool:
	return session != null and session.is_state_new(state_id)


func _on_status_pressed() -> void:
	# The HUD already hid the dot on tap; the Session records it so it never comes back for this state.
	if _is_state_new(hud.status_pill.state_id):
		session.mark_state_seen(hud.status_pill.state_id)
	if card.is_shown() and card.kind == &"explainer":
		card.dismiss()
		return
	_show_explainer()


func _show_explainer() -> void:
	var snap: StarterSnapshot = hud.snapshot
	if snap == null:
		return
	var show_me := SdButton.new(&"STATUS_SHOW_ME_BTN", SdButton.Variant.TEXT)
	show_me.name = "ShowMe"
	show_me.pressed.connect(func() -> void:
		_explainer_focus = true
		_bus_emit(&"camera_focus_requested", StatusStyle.show_me_target(snap.state)))
	var body: String = tr(Keys.status_tap(snap.state, snap.dormant_cause))
	var forecast: String = ""
	if session != null and session.is_booted():
		var window: StringName = session.get_forecast_window_key()
		if window != &"":
			forecast = session.format_text(&"FORECAST_LINE", {"window": String(window)})
	card.present(&"explainer", tr(Keys.status_word(snap.state, snap.dormant_cause)), body, forecast, [show_me])


# ------------------------------------------------------------------ readings card (ux 6A, D-092)
## The labels of the readings card's three rows, in order: place, age, weight.
const READINGS_LABELS: Array[StringName] = [&"READINGS_PLACE_LABEL", &"READINGS_AGE_LABEL", &"READINGS_WEIGHT_LABEL"]


## A tap on the name block opens the readings card, a second tap closes it, like the pill's explainer.
func _on_readings_pressed() -> void:
	if card.is_shown() and card.kind == &"readings":
		card.dismiss()
		return
	_show_readings()


## The starter's name over the three readings in full (the line may have dropped the weight to fit), then
## the note. The same values the line shows, held during a feed like the line (rule 2).
func _show_readings() -> void:
	var snap: StarterSnapshot = hud.snapshot
	if snap == null or hud.variant != &"normal":
		if card.is_shown() and card.kind == &"readings":
			card.dismiss()
		return
	var args: Dictionary = hud.reading_args()
	var values: Array[String] = [Keys.format(&"INFO_PLACE", args), Keys.format(&"INFO_AGE", args),
		Keys.format(&"INFO_WEIGHT", args)]
	var rows: Array[PackedStringArray] = []
	for i: int in READINGS_LABELS.size():
		rows.append(PackedStringArray([tr(READINGS_LABELS[i]), values[i]]))
	# game-copy §3.7: the trend note joins only while the starter catches up with its place (D-091).
	var note: String = tr(&"READINGS_NOTE")
	if not String(args.get("trend", "")).is_empty():
		note += "\n" + tr(&"READINGS_TREND_NOTE")
	if card.is_shown() and card.kind == &"readings":
		# ux §22.2: an open card follows state_changed live, with the line's crossfade.
		card.title_label.text = snap.name
		card.extra_label.text = note
		card.crossfade_rows(rows, Hud.INFO_FADE_REDUCED_S if UiMotion.reduce else Hud.INFO_FADE_S)
		return
	card.present(&"readings", snap.name, "", note)
	card.set_rows(rows)


# ------------------------------------------------------------------ smell moment (ux §9)
## The smell moment, then the card. The card's text comes from the sim's readout (CLAUDE.md rule 2).
func start_smell() -> void:
	if smell_running or session == null:
		return
	var result: ActionResult = session.apply(SmellAction.new())
	if not result.ok:
		_on_locked(&"smell", result.reason_key)
		return
	var readout: SmellReadout = result.readout as SmellReadout
	smell_running = true
	_bus_emit(&"smell_moment_started")
	var dim: Tween = create_tween()
	dim.tween_property(hud, "modulate:a", SMELL_HUD_DIM, 0.2)
	await _sleep(SMELL_REDUCED_S if UiMotion.reduce else SMELL_S)
	var back: Tween = create_tween()
	back.tween_property(hud, "modulate:a", 1.0, 0.2)
	_bus_emit(&"smell_moment_finished")
	smell_running = false
	var h: PlayerHistory = session.get_history()
	var primary: StringName = readout.primary if readout != null else &""
	var seen: int = h.seen_counts.get(StringName("smell.%s" % primary), 1)
	var text: SmellCardText = SmellCardText.build(readout if readout != null else SmellReadout.new(),
		false, h.real_feeds, seen)
	_present_smell(text, seen <= 1 and primary != &"")
	smell_finished.emit(text)


func _present_smell(text: SmellCardText, first_time: bool) -> void:
	var body: String = tr(text.body_key)
	if text.note_key != &"":
		body += " " + session.format_text(text.note_key, text.note_args)
	if text.try_inspect_line:
		body += "\n" + tr(&"SMELL_TRY_INSPECT")
	var meaning: String = tr(text.meaning_key) if text.meaning_key != &"" and not text.meaning_hidden else ""
	var buttons: Array[Button] = []
	if text.meaning_key != &"" and text.meaning_hidden:
		# AC-07.5: after 3 appearances the meaning is one tap away.
		var why := SdButton.new(&"SMELL_MEANING_BTN", SdButton.Variant.TEXT)
		why.name = "ShowMeaning"
		var key: StringName = text.meaning_key
		why.pressed.connect(func() -> void:
			card.extra_label.text = tr(key)
			card.extra_label.visible = true
			why.visible = false)
		buttons.append(why)
	if text.inspect_button:
		# D-060: Smell then Inspect is 2 taps to the surface result (ux §9).
		var look := SdButton.new(&"SMELL_TRY_INSPECT_BTN", SdButton.Variant.TEXT)
		look.name = "TryInspect"
		look.pressed.connect(func() -> void:
			card.dismiss(true)
			inspect_sheet.open_to(&"surface"))
		buttons.append(look)
	# During the tour the card waits for the player (ux §14.4 B3: no auto-hide).
	var hold: float = 0.0 if onboarding.active else CARD_HOLD_S
	card.present(&"smell", tr(text.title_key), body, meaning, buttons, true, hold,
		tr(&"SMELL_NEW_RIBBON") if first_time else "")


# ------------------------------------------------------------------ the feed's ending (ux §25.9)
## The result card (ux §25.9): the forecast for the grams fed, then how its timing compares with last time
## (Session.feed_compare(), D-116), then one thing to expect. At most 3 copy lines.
## The result card (ux §25.9, Phase 8 §26.9): the body (the forecast, or the fridge or crumb line), then up to two
## extra lines in this order: the spill forecast, the timing comparison, what to expect. The spill line shows only with
## a forecast body (FeedPreview.spill_forecast_key is empty otherwise). Over 3 lines, the comparison drops first.
func _present_feed_result(preview: FeedPreview, d: JarDraft = null) -> void:
	var notes: Array[StringName] = []
	if d != null:
		notes = d.notes()
	var lines: PackedStringArray = result_lines(preview, notes)
	var body: String = lines[0] if lines.size() > 0 else ""
	var extra: String = "\n".join(lines.slice(1)) if lines.size() > 1 else ""
	card.present(&"feed_result", tr(&"FEED_DONE_TITLE"), body, extra, [], true, CARD_HOLD_S)


## The result card's lines for a feed's preview and its JarDraft notes, at most RESULT_MAX_LINES.
func result_lines(preview: FeedPreview, notes: Array[StringName]) -> PackedStringArray:
	var lines := PackedStringArray()
	if preview != null and preview.window_key != &"":
		lines.append(session.format_text(&"FORECAST_LINE", {"window": String(preview.window_key)}))
	elif preview != null and preview.fit_key != &"":
		lines.append(tr(preview.fit_key))
	var spill: String = ""
	if preview != null and preview.spill_forecast_key != &"":
		spill = tr(preview.spill_forecast_key)
	var compare: String = _compare_line()
	var expect: StringName = expect_key(notes)
	var expect_line: String = tr(expect) if expect != &"" else ""
	var extras: Array[String] = []
	for line: String in [spill, compare, expect_line]:
		if line != "":
			extras.append(line)
	if lines.size() + extras.size() > RESULT_MAX_LINES and compare != "":
		extras.erase(compare)
	lines.append_array(PackedStringArray(extras))
	while lines.size() > RESULT_MAX_LINES:
		lines.remove_at(lines.size() - 1)
	return lines


## The result card's copy lines at most (ux §25.9).
const RESULT_MAX_LINES: int = 3
## FEED_EXPECT_* by FeedLimits note, in the order one is picked: dry first, then the size, then the hydration.
const EXPECT_ORDER: Array[StringName] = [
	FeedLimits.NOTE_DRY, FeedLimits.NOTE_SMALL_FEED, FeedLimits.NOTE_BIG_FEED, FeedLimits.NOTE_STIFF,
	FeedLimits.NOTE_RUNNY,
]


## The one FEED_EXPECT_* key for a feed's notes, or &"".
static func expect_key(notes: Array[StringName]) -> StringName:
	for n: StringName in EXPECT_ORDER:
		if notes.has(n):
			return StringName("FEED_EXPECT_%s" % String(n).to_upper())
	return &""


## FEED_COMPARE_* from the Session (D-116), or "" (no history).
func _compare_line() -> String:
	if session == null:
		return ""
	var c: Dictionary = session.feed_compare()
	var key: StringName = StringName(str(c.get("key", "")))
	if key == &"":
		return ""
	return session.format_text(key, {"hours": int(c.get("hours", 0))})


## Waits `seconds` (scaled like every UI time).
func _sleep(seconds: float) -> void:
	var end_ms: int = Time.get_ticks_msec() + int(seconds * UiMotion.time_scale * 1000.0)
	while Time.get_ticks_msec() < end_ms:
		await get_tree().process_frame


## The feed's settle beat, sent at most once per feed (D-083): feed_moment(&"settle"). No Bus.feedback here (D-120:
## the view's settle carries its own sound and haptic).
func _settle_feed() -> void:
	if _feed_settled:
		return
	_feed_settled = true
	_bus_emit(&"feed_moment", &"settle")
	hold_hud(false)


## The Skip pill (FEED_SKIP_ANIM_BTN) skips the B6 demo or asks the view to end the time-lapse (it then sends
## time_lapse_finished). The counter's Skip is its own pill (ux §25.6).
func _on_skip() -> void:
	if onboarding.demo_running:
		onboarding.skip_demo()
	elif return_running:
		# The view ends playback and then sends time_lapse_finished; the away card waits for that.
		_bus_emit(&"time_lapse_skip_requested")


# ------------------------------------------------------------------ settings
func _on_reduce_motion_toggled(on: bool) -> void:
	settings.reduce_motion = on
	_save_settings()
	set_reduce_motion(on)


func _on_setting_toggled(setting: StringName, on: bool) -> void:
	match setting:
		&"haptics":
			settings.haptics = on
		&"keep_messages":
			settings.keep_messages = on
			Toast.keep_messages = on
		&"show_time_lapse":
			settings.show_time_lapse = on
	_save_settings()


## Saves the first-time flags the overlays set (the hold coach's), the same way the settings sheet does.
func save_settings() -> void:
	_save_settings()


## Through Session.save_settings(), which also emits Bus.settings_changed for the view.
func _save_settings() -> void:
	if session != null and session.get_settings() == settings:
		session.save_settings()
	elif settings.path != "":
		settings.save_settings()


func _bus_emit2(signal_name: StringName, a: Variant, b: Variant) -> void:
	var bus: Node = get_node_or_null(^"/root/Bus")
	if bus != null and bus.has_signal(signal_name):
		bus.emit_signal(signal_name, a, b)


func _bus_emit(signal_name: StringName, arg: Variant = null) -> void:
	var bus: Node = get_node_or_null(^"/root/Bus")
	if bus == null or not bus.has_signal(signal_name):
		return
	if arg == null:
		bus.emit_signal(signal_name)
	else:
		bus.emit_signal(signal_name, arg)


# ------------------------------------------------------------------ 6B: hold the jar (ux §23, architecture §15)
## True when the jar may be lifted (Bus.jar_hold_allowed; D-099: the lid gestures follow it too). False before
## the Session is ready, and while the tour, a sheet, the smell moment, the feed sequence (from Mix to the
## settle), the return flow, the launch or erase cover, or the explainer's "Show me" camera preset owns the
## screen. Other cards don't block: a dismissable one goes on the first tap, and a moldy or empty jar can be
## held with its card up (mechanics §13).
func hold_allowed() -> bool:
	if session == null or not session.is_booted() or session.is_catching_up():
		return false
	if not is_idle() or erase_running or launch_holding or hud_held:
		return false
	return not (_explainer_focus and card.is_shown() and card.kind == &"explainer")


## Sends Bus.jar_hold_allowed when the answer changes. Checked every frame, and at once where order matters.
func _sync_hold_allowed() -> void:
	var now: int = 1 if hold_allowed() else 0
	if now == _hold_allowed_sent:
		return
	_hold_allowed_sent = now
	_bus_emit(&"jar_hold_allowed", now == 1)


## The view's jar state (ux §23.2 and §23.4). Lifting or held: the hold bar crossfades in on the bar's plate,
## the plate tucks, the region becomes the hold region and the card waits out of sight. Setting down: the
## buttons go inert and the camera gets the main screen's region back, so it eases home during the set-down.
## On the counter: the action bar, the plate and the card come back.
func _on_jar_hold_changed(state: StringName) -> void:
	var was: StringName = jar_state
	jar_state = state
	match state:
		&"on_counter":
			_hold_release_sent = false
			hud.hold_bar.active = true
			hud.set_holding(false)
			card_slot.visible = true
			if not sheets.has_open_sheet():
				hud.set_tucked(false)
			_hold_region_on = false
			_emit_main_region()
		&"setting_down":
			hud.hold_bar.active = false
			_hold_region_on = false
			_emit_main_region()
		_:
			if was == &"on_counter":
				hud.hold_bar.reset_zoom()
			hud.hold_bar.active = true
			hud.set_holding(true)
			hud.set_tucked(true)
			card_slot.visible = false
			_hold_region_on = true
			_emit_main_region()
	_refresh_lid_pill()
	hold_changed.emit(state)


func _on_hold_zoom_changed(can_zoom_in: bool, can_zoom_out: bool) -> void:
	hud.hold_bar.set_zoom_limits(can_zoom_in, can_zoom_out)


func _on_lid_changed(state: StringName, _cause: StringName) -> void:
	lid_state = state
	_refresh_lid_pill()


## ux §23.6: "Put lid on" shows while the lid isn't on, with the jar on the counter, no card up and the main
## screen free (the same rule as holding), so it never offers a close the view would refuse mid-moment.
func _refresh_lid_pill() -> void:
	var show: bool = lid_state != &"on" and jar_state == &"on_counter" and not card.is_shown() and hold_allowed()
	if hud.lid_pill.visible != show:
		hud.lid_pill.visible = show


## Inspect's "Pick it up" (ux §23.2, architecture §15.6): the sheet closes (Bus.sheet_closed), holding is
## allowed again, then the lift is asked for, all in this frame.
func _on_pick_it_up() -> void:
	if sheets.current_id() == &"inspect":
		inspect_sheet.close()
	_sync_hold_allowed()
	if hold_allowed():
		_bus_emit(&"jar_hold_requested", true)


## ux §23.5: an attention event waits for the jar. Ask once for the put back.
func _on_hold_release_needed() -> void:
	if _hold_release_sent:
		return
	_hold_release_sent = true
	_bus_emit(&"jar_hold_requested", false)


## ux §23.6 and mechanics §14: when moldy begins with the lid off, the view closes it first, and mold_found
## waits for lid_changed(&"on"), at most MOLD_LID_WAIT_MAX_S. With the lid on it shows at once, as before.
func _event_waits(e: SimEvent) -> bool:
	if e.id != &"mold_found" or lid_state == &"on":
		_mold_wait_ms = -1
		return false
	var now: int = Time.get_ticks_msec()
	if _mold_wait_ms < 0:
		_mold_wait_ms = now
	return now - _mold_wait_ms < int(MOLD_LID_WAIT_MAX_S * 1000.0 * UiMotion.time_scale)


# ------------------------------------------------------------------ 6D: free feeding (ux §25, architecture §17)
func _setup_hand_feed() -> void:
	hand_flow = HandFeedFlow.new()
	hand_flow.name = "HandFeedFlow"
	add_child(hand_flow)
	counter = CounterControls.new()
	add_child(counter)
	# Under the sheets and the overlays' coach marks, over the HUD.
	move_child(counter, sheets.get_index())
	counter.bind(hand_flow)
	counter.close_pressed.connect(func() -> void: hand_flow.cancel())
	hand_flow.ended.connect(_on_hand_feed_ended)
	var qa_point: StringName = session_qa_hand_feed() if OS.is_debug_build() else &""
	if qa_point != &"":
		hand_flow.qa_lines = true
		var qa := HandFeedQa.new()
		qa.name = "HandFeedQa"
		qa.ui = self
		qa.target = qa_point
		add_child(qa)
		(func() -> void:
			qa.answer_lid = _world() == null
			qa.run()).call_deferred()


## QA's seam (HF-07b): the HandFeedFlow node, there whether or not a feed is open.
func hand_feed_flow() -> HandFeedFlow:
	return hand_flow


## A feed is open at the counter (or opening in this frame).
func hand_feeding() -> bool:
	return _hand_starting or (hand_flow != null and hand_flow.is_active())


## ux §25.3: the free region, under a 3-line live plate and over the pill row. Sent once at the entry.
func hand_region() -> Rect2:
	return counter.free_region()


## The --qa-hand-feed point, or &"" (Session's dev flag; debug builds only).
func session_qa_hand_feed() -> StringName:
	var s: GameSession = get_node_or_null(^"/root/Session") as GameSession
	if s == null or not s.has_method(&"qa_hand_feed_step"):
		return &""
	return s.call(&"qa_hand_feed_step") as StringName


## Feed (ux §25.2): the counter opens at once. A refusal shows as a toast and nothing moves. Returns &"" when the
## counter opened (or already was), else the refusal's key. The tour sets hand_flow.tour before it calls this.
## T1's frame cap (Bus.frame_cap_held): the UI holds full frame rate while the counter is open and lets it go on
## every ending and when the UI leaves the tree. A Bus without the signal is skipped.
func _hold_frame_cap(held: bool) -> void:
	if _frame_cap_held == held:
		return
	var bus: Node = get_node_or_null(^"/root/Bus")
	if bus == null or not bus.has_signal(&"frame_cap_held"):
		return
	_frame_cap_held = held
	bus.emit_signal(&"frame_cap_held", &"ui", held)


func _exit_tree() -> void:
	_hold_frame_cap(false)


func open_counter() -> StringName:
	if hand_feeding():
		return &""
	if session == null or not session.is_booted() or session.is_catching_up():
		return GameSession.NOT_READY_KEY
	var d: JarDraft = session.begin_feed()
	if d == null or d.is_refused():
		var key: StringName = d.reason_key if d != null and d.reason_key != &"" else GameSession.NOT_READY_KEY
		hand_flow.last_refusal = key
		toast.show_key(key)
		return key
	_hand_starting = true
	card.dismiss(true)
	toast.dismiss()
	if sheets.has_open_sheet():
		sheets.close_current()
	hold_hud(true)
	hud.set_tucked(true)
	hud.action_bar.visible = false
	counter.apply_insets(_insets)
	_count_visit()
	counter.prop_rect = _world_method(&"prop_rect")
	hand_flow.prop_lead = _world_method(&"prop_lead_s")
	hand_flow.lid_state = lid_state
	counter.open()
	# The region first, so the view frames the counter before the props come out (ux §25.3).
	_emit_main_region()
	hand_flow.begin(d)
	_hand_starting = false
	_hold_frame_cap(true)
	counter.refresh()
	_sync_hold_allowed()
	if onboarding != null:
		onboarding.on_counter_opened(counter.visit)
	return &""


## The counter visit count (the handle says "Tap for buttons" for the first 3, and pulses the first time ever).
## SettingsStore.counter_visits when T1's store has it, else the feeds so far.
func _count_visit() -> void:
	var visits: int = 0
	if &"counter_visits" in settings:
		visits = int(settings.get(&"counter_visits")) + 1
		settings.set(&"counter_visits", visits)
		_save_settings()
	else:
		var history: PlayerHistory = session.get_history() if session != null else null
		visits = (history.real_feeds if history != null else 0) + 1
	counter.visit = visits
	counter.pulse_handle = visits == 1


## A WorldView method as a Callable (prop_rect, prop_lead_s), or an empty one without the view.
func _world_method(method: StringName) -> Callable:
	var w: Node = _world()
	return Callable(w, method) if w != null and w.has_method(method) else Callable()


## The view's World node: a sibling of this layer's scene (main.tscn), or null in a harness.
func _world() -> Node:
	var at: Node = self
	while at != null:
		var w: Node = at.get_node_or_null(^"World")
		if w != null and w != self:
			return w
		at = at.get_parent()
	return null


## A finger down at the counter keeps the frame rate up until it lifts (Bus.interaction_started, architecture §17).
func _input(event: InputEvent) -> void:
	if not hand_feeding():
		_counter_touches = 0
		return
	var touch := event as InputEventScreenTouch
	var mb := event as InputEventMouseButton
	var down: int = 0
	if touch != null:
		down = 1 if touch.pressed else -1
	elif mb != null and mb.button_index == MOUSE_BUTTON_LEFT:
		down = 1 if mb.pressed else -1
	if down == 0:
		return
	_counter_touches = maxi(_counter_touches + down, 0)
	if down > 0 and not _busy:
		_busy = true
		_busy_ping = BUSY_PING_S
		_emit_busy(&"interaction_started")


## architecture §17.6 and ux §25.9: what each ending shows. The counter goes and the bar comes back in every case.
func _on_hand_feed_ended(ending: StringName, result: ActionResult, preview: FeedPreview) -> void:
	_hold_frame_cap(false)
	counter.close()
	_counter_touches = 0
	_sync_share_button()
	var d: JarDraft = hand_flow.last_draft
	if ending == JarDraft.ENDING_APPLIED:
		var adjust: bool = d != null and d.commit_kind() == JarDraft.COMMIT_ADJUST
		feed_running = true
		_feed_settled = false
		await get_tree().create_timer(HAND_SETTLE_DELAY_S * UiMotion.time_scale).timeout
		_settle_feed()
		_restore_bar()
		feed_running = false
		if adjust:
			_present_adjust(result.journal_entry if result != null else null)
		else:
			_present_feed_result(preview, d)
		feed_sequence_finished.emit()
		return
	hold_hud(false)
	_restore_bar()
	match ending:
		JarDraft.ENDING_CANCELED:
			# Only when the jar visibly goes back (grams moved, or a stir).
			if d != null and d.commit_kind() != JarDraft.COMMIT_NONE:
				toast.show_key(&"HAND_TOAST_STOPPED")
		JarDraft.ENDING_REFUSED:
			var key: StringName = result.reason_key if result != null and result.reason_key != &"" \
				else &"HAND_TOAST_STOPPED"
			toast.show_key(key)
		JarDraft.ENDING_EXPIRED:
			# Shown after the return flow (_on_session_ready).
			_hand_expired_toast = true
		# Mold: no toast. mold_found waits for the lid (_event_waits).


## An adjust (ux §25.9): no result card, its journal line as a toast.
## The adjust's own line (ActionResult.journal_entry), never the newest journal line: the same commit can append
## unlock, lesson or stage lines after it.
func _present_adjust(e: JournalEntry) -> void:
	if e == null or session == null:
		return
	var args: Dictionary = e.data.duplicate()
	args.merge(e.args, true)
	toast.show_text(session.format_text(e.text_key, args))


func _restore_bar() -> void:
	hud.action_bar.visible = true
	if not sheets.has_open_sheet() and jar_state == &"on_counter":
		hud.set_tucked(false)
	_emit_main_region()
	_sync_hold_allowed()
