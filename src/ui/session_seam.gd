class_name SessionSeam
extends RefCounted
## The Phase 5 Session calls the UI makes (ux-design §21.2, §21.5, §21.10), in one thin place. They are T1's
## agreed API (t1-core, 39b58f2): notification_permission(), set_notifications_enabled(), open_notification_
## settings(), erase_all_data(), alert_offer_pending(), mark_alert_offered(), and the signals
## notification_permission_changed(state) and data_erased(). Calls go through has_method(), so the UI builds
## and runs whether or not T1's commit is merged: with no API, the alert row reads `unavailable` (hidden) and
## erase reports ERR_UNAVAILABLE. Tests put a stand-in in `override`.

const UNAVAILABLE: StringName = &"unavailable"
const NOT_ASKED: StringName = &"not_asked"
const ASKING: StringName = &"asking"
const GRANTED: StringName = &"granted"
const DENIED: StringName = &"denied"

## Tests only: answers in place of the Session when set. Cleared by the tests' after_each.
static var override: Object = null


static func _target(s: Object) -> Object:
	return override if override != null else s


static func _has(s: Object, method: StringName) -> bool:
	var t: Object = _target(s)
	return t != null and t.has_method(method)


## One of UNAVAILABLE, NOT_ASKED, ASKING, GRANTED or DENIED.
static func permission(s: Object) -> StringName:
	if not _has(s, &"notification_permission"):
		return UNAVAILABLE
	var v: Variant = _target(s).call(&"notification_permission")
	return StringName(str(v))


## The player's intent (SettingsStore.notifications): the toggle shows it once iOS has allowed alerts.
static func intent(s: Object) -> bool:
	var t: Object = _target(s)
	if t != null and t.has_method(&"alert_intent"):
		return bool(t.call(&"alert_intent"))
	var g: GameSession = t as GameSession
	if g != null and g.get_settings() != null:
		return g.get_settings().notifications
	return false


## The toggle and the offer's "Turn on alert". True when it's on and allowed right now.
static func set_alert(s: Object, on: bool) -> bool:
	if not _has(s, &"set_notifications_enabled"):
		return false
	return bool(_target(s).call(&"set_notifications_enabled", on))


## "Open iOS Settings". False when nothing could open (desktop).
static func open_settings(s: Object) -> bool:
	if not _has(s, &"open_notification_settings"):
		return false
	return bool(_target(s).call(&"open_notification_settings"))


## "Erase everything". OK, or the error; ERR_UNAVAILABLE before T1's API is in.
static func erase(s: Object) -> Error:
	if not _has(s, &"erase_all_data"):
		return ERR_UNAVAILABLE
	var v: Variant = _target(s).call(&"erase_all_data")
	return int(v) as Error


## &"warning", &"away" or &"" (ux §21.10).
static func offer_pending(s: Object) -> StringName:
	if not _has(s, &"alert_offer_pending"):
		return &""
	return StringName(str(_target(s).call(&"alert_offer_pending")))


static func mark_offered(s: Object) -> void:
	if _has(s, &"mark_alert_offered"):
		_target(s).call(&"mark_alert_offered")


## Connects `cb` to the Session's (or the stand-in's) signal when it has one. Returns true when connected.
static func listen(s: Object, signal_name: StringName, cb: Callable) -> bool:
	var t: Object = _target(s)
	if t == null or not t.has_signal(signal_name) or t.is_connected(signal_name, cb):
		return false
	t.connect(signal_name, cb)
	return true
