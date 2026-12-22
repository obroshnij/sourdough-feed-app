class_name HoldCoach
extends Control
## The two 6B coach marks (ux §23.7, mechanics §13). Each shows once, ever: SettingsStore.hold_invite_seen and
## hold_coach_seen (D-099), stored with the other first-time flags and reset by "Erase everything". A flag is
## set and saved as its mark shows, so a quit never brings the mark back.
## - HOLD_COACH_INVITE: after the tour, the first time the main screen is idle for 3 s (no touch, no camera
##   move, nothing queued, no card or toast) with the starter active, near_peak or at_peak. It sits in the card
##   slot above the bar with a soft ring around the jar. Any touch dismisses it and still does what it does, so
##   a double tap also lifts. It never auto-hides, but it goes when anything else takes the screen. A player
##   who lifts the jar before it shows has found the gesture, so the invite is dropped.
## - HOLD_COACH_HELD: the first time the jar is held. Above the hold bar, pointing at Put back, with a ring on
##   the bar. Any touch dismisses it, and so does the put back.
## Neither the layer nor its mark takes a touch: a press anywhere, the mark included, goes on to whatever is
## under it (the jar, a bar button) and dismisses the mark on the way (_input).

const INVITE_KEY: StringName = &"HOLD_COACH_INVITE"
const HELD_KEY: StringName = &"HOLD_COACH_HELD"
const INVITE_IDLE_S: float = 3.0
const INVITE_STATES: Array[StringName] = [&"active", &"near_peak", &"at_peak"]
const GAP: float = 12.0
## The ring around the jar, as fractions of the counter region's height. The view doesn't share its hit rect
## (t2-view), so these come from the layout matrix (Mac estimate, 2026-12-06): on the SE at 100% the jar with
## its lid spans 214.2 to 564.9 pt in the 176 to 587 pt region, 8.1 pt below its center (the same 0.853 on
## the 17 Pro at 150%). The width is the seated lid's 146 pt on the SE (ux §23.6), the jar's widest part.
const JAR_H_OF_REGION: float = 350.7 / 411.0
const JAR_W_OF_REGION: float = 146.0 / 411.0
const JAR_DROP_OF_REGION: float = 8.1 / 411.0

var ui: UiRoot = null
var coach: CoachMark = null
var spotlight: Spotlight = null
## The key on screen: INVITE_KEY, HELD_KEY or &"".
var shown_key: StringName = &""
## A Control the size of the jar's estimated rect, for the invite's ring.
var jar_ring: Control = null

var _quiet_since_ms: int = -1
## Where the mark's bottom edge sits. The mark keeps that edge as its height changes, so it never covers the bar.
var _bottom: float = 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	jar_ring = Control.new()
	jar_ring.name = "JarRing"
	jar_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(jar_ring)
	spotlight = Spotlight.new()
	spotlight.name = "HoldSpotlight"
	add_child(spotlight)
	coach = CoachMark.new()
	coach.name = "HoldCoachMark"
	add_child(coach)
	coach.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# The wrapped label first measures itself with no width (one character a line, about 1,000 pt tall), and
	# a Control grows to its minimum but never shrinks back. So the mark refits each time its minimum changes,
	# once the label has its real width too.
	coach.minimum_size_changed.connect(_fit)


## Connects to the UI once (UiRoot._ready).
func setup(root: UiRoot) -> void:
	ui = root
	ui.hold_changed.connect(_on_hold_changed)
	ui.hud.layout_changed.connect(func() -> void:
		if shown_key != &"":
			_place())
	var bus: Node = get_node_or_null(^"/root/Bus")
	if bus != null and bus.has_signal(&"interaction_started"):
		# The view's camera or jar moved (not the UI's own busy report): the screen isn't idle.
		bus.connect(&"interaction_started", func() -> void:
			if not ui.reporting_busy:
				_quiet_since_ms = -1)


func is_shown() -> bool:
	return shown_key != &""


func is_animating() -> bool:
	return coach != null and coach.is_animating()


func dismiss() -> void:
	if shown_key == &"":
		return
	shown_key = &""
	coach.dismiss()
	spotlight.point_at(null)


## Any touch, anywhere: the idle clock restarts and a shown mark goes. The event is never consumed.
func _input(event: InputEvent) -> void:
	var mb: InputEventMouseButton = event as InputEventMouseButton
	var touch: InputEventScreenTouch = event as InputEventScreenTouch
	if not ((mb != null and mb.pressed) or (touch != null and touch.pressed)):
		return
	_quiet_since_ms = -1
	dismiss()


func _process(_delta: float) -> void:
	if ui == null:
		return
	if shown_key == INVITE_KEY:
		if not _invite_possible():
			dismiss()
		return
	if shown_key != &"" or ui.settings.hold_invite_seen or not _invite_possible():
		_quiet_since_ms = -1
		return
	var now: int = Time.get_ticks_msec()
	if _quiet_since_ms < 0:
		_quiet_since_ms = now
	elif now - _quiet_since_ms >= int(INVITE_IDLE_S * 1000.0 * UiMotion.time_scale):
		_show(INVITE_KEY)


## The free main screen with the jar on the counter, after the tour, a rising starter, nothing else showing.
func _invite_possible() -> bool:
	var snap: StarterSnapshot = ui.hud.snapshot
	return snap != null and INVITE_STATES.has(snap.state) and ui.hold_allowed() and ui.jar_state == &"on_counter" \
		and not ui.card.is_shown() and not ui.toast.is_shown() and ui.presenter.queue.is_empty()


func _on_hold_changed(state: StringName) -> void:
	match state:
		&"lifting":
			if shown_key == INVITE_KEY:
				dismiss()
			if not ui.settings.hold_invite_seen:
				# They found the double tap (or Pick it up) on their own: no invite needed.
				ui.settings.hold_invite_seen = true
				ui.save_settings()
		&"held":
			if shown_key == &"" and not ui.settings.hold_coach_seen:
				_show(HELD_KEY)
		_:
			if shown_key == HELD_KEY:
				dismiss()


func _show(key: StringName) -> void:
	shown_key = key
	if key == INVITE_KEY:
		ui.settings.hold_invite_seen = true
	else:
		ui.settings.hold_coach_seen = true
	ui.save_settings()
	coach.present(tr(key), false)
	_place()
	spotlight.point_at(jar_ring if key == INVITE_KEY else ui.hud.action_bar)


## The invite in the card slot above the bar (no pointer: the ring shows the jar); the held mark above the hold
## bar, pointing at Put back.
func _place() -> void:
	var region: Rect2 = ui.main_region()
	var jar := Vector2(region.size.y * JAR_W_OF_REGION, region.size.y * JAR_H_OF_REGION)
	var center: Vector2 = region.get_center() + Vector2(0.0, region.size.y * JAR_DROP_OF_REGION)
	jar_ring.position = center - jar * 0.5 - global_position
	jar_ring.size = jar
	var w: float = minf(CoachMark.MAX_W, size.x - 32.0)
	var x: float = (size.x - w) * 0.5
	var held: bool = shown_key == HELD_KEY
	_bottom = ui.hud.bar_top() - global_position.y - GAP - (CoachMark.POINTER if held else 0.0)
	coach.pointer_dir = 1 if held else 0
	if held:
		var put_back: Control = ui.hud.hold_bar.button(&"put_back")
		coach.pointer_x = put_back.get_global_rect().get_center().x - global_position.x - x
	coach.custom_minimum_size = Vector2(w, 0.0)
	coach.position.x = x
	_fit()
	_fit.call_deferred()
	coach.queue_redraw()


## Shrinks or grows the mark to its text (a size under the minimum clamps to it), its bottom edge kept.
func _fit() -> void:
	if not coach.visible:
		return
	coach.size = Vector2(coach.custom_minimum_size.x, 0.0)
	coach.position.y = _bottom - coach.size.y
