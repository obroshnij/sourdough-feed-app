class_name SliceUiCase
extends TestCase
## Shared setup for the Phase 3 UI tests: a real GameSession (FakeClock, temp saves) booted from one of
## the sim-made fixtures, the real UI mounted at 390 x 844 and bound to it, and a recorder on the Bus.
## Moments run at 5% speed (UiMotion.time_scale), so a test never waits seconds.

const H := preload("res://tests/unit/ui/ui_harness.gd")
const FIXTURES: String = "res://tests/unit/ui/fixtures"
const TMP: String = "user://test_tmp/ui_slice"

var tree: SceneTree = null
var ui: UiRoot = null
var session: GameSession = null
var clock: FakeClock = null
## [signal name, arg] in order.
var bus_heard: Array[Array] = []

var _links: Array[Array] = []
var _lids_answered: bool = false


func before_each() -> void:
	I18nLoader.load_all()
	UiMotion.reduce = true
	UiMotion.time_scale = 0.05
	tree = Engine.get_main_loop() as SceneTree
	await tree.process_frame
	bus_heard.clear()
	var bus: Node = tree.root.get_node_or_null(^"Bus")
	if bus != null:
		var script: Script = bus.get_script() as Script
		for sig: Dictionary in script.get_script_signal_list():
			var sig_name: StringName = sig["name"]
			var argc: int = (sig["args"] as Array).size()
			var cb: Callable = _record0.bind(sig_name)
			if argc == 1:
				cb = _record1.bind(sig_name)
			elif argc == 2:
				cb = _record2.bind(sig_name)
			elif argc == 3:
				cb = _record3.bind(sig_name)
			bus.connect(sig_name, cb)
			_links.append([bus, sig_name, cb])


func after_each() -> void:
	UiMotion.reduce = false
	UiMotion.time_scale = 1.0
	Toast.keep_messages = false
	ClipSlot.manual_steps = false
	for link: Array in _links:
		var node: Node = link[0]
		var sig_name: StringName = link[1]
		var cb: Callable = link[2]
		if node.is_connected(sig_name, cb):
			node.disconnect(sig_name, cb)
	_links.clear()
	_lids_answered = false
	if ui != null:
		ui.get_parent().queue_free()
		ui = null
	if session != null:
		session.queue_free()
		session = null
	await tree.process_frame


## Boots a Session from tests/unit/ui/fixtures/<fixture>.json and mounts the UI bound to it.
func boot(fixture: String, device: String = "iphone_17e_390x844") -> void:
	var dir: String = "%s/%s_%d" % [TMP, fixture, Time.get_ticks_usec()]
	clock = FakeClock.new()
	session = GameSession.new()
	tree.root.add_child(session)
	session.setup(clock, SaveStore.new(dir), SettingsStore.new(dir + "/settings.cfg"))
	session.boot_from_fixture("%s/%s.json" % [FIXTURES, fixture])
	ui = H.mount(tree.root, device)
	ui.bind_session(session)
	await H.settle(tree, 3)


## A first launch: no save, so the Session starts the gifted starter with no name (is_first_run()).
func boot_new(device: String = "iphone_17e_390x844") -> void:
	var dir: String = "%s/new_%d" % [TMP, Time.get_ticks_usec()]
	clock = FakeClock.new()
	session = GameSession.new()
	tree.root.add_child(session)
	session.setup(clock, SaveStore.new(dir), SettingsStore.new(dir + "/settings.cfg"))
	ui = H.mount(tree.root, device)
	ui.bind_session(session)
	session.boot()
	await H.settle(tree, 3)


## A synthetic event for presenter tests (not in the Session's ledger, so an ack is refused harmlessly).
static func event(id: StringName, tier: StringName, uid: int) -> SimEvent:
	var e := SimEvent.new()
	e.id = id
	e.tier = tier
	e.uid = uid
	return e


func wait(seconds: float) -> void:
	await tree.create_timer(seconds).timeout


## A tap on an action bar button, the way a finger does it (press, release, pressed).
func tap_action(id: StringName) -> void:
	var b: ActionBarButton = ui.hud.bar_button(id)
	b.button_down.emit()
	b.button_up.emit()
	b.pressed.emit()
	await wait(0.4)


## A whole feed at the counter (6D, D-115): Feed opens the counter, the view's lid comes off, "Do it for me"'s
## ops land at once, and the player's lid goes on, all on the Bus as the view would send it. Returns the
## counter's refusal reason (&"" when it opened). Waits for the result card when it applied.
func feed_at_counter() -> StringName:
	var reason: StringName = ui.open_counter()
	if reason != &"":
		await tree.process_frame
		return reason
	await H.settle(tree)
	var f: HandFeedFlow = ui.hand_feed_flow()
	var bus: Node = tree.root.get_node(^"Bus")
	bus.emit_signal(&"lid_changed", &"off", &"player")
	for s: Dictionary in f.draft.assist_ops():
		f.land(s)
	bus.emit_signal(&"lid_changed", &"on", &"player")
	if f.last_ending == JarDraft.ENDING_APPLIED:
		await ui.feed_sequence_finished
	await H.settle(tree)
	return reason


## Plays the view's lid (6D): every Bus.lid_requested is answered a frame later with lid_changed(off or on,
## &"assist"), as WorldView does once the lid's animation ends.
func answer_lids() -> void:
	if _lids_answered:
		return
	_lids_answered = true
	var bus: Node = tree.root.get_node(^"Bus")
	var cb: Callable = func(open: bool) -> void:
		(func() -> void: bus.emit_signal(&"lid_changed", &"off" if open else &"on", &"assist")).call_deferred()
	bus.connect(&"lid_requested", cb)
	_links.append([bus, &"lid_requested", cb])


## "Do it for me" on the open counter, with the lid played (answer_lids()), until the feed's result is in.
func do_it_at_counter(timeout_s: float = 10.0) -> void:
	answer_lids()
	var end_ms: int = Time.get_ticks_msec() + int(timeout_s * 1000.0)
	while not ui.hand_feed_flow().can_do_it() and Time.get_ticks_msec() < end_ms:
		await tree.process_frame
	ui.counter.left_pill.pressed.emit()
	while ui.hand_feeding() and Time.get_ticks_msec() < end_ms:
		await tree.process_frame
	while ui.feed_running and Time.get_ticks_msec() < end_ms:
		await tree.process_frame
	await H.settle(tree)


func heard(signal_name: StringName) -> Array:
	var out: Array = []
	for row: Array in bus_heard:
		if row[0] == signal_name:
			out.append(row[1])
	return out


func _record0(signal_name: StringName) -> void:
	bus_heard.append([signal_name, null])


func _record1(arg: Variant, signal_name: StringName) -> void:
	bus_heard.append([signal_name, arg])


## Two-argument signals (event_presented) record both, as an array.
func _record2(a: Variant, b: Variant, signal_name: StringName) -> void:
	bus_heard.append([signal_name, [a, b]])


## Three-argument signals (jar_picture_requested) record all three, as an array.
func _record3(a: Variant, b: Variant, c: Variant, signal_name: StringName) -> void:
	bus_heard.append([signal_name, [a, b, c]])
