class_name SdButton
extends Button
## PrimaryButton (56 tall, butter), SecondaryButton (52, white) and TextButton (44, no fill), ux-design §17.
## Text and the accessibility name come only from tr() keys. Whoever disables one also shows the reason
## (AC-12.9), for example with a ReasonLabel under it.
## B (ux §26.3, U3): Primary and Secondary are sticker buttons. Their press is the Theme's 3 pt move onto a 1 pt
## drop edge, so they don't take UiMotion's 0.96 scale. With reduce motion on they use the Theme's *Still twins
## (no move, the fill 8% darker), picked again on every press because the setting can change while one is
## shown. A button whose owner set another type (the HUD's LidPill) keeps it and the scale press.

enum Variant { PRIMARY, SECONDARY, TEXT }

const MIN_HEIGHTS: Dictionary[Variant, float] = {Variant.PRIMARY: 56.0, Variant.SECONDARY: 52.0, Variant.TEXT: 44.0}
const MIN_WIDTH: float = 64.0
const TYPES: Dictionary[Variant, StringName] = {
	Variant.PRIMARY: &"PrimaryButton", Variant.SECONDARY: &"SecondaryButton", Variant.TEXT: &"TextButton",
}

@export var variant: Variant = Variant.SECONDARY:
	set(v):
		variant = v
		_apply_variant()
@export var text_key: StringName = &"":
	set(v):
		text_key = v
		_refresh_text()
## Defaults to text_key.
@export var a11y_key: StringName = &""
## The Bus.feedback moment a tap sends (ux §15): &"tap" for most buttons, &"mix", &"discard" or &"name" for
## those moments, &"" for none.
var feedback_moment: StringName = &"tap"


func _init(key: StringName = &"", kind: Variant = Variant.SECONDARY) -> void:
	text_key = key
	variant = kind


func _ready() -> void:
	auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	focus_mode = Control.FOCUS_ALL
	clip_text = false
	text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	_apply_variant()
	_refresh_text()
	button_down.connect(_on_press.bind(true))
	button_up.connect(_on_press.bind(false))
	pressed.connect(func() -> void: UiFeedback.send(self, feedback_moment))


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		_refresh_text()


func _apply_variant() -> void:
	theme_type_variation = _wanted_type()
	custom_minimum_size = Vector2(MIN_WIDTH, MIN_HEIGHTS[variant])


## The Theme type for the variant now: a sticker variant's *Still twin while reduce motion is on.
func _wanted_type() -> StringName:
	var type: StringName = TYPES[variant]
	if UiMotion.reduce and ThemeBuilder.STILL_TYPES.has(type):
		return ThemeBuilder.STILL_TYPES[type]
	return type


## True while this button wears one of the variant types (or their twins), not an owner's own type.
func _wears_variant_type() -> bool:
	return TYPES.values().has(theme_type_variation) or ThemeBuilder.STILL_TYPES.values().has(theme_type_variation)


func _is_sticker() -> bool:
	return ThemeBuilder.STICKER_TYPES.has(theme_type_variation) \
		or ThemeBuilder.STILL_TYPES.values().has(theme_type_variation)


func _on_press(down: bool) -> void:
	if down and _wears_variant_type():
		theme_type_variation = _wanted_type()
	if _is_sticker():
		scale = Vector2.ONE
	else:
		UiMotion.press(self, down)


func _refresh_text() -> void:
	if not is_node_ready():
		return
	text = tr(text_key) if text_key != &"" else ""
	var key: StringName = a11y_key if a11y_key != &"" else text_key
	accessibility_name = tr(key) if key != &"" else ""
