class_name BagTags
extends Control
## The bag names (ux §26.10, b_feed, D-128): a screen-space name tag on each flour bag and on the jug, so the bags read
## apart at a glance. Each tag is the prop's 18 pt icon and its name (FLOUR_*, COUNTER_BTN_WATER) in Figtree bold at
## the body size (16 at 100%, following the text size), on a plate 30 tall with a 1.5 pt outline.
## - Placed from WorldView.prop_rect(id) every frame the controls show, the seam the pour tag already uses.
## - Above the prop, or below it when above covers more of another prop (bread flour sits in front of the jug).
## - Never over each other, the live plate, or the counter's pour tag and tooltip (QA-P8-14), and always inside the
##   counter's free region. The prop a pour tag or tooltip names hides its own tag meanwhile.
## - Not buttons: IGNORE, so a touch on a tag reaches its prop in 3D.
## - CounterControls keeps this inside its controls box, so the tags show and hide with the controls (§25.5).

## The props with a tag, in art's 6D props contract ids (the ids feed_tapped sends).
const PROPS: Array[StringName] = [&"bag_white_bread", &"bag_whole_wheat", &"bag_rye", &"bag_spelt", &"jug"]
## The untagged props a tag should also keep off when it can (a name over the bowl reads as the bowl's). They count
## at UNTAGGED_WEIGHT: a name over another bag or the jug is the confusion the tags exist to fix, and a spoon's
## screen rect is mostly empty counter.
const UNTAGGED_WEIGHT: float = 0.5
const OTHER_PROPS: Array[StringName] = [&"jar", &"lid", &"scale", &"bowl", &"spoon"]
const ICON_PT: float = 18.0
const TAG_H: float = 30.0
const EDGE: float = 1.5
const PAD_H: float = 10.0
const ICON_GAP: int = 6
## Between a tag and its prop's rect, and between two tags.
const GAP: float = 6.0
const TAG_GAP: float = 4.0
## Above "covers another prop" once more than this share of the tag lies over other props: a sliver of a bag's
## corner doesn't count, the jug behind bread flour does.
const COVER_SHARE: float = 0.25
## How far a crowded tag may be pushed, in steps of its height plus TAG_GAP, before it gives up and hides.
const NUDGE_STEPS: int = 6

## WorldView.prop_rect(id) -> Rect2 in the counter layer's coordinates; Rect2() while the prop is hidden.
var prop_rect: Callable = Callable()
var tags: Dictionary[StringName, PanelContainer] = {}
var labels: Dictionary[StringName, Label] = {}

var _bold: FontVariation = null


func _ready() -> void:
	name = "BagTags"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bold = UiFonts.figtree(UiFonts.WEIGHT_BOLD)
	for id: StringName in PROPS:
		_build(id)
	_style()
	_refresh_text()


## The name a tag shows: the flour's name, or "Water" on the jug.
static func name_key(prop: StringName) -> StringName:
	if prop == &"jug":
		return &"COUNTER_BTN_WATER"
	return Keys.flour(StringName(String(prop).trim_prefix("bag_")))


## The icon a tag shows: the bag's own, or the water icon on the jug.
static func icon_id(prop: StringName) -> StringName:
	return &"counter_water" if prop == &"jug" else prop


func _build(id: StringName) -> void:
	var tag := PanelContainer.new()
	tag.name = "Tag_%s" % id
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag.visible = false
	add_child(tag)
	var row := HBoxContainer.new()
	row.name = "Row"
	row.add_theme_constant_override(&"separation", ICON_GAP)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag.add_child(row)
	var icon := TextureRect.new()
	icon.name = "Icon"
	icon.texture = UiIcon.optional(icon_id(id))
	icon.custom_minimum_size = Vector2(ICON_PT, ICON_PT)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.visible = icon.texture != null
	row.add_child(icon)
	var label := Label.new()
	label.name = "Name"
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_override(&"font", _bold)
	label.add_theme_constant_override(&"line_spacing", 0)
	row.add_child(label)
	tags[id] = tag
	labels[id] = label


func _style() -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = get_theme_color(&"plate", ThemeBuilder.PALETTE_TYPE)
	box.border_color = get_theme_color(&"outline", ThemeBuilder.PALETTE_TYPE)
	box.set_border_width_all(int(ceilf(EDGE)))
	box.set_corner_radius_all(int(TAG_H * 0.5))
	box.content_margin_left = PAD_H
	box.content_margin_right = PAD_H
	box.content_margin_top = 2.0
	box.content_margin_bottom = 2.0
	box.anti_aliasing = true
	var ink: Color = get_theme_color(&"ink", ThemeBuilder.PALETTE_TYPE)
	for id: StringName in PROPS:
		tags[id].add_theme_stylebox_override(&"panel", box)
		tags[id].custom_minimum_size = Vector2(0.0, TAG_H)
		labels[id].add_theme_color_override(&"font_color", ink)
		(tags[id].get_node(^"Row/Icon") as TextureRect).modulate = ink


func _refresh_text() -> void:
	for id: StringName in PROPS:
		labels[id].text = tr(name_key(id))


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_refresh_text()
	elif what == NOTIFICATION_THEME_CHANGED and is_node_ready():
		_style()


## Places every tag over its prop (ux §26.10), in the counter layer's coordinates: inside `bounds` (the free region),
## clear of `keep_out` (the live plate, and the pour tag and tooltip while they show) and of each other. `offset` is
## this node's position in that layer (the controls box slides while it hides). A prop that is hidden, a prop in
## `named` (another tag on screen already names it, QA-P8-14), or a tag with no room hides its tag.
func place(bounds: Rect2, keep_out: Array[Rect2], offset: Vector2 = Vector2.ZERO,
		named: Array[StringName] = []) -> void:
	var rects: Dictionary[StringName, Rect2] = {}
	for id: StringName in PROPS:
		rects[id] = _prop(id)
	var untagged: Array[Rect2] = []
	for id: StringName in OTHER_PROPS:
		var o: Rect2 = _prop(id)
		if o.has_area():
			untagged.append(o)
	# Back props first (higher on screen), so the front tags give way around them.
	var order: Array[StringName] = PROPS.duplicate()
	order.sort_custom(func(a: StringName, b: StringName) -> bool: return rects[a].end.y < rects[b].end.y)
	var placed: Array[Rect2] = keep_out.duplicate()
	for id: StringName in order:
		var tag: PanelContainer = tags[id]
		var r: Rect2 = rects[id]
		if not r.has_area() or named.has(id):
			tag.visible = false
			continue
		var others: Array[Rect2] = []
		for o: StringName in PROPS:
			if o != id and rects[o].has_area():
				others.append(rects[o])
		var pick: Rect2 = pick_rect(r, tag_size(id), bounds, others, placed, untagged)
		tag.visible = pick.has_area()
		if pick.has_area():
			tag.position = pick.position - offset
			tag.size = pick.size
			placed.append(pick)


## A tag's size: its content, at least TAG_H tall.
func tag_size(id: StringName) -> Vector2:
	var tag: PanelContainer = tags[id]
	var m: Vector2 = tag.get_combined_minimum_size()
	return Vector2(ceilf(m.x), maxf(TAG_H, ceilf(m.y)))


## Where one tag goes: above `prop`, or below it when above covers another prop (more than COVER_SHARE of the tag over
## `others`, the tagged props, with `soft`, the untagged ones, at UNTAGGED_WEIGHT, and more than below would). The side
## that doesn't overlap `placed` (other tags, the plate) wins; with both blocked, the preferred side is pushed away
## from the prop until clear. Kept inside `bounds`. Rect2() when nothing fits.
static func pick_rect(prop: Rect2, sz: Vector2, bounds: Rect2, others: Array[Rect2], placed: Array[Rect2],
		soft: Array[Rect2] = []) -> Rect2:
	var cx: float = prop.get_center().x - sz.x * 0.5
	var above: Rect2 = _inside(Rect2(Vector2(cx, prop.position.y - GAP - sz.y), sz), bounds)
	var below: Rect2 = _inside(Rect2(Vector2(cx, prop.end.y + GAP), sz), bounds)
	var first: Rect2 = above
	var second: Rect2 = below
	var dir: float = -1.0
	var over_above: float = _covered(above, others) + UNTAGGED_WEIGHT * _covered(above, soft)
	var over_below: float = _covered(below, others) + UNTAGGED_WEIGHT * _covered(below, soft)
	if over_above > sz.x * sz.y * COVER_SHARE and over_below < over_above:
		first = below
		second = above
		dir = 1.0
	if not _hits(first, placed):
		return first
	if not _hits(second, placed):
		return second
	var step: float = sz.y + TAG_GAP
	for i: int in range(1, NUDGE_STEPS + 1):
		for d: float in [dir, -dir]:
			var r: Rect2 = _inside(Rect2(first.position + Vector2(0.0, d * step * i), sz), bounds)
			if not _hits(r, placed):
				return r
	return Rect2()


static func _inside(r: Rect2, bounds: Rect2) -> Rect2:
	if not bounds.has_area():
		return r
	var p: Vector2 = r.position
	p.x = clampf(p.x, bounds.position.x, maxf(bounds.end.x - r.size.x, bounds.position.x))
	p.y = clampf(p.y, bounds.position.y, maxf(bounds.end.y - r.size.y, bounds.position.y))
	return Rect2(p, r.size)


## The area of `r` over the props in `others`.
static func _covered(r: Rect2, others: Array[Rect2]) -> float:
	var area: float = 0.0
	for o: Rect2 in others:
		area += r.intersection(o).get_area()
	return area


static func _hits(r: Rect2, placed: Array[Rect2]) -> bool:
	for p: Rect2 in placed:
		if r.grow(TAG_GAP * 0.5).intersects(p.grow(TAG_GAP * 0.5)):
			return true
	return false


func _prop(id: StringName) -> Rect2:
	if not prop_rect.is_valid():
		return Rect2()
	var r: Variant = prop_rect.call(id)
	return r if r is Rect2 else Rect2()


## The shown tags' rects in this node's coordinates (tests and the layout checks).
func shown_rects() -> Dictionary[StringName, Rect2]:
	var out: Dictionary[StringName, Rect2] = {}
	for id: StringName in PROPS:
		if tags[id].visible:
			out[id] = Rect2(tags[id].position, tags[id].size)
	return out
