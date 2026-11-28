class_name SettingsSheet
extends Sheet
## Settings (ux-design §14.3): text size | Sound, Volume, Vibration | Reduce motion, Keep messages on screen,
## Time-lapse on return, in 3 groups split by dividers with no titles. The Warning alert row waits for
## D-057's iOS plugin. Volume is 0 to 100% in 10% steps: each step ticks, the release previews the level
## (Bus.feedback &"preview"); it is dimmed while Sound is off. Both are in-app settings because
## Godot 4.7.2 can't read the phone's text size or reduce-motion values. "Change text size" is 2 taps:
## the gear, then a size chip (ux-design §7).

signal text_scale_chosen(text_scale: float)
signal reduce_motion_toggled(on: bool)
## &"haptics", &"keep_messages", &"sound" or &"show_time_lapse".
signal toggle_changed(setting: StringName, on: bool)
## The volume slider moved (0..1); `done` on release.
signal volume_changed(value: float, done: bool)

const SIZE_KEYS: Array[StringName] = [&"SETTINGS_TEXT_STANDARD", &"SETTINGS_TEXT_LARGE", &"SETTINGS_TEXT_LARGEST"]

var size_label: Label = null
var size_chips: Array[Chip] = []
var reduce_motion_row: ToggleRow = null
var haptics_row: ToggleRow = null
var keep_messages_row: ToggleRow = null
var sound_row: ToggleRow = null
var time_lapse_row: ToggleRow = null
var volume_label: Label = null
var volume_slider: HSlider = null
## ux §17: the slider thumb is 28 pt.
const THUMB: int = 28
var _group := ButtonGroup.new()
var _syncing: bool = false


func _init() -> void:
	sheet_id = &"settings"
	title_key = &"SETTINGS_TITLE"
	height_kind = Sheet.Height.FULL


func _build_content(box: VBoxContainer) -> void:
	size_label = Label.new()
	size_label.name = "TextSizeLabel"
	size_label.theme_type_variation = &"SectionLabel"
	size_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	size_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(size_label)
	var flow := HFlowContainer.new()
	flow.name = "TextSizes"
	flow.add_theme_constant_override(&"h_separation", 8)
	flow.add_theme_constant_override(&"v_separation", 8)
	box.add_child(flow)
	for i: int in SIZE_KEYS.size():
		var chip := Chip.new(SIZE_KEYS[i])
		chip.name = "Size%d" % i
		chip.button_group = _group
		chip.toggled.connect(_on_size_toggled.bind(i))
		flow.add_child(chip)
		size_chips.append(chip)
	box.add_child(HSeparator.new())
	sound_row = _toggle(box, &"SETTINGS_SOUND", &"sound")
	volume_label = Label.new()
	volume_label.name = "VolumeLabel"
	volume_label.theme_type_variation = &"SectionLabel"
	volume_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	box.add_child(volume_label)
	volume_slider = HSlider.new()
	volume_slider.name = "Volume"
	volume_slider.min_value = 0.0
	volume_slider.max_value = 1.0
	volume_slider.step = 0.1
	volume_slider.value = 1.0
	volume_slider.custom_minimum_size = Vector2(0, 48)
	volume_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_slider()
	volume_slider.value_changed.connect(func(v: float) -> void:
		if not _syncing:
			UiFeedback.send(self, &"tick")
			volume_changed.emit(v, false))
	volume_slider.drag_ended.connect(func(changed: bool) -> void:
		if changed and not _syncing:
			volume_changed.emit(volume_slider.value, true)
			UiFeedback.send(self, &"preview"))
	box.add_child(volume_slider)
	haptics_row = _toggle(box, &"SETTINGS_HAPTICS", &"haptics")
	box.add_child(HSeparator.new())
	reduce_motion_row = ToggleRow.new(&"SETTINGS_REDUCE_MOTION")
	reduce_motion_row.name = "ReduceMotion"
	reduce_motion_row.toggled.connect(func(on: bool) -> void:
		if not _syncing:
			reduce_motion_toggled.emit(on))
	box.add_child(reduce_motion_row)
	keep_messages_row = _toggle(box, &"SETTINGS_KEEP_MESSAGES", &"keep_messages")
	time_lapse_row = _toggle(box, &"SETTINGS_TIME_LAPSE", &"show_time_lapse")
	sound_row.toggled.connect(func(on: bool) -> void: _set_volume_enabled(on))


## ux §14.3: track 6, fill accent, disabled in the disabled color while Sound is off.
func _style_slider() -> void:
	var track := StyleBoxFlat.new()
	track.bg_color = UiPalette.SURFACE_ALT
	track.border_color = UiPalette.OUTLINE
	track.set_border_width_all(1)
	track.set_corner_radius_all(3)
	track.content_margin_top = 3
	track.content_margin_bottom = 3
	var fill := StyleBoxFlat.new()
	fill.bg_color = UiPalette.ACCENT
	fill.set_corner_radius_all(3)
	fill.content_margin_top = 3
	fill.content_margin_bottom = 3
	volume_slider.add_theme_stylebox_override(&"slider", track)
	volume_slider.add_theme_stylebox_override(&"grabber_area", fill)
	volume_slider.add_theme_stylebox_override(&"grabber_area_highlight", fill)
	# ux §14.3 and §17: a 28 pt thumb (the row's 48 pt height is the hit area), accent, a disabled twin.
	volume_slider.add_theme_icon_override(&"grabber", thumb_texture(UiPalette.ACCENT))
	volume_slider.add_theme_icon_override(&"grabber_highlight", thumb_texture(UiPalette.pressed(UiPalette.ACCENT)))
	volume_slider.add_theme_icon_override(&"grabber_disabled", thumb_texture(UiPalette.DISABLED))


## A THUMB x THUMB filled circle with a soft edge.
static func thumb_texture(c: Color) -> Texture2D:
	var grad := Gradient.new()
	grad.set_color(0, c)
	grad.set_color(1, Color(c, 0.0))
	grad.add_point(0.92, c)
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = THUMB
	tex.height = THUMB
	return tex


func _set_volume_enabled(on: bool) -> void:
	volume_slider.editable = on
	volume_slider.modulate.a = 1.0 if on else 0.5
	volume_label.modulate.a = 1.0 if on else 0.5


func _toggle(box: VBoxContainer, key: StringName, setting: StringName) -> ToggleRow:
	var row := ToggleRow.new(key)
	row.name = String(setting).capitalize().replace(" ", "")
	row.toggled.connect(func(on: bool) -> void:
		if not _syncing:
			toggle_changed.emit(setting, on))
	box.add_child(row)
	return row


## Shows the stored haptics and keep-messages values without emitting.
func sync_toggles(store: SettingsStore) -> void:
	_syncing = true
	haptics_row.set_pressed_no_signal(store.haptics)
	keep_messages_row.set_pressed_no_signal(store.keep_messages)
	sound_row.set_pressed_no_signal(store.sound)
	time_lapse_row.set_pressed_no_signal(store.show_time_lapse)
	volume_slider.value = store.master_volume
	_set_volume_enabled(store.sound)
	for row: ToggleRow in [haptics_row, keep_messages_row, sound_row, time_lapse_row]:
		row.queue_redraw()
	_syncing = false


## Shows the stored values without emitting.
func sync_from(text_scale: float, reduce_motion: bool) -> void:
	_syncing = true
	var idx: int = TypeScale.index_of(text_scale)
	for i: int in size_chips.size():
		size_chips[i].set_pressed_no_signal(i == idx)
		size_chips[i].toggled.emit(i == idx)
	reduce_motion_row.set_pressed_no_signal(reduce_motion)
	reduce_motion_row.queue_redraw()
	_syncing = false


func _refresh_text() -> void:
	super._refresh_text()
	if size_label != null:
		size_label.text = tr(&"SETTINGS_TEXT_SIZE")
	if volume_label != null:
		volume_label.text = tr(&"SETTINGS_VOLUME")
		volume_slider.accessibility_name = tr(&"SETTINGS_VOLUME")


func _on_size_toggled(on: bool, index: int) -> void:
	if on and not _syncing:
		text_scale_chosen.emit(TypeScale.SCALES[index])
