class_name NotifierBackend
extends RefCounted
## Where local notifications go (D-007, D-057). This base is the stand-in used on desktop, headless and in
## tests: it schedules nothing on the device, keeps the pending notifications in memory and records every call.
## DeviceNotifierBackend subclasses it for the iOS plugin (D-072), and NotifierBackends.for_platform() picks
## between the two.
##
## Permission (opt-in, D-025): request_permission() asks the OS. A synchronous backend (this one) answers at
## once; the iOS plugin answers later. Either way every change of permission_state() is announced with
## permission_changed, on the main thread.

## The OS has not answered this run (never asked, or the device can't tell).
const PERMISSION_UNKNOWN: StringName = &"unknown"
## A request is out and the OS prompt may be on screen.
const PERMISSION_ASKING: StringName = &"asking"
const PERMISSION_GRANTED: StringName = &"granted"
const PERMISSION_DENIED: StringName = &"denied"

signal permission_changed(state: StringName)

## id -> {"fire_unix": int, "title": String, "body": String}.
var pending: Dictionary[String, Dictionary] = {}
## Every call in order, for tests: "permission", "recheck", "schedule:<id>@<fire_unix>", "cancel:<id>",
## "cancel_all", "open_settings".
var calls: PackedStringArray = []
## What request_permission() answers. Tests set it false to see a refusal (and back to true to see iOS
## Settings turn it back on, with recheck_permission()).
var grant: bool = true
## Tests set it true to act like iOS: request_permission() then leaves the state at PERMISSION_ASKING and returns
## false, until deliver_answer() (or never, for the no-answer fallback).
var defer_answer: bool = false
## True when notifications can reach the player on this device. The stand-in says false (the settings row
## stays hidden on desktop, ux-design §14). Tests may set it true.
var supported: bool = false
var _permission: StringName = PERMISSION_UNKNOWN


## Asks the OS for permission to notify (iOS shows its prompt only the first time; a decided answer comes back
## with no prompt). Returns true when granted right now. Otherwise the answer arrives with permission_changed.
func request_permission() -> bool:
	calls.append("permission")
	if defer_answer and _permission != PERMISSION_GRANTED and _permission != PERMISSION_DENIED:
		_set_permission(PERMISSION_ASKING)
		return false
	_set_permission(PERMISSION_GRANTED if grant else PERMISSION_DENIED)
	return grant


## Tests with defer_answer: the OS answers the request that is out now (`grant` decides). Nothing when none is.
func deliver_answer() -> void:
	if _permission == PERMISSION_ASKING:
		_set_permission(PERMISSION_GRANTED if grant else PERMISSION_DENIED)


## Re-reads the OS answer without ever showing a prompt, for a resume after the player may have visited iOS
## Settings. Does nothing until the OS has answered once this run. A change arrives with permission_changed.
func recheck_permission() -> void:
	if _permission != PERMISSION_GRANTED and _permission != PERMISSION_DENIED:
		return
	calls.append("recheck")
	_set_permission(PERMISSION_GRANTED if grant else PERMISSION_DENIED)


## The OS never answered the request that is out (ux-design §21.5's fallback): back to PERMISSION_UNKNOWN, with
## permission_changed. Nothing when no request is out. A late answer still arrives and counts.
func forget_request() -> void:
	if _permission == PERMISSION_ASKING:
		_set_permission(PERMISSION_UNKNOWN)


## What the OS said this run: PERMISSION_UNKNOWN, _ASKING, _GRANTED or _DENIED.
func permission_state() -> StringName:
	return _permission


## Opens this app's notification page in the OS settings. Returns false when there is none (the stand-in).
func open_settings() -> bool:
	calls.append("open_settings")
	return false


## Replaces any pending notification with the same id. `fire_unix` is on the device's wall clock (D-068).
func schedule(id: String, fire_unix: int, title: String, body: String) -> void:
	calls.append("schedule:%s@%d" % [id, fire_unix])
	pending[id] = {"fire_unix": fire_unix, "title": title, "body": body}


func cancel(id: String) -> void:
	calls.append("cancel:" + id)
	pending.erase(id)


## Cancels every notification this game ever scheduled, including ones from earlier runs ("Erase all data").
func cancel_all() -> void:
	calls.append("cancel_all")
	pending.clear()


func _set_permission(state: StringName) -> void:
	if state == _permission:
		return
	_permission = state
	permission_changed.emit(state)
