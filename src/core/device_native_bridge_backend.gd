class_name DeviceNativeBridgeBackend
extends NativeBridgeBackend
## The real backend on the iPhone (architecture §18.1 to §18.3, ADR-021 to ADR-023, D-128). It wraps two native
## singletons, each optional:
## - SourdoughIOS, our own plugin (native/ios/, ios/plugins/SourdoughIOS.gdip): share_image(path), its signal
##   share_finished(completed) and text_size_category(). Without it nothing is supported and sharing answers
##   ERR_UNAVAILABLE, as on the stand-in.
## - NotificationSchedulerPlugin (D-072), whose notification_opened(notification_data) carries the tapped
##   notification's native id. That id maps back to our kind through DeviceNotifierBackend.POOL_BASE, so every
##   pool there is covered (warning_signs, share_nudge, and the dev overlay's test, which is the warning's own text).
##
## for_platform() gives the stand-in (NativeBridgeBackend) off iOS, and on iOS when neither singleton is there or
## answers our API. So the Mac and the tests never need a plugin.
##
## What the plugins do, read from their source (and what this class does about it):
## - SourdoughIOS emits share_finished deferred, on the main thread, once per open sheet, with only the boolean:
##   the activity type (which app) is dropped in native code (rule 6, §18.2).
## - The notification plugin emits notification_opened synchronously, also from inside its initialize() for a tap
##   that arrived while Godot was loading. Session builds the notifier backend (which calls initialize()) before it
##   wires this bridge, so this class re-emits the kind deferred: by the next idle frame Session is listening and
##   buffers it until session_ready (§18.3). For that cold-start path, this backend must be built (and connected)
##   before NotifierBackends.for_platform() runs. [src; the cold start is unverified on the device]
## - The notification plugin also emits notification_opened when one of our notifications is delivered while the
##   app is in the foreground (its willPresentNotification), with no tap. Session cancels both kinds at launch and
##   resume, so that happens only in a race at the fire time, or for the dev overlay's test notification.

## Our plugin's singleton name (ios/plugins/SourdoughIOS.gdip, native/ios/sourdough_ios/).
const SINGLETON: String = "SourdoughIOS"
## The notification plugin's singleton name (DeviceNotifierBackend.SINGLETON_NAME).
const NOTIFICATION_SINGLETON: String = "NotificationSchedulerPlugin"
## The key of the native id in the notification plugin's notification_data (v6.0, NotificationData).
const NOTIFICATION_ID_KEY: String = "notification_id"

## SourdoughIOS, or null when it isn't linked or doesn't answer our API.
var plugin: Object = null
## NotificationSchedulerPlugin, or null.
var notifications: Object = null
## Our id -> its first native id. DeviceNotifierBackend.POOL_BASE unless a test passes its own.
var pools: Dictionary[String, int] = {}


## The backend for this device: this class on iOS when either singleton answers, else the stand-in.
static func for_platform() -> NativeBridgeBackend:
	if OS.get_name() != "iOS":
		return NativeBridgeBackend.new()
	var share: Object = Engine.get_singleton(SINGLETON) if Engine.has_singleton(SINGLETON) else null
	var notes: Object = null
	if Engine.has_singleton(NOTIFICATION_SINGLETON):
		notes = Engine.get_singleton(NOTIFICATION_SINGLETON)
	return choose(share, notes)


## The choice itself, with the singletons passed in (tests pass fakes, or null): the stand-in when neither answers.
static func choose(share_plugin: Object, notification_plugin: Object,
		native_pools: Dictionary[String, int] = DeviceNotifierBackend.POOL_BASE) -> NativeBridgeBackend:
	var share: Object = share_plugin if has_api(share_plugin) else null
	var notes: Object = notification_plugin if has_notification_api(notification_plugin) else null
	if share == null and notes == null:
		return NativeBridgeBackend.new()
	var script: GDScript = load("res://src/core/device_native_bridge_backend.gd")
	return script.new(share, notes, native_pools)


## True when `singleton` has SourdoughIOS's three members.
static func has_api(singleton: Object) -> bool:
	return singleton != null and singleton.has_method(&"share_image") \
		and singleton.has_method(&"text_size_category") and singleton.has_signal(&"share_finished")


## True when `singleton` has the notification plugin's tap signal.
static func has_notification_api(singleton: Object) -> bool:
	return singleton != null and singleton.has_signal(&"notification_opened")


## Our kind for a native notification id: the id of the POOL_BASE pool it falls in, with the dev overlay's test
## (Notifier.TEST_ID) read as the warning, whose title and body it sends. &"" for an id that isn't ours.
static func kind_for_native_id(native_id: int,
		native_pools: Dictionary[String, int] = DeviceNotifierBackend.POOL_BASE) -> StringName:
	for id: String in native_pools:
		var base: int = native_pools[id]
		if native_id >= base and native_id < base + DeviceNotifierBackend.POOL_SIZE:
			return StringName(Notifier.WARNING_ID if id == Notifier.TEST_ID else id)
	return &""


## The native id in the notification plugin's notification_data, or -1.
static func native_id_of(notification_data: Dictionary) -> int:
	var raw: Variant = notification_data.get(NOTIFICATION_ID_KEY, -1)
	if raw is int:
		return raw
	if raw is float:
		return int(raw)
	if raw is String and (raw as String).is_valid_int():
		return (raw as String).to_int()
	return -1


func _init(share_plugin: Object = null, notification_plugin: Object = null,
		native_pools: Dictionary[String, int] = DeviceNotifierBackend.POOL_BASE) -> void:
	pools = native_pools
	if has_api(share_plugin):
		plugin = share_plugin
		plugin.connect(&"share_finished", _on_plugin_share_finished)
	if has_notification_api(notification_plugin):
		notifications = notification_plugin
		notifications.connect(&"notification_opened", _on_plugin_notification_opened)


## True when our plugin answers. The notification taps work without it.
func is_supported() -> bool:
	return plugin != null


## Hands the file at `path` (made absolute) to the system share sheet. OK when it opened, ERR_BUSY while one is
## open, ERR_FILE_NOT_FOUND when there is no such file, ERR_UNAVAILABLE without the plugin.
func share_image(path: String) -> Error:
	if plugin == null:
		return ERR_UNAVAILABLE
	var answer: int = int(plugin.call(&"share_image", ProjectSettings.globalize_path(path)))
	return answer as Error


## The raw UIContentSizeCategory value ("UICTContentSizeCategoryL"), or "" without the plugin.
func text_size_category() -> String:
	if plugin == null:
		return ""
	return str(plugin.call(&"text_size_category"))


func _on_plugin_share_finished(completed: bool) -> void:
	share_finished.emit(completed)


## A tap (or a foreground delivery) of one of our notifications. Ids that aren't ours are ignored.
func _on_plugin_notification_opened(notification_data: Dictionary) -> void:
	var kind: StringName = kind_for_native_id(native_id_of(notification_data), pools)
	if kind == &"":
		return
	notification_opened.emit.call_deferred(kind)
