class_name NotifierBackends
extends RefCounted
## Picks the notification backend (D-057, D-072): DeviceNotifierBackend when the plugin's singleton exists (the
## iOS export with the plugin linked), else the NotifierBackend stand-in (desktop, headless, Android, tests, or a
## plugin with a different API).
##
## This lives apart from DeviceNotifierBackend on purpose. With the factory inside that class (a static function
## naming its own class_name), every editor import ended with "35 ObjectDB instances were leaked at exit" and
## "32 resources still in use at exit" (Godot 4.7.2, found by bisect in Phase 5). Here it imports clean.


## The backend for this device. `wall_clock` is Session's clock; its real_now_unix() turns fire times into delays.
static func for_platform(wall_clock: Clock = null) -> NotifierBackend:
	var singleton: Object = null
	if Engine.has_singleton(DeviceNotifierBackend.SINGLETON_NAME):
		singleton = Engine.get_singleton(DeviceNotifierBackend.SINGLETON_NAME)
	return choose(singleton, wall_clock)


## The choice itself, with the singleton passed in (tests pass a fake, or null).
static func choose(singleton: Object, wall_clock: Clock = null) -> NotifierBackend:
	if singleton == null or not DeviceNotifierBackend.has_api(singleton):
		return NotifierBackend.new()
	return DeviceNotifierBackend.new(singleton, wall_clock)
