class_name ScreenCover
extends ColorRect
## The full-screen cover (ux-design §21.11 launch, §21.2 erase): `launch_bg` (UiPalette) over everything, with no
## text, so it reads as a fresh launch. It takes every touch (STOP) while it is up or fading in, and none
## (IGNORE) from the moment it starts to lift, so the jar is live during the reveal. Its owner (UiRoot) keeps
## it the last child, on top of the sheets, cards and coach marks.

signal covered()
signal reveal_started()
signal revealed()

var _tween: Tween = null
var _lifting: bool = false


func _init() -> void:
	name = "ScreenCover"
	color = UiPalette.LAUNCH_BG
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


## Up at once, fully opaque (the launch cover, from the first frame).
func hold_now() -> void:
	_kill()
	_lifting = false
	_bring_up()
	modulate.a = 1.0
	covered.emit()


## Fades in over `secs` (SINE, EASE_IN_OUT). Touches stop from the first frame. Await `covered`.
func fade_in(secs: float) -> void:
	_kill()
	_lifting = false
	var from: float = modulate.a if visible else 0.0
	_bring_up()
	modulate.a = from
	if secs <= 0.0:
		modulate.a = 1.0
		covered.emit.call_deferred()
		return
	_tween = create_tween()
	_tween.tween_property(self, "modulate:a", 1.0, secs * UiMotion.time_scale) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_callback(func() -> void: covered.emit())


## Lifts over `secs` (CUBIC, EASE_OUT). Touches pass through at once. Await `revealed`.
func lift(secs: float) -> void:
	if not visible:
		return
	_kill()
	_lifting = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	reveal_started.emit()
	if secs <= 0.0:
		_end_lift()
		return
	_tween = create_tween()
	_tween.tween_property(self, "modulate:a", 0.0, secs * UiMotion.time_scale) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_callback(_end_lift)


## Up and not lifting: it holds the screen.
func is_holding() -> bool:
	return visible and not _lifting


func is_animating() -> bool:
	return _tween != null and _tween.is_running()


func _bring_up() -> void:
	var parent: Node = get_parent()
	if parent != null:
		parent.move_child(self, parent.get_child_count() - 1)
	visible = true
	mouse_filter = Control.MOUSE_FILTER_STOP


func _end_lift() -> void:
	_lifting = false
	visible = false
	modulate.a = 1.0
	revealed.emit()


func _kill() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = null
