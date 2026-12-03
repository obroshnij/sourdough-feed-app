class_name ChoiceTile
extends Button
## ChoiceTile (ux-design §8.1 and §17): one choice in a row of equal tiles. At least 44 tall, padding 8.
## Rest: surface_alt fill, outline border, ink title 16 semibold centered (wraps at words, 2 lines, 3 at 150%),
## an optional sub line in ink_muted. Selected: accent fill, on_accent title and sub, and a 14 pt on_accent
## check in the top-right corner, so selection never relies on color alone. A tile never changes size when
## selected. A newly unlocked choice shows a 10 pt "new" dot at the top-left until it is first selected.
## Tiles in one ButtonGroup act as radio choices. Text comes from the owner, through tr() keys.
## Stacked (`one_line`, ux §8.1 Phase 5): when a row can't fit a word, its tiles stack full width, each one line:
## the title left-aligned (wrapping only if it must), the sub right-aligned, both vertically centered, at least
## 48 tall. The corner check keeps its own space, so selecting never moves the text.

const MIN_HEIGHT: float = 44.0
const PAD: float = 8.0
const CHECK: float = 14.0
const CHECK_INSET: float = 5.0
const DOT: float = 10.0
const LINE_GAP: float = 2.0
const RADIUS: int = 12
const BORDER: int = 2
const ONE_LINE_MIN: float = 48.0
const SUB_GAP: float = 12.0

var choice_id: StringName = &""
var title_text: String = "":
	set(v):
		title_text = v
		_changed()
var sub_text: String = "":
	set(v):
		sub_text = v
		_changed()
var show_new_dot: bool = false:
	set(v):
		show_new_dot = v
		queue_redraw()
## Stacked, full width, one line (ux §8.1). The feed sheet sets it when the row stacks.
var one_line: bool = false:
	set(v):
		one_line = v
		_changed()
## Extra height all tiles of a row share (the row's tallest), so equal tiles stay equal.
var row_height: float = 0.0:
	set(v):
		row_height = v
		_refit()


func _init(id: StringName = &"") -> void:
	choice_id = id


func _ready() -> void:
	auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	theme_type_variation = &"ChoiceTile"
	toggle_mode = true
	text = ""
	custom_minimum_size = Vector2(0, MIN_HEIGHT)
	focus_mode = Control.FOCUS_ALL
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_stretch_ratio = 1.0
	clip_contents = false
	for slot: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed", &"disabled", &"focus"]:
		add_theme_stylebox_override(slot, StyleBoxEmpty.new())
	toggled.connect(func(_on: bool) -> void: queue_redraw())
	button_down.connect(UiMotion.press.bind(self, true))
	button_up.connect(UiMotion.press.bind(self, false))
	pressed.connect(func() -> void:
		show_new_dot = false
		UiFeedback.send(self, &"tick"))
	resized.connect(_refit)
	_refit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_THEME_CHANGED:
		_changed()


func set_texts(title: String, sub: String = "") -> void:
	title_text = title
	sub_text = sub
	accessibility_name = title
	accessibility_description = sub


func _title_font() -> Font:
	return get_theme_font(&"font", &"ChipButton")


func _title_size() -> int:
	return get_theme_font_size(&"font_size", &"ChipButton")


func _sub_font() -> Font:
	return get_theme_font(&"font", &"HintLabel")


func _sub_size() -> int:
	return get_theme_font_size(&"font_size", &"HintLabel")


## Lines the title may take: 2, or 3 at the largest text (ux §17).
func max_lines() -> int:
	return 3 if _title_size() >= 24 else 2


func _inner_width(w: float) -> float:
	return maxf(w - 2.0 * PAD, 1.0)


## The height the text needs at `width`, before the row's shared height.
func content_height(width: float) -> float:
	if one_line:
		var room: Vector2 = _one_line_room(width)
		var th: float = _title_font().get_multiline_string_size(title_text, HORIZONTAL_ALIGNMENT_LEFT, room.x,
			_title_size(), -1, TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND).y
		var sh: float = _sub_font().get_height(_sub_size()) if sub_text != "" else 0.0
		return ceilf(maxf(maxf(th, sh) + 2.0 * PAD, ONE_LINE_MIN))
	var inner: float = _inner_width(width)
	var h: float = _title_font().get_multiline_string_size(title_text, HORIZONTAL_ALIGNMENT_CENTER, inner,
		_title_size(), max_lines(), TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND).y
	if sub_text != "":
		h += LINE_GAP + _sub_font().get_multiline_string_size(sub_text, HORIZONTAL_ALIGNMENT_CENTER, inner,
			_sub_size(), 2, TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND).y
	return ceilf(h + 2.0 * PAD)


## One-line layout: x = the title's room, y = the sub's width. The right side keeps the corner check's space.
func _one_line_room(width: float) -> Vector2:
	var sub_w: float = 0.0
	if sub_text != "":
		sub_w = _sub_font().get_string_size(sub_text, HORIZONTAL_ALIGNMENT_LEFT, -1, _sub_size()).x
	var left: float = PAD + (DOT + 4.0 if show_new_dot else 0.0)
	var right: float = PAD + CHECK + 4.0
	return Vector2(maxf(width - left - right - (sub_w + SUB_GAP if sub_w > 0.0 else 0.0), 1.0), sub_w)


## The longest single word in the title, which must fit the tile's inner width: a tile never ellipsizes.
func longest_word_width() -> float:
	var widest: float = 0.0
	for word: String in title_text.split(" ", false):
		widest = maxf(widest, _title_font().get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, _title_size()).x)
	return widest


## True when every word fits the tile and the title stays within max_lines().
func text_fits() -> bool:
	if one_line:
		return longest_word_width() <= _one_line_room(size.x).x + 0.5
	var inner: float = _inner_width(size.x)
	if longest_word_width() > inner + 0.5:
		return false
	var lines: int = _title_font().get_multiline_string_size(title_text, HORIZONTAL_ALIGNMENT_CENTER, inner,
		_title_size(), -1, TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND).y \
		/ maxf(_title_font().get_height(_title_size()), 1.0) + 0.01
	return lines <= max_lines()


## The tile's height follows its wrapped text at its current width. Button's own minimum size ignores a
## script's _get_minimum_size(), so the height goes through custom_minimum_size (QA AC-24.2: tiles stuck at 44).
func _refit() -> void:
	if not is_node_ready():
		return
	var w: float = size.x if size.x > 1.0 else 96.0
	var h: float = ceilf(maxf(maxf(ONE_LINE_MIN if one_line else MIN_HEIGHT, content_height(w)), row_height))
	if absf(custom_minimum_size.y - h) > 0.5:
		custom_minimum_size = Vector2(0.0, h)


func _changed() -> void:
	if is_node_ready():
		_refit()
		queue_redraw()


func _draw() -> void:
	var on: bool = button_pressed
	var alt: Color = get_theme_color(&"surface_alt", ThemeBuilder.PALETTE_TYPE)
	var accent: Color = get_theme_color(&"accent", ThemeBuilder.PALETTE_TYPE)
	var outline: Color = get_theme_color(&"outline", ThemeBuilder.PALETTE_TYPE)
	var ink: Color = get_theme_color(&"ink", ThemeBuilder.PALETTE_TYPE)
	var muted: Color = get_theme_color(&"ink_muted", ThemeBuilder.PALETTE_TYPE)
	var on_accent: Color = get_theme_color(&"on_accent", ThemeBuilder.PALETTE_TYPE)
	var disabled_c: Color = get_theme_color(&"disabled", ThemeBuilder.PALETTE_TYPE)
	var box := StyleBoxFlat.new()
	box.set_corner_radius_all(RADIUS)
	box.corner_detail = 8
	box.bg_color = accent if on else alt
	box.border_color = accent if on else outline
	box.set_border_width_all(BORDER)
	draw_style_box(box, Rect2(Vector2.ZERO, size))
	if has_focus():
		var ring := StyleBoxFlat.new()
		ring.draw_center = false
		ring.set_corner_radius_all(RADIUS + 4)
		ring.border_color = ink
		ring.set_border_width_all(2)
		draw_style_box(ring, Rect2(Vector2(-4, -4), size + Vector2(8, 8)))
	var title_c: Color = on_accent if on else (disabled_c if disabled else ink)
	var sub_c: Color = on_accent if on else muted
	if one_line:
		_draw_one_line(title_c, sub_c)
	else:
		_draw_centered(title_c, sub_c)
	if on:
		var tex: Texture2D = UiIcon.texture(&"ui_check")
		if tex != null:
			draw_texture_rect(tex, Rect2(Vector2(size.x - CHECK_INSET - CHECK, CHECK_INSET), Vector2(CHECK, CHECK)),
				false, on_accent)
	if show_new_dot:
		draw_circle(Vector2(CHECK_INSET + DOT * 0.5, CHECK_INSET + DOT * 0.5), DOT * 0.5, accent if not on else on_accent)


func _draw_one_line(title_c: Color, sub_c: Color) -> void:
	var room: Vector2 = _one_line_room(size.x)
	var tf: Font = _title_font()
	var ts: int = _title_size()
	var flags: int = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND
	var title_h: float = tf.get_multiline_string_size(title_text, HORIZONTAL_ALIGNMENT_LEFT, room.x, ts, -1, flags).y
	var left: float = PAD + (DOT + 4.0 if show_new_dot else 0.0)
	draw_multiline_string(tf, Vector2(left, (size.y - title_h) * 0.5 + tf.get_ascent(ts)), title_text,
		HORIZONTAL_ALIGNMENT_LEFT, room.x, ts, -1, title_c, flags)
	if sub_text != "":
		var sf: Font = _sub_font()
		var ss: int = _sub_size()
		var x: float = size.x - PAD - CHECK - 4.0 - room.y
		draw_string(sf, Vector2(x, (size.y - sf.get_height(ss)) * 0.5 + sf.get_ascent(ss)), sub_text,
			HORIZONTAL_ALIGNMENT_LEFT, -1, ss, sub_c)


func _draw_centered(title_c: Color, sub_c: Color) -> void:
	var inner: float = _inner_width(size.x)
	var tf: Font = _title_font()
	var ts: int = _title_size()
	var flags: int = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND
	var title_h: float = tf.get_multiline_string_size(title_text, HORIZONTAL_ALIGNMENT_CENTER, inner, ts,
		max_lines(), flags).y
	var sub_h: float = 0.0
	if sub_text != "":
		sub_h = LINE_GAP + _sub_font().get_multiline_string_size(sub_text, HORIZONTAL_ALIGNMENT_CENTER, inner,
			_sub_size(), 2, flags).y
	var y0: float = (size.y - title_h - sub_h) * 0.5
	draw_multiline_string(tf, Vector2(PAD, y0 + tf.get_ascent(ts)), title_text, HORIZONTAL_ALIGNMENT_CENTER,
		inner, ts, max_lines(), title_c, flags)
	if sub_text != "":
		var sf: Font = _sub_font()
		draw_multiline_string(sf, Vector2(PAD, y0 + title_h + LINE_GAP + sf.get_ascent(_sub_size())), sub_text,
			HORIZONTAL_ALIGNMENT_CENTER, inner, _sub_size(), 2, sub_c, flags)
