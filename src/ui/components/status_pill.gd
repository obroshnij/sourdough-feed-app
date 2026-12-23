class_name StatusPill
extends Button
## StatusPill (ux-design §11 and §17): a tone icon (24), the status word in ink (17 semibold) and a tone
## border. The word is always ink, so contrast never depends on the tone, and the icon shape and the word
## carry the meaning, never the color alone.
## Kinds: normal (2 pt tone border), peak (adds a soft glow), care (3 pt border, filled icon, honey fill),
## stop (stop fill, on_tone word and filled icon). Tap opens the explainer. A 10 pt dot marks a state the
## player hasn't tapped yet.
## U5, direction B (ux §26.3): `strip` turns the pill into B's status strip under the jar, the same button with the
## same word, tap, new dot and change animation. A white plate (radius 20) with the tone disc (38) and its white
## icon on the left, the word (Extra Bold, ink), the hint under it while `hint_shown` (the HUD's hint label, given
## with attach_hint()), and a chevron on the right. `unhealthy` and `moldy` add a 3 pt tone border and fill the
## icon, as the pill does. The word stays ink on white in every state, so the disc's tone is never the only cue.
## `on_card` (T3b's share card, B's mockup): the normal and peak pills take the surface fill and the filled icon.
## Care and stop keep the HUD's own look, so the card never softens them.

## ux-design §17 says 40, but §16 makes 44 the absolute touch minimum, so the pill is 44 (flagged to ux).
const MIN_HEIGHT: float = 44.0
const DOT: float = 10.0
## B's strip (ux §26.3, b_home): at least 56 tall (58 with the hint at 100%), 12 pt padding left and right and
## 12 pt between the disc, the text and the chevron, 8 pt above and below the text.
const STRIP_MIN_H: float = 56.0
const STRIP_PAD: float = 12.0
const STRIP_PAD_V: float = 8.0
const DISC: float = 38.0
const DISC_ICON: float = 22.0
const CHEVRON: float = 22.0
## ux §26.3: the strip's border for `unhealthy` and `moldy`. Other states have none: the disc carries the tone.
const STRIP_CARE_BORDER: int = 3

var state_id: StringName = &""
var dormant_cause: StringName = &""
var _styling: bool = false
## AC-08.7: a 10 pt dot (a shape) plus STATUS_NEW_A11Y in the description, never color alone.
var show_new_dot: bool = false:
	set(v):
		show_new_dot = v
		if is_node_ready():
			_apply_text()
		queue_redraw()
## B's strip look (U5). The HUD sets it; false is the pill.
var strip: bool = false:
	set(v):
		if strip == v:
			return
		strip = v
		if is_node_ready():
			_apply()
## The hint label inside the strip (attach_hint), shown while `hint_shown` and the pill is a strip.
var hint: Label = null
var hint_shown: bool = false:
	set(v):
		if hint_shown == v:
			return
		hint_shown = v
		if is_node_ready() and state_id != &"":
			_apply_style()
		_layout_hint()
## The share card's pill (T3b): see the header.
var on_card: bool = false:
	set(v):
		if on_card == v:
			return
		on_card = v
		if is_node_ready():
			_apply()
var _disc_color: Color = UiPalette.CLEAR
var _disc_icon: Texture2D = null
var _disc_icon_color: Color = UiPalette.CLEAR
var _chevron_color: Color = UiPalette.CLEAR


func _ready() -> void:
	auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	clip_text = false
	_apply_shape()
	button_down.connect(UiMotion.press.bind(self, true))
	button_up.connect(UiMotion.press.bind(self, false))
	pressed.connect(func() -> void: UiFeedback.send(self, &"tap"))
	if state_id != &"":
		_apply()


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_TRANSLATION_CHANGED:
			_apply_text()
		NOTIFICATION_THEME_CHANGED:
			# Our own overrides also send THEME_CHANGED; the guard stops that loop.
			if is_node_ready() and state_id != &"" and not _styling:
				_apply_style()
		NOTIFICATION_RESIZED:
			_layout_hint()


## Shows `new_state`. A change after the first one crossfades with a 1.06 pulse (reduce motion: fade only).
func set_status(new_state: StringName, cause: StringName = &"") -> void:
	var changed: bool = state_id != &"" and (new_state != state_id or cause != dormant_cause)
	state_id = new_state
	dormant_cause = cause
	if not is_node_ready():
		return
	_apply()
	if changed:
		_animate_change()


func word_key() -> StringName:
	return Keys.status_word(state_id, dormant_cause)


func hint_key() -> StringName:
	return Keys.status_hint(state_id, dormant_cause)


## The strip's hint (U5): `label` becomes the strip's child under the word, one line, clipped to the text column.
## It ignores touches, so a tap on it is the strip's.
func attach_hint(label: Label) -> void:
	hint = label
	if label.get_parent() != self:
		if label.get_parent() != null:
			label.reparent(self, false)
		else:
			add_child(label)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	label.clip_text = true
	label.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_layout_hint()


## The tone disc's rect in the strip, in the strip's own coordinates (empty for the pill).
func disc_rect() -> Rect2:
	if not strip:
		return Rect2()
	return Rect2(Vector2(STRIP_PAD, (size.y - DISC) * 0.5), Vector2(DISC, DISC))


## The chevron's rect in the strip, in the strip's own coordinates (empty for the pill).
func chevron_rect() -> Rect2:
	if not strip:
		return Rect2()
	return Rect2(Vector2(size.x - STRIP_PAD - CHEVRON, (size.y - CHEVRON) * 0.5), Vector2(CHEVRON, CHEVRON))


## The disc's tone, the icon on it and the icon's color (white), for the look tests.
func disc_color() -> Color:
	return _disc_color


func disc_icon() -> Texture2D:
	return _disc_icon


func disc_icon_color() -> Color:
	return _disc_icon_color


func _apply_shape() -> void:
	if strip:
		theme_type_variation = &"StatusStrip"
		custom_minimum_size = Vector2(0.0, STRIP_MIN_H)
		size_flags_horizontal = Control.SIZE_FILL
		alignment = HORIZONTAL_ALIGNMENT_LEFT
	else:
		theme_type_variation = &"StatusPill"
		custom_minimum_size = Vector2(0.0, MIN_HEIGHT)
		size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		alignment = HORIZONTAL_ALIGNMENT_CENTER
	icon_alignment = HORIZONTAL_ALIGNMENT_LEFT


func _apply() -> void:
	_apply_shape()
	var filled: bool = StatusStyle.filled_icon(state_id) or (on_card and not strip)
	var filled_icon: Texture2D = UiIcon.status(state_id, filled) if state_id != &"" else null
	# The strip draws its icon on the disc itself (_draw), so the button has none.
	icon = null if strip else filled_icon
	_disc_icon = filled_icon if strip else null
	_apply_text()
	if state_id != &"":
		_apply_style()
	_layout_hint()
	queue_redraw()


func _apply_text() -> void:
	if state_id == &"":
		return
	text = tr(word_key())
	# The name stays short (40 max); STATUS_A11Y is a 120-character description slot (game-copy §1.2).
	accessibility_name = text
	accessibility_description = tr(&"STATUS_A11Y").format({"word": text, "hint": tr(hint_key())})
	if show_new_dot:
		accessibility_description += " " + tr(&"STATUS_NEW_A11Y")


func _apply_style() -> void:
	_styling = true
	begin_bulk_theme_override()
	var tone: Color = get_theme_color(StringName("tone_%s" % StatusStyle.tone(state_id)), ThemeBuilder.PALETTE_TYPE)
	# The override would shadow the Theme's own box for this type, so drop it before reading the base.
	remove_theme_stylebox_override(&"normal")
	var base: StyleBoxFlat = get_theme_stylebox(&"normal", &"StatusStrip" if strip else &"StatusPill") as StyleBoxFlat
	var box: StyleBoxFlat = base.duplicate() as StyleBoxFlat
	var down: StyleBoxFlat
	var word: Color = get_theme_color(&"ink", ThemeBuilder.PALETTE_TYPE)
	var icon_color: Color = tone
	if strip:
		_style_strip(box, tone)
	else:
		box.border_color = tone
		var kind: StatusStyle.Kind = StatusStyle.kind(state_id)
		if on_card and (kind == StatusStyle.Kind.NORMAL or kind == StatusStyle.Kind.PEAK):
			box.bg_color = get_theme_color(&"surface", ThemeBuilder.PALETTE_TYPE)
		match kind:
			StatusStyle.Kind.PEAK:
				box.shadow_color = UiPalette.faded(tone, 0.35)
				box.shadow_size = 8
			StatusStyle.Kind.CARE:
				box.bg_color = get_theme_color(&"care_fill", ThemeBuilder.PALETTE_TYPE)
				box.set_border_width_all(3)
			StatusStyle.Kind.STOP:
				box.bg_color = tone
				word = get_theme_color(&"on_tone", ThemeBuilder.PALETTE_TYPE)
				icon_color = word
	down = box.duplicate() as StyleBoxFlat
	down.bg_color = UiPalette.pressed(box.bg_color)
	for slot: StringName in [&"normal", &"hover", &"disabled", &"normal_mirrored", &"hover_mirrored"]:
		add_theme_stylebox_override(slot, box)
	for slot: StringName in [&"pressed", &"hover_pressed", &"pressed_mirrored", &"hover_pressed_mirrored"]:
		add_theme_stylebox_override(slot, down)
	for slot: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_hover_pressed_color",
			&"font_focus_color", &"font_disabled_color"]:
		add_theme_color_override(slot, word)
	for slot: StringName in [&"icon_normal_color", &"icon_hover_color", &"icon_pressed_color",
			&"icon_hover_pressed_color", &"icon_focus_color", &"icon_disabled_color"]:
		add_theme_color_override(slot, icon_color)
	end_bulk_theme_override()
	_styling = false
	queue_redraw()


## The strip's plate: no border but for `unhealthy` and `moldy` (3 pt, the tone), room for the disc on the left,
## the chevron on the right and the hint under the word. The disc takes the tone, its icon on_tone (white).
func _style_strip(box: StyleBoxFlat, tone: Color) -> void:
	var kind: StatusStyle.Kind = StatusStyle.kind(state_id)
	if kind == StatusStyle.Kind.CARE or kind == StatusStyle.Kind.STOP:
		box.border_color = tone
		box.set_border_width_all(STRIP_CARE_BORDER)
	box.content_margin_left = STRIP_PAD * 2.0 + DISC
	box.content_margin_right = STRIP_PAD * 2.0 + CHEVRON
	box.content_margin_top = STRIP_PAD_V
	box.content_margin_bottom = STRIP_PAD_V + (_hint_line_height() if hint_shown and hint != null else 0.0)
	_disc_color = tone
	_disc_icon_color = get_theme_color(&"on_tone", ThemeBuilder.PALETTE_TYPE)
	_chevron_color = get_theme_color(&"ink_muted", ThemeBuilder.PALETTE_TYPE)


## The hint's one line, in its own font and size. Read through the strip's own theme lookups: a text size change
## reaches the strip before the hint inside it, so the hint's own lookups would still give the old size here.
func _hint_line_height() -> float:
	if hint == null:
		return 0.0
	var type: StringName = hint.theme_type_variation if hint.theme_type_variation != &"" else &"Label"
	var font: Font = get_theme_font(&"font", type)
	return font.get_height(get_theme_font_size(&"font_size", type)) if font != null else 0.0


## The hint sits under the word in the text column, between the disc and the chevron. It's laid out even while
## hidden, so its width always says how much room a hint has.
func _layout_hint() -> void:
	if hint == null:
		return
	hint.visible = strip and hint_shown
	if not strip:
		return
	var h: float = _hint_line_height()
	var left: float = STRIP_PAD * 2.0 + DISC
	hint.position = Vector2(left, size.y - STRIP_PAD_V - h)
	hint.size = Vector2(maxf(size.x - left - STRIP_PAD * 2.0 - CHEVRON, 0.0), h)


func _animate_change() -> void:
	var tw: Tween = create_tween().set_parallel(true)
	modulate.a = 0.0
	tw.tween_property(self, "modulate:a", 1.0, UiMotion.STATUS_FADE)
	if not UiMotion.reduce:
		pivot_offset = size * 0.5
		var pulse: Tween = create_tween()
		pulse.tween_property(self, "scale", Vector2.ONE * UiMotion.STATUS_PULSE, UiMotion.STATUS_FADE * 0.5) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		pulse.tween_property(self, "scale", Vector2.ONE, UiMotion.STATUS_FADE * 0.5)


func _draw() -> void:
	if strip:
		_draw_strip()
	elif show_new_dot:
		var c: Color = get_theme_color(&"select", ThemeBuilder.PALETTE_TYPE)
		draw_circle(Vector2(size.x - DOT * 0.5, DOT * 0.5), DOT * 0.5, c)


## The disc and its icon, the chevron, and the new dot at the top right inside the plate (a select mark on a plate,
## never on the scene, ux §26.2.1).
func _draw_strip() -> void:
	var disc: Rect2 = disc_rect()
	draw_circle(disc.get_center(), DISC * 0.5, _disc_color, true, -1.0, true)
	if _disc_icon != null:
		var r: Rect2 = Rect2(disc.get_center() - Vector2.ONE * DISC_ICON * 0.5, Vector2.ONE * DISC_ICON)
		draw_texture_rect(_disc_icon, r, false, _disc_icon_color)
	var chevron: Texture2D = UiIcon.texture(&"ui_chevron_right")
	if chevron != null:
		draw_texture_rect(chevron, chevron_rect(), false, _chevron_color)
	if show_new_dot:
		var c: Color = get_theme_color(&"select", ThemeBuilder.PALETTE_TYPE)
		draw_circle(Vector2(size.x - STRIP_PAD - DOT * 0.5, DOT), DOT * 0.5, c, true, -1.0, true)
