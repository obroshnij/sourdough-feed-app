class_name HoldCase
extends SliceUiCase
## QA, Phase 6B (test-plan AC-41, architecture §15.10): the shared setup for the hold and lid integration
## tests. Not a test file (no test_ prefix).
##
## One case is one phone: a real GameSession (FakeClock, temp saves) booted from a UI fixture, the real
## World (world.tscn) bound to it, and, when asked, the real UiRoot at the device size. The headless root
## viewport is resized to the device in pt, so the camera's projection, the view's hit rects and the
## touches pushed into the viewport share one frame (probed on 4.7.2: unproject_position then returns
## device pt). It's put back to its old size afterward.
##
## Everything new in 6B is read through get() and call(), so this file parses before t2-view's and t3-ui's
## code lands, and a test skips with the missing names instead of breaking the gate's parse.
## Names agreed with t2-view and t3-ui (2026-12-06):
##   WorldView.hold (JarHold, .state), WorldView.lid (JarLid, .state), jar_hit_rect(), lid_hit_rect(),
##   lid_rest_hit_rect() (viewport units, each padded 8 pt, empty when absent), OrbitCamera.now_ms (Callable),
##   Hud.hold_bar (.button(id)), Hud.is_holding(), Hud.lid_pill, InspectSheet.hold_chip, UiRoot.hold_coach.
## Rules agreed with t2-view: a tap is press and release within 10.0 pt (10.0 counts) and 500 ms; a double
## tap is a second press at most 300 ms after the first release and at most 24 pt from the first press; a
## double tap during lifting puts the jar back, and during setting_down lifts it again (both presses on the
## jar, holding allowed), otherwise it's ignored.

const DEVICE: String = "iphone_17e_390x844"
const HOLD_STATES: Array[StringName] = [&"on_counter", &"lifting", &"held", &"setting_down"]
const LID_STATES: Array[StringName] = [&"on", &"opening", &"off", &"closing"]
## Every hold change a view may make (architecture §15.3 and §15.6, t2-view's reversals). on_counter
## straight from lifting or held is a snap (the background, a sheet that opens anyway).
const HOLD_NEXT: Dictionary[StringName, Array] = {
	&"on_counter": [&"lifting"],
	&"lifting": [&"held", &"setting_down", &"on_counter"],
	&"held": [&"setting_down", &"on_counter"],
	&"setting_down": [&"on_counter", &"lifting"],
}
## Landing tolerances for a put back (AC-41.7): the jar's origin and its basis against the resting jar.
const LAND_POS_M: float = 0.0001
const LAND_BASIS: float = 0.0002
## The camera back at home after a put back (AC-41.7): degrees, and zoom as a ratio.
const HOME_DEG: float = 0.1
const HOME_ZOOM: float = 0.001
## D-101's times in ms (placeholders until the user tries them on the iPhone): ux's lift and put back, ux's
## lid assist (a tap or the pill), and a holder's own trip (smell, inspect, the place close, mold). Tests allow
## 90% below (a first frame's partial delta) and SLACK_MS above (a loaded machine).
const LIFT_MS: float = 500.0
const DOWN_MS: float = 450.0
const ASSIST_MS: float = 800.0
const HOLDER_TRIP_MS: float = 700.0
const SLACK_MS: float = 300.0

var world: WorldView = null
## The fake clock behind OrbitCamera.now_ms (t2-view's seam). Every real wait adds the real time that passed,
## so the view's timers and the gesture clock never disagree; a scripted touch may set it exactly.
var ms: int = 1000000
## Each {"state": StringName, "real_ms": int, "ms": int, "focus": StringName, "moving": bool,
## "jar": Transform3D, "lid": StringName}, in emission order: what the view showed when it said so.
var hold_log: Array[Dictionary] = []
## Each {"state": StringName, "cause": StringName, "real_ms": int, "hold": StringName}.
var lid_log: Array[Dictionary] = []
## Every Bus signal name in emission order with its first argument, for order checks across signals.
var order: Array[Array] = []

var _root_size: Vector2i = Vector2i.ZERO
var _hold_links: Array[Array] = []


func after_each() -> void:
	unmount()
	await super()


## Frees the World and its Bus links, and puts the root viewport back. after_each calls it; a test that mounts
## twice in one case (HOLD-08's two runs) calls it between them.
func unmount() -> void:
	var bus: Node = tree.root.get_node_or_null(^"Bus")
	for link: Array in _hold_links:
		var sig_name: StringName = link[0]
		var cb: Callable = link[1]
		if bus != null and bus.is_connected(sig_name, cb):
			bus.disconnect(sig_name, cb)
	_hold_links.clear()
	if world != null:
		# Freed now, not queued: a World waiting for the end of the frame still hears Bus.
		world.free()
		world = null
	if _root_size != Vector2i.ZERO:
		tree.root.size = _root_size
		_root_size = Vector2i.ZERO
	hold_log.clear()
	lid_log.clear()
	order.clear()


## Mounts the World (and the UI when `with_ui`), boots `fixture`, binds both, and returns true when the 6B
## view (and UI) is there. Otherwise it skips the test with the missing names and returns false.
func mount(fixture: String, with_ui: bool, device: String = DEVICE) -> bool:
	_add_world(device)
	if with_ui:
		await boot(fixture, device)
		# H.mount's holder is a plain Control (STOP by default). In the game the UI sits on a CanvasLayer with
		# nothing behind it, so the holder must let touches through to model the phone.
		(ui.get_parent() as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	else:
		_boot_session_only(fixture)
	return await _bind(session, with_ui)


## Mounts the World alone on a Session booted elsewhere (a SliceHarness phone with its own FakeClock and
## seeded save, for HOLD-08). No UI: the test sends jar_hold_allowed itself.
func mount_on(s: GameSession, device: String = DEVICE) -> bool:
	_add_world(device)
	return await _bind(s, false)


func _add_world(device: String) -> void:
	var size: Vector2 = H.device_size(device)
	if _root_size == Vector2i.ZERO:
		_root_size = tree.root.size
	tree.root.size = Vector2i(roundi(size.x), roundi(size.y))
	world = (load("res://src/view/world.tscn") as PackedScene).instantiate() as WorldView
	world.follow_session = false
	world.screen_h_pt = size.y
	tree.root.add_child(world)


func _bind(s: GameSession, with_ui: bool) -> bool:
	world.bind_session(s)
	if not ready_6b(with_ui):
		return false
	world.rig.set(&"now_ms", func() -> int: return ms)
	_listen()
	if not with_ui:
		# T3 sends this at session_ready and on every change; with no UI the test is the UI.
		emit(&"jar_hold_allowed", [true])
	await frames(4)
	return true


## True when every 6B name these tests read is there. Otherwise skips with the missing names.
func ready_6b(need_ui: bool) -> bool:
	if not require(&"p6b_contracts"):
		return false
	var missing: PackedStringArray = PackedStringArray()
	for prop: StringName in [&"hold", &"lid"]:
		if world.get(prop) == null:
			missing.append("WorldView." + prop)
	for method: StringName in [&"jar_hit_rect", &"lid_hit_rect", &"lid_rest_hit_rect", &"hit_test"]:
		if not world.has_method(method):
			missing.append("WorldView.%s()" % method)
	if not (&"now_ms" in world.rig):
		missing.append("OrbitCamera.now_ms")
	for method: StringName in [&"ray_origin", &"ray_normal"]:
		if not world.rig.has_method(method):
			missing.append("OrbitCamera.%s() (D-102)" % method)
	if need_ui and ui != null:
		if ui.hud.get(&"hold_bar") == null:
			missing.append("Hud.hold_bar")
		if ui.hud.get(&"lid_pill") == null:
			missing.append("Hud.lid_pill")
	if not missing.is_empty():
		skip("waits for the 6B view and UI (t2-view, t3-ui): " + ", ".join(missing))
		return false
	return true


func _boot_session_only(fixture: String) -> void:
	var dir: String = "%s/%s_%d" % [TMP, fixture, Time.get_ticks_usec()]
	clock = FakeClock.new()
	session = GameSession.new()
	tree.root.add_child(session)
	session.setup(clock, SaveStore.new(dir), SettingsStore.new(dir + "/settings.cfg"))
	session.boot_from_fixture("%s/%s.json" % [FIXTURES, fixture])


func _listen() -> void:
	var bus: Node = tree.root.get_node(^"Bus")
	var on_hold: Callable = func(state: StringName) -> void:
		hold_log.append({"state": state, "real_ms": Time.get_ticks_msec(), "ms": ms,
			"focus": world.rig.focus_target, "moving": world.is_moving(), "jar": world.jar.global_transform,
			"lid": lid_state()})
		order.append([&"jar_hold_changed", state])
	var on_lid: Callable = func(state: StringName, cause: StringName) -> void:
		lid_log.append({"state": state, "cause": cause, "real_ms": Time.get_ticks_msec(), "hold": hold_state()})
		order.append([&"lid_changed", state, cause])
	bus.connect(&"jar_hold_changed", on_hold)
	bus.connect(&"lid_changed", on_lid)
	_hold_links.append([&"jar_hold_changed", on_hold])
	_hold_links.append([&"lid_changed", on_lid])
	var script: Script = bus.get_script() as Script
	for sig: Dictionary in script.get_script_signal_list():
		var sig_name: StringName = sig["name"]
		if sig_name == &"jar_hold_changed" or sig_name == &"lid_changed":
			continue
		var argc: int = (sig["args"] as Array).size()
		var cb: Callable
		if argc == 0:
			cb = func() -> void: order.append([sig_name])
		elif argc == 1:
			cb = func(a: Variant) -> void: order.append([sig_name, a])
		else:
			cb = func(a: Variant, b: Variant) -> void: order.append([sig_name, a, b])
		bus.connect(sig_name, cb)
		_hold_links.append([sig_name, cb])


# ------------------------------------------------------------------ reading the view

func hold_state() -> StringName:
	var h: Object = world.get(&"hold") as Object
	return StringName(h.get(&"state")) if h != null else &""


func lid_state() -> StringName:
	var l: Object = world.get(&"lid") as Object
	return StringName(l.get(&"state")) if l != null else &""


func jar_rect() -> Rect2:
	var r: Rect2 = world.call(&"jar_hit_rect")
	return r


func lid_rect() -> Rect2:
	var r: Rect2 = world.call(&"lid_hit_rect")
	return r


func lid_rest_rect() -> Rect2:
	var r: Rect2 = world.call(&"lid_rest_hit_rect")
	return r


## The hold states the Bus heard, in order, from index `from` of hold_log.
func hold_states(from: int = 0) -> Array[StringName]:
	var out: Array[StringName] = []
	for i: int in range(from, hold_log.size()):
		out.append(StringName(hold_log[i]["state"]))
	return out


## Lid changes heard from index `from`, as "state/cause".
func lid_changes(from: int = 0) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for i: int in range(from, lid_log.size()):
		out.append("%s/%s" % [lid_log[i]["state"], lid_log[i]["cause"]])
	return out


## Every hold change in the log is one the view may make. Returns the bad steps, empty when fine.
func bad_hold_steps(start: StringName = &"on_counter") -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	var prev: StringName = start
	for row: Dictionary in hold_log:
		var s: StringName = row["state"]
		if not HOLD_STATES.has(s):
			out.append("unknown state %s" % s)
		elif not (HOLD_NEXT[prev] as Array).has(s):
			out.append("%s -> %s" % [prev, s])
		prev = s
	return out


## The index in `order` of the first entry named `sig_name` (with first argument `arg` when given) at or after
## `from`, or -1.
func order_index(sig_name: StringName, arg: Variant = null, from: int = 0) -> int:
	for i: int in range(from, order.size()):
		var row: Array = order[i]
		if row[0] == sig_name and (arg == null or (row.size() > 1 and row[1] == arg)):
			return i
	return -1


# ------------------------------------------------------------------ driving it

func emit(sig_name: StringName, args: Array = []) -> void:
	var bus: Node = tree.root.get_node(^"Bus")
	bus.callv(&"emit_signal", [sig_name] + args)


## Waits `n` frames, adding the real time that passed to the fake gesture clock.
func frames(n: int) -> void:
	for i: int in n:
		var t0: int = Time.get_ticks_msec()
		await tree.process_frame
		ms += Time.get_ticks_msec() - t0


## Waits for real seconds the same way.
func seconds(s: float) -> void:
	var t_end: int = Time.get_ticks_msec() + int(s * 1000.0)
	while Time.get_ticks_msec() < t_end:
		await frames(1)


## Polls `cond` once a frame for up to `max_s` real seconds. True as soon as it holds.
func until(cond: Callable, max_s: float) -> bool:
	var t_end: int = Time.get_ticks_msec() + int(max_s * 1000.0)
	while Time.get_ticks_msec() < t_end:
		var verdict: Variant = cond.call()
		if typeof(verdict) == TYPE_BOOL and verdict == true:
			return true
		await frames(1)
	var last: Variant = cond.call()
	return typeof(last) == TYPE_BOOL and last == true


## Lifts through the Bus (the hold bar's and Inspect's path) and waits until held.
func lift() -> bool:
	emit(&"jar_hold_requested", [true])
	return await until(func() -> bool: return hold_state() == &"held", 3.0)


func put_back() -> bool:
	emit(&"jar_hold_requested", [false])
	return await until(func() -> bool: return hold_state() == &"on_counter", 3.0)


## Opens the lid through its assist (the 6C "do it for me" path) and waits until it's off.
func open_lid() -> bool:
	emit(&"lid_requested", [true])
	return await until(func() -> bool: return lid_state() == &"off", 4.0)


func touch(index: int, pos: Vector2, pressed: bool, at_ms: int = -1) -> void:
	if at_ms >= 0:
		ms = at_ms
	var e := InputEventScreenTouch.new()
	e.index = index
	e.position = pos
	e.pressed = pressed
	tree.root.push_input(e)


func drag(index: int, pos: Vector2, at_ms: int = -1) -> void:
	if at_ms >= 0:
		ms = at_ms
	var e := InputEventScreenDrag.new()
	e.index = index
	e.position = pos
	tree.root.push_input(e)


## One finger: press at `pos` at `at_ms`, move by `moved` in one drag event, release `hold_ms` after the
## press. Returns the release time.
func tap(pos: Vector2, at_ms: int, moved: Vector2 = Vector2.ZERO, hold_ms: int = 0, index: int = 0) -> int:
	touch(index, pos, true, at_ms)
	if moved != Vector2.ZERO:
		drag(index, pos + moved, at_ms + int(hold_ms * 0.5))
	touch(index, pos + moved, false, at_ms + hold_ms)
	return at_ms + hold_ms


## A one-finger drag from `from` by `by` in `steps` moves, `step_ms` apart, released `rest_ms` after the last
## move (over 80 ms means no inertia, OrbitCamera.REST_MS).
func swipe(from: Vector2, by: Vector2, steps: int = 8, step_ms: int = 16, rest_ms: int = 200, index: int = 0) -> void:
	var t: int = ms + 1
	touch(index, from, true, t)
	for i: int in steps:
		t += step_ms
		drag(index, from + by * float(i + 1) / float(steps), t)
	touch(index, from + by, false, t + rest_ms)


## The held zoom, where 1x is the held framing: JarHold's if t2-view keeps it there, else the rig's.
func zoom() -> float:
	var h: Object = world.get(&"hold") as Object
	var z: Variant = h.get(&"zoom") if h != null and &"zoom" in h else world.rig.zoom
	return float(z)


## A lid trip's length in real ms: from the first `from_state` row at or after `from` to the next `to_state`
## row, or -1.
func lid_trip_ms(from_state: StringName, to_state: StringName, from: int = 0) -> int:
	var start: int = -1
	for i: int in range(from, lid_log.size()):
		var row: Dictionary = lid_log[i]
		if start < 0 and row["state"] == from_state:
			start = int(row["real_ms"])
		elif start >= 0 and row["state"] == to_state:
			return int(row["real_ms"]) - start
	return -1


## The camera's pose as (yaw, pitch, zoom).
func pose() -> Vector3:
	return Vector3(world.rig.yaw, world.rig.pitch, world.rig.zoom)


func at_home() -> bool:
	return absf(world.rig.yaw - OrbitCamera.HOME_YAW) <= HOME_DEG \
		and absf(world.rig.pitch - OrbitCamera.HOME_PITCH) <= HOME_DEG and absf(world.rig.zoom - 1.0) <= HOME_ZOOM


## How far the jar is from a resting transform: (origin distance in m, largest basis element difference).
static func off_by(t: Transform3D, rest: Transform3D) -> Vector2:
	var b: float = 0.0
	for c: int in 3:
		for r: int in 3:
			b = maxf(b, absf(t.basis[c][r] - rest.basis[c][r]))
	return Vector2(t.origin.distance_to(rest.origin), b)


## A point in the 3D area that is off the jar and off the resting lid: left of the jar's hit rect, at its
## middle height.
func off_jar() -> Vector2:
	var r: Rect2 = jar_rect()
	return Vector2(maxf(4.0, r.position.x - 30.0), r.get_center().y)


## The center of a visible Control, for touches that must land on it.
static func center_of(c: Control) -> Vector2:
	return c.get_global_rect().get_center()
