class_name ShareCardView
extends SubViewport
## The share card (architecture §18.2 step 3, ux §26.4.1, b_share_card_1080): a 2D SubViewport of 1080 x 1350 px laid
## out in points on a 360 x 450 pt canvas (size_2d_override, stretched 3 times, so text oversamples and stays crisp).
## It draws one frame (UPDATE_ONCE) and is read back as the image that goes to iOS. Every slot comes from one
## ShareCardData, so the picture and the words come from one state (rule 2):
## - the jar picture (T2's ShareCapture, its own card rig and backdrop) fills the card
## - top left: the name (Fraunces, fit to 85% before it ellipsizes) and "{stage} · since {date}"
## - top right: the Day sticker, "DAY" (the label's uppercase flag; the catalog says "Day") over the numeral, and the
##   round-day ribbon under it on day 7, 30, 100 and 365
## - the status pill (the HUD's StatusPill: icon and word, never color alone, rule 7)
## - a white panel of up to 3 tiles: Tallest rise, Last feed, the place; a tile with no data is left out
## - the wordmark
## The honest card (rule 5, ux §26.4.1) has "Day N · since {date}" under the name, no sticker or ribbon, no Tallest
## rise tile, and the HUD's own word and border ("At risk" for unhealthy).
## Headless (the test runner) nothing can be drawn: card_image() answers the jar picture itself, as ShareCapture does.

## The card's pixels and the point canvas they are laid out on.
const PX := Vector2i(1080, 1350)
const PT := Vector2i(360, 450)
const MARGIN: float = 20.0
const STICKER: float = 90.0
const STICKER_EDGE: float = 2.5
const STICKER_DROP: float = 4.0
## The numeral's widest run inside the sticker (4 digits shrink to it).
const NUMERAL_MAX_W: float = 66.0
const PILL_H: float = 34.0
const PANEL_SIDE: float = 16.0
const PANEL_H: float = 62.0
const PANEL_BOTTOM: float = 38.0
const PANEL_RADIUS: int = 20
const PANEL_EDGE: int = 2
const PANEL_DROP: float = 4.0
const PILL_GAP: float = 12.0
## The tile dividers: short and quiet (b_share_card_1080), the outline role at half strength.
const DIVIDER_H: float = 40.0
const DIVIDER_ALPHA: float = 0.5
const WORDMARK_BOTTOM: float = 6.0
## Not words: the separator in "Steady · since Nov 11, 2026" and "1:2:2 · rye", and the rise's unit ("2.4×"),
## as the counter plate's JOIN (game-copy §3.9.2 gives the shapes).
const JOIN: String = " · "
const TIMES: String = "×"
## Type on the card, in points on the 360 pt canvas (b_share_card_1080: 1080 px is 3 x 360 pt).
const NAME_PT: int = 36
const LINE_PT: int = 17
const DAY_PT: int = 13
const DAY_TRACK: int = 2
const NUMERAL_PT: int = 44
const RIBBON_PT: int = 13
const VALUE_PT: int = 20
const TILE_LABEL_PT: int = 14
const WORDMARK_PT: int = 17

static var _theme: Theme = null

var data: ShareCardData = null
var root: Control = null
var picture: TextureRect = null
var name_label: FitLabel = null
var line_label: Label = null
var sticker: Control = null
var day_label: Label = null
var numeral_label: Label = null
var ribbon: PanelContainer = null
var ribbon_label: Label = null
var status_pill: StatusPill = null
var panel: PanelContainer = null
var tiles: HBoxContainer = null
var wordmark: Label = null


func _init() -> void:
	size = PX
	size_2d_override = PT
	size_2d_override_stretch = true
	transparent_bg = false
	disable_3d = true
	gui_disable_input = true
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	render_target_clear_mode = SubViewport.CLEAR_MODE_ALWAYS


func _ready() -> void:
	root = Control.new()
	root.name = "Card"
	root.theme = card_theme()
	root.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	root.position = Vector2.ZERO
	root.size = Vector2(PT)
	add_child(root)
	var backdrop := ColorRect.new()
	backdrop.name = "Backdrop"
	backdrop.color = ShareCapture.CARD_COLOR
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(backdrop)
	picture = TextureRect.new()
	picture.name = "Picture"
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(picture)
	_build_top()
	_build_bottom()


## The card's theme: the day palette at 100% text (the card never follows the phone's text size or the night), with
## the card's own label types. Built once.
static func card_theme() -> Theme:
	if _theme != null:
		return _theme
	var t: Theme = ThemeBuilder.build(UiPalette.new(), 1.0)
	var on_card: Color = t.get_color(&"on_select", ThemeBuilder.PALETTE_TYPE)
	var ink: Color = t.get_color(&"ink", ThemeBuilder.PALETTE_TYPE)
	var muted: Color = t.get_color(&"ink_muted", ThemeBuilder.PALETTE_TYPE)
	var display: FontVariation = UiFonts.fraunces(UiFonts.WEIGHT_BLACK)
	var day_font: FontVariation = UiFonts.figtree(UiFonts.WEIGHT_EXTRABOLD).duplicate() as FontVariation
	day_font.spacing_glyph = DAY_TRACK
	_card_label(t, &"CardNameLabel", display, NAME_PT, on_card)
	_card_label(t, &"CardLineLabel", UiFonts.figtree(UiFonts.WEIGHT_BOLD), LINE_PT, on_card)
	_card_label(t, &"CardDayLabel", day_font, DAY_PT, ink)
	_card_label(t, &"CardNumeralLabel", display, NUMERAL_PT, ink)
	_card_label(t, &"CardRibbonLabel", UiFonts.figtree(UiFonts.WEIGHT_EXTRABOLD), RIBBON_PT, ink)
	_card_label(t, &"CardValueLabel", UiFonts.figtree(UiFonts.WEIGHT_EXTRABOLD), VALUE_PT, ink)
	_card_label(t, &"CardTileLabel", UiFonts.figtree(UiFonts.WEIGHT_REGULAR), TILE_LABEL_PT, muted)
	_card_label(t, &"CardWordmarkLabel", display, WORDMARK_PT, on_card)
	_theme = t
	return t


static func _card_label(t: Theme, type: StringName, font: Font, pt: int, color: Color) -> void:
	t.set_type_variation(type, &"Label")
	t.set_font(&"font", type, font)
	t.set_font_size(&"font_size", type, pt)
	t.set_color(&"font_color", type, color)
	t.set_constant(&"line_spacing", type, 0)


func _label(type: StringName, node_name: String) -> Label:
	var l := Label.new()
	l.name = node_name
	l.theme_type_variation = type
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _color(role: StringName) -> Color:
	return root.get_theme_color(role, ThemeBuilder.PALETTE_TYPE)


func _build_top() -> void:
	name_label = FitLabel.new()
	name_label.name = "Name"
	name_label.theme_type_variation = &"CardNameLabel"
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_label.position = Vector2(MARGIN, MARGIN - 4.0)
	name_label.size = Vector2(PT.x - MARGIN * 2.0 - STICKER - 8.0, 48.0)
	root.add_child(name_label)
	line_label = _label(&"CardLineLabel", "Line")
	line_label.position = Vector2(MARGIN, MARGIN + 44.0)
	line_label.size = Vector2(PT.x - MARGIN * 2.0, 24.0)
	line_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	line_label.clip_text = true
	root.add_child(line_label)
	sticker = Control.new()
	sticker.name = "Sticker"
	sticker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sticker.position = Vector2(PT.x - MARGIN + 3.0 - STICKER, MARGIN - 3.0)
	sticker.size = Vector2(STICKER, STICKER)
	sticker.draw.connect(_draw_sticker)
	root.add_child(sticker)
	day_label = _label(&"CardDayLabel", "Day")
	day_label.uppercase = true
	day_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	day_label.position = Vector2(0.0, 15.0)
	day_label.size = Vector2(STICKER, 18.0)
	sticker.add_child(day_label)
	numeral_label = _label(&"CardNumeralLabel", "Numeral")
	numeral_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	numeral_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	numeral_label.position = Vector2(0.0, 30.0)
	numeral_label.size = Vector2(STICKER, 48.0)
	sticker.add_child(numeral_label)
	ribbon = PanelContainer.new()
	ribbon.name = "Ribbon"
	ribbon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(ribbon)
	ribbon_label = _label(&"CardRibbonLabel", "Text")
	ribbon_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ribbon.add_child(ribbon_label)


func _build_bottom() -> void:
	status_pill = StatusPill.new()
	status_pill.name = "Status"
	status_pill.focus_mode = Control.FOCUS_NONE
	status_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(status_pill)
	panel = PanelContainer.new()
	panel.name = "Stats"
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.position = Vector2(PANEL_SIDE, PT.y - PANEL_BOTTOM - PANEL_H)
	panel.size = Vector2(PT.x - PANEL_SIDE * 2.0, PANEL_H)
	root.add_child(panel)
	tiles = HBoxContainer.new()
	tiles.name = "Tiles"
	tiles.add_theme_constant_override(&"separation", 0)
	tiles.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(tiles)
	wordmark = _label(&"CardWordmarkLabel", "Wordmark")
	wordmark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	wordmark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	wordmark.position = Vector2(0.0, PT.y - PANEL_BOTTOM + WORDMARK_BOTTOM)
	wordmark.size = Vector2(PT.x, PANEL_BOTTOM - WORDMARK_BOTTOM * 2.0)
	root.add_child(wordmark)
	_style_panels()


func _style_panels() -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = _color(&"surface")
	box.border_color = _color(&"ink")
	box.set_border_width_all(PANEL_EDGE)
	box.set_corner_radius_all(PANEL_RADIUS)
	box.shadow_color = _color(&"ink")
	box.shadow_offset = Vector2(0.0, PANEL_DROP)
	# StyleBoxFlat draws a shadow only from size 1; at 1 it is the drop edge's anti-aliasing, not a blur (as B's
	# stickers in ThemeBuilder).
	box.shadow_size = 1
	box.content_margin_left = 6.0
	box.content_margin_right = 6.0
	box.content_margin_top = 6.0
	box.content_margin_bottom = 6.0
	box.anti_aliasing = true
	panel.add_theme_stylebox_override(&"panel", box)
	var tag := StyleBoxFlat.new()
	tag.bg_color = _color(&"surface")
	tag.border_color = _color(&"ink")
	tag.set_border_width_all(PANEL_EDGE)
	tag.set_corner_radius_all(12)
	tag.shadow_color = _color(&"ink")
	tag.shadow_offset = Vector2(0.0, 2.0)
	tag.shadow_size = 1
	tag.anti_aliasing = true
	tag.content_margin_left = 10.0
	tag.content_margin_right = 10.0
	tag.content_margin_top = 2.0
	tag.content_margin_bottom = 3.0
	ribbon.add_theme_stylebox_override(&"panel", tag)


## The sticker: an accent disc with an ink edge and an ink drop below it (B's sticker look).
func _draw_sticker() -> void:
	var r: float = STICKER * 0.5
	var c := Vector2(r, r)
	sticker.draw_circle(c + Vector2(0.0, STICKER_DROP), r, _color(&"ink"), true, -1.0, true)
	sticker.draw_circle(c, r, _color(&"ink"), true, -1.0, true)
	sticker.draw_circle(c, r - STICKER_EDGE, _color(&"accent"), true, -1.0, true)


## Fills every slot from `card` over the jar picture `jar` (null: the backdrop only).
func show_card(card: ShareCardData, jar: Image) -> void:
	data = card
	picture.texture = ImageTexture.create_from_image(jar) if jar != null and not jar.is_empty() else null
	name_label.set_fit_text(card.name)
	var since: String = Keys.format(&"CARD_SINCE", {"start_unix": card.born_unix}, _utc_offset())
	var lead: String = ""
	if card.honest:
		lead = Keys.format(&"INFO_AGE", {"day": card.day_number})
	elif card.stage_key() != &"":
		lead = tr(card.stage_key())
	line_label.text = since if lead == "" else lead + JOIN + since
	sticker.visible = not card.honest
	# The line stops short of the sticker; the honest card has none, so its line may run the full width.
	line_label.size.x = PT.x - MARGIN * 2.0 - (0.0 if card.honest else STICKER + 4.0)
	day_label.text = tr(&"CARD_DAY_BADGE")
	numeral_label.text = str(card.day_number)
	_fit_numeral()
	sticker.queue_redraw()
	_show_ribbon(card)
	# A fresh state each time, so the pill never plays its change animation into the one drawn frame.
	status_pill.state_id = &""
	status_pill.set_status(card.state_id, card.dormant_cause)
	_build_tiles(card)
	wordmark.text = tr(&"CARD_WORDMARK")
	_place_pill()


## The ribbon key for a round day, or &"" (never on the honest card).
static func ribbon_key(card: ShareCardData) -> StringName:
	if not card.round_day or card.honest:
		return &""
	return StringName("CARD_RIBBON_%d" % card.day_number)


func _show_ribbon(card: ShareCardData) -> void:
	var key: StringName = ribbon_key(card)
	ribbon.visible = key != &""
	if key == &"":
		return
	ribbon_label.text = tr(key)
	var w: float = ribbon.get_combined_minimum_size().x
	ribbon.size = ribbon.get_combined_minimum_size()
	var center_x: float = sticker.position.x + STICKER * 0.5
	ribbon.position = Vector2(minf(center_x - w * 0.5, PT.x - MARGIN * 0.5 - w), sticker.position.y + STICKER - 6.0)


func _fit_numeral() -> void:
	numeral_label.remove_theme_font_size_override(&"font_size")
	var font: Font = numeral_label.get_theme_font(&"font")
	var w: float = font.get_string_size(numeral_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, NUMERAL_PT).x
	if w > NUMERAL_MAX_W:
		numeral_label.add_theme_font_size_override(&"font_size", floori(NUMERAL_PT * NUMERAL_MAX_W / w))


func _place_pill() -> void:
	status_pill.custom_minimum_size = Vector2(0.0, PILL_H)
	status_pill.size = status_pill.get_combined_minimum_size()
	status_pill.position = Vector2(MARGIN, panel.position.y - PILL_GAP - status_pill.size.y)


## The tiles with data, in order: Tallest rise, Last feed, the place (ux §26.4.1). The honest card has no Tallest rise.
static func tile_texts(card: ShareCardData) -> Array[PackedStringArray]:
	var out: Array[PackedStringArray] = []
	if not card.honest and card.best_rise > 0.0:
		out.append(PackedStringArray(["%.1f%s" % [card.best_rise, TIMES], String(tr_key(&"MEMORIAL_STAT_BEST"))]))
	if card.last_ratio_text != "" and not card.last_flours.is_empty():
		var flour: StringName = &"FLOUR_SHORT_BLEND" if card.last_flours.size() > 1 \
			else StringName("FLOUR_SHORT_%s" % Keys.up(card.last_flours[0]))
		out.append(PackedStringArray([card.last_ratio_text + JOIN + tr_key(flour), tr_key(&"CARD_STAT_LAST_FEED")]))
	if card.location != &"":
		out.append(PackedStringArray([Keys.format(&"PLACE_TEMP_C", {"temp": roundi(card.temperature_c)}),
			tr_key(Keys.location(card.location))]))
	return out


static func tr_key(key: StringName) -> String:
	return String(TranslationServer.translate(key))


func _build_tiles(card: ShareCardData) -> void:
	for child: Node in tiles.get_children():
		tiles.remove_child(child)
		child.queue_free()
	var rows: Array[PackedStringArray] = tile_texts(card)
	panel.visible = not rows.is_empty()
	for i: int in rows.size():
		if i > 0:
			var line := ColorRect.new()
			line.name = "Divider%d" % i
			line.color = UiPalette.faded(_color(&"outline"), DIVIDER_ALPHA)
			line.custom_minimum_size = Vector2(1.5, DIVIDER_H)
			line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			line.mouse_filter = Control.MOUSE_FILTER_IGNORE
			tiles.add_child(line)
		var tile := VBoxContainer.new()
		tile.name = "Tile%d" % i
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tile.alignment = BoxContainer.ALIGNMENT_CENTER
		tile.add_theme_constant_override(&"separation", 0)
		tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tiles.add_child(tile)
		var value: Label = _label(&"CardValueLabel", "Value")
		value.text = rows[i][0]
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		value.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		value.clip_text = true
		tile.add_child(value)
		var label: Label = _label(&"CardTileLabel", "Label")
		label.text = rows[i][1]
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		label.clip_text = true
		tile.add_child(label)


func _utc_offset() -> int:
	var s: GameSession = get_node_or_null(^"/root/Session") as GameSession
	return s.local_utc_offset_s() if s != null else 0


## Draws one frame and reads it back: the 1080 x 1350 card. Headless (nothing can draw), the jar picture itself, or a
## backdrop-colored image when there is none, so the share path can still be tested.
func card_image(jar: Image) -> Image:
	if not ShareCapture.can_draw():
		if jar != null and not jar.is_empty():
			var copy: Image = jar.duplicate() as Image
			if copy.get_size() != PX:
				copy.resize(PX.x, PX.y, Image.INTERPOLATE_BILINEAR)
			return copy
		var blank: Image = Image.create_empty(PX.x, PX.y, false, Image.FORMAT_RGB8)
		blank.fill(ShareCapture.CARD_COLOR)
		return blank
	# Two frames for the containers and the name's fit to settle, then one drawn frame.
	await get_tree().process_frame
	await get_tree().process_frame
	render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	var img: Image = get_texture().get_image()
	return img
