class_name DeviceNativeBridgeBackend
extends NativeBridgeBackend
## The SourdoughIOS plugin's backend (architecture §18.2, D-128). Wave 0 holds only the seam: for_platform() gives
## the stand-in everywhere until the plugin is built against the verified 4.7.2 source in wave 1. Off iOS it is
## always the stand-in, so the Mac and the tests never need the plugin.

## The plugin's singleton name (wave 1).
const SINGLETON: String = "SourdoughIOS"


## The backend for this platform: the stand-in (NativeBridgeBackend) in wave 0, everywhere.
static func for_platform() -> NativeBridgeBackend:
	return NativeBridgeBackend.new()
