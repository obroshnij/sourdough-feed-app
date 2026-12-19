class_name CounterWorldCase
extends HoldCase
## QA, 6D (test-plan §3C.11, architecture §17.10): the shared setup for the counter tests that need the real World,
## the real UI and a real Session together. Not a test file (no test_ prefix).
##
## One case is one phone, as HoldCase: a GameSession on a FakeClock booted from a UI fixture, world.tscn bound to it
## at the device size, and the real UiRoot. Feed is tapped through the HUD, so T3's HandFeedFlow opens the draft
## and T2's HandFeedView brings the props in from the first Bus.feed_draft_changed.
##
## The touch classifier reads the case's `ms` (T2's now_ms seam on HandFeedView, and the rig's), and so does the
## flow. A test that needs an exact edge sets `ms` and waits a bare frame (still_frame()), never frames(), which
## adds real time to `ms`.

const FEED_FIXTURE: String = "at_peak"
## The touch classifier's edges (FeedTouch, ux §25.4), read here so a change there shows in these tests.
const TAP_MS: int = FeedTouch.TAP_MS
const SLOP_PT: float = FeedTouch.SLOP_PT
const HOLD_MS: int = FeedTouch.HOLD_MS
const STILL_TAP_MS: int = FeedTouch.STILL_TAP_MS
const BAGS: Array[StringName] = [&"bag_white_bread", &"bag_whole_wheat", &"bag_rye", &"bag_spelt"]
const PROPS: Array[StringName] = [&"scale", &"bowl", &"jug", &"spoon", &"bag_white_bread", &"bag_whole_wheat",
	&"bag_rye", &"bag_spelt"]

var flow: HandFeedFlow = null
## A GameSession subclass to boot in place of GameSession (a spy, such as spy_session.gd). Null boots the real one.
var session_script: GDScript = null
## Every file the World's JarAudio was asked to play (JarAudio.sound_requested), from before the Feed tap.
var sounds: Array[String] = []


## Mounts the World and the UI on `fixture`, taps Feed and waits until the props are in and still. False (with a
## skip or a failure) when 6D isn't all there.
func mount_feed(fixture: String = FEED_FIXTURE, device: String = DEVICE) -> bool:
	if not await mount_world_ui(fixture, device):
		return false
	return await open_feed()


## The real World, UI and Session (or `session_script`) at `device`, with no feed open yet.
func mount_world_ui(fixture: String = FEED_FIXTURE, device: String = DEVICE) -> bool:
	if not require(&"p6d_core"):
		return false
	var mounted: bool = false
	if session_script != null:
		mounted = await _mount_with(session_script, fixture, device)
	else:
		mounted = await mount(fixture, true, device)
	if not mounted:
		return false
	if world.get(&"hand_feed") == null or not world.has_method(&"prop_rect"):
		skip("waits for T2's HandFeedView and World.prop_rect()")
		return false
	world.hand_feed.now_ms = func() -> int: return ms
	world.audio.sound_requested.connect(func(file: String) -> void: sounds.append(file))
	return true


## The Feed tap, then the props in and the camera settled. `flow` is the counter's HandFeedFlow on the case clock.
func open_feed() -> bool:
	await tap_action(&"feed")
	flow = ui.counter.flow if ui.get(&"counter") != null else null
	if not check(flow != null and flow.draft != null, "Feed opens the counter"):
		return false
	flow.now_ms = func() -> int: return ms
	if not check(await until(_settled, 4.0), "the props come in and the camera settles"):
		return false
	await frames(2)
	return true


## HoldCase.mount(fixture, true, device) with `script` booted in place of GameSession, as SliceUiCase.boot() does.
func _mount_with(script: GDScript, fixture: String, device: String) -> bool:
	_add_world(device)
	var dir: String = "%s/%s_%d" % [TMP, fixture, Time.get_ticks_usec()]
	clock = FakeClock.new()
	session = script.new() as GameSession
	tree.root.add_child(session)
	session.setup(clock, SaveStore.new(dir), SettingsStore.new(dir + "/settings.cfg"))
	session.boot_from_fixture("%s/%s.json" % [FIXTURES, fixture])
	ui = H.mount(tree.root, device)
	ui.bind_session(session)
	await H.settle(tree, 3)
	(ui.get_parent() as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	return await _bind(session, true)


func _settled() -> bool:
	return world.hand_feed_active() and world.hand_feed.showing() and not world.hand_feed.is_animating() \
		and not world.rig.is_animating()


func draft() -> JarDraft:
	return flow.draft if flow != null else null


## A bare frame: real time passes but `ms` doesn't, so a still hold's edge lands where the test put it.
func still_frame(n: int = 1) -> void:
	for i: int in n:
		await tree.process_frame


## The center of a target, in viewport units: a prop, the jar or the lid.
func at(id: StringName) -> Vector2:
	return world.prop_rect(id).get_center()


## Presses `pos` at `at_ms`, holds still for `hold_ms` (polled each bare frame at the edge), then releases.
func still_press(pos: Vector2, at_ms: int, hold_ms: int) -> void:
	touch(0, pos, true, at_ms)
	await still_frame()
	ms = at_ms + hold_ms
	await still_frame(2)
	touch(0, pos, false, at_ms + hold_ms)
	await still_frame()


## Presses `pos`, moves it by `by` in one drag at `at_ms` + 20, and releases at `at_ms` + 40, back where it was
## pressed only when `back` (a move that returns still counts its farthest point).
func moved_press(pos: Vector2, at_ms: int, by: Vector2) -> void:
	touch(0, pos, true, at_ms)
	await still_frame()
	drag(0, pos + by, at_ms + 20)
	await still_frame()
	touch(0, pos + by, false, at_ms + 40)
	await still_frame()


## The Bus rows (HoldCase's order) since `from` whose signal is `sig_name`.
func rows(sig_name: StringName, from: int = 0) -> Array[Array]:
	var out: Array[Array] = []
	for i: int in range(from, order.size()):
		if order[i][0] == sig_name:
			out.append(order[i])
	return out


## The draft's grams as one comparable list: kept, each flour, water, hooch state, loose, mixed.
func draft_key() -> Array:
	var d: JarDraft = draft()
	var fl: Array = []
	for id: StringName in d.flours_g:
		fl.append([id, d.flours_g[id]])
	fl.sort()
	return [d.kept_g, fl, d.water_g, d.hooch_state, d.loose_g(), d.mixed_k(), d.bag]
