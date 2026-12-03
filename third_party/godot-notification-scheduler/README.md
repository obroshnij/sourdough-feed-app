# godot-notification-scheduler v6.0 (iOS)

Local notifications on iOS for the one opt-in "warning signs" alert (D-025, D-057, D-068). Chosen in D-057,
downloaded and reviewed in D-072. MIT license, see `LICENSE` here.

## Provenance

| What | Value |
|---|---|
| Repository | https://github.com/godot-mobile-plugins/godot-notification-scheduler |
| Tag | `v6.0` |
| Commit | `9ba958086e937b7e9fe10fb17e38ed166cea0068` |
| Release file | `NotificationSchedulerPlugin-iOS-v6.0.zip` |
| Size | 208,753 bytes |
| SHA-256 | `83a4b677f54ae7a4a5ba588d28a7957a640a8cf20bdf8c287d0d44ce0d081391` |
| Built against | Godot 4.7 rc2 headers. We run 4.7.2.stable, so the link and the runtime are checked on the iPhone (D-072) |

## What is where

| Path | What | Shipped |
|---|---|---|
| `ios/plugins/NotificationSchedulerPlugin.release.xcframework`, `.debug.xcframework` | The prebuilt static libraries, byte-for-byte from the zip | Linked into the iOS app |
| `ios/plugins/NotificationSchedulerPlugin.gdip` | The plugin config. Our only edit, see below | Read by the iOS export |
| `ios/plugins/NotificationSchedulerPlugin.LICENSE.txt` | A byte-for-byte copy of `LICENSE`, for the credits page (ux-design §21.4) | In the PCK, via the iOS presets' `include_filter` |
| `third_party/godot-notification-scheduler/LICENSE` | The license, from the zip | No |
| `third_party/godot-notification-scheduler/NotificationSchedulerPlugin.gdip` | The original `.gdip`, unedited | No |
| `third_party/godot-notification-scheduler/ios/src/` | The plugin's iOS source at the tag, for review and a rebuild | No |

`third_party/.gdignore` keeps Godot from scanning this folder, so nothing here reaches the project or the PCK.

## Our change to the .gdip

The zip's `.gdip` leaves `system` and `linker_flags` empty, because the addon's editor plugin adds them at export.
We don't install that editor plugin (it can shell out to Ruby) or the addon's GDScript, so the `.gdip` in
`ios/plugins/` lists them itself, copied from the addon's `IOS_FRAMEWORKS` and `IOS_LINKER_FLAGS`:

```
system=["Foundation.framework", "AudioToolbox.framework", "UIKit.framework", "UserNotifications.framework"]
linker_flags=["-ObjC"]
```

AudioToolbox is in the addon's list, though the source imports only Foundation, UIKit and UserNotifications.
It's kept to match upstream.

## Not installed

- `addons/NotificationSchedulerPlugin/` (the editor plugin and the GDScript wrapper)
- `addons/GMPShared/`

`src/core/device_notifier_backend.gd` calls the native singleton (`NotificationSchedulerPlugin`) directly.
`src/core/notifier_backends.gd` picks it when the singleton exists, and the stand-in everywhere else.

## Review (D-072)

The director read the scripts and the native source at tag v6.0. Findings:
- no network calls
- the binary imports only Foundation, UIKit, UserNotifications and Godot classes
- its six object files match the six source files

Behaviors the backend works around (read from the source, documented in `device_notifier_backend.gd`):
- `schedule()` skips an id that is still pending. Each of our ids rotates through 3 native ids.
- `initialize()` re-adds cached notifications that are no longer pending. The backend cancels all its native
  ids once at startup.
- the permission status can't tell "never asked" from "denied". `SettingsStore.notifications_asked` fills the gap.

## Rebuilding

If the prebuilt binary fails against 4.7.2, the fallback is a build from `ios/src/` against 4.7.2 headers,
after asking before any download (D-072).
