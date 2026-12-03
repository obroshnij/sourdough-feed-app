class_name AlertRow
extends VBoxContainer
## Settings row 2, the warning alert (ux-design §21.5, D-025, D-057, D-074): the toggle, its note, and an
## "Open iOS Settings" button when iOS says no. `show_state()` draws one of the permission states:
## - unavailable (no plugin): the row and its divider are hidden;
## - 1 not_asked: Off, SETTINGS_WARNING_ALERT_NOTE; a tap asks (the owner calls set_notifications_enabled);
## - 2 asking: the thumb has slid On (120 ms) and the row is inert, with no spinner;
## - 3 granted with the intent on: On with the check; 3b granted, intent off: Off;
## - 4 and 5 denied: Off and disabled, NOTIF_PERM_DENIED_NOTE and a full-width SecondaryButton.
## Changes: 2 to 4 slides the thumb back (200 ms, CUBIC EASE_IN_OUT), crossfades the note and reveals the
## button (180 ms fade and height); back to 3 slides On (120 ms), crossfades and collapses the button. Reduce
## motion: all at once, with a 120 ms note crossfade. Status is words, never color alone.

## The player tapped the toggle (the new value).
signal toggled_by_player(on: bool)
signal open_settings_pressed()

const SLIDE_ON_S: float = 0.12
const SLIDE_BACK_S: float = 0.20
const NOTE_S: float = 0.18
const NOTE_REDUCED_S: float = 0.12
const BUTTON_S: float = 0.18

var toggle: ToggleRow = null
var note: Label = null
var open_button: SdButton = null
var button_slot: ClipSlot = null
## The divider under the row, hidden with it.
var divider: Control = null
var state: StringName = &""
var intent: bool = false
var _note_key: StringName = &""
var _note_tween: Tween = null
var _syncing: bool = false


func _ready() -> void:
	name = "WarningAlert"
	add_theme_constant_override(&"separation", 4)
	toggle = ToggleRow.new(&"SETTINGS_WARNING_ALERT")
	toggle.name = "Toggle"
	toggle.toggled.connect(_on_toggled)
	add_child(toggle)
	note = Label.new()
	note.name = "Note"
	note.theme_type_variation = &"HintLabel"
	note.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(note)
	open_button = SdButton.new(&"NOTIF_OPEN_SETTINGS_BTN", SdButton.Variant.SECONDARY)
	open_button.name = "OpenSettings"
	open_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	open_button.pressed.connect(func() -> void: open_settings_pressed.emit())
	button_slot = ClipSlot.new(open_button, 8.0)
	button_slot.name = "OpenSettingsSlot"
	button_slot.tween_s = BUTTON_S
	button_slot.present = false
	add_child(button_slot)
	_set_note(&"SETTINGS_WARNING_ALERT_NOTE", false)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and note != null and _note_key != &"":
		note.text = tr(_note_key)


## Draws `new_state` (SessionSeam's ids) with the player's `new_intent`. `animate`: run the §21.5 motion.
func show_state(new_state: StringName, new_intent: bool, animate: bool) -> void:
	var was: StringName = state
	state = new_state
	intent = new_intent
	var shown: bool = state != SessionSeam.UNAVAILABLE and state != &""
	visible = shown
	if divider != null:
		divider.visible = shown
	if not shown:
		return
	var motion: bool = animate and is_visible_in_tree() and was != &""
	var denied: bool = state == SessionSeam.DENIED
	var on: bool = state == SessionSeam.ASKING or (state == SessionSeam.GRANTED and intent)
	_syncing = true
	if toggle.button_pressed != on or toggle.is_sliding():
		var secs: float = 0.0
		if motion:
			secs = SLIDE_BACK_S if not on else SLIDE_ON_S
		if not on and motion:
			toggle.slide_to(on, secs, Tween.TRANS_CUBIC, Tween.EASE_IN_OUT)
		else:
			toggle.slide_to(on, secs)
	toggle.disabled = denied
	# Asking: inert, but drawn as usual (no dimming, no spinner).
	toggle.mouse_filter = Control.MOUSE_FILTER_IGNORE if state == SessionSeam.ASKING else Control.MOUSE_FILTER_STOP
	toggle.focus_mode = Control.FOCUS_NONE if state == SessionSeam.ASKING or denied else Control.FOCUS_ALL
	toggle.queue_redraw()
	_syncing = false
	_set_note(&"NOTIF_PERM_DENIED_NOTE" if denied else &"SETTINGS_WARNING_ALERT_NOTE", motion)
	button_slot.animate = motion and not UiMotion.reduce
	button_slot.present = denied


func is_inert() -> bool:
	return toggle.mouse_filter == Control.MOUSE_FILTER_IGNORE


func is_animating() -> bool:
	return toggle.is_sliding() or button_slot.is_animating() or (_note_tween != null and _note_tween.is_running())


func _set_note(key: StringName, motion: bool) -> void:
	if key == _note_key:
		return
	_note_key = key
	if _note_tween != null and _note_tween.is_valid():
		_note_tween.kill()
	if not motion:
		note.text = tr(key)
		note.modulate.a = 1.0
		return
	var half: float = (NOTE_REDUCED_S if UiMotion.reduce else NOTE_S) * 0.5 * UiMotion.time_scale
	_note_tween = create_tween()
	_note_tween.tween_property(note, "modulate:a", 0.0, half)
	_note_tween.tween_callback(func() -> void: note.text = tr(_note_key))
	_note_tween.tween_property(note, "modulate:a", 1.0, half)


func _on_toggled(on: bool) -> void:
	if _syncing:
		return
	if on:
		toggle.slide_after_tap(SLIDE_ON_S)
	toggled_by_player.emit(on)
