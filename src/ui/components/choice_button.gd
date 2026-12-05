class_name ChoiceButton
extends Button
## OptionRow and OptionCard (ux-design §17): one choice of a radio group, with a title and a sub-line.
## - ROW (the feed sheet's schedule question): full width, at least 64 tall, radio ring 22, title 17
##   semibold, sub 16 ink_muted. Selected: filled ring plus a check.
## - CARD (the place sheet): at least 112 tall, title and sub centered and wrapped at words (title up to 2
##   lines, 3 at the largest text; sub up to 2). It is as narrow as its longest word allows, so 3 fit across a
##   phone (QA AC-24.2: one-line cards made the SE's sheet 386 pt wide). Every card in a grid row shares the
##   tallest height. Selected: 3 pt accent border plus a check badge.
## Selection never relies on color alone: the check shape always marks it. Text comes from the owner, through
## tr() keys (the sub-line may carry digits on these dedicated screens, ux-design §4).

enum Style { ROW, CARD }

const ROW_MIN_H: float = 64.0
const CARD_MIN := Vector2(104, 112)
const RING: float = 22.0
const PAD: float = 12.0
const LINE_GAP: float = 2.0
const BADGE: float = 22.0
const WRAP: int = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND

var style: Style = Style.ROW
var choice_id: StringName = &""
var title_text: String = "":
	set(v):
		title_text = v
		_resize()
var sub_text: String = "":
	set(v):
		sub_text = v
		_resize()
## CARD only: an optional third line (the place's temperature, AC-06.4).
var detail_text: String = "":
	set(v):
		detail_text = v
		_resize()
## CARD only: the width the card's height is measured at, when its owner sets one (0: its own width). The
## place sheet sets it from the sheet's geometry, the narrowest the card can be (with the scrollbar showing),
## so the height never follows the scrollbar. When the height followed the card's own width, the scrollbar
## showing made the cards wrap taller, the sheet grow and the scrollbar hide, and around again (the
## test_jar_band crash). Wider than this, the text only wraps into fewer lines, so it still fits.
var wrap_width: float = 0.0:
	set(v):
		if not is_equal_approx(v, wrap_width):
			wrap_width = v
			_resize()


func _init(id: StringName = &"", kind: Style = Style.ROW) -> void:
	choice_id = id
	style = kind


func _ready() -> void:
	auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	theme_type_variation = &"ChoiceButton"
	toggle_mode = true
	text = ""
	focus_mode = Control.FOCUS_ALL
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	toggled.connect(func(_on: bool) -> void: queue_redraw())
	button_down.connect(UiMotion.press.bind(self, true))
	button_up.connect(UiMotion.press.bind(self, false))
	pressed.connect(func() -> void: UiFeedback.send(self, &"tick"))
	resized.connect(_resize)
	_resize()


func _notification(what: int) -> void:
	if what == NOTIFICATION_THEME_CHANGED:
		_resize()


func set_texts(title: String, sub: String) -> void:
	title_text = title
	sub_text = sub
	accessibility_name = title
	accessibility_description = sub


func _fonts() -> Array:
	var tf: Font = get_theme_font(&"title_font", &"ChoiceButton")
	var sf: Font = get_theme_font(&"sub_font", &"ChoiceButton")
	return [tf, get_theme_font_size(&"title_size", &"ChoiceButton"), sf, get_theme_font_size(&"sub_size", &"ChoiceButton")]


## The width the text needs, so a row never clips (tests check it).
func text_width() -> float:
	var f: Array = _fonts()
	var tf: Font = f[0]
	var sf: Font = f[2]
	return maxf(tf.get_string_size(title_text, HORIZONTAL_ALIGNMENT_LEFT, -1, f[1]).x,
		maxf(sf.get_string_size(sub_text, HORIZONTAL_ALIGNMENT_LEFT, -1, f[3]).x,
		sf.get_string_size(detail_text, HORIZONTAL_ALIGNMENT_LEFT, -1, f[3]).x))


func _text_left() -> float:
	return PAD + RING + PAD if style == Style.ROW else PAD


func _text_room() -> float:
	if style == Style.ROW:
		return size.x - _text_left() - PAD - BADGE - PAD
	return size.x - 2.0 * PAD


func text_fits() -> bool:
	if style == Style.CARD:
		return longest_word_width() <= _text_room() + 0.5 and _card_title_lines(_text_room()) <= card_title_max()
	return text_width() <= _text_room() + 0.5


## CARD: the widest single word of the title, sub and detail. A card is never narrower than this plus padding.
func longest_word_width() -> float:
	var f: Array = _fonts()
	var widest: float = 0.0
	for pair: Array in [[title_text, f[0], f[1]], [sub_text, f[2], f[3]], [detail_text, f[2], f[3]]]:
		var txt: String = pair[0]
		var font: Font = pair[1]
		var fsize: int = pair[2]
		for word: String in txt.split(" ", false):
			widest = maxf(widest, font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x)
	return ceilf(widest)


## CARD: the title takes up to 2 lines, or 3 at the largest text.
func card_title_max() -> int:
	var f: Array = _fonts()
	var ts: int = f[1]
	return 3 if ts >= 24 else 2


func _card_title_lines(inner: float) -> int:
	var f: Array = _fonts()
	var tf: Font = f[0]
	var ts: int = f[1]
	var h: float = tf.get_multiline_string_size(title_text, HORIZONTAL_ALIGNMENT_CENTER, maxf(inner, 1.0), ts, -1, WRAP).y
	return int(h / maxf(tf.get_height(ts), 1.0) + 0.01)


## CARD: the wrapped title, sub and detail blocks' heights at `inner` width.
func _card_blocks(inner: float) -> Array[float]:
	var f: Array = _fonts()
	var tf: Font = f[0]
	var sf: Font = f[2]
	var w: float = maxf(inner, 1.0)
	var out: Array[float] = [
		tf.get_multiline_string_size(title_text, HORIZONTAL_ALIGNMENT_CENTER, w, f[1], card_title_max(), WRAP).y,
		sf.get_multiline_string_size(sub_text, HORIZONTAL_ALIGNMENT_CENTER, w, f[3], 2, WRAP).y,
		sf.get_height(f[3]) if detail_text != "" else 0.0,
	]
	return out


func _resize() -> void:
	if not is_node_ready():
		return
	var f: Array = _fonts()
	var tf: Font = f[0]
	var sf: Font = f[2]
	var h: float = PAD * 2.0 + tf.get_height(f[1]) + LINE_GAP + sf.get_height(f[3])
	if detail_text != "":
		h += LINE_GAP + sf.get_height(f[3])
	if style == Style.ROW:
		custom_minimum_size = Vector2(0, maxf(ROW_MIN_H, h))
	else:
		var w: float = wrap_width if wrap_width > 1.0 else size.x
		var inner: float = (w if w > 1.0 else CARD_MIN.x) - 2.0 * PAD
		var blocks: Array[float] = _card_blocks(inner)
		var text_h: float = blocks[0] + LINE_GAP + blocks[1] + (LINE_GAP + blocks[2] if blocks[2] > 0.0 else 0.0)
		var want := Vector2(longest_word_width() + 2.0 * PAD, ceilf(maxf(CARD_MIN.y, PAD * 2.0 + text_h + BADGE)))
		if not custom_minimum_size.is_equal_approx(want):
			custom_minimum_size = want
	queue_redraw()


func _draw() -> void:
	var f: Array = _fonts()
	var tf: Font = f[0]
	var sf: Font = f[2]
	var ts: int = f[1]
	var ss: int = f[3]
	var ink: Color = get_theme_color(&"ink", ThemeBuilder.PALETTE_TYPE)
	var muted: Color = get_theme_color(&"ink_muted", ThemeBuilder.PALETTE_TYPE)
	var accent: Color = get_theme_color(&"accent", ThemeBuilder.PALETTE_TYPE)
	var outline: Color = get_theme_color(&"outline", ThemeBuilder.PALETTE_TYPE)
	var on_accent: Color = get_theme_color(&"on_accent", ThemeBuilder.PALETTE_TYPE)
	var block_h: float = tf.get_height(ts) + LINE_GAP + sf.get_height(ss)
	if detail_text != "" and style == Style.CARD:
		block_h += LINE_GAP + sf.get_height(ss)
	if style == Style.ROW:
		var y0: float = (size.y - block_h) * 0.5
		var c := Vector2(PAD + RING * 0.5, size.y * 0.5)
		draw_arc(c, RING * 0.5 - 1.0, 0.0, TAU, 40, accent if button_pressed else outline, 2.0, true)
		if button_pressed:
			draw_circle(c, RING * 0.5 - 5.0, accent)
			_draw_check(Vector2(size.x - PAD - BADGE, (size.y - BADGE) * 0.5), accent)
		var x: float = _text_left()
		draw_string(tf, Vector2(x, y0 + tf.get_ascent(ts)), title_text, HORIZONTAL_ALIGNMENT_LEFT, -1, ts, ink)
		draw_string(sf, Vector2(x, y0 + tf.get_height(ts) + LINE_GAP + sf.get_ascent(ss)), sub_text,
			HORIZONTAL_ALIGNMENT_LEFT, -1, ss, muted)
	else:
		var inner: float = maxf(size.x - 2.0 * PAD, 1.0)
		var blocks: Array[float] = _card_blocks(inner)
		var text_h: float = blocks[0] + LINE_GAP + blocks[1] + (LINE_GAP + blocks[2] if blocks[2] > 0.0 else 0.0)
		var y1: float = (size.y - text_h) * 0.5 + BADGE * 0.35
		draw_multiline_string(tf, Vector2(PAD, y1 + tf.get_ascent(ts)), title_text, HORIZONTAL_ALIGNMENT_CENTER,
			inner, ts, card_title_max(), ink, WRAP)
		var y_sub: float = y1 + blocks[0] + LINE_GAP
		draw_multiline_string(sf, Vector2(PAD, y_sub + sf.get_ascent(ss)), sub_text, HORIZONTAL_ALIGNMENT_CENTER,
			inner, ss, 2, muted, WRAP)
		if detail_text != "":
			var y2: float = y_sub + blocks[1] + LINE_GAP + sf.get_ascent(ss)
			draw_string(sf, Vector2(PAD, y2), detail_text, HORIZONTAL_ALIGNMENT_CENTER, inner, ss, ink)
		if button_pressed:
			var badge := Vector2(size.x - BADGE - 8.0, 8.0)
			draw_circle(badge + Vector2(BADGE, BADGE) * 0.5, BADGE * 0.5, accent)
			_draw_check(badge, on_accent)


func _draw_check(at: Vector2, color: Color) -> void:
	var tex: Texture2D = UiIcon.texture(&"ui_check")
	if tex != null:
		draw_texture_rect(tex, Rect2(at + Vector2(3, 3), Vector2(BADGE - 6.0, BADGE - 6.0)), false, color)
