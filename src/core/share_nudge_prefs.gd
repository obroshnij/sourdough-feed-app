class_name ShareNudgePrefs
extends RefCounted
## What Notifier.plan_share() reads about the player (data-models §11.3, architecture §18.3): copied from
## SettingsStore and the permission state, so the plan reads no singletons.

## SettingsStore.share_reminder.
var enabled: bool = true
## SettingsStore.share_offer_seen.
var offer_seen: bool = false
## iOS notification permission granted now.
var permission_granted: bool = false
## SettingsStore.share_time_min, minutes after local midnight.
var time_min: int = SettingsStore.SHARE_TIME_DEFAULT
## SettingsStore.last_share_at(now): real unix s, 0 never.
var last_share_unix: int = 0
## SettingsStore.share_pause_until_unix: real unix s, 0 none.
var pause_until_unix: int = 0


## The prefs from `settings` as of `now_unix`, with the permission state.
static func from_settings(settings: SettingsStore, granted: bool, now_unix: int) -> ShareNudgePrefs:
	var p := ShareNudgePrefs.new()
	p.permission_granted = granted
	if settings == null:
		return p
	p.enabled = settings.share_reminder
	p.offer_seen = settings.share_offer_seen
	p.time_min = settings.share_time_min
	p.last_share_unix = settings.last_share_at(now_unix)
	p.pause_until_unix = settings.share_pause_until_unix
	return p
