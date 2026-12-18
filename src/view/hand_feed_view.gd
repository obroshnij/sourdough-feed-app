class_name HandFeedView
extends Node3D
## The 6C hand feed's 3D side (D-088, D-107; architecture §16, ux §24, art §24.3 and §24.4): the props on the
## counter, the jar on the scale, the scale's reading, each step's gesture on the jar and the props' motion.
##
## Read only. The draft is T3's (HandFeedFlow): a gesture here only sends feed_input(step, amount), which World
## forwards as Bus.hand_feed_input, and T3 answers in the same call with Bus.hand_feed_changed (update()). The
## props move from the grams moving, whatever moved them: the jar, the action button or "Do it for me".
## Haptics for the jar's own gestures go out as feedback(moment) (World forwards them to Bus.feedback); the
## action button's are T3's. Sounds go through JarAudio (audio-direction §10.2).
##
## World owns the jar's transform and the camera: it reads lift_m(), tip_deg() and band_level_m() here, and asks
## framing() for each step's camera.

## A gesture's amount for Bus.hand_feed_input (World forwards it).
signal feed_input(step: StringName, amount: float)
## A haptic moment for Bus.feedback (World forwards it): feed_hold, feed_tick, stir_circle.
signal feedback(moment: StringName)

# --- The 6C times audio-direction §10.5 reads (verify_audio.py finds them here; T3's HandHold has the same).
## At the target the reading stops this long (ux §24.2, the catch).
const HOLD_CATCH_S: float = 0.4
## The Stir button fills its ring over this (ux §24.2).
const STIR_FILL_S: float = 3.0
## One circle of the spoon while the Stir button fills the ring: STIR_FILL_S over 4 circles.
const STIR_CIRCLE_S: float = 0.75
## The scrape-down after the last circle; T3 waits this long before Band.
const SCRAPE_S: float = 1.0

## The scale's top: the jar sits this much higher for the whole feed (ux §24.2, art §24.4).
const SCALE_H_M: float = 0.020
## Props in and the jar onto the scale (ux §24.8), and back.
const ENTRY_S: float = 0.6
const EXIT_S: float = 0.6
## Entering Flour or Water the display keeps the last reading this long, then beeps and zeroes (the tare).
const TARE_S: float = 0.4
## A released band eases to the surface over this (ux §24.2).
const BAND_EASE_S: float = 0.3
## One circle of the spoon adds this much stir (4 circles fill it).
const STIR_PER_CIRCLE: float = 0.25
## One spoonful or scoop per this many grams (audio-direction §10.2: one sound per 15 g, at the landing). Above
## one trip per PropPhase.MIN_TRIP_S the props keep their own pace and skip trips, and the sound plays on the
## landings shown.
const TRIP_G: float = 15.0
## The most the spoon or the scoop moves between two 60 fps frames, in mm: 1.5 m/s, the 6D smoothness bound
## (ux §25's 350 ms cubic in-out arc over 15 cm peaks at 1.3 m/s, 21 mm a frame). 6C's gram-slaved trips moved
## up to 160 mm at the assist's rate (Mac estimate). Tests hold the props to it.
const PROP_STEP_MAX_MM: float = 25.0
## The spoon's tilt as it lands over the bowl, in degrees; it untips as the next trip leaves.
const LAND_TILT_DEG: float = 60.0
## The scrape's first part, as a share of SCRAPE_S: the spoon goes from the stir's pose to the wall.
const SCRAPE_LEAD: float = 0.2
## Grams quiet this long: the pour stops (its loop fades, the jug and the jar tip back).
const QUIET_S: float = 0.1
## A gram change of at most this, after QUIET_TAP_S of quiet, is a 1 g tap (the jug's short pour).
const TAP_EPS_G: float = 1.001
const QUIET_TAP_S: float = 0.25
## Hooch: the jar tips over the bowl, at most this far (ux §24.2), at this speed.
const TIP_MAX_DEG: float = 35.0
const TIP_DEG_S: float = 80.0
## A hold on the jar pours all the hooch in this long (ux §24.2), the same as T3's HOOCH_POUR_S.
const HOOCH_POUR_S: float = 1.5
## A selection tick per this many grams on the scale.
const TICK_G: int = 5
## How fast a prop blends between its rest and its working pose (ux §25's 350 ms arc; 6C's 0.25 s moved the
## jug up to 29 mm between two frames, Mac estimate).
const BLEND_S: float = 0.35
## The scale's digits: about 9 mm cap height (art §24.4).
const LABEL_FONT_SIZE: int = 48
## pixel_size = em / font_size (art §24.4: em 12.86 mm, a 9 mm cap height in Figtree).
const LABEL_EM_M: float = 0.01286
const LABEL_PIXEL_M: float = LABEL_EM_M / 48.0
## The reading stays inside the display's glass (44 mm): "148 g" is 34.6 mm. A longer reading shrinks to fit.
const LABEL_MAX_W_M: float = 0.040
const LABEL_COLOR: Color = Color("F1E7D6")
## The canonical flours' dry colors (art §9), for the flour layer and the canister's surface.
const FLOUR_TINTS: Dictionary[StringName, Color] = {
	&"white_bread": Color("F4EFE6"), &"whole_wheat": Color("D9C6A6"), &"rye": Color("C8B9A5"),
	&"spelt": Color("EDE1C6"),
}
## The starter's base color in the bowl (times the starter's tint), and the hooch's.
const FILL_BASE: Color = Color(0.93, 0.88, 0.78)
const HOOCH_COLOR: Color = Color(0.62, 0.52, 0.36)
const WATER_COLOR: Color = Color(0.80, 0.86, 0.88)
## Figtree (D-029), the same file the UI uses.
const FIGTREE_PATH: String = "res://assets/fonts/figtree/Figtree-Variable.ttf"

const GRAM_STEPS: Array[StringName] = [FeedDraft.STEP_DISCARD, FeedDraft.STEP_FLOUR, FeedDraft.STEP_WATER]
## The steps whose gesture is on the jar (Open and Close are the lid's own gestures).
const JAR_STEPS: Array[StringName] = [
	FeedDraft.STEP_HOOCH, FeedDraft.STEP_DISCARD, FeedDraft.STEP_FLOUR, FeedDraft.STEP_WATER,
	FeedDraft.STEP_STIR, FeedDraft.STEP_BAND,
]
const LID_STEPS: Array[StringName] = [FeedDraft.STEP_OPEN_LID, FeedDraft.STEP_CLOSE_LID]

## prop_rect ids to node names.
const PROP_IDS: Dictionary[StringName, StringName] = {
	&"scale": HandFeedProps.SCALE, &"bowl": HandFeedProps.BOWL, &"flour": HandFeedProps.CANISTER,
	&"scoop": HandFeedProps.SCOOP, &"jug": HandFeedProps.JUG, &"spoon": HandFeedProps.SPOON,
}

var props: Node3D
var label: Label3D
var stream: MeshInstance3D
var material: ShaderMaterial
var hold := HandFeedHold.new()
## Set by World. Null in a test without sound.
var audio: JarAudio
## Set by World: projections and rays for the gestures.
var rig: OrbitCamera
## The jar's starter floor in jar space (JarView.floor_y).
var floor_y: float = JarGeometry.FLOOR_Y_M
## QA seam (qa-6c): the clock the stir gesture and the tap check read. Tests replace it.
var now_ms: Callable = Time.get_ticks_msec
## Tests step it by hand (step_frame) and turn this off.
var auto_process: bool = true

## The draft and its visuals from the last Bus.hand_feed_changed. Null outside a feed.
var draft: FeedDraft = null
var visuals: VisualParams = null
## Between begin() and end().
var active: bool = false
var step: StringName = &""
var ending: StringName = &""

## 0..1: props in and the jar on the scale.
var _in: float = 0.0
var _in_goal: float = 0.0
## Seconds into the feed's own clock (the quiet checks and the round robin read it).
var _clock: float = 0.0
## The last readings, by step: hooch poured, starter taken out, flour, water, stir, band.
var _last: Dictionary[StringName, float] = {}
## When each reading last moved (the clock), and when it moved before that.
var _moved_at: Dictionary[StringName, float] = {}
## Where the band started (the shown band's level before the feed).
var band_start_m: float = -1.0
var _tip: float = 0.0
var _pour_held: bool = false
var _stir_last: float = 0.0
var _stir_turned: float = 0.0
var _band_drag: bool = false
var _band_from: float = -1.0
var _band_t: float = -1.0
var _scrape_t: float = -1.0
## The tare: the reading the display keeps until it zeroes, and how long is left.
var _tare_left: float = 0.0
var _tare_g: int = 0
var _shown_g: int = -1
## Blend weights 0..1 from rest to the working pose, by prop.
var _blend: Dictionary[StringName, float] = {}
## The props' rest transforms (from the GLB or the placeholders).
var _rest: Dictionary[StringName, Transform3D] = {}
var _fill_table: Array = []
var _spoon_dir: Vector3 = Vector3.UP
var _scoop_dir: Vector3 = Vector3.UP
## Each prop's last working pose: it blends back to rest from there.
var _work: Dictionary[StringName, Transform3D] = {}
## The spoon's and the scoop's shown trips: they follow the grams at their own pace, at most one trip per
## PropPhase.MIN_TRIP_S, so a fast hold or an assist never makes them jump (the 6D smoothness check).
var _spoon_phase := PropPhase.new()
## Where the spoon was when the scrape began: it moves from there to the wall first (SCRAPE_LEAD).
var _scrape_from: Transform3D = Transform3D()
## The scrape's stroke has played (once the spoon reaches the wall).
var _scrape_sounded: bool = true
var _scoop_phase := PropPhase.new()


func _ready() -> void:
	name = "HandFeed"
	visible = false
	set_process(false)


## The props, the reading and the stream, built at the first hand feed (none of it exists before).
func _ensure_props() -> void:
	if props != null:
		return
	props = HandFeedProps.load_root()
	add_child(props)
	material = HandFeedProps.make_material()
	for n: StringName in HandFeedProps.MESHES:
		var mi: MeshInstance3D = HandFeedProps.find(props, n) as MeshInstance3D
		if mi != null:
			mi.material_override = material
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if n == HandFeedProps.FILL \
					else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			_rest[n] = mi.transform
	_fill_table = HandFeedProps.extras(HandFeedProps.find(props, HandFeedProps.FILL)).get("fill_scale_table", []) as Array
	_spoon_dir = _dir_extra(HandFeedProps.SPOON, "handle_dir")
	_scoop_dir = _dir_extra(HandFeedProps.SCOOP, "handle_dir")
	_make_label()
	_make_stream()


func _dir_extra(node_name: StringName, key: String) -> Vector3:
	var e: Array = HandFeedProps.extras(HandFeedProps.find(props, node_name)).get(key, []) as Array
	if e.size() < 3:
		return Vector3.UP
	return Vector3(float(e[0]), float(e[1]), float(e[2])).normalized()


func _make_label() -> void:
	label = Label3D.new()
	label.name = "ScaleReading"
	var spot: Node3D = HandFeedProps.find(props, HandFeedProps.SPOT_DISPLAY)
	var at: Vector3 = spot.position if spot != null else HandFeedProps.POS[HandFeedProps.SPOT_DISPLAY]
	label.transform = Transform3D(HandFeedProps.display_basis(), at + Vector3(0.0, 0.0003, 0.0))
	label.font_size = LABEL_FONT_SIZE
	label.pixel_size = LABEL_PIXEL_M
	label.modulate = LABEL_COLOR
	label.outline_size = 0
	label.shaded = false
	label.double_sided = false
	label.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var base: FontFile = load(FIGTREE_PATH) as FontFile
	if base != null:
		var f := FontVariation.new()
		f.base_font = base
		f.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 600}
		f.opentype_features = {TextServerManager.get_primary_interface().name_to_tag("tnum"): 1}
		label.font = f
	props.add_child(label)


## The pour: a thin opaque column from the spout (or the jar's lip) down to where it lands. Shown only while
## something pours.
func _make_stream() -> void:
	stream = MeshInstance3D.new()
	stream.name = "PourStream"
	var c := CylinderMesh.new()
	c.top_radius = 0.0022
	c.bottom_radius = 0.0016
	c.height = 1.0
	c.radial_segments = 8
	c.rings = 1
	c.cap_top = false
	c.cap_bottom = false
	stream.mesh = c
	var m := StandardMaterial3D.new()
	m.albedo_color = WATER_COLOR
	m.roughness = 0.08
	stream.material_override = m
	stream.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stream.visible = false
	add_child(stream)


# ------------------------------------------------------------------ the feed's life (World calls these)

## The first Bus.hand_feed_changed: props in, the jar onto the scale. `band_shown_m` is where the band was.
func begin(p_draft: FeedDraft, p_visuals: VisualParams, band_shown_m: float) -> void:
	_ensure_props()
	active = true
	ending = &""
	visible = true
	set_process(auto_process)
	_clock = 0.0
	_in_goal = 1.0
	band_start_m = band_shown_m
	_last.clear()
	_moved_at.clear()
	_blend.clear()
	_tip = 0.0
	_pour_held = false
	_band_drag = false
	_band_t = -1.0
	_scrape_t = -1.0
	_tare_left = 0.0
	_shown_g = -1
	hold.release()
	draft = p_draft
	visuals = p_visuals
	step = p_draft.step if p_draft != null else &""
	for s: StringName in JAR_STEPS:
		_last[s] = _reading(s)
	_snap_phases()
	_apply_flour_tint()
	_pose_props()
	_update_label(true)


## Every Bus.hand_feed_changed: the new draft and its visuals. The props follow what moved.
func update(p_draft: FeedDraft, p_visuals: VisualParams) -> void:
	if not active or p_draft == null:
		return
	var was_step: StringName = step
	draft = p_draft
	visuals = p_visuals
	step = p_draft.step
	if step != was_step:
		_on_step_changed(was_step)
	for s: StringName in JAR_STEPS:
		var now: float = _reading(s)
		var before: float = _last.get(s, now)
		_last[s] = now
		# The stir's last sliver can be under the threshold (0.99999 to 1.0); its crossing still starts the scrape.
		if absf(now - before) > 1e-5 or (s == FeedDraft.STEP_STIR and now >= 1.0 and before < 1.0):
			_on_moved(s, before, now)
	_update_label(false)


## Bus.hand_feed_ended. `animated` plays the props out and the jar off the scale (EXIT_S); else it's all gone at
## once (a cut covers it).
func end(p_ending: StringName, animated: bool) -> void:
	if not active:
		return
	active = false
	ending = p_ending
	hold.release()
	_pour_held = false
	_band_drag = false
	_band_t = -1.0
	_scrape_t = -1.0
	if audio != null:
		audio.stop_loops()
	if stream != null:
		stream.visible = false
	_in_goal = 0.0
	if not animated:
		_in = 0.0
		_tip = 0.0
		_finish_exit()


## The app went to the background mid-feed: a hold or a pour stops (no tap), the loops fade. The feed stays.
func interrupt() -> void:
	hold.release()
	_pour_held = false
	_band_drag = false
	if audio != null:
		audio.stop_loops()


## True from begin() until the props are out and the jar is off the scale.
func showing() -> bool:
	return active or _in > 0.0


## Props or the jar still moving on their own (World's is_busy).
func is_animating() -> bool:
	return showing() and (_in != _in_goal or _tip > 0.0 or _band_t >= 0.0 or _scrape_t >= 0.0
			or not _spoon_phase.settled() or not _scoop_phase.settled() or _blends_moving())


## A prop is between rest and its working pose (BLEND_S).
func _blends_moving() -> bool:
	for n: StringName in _blend:
		var w: float = _blend[n]
		if w > 0.0 and w < 1.0:
			return true
	return false


func lid_step() -> bool:
	return active and step in LID_STEPS


## The jar's lift onto the scale (World adds it to the jar's height).
func lift_m() -> float:
	return SCALE_H_M * _smooth(_in)


## The hooch tip in degrees about +Z through Spot_Tip_Pivot (World composes it).
func tip_deg() -> float:
	return _tip


func tip_pivot() -> Vector3:
	var spot: Node3D = HandFeedProps.find(props, HandFeedProps.SPOT_TIP_PIVOT)
	var p: Vector3 = spot.position if spot != null else HandFeedProps.POS[HandFeedProps.SPOT_TIP_PIVOT]
	# The pivot is on the scale: it rises with the jar.
	return p + Vector3(0.0, lift_m() - SCALE_H_M, 0.0)


## Where the band shows in jar space above the floor during a feed (World passes it to JarView), -1 for the
## visuals' own level. Before Band it stays where it was; from Band on it is where the player slid it.
func band_level_m() -> float:
	if draft == null:
		return band_start_m
	if draft.band_k >= 0.0:
		return draft.band_k * VisualMapper.LEVEL_M_MAX
	return band_start_m


## The band's level k where the starter's surface is (the band assist's goal, T3's too).
func surface_k() -> float:
	if visuals == null:
		return 0.0
	return clampf(visuals.level_m / VisualMapper.LEVEL_M_MAX, 0.0, 1.0)


## The whole grams the scale's display shows now (the tare keeps the last reading TARE_S).
func display_g() -> int:
	return _shown_g


# ------------------------------------------------------------------ the camera

## A step's framing (ux §24.2, art §24.4; tuned on the Mac at 390 x 844). Targets sit SCALE_H_M higher, on the
## scale.
func framing(for_step: StringName, cam: OrbitCamera) -> OrbitCamera.Pose:
	var up := Vector3(0.0, SCALE_H_M, 0.0)
	match for_step:
		FeedDraft.STEP_HOOCH:
			return OrbitCamera.Pose.new(-28.0, 12.0, 0.88, Vector3(-0.062, 0.10, 0.0) + up)
		FeedDraft.STEP_DISCARD:
			return OrbitCamera.Pose.new(-22.0, 24.0, 0.92, Vector3(-0.053, 0.095, 0.01) + up)
		FeedDraft.STEP_FLOUR:
			# Low enough that the scale's display stays above the step panel on the SE and the Pro Max.
			return OrbitCamera.Pose.new(-20.0, 26.0, 0.9, Vector3(-0.035, 0.098, -0.03) + up)
		FeedDraft.STEP_WATER:
			return OrbitCamera.Pose.new(-4.0, 25.0, 0.92, Vector3(0.035, 0.10, 0.02) + up)
		FeedDraft.STEP_STIR:
			return OrbitCamera.Pose.new(-12.0, 45.0, 1.2, Vector3(0.0, 0.125, 0.0) + up)
		FeedDraft.STEP_BAND:
			# From the side, low: the band against the starter's top, the whole column in view (the band moves
			# from the floor to LEVEL_M_MAX).
			return OrbitCamera.Pose.new(OrbitCamera.HOME_YAW, 8.0, 1.3, Vector3(0.0, 0.055, 0.0) + up)
	return OrbitCamera.Pose.new(OrbitCamera.HOME_YAW, OrbitCamera.HOME_PITCH, 1.0, cam.home_target + up)


# ------------------------------------------------------------------ gestures (World routes ROUTE_FEED here)

## True when a press at `pos` (viewport units) is this step's gesture: on the jar (its rect from World) or on
## the step's prop.
func wants_press(pos: Vector2, jar_rect: Rect2) -> bool:
	if not active or not (step in JAR_STEPS):
		return false
	if jar_rect.has_point(pos):
		return true
	var prop: StringName = _step_prop(step)
	return prop != &"" and prop_rect(prop).has_point(pos)


func on_pressed(pos: Vector2) -> void:
	if not active:
		return
	match step:
		FeedDraft.STEP_HOOCH:
			_pour_held = draft != null and draft.hooch_g > 0.0
		FeedDraft.STEP_DISCARD, FeedDraft.STEP_FLOUR, FeedDraft.STEP_WATER:
			hold.press()
		FeedDraft.STEP_STIR:
			_stir_last = _angle_at(pos)
			_stir_turned = 0.0
		FeedDraft.STEP_BAND:
			_band_drag = true
			_band_t = -1.0
			_drag_band(pos)


func on_dragged(_delta_pt: Vector2, pos: Vector2) -> void:
	if not active:
		return
	match step:
		FeedDraft.STEP_STIR:
			if draft == null or draft.stir >= 1.0:
				return
			var a: float = _angle_at(pos)
			var d: float = absf(wrapf(a - _stir_last, -PI, PI))
			_stir_last = a
			if d <= 0.0:
				return
			var before: float = _stir_turned
			_stir_turned += d / TAU
			_send(FeedDraft.STEP_STIR, d / TAU * STIR_PER_CIRCLE)
			if floorf(_stir_turned) > floorf(before):
				feedback.emit(&"stir_circle")
		FeedDraft.STEP_BAND:
			if _band_drag:
				_drag_band(pos)


func on_released(_pos: Vector2) -> void:
	if not active:
		return
	match step:
		FeedDraft.STEP_HOOCH:
			_pour_held = false
		FeedDraft.STEP_DISCARD, FeedDraft.STEP_FLOUR, FeedDraft.STEP_WATER:
			var was_stopped: bool = hold.stopped
			var g: float = hold.release()
			if g > 0.0 and not was_stopped:
				_send(step, g)
				feedback.emit(&"feed_tick")
		FeedDraft.STEP_BAND:
			if _band_drag:
				_band_drag = false
				_band_from = draft.band_k if draft != null and draft.band_k >= 0.0 else surface_k()
				_band_t = 0.0


## The angle of `pos` around the jar's screen center (the stir gesture counts circles by it).
func _angle_at(pos: Vector2) -> float:
	var c: Vector2 = _jar_screen_center()
	return (pos - c).angle()


func _jar_screen_center() -> Vector2:
	if rig == null or rig.camera == null:
		return Vector2.ZERO
	var jar_top: float = SCALE_H_M + floor_y + (visuals.level_m if visuals != null else 0.03)
	return rig.camera.unproject_position(Vector3(0.0, jar_top, 0.0))


## The band at the pointer: where its ray meets the upright plane through the jar's axis facing the camera.
func _drag_band(pos: Vector2) -> void:
	if rig == null or rig.camera == null:
		return
	var o: Vector3 = rig.ray_origin(pos)
	var d: Vector3 = rig.ray_normal(pos)
	var n: Vector3 = rig.camera.global_transform.basis.z
	n.y = 0.0
	if n.length() < 1e-4:
		return
	n = n.normalized()
	var denom: float = d.dot(n)
	if absf(denom) < 1e-5:
		return
	var t: float = -o.dot(n) / denom
	var y: float = (o + d * t).y - (lift_m() + floor_y)
	_send(FeedDraft.STEP_BAND, clampf(y / VisualMapper.LEVEL_M_MAX, 0.0, 1.0))


func _send(for_step: StringName, amount: float) -> void:
	feed_input.emit(for_step, amount)


# ------------------------------------------------------------------ each frame

func _process(delta: float) -> void:
	step_frame(delta)


## One frame (tests call it with their own delta).
func step_frame(delta: float) -> void:
	if props == null:
		return
	_clock += delta
	if _in != _in_goal:
		var s: float = ENTRY_S if _in_goal > _in else EXIT_S
		_in = move_toward(_in, _in_goal, delta / s)
		if _in <= 0.0 and not active:
			_finish_exit()
			return
	material.set_shader_parameter(&"fade", _smooth(_in))
	if active:
		_step_hold(delta)
		_step_hooch(delta)
		_step_band(delta)
		_step_tare(delta)
		_step_quiet()
	_step_tip(delta)
	_step_scrape(delta)
	_step_phases(delta)
	_pose_props()
	_step_blends(delta)
	label.visible = _in > 0.5


func _step_hold(delta: float) -> void:
	if not hold.pressed() or draft == null or not (step in GRAM_STEPS):
		hold.step(delta, INF)
		return
	var was_holding: bool = hold.holding
	var g: float = hold.step(delta, _to_target())
	if hold.holding and not was_holding:
		feedback.emit(&"feed_hold")
	if g <= 0.0:
		return
	var before: float = _reading(step)
	var shown_before: int = draft.scale_g()
	_send(step, g)
	var after: float = _reading(step)
	if after - before < g * 0.5 or draft.limit_key() != &"":
		hold.stop()
	if floori(float(draft.scale_g()) / TICK_G) != floori(float(shown_before) / TICK_G):
		feedback.emit(&"feed_tick")


## How far the reading still is from the step's target, in the direction it moves (grams).
func _to_target() -> float:
	var t: int = draft.target_g(step)
	if t < 0:
		return INF
	match step:
		FeedDraft.STEP_DISCARD:
			return draft.kept_g - float(t)
		FeedDraft.STEP_FLOUR:
			return float(t) - draft.flour_g
		FeedDraft.STEP_WATER:
			return float(t) - draft.water_g
	return INF


func _step_hooch(delta: float) -> void:
	if not _pour_held or step != FeedDraft.STEP_HOOCH or draft == null:
		return
	var left: float = draft.hooch_g - draft.hooch_poured_g
	if left <= 0.0:
		_pour_held = false
		return
	# The pour waits for the jar to tip a little, then runs at hooch_g over HOOCH_POUR_S.
	if _tip < TIP_MAX_DEG * 0.3:
		return
	_send(FeedDraft.STEP_HOOCH, minf(left, draft.hooch_g / HOOCH_POUR_S * delta))


func _step_band(delta: float) -> void:
	if _band_t < 0.0 or step != FeedDraft.STEP_BAND:
		_band_t = -1.0
		return
	_band_t = minf(_band_t + delta / BAND_EASE_S, 1.0)
	_send(FeedDraft.STEP_BAND, lerpf(_band_from, surface_k(), _smooth(_band_t)))
	if _band_t >= 1.0:
		_band_t = -1.0


func _step_tare(delta: float) -> void:
	if _tare_left <= 0.0:
		return
	_tare_left -= delta
	if _tare_left <= 0.0:
		_tare_left = 0.0
		if audio != null:
			audio.play(JarAudio.SCALE_BEEP)
		_update_label(true)


## The pours stop when their grams go quiet: the loops fade (POUR_FADE_S), the stream hides.
func _step_quiet() -> void:
	var pouring: StringName = &""
	for s: StringName in [FeedDraft.STEP_WATER, FeedDraft.STEP_HOOCH]:
		if _recent(s, QUIET_S):
			pouring = s
	stream.visible = pouring != &"" and _in >= 1.0
	if pouring != &"":
		_place_stream(pouring)
	if audio == null:
		return
	if not _recent(FeedDraft.STEP_WATER, QUIET_S) and audio.loop_live("feed_water"):
		audio.stop_loop("feed_water")
	if not _recent(FeedDraft.STEP_HOOCH, QUIET_S) and audio.loop_live("hooch_pour"):
		audio.stop_loop("hooch_pour")


func _step_tip(delta: float) -> void:
	var want: float = 0.0
	if active and step == FeedDraft.STEP_HOOCH and (_pour_held or _recent(FeedDraft.STEP_HOOCH, QUIET_S * 2.0)):
		want = TIP_MAX_DEG
	_tip = move_toward(_tip, want, TIP_DEG_S * delta)


func _step_scrape(delta: float) -> void:
	if _scrape_t < 0.0:
		return
	_scrape_t += delta / SCRAPE_S
	if not _scrape_sounded and _scrape_t >= SCRAPE_LEAD:
		_scrape_sounded = true
		if audio != null:
			audio.play(JarAudio.SCRAPE)
	if _scrape_t >= 1.0:
		_scrape_t = -1.0


func _step_blends(delta: float) -> void:
	for n: StringName in [HandFeedProps.SPOON, HandFeedProps.SCOOP, HandFeedProps.JUG]:
		var want: float = 1.0 if active and _working(n) else 0.0
		_blend[n] = move_toward(_blend.get(n, 0.0), want, delta / BLEND_S)


## A prop is in its working pose: its step's grams moved lately, or a press is on.
func _working(n: StringName) -> bool:
	match n:
		HandFeedProps.SPOON:
			return (step == FeedDraft.STEP_DISCARD and (hold.pressed() or _recent(step, 0.5)
					or not _spoon_phase.settled())) or step == FeedDraft.STEP_STIR or _scrape_t >= 0.0
		HandFeedProps.SCOOP:
			return step == FeedDraft.STEP_FLOUR and (hold.pressed() or _recent(step, 0.5)
					or not _scoop_phase.settled())
		HandFeedProps.JUG:
			return step == FeedDraft.STEP_WATER and (hold.pressed() or _recent(step, 0.3))
	return false


func _recent(s: StringName, within: float) -> bool:
	return _moved_at.has(s) and _clock - _moved_at[s] <= within


# ------------------------------------------------------------------ what moved

## The step's reading the props follow: hooch poured, starter taken out, flour, water, stir, band.
func _reading(s: StringName) -> float:
	if draft == null:
		return 0.0
	match s:
		FeedDraft.STEP_HOOCH:
			return draft.hooch_poured_g
		FeedDraft.STEP_DISCARD:
			return maxf(draft.available_g() - draft.kept_g, 0.0)
		FeedDraft.STEP_FLOUR:
			return draft.flour_g
		FeedDraft.STEP_WATER:
			return draft.water_g
		FeedDraft.STEP_STIR:
			return draft.stir
		FeedDraft.STEP_BAND:
			return draft.band_k
	return 0.0


func _on_moved(s: StringName, before: float, now: float) -> void:
	var quiet_before: bool = not _recent(s, QUIET_TAP_S)
	_moved_at[s] = _clock
	match s:
		FeedDraft.STEP_WATER:
			if audio != null and now > before:
				if quiet_before and now - before <= TAP_EPS_G:
					audio.tap_loop("feed_water")
				else:
					audio.start_loop("feed_water")
				# The catch and a bound fade the loop at once (audio-direction §10.2).
				if draft.scale_g() == draft.target_g(s) or draft.limit_key() != &"":
					audio.stop_loop("feed_water")
		FeedDraft.STEP_HOOCH:
			if audio != null and now > before:
				audio.start_loop("hooch_pour")
		FeedDraft.STEP_STIR:
			var c0: float = floorf(before / STIR_PER_CIRCLE + 1e-4)
			var c1: float = floorf(now / STIR_PER_CIRCLE + 1e-4)
			if c1 > c0 and audio != null and now < 1.0:
				audio.play_variant("stir_circle")
			if now >= 1.0 and before < 1.0:
				_scrape_t = 0.0
				_scrape_from = _work.get(HandFeedProps.SPOON, _rest.get(HandFeedProps.SPOON, Transform3D()))
				# The stroke sounds when the spoon meets the glass, SCRAPE_LEAD in (_step_scrape).
				_scrape_sounded = false
	if s == FeedDraft.STEP_DISCARD or s == FeedDraft.STEP_HOOCH:
		_update_fill_tint()


func _on_step_changed(was: StringName) -> void:
	_snap_phases()
	hold.release()
	_pour_held = false
	_band_drag = false
	if was == FeedDraft.STEP_BAND:
		_band_t = -1.0
	if audio != null:
		audio.stop_loops()
	if step == FeedDraft.STEP_FLOUR or step == FeedDraft.STEP_WATER:
		# The tare (ux §24.3): the last reading stays TARE_S, then the beep and 0.
		_tare_left = TARE_S
		_tare_g = maxi(_shown_g, 0)
	_apply_flour_tint()


func _update_label(force: bool) -> void:
	if draft == null:
		return
	var g: int = _tare_g if _tare_left > 0.0 else draft.scale_g()
	if g == _shown_g and not force:
		return
	_shown_g = g
	label.text = Keys.format(&"INFO_WEIGHT", {"grams": g})
	label.pixel_size = LABEL_PIXEL_M * minf(1.0, LABEL_MAX_W_M / maxf(label_width_m(LABEL_PIXEL_M), 1e-6))


## The reading's width in m at a pixel size, from the label's font.
func label_width_m(pixel_m: float) -> float:
	var f: Font = label.font if label.font != null else ThemeDB.fallback_font
	return f.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, label.font_size).x * pixel_m


func _apply_flour_tint() -> void:
	if draft == null:
		return
	var c: Color = FLOUR_TINTS.get(draft.flour_id, FLOUR_TINTS[&"white_bread"])
	material.set_shader_parameter(&"flour_tint", c)
	_update_fill_tint()


func _update_fill_tint() -> void:
	if draft == null:
		return
	var tint: Color = visuals.tint if visuals != null else Color.WHITE
	var starter: Color = Color(FILL_BASE.r * tint.r, FILL_BASE.g * tint.g, FILL_BASE.b * tint.b)
	var total: float = bowl_g()
	var k: float = clampf(draft.hooch_poured_g / total, 0.0, 1.0) if total > 0.0 else 0.0
	material.set_shader_parameter(&"fill_tint", starter.lerp(HOOCH_COLOR, k))


## Grams in the discard bowl: the hooch poured off and the starter spooned out.
func bowl_g() -> float:
	if draft == null:
		return 0.0
	return draft.hooch_poured_g + maxf(draft.available_g() - draft.kept_g, 0.0)


# ------------------------------------------------------------------ the props' poses

## The trips' goals in phase: one spoonful or scoop per TRIP_G. The scoop lands at its phase + 0.5 whole (the
## first at 7.5 g), so its goal carries the half.
func _spoon_goal() -> float:
	return _reading(FeedDraft.STEP_DISCARD) / TRIP_G


func _scoop_goal() -> float:
	return _reading(FeedDraft.STEP_FLOUR) / TRIP_G + 0.5


func _snap_phases() -> void:
	_spoon_phase.snap(_spoon_goal())
	_scoop_phase.snap(_scoop_goal())


## The trips follow the grams at their own pace; a landing the player sees plays its sound (audio-direction
## §10.2: one per spoonful or scoop, now on the shown landing rather than the grams').
func _step_phases(delta: float) -> void:
	_spoon_phase.follow(_spoon_goal(), delta)
	_scoop_phase.follow(_scoop_goal(), delta)
	var spoon_lands: int = _spoon_phase.take_landings()
	var scoop_lands: int = _scoop_phase.take_landings()
	if audio == null or not active:
		return
	if spoon_lands > 0 and step == FeedDraft.STEP_DISCARD:
		audio.play_land("feed_spoon")
	if scoop_lands > 0 and step == FeedDraft.STEP_FLOUR:
		audio.play_land("feed_flour")


func _pose_props() -> void:
	var drop: Vector3 = Vector3(0.0, -0.03 * (1.0 - _smooth(_in)), 0.0)
	props.position = drop
	_pose_fill()
	_pose_spoon()
	_pose_scoop()
	_pose_jug()


func _pose_fill() -> void:
	var fill: MeshInstance3D = HandFeedProps.find(props, HandFeedProps.FILL) as MeshInstance3D
	if fill == null:
		return
	var s: float = HandFeedProps.fill_scale(_fill_table, bowl_g())
	fill.visible = s > 0.0
	if s > 0.0:
		fill.transform = Transform3D(Basis.from_scale(Vector3.ONE * s), _rest[HandFeedProps.FILL].origin)


## The mouth's center height on the scale (props space).
func _mouth_y() -> float:
	return SCALE_H_M + JarGeometry.HEIGHT_M


## The starter's surface height on the scale (props space).
func _surface_y() -> float:
	var lvl: float = visuals.level_m if visuals != null else 0.03
	var extra: float = JarGeometry.feed_layers_m(visuals) if visuals != null else 0.0
	return SCALE_H_M + floor_y + lvl + extra


func _pose_spoon() -> void:
	var spoon: Node3D = HandFeedProps.find(props, HandFeedProps.SPOON)
	if spoon == null or not _rest.has(HandFeedProps.SPOON):
		return
	var rest: Transform3D = _rest[HandFeedProps.SPOON]
	var w: float = _smooth(_blend.get(HandFeedProps.SPOON, 0.0))
	if w <= 0.0:
		spoon.transform = rest
		return
	if not _working(HandFeedProps.SPOON):
		spoon.transform = rest.interpolate_with(_work.get(HandFeedProps.SPOON, rest), w)
		return
	var work: Transform3D
	if _scrape_t >= 0.0:
		# From the stir's last pose up to the wall by the mouth first, then once around and down to the surface,
		# so the spoon never jumps when the stir ends (6C's scrape started at the mouth: up to 122 mm in one
		# frame, Mac estimate).
		var k: float = clampf((_scrape_t - SCRAPE_LEAD) / (1.0 - SCRAPE_LEAD), 0.0, 1.0)
		var a: float = TAU * k
		var y: float = lerpf(_mouth_y() - 0.015, _surface_y() + 0.004, k)
		var r: float = JarGeometry.INNER_RADIUS_M - 0.006
		work = _upright_spoon(Vector3(cos(a) * r, y, sin(a) * r), Vector3(cos(a), 0.0, sin(a)), 0.18)
		if _scrape_t < SCRAPE_LEAD:
			work = _scrape_from.interpolate_with(work, _smooth(_scrape_t / SCRAPE_LEAD))
	elif step == FeedDraft.STEP_STIR:
		var stir_v: float = draft.stir if draft != null else 0.0
		var a2: float = TAU * stir_v / STIR_PER_CIRCLE
		var r2: float = 0.017
		var p2 := Vector3(cos(a2) * r2, _surface_y() - 0.006, sin(a2) * r2)
		work = _upright_spoon(p2, Vector3(cos(a2), 0.0, sin(a2)), 0.32)
	else:
		work = _spoon_trip(_spoon_phase.shown)
	_work[HandFeedProps.SPOON] = work
	spoon.transform = rest.interpolate_with(work, w)


## A spoon standing in the jar, its bowl at `p`, the handle leaning out along `out` by `lean` (0 upright).
func _upright_spoon(p: Vector3, out: Vector3, lean: float) -> Transform3D:
	var dir: Vector3 = (Vector3.UP + out * lean).normalized()
	return Transform3D(Basis(Quaternion(_spoon_dir, dir)), p)


## One spoonful per TRIP_G: from the bowl to the mouth, a dip into the starter, back up and over the bowl,
## tipping as it lands (phase's whole number is the landing).
func _spoon_trip(phase: float) -> Transform3D:
	var f: float = phase - floorf(phase)
	var bowl_top := Vector3(-0.150, 0.085, 0.0)
	var mouth := Vector3(0.0, _mouth_y() + 0.03, 0.0)
	var dip := Vector3(0.0, _surface_y() - 0.004, 0.0)
	var p: Vector3
	var tilt: float = 0.0
	if f < 0.3:
		p = _arc(bowl_top, mouth, _smooth(f / 0.3), 0.03)
		# Untips from the landing's tilt as it leaves the bowl, so a landing never snaps the spoon upright.
		tilt = LAND_TILT_DEG * (1.0 - _smooth(f / 0.1))
	elif f < 0.45:
		p = mouth.lerp(dip, _smooth((f - 0.3) / 0.15))
	elif f < 0.6:
		p = dip.lerp(mouth, _smooth((f - 0.45) / 0.15))
	else:
		var k: float = (f - 0.6) / 0.4
		p = _arc(mouth, bowl_top, _smooth(k), 0.03)
		tilt = LAND_TILT_DEG * _smooth(clampf((k - 0.7) / 0.3, 0.0, 1.0))
	var out: Vector3 = Vector3(-1.0, 0.0, 0.0) if p.x < -0.075 else Vector3(1.0, 0.0, 0.4).normalized()
	var t: Transform3D = _upright_spoon(p, out, 0.6)
	if tilt > 0.0:
		t.basis = Basis(Vector3.BACK, deg_to_rad(tilt)) * t.basis
	return t


func _pose_scoop() -> void:
	var scoop: Node3D = HandFeedProps.find(props, HandFeedProps.SCOOP)
	if scoop == null or not _rest.has(HandFeedProps.SCOOP):
		return
	var rest: Transform3D = _rest[HandFeedProps.SCOOP]
	var w: float = _smooth(_blend.get(HandFeedProps.SCOOP, 0.0))
	if w <= 0.0:
		scoop.transform = rest
		return
	if not _working(HandFeedProps.SCOOP):
		scoop.transform = rest.interpolate_with(_work.get(HandFeedProps.SCOOP, rest), w)
		return
	# Landing at phase + 0.5 whole: one scoop per TRIP_G, the first at 7.5 g (_scoop_goal()).
	var f: float = fposmod(_scoop_phase.shown, 1.0)
	var can := Vector3(-0.105, 0.112, -0.140)
	var dig := Vector3(-0.105, 0.100, -0.140)
	var over := Vector3(-0.012, _mouth_y() + 0.028, -0.008)
	var p: Vector3
	var tilt: float = 0.0
	if f < 0.15:
		p = over
		tilt = 95.0 * (1.0 - _smooth(f / 0.15))
	elif f < 0.45:
		p = _arc(over, can, _smooth((f - 0.15) / 0.3), 0.03)
	elif f < 0.55:
		p = can.lerp(dig, sin(PI * (f - 0.45) / 0.1))
	elif f < 0.9:
		p = _arc(can, over, _smooth((f - 0.55) / 0.35), 0.03)
	else:
		p = over
		tilt = 95.0 * _smooth((f - 0.9) / 0.1)
	var b := Basis(Quaternion(_scoop_dir, Vector3(0.45, 0.55, 0.70).normalized()))
	if tilt > 0.0:
		b = Basis(Vector3(0.6, 0.0, -0.8).normalized(), deg_to_rad(tilt)) * b
	_work[HandFeedProps.SCOOP] = Transform3D(b, p)
	scoop.transform = rest.interpolate_with(_work[HandFeedProps.SCOOP], w)


func _pose_jug() -> void:
	var jug: Node3D = HandFeedProps.find(props, HandFeedProps.JUG)
	if jug == null or not _rest.has(HandFeedProps.JUG):
		return
	var rest: Transform3D = _rest[HandFeedProps.JUG]
	var w: float = _smooth(_blend.get(HandFeedProps.JUG, 0.0))
	if w <= 0.0:
		jug.transform = rest
		return
	# Lifted beside the mouth and tipped toward it, so the spout sits just over the rim.
	var axis: Vector3 = Vector3(0.5039, 0.0, -0.8638)
	var b := Basis(axis, deg_to_rad(-62.0))
	var spout_local: Vector3 = _spout_local()
	var spout_goal := Vector3(0.022, _mouth_y() + 0.012, 0.012)
	var work := Transform3D(b, spout_goal - b * spout_local)
	jug.transform = rest.interpolate_with(work, w)


func _spout_local() -> Vector3:
	var spot: Node3D = HandFeedProps.find(props, HandFeedProps.SPOT_SPOUT)
	var spout_w: Vector3 = spot.position if spot != null else HandFeedProps.POS[HandFeedProps.SPOT_SPOUT]
	return spout_w - _rest[HandFeedProps.JUG].origin


func _place_stream(what: StringName) -> void:
	var top: Vector3
	var bottom: Vector3
	var m: StandardMaterial3D = stream.material_override as StandardMaterial3D
	if what == FeedDraft.STEP_WATER:
		var jug: Node3D = HandFeedProps.find(props, HandFeedProps.JUG)
		top = (jug.transform * _spout_local()) if jug != null else Vector3(0.02, _mouth_y(), 0.0)
		bottom = Vector3(top.x * 0.5, _surface_y(), top.z * 0.5)
		m.albedo_color = WATER_COLOR
	else:
		# Off the jar's lip toward the bowl: the lip at -X, tipped about the pivot.
		var pivot: Vector3 = tip_pivot()
		var lip := Vector3(-JarGeometry.INNER_RADIUS_M, lift_m() + JarGeometry.HEIGHT_M, 0.0)
		top = pivot + Basis(Vector3.BACK, deg_to_rad(_tip)) * (lip - pivot)
		var spot: Node3D = HandFeedProps.find(props, HandFeedProps.SPOT_POUR_BOWL)
		bottom = spot.position if spot != null else HandFeedProps.POS[HandFeedProps.SPOT_POUR_BOWL]
		m.albedo_color = HOOCH_COLOR
	var len_m: float = top.distance_to(bottom)
	if len_m < 0.002:
		stream.visible = false
		return
	var y_axis: Vector3 = (top - bottom) / len_m
	var b := Basis(Quaternion(Vector3.UP, y_axis)) * Basis.from_scale(Vector3(1.0, len_m, 1.0))
	stream.transform = Transform3D(b, (top + bottom) * 0.5)


## A point from a to b along a low arc `h` above the straight line.
static func _arc(a: Vector3, b: Vector3, k: float, h: float) -> Vector3:
	return a.lerp(b, k) + Vector3.UP * h * sin(PI * k)


static func _smooth(x: float) -> float:
	var t: float = clampf(x, 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


func _finish_exit() -> void:
	visible = false
	set_process(false)
	draft = null
	visuals = null
	step = &""
	_blend.clear()
	if props != null:
		stream.visible = false
		_pose_props()


func _step_prop(s: StringName) -> StringName:
	match s:
		FeedDraft.STEP_DISCARD:
			return &"bowl"
		FeedDraft.STEP_FLOUR:
			return &"flour"
		FeedDraft.STEP_WATER:
			return &"jug"
	return &""


# ------------------------------------------------------------------ rects (QA seam)

## A prop's projected rect in viewport units, plus 8 pt (WorldView.prop_rect). Rect2() when hidden.
func prop_rect(id: StringName) -> Rect2:
	if not showing() or props == null or rig == null or rig.camera == null:
		return Rect2()
	if not PROP_IDS.has(id):
		return Rect2()
	var mi: MeshInstance3D = HandFeedProps.find(props, PROP_IDS[id]) as MeshInstance3D
	if mi == null or not mi.is_visible_in_tree() or mi.mesh == null:
		return Rect2()
	var box: AABB = mi.mesh.get_aabb()
	var xf: Transform3D = mi.global_transform
	var rect := Rect2()
	for i: int in 8:
		var p: Vector2 = rig.camera.unproject_position(xf * box.get_endpoint(i))
		rect = Rect2(p, Vector2.ZERO) if i == 0 else rect.expand(p)
	return rect.grow(8.0 / maxf(rig.pt_per_unit(), 0.0001))
