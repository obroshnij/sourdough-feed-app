class_name CounterCase
extends SliceUiCase
## QA, 6D (architecture §17, ux §25): the shared setup for the counter's UI-level integration tests. Not a test
## file (no test_ prefix).
##
## One case is one phone: a real GameSession (FakeClock, temp saves) booted from a UI fixture, and the real UiRoot
## at the device size, bound to it. There is no World: the test plays the view's part on the Bus, as the view
## does (lid_changed with a cause, feed_op, feed_bag_picked). So these tests check T3's flow and T1's Session
## together, and never wait on T2's animations. The lid's real motion is int/hand_feed_close_stir's.
##
## Names used, agreed with t3-6d (HandFeedFlow, 5740e2a): UiRoot.hand_flow and UiRoot.toast; HandFeedFlow.start(),
## apply_op(), pick_bag(), cancel(), lid_on(), do_it(), skip(), tick(), now_ms, draft, last_draft, last_ending,
## ending_count, last_refusal, is_active(), is_assisting(), and the signal ended(ending, result, preview). The
## flow is read through get() and call(), so this file parses on 6C's flow and a test skips until T3's counter
## lands (the gate: src/ui/sheets/feed_sheet.gd is gone, t3-6d).
##
## Every counter phone boots from a copy of its UI fixture with a fixed `rng` block (RNG_SEED). The fixtures have
## none, so each boot would draw its own seed and two phones would draw different feed_u (seen on T1's f5d38ea).
##
## The twin: a second Session booted from the same seeded copy with its own FakeClock at the same time and its own
## saves. A test repeats on the twin, through Session.begin_feed() and JarDraft directly, what it did through the
## flow, and applies the twin's draft.to_action(). Same fixture and seed, so the starters must be equal: that is
## ADR-018's "exactly the grams the scale showed", with no UI in the oracle.

const DEVICE: String = "iphone_17e_390x844"
const FEED_SHEET: String = "res://src/ui/sheets/feed_sheet.gd"
const FLOW_METHODS: Array[StringName] = [&"start", &"apply_op", &"pick_bag", &"cancel", &"lid_on", &"do_it",
	&"skip", &"tick", &"is_active", &"is_assisting"]
const FLOW_PROPS: Array[StringName] = [&"now_ms", &"draft", &"last_draft", &"last_ending", &"ending_count",
	&"last_refusal"]
## The fixture the counter tests open on by default: MATURE at its peak, 150 g at 100%, no hooch.
const FIXTURE: String = "at_peak"
const RNG_SEED: int = 20_261_219

var flow: Node = null
## The fake ms clock behind HandFeedFlow.now_ms. tick_ms() moves it and ticks the flow.
var ms: int = 1_000_000
## Each {"ending": StringName, "ok": bool, "reason": StringName, "preview": bool}, in order.
var endings: Array[Dictionary] = []

var twin: GameSession = null
var twin_clock: FakeClock = null


func after_each() -> void:
	if flow != null and flow.is_connected(&"ended", _on_ended):
		flow.disconnect(&"ended", _on_ended)
	flow = null
	endings.clear()
	if twin != null:
		twin.queue_free()
		twin = null
	await super()


## True when T1's p6d_core and T3's counter are both in. Otherwise skips and returns false.
func ready_6d() -> bool:
	if not require(&"p6d_core"):
		return false
	if FileAccess.file_exists(FEED_SHEET):
		skip("waits for T3's counter (6D wave 2): %s is still in the tree" % FEED_SHEET)
		return false
	return true


## Boots `fixture`, mounts the UI and wires the flow. With `with_twin`, also boots the twin. False (and a skip or
## a failure) when the flow's 6D names aren't all there.
## `extra` adds top-level blocks to the seeded copy (as seeded_fixture), such as a "history" with a last_feed;
## `mass_g` at 0 or more sets the starter's grams (BT-27's 3 g and 230 g jars).
func mount_counter(fixture: String = FIXTURE, with_twin: bool = false, device: String = DEVICE,
		extra: Dictionary = {}, mass_g: float = -1.0) -> bool:
	var path: String = seeded_fixture(fixture, extra, mass_g)
	var dir: String = "%s/%s_%d" % [TMP, fixture, Time.get_ticks_usec()]
	clock = FakeClock.new()
	session = GameSession.new()
	tree.root.add_child(session)
	session.setup(clock, SaveStore.new(dir), SettingsStore.new(dir + "/settings.cfg"))
	session.boot_from_fixture(path)
	ui = H.mount(tree.root, device)
	ui.bind_session(session)
	await H.settle(tree, 3)
	flow = ui.get(&"hand_flow") as Node
	if not check(flow != null, "UiRoot.hand_flow exists"):
		return false
	var missing: PackedStringArray = PackedStringArray()
	for m: StringName in FLOW_METHODS:
		if not flow.has_method(m):
			missing.append("HandFeedFlow.%s()" % m)
	for p: StringName in FLOW_PROPS:
		if not p in flow:
			missing.append("HandFeedFlow.%s" % p)
	if not flow.has_signal(&"ended"):
		missing.append("HandFeedFlow.ended")
	if not missing.is_empty():
		fail("T3's counter landed (no feed sheet) but the flow lacks: " + ", ".join(missing))
		return false
	flow.set(&"now_ms", func() -> int: return ms)
	flow.connect(&"ended", _on_ended)
	if with_twin:
		twin_clock = FakeClock.new()
		twin_clock.set_now(clock.now_unix())
		twin = GameSession.new()
		tree.root.add_child(twin)
		var twin_dir: String = "%s/twin_%s_%d" % [TMP, fixture, Time.get_ticks_usec()]
		twin.setup(twin_clock, SaveStore.new(twin_dir), SettingsStore.new(twin_dir + "/settings.cfg"))
		twin.boot_from_fixture(path)
		check(starters_equal(), "The twin boots to the same starter")
	return true


## A copy of tests/unit/ui/fixtures/<fixture>.json with `"rng": {"sim_seed", "sim_state"}` added as text, so the
## fixture's own bytes (and floats) are kept exactly, plus each `extra` key as a top-level block (JSON). The
## fixture boot reads them like a save's sections, so a "history" block (a whole PlayerHistory.to_dict(): a
## partial one fails to decode and the boot falls back to a new starter) gives "Do it for me" its last time.
## With `mass_g` at 0 or more, the starter's "mass_g" (once in every fixture) is that many grams. Returns its
## user:// path.
static func seeded_fixture(fixture: String, extra: Dictionary = {}, mass_g: float = -1.0) -> String:
	var text: String = FileAccess.get_file_as_string("%s/%s.json" % [FIXTURES, fixture]).strip_edges()
	if mass_g >= 0.0:
		var re := RegEx.create_from_string("\"mass_g\": [0-9.eE+-]+")
		var hits: Array[RegExMatch] = re.search_all(text)
		assert(hits.size() == 1, "%s.json has one mass_g" % fixture)
		text = re.sub(text, "\"mass_g\": %s" % JSON.stringify(mass_g))
	var r := RandomNumberGenerator.new()
	r.seed = RNG_SEED
	text = text.substr(0, text.length() - 1).strip_edges()
	text += ',\n  "rng": {"sim_seed": "%d", "sim_state": "%d"}' % [r.seed, r.state]
	for key: Variant in extra:
		text += ',\n  %s: %s' % [JSON.stringify(str(key)), JSON.stringify(extra[key])]
	text += '\n}\n'
	DirAccess.make_dir_recursive_absolute(TMP)
	var path: String = "%s/seeded_%s_%d.json" % [TMP, fixture, Time.get_ticks_usec()]
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()
	return path


# ------------------------------------------------------------------ reading
func draft() -> JarDraft:
	return flow.get(&"draft") as JarDraft


func last_draft() -> JarDraft:
	return flow.get(&"last_draft") as JarDraft


func is_open() -> bool:
	return bool(flow.call(&"is_active"))


func ending_count() -> int:
	return int(flow.get(&"ending_count"))


func toast_text() -> String:
	return ui.toast.label.text if ui.toast.is_shown() else ""


func starters_equal() -> bool:
	return session.get_starter().to_dict() == twin.get_starter().to_dict()


# ------------------------------------------------------------------ driving (the player's and the view's parts)
## The Feed button, the way a finger taps it. True when the counter opened.
func open_counter() -> bool:
	await tap_action(&"feed")
	return is_open()


## The view's lid: `cause` player for a twist, assist for the pill's assist.
func lid(state: StringName, cause: StringName = &"player") -> void:
	var bus: Node = tree.root.get_node(^"Bus")
	bus.emit_signal(&"lid_changed", state, cause)
	await tree.process_frame


func lid_off(cause: StringName = &"player") -> void:
	await lid(&"opening", cause)
	await lid(&"off", cause)


## The lid twisted back on by the player: the commit. Returns the endings it caused.
func lid_on(cause: StringName = &"player") -> Array[Dictionary]:
	var before: int = endings.size()
	await lid(&"closing", cause)
	await lid(&"on", cause)
	await tree.process_frame
	return endings.slice(before)


## A draft op the way T2's gestures send it (Bus.feed_op), or the flow's own path when `gesture` is false.
func op(op_id: StringName, amount: float, gesture: bool = true) -> void:
	if gesture:
		tree.root.get_node(^"Bus").emit_signal(&"feed_op", op_id, amount)
	else:
		flow.call(&"apply_op", op_id, amount)


func pick(flour_id: StringName, gesture: bool = true) -> void:
	if gesture:
		tree.root.get_node(^"Bus").emit_signal(&"feed_bag_picked", flour_id)
	else:
		flow.call(&"pick_bag", flour_id)


## Moves the flow's clock and ticks it once per 16 ms step.
func tick_ms(total: int, step: int = 16) -> void:
	var t: int = 0
	while t < total:
		ms += step
		t += step
		flow.call(&"tick")


## The twin's draft from begin_feed(), lid off. Null (and a failure) when refused.
func twin_open() -> JarDraft:
	var d: JarDraft = twin.begin_feed()
	if not check(d != null and not d.is_refused(), "The twin opens (%s)" % ("null" if d == null else
			String(d.reason_key))):
		return null
	d.lid_off = true
	d.was_opened = true
	return d


## Commits the twin's draft the way the flow does: nothing for COMMIT_NONE, else apply(to_action()) once.
func twin_commit(d: JarDraft) -> ActionResult:
	if d.commit_kind() == JarDraft.COMMIT_NONE:
		return null
	return twin.apply(d.to_action())


func _on_ended(ending: StringName, result: ActionResult, preview: FeedPreview) -> void:
	endings.append({"ending": ending, "ok": result != null and result.ok,
		"reason": result.reason_key if result != null else &"", "preview": preview != null})
