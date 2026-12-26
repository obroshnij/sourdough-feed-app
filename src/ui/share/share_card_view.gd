class_name ShareCardView
extends SubViewport
## The share card (architecture §18.2 step 3, ux §26.4.1, b_share_card_1080): a 2D SubViewport of 1080 x 1350 px laid
## out in points on a 360 x 450 pt canvas (size_2d_override, stretched 3 times, so text oversamples and stays crisp).
## It draws one frame (UPDATE_ONCE) and is read back as the image that goes to iOS. Every slot comes from one
## ShareCardData, so the picture and the words come from one state (rule 2):
## - the jar picture (T2's ShareCapture, its own card rig and backdrop), scaled so the jar fits between the title block
##   and the status pill: no text ever sits on the jar (coordinator, wave 3). The card around the picture takes the
##   picture's own corner color, so the edge never shows
## - top left: the name (Fraunces, fit to 85%, then 2 lines at 85%, then an ellipsis) and "{stage} · since {date}"
## - top right: the Day sticker, "DAY" (the label's uppercase flag; the catalog says "Day") over the numeral, and the
##   round-day ribbon under it on day 7, 30, 100 and 365
## - the status pill (the HUD's StatusPill: icon and word, never color alone, rule 7)
## - a white panel of up to 3 tiles: Tallest rise, Last feed, the place; a tile with no data is left out. A tile takes
##   the room its words need, and all the values shrink together until every one is whole (tiles_pt)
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
## The jar's bounds in T2's 1080 x 1350 picture: the glass, band and cover projected through the card camera, the
## union over every cover (the loose lid is the tallest, the cloth the widest), so the jar's size on the card never
## changes with the cover. test_phase8_share_card_layout checks it against the rig. Everything is round about the
## jar's axis, so the turn doesn't move it (T2).
const JAR_PX := Rect2(320.0, 213.0, 448.0, 819.0)
## The jar's axis in the picture: the card centers it.
const JAR_AXIS_PX: float = 540.0
## Space between the title block and the jar's top, and between the jar's bottom and the pill row.
const JAR_GAP_TOP: float = 8.0
const JAR_GAP_BOTTOM: float = 6.0
## The jar never grows past the rig's own framing.
const JAR_MAX_SCALE: float = 1.0
## A long name wraps to this many lines at 85% before it ellipsizes.
const NAME_LINES: int = 2
## Picture pixels averaged at each corner for the card's backdrop color.
const EDGE_SAMPLE: int = 4
## The tile dividers: short and quiet (b_share_card_1080), the outline role at half strength.
const DIVIDER_H: float = 40.0
const DIVIDER_ALPHA: float = 0.5
const DIVIDER_W: float = 1.5
## Air on each side of a tile's words.
const TILE_PAD: float = 3.0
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
## The smallest the tiles' values go before one ellipsizes. No ratio a feed can end with needs it: scraping and
## filling the jar over and over gives at most "1:388250:388250", which fits at 13.
const VALUE_MIN_PT: int = 12
const TILE_LABEL_PT: int = 14
const WORDMARK_PT: int = 17

static var _theme: Theme = null

var data: ShareCardData = null
var root: Control = null
var backdrop: ColorRect = null
var picture: TextureRect = null
## The jar's rect on the card, in points, and the picture's scale, after the last layout.
var jar_rect: Rect2 = Rect2()
var jar_scale: float = 1.0
var name_label: Label = null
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
	backdrop = ColorRect.new()
	backdrop.name = "Backdrop"
	backdrop.color = ShareCapture.CARD_COLOR
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(backdrop)
	# Placed by _place_jar(): the whole picture, scaled so the jar fills its slot.
	picture = TextureRect.new()
	picture.name = "Picture"
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_SCALE
	picture.position = Vector2.ZERO
	picture.size = Vector2(PT)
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
	name_label = _label(&"CardNameLabel", "Name")
	name_label.position = Vector2(MARGIN, MARGIN - 4.0)
	name_label.size = Vector2(PT.x - MARGIN * 2.0 - STICKER - 8.0, 48.0)
	name_label.clip_text = true
	name_label.max_lines_visible = NAME_LINES
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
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
	var has_jar: bool = jar != null and not jar.is_empty()
	picture.texture = ImageTexture.create_from_image(jar) if has_jar else null
	backdrop.color = edge_color(jar) if has_jar else ShareCapture.CARD_COLOR
	_fit_name(card.name)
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
	_place_title()
	# Ruling 4: B's white pill with a filled icon (T3a's StatusPill.on_card; care and stop keep the HUD's look).
	status_pill.on_card = true
	_place_pill()
	_place_jar()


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


## The name at 36 pt; if it doesn't fit on one line it shrinks, down to 85%; if it still doesn't fit, it wraps to 2
## lines at 85%, and only then ellipsizes. The label is exactly as tall as its lines, so the title block's bottom is
## where the jar may start.
func _fit_name(value: String) -> void:
	name_label.text = value
	name_label.remove_theme_font_size_override(&"font_size")
	name_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	var font: Font = name_label.get_theme_font(&"font")
	var avail: float = name_label.size.x
	var width: float = font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, NAME_PT).x
	if width > avail:
		var smallest: int = ceili(NAME_PT * FitLabel.MIN_FIT)
		var target: int = clampi(floori(NAME_PT * avail / width), smallest, NAME_PT)
		name_label.add_theme_font_size_override(&"font_size", target)
		if font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, target).x > avail:
			name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var lines: int = clampi(name_label.get_line_count(), 1, NAME_LINES)
	name_label.size.y = lines * name_label.get_line_height() + (lines - 1) * name_label.get_theme_constant(&"line_spacing")


## The line right under the name, as tall as its one line.
func _place_title() -> void:
	line_label.position.y = name_label.position.y + name_label.size.y
	line_label.size.y = line_label.get_line_height()


## The bottom of the words at the top (the name and its line): the jar starts below it.
func title_bottom() -> float:
	return line_label.position.y + line_label.size.y


## The jar's slot runs from under the title block to above the pill row. The picture is scaled so the jar fills the
## slot's height with its axis on the card's center line (never larger than the rig's framing).
func _place_jar() -> void:
	var px_per_pt: float = float(PX.x) / float(PT.x)
	var bounds := Rect2(JAR_PX.position / px_per_pt, JAR_PX.size / px_per_pt)
	var top: float = title_bottom() + JAR_GAP_TOP
	var bottom: float = status_pill.position.y - JAR_GAP_BOTTOM
	jar_scale = minf((bottom - top) / bounds.size.y, JAR_MAX_SCALE)
	picture.size = Vector2(PT) * jar_scale
	picture.position = Vector2(PT.x * 0.5 - JAR_AXIS_PX / px_per_pt * jar_scale, top - bounds.position.y * jar_scale)
	jar_rect = Rect2(picture.position + bounds.position * jar_scale, bounds.size * jar_scale)


## Every rect with words or numbers on the card, by node name (the sticker and ribbon only when shown). None may meet
## jar_rect.
func text_rects() -> Dictionary[String, Rect2]:
	var out: Dictionary[String, Rect2] = {}
	for n: Control in [name_label, line_label, sticker, ribbon, status_pill, panel, wordmark] as Array[Control]:
		if n.visible:
			out[String(n.name)] = Rect2(n.position, n.size)
	return out


## The picture's own backdrop color: the mean of its four corners, so the card around a scaled picture matches it.
static func edge_color(img: Image) -> Color:
	# A sum of samples starts from nothing: UiPalette.CLEAR is all zeros (LINT-COLOR).
	var sum: Color = UiPalette.CLEAR
	var n: int = 0
	var w: int = img.get_width()
	var h: int = img.get_height()
	for corner: Vector2i in [Vector2i(0, 0), Vector2i(w - EDGE_SAMPLE, 0), Vector2i(0, h - EDGE_SAMPLE),
			Vector2i(w - EDGE_SAMPLE, h - EDGE_SAMPLE)]:
		for y: int in EDGE_SAMPLE:
			for x: int in EDGE_SAMPLE:
				sum += img.get_pixel(corner.x + x, corner.y + y)
				n += 1
	var c: Color = sum / float(n)
	c.a = 1.0
	return c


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


## What each tile's words need across, in points, with the values at `pt`: the wider of its value and its label.
static func tile_widths(rows: Array[PackedStringArray], pt: int) -> PackedFloat32Array:
	var t: Theme = card_theme()
	var value_font: Font = t.get_font(&"font", &"CardValueLabel")
	var label_font: Font = t.get_font(&"font", &"CardTileLabel")
	var out := PackedFloat32Array()
	for row: PackedStringArray in rows:
		var value_w: float = value_font.get_string_size(row[0], HORIZONTAL_ALIGNMENT_LEFT, -1, pt).x
		var label_w: float = label_font.get_string_size(row[1], HORIZONTAL_ALIGNMENT_LEFT, -1, tile_label_pt(pt)).x
		out.append(ceilf(maxf(value_w, label_w)) + TILE_PAD * 2.0)
	return out


## A label is never larger than its value.
static func tile_label_pt(pt: int) -> int:
	return mini(TILE_LABEL_PT, pt)


## The one size every value on the row takes: the largest up to VALUE_PT at which all the tiles' words fit whole in
## `room` points, never under VALUE_MIN_PT.
static func tiles_pt(rows: Array[PackedStringArray], room: float) -> int:
	for pt: int in range(VALUE_PT, VALUE_MIN_PT, -1):
		if _sum(tile_widths(rows, pt)) <= room:
			return pt
	return VALUE_MIN_PT


static func _sum(widths: PackedFloat32Array) -> float:
	var total: float = 0.0
	for w: float in widths:
		total += w
	return total


## The panel's inside width less the dividers: the room `count` tiles share.
func _tiles_room(count: int) -> float:
	var box: StyleBox = panel.get_theme_stylebox(&"panel")
	return panel.size.x - box.get_margin(SIDE_LEFT) - box.get_margin(SIDE_RIGHT) - DIVIDER_W * maxi(count - 1, 0)


func _build_tiles(card: ShareCardData) -> void:
	for child: Node in tiles.get_children():
		tiles.remove_child(child)
		child.queue_free()
	var rows: Array[PackedStringArray] = tile_texts(card)
	panel.visible = not rows.is_empty()
	var room: float = _tiles_room(rows.size())
	var pt: int = tiles_pt(rows, room)
	var widths: PackedFloat32Array = tile_widths(rows, pt)
	# Under 1 only when even VALUE_MIN_PT is too wide: the tiles then share the shortage and the longest ellipsizes.
	var squeeze: float = minf(room / maxf(_sum(widths), 1.0), 1.0)
	for i: int in rows.size():
		if i > 0:
			var line := ColorRect.new()
			line.name = "Divider%d" % i
			line.color = UiPalette.faded(_color(&"outline"), DIVIDER_ALPHA)
			line.custom_minimum_size = Vector2(DIVIDER_W, DIVIDER_H)
			line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			line.mouse_filter = Control.MOUSE_FILTER_IGNORE
			tiles.add_child(line)
		var tile := VBoxContainer.new()
		tile.name = "Tile%d" % i
		# Equal tiles, as long as each one's words fit in its share.
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tile.custom_minimum_size.x = floorf(widths[i] * squeeze)
		tile.alignment = BoxContainer.ALIGNMENT_CENTER
		tile.add_theme_constant_override(&"separation", 0)
		tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tiles.add_child(tile)
		var value: Label = _label(&"CardValueLabel", "Value")
		value.text = rows[i][0]
		value.add_theme_font_size_override(&"font_size", pt)
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		value.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		value.clip_text = true
		tile.add_child(value)
		var label: Label = _label(&"CardTileLabel", "Label")
		label.text = rows[i][1]
		label.add_theme_font_size_override(&"font_size", tile_label_pt(pt))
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
	var u: int = ShareTrace.now()
	var img: Image = get_texture().get_image()
	ShareTrace.part("card readback", u)
	return img
