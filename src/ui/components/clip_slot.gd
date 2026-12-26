class_name ClipSlot
extends Container
## A slot for one row whose height can ease (ux-design §21.6, the HUD plate; also the alert row's button,
## §21.5). The row is laid out at its own minimum height, full width, `gap` below the slot's top, so text is
## shaped at its final width from the first frame and never re-wraps mid-tween. The slot reports its height
## to the parent container, so a PanelContainer around it follows each frame.
## - `present` false closes the slot to 0 (then hides it); true opens it to gap + the row's height.
## - With `animate` on, every change of target (present, gap, or the row's own height, such as a hint that
##   gains a line) eases over 280 ms, cubic out, from the live height. A leaving row's content fades out over
##   the first 100 ms (cubic in); an entering row's fades in from 120 to 280 ms (cubic out). With `animate`
##   off, the slot takes its end height at once.
## - While it eases, the slot clips its row, so nothing draws outside it. At rest it doesn't clip, so focus
##   rings and the pill's glow aren't cut off.

## A tween started; `target` is the height the slot will end at.
signal retargeted(target: float)
## The running tween ended (not sent when it was replaced by a new one).
signal settled()

const TWEEN_S: float = 0.28
const LEAVE_FADE_S: float = 0.10
const ENTER_FADE_FROM_S: float = 0.12

var animate: bool = false
## Space above the row, inside the slot (the row gap of the box it sits in).
var gap: float = 0.0:
	set(v):
		if is_equal_approx(gap, v):
			return
		gap = v
		_retarget()
var present: bool = true:
	set(v):
		if present == v:
			return
		present = v
		_retarget(true)
## Overrides the tween length (seconds at time scale 1). Zero or less: TWEEN_S.
var tween_s: float = 0.0
## Tests only: every new height or fade tween starts paused and moves only by step(), so the ease is sampled in
## its own time and a busy machine's long frames can't skip part of it (test_phase5_hud). Never set in the game.
static var manual_steps: bool = false

## The height reported while a tween runs; negative means "the natural height".
var _shown: float = -1.0
var _target: float = 0.0
var _tween: Tween = null
var _fade: Tween = null
var _row: Control = null


func _init(row: Control = null, start_gap: float = 0.0) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	gap = start_gap
	if row != null:
		add_child(row)


func _ready() -> void:
	_target = target_height()


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_SORT_CHILDREN:
			var r: Control = row()
			if r != null:
				fit_child_in_rect(r, Rect2(0.0, gap, size.x, r.get_combined_minimum_size().y))
		NOTIFICATION_CHILD_ORDER_CHANGED:
			_bind_row()


## The slot's row (its first Control child).
func row() -> Control:
	for child: Node in get_children():
		var c: Control = child as Control
		if c != null:
			return c
	return null


## The height the slot will rest at: the gap plus the row, or 0 when the row isn't present.
func target_height() -> float:
	if not present:
		return 0.0
	var r: Control = row()
	return gap + (r.get_combined_minimum_size().y if r != null else 0.0)


## The height the slot reports now (during a tween, the live height).
func live_height() -> float:
	return _shown if _shown >= 0.0 else (target_height() if visible else 0.0)


func is_animating() -> bool:
	if _tween == null or not _tween.is_valid():
		return false
	# A held tween (manual_steps) isn't running between steps; it has ended once _end() put _shown back.
	return _tween.is_running() or (manual_steps and _shown >= 0.0)


## Tests only (manual_steps): moves this slot's height tween, then its fade, by `secs`, in the order the tree
## processes them.
func step(secs: float) -> void:
	for t: Tween in [_tween, _fade]:
		if t != null and t.is_valid():
			t.custom_step(secs)


## Takes the row's new height now, for a row whose content changed this frame (U5: the chips giving way to a line),
## instead of at the row's deferred minimum_size_changed. Nothing happens when the height is the same.
func refresh() -> void:
	_retarget()


## Jumps a running tween to its end state (a sheet opened mid-tween, ux §21.6 "Interruptions").
func finish_now() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	if _fade != null and _fade.is_valid():
		_fade.kill()
	_end()


func _get_minimum_size() -> Vector2:
	var r: Control = row()
	var w: float = r.get_combined_minimum_size().x if r != null else 0.0
	return Vector2(w, _shown if _shown >= 0.0 else target_height())


func _bind_row() -> void:
	var r: Control = row()
	if r == _row:
		return
	if _row != null and is_instance_valid(_row) and _row.minimum_size_changed.is_connected(_on_row_resized):
		_row.minimum_size_changed.disconnect(_on_row_resized)
	_row = r
	if _row != null:
		_row.minimum_size_changed.connect(_on_row_resized)


func _on_row_resized() -> void:
	_retarget()


## Starts a tween to the new target, or takes it at once. `content_changed` is true when the row enters or
## leaves (its content fades), false when only its height changes.
func _retarget(content_changed: bool = false) -> void:
	var t: float = target_height()
	var tweening: bool = is_animating()
	if absf(t - _target) < 0.5 and not content_changed:
		if not tweening:
			update_minimum_size()
		return
	var from: float = live_height() if tweening else (_target if visible else 0.0)
	_target = t
	var host: CanvasItem = get_parent() as CanvasItem
	if not animate or host == null or not host.is_visible_in_tree():
		finish_now()
		return
	if _tween != null and _tween.is_valid():
		_tween.kill()
	visible = true
	clip_contents = true
	_shown = maxf(from, 0.0)
	update_minimum_size()
	var secs: float = (tween_s if tween_s > 0.0 else TWEEN_S) * UiMotion.time_scale
	_tween = create_tween()
	_tween.tween_method(_set_shown, _shown, t, secs).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_callback(func() -> void:
		_end()
		settled.emit())
	if manual_steps:
		_tween.pause()
	if content_changed:
		_fade_row(secs)
	retargeted.emit(t)


func _fade_row(secs: float) -> void:
	var r: Control = row()
	if r == null:
		return
	if _fade != null and _fade.is_valid():
		_fade.kill()
	_fade = create_tween()
	if present:
		r.modulate.a = 0.0
		_fade.tween_interval(secs * ENTER_FADE_FROM_S / TWEEN_S)
		_fade.tween_property(r, "modulate:a", 1.0, secs * (TWEEN_S - ENTER_FADE_FROM_S) / TWEEN_S) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	else:
		_fade.tween_property(r, "modulate:a", 0.0, secs * LEAVE_FADE_S / TWEEN_S) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	if manual_steps:
		_fade.pause()


func _set_shown(v: float) -> void:
	_shown = v
	update_minimum_size()


func _end() -> void:
	_shown = -1.0
	_target = target_height()
	clip_contents = false
	visible = present
	var r: Control = row()
	if r != null:
		r.modulate.a = 1.0
	update_minimum_size()
	queue_sort()
