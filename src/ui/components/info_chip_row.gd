class_name InfoChipRow
extends Container
## B's row of info chips (ux §26.3, U5): the visible chips left to right at their own width, 6 pt apart, as tall
## as the tallest, and as wide as they are together (content_width()), so QA's measure from the nodes matches the
## HUD's. The HUD's fit ladder only ever shows a set that fits the tag. The gap is the "separation" constant, like
## a box's.

## b_home: the chips sit 6 pt apart.
const SEPARATION: int = 6


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	add_theme_constant_override(&"separation", SEPARATION)


func _get_minimum_size() -> Vector2:
	var h: float = 0.0
	for child: Node in get_children():
		var c: Control = child as Control
		if c != null and c.visible:
			h = maxf(h, c.get_combined_minimum_size().y)
	return Vector2(content_width(), h)


func _notification(what: int) -> void:
	if what != NOTIFICATION_SORT_CHILDREN:
		return
	var x: float = 0.0
	var gap: float = float(get_theme_constant(&"separation"))
	for child: Node in get_children():
		var c: Control = child as Control
		if c == null or not c.visible:
			continue
		var m: Vector2 = c.get_combined_minimum_size()
		fit_child_in_rect(c, Rect2(x, (size.y - m.y) * 0.5, m.x, m.y))
		x += m.x + gap


## The width the visible chips take: their widths and the gaps between them.
func content_width() -> float:
	var w: float = 0.0
	var shown: int = 0
	for child: Node in get_children():
		var c: Control = child as Control
		if c != null and c.visible:
			w += c.get_combined_minimum_size().x
			shown += 1
	return w + float(maxi(shown - 1, 0) * get_theme_constant(&"separation"))
