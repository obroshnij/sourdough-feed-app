class_name DeviceNotifierBackend
extends NotifierBackend
## The real one (D-007, D-057, D-072): local notifications through the iOS singleton of
## godot-notification-scheduler v6.0 (`ios/plugins/`, source and license in `third_party/`). We call the native
## singleton directly; the addon's GDScript wrapper and editor plugin are not installed. Everything else
## (desktop, headless, Android, a failed plugin) gets the stand-in. NotifierBackends.for_platform() picks.
##
## How the plugin behaves (read from its v6.0 source), and what this class does about it:
## - schedule() skips an id that is still pending, and cancel() is asynchronous. Replacing a notification under
##   one id could therefore lose it. So each of our ids rotates through POOL_SIZE native ids: the old one is
##   cancelled and the new one scheduled under the next id.
## - It keeps its own cache in NSUserDefaults, and at every launch it re-adds any cached notification that is
##   no longer pending, even one already delivered. A pending notification from the last run also survives a
##   kill. So right after initialize() every native id we own is cancelled once (sweep). Session's launch
##   cancel then finds nothing left (D-057: the player is back, nothing to warn about).
## - Permission answers and init arrive as deferred signals on the main thread. has_post_notifications_permission()
##   can't tell "never asked" from "denied"; Session adds that from SettingsStore.notifications_asked.
## - The fire time becomes a delay from the device's wall clock (Clock.real_now_unix(), D-068), at least 1 s:
##   iOS rejects a zero interval.

const SINGLETON_NAME: StringName = &"NotificationSchedulerPlugin"
## Native ids per our id. Each id rotates through POOL_SIZE native ids from its base.
const POOL_BASE: Dictionary[String, int] = {
	Notifier.WARNING_ID: 4100,
	Notifier.TEST_ID: 4200,
	Notifier.SHARE_ID: 4300,
}
const POOL_SIZE: int = 3
const MIN_DELAY_S: int = 1

var plugin: Object = null
var clock: Clock = null
## The plugin's initialize() answer (OK, or ERR_ALREADY_IN_USE when an earlier Session already did it).
var init_error: int = OK
## our id -> the native id scheduled now.
var _live: Dictionary[String, int] = {}
## our id -> how many times it has been scheduled this run (picks the next native id).
var _uses: Dictionary[String, int] = {}


## True when `singleton` has every method and signal this class uses (a different plugin version may not).
static func has_api(singleton: Object) -> bool:
	for m: StringName in [&"initialize", &"has_post_notifications_permission",
			&"request_post_notifications_permission", &"schedule", &"cancel", &"open_app_info_settings"]:
		if not singleton.has_method(m):
			return false
	for s: StringName in [&"post_notifications_permission_granted", &"post_notifications_permission_denied"]:
		if not singleton.has_signal(s):
			return false
	return true


## The dictionary the plugin's schedule() reads (keys from its NotificationData, v6.0): a one-time
## notification `delay` seconds from now. No interval, badge, icon, deeplink or restart_app (its mere presence
## turns that option on).
static func to_plugin_data(native_id: int, id: String, fire_unix: int, title: String, body: String,
		now_unix: int) -> Dictionary:
	return {
		"notification_id": native_id,
		"channel_id": id,
		"title": title,
		"content": body,
		"delay": maxi(MIN_DELAY_S, fire_unix - now_unix),
	}


func _init(singleton: Object, wall_clock: Clock = null) -> void:
	plugin = singleton
	clock = wall_clock if wall_clock != null else SystemClock.new()
	plugin.connect(&"post_notifications_permission_granted", _on_granted)
	plugin.connect(&"post_notifications_permission_denied", _on_denied)
	init_error = int(plugin.call(&"initialize"))
	supported = init_error == OK or init_error == ERR_ALREADY_IN_USE
	if not supported:
		push_warning("NotificationSchedulerPlugin initialize() failed: error %d" % init_error)
		return
	if _has_permission():
		_permission = PERMISSION_GRANTED
	_sweep()


func request_permission() -> bool:
	calls.append("permission")
	if not supported:
		return false
	if _has_permission():
		_set_permission(PERMISSION_GRANTED)
		return true
	_set_permission(PERMISSION_ASKING)
	plugin.call(&"request_post_notifications_permission")
	return false


## iOS answers an already-decided request at once and never prompts again, so asking is the re-read.
func recheck_permission() -> void:
	if not supported or (_permission != PERMISSION_GRANTED and _permission != PERMISSION_DENIED):
		return
	calls.append("recheck")
	plugin.call(&"request_post_notifications_permission")


func open_settings() -> bool:
	calls.append("open_settings")
	return supported and int(plugin.call(&"open_app_info_settings")) == OK


func schedule(id: String, fire_unix: int, title: String, body: String) -> void:
	if not POOL_BASE.has(id):
		push_error("DeviceNotifierBackend: no native ids for '%s'" % id)
		return
	super.schedule(id, fire_unix, title, body)
	if not supported:
		return
	if _live.has(id):
		_cancel_native(_live[id])
		_live.erase(id)
	var uses: int = _uses.get(id, 0)
	_uses[id] = uses + 1
	var native: int = POOL_BASE[id] + uses % POOL_SIZE
	var data: Dictionary = to_plugin_data(native, id, fire_unix, title, body, clock.real_now_unix())
	var err: int = int(plugin.call(&"schedule", data))
	if err == OK:
		_live[id] = native
	else:
		push_warning("NotificationSchedulerPlugin schedule(%d) failed: error %d" % [native, err])


func cancel(id: String) -> void:
	super.cancel(id)
	if supported and _live.has(id):
		_cancel_native(_live[id])
	_live.erase(id)


func cancel_all() -> void:
	super.cancel_all()
	_live.clear()
	if supported:
		_sweep()


## The native ids this class may have used, in every pool.
static func all_native_ids() -> Array[int]:
	var ids: Array[int] = []
	for id: String in POOL_BASE:
		for i: int in POOL_SIZE:
			ids.append(POOL_BASE[id] + i)
	return ids


## Cancels every native id we own (the plugin logs a harmless "not found" for ids it has no record of).
func _sweep() -> void:
	for native: int in all_native_ids():
		_cancel_native(native)


func _cancel_native(native: int) -> void:
	plugin.call(&"cancel", native)


func _has_permission() -> bool:
	return bool(plugin.call(&"has_post_notifications_permission"))


func _on_granted(_permission_name: String) -> void:
	_set_permission(PERMISSION_GRANTED)


func _on_denied(_permission_name: String) -> void:
	_set_permission(PERMISSION_DENIED)
