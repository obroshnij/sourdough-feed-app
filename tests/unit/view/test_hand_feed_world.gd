extends TestCase
## 6D at World level (architecture §17.5 and §17.7, ux §25.3, §25.4 and §25.11, art §24.6; qa-6d's seams):
## - the first feed_draft_changed brings the props in, lifts the jar and sets it on the scale (+20 mm), and the
##   camera goes to the counter view; every draft shows its visuals; the sim's own state waits for the end
## - touches: a bag or the jug held pours (feed_manual, feed_bag_picked, feed_op), with the lid on it hovers and
##   bumps the lid; a tap only reports (feed_tapped); the jar tips toward the bowl and pours out down to the
##   scrape, or moves the band; the spoon stirs in circles, in the stir view, and scrapes the glass on the way out
## - the lid: its gestures stay live through the feed, it hovers over the mouth while anything is loose and is
##   ignored there (D-120), feed_close_held goes out once and it seats when nothing is loose
## - HOLD-03, orbit off, the endings, the background and the resume rule, the staging, the frame cap and the
##   1.5 m/s bound on every tracked prop point
## A fake T3 answers each feed_op in the same call, as HandFeedFlow does.

const U := preload("res://tests/unit/view/view_test_util.gd")
const DT: float = 1.0 / 60.0
const REGION: Rect2 = Rect2(0.0, 191.0, 390.0, 531.0)
const SCREEN_H_PT: float = 844.0
const FLOURS: Array[StringName] = [&"white_bread", &"whole_wheat", &"rye", &"spelt"]


## T1's JarDraft with simple ops, standing in for p6d_core's until it merges: the scrape and the room are
## SimConstants', hooch runs off first, pours land loose, a stir mixes STIR_G_PER_CIRCLE a circle.
class FakeJarDraft extends JarDraft:
	var hooch_left: float = 0.0

	func apply_op(p_op: StringName, amount: float) -> float:
		match p_op:
			OP_POUR_OUT:
				return pour_out(amount)
			OP_POUR_FLOUR:
				return pour_flour(amount)
			OP_POUR_WATER:
				return pour_water(amount)
			OP_STIR:
				return stir_by(amount)
			OP_STIR_TO:
				return stir_to(amount)
			OP_BAND:
				return set_band(amount)
		return 0.0

	func pour_out(g: float) -> float:
		if g <= 0.0:
			return 0.0
		poured = true
		var left: float = g
		var out: float = 0.0
		if hooch_state == HOOCH_ON_TOP:
			var h: float = minf(left, hooch_left)
			hooch_left -= h
			left -= h
			out += h
			if hooch_left <= 1e-9:
				hooch_state = HOOCH_POURED
		var take: float = clampf(left, 0.0, maxf(total_g() - SimConstants.SCRAPE_G, 0.0))
		kept_g -= take
		return out + take

	func pour_flour(g: float) -> float:
		var take: float = clampf(g, 0.0, room_g())
		flours_g[bag] = flours_g.get(bag, 0.0) + take
		loose_flours_g[bag] = loose_flours_g.get(bag, 0.0) + take
		return take

	func pour_water(g: float) -> float:
		var take: float = clampf(g, 0.0, room_g())
		water_g += take
		loose_water_g += take
		return take

	func stir_by(circles: float) -> float:
		if circles <= 0.0:
			return 0.0
		stirred = true
		_mix(circles * STIR_G_PER_CIRCLE)
		return circles

	func stir_to(k: float) -> float:
		var before: float = mixed_k()
		var added: float = flour_total_g() + water_g
		_mix(loose_g() - (1.0 - clampf(k, 0.0, 1.0)) * added)
		stirred = true
		return mixed_k() - before

	func set_band(k: float) -> float:
		band_k = clampf(k, 0.0, 1.0)
		return band_k

	func pick_bag(id: StringName) -> bool:
		if not bags.has(id) or id == bag:
			return false
		bag = id
		return true

	func _mix(g: float) -> void:
		var loose: float = loose_g()
		if g <= 0.0 or loose <= 0.0:
			return
		var keep: float = maxf(loose - g, 0.0) / loose
		loose_water_g *= keep
		for id: StringName in loose_flours_g:
			loose_flours_g[id] *= keep


var world: WorldView = null
var vp: SubViewport = null
var draft: FakeJarDraft = null
var feedback: Array[StringName] = []
var ops: Array[Array] = []
var picked: Array[StringName] = []
var manual_events: Array[bool] = []
var taps: Array[StringName] = []
var close_held: int = 0
var lid_changes: Array[Array] = []
var sounds: Array[String] = []
var _ms: int = 100000


func before_each() -> void:
	await U.tree_ready()
	var bus: Node = _bus()
	bus.connect(&"feedback", _on_feedback)
	bus.connect(&"feed_op", _on_op)
	bus.connect(&"feed_bag_picked", _on_bag)
	bus.connect(&"feed_manual", _on_manual)
	bus.connect(&"feed_tapped", _on_tapped)
	bus.connect(&"feed_close_held", _on_close_held)
	bus.connect(&"lid_changed", _on_lid_changed)


func after_each() -> void:
	var bus: Node = _bus()
	bus.disconnect(&"feedback", _on_feedback)
	bus.disconnect(&"feed_op", _on_op)
	bus.disconnect(&"feed_bag_picked", _on_bag)
	bus.disconnect(&"feed_manual", _on_manual)
	bus.disconnect(&"feed_tapped", _on_tapped)
	bus.disconnect(&"feed_close_held", _on_close_held)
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


func _on_bag(flour_id: StringName) -> void:
	picked.append(flour_id)
	if draft != null:
		draft.pick_bag(flour_id)


func _on_manual(on: bool) -> void:
	manual_events.append(on)


func _on_tapped(target: StringName, _at: Vector2) -> void:
	taps.append(target)


func _on_close_held() -> void:
	close_held += 1


func _on_lid_changed(state: StringName, cause: StringName) -> void:
	lid_changes.append([state, cause])
	if draft != null:
		draft.lid_off = state == JarLid.OFF


func _on_sound(file: String) -> void:
	sounds.append(file)


## The fake T3: applies the op to the draft and answers at once.
func _on_op(p_op: StringName, amount: float) -> void:
	ops.append([p_op, amount])
	if draft == null:
		return
	draft.apply_op(p_op, amount)
	_changed()


func _changed() -> void:
	_bus().emit_signal(&"feed_draft_changed", draft, _visuals())


func _visuals() -> VisualParams:
	var v: VisualParams = StateLooks.look_for(&"freshly_fed").copy()
	v.feed_active = true
	var loose_flour: float = 0.0
	for id: StringName in draft.loose_flours_g:
		loose_flour += draft.loose_flours_g[id]
	v.level_m = clampf((draft.total_g() - draft.loose_g()) * VisualMapper.LEVEL_M_PER_G, 0.0, VisualMapper.LEVEL_M_MAX)
	v.feed_flour_m = clampf(loose_flour * VisualMapper.LEVEL_M_PER_G, 0.0, 0.03)
	v.feed_water_m = clampf(draft.loose_water_g * VisualMapper.LEVEL_M_PER_G, 0.0, 0.03)
	v.feed_mix = draft.mixed_k()
	v.hooch_depth = 0.3 if draft.hooch_state == JarDraft.HOOCH_ON_TOP else 0.0
	return v


func _new_world(screen: Vector2i = Vector2i(390, 844), region: Rect2 = REGION) -> void:
	world = (load("res://src/view/world.tscn") as PackedScene).instantiate() as WorldView
	world.follow_session = false
	world.screen_h_pt = float(screen.y)
	vp = SubViewport.new()
	vp.size = screen
	(Engine.get_main_loop() as SceneTree).root.add_child(vp)
	vp.add_child(world)
	for n: Node in [world, world.rig, world.audio, world.jar.pops, world.wisps]:
		n.set_process(false)
	world.hand_feed.auto_process = false
	world.hand_feed.now_ms = func() -> int: return _ms
	world.set_visuals(StateLooks.look_for(&"at_peak"))
	world.rig.now_ms = func() -> int: return _ms
	world._on_jar_region_changed(region)
	world.rig.set_pose(OrbitCamera.HOME_YAW, OrbitCamera.HOME_PITCH, world.rig.home_dist, world.rig.home_target)
	world.audio.sound_requested.connect(_on_sound)
	_frame()
	_clear()


func _clear() -> void:
	feedback.clear()
	ops.clear()
	picked.clear()
	manual_events.clear()
	taps.clear()
	close_held = 0
	lid_changes.clear()
	sounds.clear()


## Starts a feed the way T3 does: jar_hold_allowed(false), then the first feed_draft_changed.
func _begin(hooch: float = 0.0, wait: bool = true) -> void:
	draft = FakeJarDraft.new()
	draft.jar_g = 120.0
	draft.hooch_g = hooch
	draft.hooch_left = hooch
	draft.hooch_state = JarDraft.HOOCH_ON_TOP if hooch > 0.0 else JarDraft.HOOCH_NONE
	draft.kept_g = 120.0 - hooch
	draft.bags = FLOURS.duplicate()
	draft.bag = &"white_bread"
	world._on_hold_allowed(false)
	_changed()
	if wait:
		_frames(HandFeedView.ENTRY_S + 0.1)
	_clear()


## The lid off by its assist (Bus.lid_requested), as the counter's lid button does.
func _open_lid() -> void:
	world._on_lid_requested(true)
	_frames(2.0)


func _frame(dt: float = DT) -> void:
	_ms += int(round(dt * 1000.0))
	world._process(dt)
	world.rig._process(dt)
	world.hand_feed.step_frame(dt)
	world.audio._process(dt)


func _frames(seconds: float) -> void:
	for i: int in int(round(seconds / DT)):
		_frame()


func _center(id: StringName) -> Vector2:
	return world.prop_rect(id).get_center()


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


## Presses `pos`, then drags it by `by` over `seconds`, one step a frame.
func _drag_by(pos: Vector2, by: Vector2, seconds: float) -> Vector2:
	_press(pos)
	var n: int = maxi(int(round(seconds / DT)), 1)
	var at: Vector2 = pos
	for i: int in n:
		at = pos + by * float(i + 1) / float(n)
		_drag(at)
		_frame()
	return at


func _sum(p_op: StringName) -> float:
	var t: float = 0.0
	for o: Array in ops:
		if o[0] == p_op:
			t += float(o[1])
	return t


func _count(list: Array, value: Variant) -> int:
	var n: int = 0
	for x: Variant in list:
		if x == value:
			n += 1
	return n


# ------------------------------------------------------------------ entry

## QA-P6-46 (art §24.6.4 at 74c493b): on T3's built regions the jar on its scale is 40% of the free region but at
## least COUNTER_MIN_PT (160 pt) tall. The SE 3 (y 156 to 507, 351 pt) goes to 45.6%, the 17 Pro Max (y 198 to 762,
## 564 pt) stays at 40%, and every touchable prop meets rule 2 inside the region. Headless, so the rects are
## projected bounds plus 8 pt; art's layout_check.gd measures the visible pixels (LAYOUT PASS at --min-pt=160).
func test_qa_p6_46_the_counter_keeps_160_pt_on_the_se_and_40_percent_on_the_pro_max() -> void:
	check_close(HandFeedView.counter_share(351.0 / 667.0, 667.0) * 667.0 / 351.0, 160.0 / 351.0, 0.0, 1e-6,
			"SE: %.1f%% of its region" % (16000.0 / 351.0))
	check_close(HandFeedView.counter_share(564.0 / 956.0, 956.0) * 956.0 / 564.0, HandFeedView.COUNTER_FRAC, 0.0, 1e-6,
			"Pro Max: 40%, since 40% of 564 pt is 225.6 pt")
	check_close(HandFeedView.counter_share(0.5, 0.0), 0.5 * HandFeedView.COUNTER_FRAC, 0.0, 1e-6,
			"an unknown screen height leaves out the floor")
	var phones: Array[Array] = [["SE 3", Vector2i(375, 667), 156.0, 507.0, 160.0],
			["17 Pro Max", Vector2i(440, 956), 198.0, 762.0, 0.40 * 564.0]]
	for phone: Array in phones:
		var tag: String = phone[0] as String
		var size: Vector2i = phone[1] as Vector2i
		var region := Rect2(0.0, phone[2] as float, float(size.x), (phone[3] as float) - (phone[2] as float))
		_new_world(size, region)
		_begin(0.0, false)
		_frames(HandFeedView.ENTRY_S + 0.3)
		var span: float = _counter_span_pt()
		print("    %s: the jar on its scale %.1f pt (%.1f%% of the %.0f pt region), Mac estimate" % [tag, span,
				100.0 * span / region.size.y, region.size.y])
		check_close(span, phone[4] as float, 0.0, 1.0, "%s: the jar on its scale is %.1f pt (%.2f)"
				% [tag, phone[4] as float, span])
		for id: StringName in [&"jar", &"lid", &"jug", &"spoon", &"bag_white_bread", &"bag_whole_wheat", &"bag_rye",
				&"bag_spelt"]:
			var r: Rect2 = world.prop_rect(id)
			check(region.grow(0.5).encloses(r), "%s: prop_rect(%s) %s is inside the region %s" % [tag, id, r, region])
			check(r.size.x >= 60.0 and r.size.y >= 60.0, "%s: %s is at least 60 x 60 pt: %s" % [tag, id, r.size])
		vp.free()
		vp = null
		world = null


## The jar on its scale's height on screen in pt, through the camera, from the points counter_pose fits: a
## 12-gon of the jar's outer radius at its foot and top, and the scale's box.
func _counter_span_pt() -> float:
	var cam: Camera3D = world.rig.camera
	var to_world: Transform3D = world.jar.global_transform
	var pts: Array[Vector3] = []
	for i: int in 12:
		var a: float = TAU * float(i) / 12.0
		var r: float = JarGeometry.OUTER_RADIUS_M
		pts.append(Vector3(cos(a) * r, 0.0, sin(a) * r))
		pts.append(Vector3(cos(a) * r, JarGeometry.HEIGHT_M, sin(a) * r))
	for x: float in [-0.07, 0.07]:
		for z: float in [-0.06, 0.06]:
			pts.append(Vector3(x, -HandFeedView.SCALE_H_M, z))
			pts.append(Vector3(x, 0.0, z))
	var lo: float = INF
	var hi: float = -INF
	for q: Vector3 in pts:
		var y: float = cam.unproject_position(to_world * q).y
		lo = minf(lo, y)
		hi = maxf(hi, y)
	return hi - lo


func test_entry_lifts_the_jar_onto_the_scale_brings_the_props_and_frames_the_counter() -> void:
	_new_world()
	check(not world.hand_feed_active(), "no feed yet")
	check_eq(world.prop_rect(&"scale"), Rect2(), "no prop rects outside a feed")
	_begin(0.0, false)
	check(world.hand_feed_active(), "the first feed_draft_changed begins it")
	check_eq(String(world.hand_feed.name), "HandFeed", "QA seam: the node is HandFeed")
	check_eq(String(world.hand_feed.props.name), "HandFeedProps", "QA seam: the props are HandFeedProps")
	for n: StringName in HandFeedProps.MESHES + HandFeedProps.SPOTS:
		check(HandFeedProps.find(world.hand_feed.props, n) != null, "%s is there" % n)
	var top: float = 0.0
	var top_at: float = 0.0
	var t: float = 0.0
	while t < HandFeedView.ENTRY_S + 0.1:
		_frame()
		t += DT
		if world.jar.position.y > top:
			top = world.jar.position.y
			top_at = t
	check_close(top, HandFeedView.LIFT_HIGH_M, 0.0, 0.001, "the jar goes up 30 mm first (%.1f mm)" % (top * 1000.0))
	check(top_at <= HandFeedView.ENTRY_DOWN_AT_S + DT, "at %.2f s, before it comes down" % top_at)
	check_close(world.jar.position.y, HandFeedView.SCALE_H_M, 0.0, 1e-5, "then sits on the scale, +20 mm")
	check(world.rig.feed_mode, "the camera is the counter's")
	var want: OrbitCamera.Pose = world.hand_feed.counter
	check(want != null, "the counter view is worked out from the region")
	check_close(world.rig.pitch, want.pitch, 0.0, 0.01, "the counter view's pitch (%.1f)" % world.rig.pitch)
	check_close(world.rig.yaw, want.yaw, 0.0, 0.01, "and its yaw")
	# ux §25.3 rule 2: every touchable prop's padded rect is on screen and at least 60 x 60 pt (1 pt a unit here).
	# The band is too thin for its own target (a vertical drag on the jar moves it); rule 5: the bowl may crop.
	var screen := Rect2(Vector2.ZERO, Vector2(390.0, 844.0))
	for id: StringName in [&"jar", &"lid", &"jug", &"spoon", &"bag_white_bread", &"bag_whole_wheat", &"bag_rye",
			&"bag_spelt"]:
		var r: Rect2 = world.prop_rect(id)
		check(screen.encloses(r), "prop_rect(%s) is on screen: %s" % [id, r])
		check(r.size.x >= 60.0 and r.size.y >= 60.0, "and at least 60 x 60 pt: %s" % r.size)
	for id: StringName in [&"band", &"scale", &"bowl"]:
		check(world.prop_rect(id).intersects(screen), "prop_rect(%s) shows: %s" % [id, world.prop_rect(id)])
	check(world.pops_should_mute(), "pops are muted for the whole feed")
	check_eq(world.hand_feed.display_g(), 120, "the scale shows the jar's grams")
	check_eq(world.hand_feed.label.text, Keys.format(&"INFO_WEIGHT", {"grams": 120}), "through INFO_WEIGHT")


func test_each_hold_prop_is_hit_at_its_rect_center() -> void:
	_new_world()
	_begin()
	for id: StringName in [&"jug", &"spoon", &"bag_white_bread", &"bag_whole_wheat", &"bag_rye", &"bag_spelt"]:
		check_eq(world.feed_target(_center(id)), id, "a press at %s's center picks it" % id)
	check_eq(world.feed_target(_center(&"jar")), FeedTouch.JAR, "the jar's center picks the jar")
	check_eq(world.feed_target(Vector2(195.0, 200.0)), FeedTouch.COUNTER, "the wall above is the counter")


func test_the_draft_shows_and_the_sims_state_waits_for_the_end() -> void:
	_new_world()
	_begin()
	_open_lid()
	draft.pour_flour(30.0)
	_changed()
	# Grams from the controls: the bag arcs over and pours first, and the layer waits for its stream.
	_frames(2.0)
	check(world.shown_visuals().feed_active, "the draft's visuals show")
	check_close(world.shown_visuals().feed_flour_m, 30.0 * VisualMapper.LEVEL_M_PER_G, 0.0, 1e-4,
			"with its loose flour, eased in (rule 7)")
	var sim: VisualParams = StateLooks.look_for(&"hungry")
	world._on_state_changed(null, sim)
	check(world.shown_visuals().feed_active, "a state change during the feed is stored, not shown")
	_bus().emit_signal(&"hand_feed_ended", JarDraft.ENDING_APPLIED)
	_frames(HandFeedView.exit_s() + 0.1)
	check(not world.shown_visuals().feed_active, "applied: the stored state shows")
	check_close(world.easer.goal.rise, sim.rise, 0.0, 1e-6, "the stored visuals are the goal")
	check(not world.hand_feed.showing(), "the props are out")
	check_close(world.jar.position.y, 0.0, 0.0, 1e-6, "the jar is off the scale")
	check(not world.rig.feed_mode, "the camera is free again")
	check(not world.pops_should_mute(), "pops come back")


## The ruling of 2026-12-23: the feed that spilled ends with a fresh run that waits at 0 g while the smear hides,
## then flows down to the sim's grams over about VisualEaser.SETTLE_S. The feed wiped the old smear.
func test_a_feed_that_spilled_ends_with_a_fresh_run_flowing_in() -> void:
	_new_world()
	var before: VisualParams = StateLooks.look_for(&"at_peak")
	before.spill_g = 20.0
	before.spill_dry = 0.8
	world.set_visuals(before)
	check(world.jar.smear.visible, "an old spill on the glass")
	_begin()
	check(not world.jar.smear.visible, "hidden during the feed")
	var sim: VisualParams = StateLooks.look_for(&"freshly_fed")
	sim.spill_g = 35.0
	sim.spill_dry = 0.0
	world._on_state_changed(null, sim)
	_bus().emit_signal(&"hand_feed_ended", JarDraft.ENDING_APPLIED)
	check_eq(world.easer.shown.spill_g, 0.0, "the fresh run starts from nothing")
	check_eq(world.easer.shown.spill_dry, 0.0, "wet")
	_frame()
	var first: float = float(world.jar.smear_mat.get_shader_parameter(&"spill_g"))
	check(first < 5.0, "a little after one frame (%.2f g), not the old 20 g" % first)
	_frames(VisualEaser.SETTLE_S + 0.2)
	check_close(float(world.jar.smear_mat.get_shader_parameter(&"spill_g")), 35.0, 0.0, 2.0,
			"then it flows down to the sim's grams")
	check(world.jar.smear.visible, "and shows")
	world.feed.begin(FeedMoment.SETTLE)
	world._spill_fresh = true
	world._process(DT)
	check(world.easer.shown.spill_g < 1.0, "while the settle beat hides the smear, a fresh run waits at 0 g (%.2f)"
			% world.easer.shown.spill_g)
	check(world.jar.smear_blocked, "hidden then")
	world.feed = FeedMoment.new()
	world._process(DT)
	check(not world._spill_fresh, "and flows once the smear shows")


## A feed that didn't spill leaves the glass clean at once: the old smear never eases away under the props.
func test_a_feed_that_did_not_spill_wipes_the_smear_at_once() -> void:
	_new_world()
	var before: VisualParams = StateLooks.look_for(&"at_peak")
	before.spill_g = 20.0
	before.spill_dry = 0.8
	world.set_visuals(before)
	_begin()
	var sim: VisualParams = StateLooks.look_for(&"freshly_fed")
	sim.spill_g = 0.0
	sim.spill_dry = 0.0
	world._on_state_changed(null, sim)
	_bus().emit_signal(&"hand_feed_ended", JarDraft.ENDING_APPLIED)
	check(world.easer.shown.spill_g == 0.0 and world.easer.shown.spill_dry == 0.0, "wiped at once")
	_frame()
	check(not world.jar.smear.visible, "gone")


# ------------------------------------------------------------------ bags and the jug

func test_a_bag_held_with_the_lid_on_hovers_and_bumps_the_lid_and_pours_nothing() -> void:
	_new_world()
	_begin()
	var at: Vector2 = _center(&"bag_rye")
	_press(at)
	_frames(0.2)
	check(manual_events.is_empty(), "not manual before HOLD_MS")
	_frames(0.1)
	check_eq(manual_events, [true] as Array[bool], "manual at 250 ms still")
	check_eq(picked, [&"rye"] as Array[StringName], "the bag is picked")
	check_eq(draft.bag, &"rye", "T3 selects it")
	_frames(1.5)
	var c: HandFeedView.Carry = world.hand_feed.carry(HandFeedProps.BAG_RYE)
	check_close(c.u, HandFeedView.HOVER_U, 0.0, 1e-4, "it stops beside the lid (u %.2f)" % c.u)
	check_eq(c.tip, 0.0, "untipped")
	check_eq(_count(feedback, &"lid_bump"), 1, "one lid_bump: %s" % [feedback])
	check_eq(_sum(JarDraft.OP_POUR_FLOUR), 0.0, "no flour")
	_release(at)
	check_eq(manual_events, [true, false] as Array[bool], "manual off at the release")
	_frames(1.5)
	check_eq(c.u, 0.0, "back at its spot")


func test_a_bag_held_with_the_lid_off_arcs_tips_and_pours_at_the_ramp() -> void:
	_new_world()
	_begin()
	_open_lid()
	check(world.hand_feed.lid_off, "the mouth is clear")
	_clear()
	var at: Vector2 = _center(&"bag_spelt")
	_press(at)
	var first_at: float = -1.0
	var t: float = 0.0
	while t < 3.0:
		_frame()
		t += DT
		if first_at < 0.0 and _sum(JarDraft.OP_POUR_FLOUR) > 0.0:
			first_at = t
	var c: HandFeedView.Carry = world.hand_feed.carry(HandFeedProps.BAG_SPELT)
	var reach: float = FeedTouch.HOLD_MS / 1000.0 + c.arc_s - HandFeedView.TIP_OVERLAP_S + HandFeedView.TIP_S
	check_between(first_at, reach - 2.0 * DT, reach + 3.0 * DT,
			"the first gram once the arc (%.2f s) and the tip are done (%.2f s)" % [c.arc_s, first_at])
	check_close(c.arc_s, maxf(HandFeedView.ARC_MIN_S, HandFeedView.ARC_S_PER_M * HandFeedView.arc_length(c.lip_rest, c.lip_mouth)),
			0.0, 1e-6, "the arc's time is max(350 ms, 1.2 ms/mm)")
	check_close(c.tip, HandFeedView.BAG_TIP_DEG, 0.0, 0.01, "tipped to pour")
	var flowing: float = t - first_at
	var want: float = HandFeedView.RATE_START_G_S * minf(flowing, HandFeedView.RAMP_S) \
			+ HandFeedView.RATE_FAST_G_S * maxf(flowing - HandFeedView.RAMP_S, 0.0)
	check_close(draft.flours_g.get(&"spelt", 0.0), want, 0.0, 1.0,
			"10 g/s for a second, then 30 g/s (%.1f g in %.2f s)" % [draft.flours_g.get(&"spelt", 0.0), flowing])
	check_eq(draft.loose_flours_g.get(&"spelt", 0.0), draft.flours_g.get(&"spelt", 0.0), "all of it loose")
	check_eq(_count(feedback, &"feed_hold"), 1, "feed_hold once at the first flow")
	check_eq(_count(feedback, &"feed_tick"), floori(draft.flours_g[&"spelt"] / HandFeedView.TICK_G), "a tick every 5 g")
	check(sounds.has(JarAudio.BAG_TIP % "spelt"), "the spelt bag's tip sound: %s" % [sounds])
	check(world.audio.loop_live("flour_pour"), "flour_pour loops while the stream shows")
	_release(at)
	_frames(0.5)
	check(not world.audio.loop_live("flour_pour"), "and fades once it stops")
	_frames(1.0)
	check_eq(c.u, 0.0, "the bag is back")


func test_the_jug_stops_at_the_room_and_hovers_back() -> void:
	_new_world()
	_begin()
	_open_lid()
	draft.kept_g = 190.0
	_changed()
	_clear()
	# The jar's room comes from the draft, so the test holds at either capacity (200 g, or the brim in Phase 8).
	var limit: float = draft.total_g() + draft.room_g()
	var at: Vector2 = _center(&"jug")
	_press(at)
	var waited: float = 0.0
	while draft.room_g() > 1e-3 and waited < 120.0:
		_frames(0.5)
		waited += 0.5
	_frames(0.5)
	check_close(draft.total_g(), limit, 0.0, 1e-3, "water up to the jar's room (%.1f g, %.1f s)" % [limit, waited])
	check_eq(_count(feedback, &"feed_bound"), 1, "feed_bound once at the limit")
	var c: HandFeedView.Carry = world.hand_feed.carry(HandFeedProps.JUG)
	check(c.full, "the jug knows it's full")
	check_close(c.tip, HandFeedView.JUG_TIP_DEG - HandFeedView.FULL_BACK_DEG, 0.0, 0.01, "tipped back 10 degrees")
	_release(at)


# ------------------------------------------------------------------ taps

func test_a_tap_only_reports_its_target() -> void:
	_new_world()
	_begin()
	for id: StringName in [&"jug", &"bag_white_bread", &"spoon", &"jar", &"bowl"]:
		taps.clear()
		_tap(_center(id))
		_frames(0.3)
		check_eq(taps, [id if id != &"jar" else FeedTouch.JAR] as Array[StringName], "a tap on %s" % id)
	_tap(Vector2(195.0, 200.0))
	_frames(0.3)
	check_eq(taps[-1], FeedTouch.COUNTER, "a tap on the wall is the counter's")
	check(ops.is_empty(), "taps move no grams: %s" % [ops])
	check(manual_events.is_empty(), "and nothing turns manual")
	check(picked.is_empty(), "nor picks a bag")


func test_hold_03_a_double_tap_does_nothing_during_a_feed() -> void:
	_new_world()
	_begin()
	var yaw: float = world.rig.yaw
	var pitch: float = world.rig.pitch
	_tap(_center(&"jar"))
	_ms += 120
	_tap(_center(&"jar"))
	_frames(1.0)
	check(world.hold.is_on_counter(), "no lift")
	check(not world.rig.is_animating(), "no camera reset")
	check_close(world.rig.yaw, yaw, 0.0, 1e-4, "the yaw stays")
	check_close(world.rig.pitch, pitch, 0.0, 1e-4, "the pitch stays")
	check_eq(taps, [FeedTouch.JAR, FeedTouch.JAR] as Array[StringName], "two taps on the jar")


func test_orbit_and_pinch_are_off() -> void:
	_new_world()
	_begin()
	var yaw: float = world.rig.yaw
	var end: Vector2 = _drag_by(Vector2(30.0, 220.0), Vector2(100.0, 0.0), 10.0 * DT)
	_release(end)
	_frames(0.5)
	check_close(world.rig.yaw, yaw, 0.0, 1e-4, "a drag on the counter doesn't orbit")


# ------------------------------------------------------------------ the jar

func test_the_jar_tips_toward_the_bowl_pours_out_to_the_scrape_and_rights_itself() -> void:
	_new_world()
	_begin()
	_open_lid()
	_clear()
	var dir: Vector2 = world.hand_feed._jar_to_bowl_dir()
	check(absf(dir.x) > absf(dir.y), "the bowl is to the side on screen (%s)" % dir)
	var by := Vector2(signf(dir.x) * 200.0, 0.0)
	var end: Vector2 = _drag_by(_center(&"jar"), by, 0.3)
	check_eq(manual_events, [true] as Array[bool], "manual")
	_frames(0.3)
	check_close(world.hand_feed.tip_deg(), HandFeedView.TIP_MAX_DEG, 0.0, 0.5, "tipped to 35 degrees at most")
	check(world.jar.basis.y.dot(Vector3.UP) < cos(deg_to_rad(30.0)), "the jar itself leans")
	for m: ShaderMaterial in world.jar.starter_materials():
		check_close(m.get_shader_parameter(&"tip_slope") as float, tan(deg_to_rad(world.hand_feed.tip_deg())), 0.0,
				1e-4, "the starter stays level in the tipped jar")
	check(_sum(JarDraft.OP_POUR_OUT) > 5.0, "it pours out (%.1f g)" % _sum(JarDraft.OP_POUR_OUT))
	_frames(4.0)
	check_close(draft.total_g(), SimConstants.SCRAPE_G, 0.0, 1e-3, "down to the scrape, never past it")
	check_eq(_count(feedback, &"feed_bound"), 1, "feed_bound once at the scrape")
	check(world.hand_feed.bowl_g() > 100.0, "the bowl has it")
	_release(end)
	_frames(HandFeedView.RIGHT_S + 0.05)
	check_eq(world.hand_feed.tip_deg(), 0.0, "upright again in 300 ms")
	check_eq(manual_events, [true, false] as Array[bool], "manual off")


func test_hooch_runs_off_first_and_keeps_the_tip_after_a_quick_release() -> void:
	_new_world()
	_begin(6.0)
	_open_lid()
	var dir: Vector2 = world.hand_feed._jar_to_bowl_dir()
	var end: Vector2 = _drag_by(_center(&"jar"), Vector2(signf(dir.x) * 60.0, 0.0), 0.15)
	var t: float = 0.0
	while draft.hooch_state == JarDraft.HOOCH_ON_TOP and t < 3.0:
		_frame()
		t += DT
	check_eq(draft.hooch_state, JarDraft.HOOCH_POURED, "the whole layer runs off (%.2f s)" % t)
	check_close(draft.kept_g, 114.0, 0.0, 2.0, "the starter barely, if at all (%.1f g)" % draft.kept_g)
	_release(end)
	var tip_at_release: float = world.hand_feed.tip_deg()
	_frames(0.1)
	check(world.hand_feed.tip_deg() > 0.0 or tip_at_release == 0.0, "the jar rights itself after the layer")
	_frames(HandFeedView.HOOCH_KEEP_S + HandFeedView.RIGHT_S + 0.1)
	check_eq(world.hand_feed.tip_deg(), 0.0, "upright within the hooch's 0.6 s and the 300 ms")


## Art §25.1: a bag's flour lands inside the mouth on the starter, the discard lands in the bowl, each names its
## pour for FeedFrameTrace, one at a time, and the tail falls after the release. QA's switch hides the stream only.
func test_the_pour_streams_follow_each_pour_and_land_inside() -> void:
	_new_world()
	_begin()
	_open_lid()
	var hf: HandFeedView = world.hand_feed
	var streams: PourStreams = hf.streams
	check(not streams.busy() and hf.stream_name() == "", "no stream before a pour")
	var at: Vector2 = _center(&"bag_spelt")
	_press(at)
	var seen: bool = false
	var t: float = 0.0
	while t < 3.0:
		_frame()
		t += DT
		if streams.flour.visible and streams.mound.visible:
			seen = true
			break
	check(seen, "the spelt's curtain and its mound show once the flour lands (%.2f s)" % t)
	check_eq(hf.stream_name(), "flour", "the trace's stream column says flour")
	check_eq(streams.kind, PourStreams.Kind.FLOUR, "a flour stream")
	var land: Vector3 = streams.landing_point()
	check(Vector2(land.x, land.z).length() <= JarGeometry.INNER_RADIUS_M - HandFeedView.STREAM_GLASS_GAP_M + 1e-4,
			"it lands inside the mouth (%.1f mm off the axis)" % (Vector2(land.x, land.z).length() * 1000.0))
	check_close(land.y, hf._surface_y(), 0.0, 1e-4, "on the starter's surface")
	check_eq(streams.flour_mat.get_shader_parameter(&"flour_color"), HandFeedProps.FLOUR_DRY[&"spelt"],
			"in the spelt's own color")
	check(not streams.water.visible and not streams.starter.visible, "one stream at a time")
	QualityTier.dbg_streams_off = true
	_frames(0.2)
	check(streams.shown_tris() == 0 and hf.stream_name() == "flour", "streams off: nothing drawn, the pour goes on")
	QualityTier.dbg_streams_off = false
	_frame()
	_release(at)
	_frame()
	check(hf.stream_name() == "" and streams.busy(), "released: the trace says no stream, the tail still falls")
	check(hf.is_animating(), "and the feed keeps drawing frames for it")
	_frames(PourStreams.MOUND_SINK_S + 0.5)
	check(not streams.busy(), "gone once it lands and the mound sinks")
	var dir: Vector2 = hf._jar_to_bowl_dir()
	var end: Vector2 = _drag_by(_center(&"jar"), Vector2(signf(dir.x) * 200.0, 0.0), 0.3)
	_frames(0.5)
	check_eq(hf.stream_name(), "starter", "the discard names itself")
	check(streams.starter.visible, "the rope shows")
	land = streams.landing_point()
	var bowl: Vector3 = HandFeedProps.POS[HandFeedProps.SPOT_POUR_BOWL]
	check(Vector2(land.x - bowl.x, land.z - bowl.z).length() <= 0.0578 - HandFeedView.STREAM_BOWL_GAP_M + 1e-4,
			"it lands in the bowl (%.1f mm from its pour spot)" % (Vector2(land.x - bowl.x, land.z - bowl.z).length() * 1000.0))
	check(land.y < 0.0497, "below the bowl's rim, on its pile (%.1f mm)" % (land.y * 1000.0))
	check(streams.shown_tris() <= 2030, "the rope's %d triangles" % streams.shown_tris())
	_release(end)
	_frames(HandFeedView.RIGHT_S + 1.0)
	check(not streams.busy(), "gone after the jar rights itself")


func test_a_vertical_drag_on_the_jar_moves_the_band_and_it_eases_to_the_surface() -> void:
	_new_world()
	_begin()
	var start: float = world.hand_feed.band_level_m()
	var end: Vector2 = _drag_by(_center(&"jar"), Vector2(0.0, -40.0), 0.3)
	check(world.hand_feed.touch.verb == FeedTouch.VERB_BAND, "a vertical first move picks the band")
	check(_sum(JarDraft.OP_BAND) > 0.0, "band ops go out")
	check(draft.band_k * VisualMapper.LEVEL_M_MAX > start, "up the glass (%.4f m from %.4f)"
			% [draft.band_k * VisualMapper.LEVEL_M_MAX, start])
	check(is_zero_approx(world.hand_feed.tip_deg()), "no tip")
	_release(end)
	_frames(HandFeedView.BAND_EASE_S + 0.1)
	check_close(draft.band_k, world.hand_feed.surface_k(), 0.0, 1e-4, "it eases to the starter's surface")


# ------------------------------------------------------------------ the spoon

func test_the_spoon_stirs_in_circles_in_the_stir_view_and_scrapes_on_the_way_out() -> void:
	_new_world()
	_begin()
	_open_lid()
	draft.pour_flour(35.0)
	draft.pour_water(35.0)
	_changed()
	_frames(2.5)
	_clear()
	var at: Vector2 = _center(&"spoon")
	_press(at)
	_frames(0.3)
	check_eq(manual_events, [true] as Array[bool], "the spoon's hold turns manual")
	_frames(HandFeedView.SPOON_IN_S + 0.4)
	check(world.hand_feed.spoon_state() == HandFeedView.Spoon.STIR, "in the starter")
	check(world.hand_feed.stir_view(), "in the stir view")
	check_close(world.rig.pitch, HandFeedView.STIR_PITCH, 0.0, 0.5, "pitch 45 (%.1f)" % world.rig.pitch)
	# Two circles of 40 pt radius through the press point, 32 steps each: 64 segments turn 63 x 1/32 of a circle.
	var center: Vector2 = at - Vector2(40.0, 0.0)
	for i: int in range(1, 65):
		var a: float = TAU * float(i) / 32.0
		_drag(center + Vector2(cos(a), sin(a)) * 40.0)
		_frame()
	var circles: float = _sum(JarDraft.OP_STIR)
	check_close(circles, 63.0 / 32.0, 0.0, 1e-3, "two circles of the finger are 2 less the first segment (%.3f)" % circles)
	check(_count(feedback, &"stir_circle") >= 1, "stir_circle pulses: %s" % [feedback])
	check(sounds.has("stir_circle_1") or sounds.has("stir_circle_2"), "the circle sound: %s" % [sounds])
	check(draft.stirred, "stirred")
	check(draft.loose_g() < 1e-6, "70 g loose mix in under 2 circles of 40 g")
	check(_count(feedback, &"stir_done") == 1, "stir_done once the loose layers are in")
	sounds.clear()
	var released_ms: int = _ms
	_release(at)
	var scrape_ms: int = -1
	for i: int in int(round((HandFeedView.SPOON_OUT_S + 0.1) / DT)):
		_frame()
		if scrape_ms < 0 and sounds.has(JarAudio.SCRAPE):
			scrape_ms = _ms - released_ms
	check_eq(_count(sounds, JarAudio.SCRAPE), 1, "one scrape: %s" % [sounds])
	check_between(float(scrape_ms), HandFeedView.SCRAPE_WALL_S * 1000.0, HandFeedView.SCRAPE_WALL_S * 1000.0 + 20.0,
			"as the spoon meets the glass (%d ms)" % scrape_ms)
	check(world.hand_feed.spoon_state() == HandFeedView.Spoon.REST, "the spoon is home in 0.6 s")
	_frames(HandFeedView.STIR_BACK_S + HandFeedView.STIR_VIEW_S + 0.1)
	check(not world.hand_feed.stir_view(), "back to the counter view")
	check_close(world.rig.pitch, world.hand_feed.counter.pitch, 0.0, 0.5, "its pitch")


func test_the_spoon_held_with_the_lid_on_hovers_and_stirs_nothing() -> void:
	_new_world()
	_begin()
	var at: Vector2 = _center(&"spoon")
	_press(at)
	_frames(1.2)
	check(world.hand_feed.spoon_state() == HandFeedView.Spoon.HOVER, "it hovers over the lid")
	for i: int in 33:
		var a: float = TAU * float(i) / 32.0
		_drag(at + Vector2(cos(a), sin(a)) * 40.0)
		_frame()
	check_eq(_sum(JarDraft.OP_STIR), 0.0, "no stir through the lid")
	check(_count(feedback, &"lid_bump") >= 1, "it bumps the lid")
	_release(at)
	_frames(1.0)
	check(world.hand_feed.spoon_state() == HandFeedView.Spoon.REST, "home")


# ------------------------------------------------------------------ the lid (D-120)

func test_a_carried_lid_hovers_while_anything_is_loose_and_seats_after_the_close_stir() -> void:
	_new_world()
	_begin()
	_open_lid()
	draft.pour_flour(20.0)
	_changed()
	_frames(1.5)
	_clear()
	var path: PackedVector2Array = world._carry_path()
	var at: Vector2 = path[0]
	check_eq(world.feed_target(at), FeedTouch.LID, "the lid on its feed spot is a target")
	var end: Vector2 = _drag_by(at, path[1] - path[0], 0.5)
	_release(end)
	_frames(1.0)
	check(world.lid.hovering(), "it hovers over the mouth")
	check_close(world.lid.hover_k, 1.0, 0.0, 1e-6, "at its full 20 mm")
	check_eq(close_held, 1, "feed_close_held once")
	check(world.hand_feed.lid_hover and not world.hand_feed.lid_off, "nothing pours, the spoon may go in")
	check(world.feed_target(world.lid_hit_rect().get_center()) != FeedTouch.LID, "a touch on the hovering lid is ignored")
	# T3's close stir.
	draft.stir_to(1.0)
	_changed()
	_frames(JarLid.HOVER_EASE_S + JarLid.AUTO_SCREW_WAIT_S + JarLid.AUTO_SCREW_S + 0.5)
	check(world.lid.is_on(), "seated and screwed on once nothing is loose")
	check_eq(_count(feedback, &"lid_snug"), 1, "one pulse at the snug, lid_snug's own (QA-P6-37)")
	check(not feedback.has(&"success"), "no success on top")
	check_eq(close_held, 1, "still one feed_close_held")


func test_with_nothing_loose_the_lid_seats_without_a_hover() -> void:
	_new_world()
	_begin()
	_open_lid()
	_clear()
	var path: PackedVector2Array = world._carry_path()
	var end: Vector2 = _drag_by(path[0], path[1] - path[0], 0.5)
	_release(end)
	_frames(0.2)
	check(not world.lid.hovering(), "no hover")
	check_eq(close_held, 0, "no feed_close_held")
	_frames(JarLid.AUTO_SCREW_WAIT_S + JarLid.AUTO_SCREW_S + 0.5)
	check(world.lid.is_on(), "it screws on")


# ------------------------------------------------------------------ endings and the background

func test_canceled_crossfades_and_closes_the_lid_on_its_own() -> void:
	_new_world()
	_begin()
	_open_lid()
	lid_changes.clear()
	_bus().emit_signal(&"hand_feed_ended", JarDraft.ENDING_CANCELED)
	check(not world.hand_feed.showing(), "the props are gone at once")
	check(world.cut_left > 0.0, "under a crossfade")
	_frames(3.0)
	check(world.lid.is_on(), "the lid closed on its own")
	check(lid_changes.size() > 0 and lid_changes[-1][1] == JarLid.CAUSE_AUTO, "cause auto: %s" % [lid_changes])
	check_close(world.jar.position.y, 0.0, 0.0, 1e-6, "the jar is off the scale")


func test_expired_snaps_the_lid_on() -> void:
	_new_world()
	_begin()
	_open_lid()
	lid_changes.clear()
	_bus().emit_signal(&"hand_feed_ended", JarDraft.ENDING_EXPIRED)
	check(world.lid.is_on(), "the lid is on at once")
	check(lid_changes.size() > 0 and lid_changes[-1][1] == JarLid.CAUSE_SNAP, "cause snap: %s" % [lid_changes])


func test_the_background_keeps_the_lid_and_props_and_the_resume_rule_decides() -> void:
	_new_world()
	_begin()
	_open_lid()
	var at: Vector2 = _center(&"jug")
	_press(at)
	_frames(1.5)
	check(world.audio.loop_live("feed_water"), "pouring water")
	world.snap_for_background()
	check(not world.audio.loop_live("feed_water"), "the background stops the pour")
	check(world.lid.is_off(), "the lid stays off through a background (architecture §16.5)")
	check(world.hand_feed_active(), "the feed stays")
	check_close(world.jar.position.y, HandFeedView.SCALE_H_M, 0.0, 1e-5, "the jar stays on the scale")
	var keeps: bool = JarDraft.survives_resume(null)
	world._on_resumed(null)
	check_eq(world.hand_feed_active(), keeps, "the resume rule decides (survives_resume: %s)" % keeps)


func test_away_from_the_counter_the_feed_is_staged_there() -> void:
	_new_world()
	world.set_place(&"window_sill", false)
	_begin()
	check_eq(world.staged_place(), &"counter", "staged on the counter")
	check_eq(world.place, &"window_sill", "the real place stays")
	_bus().emit_signal(&"hand_feed_ended", JarDraft.ENDING_APPLIED)
	_frames(HandFeedView.exit_s() + 0.1)
	check_eq(world.staged_place(), &"", "unstaged at the end")
	check_eq(world.place, &"window_sill", "still the sill")


func test_a_refused_draft_starts_nothing() -> void:
	_new_world()
	draft = FakeJarDraft.new()
	draft.reason_key = &"FEED_REFUSED_TEST"
	_changed()
	_frames(0.2)
	check(not world.hand_feed_active(), "no counter for a refused draft")


# ------------------------------------------------------------------ smoothness (architecture §17.7)

var _held: Array[bool] = []
var _started: int = 0


func _on_cap(source: StringName, held: bool) -> void:
	if source == WorldView.FRAME_CAP_SOURCE:
		_held.append(held)


func _count_started() -> void:
	_started += 1


func test_the_whole_feed_holds_the_active_frame_cap() -> void:
	_new_world()
	var bus: Node = _bus()
	var has_cap: bool = bus.has_signal(WorldView.FRAME_CAP_HELD)
	_held.clear()
	_started = 0
	if has_cap:
		bus.connect(WorldView.FRAME_CAP_HELD, _on_cap)
	else:
		bus.connect(&"interaction_started", _count_started)
	_begin()
	_frames(GameSession.IDLE_AFTER_S + 1.0)
	check(not world.hand_feed.is_animating(), "nothing of the feed's own moves between touches")
	check(world.is_busy(), "but World stays busy while the feed shows")
	if has_cap:
		check_eq(_held, [true] as Array[bool], "frame_cap_held(view, true) once, never let go mid-feed")
	else:
		check(_started >= int((GameSession.IDLE_AFTER_S + 1.0) / WorldView.BUSY_PING_S) - 1,
				"interaction_started re-sent through the pause (%d)" % _started)
	_bus().emit_signal(&"hand_feed_ended", JarDraft.ENDING_APPLIED)
	_frames(HandFeedView.exit_s() + 0.1)
	var t: float = 0.0
	while world.is_busy() and t < 10.0:
		_frame()
		t += DT
	_frame()
	check(not world.is_busy(), "idle once the look settles after the feed (%.1f s)" % t)
	if has_cap:
		check_eq(_held, [true, false] as Array[bool], "and let go once")
		bus.disconnect(WorldView.FRAME_CAP_HELD, _on_cap)
	else:
		bus.disconnect(&"interaction_started", _count_started)


## The largest move of any tracked point (FeedFrameTrace's) between two frames over `seconds`, in mm, with
## `each_frame` run before each frame. Returns [mm, point name].
func _max_step(seconds: float, each_frame: Callable) -> Array:
	var hf: HandFeedView = world.hand_feed
	var last: Dictionary[StringName, Vector3] = FeedFrameTrace.prop_positions(hf)
	var worst: float = 0.0
	var who: StringName = &""
	for i: int in int(round(seconds / DT)):
		each_frame.call()
		_frame()
		var now: Dictionary[StringName, Vector3] = FeedFrameTrace.prop_positions(hf)
		for n: StringName in now:
			if last.has(n):
				var mm: float = now[n].distance_to(last[n]) * 1000.0
				if mm > worst:
					worst = mm
					who = n
		last = now
	return [worst, who]


func test_every_tracked_point_keeps_the_1_5_m_s_bound_through_a_hand_feed() -> void:
	_new_world()
	_begin()
	var entry: Array = _max_step(0.0, func() -> void: pass)
	_open_lid()
	# By hand: each bag, the jug, a stir, all through real touches.
	var worst: float = 0.0
	var who: StringName = &""
	for id: StringName in [&"bag_white_bread", &"bag_whole_wheat", &"bag_rye", &"bag_spelt", &"jug"]:
		var at: Vector2 = _center(id)
		_press(at)
		var step: Array = _max_step(1.6, func() -> void: pass)
		_release(at)
		var back: Array = _max_step(1.2, func() -> void: pass)
		for s: Array in [step, back]:
			if float(s[0]) > worst:
				worst = float(s[0])
				who = s[1]
	var sp: Vector2 = _center(&"spoon")
	_press(sp)
	var stir: Array = _max_step(1.0, func() -> void: pass)
	_release(sp)
	var out: Array = _max_step(1.0, func() -> void: pass)
	for s: Array in [entry, stir, out]:
		if float(s[0]) > worst:
			worst = float(s[0])
			who = s[1]
	print("    hand feed: largest step %.1f mm (%s), Mac estimate" % [worst, who])
	check(worst <= HandFeedView.PROP_STEP_MAX_MM,
			"no tracked point moves more than %.0f mm a frame at 60 fps (%.1f mm, %s)"
			% [HandFeedView.PROP_STEP_MAX_MM, worst, who])


func test_the_controls_lead_brings_each_prop_within_the_bound() -> void:
	_new_world()
	_begin()
	_open_lid()
	# "Do it for me" (agreed with T3): the lead at each step's start, then grams at 30 g/s from the controls.
	var worst: float = 0.0
	var who: StringName = &""
	var plan: Array[Array] = [[JarDraft.OP_POUR_OUT, &"", 40.0], [JarDraft.OP_POUR_FLOUR, &"rye", 30.0],
			[JarDraft.OP_POUR_FLOUR, &"white_bread", 20.0], [JarDraft.OP_POUR_WATER, &"", 50.0]]
	for p: Array in plan:
		var p_op: StringName = p[0]
		var flour: StringName = p[1]
		var lead: float = world.prop_lead_s(p_op, flour)
		check(lead >= 0.0 and lead < 1.5, "%s %s leads %.2f s" % [p_op, flour, lead])
		var left: Array[float] = [float(p[2])]
		var wait: Array[float] = [lead]
		var send: Callable = func() -> void:
			if wait[0] > 0.0:
				wait[0] -= DT
				return
			if left[0] <= 0.0:
				return
			var g: float = minf(30.0 * DT, left[0])
			left[0] -= g
			if flour != &"":
				draft.pick_bag(flour)
			_on_op(p_op, g)
		var s: Array = _max_step(lead + float(p[2]) / 30.0 + 1.2, send)
		if float(s[0]) > worst:
			worst = float(s[0])
			who = s[1]
	var stir_lead: float = world.prop_lead_s(JarDraft.OP_STIR_TO, &"")
	var k: Array[float] = [draft.mixed_k()]
	var w: Array[float] = [stir_lead]
	var stir: Callable = func() -> void:
		if w[0] > 0.0:
			w[0] -= DT
			return
		if k[0] < 1.0:
			k[0] = minf(k[0] + DT / 1.5, 1.0)
			_on_op(JarDraft.OP_STIR_TO, k[0])
	var s2: Array = _max_step(stir_lead + 1.5 + 1.5, stir)
	if float(s2[0]) > worst:
		worst = float(s2[0])
		who = s2[1]
	check_close(draft.mixed_k(), 1.0, 0.0, 1e-6, "all mixed")
	print("    do it for me: largest step %.1f mm (%s), Mac estimate" % [worst, who])
	check(worst <= HandFeedView.PROP_STEP_MAX_MM, "within %.0f mm a frame (%.1f mm, %s)"
			% [HandFeedView.PROP_STEP_MAX_MM, worst, who])


func test_the_scale_reading_stays_inside_the_display() -> void:
	_new_world()
	_begin()
	var hf: HandFeedView = world.hand_feed
	draft.kept_g = 48.0
	draft.pour_flour(50.0)
	draft.pour_water(50.0)
	_changed()
	check_eq(hf.label.text, Keys.format(&"INFO_WEIGHT", {"grams": 148}), "148 g")
	check_close(hf.label.pixel_size, HandFeedView.LABEL_PIXEL_M, 1e-6, 0.0, "3 digits at the full cap height")
	var w3: float = hf.label_width_m(hf.label.pixel_size)
	check(w3 <= HandFeedView.LABEL_MAX_W_M, "\"148 g\" is %.1f mm, within 40" % (w3 * 1000.0))
	draft.kept_g = 1100.0
	_changed()
	check(hf.label.pixel_size < HandFeedView.LABEL_PIXEL_M, "4 digits shrink")
	check(hf.label_width_m(hf.label.pixel_size) <= HandFeedView.LABEL_MAX_W_M + 1e-5, "and fit")


# ------------------------------------------------------------------ QA-P6-53: DeviceProbe's commit frame

## One drawn frame in the device's order: World's _process (where the lid's snug sends T3's commit, so the ending
## arrives here), then DeviceProbe's own _process (it's World's child), then RenderingServer.frame_post_draw.
func _device_frame(probe: DeviceProbe, ending: StringName = &"", dt: float = DT) -> void:
	_frame(dt)
	if ending != &"":
		_bus().emit_signal(&"hand_feed_ended", ending)
	probe._process(dt)
	probe._on_post_draw()


## QA-P6-53: every applied feed's [feed] line has its commit frame, wherever the jar stands (at the counter the
## props go out over EXIT_S; staged elsewhere they cut at once), at 60 and at 120. A canceled feed has none and
## still flushes. The trace is read through the probe's own reference before the flush drops it.
func test_qa_p6_53_device_probe_records_the_commit_frame_before_its_flush() -> void:
	var cap_was: int = Engine.max_fps
	for cap: int in [60, 120]:
		_probe_commit_at(cap)
	Engine.max_fps = cap_was


func _probe_commit_at(cap: int) -> void:
	Engine.max_fps = cap
	var dt: float = 1.0 / float(cap)
	for place: StringName in [&"counter", &"window_sill"]:
		for ending: StringName in [JarDraft.ENDING_APPLIED, JarDraft.ENDING_CANCELED]:
			var tag: String = "%d fps, %s, %s" % [cap, place, ending]
			_new_world()
			if place != &"counter":
				world.set_place(place, false)
			var probe := DeviceProbe.new(world)
			world.add_child(probe)
			probe.set_process(false)
			probe._on_post_draw()  # the frame drawn before the Feed tap's (QA-P6-58)
			_begin(0.0, false)
			_changed()
			for i: int in 30:
				_device_frame(probe, &"", dt)
			var trace: FeedFrameTrace = probe._feed
			if not check(trace != null, "%s: the probe keeps a trace" % tag):
				vp.free()
				vp = null
				world = null
				continue
			_device_frame(probe, ending, dt)
			var flushed_at: int = -1
			for i: int in int((HandFeedView.exit_s() + 0.5) / dt):
				if probe._feed == null:
					flushed_at = i
					break
				_device_frame(probe, &"", dt)
			check(flushed_at >= 0, "%s: the trace flushes" % tag)
			check_eq(trace.look, FeedFrameTrace.look_text(world.jar.visuals), "%s: QA-P6-55, the look at the flush" % tag)
			check(trace.line().ends_with(", %s, %s" % [trace.look, trace.phase7_text()]),
					"%s: the look after the GPU, then Phase 7's fields: %s" % [tag, trace.line()])
			# QA-P6-57: headless takes no frame, so only the staged feed's set swaps show, in and out.
			var staged: bool = place != &"counter"
			check(trace.cut_begin == world.feed_cut_begin and trace.cut_end == world.feed_cut_end,
					"%s: the trace holds this feed's cut records" % tag)
			check_eq(trace.cut_begin.cuts + trace.cut_end.cuts, 0, "%s: no frame headless" % tag)
			check_eq(trace.cut_begin.swaps, 1 if staged else 0, "%s: staged in at the tap" % tag)
			check_eq(trace.cut_end.swaps, 1 if staged else 0, "%s: and back at the end" % tag)
			var cuts_text: String = ", begin cut none, end cut none" if not staged \
				else ", begin cut %s, end cut %s" % [trace.cut_begin.text("begin").trim_prefix("begin cut "),
					trace.cut_end.text("end").trim_prefix("end cut ")]
			check(trace.line().ends_with(cuts_text), "%s: in the line: %s" % [tag, trace.line()])
			check(not staged or trace.line().contains(" ms on none (copy 0.00, read 0.00"),
					"%s: a set swap, no frame: %s" % [tag, trace.line()])
			check(trace.tap_ms > 0.0, "%s: QA-P6-58, the tap's frame (%.2f ms)" % [tag, trace.tap_ms])
			check_eq(trace.staged, place != &"counter", "%s: staged only away from the counter" % tag)
			check(trace.line().contains(", staged %s, " % ("yes" if place != &"counter" else "no")),
					"%s: the line says where it ran" % tag)
			if ending == JarDraft.ENDING_APPLIED:
				check(trace.commit_ms >= 0.0, "%s: the commit frame is recorded (%s)" % [tag, trace.line()])
				check(trace.line().contains("commit ") and not trace.line().contains("commit n/a"),
						"%s: the line has it: %s" % [tag, trace.line()])
			else:
				check(trace.line().contains("commit n/a"), "%s: no commit on a cancel" % tag)
			vp.free()
			vp = null
			world = null


## QA-P6-54: the crossfade cut's frame (staging at the feed's start and end, the lid's reduce-motion jumps) reads
## back from an opaque viewport as RGB8. The texture made from it is RGBA8, so the GPU never gets RGB8 to convert.
func test_qa_p6_54_the_cut_frame_texture_is_rgba8() -> void:
	var img: Image = Image.create_empty(8, 4, false, Image.FORMAT_RGB8)
	img.fill(Color(0.25, 0.5, 0.75))
	var tex: ImageTexture = WorldView.cut_texture(img)
	check_eq(tex.get_format(), Image.FORMAT_RGBA8, "the texture is RGBA8")
	check_eq(Vector2i(tex.get_size()), Vector2i(8, 4), "same size")
	check_close(img.get_pixel(3, 2).b, 0.75, 0.0, 0.01, "the color stays")
	check_close(img.get_pixel(3, 2).a, 1.0, 0.0, 1e-6, "opaque")
	var rgba: Image = Image.create_empty(2, 2, false, Image.FORMAT_RGBA8)
	check_eq(WorldView.cut_texture(rgba).get_format(), Image.FORMAT_RGBA8, "an RGBA8 frame passes as it is")


## QA-P6-55: the [render] main line ends with the jar's shown crumb and liquid (a dry crumb here).
func test_qa_p6_55_the_render_line_ends_with_the_crumb_and_liquid() -> void:
	_new_world()
	var probe := DeviceProbe.new(world)
	world.add_child(probe)
	probe.set_process(false)
	var v: VisualParams = StateLooks.look_for(&"at_peak").copy()
	v.crumb = 0.8
	v.liquid = 0.1
	world.set_visuals(v)
	var line: String = probe.render_line(PackedFloat64Array([16.7, 16.7, 16.7]))
	check(line.begins_with("[render] main "), "the render line: %s" % line)
	check(line.ends_with(", crumb 0.80 liquid 0.10"), "ends with the look: %s" % line)
