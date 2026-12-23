class_name OrbitCamera
extends Node3D
## The jar camera rig (D-036, ux-design.md §6 and §15, art-direction.md §7).
## - Claims a finger when its press reaches _unhandled_input (no Control took it), then follows
##   that finger in _input until release, so an orbit keeps going over the action bar.
## - Phase 8 (architecture §18.7, ux §26.8): one finger turns the jar, not the camera. Its horizontal part goes
##   to World as jar_turned (JarHold turns the jar 0.5 deg/pt, unbounded, with its own inertia); its vertical part
##   pitches the camera 0.20 deg/pt with inertia (tau 250 ms). The camera's yaw stays at home: only focus presets,
##   the reset and captures set it.
## - Our own pinch zooms 1.0x (home distance) to 2.2x, with an 8% rubber band while held.
## - A double tap goes to World (double_tapped), which lifts the jar, puts it back, or eases home over
##   350 ms (go_home). 20 s idle eases home over 1.5 s.
## - 6B (architecture §15.2, §15.5): at each press press_router (set by World) picks the finger's route
##   until release: orbit (turns the jar and pitches the camera), lid_twist or lid_carry (World moves the lid,
##   never the camera), held (the jar is held: horizontal turns the jar, vertical pitches the camera) or none.
##   While held the
##   camera keeps the home yaw, zooms 1x to 3x toward the point under the fingers, never closer than
##   CLOSE_M to the jar's outside, pans with two fingers inside the jar's box, and has no inertia, idle
##   return or nudge.
## - Home: yaw -12 deg (toward the key side), pitch 15 deg, the art preview distance and target.
## - Free orbit: pitch -5 to +35 deg (5 deg band). No yaw limit: a drag never changes the yaw (§18.7). Focus
##   presets (inspection) may go past these.
## - Frame shift: an off-axis frustum centers the jar in the region the UI leaves free, and the home
##   distance fits the whole jar in it (past FIT_DIST_MAX, a wider frustum does). That region is the
##   only framing input: with a sheet open, UiRoot sends the band between safe top + 8 and the sheet's
##   top edge (ux-design §3, D-062).
## Pose angles are in degrees.

## Screen positions here are viewport units (pixels before content scaling), like event positions.
signal tapped(screen_pos: Vector2)
## The second tap of a double tap, with both presses' positions (TouchGestures sends no tapped for it).
signal double_tapped(first_pos: Vector2, second_pos: Vector2)
## The horizontal part of a one-finger drag, in pt, for JarHold.drag_turn (on the counter and held, §18.7), and
## at its release the horizontal speed in pt per second for JarHold.release_turn. View-internal: never on Bus
## (D-130). jar_turn_stopped: a press began, so the jar's spin stops (it can't drift between two taps).
signal jar_turned(dx_pt: float)
signal jar_turn_released(vel_pt_s: float)
signal jar_turn_stopped()
## A lid finger's drag in pt, once it has passed the tap slop (a tap never moves the lid), and its release
## after such a drag. route is &"lid_twist" or &"lid_carry".
signal lid_dragged(route: StringName, delta_pt: Vector2, pos: Vector2)
signal lid_released(route: StringName, pos: Vector2)
## Held: whether Closer and Farther can still zoom (D-099), on each change.
signal held_zoom_changed(can_zoom_in: bool, can_zoom_out: bool)
signal zoom_limit_reached()
## Reduce motion: a move was made as a cut. The view crossfades from the old frame over fade_s
## (ux-design §16: 200 ms for inspect and "Show me", 150 ms for the double-tap reset).
signal cut(fade_s: float)
## A hand feed (ux §25.4): a press at the counter that World routed to ROUTE_FEED, its one-finger drags and its
## release. Positions in viewport units, the drag in pt. HandFeedView classifies them (FeedTouch) into its gestures.
signal feed_pressed(pos: Vector2)
signal feed_dragged(delta_pt: Vector2, pos: Vector2)
signal feed_released(pos: Vector2)

const HOME_TARGET: Vector3 = Vector3(0.0, 0.105, 0.0)
const HOME_DISTANCE: float = 0.58
## In game the home pose turns 12 degrees toward the key side (director, after the art review).
## Captures for sign-off use yaw 0, the reference pose.
const HOME_YAW: float = -12.0
const HOME_PITCH: float = 15.0
const FOV_DEG: float = 33.4
const NEAR: float = 0.01

const PITCH_PER_PT: float = 0.20
const PITCH_MIN: float = -5.0
const PITCH_MAX: float = 35.0
const PITCH_BAND: float = 5.0
const ZOOM_MAX: float = 2.2
const ZOOM_BAND: float = 0.08
const INERTIA_TAU: float = 0.25
const REST_MS: int = 80
const RESET_S: float = 0.35
const FOCUS_S: float = 0.5
const IDLE_S: float = 20.0
const IDLE_RETURN_S: float = 1.5
const SETTLE_RATE: float = 14.0
const SURFACE_PITCH: float = 76.0
## Jar bounds for framing: floor to the loose lid top, centered. At the home pitch the projected
## height (0.2035 m tall, 0.084 m wide) is about 0.22 m.
const JAR_CENTER: Vector3 = Vector3(0.0, 0.1018, 0.0)
const JAR_EXTENT_M: float = 0.22
const FRAME_MARGIN: float = 0.06
## The home distance stays in this range. A band too short for the jar at FIT_DIST_MAX (a 160 pt band,
## ux-design §3, needs about 2.5 m on a 956 pt screen) widens the frustum instead, so the camera never
## goes farther back than it already could.
const FIT_DIST_MIN: float = 0.35
const FIT_DIST_MAX: float = 1.5
## D-049: the camera never goes lower than this above the counter top.
const COUNTER_CLEARANCE_M: float = 0.02
## Bubbles inspection (art-direction.md §18.7, revised): fixed angle and distance for every state.
const BUBBLES_YAW: float = -28.0
const BUBBLES_PITCH: float = 4.4
const BUBBLES_DIST_M: float = 0.36
## Development inspection (ux-design §10): a slow 40 degree orbit over 3 s at 1.2 x the home distance,
## centered on the home yaw, after the usual 500 ms move to its start. Reduce motion: a still wide
## 3/4 view at the same distance.
const DEV_ORBIT_DEG: float = 40.0
const DEV_ORBIT_S: float = 3.0
const DEV_DIST_MUL: float = 1.2
const DEV_STILL_YAW: float = -45.0
## Mold close-up pitch, and the lowest it goes to see the top under a closed lid (D-079).
const MOLD_PITCH: float = 38.0
const MOLD_PITCH_MIN: float = 10.0
## Reduce motion cuts (ux-design §16).
const CUT_S: float = 0.2
const RESET_CUT_S: float = 0.15
## A new region reframes over this long with a cubic ease-out: the same curve and length as a sheet
## sliding open (UiMotion.SHEET_OPEN), so the jar moves with the sheet.
const REFRAME_S: float = 0.3

## 6B, the held jar (architecture §15.5, ux §23.3). Placeholders until tuned on the iPhone 13 Pro (D-096).
const ROUTE_ORBIT: StringName = &"orbit"
const ROUTE_HELD: StringName = &"held"
const ROUTE_LID_TWIST: StringName = &"lid_twist"
const ROUTE_LID_CARRY: StringName = &"lid_carry"
const ROUTE_NONE: StringName = &"none"
## 6C: the hand feed's gesture on the jar (HandFeedView).
const ROUTE_FEED: StringName = &"feed"
## 6C: a step change's camera move (ux §24.2: 400 ms, cubic in and out), and the entry's (§24.8, 600 ms).
const FEED_STEP_S: float = 0.4
const FEED_ENTRY_S: float = 0.6
## Pitch while held: -5 to +35 degrees, up to +60 with the lid off (a look into the mouth), 5 degree band.
const HELD_PITCH_MIN: float = -5.0
const HELD_PITCH_MAX: float = 35.0
const HELD_PITCH_MAX_LID_OFF: float = 60.0
## Zoom while held: 1x (the held framing) to 3x, 8% band.
const HELD_ZOOM_MAX: float = 3.0
## The camera never comes closer than this to the jar's outside (art's close-up audit, §24.2).
const CLOSE_M: float = 0.12
## The jar's outside for CLOSE_M and the pan clamp, in the jar's own space: the glass with the lid on.
## The lid is the widest part (85 mm), its top 0.19735 m over the counter (art §24.1).
const HELD_JAR_R_M: float = 0.0425
const HELD_JAR_TOP_M: float = 0.19735
## The one-handed zoom (ux §23.3, §23.4): a tap sets the look point; past 1.05x the view recenters on it
## over 300 ms; Closer and Farther step x1.5 toward it, over the hold bar's own 300 ms (ux §23.4, D-101).
const HELD_RECENTER_FROM: float = 1.05
const HELD_RECENTER_S: float = 0.3
const HELD_ZOOM_STEP: float = 1.5
const HELD_ZOOM_STEP_UX_S: float = 0.3
const HELD_ZOOM_STEP_S: float = HELD_ZOOM_STEP_UX_S

## Pose (degrees and meters).
var yaw: float = HOME_YAW
var pitch: float = HOME_PITCH
var zoom: float = 1.0
var target: Vector3 = HOME_TARGET
## Fraction of the viewport height to move the target up (+) or down (-).
var frame_shift: float = 0.0
## Vertical field of view. Captures widen it to cut a close-up from the middle of the window.
var fov_deg: float = FOV_DEG

## Home distance and target. The defaults are the art preview pose; set_jar_region() replaces them
## so the whole jar fits the free region with even margins.
var home_dist: float = HOME_DISTANCE
var home_target: Vector3 = HOME_TARGET
## The home distance the frame uses right now. It eases to home_dist together with the frame shift,
## so a sheet opening is one smooth reframe rather than a jump in size followed by a slide.
var frame_dist: float = HOME_DISTANCE
## Frustum size multiplier, 1.0 unless the region is too short for the jar at FIT_DIST_MAX. It eases
## with the shift and the distance.
var frame_scale: float = 1.0
var pitch_velocity: float = 0.0
var input_enabled: bool = true
var reduce_motion: bool = false
## Where the starter surface is, so focus presets frame the real starter (world y, meters).
var starter_top_y: float = 0.098
var starter_level_m: float = 0.030
## Middle of the real paste: floor + 0.55 x level_m x rise (world y, meters).
var starter_mid_y: float = 0.0245
## The visible cover's box at rest, in rig space (World sets it before a focus). Empty means no lid.
var lid_box: AABB = AABB()
## D-133 (D-079 amended for the view): World lifts the lid off for the mold close-up because no pitch down to
## MOLD_PITCH_MIN sees the top past it (mold_blocked()). The close-up then looks at the real top from MOLD_PITCH.
var mold_peek: bool = false
var focus_target: StringName = &""

var camera: Camera3D
var gestures := TouchGestures.new()
## The ms clock for every press, move and release (QA's seam: tests pin 300 vs 301 ms with it).
var now_ms: Callable = Time.get_ticks_msec
## World's router: (viewport position) -> route, asked once at each gesture's first press. Unset: orbit,
## or held while held.
var press_router: Callable = Callable()
## World's picker for the zoom focus: (viewport position) -> world point on the jar, or Vector3.INF.
var point_picker: Callable = Callable()

## 6B held mode (World drives it through enter_held, exit_held and set_held_jar).
var held_mode: bool = false
## The held jar's axis at its counter (the origin of its own space) and whether its lid is off.
var held_origin: Vector3 = Vector3.ZERO
var held_lid_off: bool = false
## The look point set by a tap while held (ux §23.3), INF when none.
var held_focus: Vector3 = Vector3.INF
## The route of the gesture now down.
var route: StringName = ROUTE_ORBIT
## 6C: a hand feed owns the camera (ux §24.2): no orbit, pinch, inertia, idle return or limit settle. Its step
## framings (feed_frame) may go past the orbit limits, such as the Stir step's 45 degree look into the mouth.
var feed_mode: bool = false

var _anim_from: Pose
var _anim_to: Pose
var _anim_t: float = -1.0
var _anim_s: float = 0.0
var _anim_ease: int = 0
## A second move that starts when the current one ends (the development orbit after its lead-in).
var _then: Pose = null
var _then_s: float = 0.0
var _free_pose: Pose = null
var _interacting: bool = false
var _nudge_from: float = -1.0
var _idle_s: float = 0.0
var _frame_dpitch: float = 0.0
var _last_move_ms: int = 0
var _region_shift: float = 0.0
var _has_region: bool = false
var _shift_from: float = 0.0
var _dist_from: float = HOME_DISTANCE
var _region_scale: float = 1.0
var _scale_from: float = 1.0
var _shift_t: float = 1.0
var _zoom_at_limit: bool = false
## The screen height in pt from the last region (for the pan's meters per pt). 0 until one arrives.
var _screen_h_pt: float = 0.0
## A lid finger's movement before it passed the tap slop, sent all at once when it does.
var _lid_buffer: Vector2 = Vector2.ZERO
var _lid_dragging: bool = false
var _lid_pos: Vector2 = Vector2.ZERO
## This frame's horizontal drag (pt, held or free) and the speed it gives at release (pt per second).
var _frame_dturn: float = 0.0
var _turn_vel_pt_s: float = 0.0
## A lift or set-down move is running: a press doesn't stop it.
var _hold_move: bool = false
## The last can-zoom pair sent, and the pose it was worked out for.
var _caps: Vector2i = Vector2i(-1, -1)
var _caps_key: Array = []
## A press seen in _input that hasn't reached _unhandled_input yet. Still set at _process: a Control took
## it, so it breaks a double tap in progress (ux §23.2).
var _press_unclaimed: bool = false

enum Ease { OUT_CUBIC, IN_OUT_CUBIC, IN_OUT_SINE }


## A camera pose: angles in degrees, zoom as home distance / distance.
class Pose:
	var yaw: float
	var pitch: float
	var zoom: float
	var target: Vector3

	func _init(p_yaw: float, p_pitch: float, p_zoom: float, p_target: Vector3) -> void:
		yaw = p_yaw
		pitch = p_pitch
		zoom = p_zoom
		target = p_target


func home_pose() -> Pose:
	return Pose.new(HOME_YAW, HOME_PITCH, 1.0, home_target)


func current_pose() -> Pose:
	return Pose.new(yaw, pitch, zoom, target)


func _ready() -> void:
	camera = get_node_or_null(^"Camera3D") as Camera3D
	if camera == null:
		camera = Camera3D.new()
		camera.name = "Camera3D"
		add_child(camera)
	camera.projection = Camera3D.PROJECTION_FRUSTUM
	camera.keep_aspect = Camera3D.KEEP_HEIGHT
	camera.near = NEAR
	camera.far = 20.0
	camera.current = true
	gestures.orbited.connect(_on_orbited)
	gestures.pinched.connect(_on_pinched)
	gestures.panned.connect(_on_panned)
	gestures.tapped.connect(_on_tapped)
	gestures.double_tapped.connect(_on_double_tapped)
	gestures.began.connect(_on_began)
	gestures.ended.connect(_on_ended)
	apply_pose()


func home_distance() -> float:
	return home_dist


func distance() -> float:
	return frame_dist / zoom


## Snaps to a pose, finishing any reframe first. Used by captures, tests and the scrubber.
func set_pose(p_yaw: float, p_pitch: float, p_distance: float, p_target: Vector3) -> void:
	_anim_t = -1.0
	_then = null
	_finish_reframe()
	yaw = p_yaw
	pitch = p_pitch
	zoom = home_dist / maxf(p_distance, 0.001)
	target = p_target
	pitch_velocity = 0.0
	apply_pose()


func go_home(animated: bool) -> void:
	focus_target = &""
	_free_pose = null
	_move_to(home_pose(), RESET_S if animated and not reduce_motion else 0.0, Ease.OUT_CUBIC)
	if animated and reduce_motion:
		cut.emit(RESET_CUT_S)


## Inspection and event presets (Bus.camera_focus_requested): bubbles, surface, height, top,
## development, mold, home.
func focus(what: StringName) -> void:
	if what == &"home":
		go_home(true)
		return
	if focus_target == &"":
		_free_pose = current_pose()
	focus_target = what
	var pose: Pose = focus_pose(what)
	gestures.cancel_all()
	pitch_velocity = 0.0
	if reduce_motion:
		_move_to(development_still_pose() if what == &"development" else pose, 0.0, Ease.IN_OUT_CUBIC)
		cut.emit(CUT_S)
		return
	_move_to(pose, FOCUS_S, Ease.IN_OUT_CUBIC)
	if what == &"development":
		_then = Pose.new(pose.yaw + DEV_ORBIT_DEG, pose.pitch, pose.zoom, pose.target)
		_then_s = DEV_ORBIT_S


## Smell moment dolly: 12% closer over 600 ms, back over 400 ms (ux-design.md §15). Off with reduce motion.
func nudge(on: bool) -> void:
	if reduce_motion or focus_target != &"" or held_mode or _hold_move:
		return
	if on and _nudge_from < 0.0:
		_nudge_from = zoom
		_move_to(Pose.new(yaw, pitch, zoom * 1.12, target), 0.6, Ease.IN_OUT_SINE)
	elif not on and _nudge_from >= 0.0:
		_move_to(Pose.new(yaw, pitch, _nudge_from, target), 0.4, Ease.IN_OUT_SINE)
		_nudge_from = -1.0


## Back to where the player left the orbit.
func release_focus() -> void:
	if focus_target == &"":
		return
	focus_target = &""
	var back: Pose = _free_pose if _free_pose != null else home_pose()
	_free_pose = null
	_move_to(back, 0.0 if reduce_motion else FOCUS_S, Ease.IN_OUT_CUBIC)
	if reduce_motion:
		cut.emit(CUT_S)


## The poses a preset holds the camera at: the end pose, and for development both ends of its turn
## (the still 3/4 view under reduce motion). World checks each one's view of the starter (D-079).
func hold_poses(what: StringName) -> Array[Pose]:
	if what == &"home":
		return [home_pose()] as Array[Pose]
	if what == &"development":
		if reduce_motion:
			return [development_still_pose()] as Array[Pose]
		var start: Pose = focus_pose(what)
		return [start, Pose.new(start.yaw + DEV_ORBIT_DEG, start.pitch, start.zoom, start.target)] as Array[Pose]
	return [focus_pose(what)] as Array[Pose]


## Where the camera sits for a pose once any reframe has settled (same math as apply_pose).
func pose_position(p: Pose) -> Vector3:
	return _orbit_position(p.yaw, p.pitch, home_dist / maxf(p.zoom, 0.001), p.target)


## True when the line from a pose's camera to the starter top's center crosses `box` (rig space).
func pose_hits(p: Pose, box: AABB) -> bool:
	return box.has_volume() and box.intersects_segment(pose_position(p), Vector3(0.0, starter_top_y, 0.0)) != null


static func _orbit_position(p_yaw: float, p_pitch: float, dist: float, p_target: Vector3) -> Vector3:
	var y: float = deg_to_rad(p_yaw)
	var p: float = deg_to_rad(p_pitch)
	var dir := Vector3(cos(p) * sin(y), sin(p), cos(p) * cos(y))
	var pos: Vector3 = p_target + dir * dist
	pos.y = maxf(pos.y, COUNTER_CLEARANCE_M)
	return pos


## The pose for a focus preset. Close-ups match art-direction.md §16.2.
func focus_pose(what: StringName) -> Pose:
	var floor_y: float = JarGeometry.FLOOR_Y_M
	match what:
		&"bubbles":
			# Raised with the paste, so the camera stays just above the rim and the cap stays in frame.
			# X1 recheck: in the 160 pt band with the HUD tucked, -0.028 let the cap leave the band at max rise.
			var y: float = maxf(starter_mid_y, starter_top_y - 0.020)
			return Pose.new(BUBBLES_YAW, BUBBLES_PITCH, home_dist / BUBBLES_DIST_M, Vector3(0.0, y, 0.0))
		&"mold":
			# Colony close-up (D-023): the top and the glass just above it, from the front left. With the lid
			# lifted off (mold_peek, D-133) it looks from MOLD_PITCH. Otherwise the jar stays closed (D-079).
			return _mold_top_pose() if mold_peek else mold_search_pose()
		&"surface":
			var off_s := Vector3(0.0, 0.194, 0.0524)
			return Pose.new(0.0, SURFACE_PITCH, home_dist / off_s.length(), Vector3(0.0, starter_top_y, -0.004))
		&"height":
			var band_y: float = floor_y + starter_level_m
			return Pose.new(0.0, 4.0, home_dist / 0.30, Vector3(0.0, (band_y + starter_top_y) * 0.5, 0.0))
		&"top":
			# Consistency (ux-design §10): the jar mouth from 50 degrees above, where the spoon works.
			return Pose.new(0.0, 50.0, home_dist / 0.36, Vector3(0.0, 0.15, 0.0))
		&"development":
			# The orbit's start; it then turns DEV_ORBIT_DEG to end as far past home on the other side.
			return Pose.new(HOME_YAW - DEV_ORBIT_DEG * 0.5, HOME_PITCH, 1.0 / DEV_DIST_MUL, home_target)
	return home_pose()


## The mold close-up on the real top from MOLD_PITCH, before any search.
func _mold_top_pose() -> Pose:
	return Pose.new(-20.0, MOLD_PITCH, home_dist / 0.17, Vector3(0.0, starter_top_y + 0.006, 0.0))


## The mold close-up with the lid on (D-079): when the lid would hide the top (a full jar), it looks lower,
## through the glass, 1 degree at a time, down to MOLD_PITCH_MIN.
func mold_search_pose() -> Pose:
	var m: Pose = _mold_top_pose()
	while m.pitch > MOLD_PITCH_MIN and pose_hits(m, lid_box):
		m.pitch -= 1.0
	return m


## D-133: true when even MOLD_PITCH_MIN can't see the top's center past the lid at rest (the top above about
## 142 mm of fill). World then lifts the lid for the close-up.
func mold_blocked() -> bool:
	return pose_hits(mold_search_pose(), lid_box)


## Development under reduce motion: a still, wide 3/4 view (ux-design §10).
func development_still_pose() -> Pose:
	return Pose.new(DEV_STILL_YAW, HOME_PITCH, 1.0 / DEV_DIST_MUL, home_target)


## The free region (Bus.jar_region_changed) in pt, and the screen height in pt: the main screen's
## region between the HUD plate and the action bar, or with a sheet open the band above it. The target
## is centered in it and the whole jar fits it. QA-P5-2: an older per-sheet cover shift was added on top
## of the band's own shift, which pushed the jar's top off the screen; the region alone frames it now,
## so the order of sheet_opened and jar_region_changed doesn't matter.
func set_jar_region(region: Rect2, screen_h_pt: float) -> void:
	if screen_h_pt <= 1.0 or region.size.y <= 1.0:
		return
	var center: float = (region.position.y + region.size.y * 0.5) / screen_h_pt
	_region_shift = 0.5 - center
	# Fit the jar's projected height into the region, with FRAME_MARGIN of it top and bottom. Past
	# FIT_DIST_MAX the frustum widens by the rest, which frames the jar the same way.
	var frac: float = clampf(region.size.y / screen_h_pt, 0.05, 1.0)
	var fit: float = JAR_EXTENT_M / (2.0 * tan(deg_to_rad(fov_deg) * 0.5) * frac * (1.0 - 2.0 * FRAME_MARGIN))
	home_dist = clampf(fit, FIT_DIST_MIN, FIT_DIST_MAX)
	_region_scale = maxf(fit / FIT_DIST_MAX, 1.0)
	home_target = JAR_CENTER
	_screen_h_pt = screen_h_pt
	if focus_target == &"" and not gestures.active() and not held_mode and not _hold_move and not feed_mode:
		target = home_target
	# The first region frames the jar at once (under the launch cover). Later ones ease.
	_shift_from = frame_shift
	_dist_from = frame_dist
	_scale_from = frame_scale
	_shift_t = 0.0
	if reduce_motion or not _has_region:
		_finish_reframe()
	_has_region = true
	apply_pose()


## True while the frame is still easing to the last region.
func is_reframing() -> bool:
	return _shift_t < 1.0


func _finish_reframe() -> void:
	_shift_t = 1.0
	frame_shift = _region_shift
	frame_dist = home_dist
	frame_scale = _region_scale


func stop_inertia() -> void:
	pitch_velocity = 0.0


func set_input_enabled(on: bool) -> void:
	input_enabled = on
	if not on:
		gestures.cancel_all()
		stop_inertia()


## Points per viewport unit (World pads its hit rects by 8 pt with it).
func pt_per_unit() -> float:
	return _pt_per_unit()


func _pt_per_unit() -> float:
	var ss: float = maxf(DisplayServer.screen_get_scale(), 0.01)
	var cs: float = get_window().content_scale_factor if is_inside_tree() else 1.0
	return cs / ss


func _unhandled_input(event: InputEvent) -> void:
	if not input_enabled or camera == null:
		return
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed and not gestures.is_claimed(st.index):
			_press_unclaimed = false
			press(st.index, st.position)
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and not DisplayServer.is_touchscreen_available():
		var mb := event as InputEventMouseButton
		var step: float = 0.0
		if mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			step = 1.07
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			step = 1.0 / 1.07
		if step > 0.0 and held_mode:
			_held_zoom_at(step, mb.position, false)
		elif step > 0.0:
			_zoom_by(step, false)
	elif event is InputEventMagnifyGesture and not DisplayServer.is_touchscreen_available():
		var mg := event as InputEventMagnifyGesture
		if held_mode:
			_held_zoom_at(mg.factor, mg.position, false)
		else:
			_zoom_by(mg.factor, false)


## A press this rig claims, in viewport units. The first finger of a gesture asks press_router for its
## route (World judges the press against this frame's jar rect there, once, architecture §15.2).
func press(index: int, pos: Vector2) -> void:
	if gestures.fingers.is_empty():
		route = ROUTE_HELD if held_mode else ROUTE_ORBIT
		if press_router.is_valid():
			route = press_router.call(pos) as StringName
		_lid_buffer = Vector2.ZERO
		_lid_dragging = false
		_lid_pos = pos
		if route == ROUTE_FEED:
			feed_pressed.emit(pos)
	gestures.press(index, pos * _pt_per_unit(), now_ms.call() as int)


## Follows claimed fingers even over STOP Controls (architecture.md §9, AC-03.10).
func _input(event: InputEvent) -> void:
	if camera == null:
		return
	if event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
		_press_unclaimed = true
	if not input_enabled:
		return
	if event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		if gestures.is_claimed(sd.index):
			_last_move_ms = now_ms.call() as int
			_lid_pos = sd.position
			gestures.move(sd.index, sd.position * _pt_per_unit(), _last_move_ms)
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if not st.pressed and gestures.is_claimed(st.index):
			_lid_pos = st.position
			gestures.release(st.index, st.position * _pt_per_unit(), now_ms.call() as int, st.canceled)
			get_viewport().set_input_as_handled()


func _on_began() -> void:
	_idle_s = 0.0
	# A lift or set-down keeps moving under a press; anything else (inertia, the idle return, a reset)
	# stops at once, so the jar can't drift between the two presses of a double tap (§15.2).
	if not _hold_move:
		_anim_t = -1.0
		_then = null
	stop_inertia()
	_turn_vel_pt_s = 0.0
	jar_turn_stopped.emit()
	_set_interacting(true)


func _on_ended() -> void:
	_idle_s = 0.0
	var resting: bool = reduce_motion or (now_ms.call() as int) - _last_move_ms > REST_MS
	if resting:
		stop_inertia()
	if (route == ROUTE_HELD and held_mode) or (route == ROUTE_ORBIT and _turns_jar()):
		jar_turn_released.emit(0.0 if resting else _turn_vel_pt_s)
		_turn_vel_pt_s = 0.0
	elif (route == ROUTE_LID_TWIST or route == ROUTE_LID_CARRY) and _lid_dragging:
		lid_released.emit(route, _lid_pos)
	elif route == ROUTE_FEED:
		feed_released.emit(_lid_pos)
	_lid_dragging = false
	_lid_buffer = Vector2.ZERO
	if pitch_velocity == 0.0:
		_set_interacting(false)


## A free-orbit drag turns the jar: not during a focus preset, a hold or its move, or a feed.
func _turns_jar() -> bool:
	return focus_target == &"" and not held_mode and not _hold_move and not feed_mode


func _on_orbited(delta_pt: Vector2) -> void:
	match route:
		ROUTE_HELD:
			if held_mode:
				_held_drag(delta_pt)
			return
		ROUTE_LID_TWIST, ROUTE_LID_CARRY:
			_lid_buffer += delta_pt
			if not gestures.is_drag():
				return
			_lid_dragging = true
			var d: Vector2 = _lid_buffer
			_lid_buffer = Vector2.ZERO
			lid_dragged.emit(route, d, _lid_pos)
			return
		ROUTE_FEED:
			if gestures.fingers.size() == 1:
				feed_dragged.emit(delta_pt, _lid_pos)
			return
		ROUTE_NONE:
			return
	if not _turns_jar():
		return
	# §18.7: the horizontal part turns the jar (World, JarHold); the yaw stays where it is.
	jar_turned.emit(delta_pt.x)
	_frame_dturn += delta_pt.x
	var dpitch: float = delta_pt.y * PITCH_PER_PT
	pitch = _banded(pitch, dpitch, PITCH_MIN, PITCH_MAX, PITCH_BAND)
	_frame_dpitch += dpitch


func _on_pinched(scale: float, center_pt: Vector2) -> void:
	if route == ROUTE_HELD and held_mode:
		_held_zoom_at(scale, center_pt / maxf(_pt_per_unit(), 0.0001), true)
		return
	if focus_target != &"" or route != ROUTE_ORBIT or held_mode or _hold_move or feed_mode:
		return
	_zoom_by(scale, true)


func _on_panned(delta_pt: Vector2) -> void:
	if route == ROUTE_HELD and held_mode:
		_held_pan(delta_pt)


func _zoom_by(scale: float, held: bool) -> void:
	var lo: float = 1.0
	var hi: float = ZOOM_MAX
	var band_lo: float = lo / (1.0 + ZOOM_BAND) if held else lo
	var band_hi: float = hi * (1.0 + ZOOM_BAND) if held else hi
	var z: float = zoom * scale
	if z > hi:
		z = hi + (z - hi) * 0.5
	elif z < lo:
		z = lo - (lo - z) * 0.5
	zoom = clampf(z, band_lo, band_hi)
	var at_limit: bool = zoom >= hi or zoom <= lo
	if at_limit and not _zoom_at_limit:
		zoom_limit_reached.emit()
		# OD-30: the view never vibrates. The tick goes through Bus.feedback (sound here, pulse in Session).
		var bus: Node = get_node_or_null(^"/root/Bus")
		if bus != null:
			bus.emit_signal(&"feedback", &"tick")
	_zoom_at_limit = at_limit


func _on_tapped(pos_pt: Vector2) -> void:
	tapped.emit(pos_pt / maxf(_pt_per_unit(), 0.0001))


## World decides what a double tap does (architecture §15.2): lift, put back, or go_home(true).
func _on_double_tapped(first_pt: Vector2, second_pt: Vector2) -> void:
	var u: float = maxf(_pt_per_unit(), 0.0001)
	double_tapped.emit(first_pt / u, second_pt / u)


## Into the held framing (§15.5) over `seconds` (the lift's time left; 0 is a cut World plays): the home
## yaw and pitch, 1x, the target on the held jar's center. A reversed set-down calls it again.
func enter_held(center: Vector3, seconds: float) -> void:
	held_mode = true
	focus_target = &""
	_free_pose = null
	_nudge_from = -1.0
	held_focus = Vector3.INF
	_hold_move = seconds > 0.0
	_move_to(Pose.new(HOME_YAW, HOME_PITCH, 1.0, center), seconds, Ease.IN_OUT_SINE)
	_update_caps()


## Back to the counter's home pose over `seconds` (the set-down's time; 0 snaps). The zoom eases to 1x
## on the way, and the old orbit pose isn't restored (ux §23.2).
func exit_held(seconds: float) -> void:
	held_mode = false
	held_focus = Vector3.INF
	_hold_move = seconds > 0.0
	_move_to(home_pose(), seconds, Ease.IN_OUT_SINE)
	_update_caps()


## Where the held jar stands (its origin, rig space), and whether its lid is off (pitch up to +60).
func set_held_jar(origin: Vector3, lid_off: bool) -> void:
	held_origin = origin
	held_lid_off = lid_off


func held_center() -> Vector3:
	return held_origin + JAR_CENTER


func held_pitch_max() -> float:
	return HELD_PITCH_MAX_LID_OFF if held_lid_off else HELD_PITCH_MAX


## The look point (ux §23.3): a single tap's hit on the held jar. Past HELD_RECENTER_FROM the view eases
## to center it over HELD_RECENTER_S at the same distance. Closer and Farther step toward it.
func set_held_focus(point: Vector3) -> void:
	if not held_mode or not point.is_finite():
		return
	held_focus = point
	if zoom > HELD_RECENTER_FROM and not _hold_move:
		var t: Vector3 = _clamped_to_jar(point)
		_move_to(Pose.new(yaw, pitch, zoom, t), 0.0 if reduce_motion else HELD_RECENTER_S, Ease.IN_OUT_SINE)
		if reduce_motion:
			cut.emit(CUT_S)


## The hold bar's Closer (true) and Farther (false): x1.5 toward the look point (or the target), within
## 1x to 3x and CLOSE_M, eased over HELD_ZOOM_STEP_S. Reduce motion: a cut. Returns false at a limit.
func held_zoom_step(zoom_in: bool) -> bool:
	if not held_mode or _hold_move:
		return false
	var p: Vector3 = held_focus if held_focus.is_finite() else target
	var z: float
	if zoom_in:
		z = minf(minf(zoom * HELD_ZOOM_STEP, HELD_ZOOM_MAX), _max_zoom_toward(p))
	else:
		z = maxf(zoom / HELD_ZOOM_STEP, 1.0)
	if absf(z - zoom) < 1e-4:
		return false
	var t: Vector3 = _zoomed_target(p, z)
	_move_to(Pose.new(yaw, pitch, z, t), 0.0 if reduce_motion else HELD_ZOOM_STEP_S, Ease.IN_OUT_SINE)
	if reduce_motion:
		cut.emit(CUT_S)
	_update_caps()
	return true


## Whether Closer and Farther can act (D-099). Read from the zoom and CLOSE_M only, so the answer during
## the lift is already the one at held (1x: Closer yes, Farther no).
func can_zoom_in() -> bool:
	if not held_mode:
		return false
	var p: Vector3 = held_focus if held_focus.is_finite() else target
	return zoom < HELD_ZOOM_MAX - 1e-3 and _max_zoom_toward(p) > zoom + 1e-3


func can_zoom_out() -> bool:
	return held_mode and zoom > 1.0 + 1e-3


## Emits held_zoom_changed when Closer's or Farther's answer changes. Only recomputed when the pose moved.
func _update_caps() -> void:
	var key: Array = [held_mode, zoom, target, yaw, pitch, frame_dist, held_origin, held_focus]
	if key == _caps_key:
		return
	_caps_key = key
	var caps := Vector2i(1 if can_zoom_in() else 0, 1 if can_zoom_out() else 0)
	if caps == _caps:
		return
	_caps = caps
	held_zoom_changed.emit(caps.x == 1, caps.y == 1)


## One finger while held: the horizontal part turns the jar (World feeds JarHold), the vertical part
## pitches the camera around the held jar, both at once like the orbit.
func _held_drag(delta_pt: Vector2) -> void:
	jar_turned.emit(delta_pt.x)
	_frame_dturn += delta_pt.x
	if _hold_move:
		return
	pitch = _banded(pitch, delta_pt.y * PITCH_PER_PT, HELD_PITCH_MIN, held_pitch_max(), PITCH_BAND)
	_enforce_close()


## Zoom toward a point (§15.5): P is the jar point under `pos_vp` (point_picker), or the target when it
## misses. The camera moves along the line through P with its orientation fixed, so P stays put on screen.
## `banded` (a pinch) gives the 8% rubber band past 1x and 3x; the wheel and trackpad clamp.
func _held_zoom_at(scale: float, pos_vp: Vector2, banded: bool) -> void:
	if not held_mode or _hold_move or scale <= 0.0:
		return
	var p: Vector3 = target
	if point_picker.is_valid():
		var hit: Vector3 = point_picker.call(pos_vp) as Vector3
		if hit.is_finite():
			p = hit
	var lo: float = 1.0
	var hi: float = HELD_ZOOM_MAX
	var z: float = zoom * scale
	if banded:
		if z > hi:
			z = hi + (z - hi) * 0.5
		elif z < lo:
			z = lo - (lo - z) * 0.5
		z = clampf(z, lo / (1.0 + ZOOM_BAND), hi * (1.0 + ZOOM_BAND))
	else:
		z = clampf(z, lo, hi)
	# CLOSE_M is a hard stop, never banded: the glass must not fill the lens.
	var close_z: float = _max_zoom_toward(p)
	var at_close: bool = scale > 1.0 and z >= close_z
	if z > zoom:
		z = minf(z, maxf(close_z, zoom))
	if absf(z - zoom) > 1e-6:
		target = _zoomed_target(p, z)
		zoom = z
	var at_limit: bool = zoom >= hi or zoom <= lo or at_close
	if at_limit and not _zoom_at_limit:
		zoom_limit_reached.emit()
		var bus: Node = get_node_or_null(^"/root/Bus")
		if bus != null:
			bus.emit_signal(&"feedback", &"tick")
	_zoom_at_limit = at_limit
	_update_caps()


## The target after zooming from `zoom` to `z` about P: T' = P + (T - P) d'/d. Zooming out also pulls
## the target back toward the jar's center, all the way at 1x, so 1x is always the held framing.
func _zoomed_target(p: Vector3, z: float) -> Vector3:
	var t: Vector3 = p + (target - p) * (zoom / maxf(z, 1e-4))
	if z < zoom:
		var c: Vector3 = held_center()
		var f: float = clampf((z - 1.0) / maxf(zoom - 1.0, 1e-6), 0.0, 1.0) if zoom > 1.0 else 0.0
		t = c + (t - c) * f
	return _clamped_to_jar(t)


## Two fingers' midpoint moves the target in the camera's plane, so a point at the target's depth stays
## under the fingers. The whole frustum height (KEEP_HEIGHT) spans the screen height, so meters per pt
## use the screen height, not the region's. The target stays inside the held jar's box.
func _held_pan(delta_pt: Vector2) -> void:
	if not held_mode or _hold_move or _screen_h_pt <= 1.0:
		return
	var m_per_pt: float = distance() * 2.0 * tan(deg_to_rad(fov_deg) * 0.5) * frame_scale / _screen_h_pt
	var b: Basis = camera.transform.basis
	target = _clamped_to_jar(target - (b.x * delta_pt.x - b.y * delta_pt.y) * m_per_pt)
	_enforce_close()


## A point clamped into the held jar's box: inside the glass radius, between its foot and the lid's top.
func _clamped_to_jar(p: Vector3) -> Vector3:
	var q: Vector3 = p - held_origin
	var r := Vector2(q.x, q.z)
	if r.length() > HELD_JAR_R_M:
		r = r.normalized() * HELD_JAR_R_M
	return held_origin + Vector3(r.x, clampf(q.y, 0.0, HELD_JAR_TOP_M), r.y)


## The distance from a point to the held jar's outside: the glass cylinder with the lid on (0 inside).
func close_distance(p: Vector3) -> float:
	var q: Vector3 = p - held_origin
	var dr: float = maxf(Vector2(q.x, q.z).length() - HELD_JAR_R_M, 0.0)
	var dy: float = maxf(maxf(-q.y, q.y - HELD_JAR_TOP_M), 0.0)
	return sqrt(dr * dr + dy * dy)


## The world ray through a viewport point: from the camera (ray_origin) along ray_normal. Camera3D's own
## project_ray_normal ignores the frame shift's frustum offset in Godot 4.7.2: its ray lands frame_shift x
## the viewport height off, 34.5 pt on the 17e home frame. This unprojects through the camera's projection.
func ray_normal(pos_vp: Vector2) -> Vector3:
	var size: Vector2 = camera.get_viewport().get_visible_rect().size
	var ndc := Vector4(pos_vp.x / maxf(size.x, 1.0) * 2.0 - 1.0, 1.0 - pos_vp.y / maxf(size.y, 1.0) * 2.0, -1.0, 1.0)
	var p: Vector4 = camera.get_camera_projection().inverse() * ndc
	var local := Vector3(p.x, p.y, p.z) / p.w
	return (camera.global_transform.basis * local).normalized()


func ray_origin(_pos_vp: Vector2) -> Vector3:
	return camera.global_transform.origin


## The camera's position for the current pose.
func camera_position() -> Vector3:
	return _orbit_position(yaw, pitch, distance(), target)


## The highest zoom toward P that keeps the camera CLOSE_M from the jar. The jar is convex and P is on or
## in it, so along the line from P out through the camera the distance only grows: a bisection finds it.
func _max_zoom_toward(p: Vector3) -> float:
	var c: Vector3 = camera_position()
	if close_distance(c) < CLOSE_M:
		return zoom
	var lo: float = 0.0
	var hi: float = 1.0
	for i: int in 24:
		var mid: float = (lo + hi) * 0.5
		if close_distance(p + (c - p) * mid) >= CLOSE_M:
			hi = mid
		else:
			lo = mid
	return zoom / maxf(hi, 1e-4)


## Pushes the camera back along its view ray (the target stays) until it is CLOSE_M from the jar. A pitch,
## a pan or a reframe can bring it closer than the zoom left it.
func _enforce_close() -> void:
	if not held_mode:
		return
	var c: Vector3 = camera_position()
	if close_distance(c) >= CLOSE_M - 1e-6:
		return
	var dir: Vector3 = (c - target).normalized()
	var lo: float = distance()
	var hi: float = lo + 1.0
	for i: int in 24:
		var mid: float = (lo + hi) * 0.5
		if close_distance(target + dir * mid) >= CLOSE_M:
			hi = mid
		else:
			lo = mid
	zoom = frame_dist / hi


## A drag past a limit meets resistance that grows to a hard stop at limit + band.
static func _banded(value: float, delta: float, lo: float, hi: float, band: float) -> float:
	var v: float = value + delta
	if delta > 0.0 and value > hi:
		v = value + delta * clampf(1.0 - (value - hi) / band, 0.0, 1.0)
	elif delta < 0.0 and value < lo:
		v = value + delta * clampf(1.0 - (lo - value) / band, 0.0, 1.0)
	return clampf(v, lo - band, hi + band)


func _process(delta: float) -> void:
	if camera == null:
		return
	if _press_unclaimed:
		# A press a Control took (a STOP button): it breaks a double tap in progress (ux §23.2).
		_press_unclaimed = false
		gestures.break_pair()
	var dragging: bool = gestures.fingers.size() == 1
	var dt: float = maxf(delta, 0.001)
	if dragging and route == ROUTE_HELD:
		_turn_vel_pt_s = lerpf(_turn_vel_pt_s, _frame_dturn / dt, 0.5)
	elif dragging and route == ROUTE_ORBIT:
		_turn_vel_pt_s = lerpf(_turn_vel_pt_s, _frame_dturn / dt, 0.5)
		pitch_velocity = lerpf(pitch_velocity, _frame_dpitch / dt, 0.5)
	elif not gestures.active():
		_coast(delta)
	_frame_dpitch = 0.0
	_frame_dturn = 0.0
	_animate(delta)
	_idle(delta)
	if _shift_t < 1.0:
		_shift_t = minf(_shift_t + delta / REFRAME_S, 1.0)
		if _shift_t > 1.0 - 1e-6:
			_finish_reframe()
		else:
			var k: float = 1.0 - pow(1.0 - _shift_t, 3.0)
			frame_shift = lerpf(_shift_from, _region_shift, k)
			frame_dist = lerpf(_dist_from, home_dist, k)
			frame_scale = lerpf(_scale_from, _region_scale, k)
	if held_mode:
		_enforce_close()
		_update_caps()
	apply_pose()


## Inertia after release, then settle back inside the limits. Held: no inertia, only the settle.
func _coast(delta: float) -> void:
	if held_mode:
		stop_inertia()
		if _anim_t < 0.0:
			var kh: float = 1.0 - exp(-SETTLE_RATE * delta)
			if pitch > held_pitch_max() or pitch < HELD_PITCH_MIN:
				pitch = _settle(pitch, HELD_PITCH_MIN, held_pitch_max(), kh)
			if zoom > HELD_ZOOM_MAX or zoom < 1.0:
				var z: float = _settle(zoom, 1.0, HELD_ZOOM_MAX, kh)
				if zoom < 1.0:
					# Back to 1x is back to the held framing: the target eases to the jar's center with it.
					var c: Vector3 = held_center()
					var f: float = clampf((1.0 - z) / maxf(1.0 - zoom, 1e-6), 0.0, 1.0)
					target = c + (target - c) * f
				zoom = z
		return
	if reduce_motion or feed_mode:
		stop_inertia()
	if feed_mode:
		return
	var moving: bool = pitch_velocity != 0.0
	pitch += pitch_velocity * delta
	var decay: float = exp(-delta / INERTIA_TAU)
	pitch_velocity *= decay
	if absf(pitch_velocity) < 0.05:
		pitch_velocity = 0.0
	if focus_target == &"" and _anim_t < 0.0:
		var k: float = 1.0 - exp(-SETTLE_RATE * delta)
		if pitch > PITCH_MAX or pitch < PITCH_MIN:
			pitch_velocity = 0.0
			pitch = _settle(pitch, PITCH_MIN, PITCH_MAX, k)
		if zoom > ZOOM_MAX or zoom < 1.0:
			zoom = _settle(zoom, 1.0, ZOOM_MAX, k)
	if moving and pitch_velocity == 0.0:
		_set_interacting(false)


## One spring step back inside [lo, hi], snapping the last hair so it ends exactly on the limit.
static func _settle(value: float, lo: float, hi: float, k: float) -> float:
	var inside: float = clampf(value, lo, hi)
	var v: float = lerpf(value, inside, k)
	return inside if absf(v - inside) < 1e-3 else v


func _idle(delta: float) -> void:
	if gestures.active() or focus_target != &"" or _anim_t >= 0.0 or reduce_motion or held_mode or _hold_move \
			or feed_mode:
		_idle_s = 0.0
		return
	_idle_s += delta
	if _idle_s >= IDLE_S:
		_idle_s = 0.0
		var at_home: bool = absf(yaw - HOME_YAW) < 0.1 and absf(pitch - HOME_PITCH) < 0.1 and absf(zoom - 1.0) < 0.001
		if not at_home:
			_move_to(home_pose(), IDLE_RETURN_S, Ease.IN_OUT_SINE)


func _move_to(pose: Pose, seconds: float, ease_kind: int) -> void:
	stop_inertia()
	_then = null
	if seconds <= 0.0:
		yaw = pose.yaw
		pitch = pose.pitch
		zoom = pose.zoom
		target = pose.target
		_anim_t = -1.0
		_hold_move = false
		apply_pose()
		return
	_anim_from = current_pose()
	_anim_to = pose
	_anim_s = seconds
	_anim_ease = ease_kind
	_anim_t = 0.0


func _animate(delta: float) -> void:
	if _anim_t < 0.0:
		return
	_anim_t = minf(_anim_t + delta / _anim_s, 1.0)
	# N frames of s/N add up to a hair under 1.0 in floats; finish on that frame, not one later.
	if _anim_t > 1.0 - 1e-6:
		_anim_t = 1.0
	var x: float = _anim_t
	var k: float
	match _anim_ease:
		Ease.IN_OUT_CUBIC:
			k = 4.0 * x * x * x if x < 0.5 else 1.0 - pow(-2.0 * x + 2.0, 3.0) * 0.5
		Ease.IN_OUT_SINE:
			k = -(cos(PI * x) - 1.0) * 0.5
		_:
			k = 1.0 - pow(1.0 - x, 3.0)
	yaw = lerpf(_anim_from.yaw, _anim_to.yaw, k)
	pitch = lerpf(_anim_from.pitch, _anim_to.pitch, k)
	zoom = lerpf(_anim_from.zoom, _anim_to.zoom, k)
	target = _anim_from.target.lerp(_anim_to.target, k)
	if _anim_t >= 1.0:
		_anim_t = -1.0
		_hold_move = false
		if _then != null:
			_move_to(_then, _then_s, Ease.IN_OUT_SINE)


func is_animating() -> bool:
	return _anim_t >= 0.0


# ------------------------------------------------------------------ 6C, the hand feed

## Into or out of the hand feed's camera. Out leaves the pose where it is: World sends it home.
func set_feed_mode(on: bool) -> void:
	feed_mode = on
	stop_inertia()
	_idle_s = 0.0
	if on:
		focus_target = &""
		_free_pose = null
		_nudge_from = -1.0


## A step's framing over `seconds` (ux §24.2: FEED_STEP_S, the entry FEED_ENTRY_S), cubic in and out. A press
## doesn't stop it. 0 cuts.
func feed_frame(pose: Pose, seconds: float) -> void:
	_hold_move = seconds > 0.0
	_move_to(pose, seconds, Ease.IN_OUT_CUBIC)


func apply_pose() -> void:
	if camera == null:
		return
	var pos: Vector3 = _orbit_position(yaw, pitch, distance(), target)
	var up: Vector3 = Vector3.UP if absf(pitch) < 89.0 else Vector3.FORWARD
	camera.look_at_from_position(pos, target, up)
	camera.size = 2.0 * NEAR * tan(deg_to_rad(fov_deg) * 0.5) * frame_scale
	camera.frustum_offset = Vector2(0.0, -frame_shift * camera.size)


func _set_interacting(on: bool) -> void:
	if on == _interacting:
		return
	_interacting = on
	var bus: Node = get_node_or_null(^"/root/Bus")
	if bus == null:
		return
	if on:
		bus.emit_signal(&"interaction_started")
	else:
		bus.emit_signal(&"interaction_ended")
