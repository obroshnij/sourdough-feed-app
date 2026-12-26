class_name NativeBridge
extends RefCounted
## The game's one way to the native share sheet and the system text size (architecture §18.2, data-models §11.4,
## ADR-022). Session owns one (Session.get_native_bridge()). The backend is the stand-in on desktop, Android and in
## tests (supported false), and the SourdoughIOS plugin on the iPhone from wave 1.
## Rule 6: the share sheet opens only from the player's tap, the image goes alone (no caption, D-128), and the app
## sends nothing itself.

## The sheet closed: true when the player sent or saved the image. Only the boolean, never an app or activity name.
signal share_finished(completed: bool)
## The player opened the app from one of our notifications (Notifier's id). Session passes it on to the Bus.
signal notification_opened(kind: StringName)

## False on desktop and in tests (the stand-in).
var supported: bool = false
var backend: NativeBridgeBackend = null
## True from an accepted share_image() until share_finished.
var _sharing: bool = false


func _init(bridge_backend: NativeBridgeBackend = null) -> void:
	backend = bridge_backend if bridge_backend != null else NativeBridgeBackend.new()
	supported = backend.is_supported()
	backend.share_finished.connect(_on_share_finished)
	backend.notification_opened.connect(_on_notification_opened)


## Opens the share sheet with the image at `path`, which must be a file under OS.get_cache_dir() (is_share_path()).
## OK when the sheet opens (share_finished follows), ERR_UNAVAILABLE on the stand-in, ERR_BUSY while a sheet is
## open, ERR_FILE_BAD_PATH for any other path. The image goes alone: no caption (D-128).
func share_image(path: String) -> Error:
	if not supported:
		return ERR_UNAVAILABLE
	if _sharing:
		return ERR_BUSY
	if not is_share_path(path):
		return ERR_FILE_BAD_PATH
	var err: Error = backend.share_image(path)
	if err == OK:
		_sharing = true
	return err


## True while a sheet is open.
func is_sharing() -> bool:
	return _sharing


## The raw UIContentSizeCategory value, or "" (the stand-in, or unknown).
func text_size_category() -> String:
	return backend.text_size_category()


## True when `path` names a file inside the app's cache folder (OS.get_cache_dir()), with no "." or ".." parts.
## user:// and res:// paths are turned into absolute paths first.
static func is_share_path(path: String) -> bool:
	return is_under(path, OS.get_cache_dir())


## True when `path` names a file strictly inside the folder `dir` (both absolute after globalizing), with no "."
## or ".." parts. Pure string work, for tests.
static func is_under(path: String, dir: String) -> bool:
	if path.is_empty() or dir.is_empty():
		return false
	var p: String = ProjectSettings.globalize_path(path).replace("\\", "/")
	var d: String = ProjectSettings.globalize_path(dir).replace("\\", "/").trim_suffix("/")
	if d.is_empty() or not p.begins_with(d + "/"):
		return false
	var rest: String = p.substr(d.length() + 1)
	if rest.is_empty() or rest.ends_with("/"):
		return false
	for part: String in rest.split("/"):
		if part.is_empty() or part == "." or part == "..":
			return false
	return true


func _on_share_finished(completed: bool) -> void:
	_sharing = false
	share_finished.emit(completed)


func _on_notification_opened(kind: StringName) -> void:
	notification_opened.emit(kind)
