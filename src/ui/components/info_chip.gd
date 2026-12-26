class_name InfoChip
extends PanelContainer
## B's info chip (ux §26.3, U5): one reading in the top tag. Art's icon (16 pt, ink_muted) and the reading
## (Figtree Medium 16, ink) on a surface_alt pill, 30 tall, 8 pt before the icon and 10 after the text.
## Not a button: the whole name block is one (the readings card, ux 6A). The text never wraps or trims: the HUD's
## fit ladder drops a chip before one could overflow (ux §22.1).

const HEIGHT: float = 30.0
const ICON: float = 16.0
## Between the icon and the text (b_home: gap 5).
const GAP: int = 5

var icon_rect: TextureRect = null
var label: Label = null
## The icon on show (art's id, such as &"info_thermo"), or &"" for none.
var icon_id: StringName = &""


func _init() -> void:
	theme_type_variation = &"InfoChip"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(0.0, HEIGHT)
	var row := HBoxContainer.new()
	row.name = "Row"
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override(&"separation", GAP)
	add_child(row)
	icon_rect = TextureRect.new()
	icon_rect.name = "Icon"
	icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon_rect.custom_minimum_size = Vector2(ICON, ICON)
	icon_rect.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(icon_rect)
	label = Label.new()
	label.name = "Text"
	label.theme_type_variation = &"InfoChipLabel"
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(label)


func _notification(what: int) -> void:
	if what == NOTIFICATION_THEME_CHANGED:
		_tint()


## Shows a reading: art's icon and the text, already formatted from the copy (the HUD's reading args).
func set_reading(id: StringName, text: String) -> void:
	if id != icon_id:
		icon_id = id
		icon_rect.texture = UiIcon.texture(id) if id != &"" else null
	label.text = text
	_tint()


## The chip's width on screen for `text` at the current text size: its padding, the icon, the gap and the text.
func width_for(text: String) -> float:
	var font: Font = label.get_theme_font(&"font")
	if font == null:
		return 0.0
	var box: StyleBox = get_theme_stylebox(&"panel")
	var pad: float = box.get_margin(SIDE_LEFT) + box.get_margin(SIDE_RIGHT) if box != null else 0.0
	return pad + ICON + float(GAP) + font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0,
		label.get_theme_font_size(&"font_size")).x


## The icon takes ink_muted, the text ink (the InfoChipLabel type): one look for every reading (rule 7, AC-38.12).
func _tint() -> void:
	if is_inside_tree():
		icon_rect.modulate = get_theme_color(&"ink_muted", ThemeBuilder.PALETTE_TYPE)
