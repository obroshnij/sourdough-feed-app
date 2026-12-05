class_name PageHost
extends Container
## Holds a sheet's pages and swaps them in place (ux-design §21.1): a sub-page replaces the content, never a
## sheet over a sheet. One page shows at a time. A change crossfades the two pages in 200 ms with a 16 pt
## slide, from the right going forward and from the left going back, CUBIC EASE_OUT. Reduce motion: a 150 ms
## crossfade with no slide. Each page is as wide as the host and as tall as its own content.

signal settled()

const PAGE_S: float = 0.20
const PAGE_REDUCED_S: float = 0.15
const SLIDE: float = 16.0

var current: Control = null
var _leaving: Control = null
## Free the leaving page when the change ends (a page that is never shown again).
var _discard: bool = false
var _offsets: Dictionary[Control, float] = {}
var _tween: Tween = null


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	size_flags_horizontal = Control.SIZE_EXPAND_FILL


func _notification(what: int) -> void:
	if what == NOTIFICATION_SORT_CHILDREN:
		for child: Node in get_children():
			var c: Control = child as Control
			if c == null or not c.visible:
				continue
			var x: float = _offsets.get(c, 0.0)
			fit_child_in_rect(c, Rect2(Vector2(x, 0.0), Vector2(size.x, c.get_combined_minimum_size().y)))


func _get_minimum_size() -> Vector2:
	var out := Vector2.ZERO
	for child: Node in get_children():
		var c: Control = child as Control
		if c != null and c.visible:
			out = out.max(c.get_combined_minimum_size())
	return Vector2(0.0, out.y)


## Adds a page, hidden, so show_page() can bring it in later.
func add_page(page: Control) -> void:
	page.visible = false
	add_child(page)


## Shows `page` at once with no motion (the first page, or a reset).
func show_now(page: Control) -> void:
	finish_now()
	for child: Node in get_children():
		var c: Control = child as Control
		if c != null:
			c.visible = c == page
			c.modulate.a = 1.0
	current = page
	_offsets.clear()
	queue_sort()
	update_minimum_size()


## Brings `page` in over the current one. `forward`: slides in from the right, else from the left.
## `discard`: the leaving page is freed once it is gone (going back, or a step that replaces another).
func show_page(page: Control, forward: bool, animate: bool = true, discard: bool = false) -> void:
	if page == current:
		return
	finish_now()
	var from: Control = current
	current = page
	if page.get_parent() != self:
		add_child(page)
	move_child(page, get_child_count() - 1)
	page.visible = true
	if from == null or not animate or not is_visible_in_tree():
		if from != null:
			from.visible = false
			if discard:
				from.queue_free()
		page.modulate.a = 1.0
		_offsets.clear()
		queue_sort()
		update_minimum_size()
		settled.emit.call_deferred()
		return
	_leaving = from
	_discard = discard
	var slide: float = 0.0 if UiMotion.reduce else SLIDE
	var secs: float = (PAGE_REDUCED_S if UiMotion.reduce else PAGE_S) * UiMotion.time_scale
	var sign_in: float = 1.0 if forward else -1.0
	_offsets[page] = slide * sign_in
	_offsets[from] = 0.0
	page.modulate.a = 0.0
	# The leaving page takes no touches while it fades (its buttons included).
	from.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	update_minimum_size()
	queue_sort()
	_tween = create_tween().set_parallel(true)
	_tween.tween_method(_set_progress.bind(page, from, slide * sign_in), 0.0, 1.0, secs) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.chain().tween_callback(_end)


func _set_progress(t: float, page: Control, from: Control, slide_in: float) -> void:
	page.modulate.a = t
	from.modulate.a = 1.0 - t
	_offsets[page] = slide_in * (1.0 - t)
	_offsets[from] = -slide_in * t
	queue_sort()


func _end() -> void:
	if _leaving != null and is_instance_valid(_leaving):
		_leaving.visible = false
		_leaving.modulate.a = 1.0
		_leaving.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_INHERITED
		if _discard:
			_leaving.queue_free()
	_leaving = null
	_discard = false
	if current != null:
		current.modulate.a = 1.0
	_offsets.clear()
	queue_sort()
	update_minimum_size()
	settled.emit()


func is_animating() -> bool:
	return _tween != null and _tween.is_running()


## Ends a running change at once, at its final look.
func finish_now() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
		_tween = null
		_end()
