class_name Haptics
extends RefCounted
## The haptics hook (D-059). Every haptic goes through play(moment): it looks up the moment's pulse and sends
## it to the backend, only when SettingsStore.haptics is on. Session owns one and plays it for every
## Bus.feedback(moment), so T3 emits Bus.feedback and never vibrates itself. Sound is separate: T2 plays the
## moment's sound from the same signal whatever this setting says (ux-design §15: haptics off loses nothing).
##
## Pulses are short and soft, first values to judge on the iPhone (D-059). A moment not in PATTERNS is valid
## on the Bus (it may have a sound) but never vibrates.

## moment id -> Vector2(duration in ms, amplitude 0..1).
const PATTERNS: Dictionary[StringName, Vector2] = {
	&"tap": Vector2(10.0, 0.25),
	&"tick": Vector2(6.0, 0.15),
	&"toggle_on": Vector2(12.0, 0.3),
	&"toggle_off": Vector2(8.0, 0.2),
	&"mix": Vector2(18.0, 0.35),
	&"discard": Vector2(35.0, 0.5),
	&"settle": Vector2(35.0, 0.5),
	&"name": Vector2(20.0, 0.4),
	&"status": Vector2(8.0, 0.2),
	&"poke": Vector2(8.0, 0.2),
	# Phase 6B (D-099): T2's JarLid sends these. Both medium, started at mix's pulse. Placeholders to judge on the
	# iPhone 13 Pro with the lid in hand. Their sounds come from the lid's state change, not from Bus.feedback.
	&"lid_free": Vector2(18.0, 0.35),
	&"lid_snug": Vector2(18.0, 0.35),
	# Phase 6B (D-104, ux §23.2): T2's JarHold sends these when the lift starts and when the jar lands. The lift is
	# medium (lid_free's pulse), the set down light (tap's). Placeholders to judge on the iPhone 13 Pro. Their
	# sounds come from JarHold's state change, not from Bus.feedback.
	&"jar_lift": Vector2(18.0, 0.35),
	&"jar_set_down": Vector2(10.0, 0.25),
	# Phase 6C (D-107, ux §24.8): the hand feed's moments, sent by T2 and T3. Placeholders started at the nearest
	# existing pulse (light at tap's, selection at tick's, medium at mix's), to judge on the iPhone 13 Pro.
	# feed_bound is sent twice for "two light". The applied feed keeps the existing settle.
	&"feed_hold": Vector2(10.0, 0.25),
	&"feed_tick": Vector2(6.0, 0.15),
	&"feed_target": Vector2(18.0, 0.35),
	&"feed_bound": Vector2(10.0, 0.25),
	&"stir_circle": Vector2(10.0, 0.25),
	&"stir_done": Vector2(18.0, 0.35),
	# Phase 6D (ux §25.11, audio §11.2): a bag, the jug or the spoon bumps the lid while it is on. T2 sends it once
	# per bump; its sound has the same id. Light, tap's pulse, a placeholder to judge on the iPhone 13 Pro.
	# feed_target stays until 6C's removal (wave 3).
	&"lid_bump": Vector2(10.0, 0.25),
}

var backend: HapticsBackend = null
var settings: SettingsStore = null


func _init(haptics_backend: HapticsBackend = null, settings_store: SettingsStore = null) -> void:
	backend = haptics_backend if haptics_backend != null else HapticsBackend.new()
	settings = settings_store


## Plays `moment`'s pulse. Returns true when a pulse went to the backend: false when haptics are off, or
## the moment has no pattern.
func play(moment: StringName) -> bool:
	if settings != null and not settings.haptics:
		return false
	if not PATTERNS.has(moment):
		return false
	var p: Vector2 = PATTERNS[moment]
	backend.vibrate(moment, roundi(p.x), p.y)
	return true
