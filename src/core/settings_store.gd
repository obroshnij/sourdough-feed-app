class_name SettingsStore
extends RefCounted
## Player preferences in user://settings.cfg (ConfigFile), kept apart from the save so a bad save never
## resets them, and the reverse (data-models.md §9.1, SAVE-18). The settings sheet (ux-design §14) changes
## these fields on Session.get_settings(), then calls Session.save_settings(), which writes the file and
## emits Bus.settings_changed.

const SECTION: String = "prefs"
## 1.0, 1.25 or 1.5. Scales Theme font sizes only, never content_scale_factor (architecture §9.1).
const TEXT_SCALES: Array[float] = [1.0, 1.25, 1.5]
## The one-time warning-alert offer (D-074, ux-design §21.10): none, then armed by a trigger, then done once the
## card has appeared. Only "Erase all data" goes back to none.
const ALERT_OFFER_NONE: StringName = &"none"
const ALERT_OFFER_ARMED_WARNING: StringName = &"armed_warning"
const ALERT_OFFER_ARMED_AWAY: StringName = &"armed_away"
const ALERT_OFFER_DONE: StringName = &"done"
const ALERT_OFFER_STATES: Array[StringName] = [ALERT_OFFER_NONE, ALERT_OFFER_ARMED_WARNING, ALERT_OFFER_ARMED_AWAY,
	ALERT_OFFER_DONE]
## Phase 8: the share reminder's time row (data-models §11.1), minutes after local midnight, and the backoff count.
const SHARE_TIME_DEFAULT: int = 18 * 60
const SHARE_TIME_MIN: int = 8 * 60
const SHARE_TIME_MAX: int = 21 * 60 + 30
const SHARE_TIME_STEP: int = 30
const SHARE_UNANSWERED_MAX: int = 3

var path: String = "user://settings.cfg"
var text_scale: float = 1.0
## Tier A glass and reduced VFX (architecture §8.1).
var reduce_effects: bool = false
var reduce_motion: bool = false
## "Show time-lapse on return" (game-mechanics §8). Off skips the time-lapse; the summary card still shows.
var show_time_lapse: bool = true
## "Haptics" (ux-design §15): on by default. Every haptic moment also has a sound, so off loses nothing.
var haptics: bool = true
## "Keep messages on screen" (ux-design §12, §16): toasts and cards stay until dismissed instead of
## auto-hiding. Off by default.
var keep_messages: bool = false
## Phase 4 (D-025, D-057). The one opt-in "warning signs" notification: the player's intent. Off until the
## player turns it on. It only schedules while the OS permission is granted too (Session, Phase 5).
var notifications: bool = false
## Phase 5. True once the game has asked iOS for notification permission. The plugin can't tell "never asked"
## from "denied", so after the first ask a missing permission means denied (Session.notification_permission()).
var notifications_asked: bool = false
## Phase 5 (D-074). One of ALERT_OFFER_STATES. Session arms it and reads it (Session.alert_offer_pending()).
var alert_offer: StringName = ALERT_OFFER_NONE
## Phase 6B (D-096, D-099, architecture §14.4). True once T3's HOLD_COACH_HELD coach mark has shown (ux-design
## §23.7, the first time the jar is held), so it shows only once. Optional on load: a file from before 6B has no
## key and reads false. No save version bump, because settings.cfg is apart from the save. "Erase all data" sets
## it back to false.
var hold_coach_seen: bool = false
## Phase 6B (D-099). True once T3's HOLD_COACH_INVITE coach mark has shown (ux-design §23.7, the first idle main
## screen after the tour with bubbles at the glass), so it shows only once. The same rules as hold_coach_seen:
## optional on load, no save version bump, and "Erase all data" sets it back to false.
var hold_invite_seen: bool = false
## 6D (architecture §17.6, §17.8). Real time (unix seconds) when T3 last showed the counter's routine note
## (COUNTER_NOTE_ROUTINE), 0 never. Session.routine_note_due() reads it for the 7-day rule; a time later than now
## is stale and reads as never (QA-P6-36). The same rules as hold_coach_seen: optional on load, not in the save,
## and "Erase all data" sets it back to 0.
var routine_note_unix: int = 0
## 6D (a T3 ask). How many times the counter has opened, counted by T3. The same rules: optional on load, not in
## the save, and "Erase all data" sets it back to 0.
var counter_visits: int = 0

## Phase 8 (data-models §11.1, architecture §18.3), the daily share reminder. Every key follows the hold_coach_seen
## rules: optional on load (a missing or bad key gives the default), never in the save, and "Erase all data" resets
## it. Start over keeps every setting (gd-p8).
## The player's intent for the reminder. The nudge only schedules once share_offer_seen is true and iOS permission is
## granted. "Not now" on the offer card sets it false.
var share_reminder: bool = true
## Minutes after local midnight, SHARE_TIME_MIN to SHARE_TIME_MAX in steps of SHARE_TIME_STEP. Anything else on load
## gives SHARE_TIME_DEFAULT (18:00).
var share_time_min: int = SHARE_TIME_DEFAULT
## True once ux's share offer card has shown (after the first share, or at the first idle main screen on Day 3), or
## once the player changes the reminder row in Settings (Session.set_share_reminder(), ux §26.5).
var share_offer_seen: bool = false
## Real time (unix s) of the last completed share, 0 never. Read it with last_share_at(), where a time later than now
## reads as 0 (the routine_note_unix rule).
var last_share_unix: int = 0
## Delivered nudges with no completed share between them, 0 to SHARE_UNANSWERED_MAX. A completed share sets it to 0.
var share_unanswered: int = 0
## Real time (unix s) before which no nudge is planned, 0 none. Set to share_planned_unix + 7 days when
## share_unanswered reaches SHARE_UNANSWERED_MAX.
var share_pause_until_unix: int = 0
## Real time (unix s) of the pending nudge, 0 none. At launch or resume, a time in the past counts as delivered.
var share_planned_unix: int = 0


func _init(file_path: String = "user://settings.cfg") -> void:
	path = file_path


## Missing or unreadable file: defaults. A missing key keeps its default. Never touches the save.
func load_settings() -> void:
	if not FileAccess.file_exists(path):
		return
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return
	_read(cfg)


## Every field from `cfg`; a missing or bad key gives its default (an empty ConfigFile gives all defaults).
## Keys this version doesn't know are ignored, with no error: an older file's sound and volume keys (removed
## by D-081, the phone's own controls do both) load quietly and drop out on the next save.
func _read(cfg: ConfigFile) -> void:
	var ts: Variant = cfg.get_value(SECTION, "text_scale", 1.0)
	text_scale = 1.0
	if typeof(ts) == TYPE_FLOAT and TEXT_SCALES.has(ts):
		text_scale = ts
	reduce_effects = _bool(cfg, "reduce_effects", false)
	reduce_motion = _bool(cfg, "reduce_motion", false)
	show_time_lapse = _bool(cfg, "show_time_lapse", true)
	haptics = _bool(cfg, "haptics", true)
	keep_messages = _bool(cfg, "keep_messages", false)
	notifications = _bool(cfg, "notifications", false)
	notifications_asked = _bool(cfg, "notifications_asked", false)
	var offer: Variant = cfg.get_value(SECTION, "alert_offer", String(ALERT_OFFER_NONE))
	alert_offer = ALERT_OFFER_NONE
	if (typeof(offer) == TYPE_STRING or typeof(offer) == TYPE_STRING_NAME) \
			and ALERT_OFFER_STATES.has(StringName(str(offer))):
		alert_offer = StringName(str(offer))
	hold_coach_seen = _bool(cfg, "hold_coach_seen", false)
	hold_invite_seen = _bool(cfg, "hold_invite_seen", false)
	routine_note_unix = _int(cfg, "routine_note_unix", 0)
	counter_visits = _int(cfg, "counter_visits", 0)
	share_reminder = _bool(cfg, "share_reminder", true)
	share_time_min = _int(cfg, "share_time_min", SHARE_TIME_DEFAULT)
	if not is_share_time(share_time_min):
		share_time_min = SHARE_TIME_DEFAULT
	share_offer_seen = _bool(cfg, "share_offer_seen", false)
	last_share_unix = _int(cfg, "last_share_unix", 0)
	share_unanswered = _int(cfg, "share_unanswered", 0)
	if share_unanswered > SHARE_UNANSWERED_MAX:
		share_unanswered = 0
	share_pause_until_unix = _int(cfg, "share_pause_until_unix", 0)
	share_planned_unix = _int(cfg, "share_planned_unix", 0)


func save_settings() -> Error:
	var cfg := ConfigFile.new()
	cfg.set_value(SECTION, "text_scale", text_scale)
	cfg.set_value(SECTION, "reduce_effects", reduce_effects)
	cfg.set_value(SECTION, "reduce_motion", reduce_motion)
	cfg.set_value(SECTION, "show_time_lapse", show_time_lapse)
	cfg.set_value(SECTION, "haptics", haptics)
	cfg.set_value(SECTION, "keep_messages", keep_messages)
	cfg.set_value(SECTION, "notifications", notifications)
	cfg.set_value(SECTION, "notifications_asked", notifications_asked)
	cfg.set_value(SECTION, "alert_offer", String(alert_offer))
	cfg.set_value(SECTION, "hold_coach_seen", hold_coach_seen)
	cfg.set_value(SECTION, "hold_invite_seen", hold_invite_seen)
	cfg.set_value(SECTION, "routine_note_unix", routine_note_unix)
	cfg.set_value(SECTION, "counter_visits", counter_visits)
	cfg.set_value(SECTION, "share_reminder", share_reminder)
	cfg.set_value(SECTION, "share_time_min", share_time_min)
	cfg.set_value(SECTION, "share_offer_seen", share_offer_seen)
	cfg.set_value(SECTION, "last_share_unix", last_share_unix)
	cfg.set_value(SECTION, "share_unanswered", share_unanswered)
	cfg.set_value(SECTION, "share_pause_until_unix", share_pause_until_unix)
	cfg.set_value(SECTION, "share_planned_unix", share_planned_unix)
	return cfg.save(path)


## True when `minutes` is a reminder time the settings row offers: SHARE_TIME_MIN to SHARE_TIME_MAX, on a
## SHARE_TIME_STEP step.
static func is_share_time(minutes: int) -> bool:
	return minutes >= SHARE_TIME_MIN and minutes <= SHARE_TIME_MAX and minutes % SHARE_TIME_STEP == 0


## last_share_unix as of `now_unix`: 0 when never, or when it is later than now (a clock set back; stale).
func last_share_at(now_unix: int) -> int:
	return 0 if last_share_unix > now_unix else last_share_unix


## Every field back to its default, in memory only.
func reset_to_defaults() -> void:
	_read(ConfigFile.new())


## "Erase all data" (D-062): deletes settings.cfg and resets every field to its default. OK when there was no
## file. The fields reset even when the delete fails, so the next save_settings() writes defaults.
func erase() -> Error:
	reset_to_defaults()
	if not FileAccess.file_exists(path):
		return OK
	return DirAccess.remove_absolute(path)


## A whole number of 0 or more; a missing, negative or non-integer value gives `fallback`.
func _int(cfg: ConfigFile, key: String, fallback: int) -> int:
	var v: Variant = cfg.get_value(SECTION, key, fallback)
	if typeof(v) == TYPE_INT:
		var n: int = v
		return n if n >= 0 else fallback
	return fallback


func _bool(cfg: ConfigFile, key: String, fallback: bool) -> bool:
	var v: Variant = cfg.get_value(SECTION, key, fallback)
	if typeof(v) == TYPE_BOOL:
		var b: bool = v
		return b
	return fallback
