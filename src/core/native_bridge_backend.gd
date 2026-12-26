class_name NativeBridgeBackend
extends RefCounted
## The seam under NativeBridge (architecture §18.2, data-models §11.4). This base class is the stand-in that runs on
## the Mac, Android and in every test: nothing is supported, sharing answers ERR_UNAVAILABLE and the text size
## category is "". DeviceNativeBridgeBackend talks to the SourdoughIOS plugin (wave 1). Tests subclass this to
## record calls and emit the signals themselves.

## The system share sheet closed. `completed` is true when the player sent or saved the image. Only the boolean.
signal share_finished(completed: bool)
## The player opened the app from one of our notifications; `kind` is Notifier's id.
signal notification_opened(kind: StringName)


## False on the stand-in. True only where the plugin answers.
func is_supported() -> bool:
	return false


## Opens the system share sheet with the image at `path` and returns at once; share_finished follows. The stand-in
## opens nothing.
func share_image(_path: String) -> Error:
	return ERR_UNAVAILABLE


## The raw UIContentSizeCategory value ("UICTContentSizeCategoryL"), or "" when unknown.
func text_size_category() -> String:
	return ""
