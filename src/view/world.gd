class_name WorldView
extends Node3D
## The 3D world (architecture.md §3.2): environment, lights, camera rig and the jar.
## Shows Session's VisualParams and talks to the UI only through Bus (architecture.md §1).
## Lighting per art-direction.md §3: a warm key from 60 degrees left of front, 50 degrees up, a warm rim
## from behind-right, ambient from the kitchen sky. Both are directional lights without shadow
## maps on both renderers (see ViewLook.key_shadow); the counter shader draws the drop shadow.
## 6B (architecture §15, D-089, D-093, D-096, D-099):
## - Holding the jar: JarHold is the state, _apply_jar_transform() is the only writer of the Jar's
##   transform, and the camera has its held mode. Nothing of it is saved.
## - The screw lid: JarLid is the state, its holders (player, view, spoon, smell, feed_moment) take it off
##   and the last one to let go puts it back on. Each holder's own animation waits for it to be off.
## - Each press is routed once, at the press (press_router): orbit, held, lid_twist, lid_carry or none,
##   and judged against this frame's jar rect for a double tap.

const KEY_DIR: Vector3 = Vector3(-0.557, 0.766, 0.321)
## Night (art-direction.md §18.6): the drop shadow points toward the under-cabinet lamp.
const NIGHT_SHADOW_DIR: Vector3 = Vector3(-0.23, 0.77, -0.59)
const RIM_DIR: Vector3 = Vector3(0.7, 0.3, -0.65)
const SKY_SHADER: String = "res://src/view/shaders/kitchen_sky.gdshader"
## D-079: a view into the jar waits until the lid is this far along its trip (JarLid.t, 0 on to 2 at rest)
## before the camera leaves, so the lid is out of the way before the camera passes the rim. Checked frame
## by frame in tests/unit/view/test_lid_sight.gd.
const LID_LEAD_T: float = 1.5
## D-133: the peek's whole trip (0 to 2) takes the holders' automatic trip time, JarLid.UNSCREW_S + CARRY_S.
const PEEK_S: float = JarLid.UNSCREW_S + JarLid.CARRY_S
## The turn to a framed spot (§18.7), by camera preset, in degrees (any whole turn of it, the short way).
## `big_bubble` has no framing view yet, so it has no row.
const SPOT_TURNS: Dictionary[StringName, float] = {&"mold": 0.0}
## The bubbles close-up turns the jar to side mask v2's column of big top-rank voids when big_bubble shows them
## (art §25.9.2: 175, 160 to 190 all work). Nearly a half turn, so 0.9 s, a cut under reduce motion. Skipped on the
## wrap mask, where no turn beats 0.
const BUBBLE_SPOT_DEG: float = 175.0
const BUBBLE_TURN_S: float = 0.9
## A start over's turn back to 0 (ux §26.7: the jar crossfades to the empty jar over 300 ms).
const RESET_TURN_S: float = 0.3
## T1's frame cap hold (Bus.frame_cap_held, wave 2) and the view's source name in it.
const FRAME_CAP_HELD: StringName = &"frame_cap_held"
const FRAME_CAP_SOURCE: StringName = &"view"
## How often interaction_started is re-sent while the view is busy (Session idles IDLE_AFTER_S after the last).
const BUSY_PING_S: float = 0.5
## D-104: Bus.feedback moments for the lift and the landing (Haptics.PATTERNS, T1). Their sounds play from
## JarHold's states (JarAudio.on_hold), so JarAudio.FEEDBACK leaves them out.
const FEEDBACK_LIFT: StringName = &"jar_lift"
const FEEDBACK_SET_DOWN: StringName = &"jar_set_down"
## ux §23.2: a press counts as on the jar inside its projected rect plus this much.
const HIT_PAD_PT: float = 8.0
## 6C: a hand feed that ends without applying (canceled, refused, mold) crossfades back over this (ux §24.8's
## 300 ms; architecture §16.5 says 200 ms, flagged to the director).
const ENDING_FADE_S: float = 0.3
## Points sampled around each rim of a hit rect's cylinder. 32 misses a circle's extent by under 0.5%.
const HIT_RIM_SAMPLES: int = 32

## Off for the dev scrubber, which drives the jar directly.
@export var follow_session: bool = true
## The screen height in pt that jar regions are measured against. 0 reads it from the display. Tests
## mount the UI at a device size inside the 64 x 64 headless window, so they set it.
var screen_h_pt: float = 0.0

## JarAnchor (position, lift, tip). Its child JarTurn holds the yaw (architecture §18.7).
@onready var jar: JarView = $JarAnchor
@onready var rig: OrbitCamera = $CameraRig
@onready var world_env: WorldEnvironment = $WorldEnvironment
@onready var key_light: DirectionalLight3D = $KeyLight
@onready var rim_light: DirectionalLight3D = $RimLight
@onready var night_lamp: OmniLight3D = $NightLamp

var renderer: String = ""
var look: ViewLook
var tier: QualityTier.Tier = QualityTier.Tier.A
## The share card's picture (Bus.jar_picture_requested, architecture §18.2).
var share: ShareCapture = null
var reduce_effects: bool = false
var reduce_motion: bool = false
## Live easing toward Session's VisualParams, and the feed sequence on top of it.
var easer := VisualEaser.new()
var feed := FeedMoment.new()
## A feed that spilled and whose fresh run hasn't started to flow yet (_hold_fresh_spill).
var _spill_fresh: bool = false
var wisps: SmellWisps
var dust: CPUParticles3D
var _band_from: float = -1.0
## Shared night factor (D-043), 0 day to 1 night. Lights, wall and sky follow it.
var night: float = 0.0
var time_lapse: TimeLapsePlayer
var _night_poll: float = 0.0
var _sky_mat: ShaderMaterial
var audio: JarAudio
## Where the jar lives (art-direction.md §19) and the blended preset every light reads.
var place: StringName = &"counter"
var _place_now: Dictionary = PlacePresets.preset(&"counter")
var _place_from: Dictionary = {}
var _place_to: Dictionary = {}
var _move_t: float = -1.0
## The place move's lift (§19.4), composed with the hold by _apply_jar_transform().
var _place_y: float = 0.0
var _wall_a: bool = false
var _wall_b: bool = false
var _pending_focus: StringName = &""
var _pending_release: bool = false
var _pending_region: Rect2 = Rect2()
var _has_pending_region: bool = false
## The empty jar (snapshot.empty_jar) and the onboarding demo (Session.demo_played).
var empty_jar: bool = false
var _demo: bool = false
## OD-27: the view reports its own activity so the idle frame cap never starts mid-animation.
var _busy: bool = false
var _busy_ping: float = 0.0
var _smelling: bool = false
var _sheets_open: int = 0
## The Session this view follows (bind_session), or null for the dev scrubber and captures.
var _session: GameSession = null
## AC-23.3: hidden while an opaque full-screen sheet covers the jar (a zero-height jar region).
var covered: bool = false
## The consistency inspection's spoon (ux-design §10).
var spoon: InspectSpoon
## Seconds left of reduce motion's crossfade cut (OrbitCamera.cut), and its overlay.
var cut_left: float = 0.0
var _cut_s: float = 0.0
var _cut_layer: CanvasLayer
var _cut_rect: TextureRect
## QA-P6-57: the cut's frame copied on the GPU (the Mobile renderer), a RenderingDevice texture shown through
## a Texture2DRD, kept until the fade ends. Invalid and null between cuts.
var _snap_rd: RID = RID()
var _snap_tex: Texture2DRD = null
## Dev seam (feed_pace's --cut=readback, cut_timing): take the cut's frame by a readback even where the GPU copy
## works, to time the two side by side. Never set by the game.
static var cut_by_readback: bool = false
## QA-P6-57: what the last hand feed's cuts cost on the CPU, at the Feed tap (staging the counter) and at the
## ending, for the dev probes' [feed] line. New ones at each feed's start.
var feed_cut_begin := CutCost.new()
var feed_cut_end := CutCost.new()
## Where _on_cut adds its parts while one of those moments runs, else null.
var _cut_cost: CutCost = null

## 6B: the held jar and the screw lid (architecture §15.3, §15.7). World owns the one instance of each.
var hold := JarHold.new()
var lid := JarLid.new()
## The fixed set the jar moves over: the Counter mesh is reparented here at bind (§15.4).
var set_node: Node3D
## T3's jar_hold_allowed (false while the tour, a card, a sheet, smell, inspect or a feed owns the screen).
## Lid gestures follow it too (D-099): while false a press on the lid orbits and a tap tinks like glass.
var hold_allowed: bool = true
## True once session_ready or resumed has come (and from the start without a Session): no lift before.
var _live: bool = false
## Each press's answer to "inside the jar's rect + 8 pt", at its own press: the one before and the last.
var _press_prev_in: bool = false
var _press_last_in: bool = false
## A single tap on the lid waits out the double tap window, then runs its assist (§15.2).
var _lid_tap_pending: bool = false
## Requests that wait for the jar to be back on the counter (§15.6), in order, each with its kind.
var _pending_calls: Array[Callable] = []
var _pending_kinds: Array[StringName] = []
## A view preset waiting for the lid to be clear before the camera leaves.
var _lid_wait: StringName = &""
## The view lets go of the lid once the camera no longer looks through where it was.
var _view_letting_go: bool = false
## D-133 (D-079 amended for the view): the mold close-up's peek. When no pitch down to MOLD_PITCH_MIN sees the
## top past the locked lid (a fill above about 142 mm), the view lifts the lid off along the trip's path with no
## twist and no sound, and the camera looks at the real top. JarLid stays on and locked: no events, no
## Bus.lid_changed, no gestures, no spoon, no wisps. _peek_t is the trip position shown (0 on, 2 at its spot).
var _peek_t: float = 0.0
var _peek_goal: float = 0.0
## The mold close-up waiting for the peek to clear the rim before the camera leaves.
var _peek_wait: StringName = &""
## The spoon waits for the lid to be off; it holds the lid while it runs.
var _spoon_waiting: bool = false
var _spoon_holding: bool = false
## The smell's wisps and the feed's flour dust wait for the lid to be off.
var _wisps_pending: StringName = &""
var _dust_pending: bool = false
## A lid carry: where the finger was when it started.
var _carry_from: Vector2 = Vector2.INF
## What the jar and the lid last showed, so nothing is written while they are still.
var _jar_dirty: bool = true
var _jar_xz_shown: Vector2 = Vector2.INF
var _lid_t_shown: float = -1.0
var _lid_jar_shown: Transform3D = Transform3D()
## The jar's turn and the lid's own yaw last shown: a lid that lies still is rewritten as the jar turns under it.
var _lid_turn_shown: Vector2 = Vector2.ZERO
## The screw lid's yaw (degrees) on top of the jar's turn while it's on, and its own yaw where it lies once
## it's off (§18.7: the lid turns with the jar only while it's on). Each follows the other: the lid set down
## keeps the yaw it had on the jar, and goes back on at the yaw it lies at, so a carry never spins it.
var _lid_yaw_deg: float = 0.0
var _lid_rest_yaw_deg: float = 0.0
var _lid_moved: bool = false
var _lid_state_shown: StringName = JarLid.ON
var _moldy: bool = false
## 6D: the counter's props, gestures and scale (architecture §17; QA seam). Its node is "HandFeed".
var hand_feed: HandFeedView
## The free region's share of the screen height, for the counter view (HandFeedView.counter_pose).
var _region_frac: float = 0.6
## The screen height in pt the region was measured against (the counter view's 160 pt minimum).
var _region_screen_h_pt: float = 0.0
## The lid's rest and hover last shown (they move during the feed: Spot_Lid_Feed, the hover).
var _lid_rest_shown: Transform3D = Transform3D()
var _lid_hover_shown: float = 0.0
## The sim's visuals that arrived during a hand feed: shown when it ends, never during it (architecture §16.3).
var _hf_stored: VisualParams = null
## The visuals shown before the hand feed began (a feed that ends without a state change goes back to them).
var _hf_before: VisualParams = null
## The real place while a hand feed is staged on the counter (view only), else &"".
var _staged_from: StringName = &""
## The tip last given to the starter's shaders (JarView.set_tip), and the turn it was given at.
var _tip_shown: float = 0.0
var _tip_turn_shown: float = 0.0


func _ready() -> void:
	renderer = RenderingServer.get_current_rendering_method()
	look = ViewLook.for_renderer(renderer)
	jar.bind($JarAnchor/JarTurn/Model as Node3D)
	jar.bind_wall($Wall as Node3D)
	var places_root: Node3D = get_node_or_null(^"Places") as Node3D
	if places_root != null:
		jar.bind_places(places_root)
	_make_set()
	lid.set_extras(jar.lid_extras)
	_place_lights()
	apply_look(look)
	set_reduce_effects(false)
	rig.tapped.connect(_on_tapped)
	rig.double_tapped.connect(_on_double_tapped)
	rig.cut.connect(_on_cut)
	rig.jar_turned.connect(_on_jar_turned)
	rig.jar_turn_released.connect(_on_jar_turn_released)
	rig.jar_turn_stopped.connect(stop_turn)
	rig.lid_dragged.connect(_on_lid_dragged)
	rig.lid_released.connect(_on_lid_released)
	rig.held_zoom_changed.connect(_on_held_zoom_changed)
	rig.press_router = _route_press
	rig.point_picker = _pick_point
	_make_vfx()
	spoon = InspectSpoon.new()
	spoon.floor_y = jar.floor_y
	jar.add_child(spoon)
	audio = JarAudio.new()
	audio.name = "Audio"
	add_child(audio)
	# Phase 8 share card (architecture §18.2 step 2): draws its own jar in its own World3D on request.
	share = ShareCapture.new()
	share.name = "ShareCapture"
	share.world = self
	add_child(share)
	jar.pops.popped.connect(audio.play_pop)
	_make_hand_feed()
	var bus: Node = get_node_or_null(^"/root/Bus")
	if bus != null:
		bus.connect(&"sheet_opened", _on_sheet_opened)
		bus.connect(&"sheet_closed", _on_sheet_closed)
		bus.connect(&"camera_focus_requested", _on_focus_requested)
		bus.connect(&"camera_focus_released", _on_focus_released)
		bus.connect(&"jar_region_changed", _on_jar_region_changed)
		bus.connect(&"settings_changed", _read_settings)
		bus.connect(&"feed_moment", _on_feed_moment)
		bus.connect(&"feedback", audio.on_feedback)
		bus.connect(&"event_presented", audio.on_event)
		bus.connect(&"event_presented", _on_event_presented)
		bus.connect(&"starter_tapped", _on_starter_tapped)
		bus.connect(&"smell_moment_started", _on_smell_started)
		bus.connect(&"smell_moment_finished", _on_smell_finished)
		bus.connect(&"time_lapse_skip_requested", skip_time_lapse)
		bus.connect(&"screen_cover", _on_screen_cover)
		bus.connect(&"jar_hold_requested", _on_hold_requested)
		bus.connect(&"jar_hold_nudge", _on_hold_nudge)
		bus.connect(&"jar_hold_allowed", _on_hold_allowed)
		bus.connect(&"lid_requested", _on_lid_requested)
		bus.connect(&"feed_draft_changed", _on_feed_draft_changed)
		bus.connect(&"hand_feed_ended", _on_hand_feed_ended)
	if follow_session:
		bind_session(get_node_or_null(^"/root/Session") as GameSession)
	else:
		_live = true
	_apply_jar_transform()
	# Debug builds only: the device capture lines (test-plan AC-35). Deferred, because the current scene is
	# set after the main scene's children are ready.
	if OS.is_debug_build():
		_add_device_probe.call_deferred()


## Adds DeviceProbe when the game itself runs (DeviceProbe.wanted), never in tests, captures or a release.
func _add_device_probe() -> void:
	# By path: the release pack leaves src/view/dev out, and a script that names a missing class doesn't parse at all.
	const DEVICE_PROBE: String = "res://src/view/dev/device_probe.gd"
	if OS.is_debug_build() and ResourceLoader.exists(DEVICE_PROBE):
		var probe: GDScript = load(DEVICE_PROBE) as GDScript
		if probe.call(&"wanted", get_tree()):
			add_child(probe.new(self) as Node)


## The Counter mesh moves from the jar's GLB to a fixed Set node, keeping where it is, so the counter
## stays put while the jar lifts (§15.4; no GLB change).
func _make_set() -> void:
	set_node = get_node_or_null(^"Set") as Node3D
	if set_node == null:
		set_node = Node3D.new()
		set_node.name = "Set"
		add_child(set_node)
	if jar.counter != null and jar.counter.get_parent() != set_node:
		jar.counter.reparent(set_node, true)


## Follows a Session: the autoload in the game, a test harness's Session in tests. Every read of
## the starter, settings and clock goes through it.
func bind_session(session: GameSession) -> void:
	if session == null or _session == session:
		return
	_session = session
	session.state_changed.connect(_on_state_changed)
	session.session_ready.connect(_on_session_ready)
	session.resumed.connect(_on_resumed)
	if session.has_signal(&"demo_played"):
		session.connect(&"demo_played", play_demo)
	if session.is_booted():
		_on_session_ready(null)


func _place_lights() -> void:
	key_light.transform = Transform3D(Basis.looking_at(-KEY_DIR.normalized(), Vector3.UP), KEY_DIR)
	key_light.directional_shadow_max_distance = 1.5
	rim_light.transform = Transform3D(Basis.looking_at(-RIM_DIR.normalized(), Vector3.UP), RIM_DIR)
	rim_light.shadow_enabled = false


func apply_look(p_look: ViewLook) -> void:
	look = p_look
	_sky_mat = ShaderMaterial.new()
	_sky_mat.shader = load(SKY_SHADER) as Shader
	world_env.environment = look.make_environment(_sky_mat)
	if covered:
		world_env.environment.background_mode = Environment.BG_CLEAR_COLOR
	key_light.light_energy = look.key_energy
	key_light.light_color = look.key_color
	key_light.shadow_blur = look.shadow_blur
	key_light.shadow_enabled = look.key_shadow > 0.5
	key_light.directional_shadow_mode = look.key_shadow_mode as DirectionalLight3D.ShadowMode
	rim_light.light_energy = look.rim_energy
	rim_light.light_color = look.rim_color
	jar.apply_look(look, KEY_DIR.normalized(), RIM_DIR.normalized())
	set_night(night)


## Day to night on one factor (art-direction.md §18.6). The darkness comes from the lights, never
## the exposure: key to 15%, rim to 35%, sky to 30% with the window off, glass reflection to 50%,
## the lamp on, and the drop shadow turned toward the lamp. The jar stays lit.
func set_night(n: float) -> void:
	night = clampf(n, 0.0, 1.0)
	var pl: Dictionary = _place_now
	# §19.5: at night every place shares the signed-off night look (multipliers go to 1).
	key_light.light_energy = look.key_energy * lerpf(float(pl["key"]), 1.0, night) * lerpf(1.0, look.night_key, night)
	key_light.light_color = (pl["key_color"] as Color).lerp(look.night_key_color, night)
	rim_light.light_energy = look.rim_energy * lerpf(float(pl["rim"]), 1.0, night) * lerpf(1.0, 0.35, night)
	rim_light.light_color = (pl["rim_color"] as Color).lerp(look.rim_color, night)
	night_lamp.visible = night > 0.001
	night_lamp.light_energy = look.lamp_energy * night
	night_lamp.light_color = look.lamp_color
	if _sky_mat != null:
		_sky_mat.set_shader_parameter(&"energy", look.sky_energy * lerpf(float(pl["sky"]), 1.0, night) * lerpf(1.0, look.night_sky, night))
		_sky_mat.set_shader_parameter(&"window_energy", 0.6 * lerpf(float(pl["window"]), 1.0, night) * (1.0 - night))
		_sky_mat.set_shader_parameter(&"top_color", (pl["sky_top"] as Color).lerp(PlacePresets.NIGHT_SKY_TOP, night))
		_sky_mat.set_shader_parameter(&"bottom_color", (pl["sky_bottom"] as Color).lerp(PlacePresets.NIGHT_SKY_BOTTOM, night))
	if jar.quality != null:
		jar.quality.set_shared(&"reflection_strength", look.glass_reflection * lerpf(float(pl["glass"]), 1.0, night) * lerpf(1.0, 0.5, night))
	if jar.counter_mat != null:
		jar.counter_mat.set_shader_parameter(&"grade_value", look.dressing_value * lerpf(1.0, look.night_counter, night))
		jar.counter_mat.set_shader_parameter(&"key_dir", KEY_DIR.normalized().lerp(NIGHT_SHADOW_DIR.normalized(), night).normalized())
	jar.set_wall_night(night)
	var wall_mix: float = 0.0
	if _move_t >= 0.0 and _wall_a != _wall_b:
		wall_mix = PlacePresets.set_progress(_move_t, reduce_motion)
	jar.set_place_look(pl, wall_mix, night)
	# Under the warm lamp the tonemapper lifts the cream's saturation in the darker range (N1, §18.6).
	for m: ShaderMaterial in jar.starter_materials():
		if m != null:
			m.set_shader_parameter(&"grade_saturation", look.starter_saturation * lerpf(float(pl["sat"]), 1.0, night) * (1.0 - look.night_desat * night))
	# Night pockets stay cream cavities, not a dark sponge (N7): less cavity contrast at night.
	if jar.starter_mat != null:
		jar.starter_mat.set_shader_parameter(&"pocket_k", look.pocket_k * lerpf(1.0, look.night_pocket, night))
		jar.starter_mat.set_shader_parameter(&"pocket_tilt", look.pocket_tilt * lerpf(1.0, look.night_pocket, night))


func set_reduce_effects(on: bool) -> void:
	reduce_effects = on
	set_tier(QualityTier.choose(renderer, on))


func set_tier(t: QualityTier.Tier) -> void:
	tier = t
	jar.set_tier(t)
	# Tier B's front pass reads the jar's axis: set it again for the material just made.
	_jar_xz_shown = Vector2.INF
	_jar_dirty = true


func set_reduce_motion(on: bool) -> void:
	reduce_motion = on
	if audio != null:
		audio.reduce_motion = on
	rig.reduce_motion = on
	hold.reduce_motion = on
	lid.reduce_motion = on
	jar.set_motion(not on)
	if hand_feed != null:
		hand_feed.reduce_motion = on


## Shows a VisualParams at once (first show, scrubber, captures), with no easing.
func set_visuals(p: VisualParams) -> void:
	_spill_fresh = false
	easer.set_goal(p)
	easer.snap()
	_show(easer.shown)
	_refresh_lock()


## Eases toward a VisualParams (art-direction.md §8). During a feed, the fed fields snap instead.
func follow_visuals(p: VisualParams) -> void:
	easer.set_goal(p)
	if feed.active():
		# The fed fields jump; the band snap waits for T1's settle beat (or the timeout).
		if _band_from < 0.0:
			_band_from = easer.shown.level_m
		# The table heights (surface_m, hooch_m) move with level_m and rise, the feed wipes the smear, and the side
		# bubbles start over with the fresh paste.
		easer.snap_fields([&"level_m", &"rise", &"lumps", &"peak_line", &"streak_amount", &"hooch_depth",
				&"surface_m", &"hooch_m", &"spill_g", &"spill_dry", &"side_density", &"side_size"])


## The smear's timing (art §25.8.1, the coordinator's ruling of 2026-12-23). A spill that happens now, while you
## watch or from the feed that spilled, eases in and flows down. On boot, resume, a place change and the end of a
## time-lapse the smear jumps to the sim's state, so an old spill never plays as new. spill_dry moves with
## spill_g (VisualEaser.SPILL_FIELDS). Boot and the time-lapse's end snap everything (set_visuals).
func _snap_spill() -> void:
	_spill_fresh = false
	easer.snap_fields(VisualEaser.SPILL_FIELDS)
	if time_lapse == null:
		_show(easer.shown)


## A feed that spilled: its fresh run waits at 0 g while the smear hides (the props, the settle beat), then eases
## in from nothing once it shows again.
func _hold_fresh_spill() -> void:
	if not _spill_fresh:
		return
	if (hand_feed != null and hand_feed.active) or feed.active():
		easer.restart_fields({&"spill_g": 0.0, &"spill_dry": float(easer.goal.spill_dry)})
	else:
		_spill_fresh = false


## Moves the jar to a place (art-direction.md §19.4): the set and lights cross-fade while the jar
## lifts 18 mm and sets down. A second move during one retargets it. The jar ends at the origin.
func set_place(id: StringName, animated: bool) -> void:
	id = PlacePresets.resolve(id)
	if id == place and _move_t < 0.0:
		return
	_snap_spill()
	_place_from = _place_now.duplicate()
	_place_to = PlacePresets.preset(id)
	place = id
	_wall_b = float(_place_to["window_set"]) > 0.5
	_set_wall_textures()
	if not animated:
		_finish_move()
		return
	_move_t = 0.0


func is_moving() -> bool:
	return _move_t >= 0.0


func _step_move(dt: float) -> void:
	_move_t += dt
	var lights: Dictionary = PlacePresets.blend(_place_from, _place_to, PlacePresets.light_progress(_move_t, reduce_motion))
	var set_now: Dictionary = PlacePresets.blend(_place_from, _place_to, PlacePresets.set_progress(_move_t, reduce_motion))
	lights["sill"] = set_now["sill"]
	lights["box"] = set_now["box"]
	_place_now = lights
	_place_y = PlacePresets.lift_offset(_move_t, reduce_motion)
	_jar_dirty = true
	set_night(night)
	if _move_t >= PlacePresets.duration(reduce_motion):
		_finish_move()


func _finish_move() -> void:
	_place_now = _place_to.duplicate()
	_wall_a = _wall_b
	_set_wall_textures()
	_place_y = 0.0
	_jar_dirty = true
	_apply_jar_transform()
	_move_t = -1.0
	set_night(night)
	if _has_pending_region:
		_has_pending_region = false
		_on_jar_region_changed(_pending_region)
	if _pending_focus != &"":
		_focus(_pending_focus)
		_pending_focus = &""
	elif _pending_release:
		_release()
	_pending_release = false


func _set_wall_textures() -> void:
	var fa: Color = PlacePresets.preset(&"window_sill" if _wall_a else &"counter")["night_floor"]
	var fb: Color = PlacePresets.preset(&"window_sill" if _wall_b else &"counter")["night_floor"]
	jar.set_wall_textures(PlacePresets.WINDOW_WALL if _wall_a else PlacePresets.KITCHEN_WALL,
			PlacePresets.WINDOW_NIGHT if _wall_a else PlacePresets.KITCHEN_NIGHT, fa,
			PlacePresets.WINDOW_WALL if _wall_b else PlacePresets.KITCHEN_WALL,
			PlacePresets.WINDOW_NIGHT if _wall_b else PlacePresets.KITCHEN_NIGHT, fb)


# ------------------------------------------------------------------ the jar's transform

## The only writer of the jar's transform (§15.4, §18.7): JarAnchor gets the place move's height composed with
## the hold's lift (and the hooch tip), JarTurn the hold's turn. Also moves what follows the jar: Tier B's
## axis, the counter's shadow and ring, the camera's held jar and the lid. Runs only on frames where something
## moved.
func _apply_jar_transform() -> void:
	_jar_dirty = false
	var on_scale: float = hand_feed.lift_m() if hand_feed != null else 0.0
	jar.set_turn(hold.basis())
	var xf := Transform3D(Basis.IDENTITY, Vector3(0.0, _place_y + on_scale, 0.0) + hold.offset())
	var tip: float = hand_feed.tip_deg() if hand_feed != null else 0.0
	if tip != 0.0:
		# The hooch pour tips the jar about the rounded base edge toward the bowl (art §24.4, Spot_Tip_Pivot).
		var pv: Vector3 = hand_feed.tip_pivot()
		xf = Transform3D(Basis(Vector3.BACK, deg_to_rad(tip)), pv) * Transform3D(Basis.IDENTITY, -pv) * xf
	jar.transform = xf
	if tip != _tip_shown or (tip != 0.0 and hold.turn_deg != _tip_turn_shown):
		# The starter's surface and the hooch stay level with the world while the glass tips, at any turn.
		_tip_shown = tip
		_tip_turn_shown = hold.turn_deg
		jar.set_tip(tip, hold.turn_deg)
	var xz := Vector2(jar.position.x, jar.position.z)
	if xz != _jar_xz_shown:
		_jar_xz_shown = xz
		if jar.quality != null:
			jar.quality.set_shared(&"jar_axis", xz)
	if jar.counter_mat != null:
		jar.counter_mat.set_shader_parameter(&"jar_xz", xz)
		jar.counter_mat.set_shader_parameter(&"jar_lift_m", hold.offset().y + on_scale)
	rig.set_held_jar(jar.position, lid.is_off())
	_apply_lid_pose()


## Where the held jar's center ends up for a lift starting now (the camera's held target).
func held_center_goal() -> Vector3:
	return Vector3(0.0, _place_y, 0.0) + hold.toward * JarHold.LIFT_TOWARD_M + Vector3.UP * JarHold.LIFT_UP_M + OrbitCamera.JAR_CENTER


## Horizontal, toward the held camera (its yaw is always the home yaw, §15.5).
static func toward_held_camera() -> Vector3:
	var y: float = deg_to_rad(OrbitCamera.HOME_YAW)
	return Vector3(sin(y), 0.0, cos(y))


func is_held() -> bool:
	return hold.is_held()


func is_lid_off() -> bool:
	return lid.is_off()


## Lift or put back. Returns true when the hold changed. Refusals for a lift are the caller's
## (lift_allowed()); a put back always goes.
func _request_hold(held: bool) -> bool:
	var was: StringName = hold.state
	if held and hold.is_on_counter():
		hold.toward = toward_held_camera()
		_lid_tap_pending = false
	if not hold.request(held, reduce_motion):
		return false
	if held:
		rig.enter_held(held_center_goal(), hold.seconds_left())
	else:
		rig.exit_held(hold.seconds_left())
	if reduce_motion:
		_on_cut(OrbitCamera.CUT_S)
	_apply_jar_transform()
	_hold_changed(was)
	return true


## Back on the counter at once, with no animation: the background (no sound), or a sheet that opened
## anyway while held (with the crossfade cut).
func _snap_down(with_cut: bool) -> void:
	var was: StringName = hold.state
	if not hold.snap_down() and not rig.held_mode:
		return
	rig.exit_held(0.0)
	if with_cut:
		_on_cut(OrbitCamera.CUT_S)
	_apply_jar_transform()
	_hold_changed(was, true)


## Emits Bus.jar_hold_changed for a change from `was`. A jump (reduce motion) passes through the state
## in between, so listeners that key on lifting or setting_down still see it. A snap goes straight to the
## counter with no sound and no haptic.
## D-104: the jar_lift haptic as it leaves the counter and jar_set_down as it lands, the same two moments
## JarAudio plays its sounds on. A move turned around mid-way gives neither. Reduce motion still gives both:
## it changes how the jar moves, not what the player did.
func _hold_changed(was: StringName, snap: bool = false) -> void:
	var now: StringName = hold.state
	if now == was:
		return
	var path: Array[StringName] = [now]
	if not snap and was == JarHold.ON_COUNTER and now == JarHold.HELD:
		path = [JarHold.LIFTING, JarHold.HELD]
	elif not snap and was == JarHold.HELD and now == JarHold.ON_COUNTER:
		path = [JarHold.SETTING_DOWN, JarHold.ON_COUNTER]
	var bus: Node = get_node_or_null(^"/root/Bus")
	var from: StringName = was
	for s: StringName in path:
		if not snap:
			audio.on_hold(s, from)
			if s == JarHold.LIFTING and from == JarHold.ON_COUNTER:
				_feedback_quiet(FEEDBACK_LIFT)
			elif s == JarHold.ON_COUNTER and from == JarHold.SETTING_DOWN:
				_feedback_quiet(FEEDBACK_SET_DOWN)
		from = s
		if bus != null:
			bus.emit_signal(&"jar_hold_changed", s)
	if now == JarHold.HELD:
		_on_held_zoom_changed(rig.can_zoom_in(), rig.can_zoom_out())


func _step_hold(delta: float) -> void:
	if hold.is_on_counter() and not hold.is_moving() and not _jar_dirty:
		return
	var was: StringName = hold.state
	if hold.step(delta):
		_hold_changed(was)
	_apply_jar_transform()


## A lift is refused before session_ready or resumed, during a time-lapse or the demo, with a sheet open,
## during a place move, while covered, while T3 says the screen is owned (§15.6), and while a view, the
## spoon, smell, a feed or a lid trip is running.
func lift_allowed() -> bool:
	return hold_allowed and _live and time_lapse == null and not _demo and _sheets_open == 0 and _move_t < 0.0 \
			and not covered and rig.focus_target == &"" and not _smelling and not feed.active() and not spoon.active() \
			and not _spoon_waiting and _lid_wait == &"" and not lid.is_busy() and not peeking() and _peek_wait == &"" \
			and (lid.on_jar() or lid.at_rest()) and not hand_feed.showing()


# ------------------------------------------------------------------ input: routing, taps, double taps

## The route for a new gesture's first finger (§15.2), and the press's answer for a double tap. pos is
## in viewport units.
func _route_press(pos: Vector2) -> StringName:
	_press_prev_in = _press_last_in
	_carry_from = Vector2.INF
	var route: StringName = _press_route(pos)
	# The resting lid is not part of the jar's hit area (ux §23.2): two taps there are a camera reset.
	_press_last_in = route != OrbitCamera.ROUTE_LID_CARRY and jar_hit_rect().has_point(pos)
	return route


func _press_route(pos: Vector2) -> StringName:
	if not hold.is_on_counter():
		return OrbitCamera.ROUTE_HELD if hold.is_held() else OrbitCamera.ROUTE_NONE
	# 6D (ux §25.4): every press at the counter is the view's; orbit and pinch are off. It picks the target once:
	# the lid, then the prop the ray meets first, the jar, a prop's rect, else the counter.
	var feeding: bool = hand_feed != null and hand_feed.active
	if feeding:
		hand_feed.press_target = feed_target(pos)
		return OrbitCamera.ROUTE_FEED
	if _lid_gestures_ok():
		if lid_hit_rect().has_point(pos):
			return OrbitCamera.ROUTE_LID_TWIST
		# The lid rests behind and right of the jar, so its rect overlaps the glass (QA-P6-23): where the
		# glass is in front the press orbits. The rect's 8 pt pad still counts where the ray meets nothing.
		if lid_rest_hit_rect().has_point(pos):
			var where: StringName = hit_test(rig.ray_origin(pos), rig.ray_normal(pos))
			if where != &"starter" and where != &"glass":
				return OrbitCamera.ROUTE_LID_CARRY
	return OrbitCamera.ROUTE_ORBIT


## The counter's target under a press (FeedTouch's ids, ux §25.4). The lid comes first, never while it hovers
## (D-120); the resting lid only where the glass isn't in front of it (QA-P6-23).
func feed_target(pos: Vector2) -> StringName:
	if _lid_gestures_ok():
		if lid_hit_rect().has_point(pos):
			return FeedTouch.LID
		if lid_rest_hit_rect().has_point(pos):
			var where: StringName = hit_test(rig.ray_origin(pos), rig.ray_normal(pos))
			if where != &"starter" and where != &"glass":
				return FeedTouch.LID
	var origin: Vector3 = rig.ray_origin(pos)
	var dir: Vector3 = rig.ray_normal(pos)
	var inv: Transform3D = jar.global_transform.affine_inverse()
	var t_jar: float = _ray_cylinder(inv * origin, (inv.basis * dir).normalized(), JarGeometry.OUTER_RADIUS_M, 0.0,
			JarGeometry.HEIGHT_M)
	return hand_feed.pick(pos, t_jar, jar_hit_rect())


## A lid gesture (a twist, a carry, a tap's assist) can start: on the counter and still, nothing owns the
## screen (D-099), and the lid isn't held by anything but the player or moving by itself (§15.7). A locked
## lid (mold, empty) still takes the gesture, to rattle.
func _lid_gestures_ok() -> bool:
	# 6D (architecture §17.5): T3 holds jar_hold_allowed false for the whole feed, and the lid's twist and carry
	# stay live at the counter (in any order, D-115).
	var allowed: bool = hold_allowed
	if hand_feed != null and hand_feed.active:
		allowed = true
	lid.blocked = not (allowed and hold.is_on_counter() and not hold.is_moving() and _sheets_open == 0 \
			and time_lapse == null and not covered and _move_t < 0.0 and rig.focus_target == &"")
	return jar.lid_cover() != &"" and lid.can_gesture() and not peeking() and _peek_wait == &""


## A single tap: a poke or a tink on the jar, a lid tap's assist after the double tap window, and while
## held the look point (ux §23.3).
func _on_tapped(screen_pos: Vector2) -> void:
	if rig.route == OrbitCamera.ROUTE_LID_TWIST or rig.route == OrbitCamera.ROUTE_LID_CARRY:
		_lid_tap_pending = true
		return
	# 6D: the view classifies the counter's taps itself (Bus.feed_tapped), no pokes or tinks.
	if hand_feed.active:
		return
	var origin: Vector3 = rig.ray_origin(screen_pos)
	var dir: Vector3 = rig.ray_normal(screen_pos)
	var where: StringName = hit_test(origin, dir)
	if where == &"":
		return
	if hold.is_held():
		rig.set_held_focus(hit_point(origin, dir))
	# The lid tinks like glass (D-099); starter_tapped only knows starter and glass.
	_bus_emit_starter_tapped(&"starter" if where == &"starter" else &"glass")


func _bus_emit_starter_tapped(where: StringName) -> void:
	var bus: Node = get_node_or_null(^"/root/Bus")
	if bus != null:
		bus.emit_signal(&"starter_tapped", where)


## The second tap's release (§15.2): held or lifting puts it back from anywhere; on the counter with both
## presses in the jar's rect it lifts when allowed, else today's camera reset; a set-down re-lifts the
## same way. A lid tap waiting for its assist is canceled.
func _on_double_tapped(_first: Vector2, _second: Vector2) -> void:
	_lid_tap_pending = false
	# HOLD-03: a double tap does nothing during a hand feed (no lift, no camera reset).
	if hand_feed.active:
		return
	var both_in: bool = _press_prev_in and _press_last_in
	match hold.state:
		JarHold.HELD, JarHold.LIFTING:
			_request_hold(false)
		JarHold.SETTING_DOWN:
			if both_in and lift_allowed():
				_request_hold(true)
		_:
			if both_in and lift_allowed():
				_request_hold(true)
			else:
				rig.go_home(true)


func _step_lid_tap() -> void:
	if not _lid_tap_pending or rig.gestures.could_double(rig.now_ms.call() as int):
		return
	_lid_tap_pending = false
	# T3: a lid tap dismisses a card like any tap on the jar.
	_bus_emit_starter_tapped(&"glass")
	if _lid_gestures_ok():
		lid.assist(lid.tap_direction_open())


## The horizontal part of a one-finger drag (OrbitCamera.jar_turned): turns the jar on the counter or held
## (§18.7, ux §26.8). The camera only sends it outside focus presets, feeds and hold moves.
func _on_jar_turned(dx_pt: float) -> void:
	hold.drag_turn(dx_pt)
	_jar_dirty = true


func _on_jar_turn_released(vel_pt_s: float) -> void:
	hold.release_turn(vel_pt_s)
	_jar_dirty = true


## Stops the jar's spin: a press, and every camera move (inspect, "Show me", the mold close-up, smell, an
## event, a feed and an attention sheet; §18.7, mechanics §17.6). A Turn step or a spot turn keeps going.
func stop_turn() -> void:
	hold.stop_turn()


## Turns the jar back to 0, art's composed facing (§18.6: the jar empties on a start over, and after a mold
## discard), the short way over RESET_TURN_S, or at once with reduce motion. The lid on it goes back to its
## own 0 with it. Public, so a later wave can call it directly.
func reset_turn() -> void:
	hold.reset_turn(RESET_TURN_S)
	_lid_yaw_deg = 0.0
	_jar_dirty = true


## A view that frames a spot on the jar turns the jar to it over the camera's own move (§18.7): the mold
## close-up's colonies were placed and reviewed at turn 0 (D-023, rule 5: the mold must be seen).
func _turn_to_spot(preset: StringName) -> void:
	if preset == &"bubbles" and bubble_turn_wanted():
		hold.turn_to(BUBBLE_SPOT_DEG, 0.0 if reduce_motion else BUBBLE_TURN_S)
		_jar_dirty = true
		return
	if not SPOT_TURNS.has(preset):
		return
	hold.turn_to(SPOT_TURNS[preset], 0.0 if reduce_motion else OrbitCamera.FOCUS_S)
	_jar_dirty = true


## The bubbles close-up's turn (art §25.9.2): only with side mask v2 bound and the big bubble on.
func bubble_turn_wanted() -> bool:
	return jar.side_mask_v2 and jar.visuals != null and jar.visuals.big_bubble > 0.0


func _on_event_presented(_event_id: StringName, _tier: StringName) -> void:
	stop_turn()


func _on_held_zoom_changed(can_in: bool, can_out: bool) -> void:
	var bus: Node = get_node_or_null(^"/root/Bus")
	if bus != null:
		bus.emit_signal(&"jar_hold_zoom_changed", can_in, can_out)


# ------------------------------------------------------------------ hit tests

## The jar's projected rect (glass with the lid on, at its current lift and turn) plus 8 pt, in viewport
## units (§15.2).
func jar_hit_rect() -> Rect2:
	var r: float = OrbitCamera.HELD_JAR_R_M
	var box := AABB(Vector3(-r, 0.0, -r), Vector3(2.0 * r, OrbitCamera.HELD_JAR_TOP_M, 2.0 * r))
	return _projected_rect(jar.global_transform, box)


## The lid on the jar (seated or unscrewing, before it lifts clear) plus 8 pt. Empty when there is none.
func lid_hit_rect() -> Rect2:
	var cover: StringName = jar.lid_cover()
	if cover == &"" or lid.t > 1.0 + JarLid.LIFT_U or peeking():
		return Rect2()
	var mi: MeshInstance3D = jar.covers[cover]
	return _projected_rect(mi.global_transform, mi.get_aabb())


## The lid resting on its spot plus 8 pt. Empty unless it is there.
func lid_rest_hit_rect() -> Rect2:
	var cover: StringName = jar.lid_cover()
	if cover == &"" or not lid.at_rest():
		return Rect2()
	var mi: MeshInstance3D = jar.covers[cover]
	return _projected_rect(mi.global_transform, mi.get_aabb())


## The screen rect of the upright cylinder inside `box` (local +Y up), sampled around both rims, plus 8 pt.
## The jar and the lids are round: the box's corners overstated the seated lid about 2x in height and
## pushed the resting lid's rect over the glass (QA-P6-23). ux §23.2 and §23.5 measure the silhouette.
func _projected_rect(xf: Transform3D, box: AABB) -> Rect2:
	var cam: Camera3D = rig.camera
	var c: Vector3 = box.get_center()
	var rx: float = box.size.x * 0.5
	var rz: float = box.size.z * 0.5
	var rect := Rect2()
	for i: int in HIT_RIM_SAMPLES:
		var a: float = TAU * float(i) / float(HIT_RIM_SAMPLES)
		var x: float = c.x + cos(a) * rx
		var z: float = c.z + sin(a) * rz
		var lo: Vector2 = cam.unproject_position(xf * Vector3(x, box.position.y, z))
		var hi: Vector2 = cam.unproject_position(xf * Vector3(x, box.end.y, z))
		rect = Rect2(lo, Vector2.ZERO).expand(hi) if i == 0 else rect.expand(lo).expand(hi)
	return rect.grow(HIT_PAD_PT / maxf(rig.pt_per_unit(), 0.0001))


## &"lid", &"lid_rest", &"starter", &"glass" or &"" for a world-space ray (§15.4). No physics: analytic
## cylinders in jar space, so the same ones work at any lift and turn. The lid on the jar is picked first.
func hit_test(origin: Vector3, dir: Vector3) -> StringName:
	var inv: Transform3D = jar.global_transform.affine_inverse()
	var o: Vector3 = inv * origin
	var d: Vector3 = (inv.basis * dir).normalized()
	if _ray_lid_on_jar(o, d) >= 0.0:
		return &"lid"
	var top: float = jar.floor_y + minf(JarGeometry.surface_top_m(jar.visuals.level_m, jar.visuals.rise, jar.visuals.dome,
			jar.visuals.surface_m) + JarGeometry.feed_layers_m(jar.visuals), JarGeometry.BRIM_H_M)
	var t_starter: float = _ray_cylinder(o, d, JarGeometry.STARTER_RADIUS_M, jar.floor_y, top)
	var t_glass: float = _ray_cylinder(o, d, JarGeometry.OUTER_RADIUS_M, 0.0, JarGeometry.HEIGHT_M)
	var t_rest: float = _ray_lid_rest(origin, dir.normalized())
	if t_rest >= 0.0 and (t_glass < 0.0 or t_rest < t_glass):
		return &"lid_rest"
	if t_glass < 0.0:
		return &""
	return &"starter" if t_starter >= 0.0 else &"glass"


## The world point a ray first meets on the jar (the glass, or the lid on it), or Vector3.INF on a miss.
## The held camera zooms toward it (§15.5).
func hit_point(origin: Vector3, dir: Vector3) -> Vector3:
	var xf: Transform3D = jar.global_transform
	var inv: Transform3D = xf.affine_inverse()
	var o: Vector3 = inv * origin
	var d: Vector3 = (inv.basis * dir).normalized()
	var t: float = _ray_lid_on_jar(o, d)
	var t_glass: float = _ray_cylinder(o, d, JarGeometry.OUTER_RADIUS_M, 0.0, JarGeometry.HEIGHT_M)
	if t_glass >= 0.0 and (t < 0.0 or t_glass < t):
		t = t_glass
	if t < 0.0:
		return Vector3.INF
	return xf * (o + d * t)


## The rig's point_picker: the jar point under a viewport position.
func _pick_point(pos: Vector2) -> Vector3:
	return hit_point(rig.ray_origin(pos), rig.ray_normal(pos))


## The lid on the jar as a cylinder about the jar's axis (it stays coaxial until it lifts clear), in jar
## space. -1 when there is no lid on the jar or the ray misses it.
func _ray_lid_on_jar(o: Vector3, d: Vector3) -> float:
	var cover: StringName = jar.lid_cover()
	if cover == &"" or lid.t > 1.0 + JarLid.LIFT_U:
		return -1.0
	var mi: MeshInstance3D = jar.covers[cover]
	var box: AABB = mi.get_aabb()
	var y: float = (jar.seated_lid(cover) * lid.seat_offset(lid.t)).origin.y
	return _ray_cylinder(o, d, box.size.x * 0.5, y + box.position.y, y + box.end.y)


## The lid off the jar (carried or resting), in its own space. -1 on a miss.
func _ray_lid_rest(origin: Vector3, dir: Vector3) -> float:
	var cover: StringName = jar.lid_cover()
	if cover == &"" or lid.t <= 1.0 + JarLid.LIFT_U:
		return -1.0
	var mi: MeshInstance3D = jar.covers[cover]
	var inv: Transform3D = mi.global_transform.affine_inverse()
	var box: AABB = mi.get_aabb()
	return _ray_cylinder(inv * origin, (inv.basis * dir).normalized(), box.size.x * 0.5, box.position.y, box.end.y)


## Distance to the first hit on a vertical cylinder around the y axis (side or caps), or -1.
static func _ray_cylinder(o: Vector3, d: Vector3, r: float, y0: float, y1: float) -> float:
	var best: float = -1.0
	var a: float = d.x * d.x + d.z * d.z
	if a > 1e-9:
		var b: float = 2.0 * (o.x * d.x + o.z * d.z)
		var c: float = o.x * o.x + o.z * o.z - r * r
		var disc: float = b * b - 4.0 * a * c
		if disc >= 0.0:
			var t: float = (-b - sqrt(disc)) / (2.0 * a)
			var y: float = o.y + d.y * t
			if t > 0.0 and y >= y0 and y <= y1:
				best = t
	if absf(d.y) > 1e-9:
		for cap_y: float in [y0, y1]:
			var t: float = (cap_y - o.y) / d.y
			var p: Vector3 = o + d * t
			if t > 0.0 and p.x * p.x + p.z * p.z <= r * r and (best < 0.0 or t < best):
				best = t
	return best


# ------------------------------------------------------------------ the lid

## The player's hands on the lid (§15.7): a twist on the jar, a carry from its spot. Any drag cancels a
## waiting tap assist.
func _on_lid_dragged(route: StringName, delta_pt: Vector2, pos: Vector2) -> void:
	_lid_tap_pending = false
	if route == OrbitCamera.ROUTE_LID_TWIST:
		if lid.locked:
			lid.rattle()
		else:
			lid.twist(delta_pt.x)
		return
	if _carry_from == Vector2.INF:
		_carry_from = pos - delta_pt
	lid.carry(_carry_progress(pos))


func _on_lid_released(route: StringName, pos: Vector2) -> void:
	if route == OrbitCamera.ROUTE_LID_TWIST:
		lid.release_twist()
		return
	lid.release_carry(_carry_seats(pos))
	_carry_from = Vector2.INF


## The lid's carry path on screen: from its spot (t 2) to the mouth (t 1).
func _carry_path() -> PackedVector2Array:
	var cover: StringName = jar.lid_cover()
	var cam: Camera3D = rig.camera
	var j: Transform3D = jar.transform
	var seat: Transform3D = j * _lid_yaw() * jar.seated_lid(cover) * lid.seat_offset(1.0) if cover != &"" else j
	return PackedVector2Array([cam.unproject_position(lid_rest().origin), cam.unproject_position(seat.origin)])


## Where the lid rests now: Spot_Lid, or during the feed Spot_Lid_Feed (art §24.6.8), moving with the props.
func lid_rest() -> Transform3D:
	if hand_feed == null or not hand_feed.showing():
		return jar.lid_spot
	var k: float = hand_feed.lid_spot_k()
	if k <= 0.0:
		return jar.lid_spot
	var feed_spot: Transform3D = hand_feed.lid_feed_spot()
	feed_spot.basis = jar.lid_spot.basis
	return jar.lid_spot.interpolate_with(feed_spot, k)


## 0 at the spot to 1 over the mouth: the finger's move since the carry began, along the path on screen.
func _carry_progress(pos: Vector2) -> float:
	var path: PackedVector2Array = _carry_path()
	var ab: Vector2 = path[1] - path[0]
	if ab.length_squared() < 1.0:
		return 0.0
	return clampf((pos - _carry_from).dot(ab) / ab.length_squared(), 0.0, 1.0)


## A carry seats when let go within SEAT_PT of the seated lid on screen (ux §23.6, D-101 QA-P6-22).
## Anywhere else it goes back to its spot.
func _carry_seats(pos: Vector2) -> bool:
	if _carry_from == Vector2.INF:
		return false
	var cover: StringName = jar.lid_cover()
	if cover == &"":
		return false
	var mi: MeshInstance3D = jar.covers[cover]
	var now_pt: Vector2 = rig.camera.unproject_position(mi.global_transform.origin)
	return now_pt.distance_to(_carry_path()[1]) * rig.pt_per_unit() <= JarLid.SEAT_PT


## Bus.lid_requested: the "Put lid on" pill or a 6C step (§15.7). Works whatever jar_hold_allowed says
## (D-099). A held jar is put back first.
func _on_lid_requested(open: bool) -> void:
	if not hold.is_on_counter():
		_put_back_then(&"lid", _on_lid_requested.bind(open))
		return
	if time_lapse != null:
		return
	lid.assist(open)


## Shows the lid where JarLid has it: on the jar (it moves with the jar), carried, or on its spot (it stays
## on the counter when the jar lifts). Writes only on a change. Also the counter's lid shadows.
func _apply_lid_pose() -> void:
	var j: Transform3D = jar.transform
	var rattle: float = lid.rattle_deg()
	# D-133: the peek shows its own trip position on a lid JarLid keeps on.
	var trip_t: float = _peek_t if _peek_t > 0.0 else lid.t
	_follow_lid_yaw(trip_t)
	var rest: Transform3D = lid_rest()
	rest.basis = Basis(Vector3.UP, deg_to_rad(_lid_rest_yaw_deg)) * rest.basis
	if is_equal_approx(trip_t, _lid_t_shown) and j.is_equal_approx(_lid_jar_shown) and rattle == 0.0 and not lid.is_rattling() \
			and rest.is_equal_approx(_lid_rest_shown) and lid.hover_k == _lid_hover_shown \
			and Vector2(hold.turn_deg, _lid_yaw_deg) == _lid_turn_shown:
		return
	_lid_moved = not is_equal_approx(trip_t, _lid_t_shown) or lid.hover_k != _lid_hover_shown
	_lid_t_shown = trip_t
	_lid_jar_shown = j
	_lid_turn_shown = Vector2(hold.turn_deg, _lid_yaw_deg)
	_lid_rest_shown = rest
	_lid_hover_shown = lid.hover_k
	var poses: Dictionary[StringName, Transform3D] = {}
	for cover: StringName in JarView.LID_COVERS:
		if not jar.covers.has(cover):
			continue
		var seated: Transform3D = j * _lid_yaw() * jar.seated_lid(cover)
		var w: Transform3D = lid.peek_pose(_peek_t, seated, rest) if _peek_t > 0.0 else lid.world_pose(lid.t, seated, rest)
		if rattle != 0.0:
			w.basis = w.basis * Basis(Vector3.UP, deg_to_rad(rattle))
		poses[cover] = w
	jar.set_lid_poses(poses, j)
	if jar.counter_mat != null:
		jar.counter_mat.set_shader_parameter(&"lid_seated_k", lid.seated_shadow_k(trip_t))
		var h: float = 0.0
		if poses.has(&"loose_lid"):
			h = poses[&"loose_lid"].origin.y - rest.origin.y
		jar.counter_mat.set_shader_parameter(&"lid_rest_k", lid.rest_shadow_k(h, trip_t))
	rig.set_held_jar(jar.position, lid.is_off())


## §18.7: the lid on the jar turns with it, so where it would lie follows the turn; once it's off, it lies
## still, and the yaw it would go back on at follows the jar instead. Wrapped, so the numbers stay small.
func _follow_lid_yaw(trip_t: float) -> void:
	if trip_t <= 1.0 + JarLid.LIFT_U:
		_lid_rest_yaw_deg = wrapf(hold.turn_deg + _lid_yaw_deg, -180.0, 180.0)
	else:
		_lid_yaw_deg = wrapf(_lid_rest_yaw_deg - hold.turn_deg, -180.0, 180.0)


## The lid's own yaw on the jar, about the jar's axis, in the anchor's space (before JarTurn's turn).
func _lid_yaw() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(_lid_yaw_deg)), Vector3.ZERO)


## Each frame: the lid's time, the holders' waits (a view's camera, the spoon, the wisps, the dust), its
## sounds and haptics, Bus.lid_changed, and a reduce-motion cut.
func _step_lid(delta: float) -> void:
	lid.reduce_motion = reduce_motion
	_lid_moved = false
	# 6D (architecture §17.5): with anything loose a carried lid hovers over the mouth for the close stir.
	lid.hover = hand_feed != null and hand_feed.active and hand_feed.draft != null and hand_feed.draft.loose_g() > 0.0
	lid.step(delta)
	_step_peek(delta)
	if hand_feed != null:
		# The mouth is clear once the lid is lifted off the neck (a carry, or at rest on its spot).
		hand_feed.lid_off = lid.t >= 1.0 + JarLid.LIFT_U - 1e-4 and not lid.hovering()
		hand_feed.lid_hover = lid.hovering()
	_apply_lid_pose()
	if _view_letting_go and (not rig.is_animating() or not sight_crosses(lid_zone())):
		_view_letting_go = false
		lid.let_go(&"view")
	if _lid_wait != &"" and (lid.t >= LID_LEAD_T or lid.locked):
		var target: StringName = _lid_wait
		_lid_wait = &""
		_go(target)
	_start_spoon_when_open()
	if _wisps_pending != &"" and lid.is_off():
		wisps.start(_wisps_pending)
		_wisps_pending = &""
	if _dust_pending and lid.is_off():
		_dust_pending = false
		if dust != null and not reduce_effects:
			dust.restart()
	if lid.holders.has(&"feed_moment") and (not feed.active() or feed.settling()):
		lid.let_go(&"feed_moment")
	_drain_lid_events()
	if lid.state != _lid_state_shown:
		_lid_state_shown = lid.state
		var bus: Node = get_node_or_null(^"/root/Bus")
		if bus != null:
			bus.emit_signal(&"lid_changed", lid.state, lid.cause)
	if lid.cut_pending:
		lid.cut_pending = false
		_on_cut(OrbitCamera.CUT_S)


## JarLid's events to sounds (JarAudio) and haptics (Bus.feedback, Session's). Thread ticks and the
## rattle's knocks are light ticks, only for the player's and the assist's trips; lid_free and lid_snug are
## their own moments. The view's own ticks never play ui_tick (JarAudio.quiet_feedback).
func _drain_lid_events() -> void:
	if lid.events.is_empty():
		return
	for i: int in lid.events.size():
		var e: StringName = lid.events[i]
		var why: StringName = lid.event_causes[i]
		if e == &"hover":
			# The carried lid reached the mouth with something loose: T3 runs the close stir (§17.5).
			_bus_emit(&"feed_close_held")
			continue
		audio.on_lid(e, why)
		var hands: bool = why == JarLid.CAUSE_PLAYER or why == JarLid.CAUSE_ASSIST
		var moment: StringName = &""
		if e == &"knock" or (hands and String(e).begins_with("tick_")):
			moment = &"tick"
		elif hands and (e == &"free" or e == &"snug"):
			moment = StringName("lid_" + String(e))
		if moment != &"":
			_feedback_quiet(moment)
	lid.clear_events()


## Bus.feedback for the view's own lid moments: the haptic goes to Session, JarAudio stays quiet (the lid
## plays its own sounds).
func _feedback_quiet(moment: StringName) -> void:
	var bus: Node = get_node_or_null(^"/root/Bus")
	if bus == null:
		return
	audio.quiet_feedback = true
	bus.emit_signal(&"feedback", moment)
	audio.quiet_feedback = false


## Mold and the empty jar lock the lid (D-093): it can't be opened, and a tap or twist rattles it. Mold
## closes a lid that isn't on (cause auto), and T3 shows the mold sheet once it is on.
func _refresh_lock() -> void:
	var moldy: bool = _moldy or jar.visuals.mold > 0.0
	lid.locked = moldy or empty_jar
	if moldy and not lid.is_on() and not lid.is_animating():
		lid.force_close()
	elif moldy and lid.state == JarLid.OPENING:
		lid.force_close()


# ------------------------------------------------------------------ requests that wait for the counter

func _queue(kind: StringName, call: Callable) -> void:
	_pending_calls.append(call)
	_pending_kinds.append(kind)


func _unqueue(kind: StringName) -> bool:
	var found: bool = false
	for i: int in range(_pending_kinds.size() - 1, -1, -1):
		if _pending_kinds[i] == kind:
			_pending_kinds.remove_at(i)
			_pending_calls.remove_at(i)
			found = true
	return found


## Puts the jar back (animated) and runs `call` once it's on the counter (§15.6).
func _put_back_then(kind: StringName, call: Callable) -> void:
	_queue(kind, call)
	_request_hold(false)


## Runs the waiting requests, in order, once the jar is on the counter. One that still can't run queues
## itself again for a later frame.
func _run_pending() -> void:
	if _pending_calls.is_empty() or not hold.is_on_counter():
		return
	var calls: Array[Callable] = _pending_calls.duplicate()
	_pending_calls.clear()
	_pending_kinds.clear()
	for c: Callable in calls:
		c.call()


# ------------------------------------------------------------------ camera presets and the holders

## Focus requests and reframes wait for a lift to end (§19.4, at most 1.3 s), and for a held jar to be
## put back (§15.6).
func _on_focus_requested(target: StringName) -> void:
	stop_turn()
	if not hold.is_on_counter():
		_unqueue(&"focus")
		_put_back_then(&"focus", _on_focus_requested.bind(target))
		return
	if _move_t >= 0.0:
		_pending_focus = target
		_pending_release = false
	else:
		_focus(target)


func _on_focus_released() -> void:
	if _unqueue(&"focus"):
		return
	_stop_spoon()
	if _move_t >= 0.0:
		_pending_focus = &""
		_pending_release = true
	else:
		_release()


## A camera preset, plus the consistency spoon at the jar mouth (&"top", ux-design §10). No spoon in
## an empty jar or at mold: the readout there says to discard, and nothing goes into that jar.
## D-079: a view that can't see the starter past the lid holds it (view); the camera leaves once the lid
## is LID_LEAD_T along its trip. Reduce motion cuts both.
func _focus(target: StringName) -> void:
	_stop_spoon()
	# Rig space is jar space here: a focus waits for a place move and a hold to end, so the jar is at the origin.
	rig.lid_box = jar.lid_rest_box()
	_lid_wait = &""
	_peek_wait = &""
	var preset: StringName = _camera_preset(target)
	if _needs_peek(preset):
		rig.mold_peek = true
		_peek_goal = 2.0
		if reduce_motion:
			_peek_t = 2.0
		if _peek_t < LID_LEAD_T:
			_peek_wait = target
			return
		_go(target)
		return
	_end_peek()
	if _needs_lid(preset):
		_view_letting_go = false
		lid.hold(&"view")
		if lid.t < LID_LEAD_T and not lid.locked:
			_lid_wait = target
			return
	elif lid.holders.has(&"view"):
		_view_letting_go = true
	_go(target)


## The camera move itself, and the spoon for the jar mouth (it holds the lid and starts once it's off).
func _go(target: StringName) -> void:
	# A reduce-motion lid jumped in _focus: show it where it is before the camera's cut.
	_apply_lid_pose()
	var preset: StringName = _camera_preset(target)
	stop_turn()
	_turn_to_spot(preset)
	rig.focus(preset)
	if target == &"top" and not empty_jar and jar.visuals.mold <= 0.0:
		lid.hold(&"spoon")
		_spoon_holding = true
		_spoon_waiting = true
		_start_spoon_when_open()


## The spoon waits for the lid to be off (§15.7), then dips at the real surface.
func _start_spoon_when_open() -> void:
	if not _spoon_waiting or not lid.is_off():
		return
	_spoon_waiting = false
	var v: VisualParams = jar.visuals
	spoon.start(jar.floor_y + JarGeometry.surface_top_m(v.level_m, v.rise, v.dome, v.surface_m), v.tint, reduce_motion)


## Back to the free orbit. The camera goes first; the view lets go of the lid once the camera no longer
## looks through where it was (_step_lid), or at once with reduce motion.
func _release() -> void:
	_stop_spoon()
	_lid_wait = &""
	rig.release_focus()
	_end_peek()
	if lid.holders.has(&"view"):
		if reduce_motion:
			lid.let_go(&"view")
			_apply_lid_pose()
		else:
			_view_letting_go = true


## The spoon leaves and lets go of the lid.
func _stop_spoon() -> void:
	spoon.stop()
	_spoon_waiting = false
	if _spoon_holding:
		_spoon_holding = false
		lid.let_go(&"spoon")


## True when one of a preset's camera poses can't see the starter top's center past the visible
## cover at rest.
func _crosses_lid(preset: StringName) -> bool:
	var box: AABB = jar.lid_rest_box()
	for p: OrbitCamera.Pose in rig.hold_poses(preset):
		if rig.pose_hits(p, box):
			return true
	return false


## The lid comes off for such a preset. Never at mold, where the jar stays closed, nor in an empty jar.
func _needs_lid(preset: StringName) -> bool:
	return not empty_jar and jar.visuals.mold <= 0.0 and _crosses_lid(preset)


## D-133: the mold close-up lifts the locked screw lid only when even its lowest pitch can't see the top past it.
func _needs_peek(preset: StringName) -> bool:
	return preset == &"mold" and not empty_jar and jar.visuals.mold > 0.0 and jar.lid_cover() != &"" \
			and lid.is_on() and rig.mold_blocked()


## The peek goes back on as the camera releases: from wherever it is, the way it came (a cancel mid-lift puts it
## straight back), or at once with reduce motion.
func _end_peek() -> void:
	_peek_wait = &""
	_peek_goal = 0.0
	rig.mold_peek = false
	if reduce_motion and _peek_t > 0.0:
		_peek_t = 0.0
		_apply_lid_pose()


## The peek's step: toward its goal at the trip's pace. It drops when the close-up is no longer the mold one or
## the jar is no longer moldy (a discard), and the camera leaves once it is LID_LEAD_T along.
func _step_peek(delta: float) -> void:
	if _peek_goal > 0.0 and _peek_wait == &"" and (rig.focus_target != &"mold" or empty_jar or jar.visuals.mold <= 0.0):
		_end_peek()
	if _peek_t != _peek_goal:
		_peek_t = move_toward(_peek_t, _peek_goal, delta * 2.0 / PEEK_S)
	if _peek_wait != &"" and _peek_t >= LID_LEAD_T:
		var target: StringName = _peek_wait
		_peek_wait = &""
		_go(target)


## True while the mold close-up's peek is off the jar or moving (D-133).
func peeking() -> bool:
	return _peek_t > 0.0 or _peek_goal > 0.0


## At mold the jar stays closed: a view that would need the lid off becomes the mold close-up, which
## sees the top through the glass.
func _camera_preset(target: StringName) -> StringName:
	if not empty_jar and jar.visuals.mold > 0.0 and target != &"mold" and _crosses_lid(target):
		return &"mold"
	return target


## Everywhere the lid is near the mouth on its trip, in jar space: seated, unscrewed and lifted clear,
## grown 4 mm. The view keeps the lid off while the camera's line to the starter crosses it.
func lid_zone() -> AABB:
	var rest: AABB = jar.lid_rest_box()
	if not rest.has_volume():
		return rest
	var zone: AABB = rest
	for at: float in [1.0, 1.0 + JarLid.LIFT_U]:
		var b: AABB = rest
		b.position.y += lid.seat_offset(at).origin.y
		zone = zone.merge(b)
	return zone.grow(0.004)


## True when the camera's line to the starter top's center crosses `box` right now.
func sight_crosses(box: AABB) -> bool:
	return box.has_volume() and box.intersects_segment(rig.camera.position, Vector3(0.0, rig.starter_top_y, 0.0)) != null


# ------------------------------------------------------------------ the frame

## Reduce motion's crossfade cut (ux-design §16): the last frame stays on top of the 3D (below the UI)
## and fades out over fade_s while the camera is already at its new pose. No frame to grab headless.
## QA-P6-57: the frame is copied on the GPU where a RenderingDevice runs (the Mobile renderer), so the CPU never
## waits for it. A readback is the fallback (Compatibility). Both show the same pixels, opaque, on the same layer.
func _on_cut(fade_s: float) -> void:
	_cut_s = maxf(fade_s, 0.001)
	cut_left = _cut_s
	if DisplayServer.get_name() == "headless" or not is_inside_tree():
		return
	var cost: CutCost = _cut_cost if _cut_cost != null else CutCost.new()
	var tex: Texture2D = null if cut_by_readback else _frame_on_gpu(cost)
	if tex == null:
		tex = _frame_by_readback(cost)
	if tex == null:
		return
	cost.cuts += 1
	if _cut_layer == null:
		_cut_layer = CanvasLayer.new()
		_cut_layer.name = "CutFade"
		_cut_layer.layer = -1
		_cut_rect = TextureRect.new()
		_cut_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		_cut_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_cut_rect.stretch_mode = TextureRect.STRETCH_SCALE
		_cut_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_cut_layer.add_child(_cut_rect)
		add_child(_cut_layer)
	_cut_rect.texture = tex
	_cut_rect.modulate.a = 1.0
	_cut_layer.visible = true


## QA-P6-57: the viewport's last drawn frame copied into a texture of the cut's own, on the GPU. The copy is
## recorded in this frame's commands ahead of this frame's draw, so it holds the frame on screen now, and the CPU
## never waits for the GPU (a readback waits for every frame in flight). The copy's view reads alpha as 1, so it
## shows opaque, as the readback's RGB8 frame does. Null where it can't run (no RenderingDevice, as in
## Compatibility, or rendering off this thread): the caller reads back instead.
func _frame_on_gpu(cost: CutCost) -> Texture2D:
	var t0: int = Time.get_ticks_usec()
	var rd: RenderingDevice = RenderingServer.get_rendering_device()
	if rd == null or not RenderingServer.is_on_render_thread():
		return null
	var src: RID = RenderingServer.texture_get_rd_texture(
		RenderingServer.viewport_get_texture(get_viewport().get_viewport_rid()))
	if not src.is_valid() or not rd.texture_is_valid(src):
		return null
	var f: RDTextureFormat = rd.texture_get_format(src)
	if f.samples != RenderingDevice.TEXTURE_SAMPLES_1 \
			or (f.usage_bits & RenderingDevice.TEXTURE_USAGE_CAN_COPY_FROM_BIT) == 0:
		return null
	if not _snap_rd.is_valid():
		var nf := RDTextureFormat.new()
		nf.texture_type = RenderingDevice.TEXTURE_TYPE_2D
		nf.width = f.width
		nf.height = f.height
		nf.format = f.format
		# Copy-from too, so the dev tool cut_timing can read it back to check its pixels.
		nf.usage_bits = RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT | RenderingDevice.TEXTURE_USAGE_CAN_COPY_TO_BIT \
			| RenderingDevice.TEXTURE_USAGE_CAN_COPY_FROM_BIT
		var view := RDTextureView.new()
		view.swizzle_a = RenderingDevice.TEXTURE_SWIZZLE_ONE
		_snap_rd = rd.texture_create(nf, view)
		if not _snap_rd.is_valid():
			return null
		if _snap_tex == null:
			_snap_tex = Texture2DRD.new()
		_snap_tex.texture_rd_rid = _snap_rd
	else:
		var have: RDTextureFormat = rd.texture_get_format(_snap_rd)
		if have.width != f.width or have.height != f.height or have.format != f.format:
			# The window changed size between two cuts that overlap: start over next time, read back now.
			return null
	if rd.texture_copy(src, _snap_rd, Vector3.ZERO, Vector3.ZERO, Vector3(f.width, f.height, 1), 0, 0, 0, 0) != OK:
		return null
	cost.copy_ms += float(Time.get_ticks_usec() - t0) / 1000.0
	cost.gpu = true
	return _snap_tex


## The cut's frame by a readback (no RenderingDevice): the CPU waits for the GPU, then converts and uploads it.
func _frame_by_readback(cost: CutCost) -> Texture2D:
	var t0: int = Time.get_ticks_usec()
	var img: Image = get_viewport().get_texture().get_image()
	var t1: int = Time.get_ticks_usec()
	cost.read_ms += float(t1 - t0) / 1000.0
	if img == null or img.is_empty():
		return null
	if img.get_format() != Image.FORMAT_RGBA8:
		img.convert(Image.FORMAT_RGBA8)
	var t2: int = Time.get_ticks_usec()
	cost.convert_ms += float(t2 - t1) / 1000.0
	var tex: ImageTexture = cut_texture(img)
	cost.upload_ms += float(Time.get_ticks_usec() - t2) / 1000.0
	cost.gpu = false
	return tex


## The cut's frame as a texture, always RGBA8 (QA-P6-54). An opaque viewport reads back as RGB8, which Metal
## and Vulkan can't sample: Godot converted it on upload with a "not supported by hardware" warning, 2 to 6
## times a feed on the iPhone. Converting here is the same CPU work without the warning.
static func cut_texture(img: Image) -> ImageTexture:
	if img.get_format() != Image.FORMAT_RGBA8:
		img.convert(Image.FORMAT_RGBA8)
	return ImageTexture.create_from_image(img)


func _step_cut(delta: float) -> void:
	if cut_left <= 0.0:
		return
	cut_left = maxf(cut_left - delta, 0.0)
	if _cut_rect != null:
		_cut_rect.modulate.a = cut_left / _cut_s
		if cut_left <= 0.0:
			_cut_layer.visible = false
			_cut_rect.texture = null
			_free_snap()


## Frees the GPU copy once nothing shows it, so a cut holds no memory between cuts (as the readback's texture).
func _free_snap() -> void:
	if not _snap_rd.is_valid():
		return
	if _snap_tex != null:
		_snap_tex.texture_rd_rid = RID()
	var rd: RenderingDevice = RenderingServer.get_rendering_device()
	if rd != null and rd.texture_is_valid(_snap_rd):
		rd.free_rid(_snap_rd)
	_snap_rd = RID()


func _process(delta: float) -> void:
	_report_busy(delta)
	if _move_t >= 0.0:
		_step_move(delta)
	if hand_feed.showing() or hand_feed.tip_deg() != 0.0 or jar.position.y != _place_y + hold.offset().y:
		_jar_dirty = true
	_step_hold(delta)
	jar.set_close_depth(rig.zoom)
	_step_lid_tap()
	if spoon.active():
		spoon.step(delta)
		if not spoon.active() and _spoon_holding and not _spoon_waiting:
			_spoon_holding = false
			lid.let_go(&"spoon")
	_step_lid(delta)
	_run_pending()
	_update_pop_mute()
	_step_cut(delta)
	if time_lapse != null:
		_play_time_lapse(delta)
		return
	_poll_night(delta)
	var was_active: bool = feed.active()
	feed.step(delta)
	_hold_fresh_spill()
	if easer.is_settled() and not feed.active() and not was_active and not hand_feed.visuals_moving():
		return
	_show(easer.step(delta))


## AC-22.8: pop sounds are ambient, so they stop while a sheet is open (or the jar is covered), during
## the feed sequence, the smell moment and the time-lapse, and (sound-designer, 6B) while the jar lifts
## or sets down and while the lid moves or rattles. Set at once by each of those changes, and again every
## frame (the feed sequence ends on its own clock).
func pops_should_mute() -> bool:
	return _sheets_open > 0 or covered or feed.active() or _smelling or time_lapse != null \
			or hold.state == JarHold.LIFTING or hold.state == JarHold.SETTING_DOWN \
			or lid.is_animating() or lid.is_rattling() or _lid_moved or hand_feed.showing()


func _update_pop_mute() -> void:
	audio.pops_muted = pops_should_mute()


func _show(p: VisualParams) -> void:
	var shown: VisualParams = p
	var band_level: float = -1.0
	if hand_feed != null and hand_feed.active:
		# The level, the loose layers and the hooch eased toward the draft's (ux §25.11 rule 7).
		shown = hand_feed.shown_visuals(p)
		band_level = hand_feed.band_level_m()
	elif feed.active():
		if _band_from >= 0.0:
			band_level = lerpf(_band_from, p.level_m, feed.band_t)
	else:
		_band_from = -1.0
	var cover_was: StringName = jar.lid_cover()
	# Art §25.8.1: the smear hides during a feed, which wipes it.
	jar.smear_blocked = (hand_feed != null and hand_feed.active) or feed.active()
	jar.apply_visuals(shown, band_level)
	_set_starter_for_camera(shown)
	if jar.lid_cover() != cover_was:
		_lid_t_shown = -1.0
		_apply_lid_pose()


func _set_starter_for_camera(p: VisualParams) -> void:
	rig.starter_level_m = p.level_m
	rig.starter_mid_y = jar.floor_y + 0.55 * JarGeometry.u_level(p)
	rig.starter_top_y = jar.floor_y + minf(JarGeometry.surface_top_m(p.level_m, p.rise, p.dome, p.surface_m)
			+ JarGeometry.feed_layers_m(p), JarGeometry.BRIM_H_M)


## Reduce effects swaps the glass tier, reduce motion stops camera inertia. Read at session_ready
## (no signal fires at launch) and on every Bus.settings_changed.
func _read_settings() -> void:
	if _session != null and _session.get_settings() != null:
		apply_settings(_session.get_settings())


## The view's settings. None is about sound: Master stays at 0 dB (D-081), and haptics are Session's alone.
func apply_settings(settings: SettingsStore) -> void:
	set_reduce_effects(settings.reduce_effects)
	set_reduce_motion(settings.reduce_motion)


func _on_session_ready(summary: CatchUpResult) -> void:
	_live = true
	_read_settings()
	var session: GameSession = _session
	var snap: StarterSnapshot = session.get_snapshot()
	if snap != null:
		set_place(snap.location, false)
		set_empty(snap.empty_jar)
		_moldy = snap.state == &"moldy"
	var v: VisualParams = session.get_visuals()
	if v != null:
		set_visuals(v)
	set_night(session.get_night_factor())
	start_time_lapse(summary)


func _on_resumed(summary: CatchUpResult) -> void:
	_live = true
	# 6D (architecture §17.5): a background of RESUME_MAX_S or more drops the feed. T3 sends expired too;
	# whichever comes first ends it, the other finds it ended.
	if hand_feed.active and not JarDraft.survives_resume(summary):
		_on_hand_feed_ended(JarDraft.ENDING_EXPIRED)
	# Session sent the caught-up state just before this: whatever spilled while away is already there.
	_snap_spill()
	start_time_lapse(summary)


## Plays the catch-up time-lapse if the sim asks for one (CatchUpResult.play_time_lapse).
## 3D input is off while it plays; Bus.time_lapse_started and time_lapse_finished bracket it.
func start_time_lapse(summary: CatchUpResult) -> bool:
	if not TimeLapsePlayer.can_play(summary):
		return false
	if not hold.is_on_counter():
		_put_back_then(&"time_lapse", start_time_lapse.bind(summary))
		return true
	time_lapse = TimeLapsePlayer.new(summary.keyframes, summary.time_lapse_duration_s(), reduce_motion)
	_update_pop_mute()
	rig.set_input_enabled(false)
	_bus_emit(&"time_lapse_started")
	_play_time_lapse(0.0)
	return true


## Skip (T3's SkipPill or a tap): jump to the end, which restores the live visuals and night and
## emits time_lapse_finished.
func skip_time_lapse() -> void:
	if time_lapse != null:
		time_lapse.t = time_lapse.duration


func _play_time_lapse(delta: float) -> void:
	time_lapse.advance(delta)
	var session: GameSession = _session
	var offset: int = session.local_utc_offset_s() if session != null else 0
	set_night(NightFade.at_unix(time_lapse.unix_now(), offset))
	jar.apply_visuals(time_lapse.sample())
	if time_lapse.done():
		time_lapse = null
		if session != null and session.get_visuals() != null:
			set_visuals(session.get_visuals())
			set_night(session.get_night_factor())
		rig.set_input_enabled(true)
		_demo = false
		_bus_emit(&"time_lapse_finished")


func _poll_night(delta: float) -> void:
	_night_poll -= delta
	if _night_poll > 0.0 or _session == null:
		return
	_night_poll = 1.0
	var session: GameSession = _session
	if session != null and session.is_booted():
		var n: float = session.get_night_factor()
		if absf(n - night) > 0.001:
			set_night(n)


## Any view animation runs, or a hand feed shows: the whole hand feed, from begin() until the props are out,
## holds Session's active frame cap (architecture §17.7), so a motion after a pause never starts on the idle
## cap's frames.
func is_busy() -> bool:
	return time_lapse != null or _move_t >= 0.0 or feed.active() or _smelling or rig.is_animating() or hand_feed.showing() \
			or rig.is_reframing() or not easer.is_settled() or absf(rig.pitch_velocity) > 0.0 \
			or cut_left > 0.0 or (spoon.active() and not spoon.reduce_motion) or _lid_wait != &"" \
			or hold.is_moving() or lid.is_busy() or _lid_tap_pending or _spoon_waiting or _peek_t != _peek_goal \
			or _peek_wait != &""


## T1's frame cap (6D, Bus.frame_cap_held): the view holds source `view` while any view animation runs and
## lets go once when it all stops; Session idles only when no source holds it. On a Bus without that signal,
## the older pair: interaction_started while busy (re-sent every BUSY_PING_S, so a gesture's end can't start
## Session's idle timer mid-animation), interaction_ended once when it all stops.
func _report_busy(delta: float) -> void:
	var busy: bool = is_busy()
	var bus: Node = get_node_or_null(^"/root/Bus")
	if bus != null and bus.has_signal(FRAME_CAP_HELD):
		if busy != _busy:
			bus.emit_signal(FRAME_CAP_HELD, FRAME_CAP_SOURCE, busy)
		_busy = busy
		return
	if busy:
		_busy_ping -= delta
		if not _busy or _busy_ping <= 0.0:
			_bus_emit(&"interaction_started")
			_busy_ping = BUSY_PING_S
	elif _busy:
		_bus_emit(&"interaction_ended")
	_busy = busy


func _bus_emit(sig: StringName) -> void:
	var bus: Node = get_node_or_null(^"/root/Bus")
	if bus != null and bus.has_signal(sig):
		bus.emit_signal(sig)


## The onboarding demo (Session.play_demo, D-059): its keyframes play exactly like the away
## time-lapse, with Bus.time_lapse_started and time_lapse_finished around it (T3 keeps its tour in
## sync, Skip included). Unlike the return time-lapse, orbit and pinch stay on (ux-design §14.4 B6).
func play_demo(result: CatchUpResult) -> void:
	if result == null or result.keyframes.size() < 2:
		return
	if not hold.is_on_counter():
		_put_back_then(&"time_lapse", play_demo.bind(result))
		return
	time_lapse = TimeLapsePlayer.new(result.keyframes, result.time_lapse_duration_s(), reduce_motion)
	_update_pop_mute()
	_demo = true
	_bus_emit(&"time_lapse_started")
	_play_time_lapse(0.0)


## Empty jar on or off. Leaving it starts the fill with the starter_new sound (audio-direction §3).
func set_empty(empty: bool) -> void:
	if empty == empty_jar:
		return
	empty_jar = empty
	jar.set_empty(empty)
	if empty:
		reset_turn()
	_refresh_lock()
	if not empty:
		audio.play("starter_new")


func _on_state_changed(snapshot: StarterSnapshot, visuals: VisualParams) -> void:
	if hand_feed.active:
		# During a hand feed only the draft's visuals show (architecture §16.3). These wait for its end. Mold
		# still locks the lid at once (T3 ends the feed with mold).
		_hf_stored = visuals
		if (snapshot != null and snapshot.state == &"moldy") or (visuals != null and visuals.mold > 0.0):
			_moldy = true
			_refresh_lock()
		return
	if snapshot != null:
		set_empty(snapshot.empty_jar)
		_moldy = snapshot.state == &"moldy"
	var moved: bool = snapshot != null and PlacePresets.resolve(snapshot.location) != place
	if moved:
		_request_place(snapshot.location)
	follow_visuals(visuals)
	if moved:
		_snap_spill()
	if visuals != null and visuals.mold > 0.0:
		_moldy = true
	_refresh_lock()


## A place move puts a held jar back and closes the lid first (§15.6, §15.7), then moves.
func _request_place(id: StringName) -> void:
	if not hold.is_on_counter():
		_unqueue(&"place")
		_put_back_then(&"place", _request_place.bind(id))
		return
	if not lid.is_on():
		lid.force_close()
		_unqueue(&"place")
		_queue(&"place", _request_place.bind(id))
		return
	set_place(id, true)


func _on_feed_moment(step: StringName) -> void:
	# 6D keeps only the settle (D-116); the quick feed's beats retired with the sequence.
	if step != FeedMoment.SETTLE:
		return
	if not hold.is_on_counter():
		_put_back_then(&"feed", _on_feed_moment.bind(step))
		return
	audio.on_feed(step)
	# ux §8: reduce motion is a 600 ms crossfade to the fed state. Its one beat, the settle, only adds the
	# band_snap sound: no band overshoot, no level wobble and no lid move (D-083).
	if reduce_motion:
		return
	if not feed.active():
		_band_from = easer.shown.level_m
	feed.begin(step)
	_update_pop_mute()


## The smell moment: the lid comes off (smell holds it), wisps tinted by what the sim smells like once
## it's off, a small camera dolly.
func _on_smell_started() -> void:
	stop_turn()
	if not hold.is_on_counter():
		_unqueue(&"smell")
		_put_back_then(&"smell", _on_smell_started)
		return
	_smelling = true
	_update_pop_mute()
	audio.on_smell(true)
	lid.hold(&"smell")
	rig.nudge(true)
	var session: GameSession = _session
	if session == null or reduce_motion or session.get_starter() == null:
		return
	var smell: SmellReadout = SmellModel.read(session.get_starter(), session.get_environment())
	if lid.is_off():
		wisps.start(smell.primary)
	else:
		_wisps_pending = smell.primary


func _on_smell_finished() -> void:
	if _unqueue(&"smell"):
		return
	_smelling = false
	audio.on_smell(false)
	_wisps_pending = &""
	wisps.stop()
	rig.nudge(false)
	lid.let_go(&"smell")
	_update_pop_mute()


func _make_vfx() -> void:
	var vfx: Node3D = get_node_or_null(^"Vfx") as Node3D
	if vfx == null:
		vfx = self
	wisps = SmellWisps.new()
	wisps.name = "SmellWisps"
	wisps.position = Vector3(0.0, JarGeometry.HEIGHT_M + 0.012, 0.0)
	vfx.add_child(wisps)
	# Flour dust on the pour (art-direction.md §9): 30 beige flecks, 2 to 4 mm, falling and fading in 1.2 s.
	dust = CPUParticles3D.new()
	dust.name = "FlourDust"
	dust.position = Vector3(0.0, JarGeometry.HEIGHT_M + 0.03, 0.0)
	dust.emitting = false
	dust.one_shot = true
	dust.amount = 30
	dust.lifetime = 1.2
	dust.explosiveness = 0.7
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	dust.emission_sphere_radius = 0.015
	dust.direction = Vector3(0.0, -1.0, 0.0)
	dust.spread = 25.0
	dust.initial_velocity_min = 0.02
	dust.initial_velocity_max = 0.06
	dust.gravity = Vector3(0.0, -0.25, 0.0)
	dust.scale_amount_min = 0.002
	dust.scale_amount_max = 0.004
	var quad := QuadMesh.new()
	quad.size = Vector2(1.0, 1.0)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.render_priority = 2
	quad.material = m
	dust.mesh = quad
	var ramp := Gradient.new()
	ramp.set_color(0, Color(0.91, 0.86, 0.77, 0.9))
	ramp.set_color(1, Color(0.91, 0.86, 0.77, 0.0))
	dust.color_ramp = ramp
	vfx.add_child(dust)


func _on_starter_tapped(where: StringName) -> void:
	audio.play("glass_tink" if where == &"glass" else "starter_poke")


## A sheet mutes pops and stops the orbit. Framing comes only from the band region UiRoot sends with it
## (QA-P5-2), never from the sheet's id. A sheet that opens anyway while held snaps the jar back with the
## cut (§15.6).
func _on_sheet_opened(_sheet_id: StringName) -> void:
	_sheets_open += 1
	stop_turn()
	_update_pop_mute()
	audio.on_sheet(true)
	rig.set_input_enabled(false)
	_lid_tap_pending = false
	if not hold.is_on_counter():
		_snap_down(true)


func _on_sheet_closed(_sheet_id: StringName) -> void:
	_sheets_open = maxi(_sheets_open - 1, 0)
	_update_pop_mute()
	audio.on_sheet(false)
	rig.set_input_enabled(true)


## Bus.screen_cover(true) while held: put back first (§15.6).
func _on_screen_cover(on: bool, _secs: float) -> void:
	if on and not hold.is_on_counter():
		_request_hold(false)


## Bus.jar_hold_requested: Put back always goes; a lift only when allowed (§15.6).
func _on_hold_requested(held: bool) -> void:
	if held and not lift_allowed():
		return
	_request_hold(held)


## Bus.jar_hold_nudge: the hold bar's Turn and zoom buttons (ux §23.4).
func _on_hold_nudge(action: StringName) -> void:
	match action:
		&"turn_left":
			hold.nudge_turn(-JarHold.NUDGE_DEG)
		&"turn_right":
			hold.nudge_turn(JarHold.NUDGE_DEG)
		&"zoom_in":
			rig.held_zoom_step(true)
		&"zoom_out":
			rig.held_zoom_step(false)
	_jar_dirty = true


func _on_hold_allowed(allowed: bool) -> void:
	hold_allowed = allowed
	if not allowed:
		_lid_tap_pending = false


## The app goes to the background or is closed (§15.6, §15.7): the jar snaps back on the counter and
## the lid on, every holder cleared, with no animation and no sound. FOCUS_OUT (Control Center, a
## banner) changes nothing. No lift until Session says resumed.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		snap_for_background()
		if what == NOTIFICATION_APPLICATION_PAUSED and follow_session:
			_live = false


func snap_for_background() -> void:
	if not is_node_ready():
		return
	_lid_tap_pending = false
	# 6C (architecture §16.5): a hand feed keeps its lid, props and jar on the scale through a background. A
	# hold or a pour in progress stops.
	var feeding: bool = hand_feed.active
	if feeding:
		hand_feed.interrupt()
	_snap_down(false)
	_lid_wait = &""
	_view_letting_go = false
	_peek_wait = &""
	_peek_goal = 0.0
	_peek_t = 0.0
	rig.mold_peek = false
	_wisps_pending = &""
	_dust_pending = false
	spoon.stop()
	_spoon_waiting = false
	_spoon_holding = false
	if not feeding and lid.snap_on():
		_lid_t_shown = -1.0
	lid.clear_events()
	_step_lid(0.0)
	_run_pending()


## T3's seam for AC-23.3: a zero-height region means an opaque full-screen sheet covers the jar, so
## the world hides (0 3D draw calls, PERF-09) until the next region with height. The hide and show
## apply at once, even during a place move; the reframe itself waits for the move.
func _on_jar_region_changed(region: Rect2) -> void:
	set_covered(region.size.y < 1.0)
	if covered:
		return
	if _move_t >= 0.0:
		_pending_region = region
		_has_pending_region = true
		return
	var h_pt: float = screen_h_pt
	if h_pt <= 0.0:
		h_pt = float(DisplayServer.window_get_size().y) / maxf(DisplayServer.screen_get_scale(), 0.01)
	rig.set_jar_region(region, h_pt)
	_region_frac = clampf(region.size.y / maxf(h_pt, 1.0), 0.05, 1.0)
	_region_screen_h_pt = h_pt
	_update_counter_pose()
	# The counter view follows a new region (ux §25.3); the stir view keeps its own framing.
	if hand_feed.active and not hand_feed.stir_view():
		rig.feed_frame(hand_feed.counter, HandFeedView.STIR_VIEW_S)


## Hides every 3D node of the world (and the sky) while covered. Processing goes on, so the jar's
## breathing and the frame-cap report stay current for the moment it shows again.
func set_covered(on: bool) -> void:
	if on == covered:
		return
	covered = on
	visible = not on
	if world_env.environment != null:
		world_env.environment.background_mode = Environment.BG_CLEAR_COLOR if on else Environment.BG_SKY
	_update_pop_mute()


# ------------------------------------------------------------------ 6D, the counter (architecture §17)

func _make_hand_feed() -> void:
	hand_feed = HandFeedView.new()
	add_child(hand_feed)
	hand_feed.rig = rig
	hand_feed.audio = audio
	hand_feed.floor_y = jar.floor_y
	hand_feed.reduce_motion = reduce_motion
	# Built once at launch, under the launch cover (ux §25.11 rule 8).
	hand_feed.build()
	hand_feed.op.connect(_bus_emit_args.bind(&"feed_op"))
	hand_feed.bag_picked.connect(func(flour_id: StringName) -> void: _bus_emit_args([flour_id], &"feed_bag_picked"))
	hand_feed.manual.connect(func(on: bool) -> void: _bus_emit_args([on], &"feed_manual"))
	hand_feed.tapped.connect(func(target: StringName, at: Vector2) -> void: _bus_emit_args([target, at], &"feed_tapped"))
	hand_feed.feedback.connect(func(moment: StringName) -> void: _bus_emit_args([moment], &"feedback"))
	hand_feed.lid_dragged.connect(_on_lid_dragged)
	hand_feed.lid_released.connect(_on_lid_released)
	rig.feed_pressed.connect(hand_feed.on_pressed)
	rig.feed_dragged.connect(hand_feed.on_dragged)
	rig.feed_released.connect(hand_feed.on_released)


## feed_op's two arguments come as (op, amount, signal); the others as ([args], signal).
func _bus_emit_args(a: Variant, b: Variant, c: Variant = null) -> void:
	var bus: Node = get_node_or_null(^"/root/Bus")
	var sig: StringName
	var args: Array = []
	if c != null:
		sig = c as StringName
		args = [a, b]
	else:
		sig = b as StringName
		args = a as Array
	if bus == null or not bus.has_signal(sig):
		return
	bus.callv(&"emit_signal", [sig] + args)


func _exit_tree() -> void:
	# T1's frame cap (architecture §17.7): never leave a hold behind.
	var bus: Node = get_node_or_null(^"/root/Bus")
	if bus != null and bus.has_signal(FRAME_CAP_HELD):
		bus.emit_signal(FRAME_CAP_HELD, FRAME_CAP_SOURCE, false)
	_busy = false
	_free_snap()


## QA seam: a feed is on (from the first Bus.feed_draft_changed to hand_feed_ended).
func hand_feed_active() -> bool:
	return hand_feed != null and hand_feed.active


## QA seam: the visuals on screen now (the draft's, smoothed, during a feed).
func shown_visuals() -> VisualParams:
	if hand_feed != null and hand_feed.active:
		return hand_feed.shown_visuals(easer.shown)
	return easer.shown


## QA seam: a target's projected rect in viewport units, plus 8 pt: jar, lid, band (the jar's band), scale, bowl,
## jug, spoon or bag_<flour_id>. Rect2() when hidden or outside a feed.
func prop_rect(id: StringName) -> Rect2:
	if hand_feed == null or not hand_feed.showing():
		return Rect2()
	match id:
		&"jar":
			return jar_hit_rect()
		&"lid":
			var on: Rect2 = lid_hit_rect()
			return on if on.has_area() else lid_rest_hit_rect()
		&"band":
			if jar.band == null or not jar.band.is_visible_in_tree():
				return Rect2()
			var r: float = JarGeometry.OUTER_RADIUS_M + 0.002
			var y: float = jar.band.position.y
			return _projected_rect(jar.global_transform, AABB(Vector3(-r, y - 0.003, -r), Vector3(2.0 * r, 0.006, 2.0 * r)))
	return hand_feed.prop_rect(id)


## T3's lead for the controls (architecture §17.7): how long until the prop for `op` is in place and flowing.
## It starts the prop's approach now.
func prop_lead_s(op: StringName, flour_id: StringName) -> float:
	return hand_feed.prop_lead_s(op, flour_id) if hand_feed != null else 0.0


## QA seam: &"counter" while a feed shows the counter's set away from the jar's real place, else &"".
## `place` stays the real place.
func staged_place() -> StringName:
	return &"counter" if _staged_from != &"" else &""


## The counter view for the free region now (ux §25.3).
func _update_counter_pose() -> void:
	if hand_feed != null:
		hand_feed.counter = HandFeedView.counter_pose(_region_frac, rig.fov_deg, rig.frame_scale, rig.home_dist,
				_region_screen_h_pt)


## Bus.feed_draft_changed (T3, ui to view). The first one begins the feed: the props come in, the jar goes onto
## the scale and the camera to the counter view (ux §25.11). Every one shows the draft's visuals, smoothed.
func _on_feed_draft_changed(draft: JarDraft, visuals: VisualParams) -> void:
	if draft == null:
		return
	if not hand_feed.active:
		if draft.is_refused():
			return
		_begin_hand_feed(draft, visuals)
	else:
		hand_feed.update(draft, visuals)
	if visuals != null:
		easer.set_goal(visuals)
		easer.snap()
		_show(easer.shown)
	_jar_dirty = true


func _begin_hand_feed(draft: JarDraft, visuals: VisualParams) -> void:
	stop_turn()
	_hf_stored = null
	_hf_before = easer.goal.copy() if easer.goal != null else null
	feed_cut_begin = CutCost.new()
	feed_cut_end = CutCost.new()
	_cut_cost = feed_cut_begin
	if not hold.is_on_counter():
		_snap_down(true)
	_lid_tap_pending = false
	spoon.stop()
	if PlacePresets.resolve(place) != &"counter":
		_timed_set(_stage_counter)
	_cut_cost = null
	hand_feed.begin(draft, visuals, easer.shown.level_m if easer.shown != null else -1.0)
	rig.set_feed_mode(true)
	_update_counter_pose()
	rig.feed_frame(hand_feed.counter, HandFeedView.ENTRY_S)
	_update_pop_mute()


## Bus.hand_feed_ended (architecture §17.5). Applied: the camera goes home and the props out with the jar off the
## scale, and the stored state shows (eased). Canceled, refused and mold: a crossfade, everything back at once,
## the lid closing on its own (cause auto). Expired: a cut, the lid snapped on (cause snap).
func _on_hand_feed_ended(ending: StringName) -> void:
	if not hand_feed.active:
		return
	rig.set_feed_mode(false)
	lid.hover = false
	var shown: VisualParams = _hf_stored if _hf_stored != null else _hf_before
	_hf_stored = null
	_hf_before = null
	if ending == JarDraft.ENDING_APPLIED and _staged_from == &"":
		hand_feed.end(ending, true)
		rig.feed_frame(rig.home_pose(), HandFeedView.EXIT_S)
		if shown != null:
			follow_visuals(shown)
			if shown.spill_g > 0.0:
				# This feed spilled: the fresh run flows down from 0 g once the smear shows (_hold_fresh_spill).
				easer.restart_fields({&"spill_g": 0.0, &"spill_dry": shown.spill_dry})
				_spill_fresh = true
			else:
				# The feed wiped the smear (art §25.8.1): it never eases away under the props going out.
				_snap_spill()
	else:
		_cut_cost = feed_cut_end
		_on_cut(ENDING_FADE_S if ending != JarDraft.ENDING_EXPIRED else OrbitCamera.CUT_S)
		_cut_cost = null
		hand_feed.end(ending, false)
		rig.feed_frame(rig.home_pose(), 0.0)
		if shown != null:
			set_visuals(shown)
		if ending == JarDraft.ENDING_EXPIRED:
			if lid.snap_on():
				_lid_t_shown = -1.0
		elif ending != JarDraft.ENDING_APPLIED:
			lid.force_close()
		# Bus.lid_changed goes out in this frame.
		_step_lid(0.0)
	if _staged_from != &"":
		_cut_cost = feed_cut_end
		_timed_set(_unstage_counter)
		_cut_cost = null
	_jar_dirty = true
	_apply_jar_transform()
	_refresh_lock()
	_update_pop_mute()


## QA-P6-57: runs a set's swap (_stage_counter or _unstage_counter) and adds its CPU time, less any cut it took
## inside, to the moment being timed (_cut_cost) as its set part.
func _timed_set(swap: Callable) -> void:
	var cost: CutCost = _cut_cost
	var frame_before: float = cost.frame_ms() if cost != null else 0.0
	var t0: int = Time.get_ticks_usec()
	swap.call()
	if cost != null:
		cost.set_ms += float(Time.get_ticks_usec() - t0) / 1000.0 - (cost.frame_ms() - frame_before)
		cost.swaps += 1


## The hand feed's props are the counter's (art §24.4): away from the counter the set and lights cut to the
## counter's for the feed, view only. `place` stays where the jar really is.
func _stage_counter() -> void:
	_staged_from = place
	_on_cut(OrbitCamera.CUT_S)
	_place_to = PlacePresets.preset(&"counter")
	_wall_b = false
	_finish_move()


func _unstage_counter() -> void:
	_staged_from = &""
	_place_to = PlacePresets.preset(place)
	_wall_b = float(_place_to["window_set"]) > 0.5
	_finish_move()
