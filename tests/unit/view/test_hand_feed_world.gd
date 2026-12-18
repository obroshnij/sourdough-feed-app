extends TestCase
## 6C at World level (architecture §16, ux §24.2, §24.8; qa-6c's seams):
## - the first hand_feed_changed brings the props in and puts the jar on the scale (+20 mm), with the camera on
##   the step; every one shows the draft's visuals, and the sim's own wait for the end
## - a tap on the jar is exactly 1 g, a hold follows the rates to the catch, haptics go out for the jar's own
##   gestures; a stir circle on the jar is 0.25; the band follows the finger and eases to the surface
## - HOLD-03: a double tap does nothing during a hand feed; orbit is off; the lid's gestures follow the step
## - the endings (applied, canceled, expired), the background exception, the resume rule, pops muted, the
##   counter staging and the prop rects
## A fake T3 answers each hand_feed_input in the same call, as HandFeedFlow does.

const U := preload("res://tests/unit/view/view_test_util.gd")
const DT: float = 1.0 / 60.0
const REGION: Rect2 = Rect2(0.0, 191.0, 390.0, 531.0)
const SCREEN_H_PT: float = 844.0


## A draft with simple bounds, standing in for T1's until it merges: keep at least 5 g, flour up to 97 g,
## water up to 150% of the flour.
class FakeDraft extends FeedDraft:
	var targets: Dictionary[StringName, int] = {&"discard": 40, &"flour": 50, &"water": 50}
	var limit: StringName = &""

	func available_g() -> float:
		return jar_g - hooch_poured_g

	func apply_input(input_step: StringName, amount: float) -> float:
		limit = &""
		var g: float = 0.0
		if input_step == STEP_HOOCH:
			g = clampf(amount, 0.0, hooch_g - hooch_poured_g)
			hooch_poured_g += g
			kept_g = available_g()
		elif input_step == STEP_DISCARD:
			g = clampf(amount, 0.0, maxf(kept_g - 5.0, 0.0))
			kept_g -= g
			if g < amount:
				limit = NOTE_KEEP_MIN
		elif input_step == STEP_FLOUR:
			g = clampf(amount, 0.0, 97.0 - flour_g)
			flour_g += g
			if g < amount:
				limit = NOTE_FLOUR_MAX
		elif input_step == STEP_WATER:
			g = clampf(amount, 0.0, maxf(flour_g * 1.5 - water_g, 0.0))
			water_g += g
			if g < amount:
				limit = NOTE_WATER_MAX
		elif input_step == STEP_STIR:
			g = clampf(amount, 0.0, 1.0 - stir)
			stir += g
		elif input_step == STEP_BAND:
			band_k = clampf(amount, 0.0, 1.0)
			return band_k
		return g

	func scale_g() -> int:
		if step == STEP_OPEN_LID or step == STEP_HOOCH:
			return roundi(available_g())
		if step == STEP_DISCARD:
			return roundi(kept_g)
		if step == STEP_FLOUR:
			return roundi(flour_g)
		if step == STEP_WATER:
			return roundi(water_g)
		return roundi(kept_g + flour_g + water_g)

	func target_g(for_step: StringName) -> int:
		return targets.get(for_step, -1)

	func limit_key() -> StringName:
		return limit


var world: WorldView = null
var vp: SubViewport = null
var draft: FakeDraft = null
var feedback: Array[StringName] = []
var inputs: Array[Array] = []
var lid_changes: Array[Array] = []
var _ms: int = 100000


func before_each() -> void:
	await U.tree_ready()
	var bus: Node = _bus()
	bus.connect(&"feedback", _on_feedback)
	bus.connect(&"hand_feed_input", _on_input)
	bus.connect(&"lid_changed", _on_lid_changed)


func after_each() -> void:
	var bus: Node = _bus()
	bus.disconnect(&"feedback", _on_feedback)
	bus.disconnect(&"hand_feed_input", _on_input)
	bus.disconnect(&"lid_changed", _on_lid_changed)
	if vp != null:
		vp.free()
		vp = null
		world = null
	draft = null


func _bus() -> Node:
	return (Engine.get_main_loop() as SceneTree).root.get_node(^"Bus")


func _on_feedback(moment: StringName) -> void:
	feedback.append(moment)


func _on_lid_changed(state: StringName, cause: StringName) -> void:
	lid_changes.append([state, cause])


## The fake T3: clamps through the draft and answers at once.
func _on_input(for_step: StringName, amount: float) -> void:
	inputs.append([for_step, amount])
	if draft == null or for_step != draft.step:
		return
	draft.apply_input(for_step, amount)
	_changed()


func _changed() -> void:
	_bus().emit_signal(&"hand_feed_changed", draft, _visuals())


func _visuals() -> VisualParams:
	var v: VisualParams = StateLooks.look_for(&"freshly_fed").copy()
	v.feed_active = true
	var mix: float = draft.stir
	v.level_m = clampf((draft.kept_g + mix * (draft.flour_g + draft.water_g)) * VisualMapper.LEVEL_M_PER_G, 0.0,
			VisualMapper.LEVEL_M_MAX)
	v.feed_flour_m = clampf(draft.flour_g * VisualMapper.LEVEL_M_PER_G, 0.0, 0.03) * (1.0 - mix)
	v.feed_water_m = clampf(draft.water_g * VisualMapper.LEVEL_M_PER_G, 0.0, 0.03) * (1.0 - mix)
	v.feed_mix = mix
	return v


func _new_world() -> void:
	world = (load("res://src/view/world.tscn") as PackedScene).instantiate() as WorldView
	world.follow_session = false
	world.screen_h_pt = SCREEN_H_PT
	vp = SubViewport.new()
	vp.size = Vector2i(390, 844)
	(Engine.get_main_loop() as SceneTree).root.add_child(vp)
	vp.add_child(world)
	for n: Node in [world, world.rig, world.audio, world.jar.pops, world.wisps]:
		n.set_process(false)
	world.hand_feed.auto_process = false
	world.set_visuals(StateLooks.look_for(&"at_peak"))
	world.rig.now_ms = func() -> int: return _ms
	world.rig.set_jar_region(REGION, SCREEN_H_PT)
	world.rig.set_pose(OrbitCamera.HOME_YAW, OrbitCamera.HOME_PITCH, world.rig.home_dist, world.rig.home_target)
	_frame()
	feedback.clear()
	inputs.clear()
	lid_changes.clear()


## Starts a hand feed at `at_step` the way T3 does: jar_hold_allowed(false), then the first hand_feed_changed.
func _begin(at_step: StringName, hooch: float = 0.0) -> void:
	draft = FakeDraft.new()
	draft.jar_g = 120.0
	draft.hooch_g = hooch
	draft.kept_g = 120.0 - hooch
	draft.step = at_step
	world._on_hold_allowed(false)
	_changed()
	_frames(HandFeedView.ENTRY_S + 0.1)


func _go(to_step: StringName) -> void:
	draft.step = to_step
	_changed()
	_frames(OrbitCamera.FEED_STEP_S + 0.05)


func _frame(dt: float = DT) -> void:
	_ms += int(round(dt * 1000.0))
	world._process(dt)
	world.rig._process(dt)
	world.hand_feed.step_frame(dt)
	world.audio._process(dt)


func _frames(seconds: float) -> void:
	for i: int in int(round(seconds / DT)):
		_frame()


func _center() -> Vector2:
	return world.jar_hit_rect().get_center()


func _press(pos: Vector2) -> void:
	world.rig.press(0, pos)


func _drag(pos: Vector2) -> void:
	world.rig._lid_pos = pos
	world.rig.gestures.move(0, pos * world.rig.pt_per_unit(), _ms)


func _release(pos: Vector2) -> void:
	world.rig._lid_pos = pos
	world.rig.gestures.release(0, pos * world.rig.pt_per_unit(), _ms)


func _tap(pos: Vector2) -> void:
	_press(pos)
	_ms += 60
	_release(pos)


# ------------------------------------------------------------------ entry

func test_entry_props_in_jar_on_the_scale_and_the_step_framing() -> void:
	_new_world()
	check(not world.hand_feed_active(), "no feed yet")
	check_eq(world.prop_rect(&"scale"), Rect2(), "no prop rects outside a feed")
	_begin(FeedDraft.STEP_DISCARD)
	check(world.hand_feed_active(), "the first hand_feed_changed begins it")
	check_eq(String(world.hand_feed.name), "HandFeed", "QA seam: the node is HandFeed")
	check_eq(String(world.hand_feed.props.name), "HandFeedProps", "QA seam: the props are HandFeedProps")
	for n: StringName in HandFeedProps.MESHES + HandFeedProps.SPOTS:
		check(HandFeedProps.find(world.hand_feed.props, n) != null, "%s is there" % n)
	check_close(world.jar.position.y, HandFeedView.SCALE_H_M, 0.0, 1e-5, "the jar sits on the scale, +20 mm")
	check(world.rig.feed_mode, "the camera is the hand feed's")
	var want: OrbitCamera.Pose = world.hand_feed.framing(FeedDraft.STEP_DISCARD, world.rig)
	check_close(world.rig.pitch, want.pitch, 0.0, 0.01, "the Discard framing's pitch")
	check(world.rig.target.distance_to(want.target) < 1e-4, "and its target")
	for id: StringName in [&"scale", &"bowl", &"flour", &"scoop", &"jug", &"spoon", &"band"]:
		var r: Rect2 = world.prop_rect(id)
		check(r.size.x > 0.0 and r.size.y > 0.0, "prop_rect(%s) is on screen: %s" % [id, r])
	check(world.pops_should_mute(), "pops are muted for the whole hand feed")
	check_eq(world.hand_feed.display_g(), 120, "the scale shows the kept grams")
	check_eq(world.hand_feed.label.text, Keys.format(&"INFO_WEIGHT", {"grams": 120}), "through INFO_WEIGHT")


func test_visuals_follow_the_draft_and_the_sims_wait_for_the_end() -> void:
	_new_world()
	_begin(FeedDraft.STEP_FLOUR)
	draft.flour_g = 30.0
	_changed()
	check(world.shown_visuals().feed_active, "the draft's visuals show at once")
	check_close(world.shown_visuals().feed_flour_m, 30.0 * VisualMapper.LEVEL_M_PER_G, 0.0, 1e-6, "with its flour")
	var sim: VisualParams = StateLooks.look_for(&"hungry")
	world._on_state_changed(null, sim)
	check(world.shown_visuals().feed_active, "a state change during the feed is stored, not shown")
	draft.step = FeedDraft.STEP_DONE
	_bus().emit_signal(&"hand_feed_ended", FeedDraft.ENDING_APPLIED)
	_frames(HandFeedView.EXIT_S + 0.1)
	check(not world.shown_visuals().feed_active, "applied: the stored state shows")
	check_close(world.easer.goal.rise, sim.rise, 0.0, 1e-6, "the stored visuals are the goal")
	check(not world.hand_feed.showing(), "the props are out")
	check_close(world.jar.position.y, 0.0, 0.0, 1e-6, "the jar is off the scale")
	check(not world.rig.feed_mode, "the camera is free again")
	check(not world.pops_should_mute(), "pops come back")


# ------------------------------------------------------------------ gestures

func test_a_tap_is_1_g_and_a_hold_runs_to_the_catch() -> void:
	_new_world()
	_begin(FeedDraft.STEP_DISCARD)
	check_eq(world._press_route(_center()), OrbitCamera.ROUTE_FEED, "a press on the jar is the step's gesture")
	check_eq(world._press_route(Vector2(20.0, 200.0)), OrbitCamera.ROUTE_NONE, "elsewhere nothing: no orbit")
	_tap(_center())
	check_eq(draft.kept_g, 119.0, "a tap takes exactly 1 g")
	check_eq(feedback.count(&"feed_tick"), 1, "a tap sends one selection tick")
	_ms += 500
	_frames(0.5)
	feedback.clear()
	_press(_center())
	var t: float = 0.0
	while draft.kept_g > 40.0 and t < 10.0:
		_frame()
		t += DT
	check_eq(draft.kept_g, 40.0, "the hold lands exactly on the target keep")
	check_eq(feedback.count(&"feed_hold"), 1, "one light haptic when the hold starts")
	check(feedback.count(&"feed_tick") >= 10, "a tick each 5 g (%d)" % feedback.count(&"feed_tick"))
	check(t > 3.0 and t < 6.0, "79 g at the hold's rates takes about 4.3 s (%.2f)" % t)
	_frames(float(HandFeedHold.CATCH_MS) / 1000.0 - 0.05)
	check_eq(draft.kept_g, 40.0, "the catch holds")
	_frames(0.5)
	check(draft.kept_g < 40.0, "still held it goes on slowly (%.2f)" % draft.kept_g)
	_release(_center())
	var at: float = draft.kept_g
	_frames(0.3)
	check_eq(draft.kept_g, at, "released: nothing more")


func test_a_hold_stops_at_a_bound() -> void:
	_new_world()
	_begin(FeedDraft.STEP_FLOUR)
	draft.flour_g = 95.0
	draft.targets[&"flour"] = -1
	_changed()
	_press(_center())
	_frames(1.0)
	check_eq(draft.flour_g, 97.0, "flour stops at the bound")
	var n: int = inputs.size()
	_frames(0.5)
	check_eq(inputs.size(), n, "and sends nothing more until the next press")
	_release(_center())


func test_hold_03_a_double_tap_does_nothing_during_a_hand_feed() -> void:
	_new_world()
	_begin(FeedDraft.STEP_DISCARD)
	var yaw: float = world.rig.yaw
	var pitch: float = world.rig.pitch
	_tap(_center())
	_ms += 120
	_tap(_center())
	_frames(1.0)
	check(world.hold.is_on_counter(), "no lift")
	check(not world.rig.is_animating(), "no camera reset")
	check_close(world.rig.yaw, yaw, 0.0, 1e-4, "the yaw is the step's")
	check_close(world.rig.pitch, pitch, 0.0, 1e-4, "the pitch is the step's")
	check_eq(draft.kept_g, 118.0, "each of the two taps was its 1 g")


func test_orbit_and_pinch_are_off() -> void:
	_new_world()
	_begin(FeedDraft.STEP_FLOUR)
	var yaw: float = world.rig.yaw
	var p := Vector2(30.0, 220.0)
	_press(p)
	for i: int in 10:
		_drag(p + Vector2(10.0 * float(i + 1), 0.0))
		_frame()
	_release(p + Vector2(100.0, 0.0))
	_frames(0.5)
	check_close(world.rig.yaw, yaw, 0.0, 1e-4, "a drag off the jar doesn't orbit")


func test_lid_gestures_follow_the_step() -> void:
	_new_world()
	_begin(FeedDraft.STEP_OPEN_LID)
	check(world._lid_gestures_ok(), "Open: the lid's gestures are live while jar_hold_allowed is false")
	_go(FeedDraft.STEP_DISCARD)
	check(not world._lid_gestures_ok(), "Discard: not")
	_go(FeedDraft.STEP_CLOSE_LID)
	check(world._lid_gestures_ok(), "Close: live again")


func test_a_circle_on_the_jar_stirs_a_quarter() -> void:
	_new_world()
	_begin(FeedDraft.STEP_STIR)
	var c: Vector2 = world.hand_feed._jar_screen_center()
	var r: float = 40.0
	_press(c + Vector2(r, 0.0))
	for i: int in 37:
		var a: float = TAU * float(i) / 36.0
		_drag(c + Vector2(cos(a), sin(a)) * r)
		_frame()
	_release(c + Vector2(r, 0.0))
	check_close(draft.stir, HandFeedView.STIR_PER_CIRCLE, 0.0, 0.01, "one circle is 0.25 (%.3f)" % draft.stir)
	check_eq(feedback.count(&"stir_circle"), 1, "one light haptic for the circle")


func test_the_band_follows_the_finger_and_eases_to_the_surface() -> void:
	_new_world()
	_begin(FeedDraft.STEP_BAND)
	draft.stir = 1.0
	draft.flour_g = 50.0
	draft.water_g = 50.0
	_changed()
	var c: Vector2 = _center()
	_press(c)
	_drag(c + Vector2(0.0, -60.0))
	_frame()
	check(draft.band_k > 0.0, "the drag sets the band (%.3f)" % draft.band_k)
	_release(c + Vector2(0.0, -60.0))
	_frames(HandFeedView.BAND_EASE_S + 0.05)
	check_close(draft.band_k, world.hand_feed.surface_k(), 0.0, 1e-4, "released, it eases to the surface")
	check_close(world.jar.band.position.y, world.jar.floor_y + draft.band_k * VisualMapper.LEVEL_M_MAX, 0.0, 1e-5,
			"the band shows where the draft has it")


func test_the_starter_stays_level_while_the_jar_tips() -> void:
	_new_world()
	_begin(FeedDraft.STEP_HOOCH, 6.0)
	# An unset uniform reads null: the shader's default, 0.
	var standing: Variant = world.jar.starter_mat.get_shader_parameter(&"tip_slope")
	check(standing == null or is_zero_approx(standing as float), "standing: no tilt")
	_press(_center())
	_frames(0.6)
	var tip: float = world.hand_feed.tip_deg()
	check(tip > 10.0, "tipped (%.1f deg)" % tip)
	for m: ShaderMaterial in world.jar.starter_materials():
		check_close(m.get_shader_parameter(&"tip_slope") as float, tan(deg_to_rad(tip)), 0.0, 1e-5,
				"the starter and the liner tilt back by the jar's tip")
	_release(_center())
	_frames(1.0)
	check_close(world.jar.starter_mat.get_shader_parameter(&"tip_slope") as float, 0.0, 0.0, 1e-6, "set down: level again")


func test_the_scale_reading_stays_inside_the_display() -> void:
	_new_world()
	_begin(FeedDraft.STEP_STIR)
	var hf: HandFeedView = world.hand_feed
	draft.kept_g = 48.0
	draft.flour_g = 50.0
	draft.water_g = 50.0
	_changed()
	check_eq(hf.label.text, Keys.format(&"INFO_WEIGHT", {"grams": 148}), "148 g")
	check_close(hf.label.pixel_size, HandFeedView.LABEL_PIXEL_M, 1e-6, 0.0, "3 digits at the full 9 mm cap height")
	var w3: float = hf.label_width_m(hf.label.pixel_size)
	check(w3 <= HandFeedView.LABEL_MAX_W_M, "\"148 g\" is %.1f mm, within 40" % (w3 * 1000.0))
	draft.kept_g = 1100.0
	_changed()
	var w4: float = hf.label_width_m(hf.label.pixel_size)
	check(hf.label.pixel_size < HandFeedView.LABEL_PIXEL_M, "4 digits shrink")
	check(w4 <= HandFeedView.LABEL_MAX_W_M + 1e-5, "\"1200 g\" fits: %.1f mm" % (w4 * 1000.0))


func test_the_hooch_hold_tips_the_jar_and_pours() -> void:
	_new_world()
	_begin(FeedDraft.STEP_HOOCH, 6.0)
	_press(_center())
	_frames(0.5)
	check(world.hand_feed.tip_deg() > 10.0, "the jar tips over the bowl (%.1f deg)" % world.hand_feed.tip_deg())
	check(world.jar.basis.y.x < -0.1, "toward -X, the bowl's side")
	_frames(2.0)
	check_eq(draft.hooch_poured_g, 6.0, "all the hooch pours in about 1.5 s of holding")
	check(world.hand_feed.tip_deg() <= HandFeedView.TIP_MAX_DEG, "at most 35 degrees")
	_release(_center())
	_frames(1.0)
	check_eq(world.hand_feed.tip_deg(), 0.0, "let go, it tips back")


# ------------------------------------------------------------------ endings and the background

func test_canceled_crossfades_and_closes_the_lid_on_its_own() -> void:
	_new_world()
	_begin(FeedDraft.STEP_OPEN_LID)
	world._on_lid_requested(true)
	_frames(2.0)
	check(world.lid.is_off(), "the lid is off")
	_go(FeedDraft.STEP_DISCARD)
	lid_changes.clear()
	_bus().emit_signal(&"hand_feed_ended", FeedDraft.ENDING_CANCELED)
	check(not world.hand_feed.showing(), "the props are gone at once")
	check(world.cut_left > 0.0, "under a crossfade")
	_frames(3.0)
	check(world.lid.is_on(), "the lid closed on its own")
	check(lid_changes.size() > 0 and lid_changes[-1][1] == JarLid.CAUSE_AUTO, "cause auto: %s" % [lid_changes])
	check_close(world.jar.position.y, 0.0, 0.0, 1e-6, "the jar is off the scale")


func test_expired_snaps_the_lid_on() -> void:
	_new_world()
	_begin(FeedDraft.STEP_OPEN_LID)
	world._on_lid_requested(true)
	_frames(2.0)
	_go(FeedDraft.STEP_FLOUR)
	lid_changes.clear()
	_bus().emit_signal(&"hand_feed_ended", FeedDraft.ENDING_EXPIRED)
	check(world.lid.is_on(), "the lid is on at once")
	check(lid_changes.size() > 0 and lid_changes[-1][1] == JarLid.CAUSE_SNAP, "cause snap: %s" % [lid_changes])


func test_the_background_keeps_the_lid_and_props_and_the_resume_rule_decides() -> void:
	_new_world()
	_begin(FeedDraft.STEP_OPEN_LID)
	world._on_lid_requested(true)
	_frames(2.0)
	_go(FeedDraft.STEP_FLOUR)
	world.snap_for_background()
	check(world.lid.is_off(), "the lid stays off through a background (architecture §16.5)")
	check(world.hand_feed_active(), "the feed stays")
	check_close(world.jar.position.y, HandFeedView.SCALE_H_M, 0.0, 1e-5, "the jar stays on the scale")
	var keeps: bool = FeedDraft.survives_resume(null)
	world._on_resumed(null)
	check_eq(world.hand_feed_active(), keeps, "the resume rule decides (survives_resume: %s)" % keeps)


func test_away_from_the_counter_the_feed_is_staged_there() -> void:
	_new_world()
	world.set_place(&"window_sill", false)
	_begin(FeedDraft.STEP_DISCARD)
	check_eq(world.staged_place(), &"counter", "staged on the counter")
	check_eq(world.place, &"window_sill", "the real place stays")
	_bus().emit_signal(&"hand_feed_ended", FeedDraft.ENDING_APPLIED)
	_frames(HandFeedView.EXIT_S + 0.1)
	check_eq(world.staged_place(), &"", "unstaged at the end")
	check_eq(world.place, &"window_sill", "still the sill")


# ------------------------------------------------------------------ smoothness (D-115, architecture §17.7)

func _count_started() -> void:
	_started += 1


var _started: int = 0


func test_the_whole_hand_feed_holds_the_active_frame_cap() -> void:
	_new_world()
	_begin(FeedDraft.STEP_OPEN_LID)
	_frames(1.0)
	check(not world.hand_feed.is_animating(), "nothing of the feed's own moves between touches")
	check(world.is_busy(), "but World stays busy while the feed shows (§17.7)")
	_started = 0
	_bus().connect(&"interaction_started", _count_started)
	_frames(GameSession.IDLE_AFTER_S + 1.0)
	_bus().disconnect(&"interaction_started", _count_started)
	check(_started >= int((GameSession.IDLE_AFTER_S + 1.0) / WorldView.BUSY_PING_S) - 1,
			"interaction_started re-sent through a %.0f s pause, so Session never idles (%d)"
			% [GameSession.IDLE_AFTER_S + 1.0, _started])
	draft.step = FeedDraft.STEP_DONE
	_bus().emit_signal(&"hand_feed_ended", FeedDraft.ENDING_APPLIED)
	check(world.is_busy(), "busy while the props leave")
	_frames(HandFeedView.EXIT_S + 0.1)
	check(not world.hand_feed.showing(), "the props are out")
	var t: float = 0.0
	while world.is_busy() and t < 10.0:
		_frame()
		t += DT
	check(not world.is_busy(), "idle once the look settles after the feed (%.1f s)" % t)


## The largest move of `prop` between two frames over `seconds`, in mm, with `each_frame` run before each frame.
func _max_step_mm(prop: StringName, seconds: float, each_frame: Callable) -> float:
	var node: Node3D = HandFeedProps.find(world.hand_feed.props, prop)
	var last: Vector3 = node.global_position
	var worst: float = 0.0
	for i: int in int(round(seconds / DT)):
		each_frame.call()
		_frame()
		worst = maxf(worst, node.global_position.distance_to(last) * 1000.0)
		last = node.global_position
	return worst


func test_the_spoon_and_scoop_keep_their_pace_at_the_assists_rate() -> void:
	_new_world()
	_begin(FeedDraft.STEP_DISCARD)
	var g_per_frame: float = 60.0 * DT
	var take: Callable = func() -> void:
		if draft.kept_g - g_per_frame >= 30.0:
			draft.kept_g -= g_per_frame
			_changed()
	var spoon_mm: float = _max_step_mm(HandFeedProps.SPOON, 3.5, take)
	check(spoon_mm <= HandFeedView.PROP_STEP_MAX_MM,
			"the spoon moves at most %.0f mm a frame at 60 g/s (%.1f mm; 6C moved up to 160)"
			% [HandFeedView.PROP_STEP_MAX_MM, spoon_mm])
	check(not world.hand_feed.is_animating(), "and has finished its last trip")
	_go(FeedDraft.STEP_FLOUR)
	_frames(HandFeedView.TARE_S + 0.1)
	var add: Callable = func() -> void:
		if draft.flour_g + g_per_frame <= 90.0:
			draft.flour_g += g_per_frame
			_changed()
	var scoop_mm: float = _max_step_mm(HandFeedProps.SCOOP, 3.5, add)
	check(scoop_mm <= HandFeedView.PROP_STEP_MAX_MM,
			"the scoop moves at most %.0f mm a frame at 60 g/s (%.1f mm; 6C moved up to 74)"
			% [HandFeedView.PROP_STEP_MAX_MM, scoop_mm])


func test_the_jug_and_the_stirring_spoon_keep_the_bound() -> void:
	_new_world()
	_begin(FeedDraft.STEP_WATER)
	draft.flour_g = 50.0
	_frames(HandFeedView.TARE_S + 0.1)
	var pour: Callable = func() -> void:
		if draft.water_g + 1.0 <= 60.0:
			draft.water_g += 1.0
			_changed()
	var jug_mm: float = _max_step_mm(HandFeedProps.JUG, 2.5, pour)
	check(jug_mm <= HandFeedView.PROP_STEP_MAX_MM, "the jug lifts within the bound (%.1f mm)" % jug_mm)
	# A small feed in a low jar: the farthest the spoon goes from the stir at the surface to the wall by the mouth.
	draft.kept_g = 20.0
	draft.flour_g = 5.0
	draft.water_g = 5.0
	_go(FeedDraft.STEP_STIR)
	# The stir's assist: one whole stir over 1.5 s, then the scrape.
	var stir: Callable = func() -> void:
		if draft.stir < 1.0:
			draft.stir = minf(draft.stir + DT / 1.5, 1.0)
			world.hand_feed.update(draft, _visuals())
	var spoon_mm: float = _max_step_mm(HandFeedProps.SPOON, 1.5 + HandFeedView.SCRAPE_S + 0.5, stir)
	check(spoon_mm <= HandFeedView.PROP_STEP_MAX_MM,
			"the spoon stirs and scrapes within the bound, no jump into the scrape (%.1f mm; 6C: 122)" % spoon_mm)


var _sounds: Array[Array] = []
var _tick: int = 0


func _on_sound(file: String) -> void:
	_sounds.append([file, _tick])


func test_the_scrape_sounds_when_the_spoon_meets_the_glass() -> void:
	_new_world()
	_begin(FeedDraft.STEP_STIR)
	world.audio.sound_requested.connect(_on_sound)
	_sounds.clear()
	_tick = 0
	var start_tick: int = -1
	for i: int in int(round((1.5 + HandFeedView.SCRAPE_S) / DT)):
		if draft.stir < 1.0:
			draft.stir = minf(draft.stir + DT / 1.5, 1.0)
			world.hand_feed.update(draft, _visuals())
			if draft.stir >= 1.0:
				start_tick = _tick
		_tick += 1
		_frame()
	world.audio.sound_requested.disconnect(_on_sound)
	# Frames from the last stir input to the stroke: the sound waits for the spoon to reach the wall.
	var at: Array[int] = []
	for s: Array in _sounds:
		if s[0] == JarAudio.SCRAPE:
			at.append(int(s[1]) - start_tick)
	check_eq(at.size(), 1, "one scrape stroke: %s" % [at])
	if at.size() == 1:
		var want: float = HandFeedView.SCRAPE_LEAD * HandFeedView.SCRAPE_S / DT
		check_close(float(at[0]), want, 0.0, 1.0,
				"it plays SCRAPE_LEAD in, when the spoon reaches the wall (frame %d of %.0f, sound-6d)" % [at[0], want])
