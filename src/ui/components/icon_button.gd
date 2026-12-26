class_name IconButton
extends Button
## IconButton (ux-design §17): a circle on a plate, a 24 pt ink icon. Used for settings, share, close and back.
## Icon-only, so the accessibility name is required.
## B (ux §26.3, b.css .ib, U4): a surface_alt disc. The HUD's top plate sets `side` to PLATE_SIZE, B's 44 pt;
## sheets and the counter keep SIZE until their owners move them (their framing is measured against it).
## `locked` dims the icon and adds D-043's lock badge, and the button still takes taps, so its owner can explain
## why (Share while moldy, ux §26.4).

const SIZE: float = 48.0
const PLATE_SIZE: float = 44.0

@export var icon_id: StringName = &"ui_settings":
	set(v):
		icon_id = v
		if is_node_ready():
			icon = UiIcon.texture(icon_id)
@export var a11y_key: StringName = &""
## The button's width and height (its tap target).
@export var side: float = SIZE:
	set(v):
		side = v
		if is_node_ready():
			custom_minimum_size = Vector2(v, v)
var locked: bool = false:
	set(v):
		locked = v
		if is_node_ready():
			theme_type_variation = &"IconButtonLocked" if v else &"IconButton"
		queue_redraw()


func _init(id: StringName = &"ui_settings", key: StringName = &"") -> void:
	icon_id = id
	a11y_key = key


func _ready() -> void:
	auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	theme_type_variation = &"IconButtonLocked" if locked else &"IconButton"
	custom_minimum_size = Vector2(side, side)
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	expand_icon = false
	text = ""
	icon = UiIcon.texture(icon_id)
	_refresh_text()
	button_down.connect(UiMotion.press.bind(self, true))
	button_up.connect(UiMotion.press.bind(self, false))
	pressed.connect(func() -> void: UiFeedback.send(self, &"tap"))


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		_refresh_text()


func _draw() -> void:
	if locked:
		ActionBarButton.draw_lock_badge(self, Vector2(size.x - ActionBarButton.LOCK * 0.5, ActionBarButton.LOCK * 0.5))


func _refresh_text() -> void:
	if is_node_ready():
		accessibility_name = tr(a11y_key) if a11y_key != &"" else ""
