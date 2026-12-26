class_name HandFeedView
extends Node3D
## The 6D counter's 3D side (D-115, D-116; architecture §17.5 and §17.7, ux §25.3, §25.4 and §25.11, art §24.6):
## the props on the counter, the jar on the scale, the scale's reading, the touch classification (FeedTouch), each
## hand gesture's motion and its ops, and the stir view.
##
## Read only: the draft is T3's JarDraft. A gesture sends op(op, amount) each frame it flows (World forwards it as
## Bus.feed_op), and T3 answers with Bus.feed_draft_changed (update()). Grams that moved with no gesture of ours
## (the counter bar, "Do it for me") move the same prop the same way: update() finds the prop from what changed,
## and prop_lead_s() lets T3 start that prop's approach before its first gram.
##
## World owns the jar's transform, the lid and the camera's region. It reads lift_m(), tip_deg(), band_level_m()
## and shown_visuals() here, routes every press during the feed here (press_target, on_pressed ...), forwards
## the signals below to Bus, and drives the lid from lid_dragged and lid_released.

## A gesture's op (JarDraft.OPS): grams for pour_out, pour_flour and pour_water, circles for stir, 0..1 for band.
signal op(op: StringName, amount: float)
## A bag's hold started (before its first pour_flour).
signal bag_picked(flour_id: StringName)
## True once when a press turns manual, before that gesture's first op; false when it ends.
signal manual(active: bool)
## A press that made no gesture (ux §25.4): target as in FeedTouch, at in viewport units.
signal tapped(target: StringName, at: Vector2)
## A haptic moment for Bus.feedback: feed_hold, feed_tick, feed_bound, stir_circle, stir_done, lid_bump.
signal feedback(moment: StringName)
## The lid's own gestures during the feed: World twists or carries it (OrbitCamera.ROUTE_LID_TWIST or _CARRY).
signal lid_dragged(route: StringName, delta_pt: Vector2, pos: Vector2)
signal lid_released(route: StringName, pos: Vector2)

# --- The 6D times audio-direction §11.5 reads (verify_audio.py finds them here).
## A bag or the jug tips to pour over this, overlapping the arc's last TIP_OVERLAP_S (SINE EASE_OUT).
const TIP_S: float = 0.18
## The spoon's way out on release: the scrape down the glass, then back to its spot (ux §25.11).
const SPOON_OUT_S: float = 0.6

## The jar on the scale (art §24.4). The entry lifts it LIFT_HIGH_M first, then sets it down on the scale.
const SCALE_H_M: float = 0.020
const LIFT_HIGH_M: float = 0.030
## The camera, home to the counter view and back (ux §25.11).
const ENTRY_S: float = 0.7
const EXIT_S: float = 0.6
## The counter view (ux §25.3): the jar on its scale fills this share of the free region's height,
const COUNTER_FRAC: float = 0.40
## but is never shorter than this (QA-P6-46's smaller regions, art §24.6.4 at 74c493b): on the SE 3's 351 pt
## region it is 45.6%, so every prop keeps rule 2's 60 pt. The Pro Max's 564 pt region stays at 40%.
const COUNTER_MIN_PT: float = 160.0
const COUNTER_YAW: float = -12.0
const COUNTER_PITCH: float = 30.0
## The stir view (D-114): the 6C Stir framing, entered and left over STIR_VIEW_S; the return waits STIR_BACK_S.
const STIR_PITCH: float = 45.0
const STIR_VIEW_S: float = 0.45
const STIR_BACK_S: float = 0.3

## Entry (ux §25.11): the jar up in 250 ms, the scale in from 50 ms over 350 ms, the jar down on it from 300 ms
## over 250 ms, the props in from 100 ms, 450 ms each and 40 ms apart, the display on at 550 ms over 150 ms.
const ENTRY_UP_S: float = 0.25
const ENTRY_SCALE_AT_S: float = 0.05
const ENTRY_SCALE_S: float = 0.35
const ENTRY_DOWN_AT_S: float = 0.30
const ENTRY_DOWN_S: float = 0.25
const ENTRY_PROPS_AT_S: float = 0.10
const PROP_SLIDE_S: float = 0.45
const PROP_GAP_S: float = 0.04
const DISPLAY_AT_S: float = 0.55
const DISPLAY_FADE_S: float = 0.15
## Exit: the props out in 400 ms in reverse order, the jar up, the scale out and the jar down in 450 ms.
const EXIT_PROP_S: float = 0.40
const EXIT_JAR_S: float = 0.45
## How far a prop slides in from, away from the jar (about out of frame).
const SLIDE_M: float = 0.12

## Bag and jug arcs (ux §25.11): max(ARC_MIN_S, ARC_S_PER_M x path) on the trapezoid, ARC_H_M above the line.
const ARC_MIN_S: float = 0.35
const ARC_S_PER_M: float = 1.2
const ARC_H_M: float = 0.060
const TIP_OVERLAP_S: float = 0.10
const TIP_BACK_S: float = 0.15
## Pour streams land this far inside the jar's glass and the bowl's rim (PourStreams.aim(), art §25.1).
const STREAM_GLASS_GAP_M: float = 0.012
const STREAM_BOWL_GAP_M: float = 0.022
## The discard lands on the bowl's floor while the bowl is empty (its inner floor, about this high).
const BOWL_FLOOR_M: float = 0.006
## The pour pose (art §24.6.5): the lip 10 mm inside the mouth's inner edge and 10 mm above the rim.
const MOUTH_R_M: float = 0.034
const LIP_IN_M: float = 0.010
const LIP_UP_M: float = 0.010
const BAG_TIP_DEG: float = 110.0
const JUG_TIP_DEG: float = 55.0
## At a limit the bag or jug tips back this much and hovers (ux §25.8).
const FULL_BACK_DEG: float = 10.0
## With the lid on a bag or the jug stops this far along its arc, beside the lid, and bumps it.
const HOVER_U: float = 0.7
## The hold ramp (ux §25.4): 10 g/s for the first second of flow, then 30 g/s.
const RATE_START_G_S: float = 10.0
const RATE_FAST_G_S: float = 30.0
const RAMP_S: float = 1.0
## Limits (ux §25.11): the rate eases to LIMIT_RATE_G_S over the last LIMIT_EASE_G (SCRAPE_EASE_G at the scrape).
const LIMIT_RATE_G_S: float = 3.0
const LIMIT_EASE_G: float = 10.0
const SCRAPE_EASE_G: float = 5.0
const TICK_G: float = 5.0
## Below this the controls' grams show no stream (a lead with no grams yet).
const REMOTE_MIN_G_S: float = 0.5

## The jar's tip (ux §25.4): 0.3 degrees per pt toward the bowl, flowing past TIP_FLOW_DEG.
const TIP_DEG_PER_PT: float = 0.3
const TIP_MAX_DEG: float = 35.0
const TIP_FLOW_DEG: float = 12.0
const TIP_RATE_MIN_G_S: float = 5.0
const TIP_RATE_MAX_G_S: float = 40.0
const RIGHT_S: float = 0.3
## Hooch runs off first, the whole layer; the jar keeps its tip this long at most after a release mid-layer.
const HOOCH_KEEP_S: float = 0.6
const BAND_EASE_S: float = 0.3

## Finger-following and the level (ux §25.11 rules 6 and 7).
const FINGER_SMOOTH_S: float = 0.05
const RATE_SMOOTH_S: float = 0.08
## Grams that keep coming from the controls keep a prop at the mouth; this long without any sends it back.
const REMOTE_QUIET_S: float = 0.3
## The controls' stir: one circle per 0.75 s while the spoon is in (ux §25.6).
const REMOTE_CIRCLE_S: float = 0.75

## The spoon: in over SPOON_IN_S at least, its bowl STIR_R_M off the axis, leaning SPOON_LEAN (art §24.6.8).
const SPOON_IN_S: float = 0.35
const STIR_R_M: float = 0.017
const SPOON_LEAN: float = 0.10
## The scrape on the way out (audio-direction §11.2): the spoon meets the glass at SCRAPE_WALL_S (feed_scrape
## starts), climbs it and leaves over the rim at SCRAPE_RIM_S (the file's rim touch, 0.3 s into it), then goes home
## by SPOON_OUT_S. Its bowl keeps SCRAPE_GAP_M from the glass's inner face.
const SCRAPE_WALL_S: float = 0.06
const SCRAPE_RIM_S: float = 0.36
const SCRAPE_GAP_M: float = 0.012
## One circle of the finger's path is 360 degrees of its turning (ux §25.4). Shorter moves don't count.
const TURN_MIN_PT: float = 2.0

## No prop moves more than this a frame at 60 fps (1.5 m/s, ux §25.11 rule 3; PERF-6D).
const PROP_STEP_MAX_MM: float = 25.0

const LABEL_FONT_SIZE: int = 48
## Art §24.4: the display's em.
const LABEL_EM_M: float = 0.01286
const LABEL_PIXEL_M: float = LABEL_EM_M / 48.0
## The display glass's width less its margins: a long reading shrinks to fit.
const LABEL_MAX_W_M: float = 0.040
const LABEL_COLOR: Color = Color("F1E7D6")
const FIGTREE_PATH: String = "res://assets/fonts/figtree/Figtree-Variable.ttf"
## Art §25.8.3: the container labels, `Label_*` meshes (paper, ink rule and icon) hidden in the GLB, one under each
## bag and the jug, so a carried prop takes its label along. Each gets a Label3D word, tr(text_key), placed and sized
## from its extras. If the feed's draw calls get tight, the words go first (the screen tags carry the names).
const CONTAINER_LABEL_PREFIX: String = "Label_"
const CONTAINER_LABEL_COUNT: int = 5

const FILL_BASE: Color = Color(0.93, 0.88, 0.78)
const HOOCH_COLOR: Color = Color(0.62, 0.52, 0.36)
const WATER_COLOR: Color = Color(0.80, 0.86, 0.88)

## The props that slide in, in entry order (the exit runs it backward).
const SLIDE_ORDER: Array[StringName] = [
	HandFeedProps.BOWL, HandFeedProps.BAG_WHITE_BREAD, HandFeedProps.BAG_WHOLE_WHEAT, HandFeedProps.BAG_RYE,
	HandFeedProps.BAG_SPELT, HandFeedProps.JUG, HandFeedProps.SPOON,
]
## prop_rect and pick ids to nodes (the jar, the lid and the band are World's).
const PROP_IDS: Dictionary[StringName, StringName] = {
	&"scale": HandFeedProps.SCALE, &"bowl": HandFeedProps.BOWL, &"jug": HandFeedProps.JUG,
	&"spoon": HandFeedProps.SPOON, &"bag_white_bread": HandFeedProps.BAG_WHITE_BREAD,
	&"bag_whole_wheat": HandFeedProps.BAG_WHOLE_WHEAT, &"bag_rye": HandFeedProps.BAG_RYE,
	&"bag_spelt": HandFeedProps.BAG_SPELT,
}

enum Spoon { REST, IN, STIR, OUT, HOVER }

var props: Node3D
var label: Label3D
## The container labels (art §25.8.3) and their words, built with the props.
var container_labels: Array[MeshInstance3D] = []
var label_words: Array[Label3D] = []
## The pour streams (art §25.1): water, flour, the starter and its hooch.
var streams: PourStreams
## Reduce motion: the streams drop their splash and their dust puff. World sets it.
var reduce_motion: bool = false:
	set(v):
		reduce_motion = v
		if streams != null:
			streams.reduce_motion = v
var material: ShaderMaterial
var audio: JarAudio
var rig: OrbitCamera
var floor_y: float = JarGeometry.FLOOR_Y_M
## The ms clock for the touch classifier (QA's seam, test-plan §3C.10).
var now_ms: Callable = Time.get_ticks_msec
## False in tests that step the frames themselves (step_frame).
var auto_process: bool = true
## The mouth is clear of the lid (World sets it each frame from JarLid). Pours and the spoon need it.
var lid_off: bool = false
## The lid hovers over the mouth for the close stir (architecture §17.5): the spoon may go in, nothing pours.
var lid_hover: bool = false
## The framing World worked out from the free region (counter_pose). Null until the first region.
var counter: OrbitCamera.Pose = null

## The draft and its visuals from the last Bus.feed_draft_changed.
var draft: JarDraft = null
var visuals: VisualParams = null
var active: bool = false
var ending: StringName = &""
var touch := FeedTouch.new()
## World sets it at each press, from its hit tests (FeedTouch's target ids).
var press_target: StringName = &""

var _clock: float = 0.0
## Seconds since begin() (the entry), and since end() (the exit), -1 when not running.
var _t_in: float = -1.0
var _t_out: float = -1.0
var _beeped: bool = false
var _rest: Dictionary[StringName, Transform3D] = {}
var _fill_table: Array = []
var _carries: Dictionary[StringName, Carry] = {}

## The values update() saw last (what moved since).
var _seen_kept: float = 0.0
var _seen_water: float = 0.0
var _seen_flours: Dictionary[StringName, float] = {}
var _seen_mixed: float = 1.0
var _seen_stirred: bool = false
var _seen_hooch: StringName = &""
var band_start_m: float = -1.0

## The shown, smoothed values (rule 7).
var _sm_level: float = 0.0
var _sm_flour: float = 0.0
var _sm_water: float = 0.0
var _sm_hooch: float = 0.0
var _sm_bowl: float = 0.0
var _smoothing: bool = false
var _shown_g: int = -1

## The gesture now down (manual) and its bookkeeping.
var _gesture: StringName = &""
var _gesture_g: float = 0.0
var _gesture_bound: bool = false
var _gesture_flowed: bool = false
var _gesture_bumped: bool = false
var _press_vp: Vector2 = Vector2.ZERO
var _last_vp: Vector2 = Vector2.ZERO
## A lid gesture's route, fixed at its start (OrbitCamera.ROUTE_LID_TWIST or _CARRY).
var _lid_gesture_route: StringName = &""

## The jar: the tip shown (degrees), the finger's goal, the release's right-itself move, the hooch run.
var _tip: float = 0.0
var _tip_vel: float = 0.0
var _tip_goal: float = 0.0
var _tip_at_press: float = 0.0
var _tip_dir: Vector2 = Vector2.LEFT
var _righting: float = -1.0
var _right_from: float = 0.0
var _jar_flow: float = 0.0
var _jar_remote_until: float = -1.0
var _jar_remote_g: float = 0.0
var _jar_remote_rate: float = 0.0
var _jar_owed_s: float = 0.0
var _hooch_left: float = -1.0
var _hooch_s: float = 0.0
var _hooch_from: float = 0.0
## The band: the finger's k (-1 when not moving it), the release's ease to the surface.
var _band_k: float = -1.0
var _band_at_press: float = 0.0
var _band_ease: float = -1.0
var _band_from: float = 0.0
var _pt_per_m: float = 1.0

## The stream: what pours and its smoothed rate. PourStreams keeps its tail falling after a stop.
var _stream_kind: StringName = &""
var _stream_rate: float = 0.0
## The fill's top at full scale, above its origin (the stream lands on the pile).
var _fill_top_m: float = 0.0
## The bowl's inner radius (its extras, art §24.4).
var _bowl_inner_r: float = 0.0578
var _loop: String = ""

## The spoon.
var _spoon: Spoon = Spoon.REST
var _spoon_t: float = 0.0
var _spoon_s: float = 0.0
var _spoon_from: Transform3D = Transform3D()
var _spoon_path: PackedVector3Array = PackedVector3Array()
var _spoon_angle: float = 0.0
var _spoon_angle_goal: float = 0.0
var _turned: float = 0.0
var _turn_last: Vector2 = Vector2.INF
var _turn_dir: Vector2 = Vector2.ZERO
var _circles_sent: float = 0.0
var _spoon_remote_until: float = -1.0
var _stir_view: bool = false
var _stir_back_in: float = -1.0
var _scrape_sounded: bool = true


## A bag or the jug: its arc from rest to the mouth (u 0 to 1), its tip about the pour lip, its stream.
class Carry:
	var node: StringName
	var flour: StringName = &""
	var op: StringName = JarDraft.OP_POUR_FLOUR
	var rest: Transform3D = Transform3D()
	## The pour lip (the jug's spout tip) in the prop's own space, at rest, and over the mouth.
	var lip_local: Vector3 = Vector3.ZERO
	var lip_rest: Vector3 = Vector3.ZERO
	var lip_mouth: Vector3 = Vector3.ZERO
	var tip_axis: Vector3 = Vector3.FORWARD
	## The lip's pour axis (the jug's spout, a bag's mouth) in the prop's own space.
	var face_local: Vector3 = Vector3.RIGHT
	var yaw_pour: float = 0.0
	var tip_max: float = BAG_TIP_DEG
	## The whole arc's time, max(ARC_MIN_S, ARC_S_PER_M x its length).
	var arc_s: float = ARC_MIN_S
	var u: float = 0.0
	var u_from: float = 0.0
	var u_to: float = 0.0
	var move_t: float = 0.0
	var move_s: float = 0.0
	var tip: float = 0.0
	var tip_from: float = 0.0
	var tip_to: float = 0.0
	var tip_t: float = 0.0
	var tip_s: float = 0.0
	var held: bool = false
	var remote_until: float = -1.0
	## The controls' grams since the last frame, and their smoothed rate.
	var remote_g: float = 0.0
	var remote_rate: float = 0.0
	## Stream still owed for grams that landed before the prop was pouring (a 1 g tap, a lead the controls
	## didn't ask for): it pours this long once it gets there, and its layer waits for it.
	var owed_s: float = 0.0
	var hover: bool = false
	var bumped: bool = false
	var full: bool = false
	## Seconds the stream has run this approach (the ramp), -1 while not flowing.
	var flow_t: float = -1.0
	var tipped_sound: bool = false

	func moving() -> bool:
		return u != u_to or tip != tip_to

	## Seconds left on the arc's move toward the mouth (0 once there, INF while going back).
	func arc_left_s() -> float:
		if u >= u_to:
			return 0.0 if u_to > 0.0 else INF
		return maxf(move_s - move_t, 0.0)


func _ready() -> void:
	name = "HandFeed"
	visible = false
	set_process(false)


## The props, the reading and the stream, built once at launch under the launch cover (ux §25.11 rule 8), so the
## first feed never builds a material mid-motion. World calls it; begin() calls it too if World didn't.
func build() -> void:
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
	for b: StringName in HandFeedProps.BAGS:
		_carries[b] = _make_carry(b)
	_carries[HandFeedProps.JUG] = _make_carry(HandFeedProps.JUG)
	_make_label()
	_make_container_labels()
	_make_stream()
	_pose_props()


func _make_carry(n: StringName) -> Carry:
	var c := Carry.new()
	c.node = n
	c.rest = _rest.get(n, Transform3D(Basis.IDENTITY, HandFeedProps.POS.get(n, Vector3.ZERO)))
	var face: Vector3
	var lip: Vector3
	if n == HandFeedProps.JUG:
		c.op = JarDraft.OP_POUR_WATER
		c.tip_max = JUG_TIP_DEG
		var spot: Node3D = HandFeedProps.find(props, HandFeedProps.SPOT_SPOUT)
		lip = spot.position if spot != null else HandFeedProps.POS[HandFeedProps.SPOT_SPOUT]
		face = HandFeedProps.SPOUT_DIR
	else:
		c.flour = HandFeedProps.bag_flour(n)
		var e: Dictionary = HandFeedProps.extras(HandFeedProps.find(props, n))
		if not e.has("pour_lip_m"):
			e = HandFeedProps.bag_extras(c.flour)
		lip = HandFeedProps.v3(e["pour_lip_m"])
		face = HandFeedProps.v3(e["mouth_w"])
	c.lip_rest = lip
	c.lip_local = c.rest.basis.inverse() * (lip - c.rest.origin)
	c.face_local = (c.rest.basis.inverse() * face).normalized()
	var out := Vector3(lip.x, 0.0, lip.z)
	out = out.normalized() if out.length() > 1e-4 else Vector3.RIGHT
	c.lip_mouth = Vector3(0.0, SCALE_H_M + JarGeometry.HEIGHT_M + LIP_UP_M, 0.0) + out * (MOUTH_R_M - LIP_IN_M)
	var f: Vector3 = -out
	var face_h := Vector3(face.x, 0.0, face.z).normalized()
	c.yaw_pour = Vector2(face_h.x, -face_h.z).angle_to(Vector2(f.x, -f.z))
	c.tip_axis = Vector3.UP.cross(f).normalized()
	c.arc_s = maxf(ARC_MIN_S, ARC_S_PER_M * arc_length(c.lip_rest, c.lip_mouth))
	return c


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
	label.visible = false
	props.add_child(label)


## Art §25.8.3's T2 switch: each label mesh takes the props' material with no shadow, and shows with the props (they
## all hide with this node). One Label3D word each, as its extras say.
func _make_container_labels() -> void:
	container_labels.clear()
	label_words.clear()
	for n: Node in props.find_children(CONTAINER_LABEL_PREFIX + "*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		mi.material_override = material
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visible = true
		container_labels.append(mi)
		var e: Dictionary = HandFeedProps.extras(mi)
		if e.has("text_key") and e.has("word_bottom_m"):
			var w: Label3D = make_label_word(e)
			mi.add_child(w)
			label_words.append(w)


## One container label's word from its extras (art §25.8.3): tr(text_key) in Figtree at the extras' weight, size and
## ink, turned to the panel, sized by pixel_size_rule and set on its baseline.
static func make_label_word(e: Dictionary) -> Label3D:
	var w := Label3D.new()
	w.name = "Word"
	var key: String = String(e.get("text_key", ""))
	w.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	w.text = TranslationServer.translate(key)
	var size: int = int(e.get("font_size", 64.0))
	w.font_size = size
	w.outline_size = 0
	w.modulate = Color(String(e.get("modulate", "#2B3A52")))
	w.shaded = true
	w.alpha_cut = Label3D.ALPHA_CUT_OPAQUE_PREPASS
	w.double_sided = false
	w.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	w.no_depth_test = false
	w.fixed_size = false
	w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var font: Font = ThemeDB.fallback_font
	var base: FontFile = load(String(e.get("font", FIGTREE_PATH))) as FontFile
	if base != null:
		var f := FontVariation.new()
		f.base_font = base
		f.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): int(e.get("font_weight", 500.0))}
		w.font = f
		font = f
	w.pixel_size = label_word_pixel_size(e, font.get_string_size(w.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x)
	w.rotation_degrees = Vector3(0.0, float(e.get("label3d_yaw_deg", 0.0)), 0.0)
	var cap: float = w.pixel_size * float(e.get("cap_em", 0.7)) * float(size)
	var lift: float = (font.get_ascent(size) - font.get_descent(size)) * 0.5 * w.pixel_size
	w.position = HandFeedProps.v3(e["word_bottom_m"]) + Vector3(0.0, float(e.get("baseline_cap_k", 0.31)) * cap + lift, 0.0)
	return w


## Art's pixel_size_rule: min(cap_max_m / (cap_em x font_size), inner_width_m / the word's width in px).
static func label_word_pixel_size(e: Dictionary, text_w_px: float) -> float:
	var size: float = float(e.get("font_size", 64.0))
	var by_cap: float = float(e.get("cap_max_m", 0.011)) / (float(e.get("cap_em", 0.7)) * size)
	if text_w_px <= 0.0:
		return by_cap
	return minf(by_cap, float(e.get("inner_width_m", 0.04)) / text_w_px)


## The pour streams, built once with the props (art §25.8.2: no mesh rebuilt per frame).
func _make_stream() -> void:
	streams = PourStreams.new()
	streams.reduce_motion = reduce_motion
	streams.set_hooch_color(HOOCH_COLOR)
	add_child(streams)
	var fill: MeshInstance3D = HandFeedProps.find(props, HandFeedProps.FILL) as MeshInstance3D
	_fill_top_m = fill.mesh.get_aabb().end.y if fill != null and fill.mesh != null else 0.0
	var bowl: Dictionary = HandFeedProps.extras(HandFeedProps.find(props, HandFeedProps.BOWL))
	_bowl_inner_r = float(bowl.get("inner_radius_m", _bowl_inner_r))


# ------------------------------------------------------------------ the feed's life (World calls these)

## The first Bus.feed_draft_changed: the props in, the jar onto the scale. `band_shown_m` is where the band was.
func begin(p_draft: JarDraft, p_visuals: VisualParams, band_shown_m: float) -> void:
	build()
	active = true
	ending = &""
	visible = true
	set_process(auto_process)
	_clock = 0.0
	_t_in = 0.0
	_t_out = -1.0
	_beeped = false
	band_start_m = band_shown_m
	_reset_motion()
	draft = p_draft
	visuals = p_visuals
	lid_off = p_draft != null and p_draft.lid_off
	_remember(p_draft)
	_snap_smoothing()
	_pose_props()
	_update_label(true)


## Every Bus.feed_draft_changed: the new draft and its visuals. What moved without a gesture of ours moves its prop.
func update(p_draft: JarDraft, p_visuals: VisualParams) -> void:
	if not active or p_draft == null:
		return
	draft = p_draft
	visuals = p_visuals
	var out_g: float = _seen_kept - p_draft.kept_g
	if out_g > 1e-6 and _gesture != JarDraft.OP_POUR_OUT:
		_jar_remote_until = maxf(_jar_remote_until, _clock + REMOTE_QUIET_S)
		_jar_remote_g += out_g
		if _jar_flow <= 0.0:
			_jar_owed_s = maxf(_jar_owed_s + out_g / RATE_FAST_G_S, JarAudio.POUR_TAP_S)
	if out_g > 1e-6 and _seen_hooch == JarDraft.HOOCH_ON_TOP and p_draft.hooch_state == JarDraft.HOOCH_POURED:
		_start_hooch_run()
	for id: StringName in p_draft.flours_g:
		var d: float = p_draft.flours_g[id] - _seen_flours.get(id, 0.0)
		var n: StringName = HandFeedProps.bag_node(id)
		if d > 1e-6 and _carries.has(n) and not _carries[n].held:
			_remote_carry(_carries[n], d)
	var dw: float = p_draft.water_g - _seen_water
	if dw > 1e-6 and _carries.has(HandFeedProps.JUG) and not _carries[HandFeedProps.JUG].held:
		_remote_carry(_carries[HandFeedProps.JUG], dw)
	var stirred_now: bool = p_draft.mixed_k() > _seen_mixed + 1e-6 or (p_draft.stirred and not _seen_stirred)
	if stirred_now and _gesture != JarDraft.OP_STIR:
		_spoon_go_in()
		var in_left: float = maxf(_spoon_s - _spoon_t, 0.0) if _spoon == Spoon.IN else 0.0
		_spoon_remote_until = maxf(_spoon_remote_until, _clock + in_left + REMOTE_CIRCLE_S)
	if _gesture == JarDraft.OP_STIR and _seen_mixed < 1.0 and p_draft.mixed_k() >= 1.0:
		feedback.emit(&"stir_done")
	_remember(p_draft)
	_smoothing = true
	_update_label(false)


func _remote_carry(c: Carry, g: float) -> void:
	c.hover = false
	c.full = false
	c.remote_g += g
	c.remote_until = maxf(c.remote_until, _clock + REMOTE_QUIET_S)
	if c.flow_t < 0.0:
		c.owed_s = maxf(c.owed_s + g / RATE_FAST_G_S, JarAudio.POUR_TAP_S)


## Bus.hand_feed_ended. `animated` plays the props out and the jar off the scale; else it's all gone at once (a
## cut covers it).
func end(p_ending: StringName, animated: bool) -> void:
	if not active:
		return
	if touch.manual:
		manual.emit(false)
	touch.cancel()
	_drop_all()
	active = false
	ending = p_ending
	_stop_stream(true)
	if audio != null:
		audio.stop_loops()
	if _stir_view:
		_stir_view = false
	_t_out = 0.0
	if not animated:
		_finish_exit()


## The app went to the background mid-feed: a gesture stops (no tap), the loops fade. The feed stays.
func interrupt() -> void:
	if touch.manual:
		_end_gesture(_last_vp)
		manual.emit(false)
	touch.cancel()
	_drop_all()
	_stop_stream(false)
	if audio != null:
		audio.stop_loops()


## Every prop lets go: no holds, no controls' leads, the jar rights itself, the spoon comes out.
func _drop_all() -> void:
	_gesture = &""
	for c: Carry in _carries.values():
		c.held = false
		c.remote_until = -1.0
		c.remote_g = 0.0
		c.owed_s = 0.0
		c.flow_t = -1.0
	_jar_remote_until = -1.0
	_jar_remote_g = 0.0
	_jar_owed_s = 0.0
	_hooch_left = -1.0
	_start_righting()
	_spoon_remote_until = -1.0
	if _spoon == Spoon.IN or _spoon == Spoon.STIR or _spoon == Spoon.HOVER:
		_spoon_go_out()
	_band_ease = -1.0
	_band_k = -1.0


## True from begin() until the props are out and the jar is off the scale.
func showing() -> bool:
	return active or _t_out >= 0.0


## Props or the jar still moving on their own (World's is_busy; the feed holds the frame cap anyway).
func is_animating() -> bool:
	if not showing():
		return false
	if _t_out >= 0.0 or _t_in < ENTRY_PROPS_AT_S + PROP_SLIDE_S + PROP_GAP_S * SLIDE_ORDER.size():
		return true
	if _tip > 0.0 or _righting >= 0.0 or _band_ease >= 0.0 or _spoon != Spoon.REST or _smoothing \
			or (streams != null and streams.busy()):
		return true
	for c: Carry in _carries.values():
		if c.moving() or c.u > 0.0:
			return true
	return false


func _reset_motion() -> void:
	touch.cancel()
	_gesture = &""
	_tip = 0.0
	_tip_vel = 0.0
	_tip_goal = 0.0
	_righting = -1.0
	_jar_flow = 0.0
	_jar_remote_until = -1.0
	_jar_remote_g = 0.0
	_jar_remote_rate = 0.0
	_jar_owed_s = 0.0
	_hooch_left = -1.0
	_band_k = -1.0
	_band_ease = -1.0
	_stream_kind = &""
	_stream_rate = 0.0
	if streams != null:
		streams.cut()
	_loop = ""
	_spoon = Spoon.REST
	_spoon_angle = 0.0
	_spoon_angle_goal = 0.0
	_spoon_remote_until = -1.0
	_stir_view = false
	_stir_back_in = -1.0
	_scrape_sounded = true
	_shown_g = -1
	for c: Carry in _carries.values():
		c.u = 0.0
		c.u_from = 0.0
		c.u_to = 0.0
		c.tip = 0.0
		c.tip_to = 0.0
		c.held = false
		c.remote_until = -1.0
		c.remote_g = 0.0
		c.remote_rate = 0.0
		c.owed_s = 0.0
		c.flow_t = -1.0
		c.full = false
		c.hover = false
		c.tipped_sound = false


func _remember(d: JarDraft) -> void:
	if d == null:
		return
	_seen_kept = d.kept_g
	_seen_water = d.water_g
	_seen_flours = d.flours_g.duplicate()
	_seen_mixed = d.mixed_k()
	_seen_stirred = d.stirred
	_seen_hooch = d.hooch_state


# ------------------------------------------------------------------ what World reads

## The jar's lift onto the scale (World adds it to the jar's height).
func lift_m() -> float:
	if _t_out >= 0.0:
		if _t_out < EXIT_JAR_S * 0.65:
			return SCALE_H_M + (LIFT_HIGH_M - SCALE_H_M) * _sine_out(_t_out / (EXIT_JAR_S * 0.35))
		return lerpf(LIFT_HIGH_M, 0.0, _cubic_in_out((_t_out - EXIT_JAR_S * 0.65) / (EXIT_JAR_S * 0.35)))
	if _t_in < 0.0:
		return 0.0
	if _t_in < ENTRY_DOWN_AT_S:
		return LIFT_HIGH_M * _sine_out(_t_in / ENTRY_UP_S)
	return lerpf(LIFT_HIGH_M, SCALE_H_M, _cubic_out((_t_in - ENTRY_DOWN_AT_S) / ENTRY_DOWN_S))


## The jar's tip in degrees about +Z through Spot_Tip_Pivot (World composes it).
func tip_deg() -> float:
	return _tip


func tip_pivot() -> Vector3:
	var spot: Node3D = HandFeedProps.find(props, HandFeedProps.SPOT_TIP_PIVOT) if props != null else null
	var p: Vector3 = spot.position if spot != null else HandFeedProps.POS[HandFeedProps.SPOT_TIP_PIVOT]
	# The pivot is on the scale: it rises with the jar.
	return p + Vector3(0.0, lift_m() - SCALE_H_M, 0.0)


## Where the band shows above the floor during a feed (World passes it to JarView), -1 for the visuals' own level.
func band_level_m() -> float:
	if _band_k >= 0.0:
		return _band_k * VisualMapper.LEVEL_M_MAX
	if draft != null and draft.band_k >= 0.0:
		return draft.band_k * VisualMapper.LEVEL_M_MAX
	return band_start_m


## The band's level k where the starter's surface shows now (the release's goal).
func surface_k() -> float:
	return clampf(_sm_level / VisualMapper.LEVEL_M_MAX, 0.0, 1.0)


## The whole grams the scale's display shows now.
func display_g() -> int:
	return _shown_g


## The draft's visuals with the level, the loose layers and the hooch smoothed (ux §25.11 rule 7). World shows
## these during the feed.
func shown_visuals(v: VisualParams) -> VisualParams:
	if v == null or not active:
		return v
	var s: VisualParams = v.copy()
	s.level_m = _sm_level
	s.feed_flour_m = _sm_flour
	s.feed_water_m = _sm_water
	s.hooch_depth = _sm_hooch
	# Phase 8: surface_m and hooch_m ease with the level and the hooch they come from (exact once the ease lands).
	# With nothing to scale by, 0 hands the shader back to level_m x rise and 6C's hooch share.
	s.surface_m = v.surface_m * _sm_level / v.level_m if v.level_m > 1e-6 else 0.0
	s.hooch_m = v.hooch_m * _sm_hooch / v.hooch_depth if v.hooch_depth > 1e-6 else 0.0
	return s


## The shown values are still easing toward the draft's (World redraws while true).
func visuals_moving() -> bool:
	return active and _smoothing


## The lid's spot during the feed (art §24.6.8: Spot_Lid_Feed; Spot_Lid is inside the jug now).
func lid_feed_spot() -> Transform3D:
	var spot: Node3D = HandFeedProps.find(props, HandFeedProps.SPOT_LID_FEED) if props != null else null
	return Transform3D(Basis.IDENTITY, spot.position if spot != null else HandFeedProps.POS[HandFeedProps.SPOT_LID_FEED])


## How far the lid's rest has moved to Spot_Lid_Feed: 0 at home, 1 on the counter. It follows the props.
func lid_spot_k() -> float:
	if _t_out >= 0.0:
		return 1.0 - _cubic_in(_t_out / EXIT_PROP_S)
	if _t_in < 0.0:
		return 0.0
	return _cubic_out((_t_in - ENTRY_PROPS_AT_S) / PROP_SLIDE_S)


# ------------------------------------------------------------------ the camera

## The jar on its scale's share of the screen height in the counter view: COUNTER_FRAC of the free region, at
## least COUNTER_MIN_PT tall. `screen_h_pt` 0 (unknown) leaves out the minimum.
static func counter_share(region_frac: float, screen_h_pt: float) -> float:
	var want: float = COUNTER_FRAC * clampf(region_frac, 0.05, 1.0)
	if screen_h_pt > 0.0:
		want = maxf(want, COUNTER_MIN_PT / screen_h_pt)
	return want


## The counter view (ux §25.3): yaw -12, pitch 30, the jar on its scale at counter_share() of the screen,
## centered (art's layout_check fit, done in closed form). `region_frac` is the region's share of the screen
## height and `home_dist` the camera's home distance for that region (OrbitCamera.set_jar_region), so the zoom
## is right once the region's reframe ends.
static func counter_pose(region_frac: float, fov_deg: float, frame_scale: float, home_dist: float,
		screen_h_pt: float = 0.0) -> OrbitCamera.Pose:
	var pts := PackedVector3Array()
	for i: int in 12:
		var a: float = TAU * float(i) / 12.0
		var r: float = JarGeometry.OUTER_RADIUS_M
		pts.append(Vector3(cos(a) * r, SCALE_H_M, sin(a) * r))
		pts.append(Vector3(cos(a) * r, SCALE_H_M + JarGeometry.HEIGHT_M, sin(a) * r))
	# The scale (art §24.4, about 140 x 120 mm and 20 mm high).
	for x: float in [-0.07, 0.07]:
		for z: float in [-0.06, 0.06]:
			pts.append(Vector3(x, 0.0, z))
			pts.append(Vector3(x, SCALE_H_M, z))
	var want: float = counter_share(region_frac, screen_h_pt)
	var tan_h: float = tan(deg_to_rad(fov_deg) * 0.5) * maxf(frame_scale, 0.01)
	var dist: float = 1.0
	var target := Vector3(0.0, 0.10, 0.0)
	for _it: int in 16:
		var span: Vector2 = _span_ndc(pts, COUNTER_YAW, COUNTER_PITCH, dist, target, tan_h)
		var ext: float = (span.y - span.x) * 0.5
		var mid: float = (span.x + span.y) * 0.5
		target.y += mid * dist * tan_h / cos(deg_to_rad(COUNTER_PITCH))
		dist *= ext / want
	return OrbitCamera.Pose.new(COUNTER_YAW, COUNTER_PITCH, home_dist / maxf(dist, 0.001), target)


## The points' lowest and highest screen y in NDC (-1 bottom, +1 top) from an orbit pose.
static func _span_ndc(pts: PackedVector3Array, yaw: float, pitch: float, dist: float, target: Vector3, tan_h: float) -> Vector2:
	var y: float = deg_to_rad(yaw)
	var p: float = deg_to_rad(pitch)
	var back := Vector3(cos(p) * sin(y), sin(p), cos(p) * cos(y))
	var eye: Vector3 = target + back * dist
	var right: Vector3 = Vector3.UP.cross(back).normalized()
	var up: Vector3 = back.cross(right)
	var lo: float = INF
	var hi: float = -INF
	for q: Vector3 in pts:
		var d: Vector3 = q - eye
		var depth: float = -d.dot(back)
		var s: float = d.dot(up) / maxf(depth, 1e-4) / tan_h
		lo = minf(lo, s)
		hi = maxf(hi, s)
	return Vector2(lo, hi)


## The stir view: the 6C Stir framing, looking into the mouth at 45 degrees (D-114).
func stir_pose() -> OrbitCamera.Pose:
	return OrbitCamera.Pose.new(COUNTER_YAW, STIR_PITCH, 1.2, Vector3(0.0, 0.125 + SCALE_H_M, 0.0))


func _camera_to(pose: OrbitCamera.Pose, seconds: float) -> void:
	if rig != null and pose != null:
		rig.feed_frame(pose, seconds)


# ------------------------------------------------------------------ gestures (World routes ROUTE_FEED here)

## The target under a press at `pos` (viewport units), FeedTouch's ids (ux §25.4): the prop the ray meets first
## (a bag, the jug, the spoon, the scale or the bowl) unless the jar is nearer (`t_jar`, the ray's distance to
## the glass, -1 when it misses), then the jar's rect, then a prop's rect (8 pt pad), else the counter. World
## picks the lid before this.
func pick(pos: Vector2, t_jar: float = -1.0, jar_rect: Rect2 = Rect2()) -> StringName:
	if not showing() or props == null or rig == null or rig.camera == null:
		return FeedTouch.COUNTER
	var o: Vector3 = rig.ray_origin(pos)
	var d: Vector3 = rig.ray_normal(pos)
	var best: StringName = &""
	var best_t: float = INF
	for id: StringName in PROP_IDS:
		var mi: MeshInstance3D = HandFeedProps.find(props, PROP_IDS[id]) as MeshInstance3D
		if mi == null or mi.mesh == null or not mi.is_visible_in_tree():
			continue
		var inv: Transform3D = mi.global_transform.affine_inverse()
		var hit: Variant = mi.mesh.get_aabb().intersects_ray(inv * o, inv.basis * d)
		if hit != null:
			var t: float = (mi.global_transform * (hit as Vector3)).distance_to(o)
			if t < best_t:
				best_t = t
				best = id
	if best != &"" and (t_jar < 0.0 or best_t < t_jar):
		return best
	if t_jar >= 0.0 or jar_rect.has_point(pos):
		return FeedTouch.JAR
	var best_d: float = INF
	for id: StringName in PROP_IDS:
		var r: Rect2 = prop_rect(id)
		if r.has_area() and r.has_point(pos):
			var dc: float = r.get_center().distance_to(pos)
			if dc < best_d:
				best_d = dc
				best = id
	return best if best != &"" else FeedTouch.COUNTER


func _pt(pos: Vector2) -> Vector2:
	return pos * (rig.pt_per_unit() if rig != null else 1.0)


func on_pressed(pos: Vector2) -> void:
	if not active:
		return
	_press_vp = pos
	_last_vp = pos
	touch.press(press_target, _pt(pos), now_ms.call() as int)


func on_dragged(_delta_pt: Vector2, pos: Vector2) -> void:
	if not active or not touch.down():
		return
	var prev: Vector2 = _last_vp
	_last_vp = pos
	var was_manual: bool = touch.manual
	var ev: StringName = touch.move(_pt(pos), now_ms.call() as int)
	if ev == FeedTouch.MANUAL:
		_start_gesture()
	elif ev == FeedTouch.TAP:
		tapped.emit(touch.target, pos)
	elif was_manual:
		_drive(pos, prev)


func on_released(pos: Vector2) -> void:
	if not active or not touch.down():
		return
	_last_vp = pos
	var target: StringName = touch.target
	var was_manual: bool = touch.manual
	var ev: StringName = touch.release(_pt(pos), now_ms.call() as int)
	if ev == FeedTouch.TAP:
		tapped.emit(target, pos)
	elif was_manual:
		_end_gesture(pos)
		manual.emit(false)


## The still holds: a hold verb turns manual at 250 ms, a drag verb's 500 ms hold is a tap (once).
func _poll_touch() -> void:
	if not touch.down() or touch.manual:
		return
	var ev: StringName = touch.poll(now_ms.call() as int)
	if ev == FeedTouch.MANUAL:
		_start_gesture()
	elif ev == FeedTouch.TAP:
		tapped.emit(touch.target, _last_vp)


func _start_gesture() -> void:
	var t: StringName = touch.target
	manual.emit(true)
	_gesture_g = 0.0
	_gesture_bound = false
	_gesture_flowed = false
	_gesture_bumped = false
	if t == FeedTouch.JAR:
		if touch.verb == FeedTouch.VERB_TIP:
			_gesture = JarDraft.OP_POUR_OUT
			_righting = -1.0
			_jar_remote_until = -1.0
			_tip_at_press = _tip
			_tip_goal = _tip
			_tip_dir = _jar_to_bowl_dir()
		else:
			_gesture = JarDraft.OP_BAND
			_band_ease = -1.0
			var now_m: float = band_level_m()
			_band_at_press = clampf(now_m / VisualMapper.LEVEL_M_MAX, 0.0, 1.0) if now_m >= 0.0 else surface_k()
			_band_k = _band_at_press
			_pt_per_m = _jar_pt_per_m()
		_drive(_last_vp, _press_vp)
	elif t == FeedTouch.LID:
		_gesture = &"lid"
		# The route is the press's: a carry stays a carry when the lid nears the mouth (lid_off goes false there).
		_lid_gesture_route = _lid_route()
		lid_dragged.emit(_lid_gesture_route, _pt(_last_vp) - _pt(_press_vp), _last_vp)
	elif t == FeedTouch.SPOON:
		_gesture = JarDraft.OP_STIR
		_turned = 0.0
		_turn_last = _pt(_last_vp)
		_turn_dir = Vector2.ZERO
		_circles_sent = 0.0
		_spoon_angle_goal = _spoon_angle
		_spoon_remote_until = -1.0
		if lid_off or lid_hover:
			_spoon_go_in()
			_stir_back_in = -1.0
			if not _stir_view:
				_stir_view = true
				_camera_to(stir_pose(), STIR_VIEW_S)
		else:
			_spoon_hover()
	else:
		var flour: StringName = FeedTouch.bag_flour(t)
		var n: StringName = HandFeedProps.bag_node(flour) if flour != &"" else HandFeedProps.JUG
		if not _carries.has(n):
			_gesture = &"none"
			return
		var c: Carry = _carries[n]
		_gesture = c.op
		if flour != &"":
			bag_picked.emit(flour)
		c.held = true
		c.remote_until = -1.0
		c.hover = not lid_off
		c.full = false
		c.bumped = false
		c.flow_t = -1.0


## A manual gesture's move to `pos` from `prev` (viewport units).
func _drive(pos: Vector2, prev: Vector2) -> void:
	match _gesture:
		JarDraft.OP_POUR_OUT:
			var d: float = (_pt(pos) - _pt(_press_vp)).dot(_tip_dir)
			_tip_goal = clampf(_tip_at_press + TIP_DEG_PER_PT * d, 0.0, TIP_MAX_DEG)
		JarDraft.OP_BAND:
			var dy_pt: float = _pt(pos).y - _pt(_press_vp).y
			var k: float = clampf(_band_at_press - dy_pt / maxf(_pt_per_m, 1.0) / VisualMapper.LEVEL_M_MAX, 0.0, 1.0)
			if not is_equal_approx(k, _band_k) or prev == _press_vp:
				_band_k = k
				op.emit(JarDraft.OP_BAND, k)
		&"lid":
			lid_dragged.emit(_lid_gesture_route, _pt(pos) - _pt(prev), pos)
		JarDraft.OP_STIR:
			_turn(_pt(pos))


## The finger's path turning: each 360 degrees of it is one circle, anywhere on screen.
func _turn(p: Vector2) -> void:
	var seg: Vector2 = p - _turn_last
	if seg.length() < TURN_MIN_PT:
		return
	_turn_last = p
	if _turn_dir != Vector2.ZERO:
		var a: float = _turn_dir.angle_to(seg)
		_turned += absf(a)
		_spoon_angle_goal += a
	_turn_dir = seg
	if _spoon != Spoon.STIR and _spoon != Spoon.IN:
		return
	var circles: float = _turned / TAU
	var d: float = circles - _circles_sent
	if d <= 0.0:
		return
	var whole_before: int = floori(_circles_sent)
	_circles_sent = circles
	op.emit(JarDraft.OP_STIR, d)
	if floori(circles) > whole_before:
		feedback.emit(&"stir_circle")
		if audio != null:
			audio.play_land("stir_circle")


func _end_gesture(pos: Vector2) -> void:
	match _gesture:
		JarDraft.OP_POUR_OUT:
			if _hooch_left > 0.0:
				# Mid-layer: the jar keeps its tip until the layer has run off, HOOCH_KEEP_S at most.
				_hooch_left = minf(_hooch_left, HOOCH_KEEP_S)
			else:
				_start_righting()
		JarDraft.OP_BAND:
			_band_ease = 0.0
			_band_from = _band_k
		&"lid":
			lid_released.emit(_lid_gesture_route, pos)
		JarDraft.OP_STIR:
			if _spoon == Spoon.HOVER or _spoon == Spoon.IN or _spoon == Spoon.STIR:
				_spoon_go_out()
			if _stir_view:
				_stir_back_in = STIR_BACK_S
		JarDraft.OP_POUR_FLOUR, JarDraft.OP_POUR_WATER:
			for c: Carry in _carries.values():
				if c.held:
					c.held = false
					if c.flow_t >= 0.0:
						c.flow_t = -1.0
						_stop_stream(false)
	_gesture = &""


func _lid_route() -> StringName:
	return OrbitCamera.ROUTE_LID_CARRY if lid_off else OrbitCamera.ROUTE_LID_TWIST


## The jar-to-bowl direction on screen, for the tip.
func _jar_to_bowl_dir() -> Vector2:
	if rig == null or rig.camera == null:
		return Vector2.LEFT
	var spot: Node3D = HandFeedProps.find(props, HandFeedProps.SPOT_POUR_BOWL)
	var bowl: Vector3 = spot.position if spot != null else HandFeedProps.POS[HandFeedProps.SPOT_POUR_BOWL]
	var a: Vector2 = rig.camera.unproject_position(Vector3(0.0, SCALE_H_M + 0.08, 0.0))
	var b: Vector2 = rig.camera.unproject_position(bowl)
	var d: Vector2 = b - a
	return d.normalized() if d.length() > 1e-3 else Vector2.LEFT


## Screen pt per meter at the band (the band's drag is 1:1 on screen).
func _jar_pt_per_m() -> float:
	if rig == null or rig.camera == null:
		return 3000.0
	var y: float = SCALE_H_M + floor_y + maxf(band_level_m(), 0.0)
	var a: Vector2 = rig.camera.unproject_position(Vector3(0.0, y, JarGeometry.OUTER_RADIUS_M))
	var b: Vector2 = rig.camera.unproject_position(Vector3(0.0, y + 0.01, JarGeometry.OUTER_RADIUS_M))
	return maxf(a.distance_to(b) * rig.pt_per_unit() / 0.01, 1.0)


## The controls' lead (agreed with T3): how long until `op`'s prop is in place and flowing, starting its approach
## now. 0 when it is there already. stir and stir_to bring the spoon in.
func prop_lead_s(p_op: StringName, flour_id: StringName) -> float:
	if not active:
		return 0.0
	match p_op:
		JarDraft.OP_POUR_OUT:
			var was: bool = _tip >= TIP_FLOW_DEG
			_jar_remote_until = maxf(_jar_remote_until, _clock + REMOTE_QUIET_S + 0.2)
			_righting = -1.0
			return 0.0 if was else 0.15
		JarDraft.OP_STIR, JarDraft.OP_STIR_TO:
			_spoon_remote_until = maxf(_spoon_remote_until, _clock + SPOON_IN_S + REMOTE_QUIET_S)
			if not (lid_off or lid_hover):
				return 0.0
			_spoon_go_in()
			return maxf(_spoon_s - _spoon_t, 0.0) if _spoon == Spoon.IN else 0.0
		JarDraft.OP_POUR_FLOUR, JarDraft.OP_POUR_WATER:
			var n: StringName = HandFeedProps.JUG if p_op == JarDraft.OP_POUR_WATER else HandFeedProps.bag_node(flour_id)
			if not _carries.has(n):
				return 0.0
			var c: Carry = _carries[n]
			c.hover = false
			c.full = false
			if c.u >= 1.0 and c.tip >= c.tip_max - 0.5:
				c.remote_until = maxf(c.remote_until, _clock + REMOTE_QUIET_S)
				return 0.0
			var left: float = (1.0 - c.u) * c.arc_s
			c.remote_until = maxf(c.remote_until, _clock + left + TIP_S + REMOTE_QUIET_S)
			return maxf(left - TIP_OVERLAP_S, 0.0) + TIP_S
	return 0.0


# ------------------------------------------------------------------ per frame

func _process(delta: float) -> void:
	step_frame(delta)


func step_frame(delta: float) -> void:
	_clock += delta
	if _t_out >= 0.0:
		_t_out += delta
		if _t_out >= exit_s():
			_finish_exit()
			return
	elif _t_in >= 0.0:
		_t_in += delta
	if active:
		_poll_touch()
		if not _beeped and _t_in >= DISPLAY_AT_S:
			_beeped = true
			if audio != null:
				audio.play(JarAudio.SCALE_BEEP)
		_step_band(delta)
		_step_smoothing(delta)
	_step_jar(delta)
	for c: Carry in _carries.values():
		_step_carry(c, delta)
	_step_spoon(delta)
	_step_stream(delta)
	_pose_props()
	if label != null:
		var on: float = clampf((_t_in - DISPLAY_AT_S) / DISPLAY_FADE_S, 0.0, 1.0) if _t_out < 0.0 \
				else 1.0 - clampf(_t_out / DISPLAY_FADE_S, 0.0, 1.0)
		label.visible = on > 0.0
		label.modulate.a = on


## The whole exit: the props out in reverse order, and the jar off the scale.
static func exit_s() -> float:
	return maxf(EXIT_PROP_S + PROP_GAP_S * float(SLIDE_ORDER.size() - 1), EXIT_JAR_S)


# --- the jar

func _step_jar(delta: float) -> void:
	var mine: bool = _gesture == JarDraft.OP_POUR_OUT
	var remote: bool = active and not mine and (_clock < _jar_remote_until or _jar_owed_s > 0.0)
	var k: float = 1.0 - exp(-delta / RATE_SMOOTH_S)
	_jar_remote_rate += (_jar_remote_g / maxf(delta, 1e-4) - _jar_remote_rate) * k
	_jar_remote_g = 0.0
	if _hooch_left > 0.0:
		_hooch_left -= delta
		if _hooch_left <= 0.0:
			_hooch_left = -1.0
	if mine:
		_tip = _damp(_tip, _tip_goal, delta)
	elif remote:
		_righting = -1.0
		var want: float = clampf(TIP_FLOW_DEG + (TIP_MAX_DEG - TIP_FLOW_DEG) * (_jar_remote_rate - TIP_RATE_MIN_G_S)
				/ (TIP_RATE_MAX_G_S - TIP_RATE_MIN_G_S), TIP_FLOW_DEG + 4.0, TIP_MAX_DEG)
		_tip = _damp(_tip, want, delta)
	elif _righting >= 0.0:
		_righting += delta
		_tip = lerpf(_right_from, 0.0, _cubic_out(_righting / RIGHT_S))
		if _righting >= RIGHT_S:
			_righting = -1.0
			_tip = 0.0
			_tip_vel = 0.0
	elif _tip > 0.0 and _hooch_left < 0.0:
		_start_righting()
	# The flow: past TIP_FLOW_DEG with the lid off. Ours sends its grams; the controls send their own.
	_jar_flow = 0.0
	if _tip > TIP_FLOW_DEG and lid_off and draft != null:
		var rate: float = lerpf(TIP_RATE_MIN_G_S, TIP_RATE_MAX_G_S, (_tip - TIP_FLOW_DEG) / (TIP_MAX_DEG - TIP_FLOW_DEG))
		if mine:
			if _hooch_left > 0.0:
				_jar_flow = rate
			else:
				var avail: float = maxf(draft.total_g() - SimConstants.SCRAPE_G, 0.0)
				var g: float = _limited(rate, avail, SCRAPE_EASE_G) * delta
				if g > 0.0:
					_jar_flow = g / delta
					_send_flow(JarDraft.OP_POUR_OUT, minf(g, avail))
				elif not _gesture_bound:
					_bound()
		elif remote and (_jar_remote_rate > REMOTE_MIN_G_S or _hooch_left > 0.0 or _jar_owed_s > 0.0):
			_jar_flow = maxf(_jar_remote_rate, TIP_RATE_MIN_G_S if _jar_owed_s <= 0.0 else RATE_FAST_G_S)
			_jar_owed_s = maxf(_jar_owed_s - delta, 0.0)
		elif _hooch_left > 0.0:
			_jar_flow = rate
	if _jar_flow > 0.0:
		_show_stream(&"hooch" if _hooch_left > 0.0 else &"starter", _jar_flow, delta)
	elif _stream_kind == &"hooch" or _stream_kind == &"starter":
		_stop_stream(false)


func _start_righting() -> void:
	if _tip <= 0.0:
		return
	_righting = 0.0
	_right_from = _tip
	_tip_vel = 0.0


func _start_hooch_run() -> void:
	if draft == null:
		return
	var rate: float = maxf(maxf(_jar_flow, _jar_remote_rate), TIP_RATE_MIN_G_S)
	_hooch_s = clampf(draft.hooch_g / rate, 0.25, HOOCH_KEEP_S)
	_hooch_left = _hooch_s
	_hooch_from = _sm_hooch


# --- the band

func _step_band(delta: float) -> void:
	if _band_ease < 0.0:
		return
	_band_ease += delta
	var k: float = lerpf(_band_from, surface_k(), _cubic_out(_band_ease / BAND_EASE_S))
	if not is_equal_approx(k, _band_k):
		_band_k = k
		op.emit(JarDraft.OP_BAND, k)
	if _band_ease >= BAND_EASE_S:
		_band_ease = -1.0
		_band_k = -1.0


# --- a bag or the jug

func _step_carry(c: Carry, delta: float) -> void:
	var k: float = 1.0 - exp(-delta / RATE_SMOOTH_S)
	c.remote_rate += (c.remote_g / maxf(delta, 1e-4) - c.remote_rate) * k
	c.remote_g = 0.0
	var want: bool = active and (c.held or _clock < c.remote_until or c.owed_s > 0.0)
	var u_goal: float = (HOVER_U if c.hover else 1.0) if want else 0.0
	var tip_goal: float = 0.0
	if want and not c.hover and c.u_to >= 1.0 and c.arc_left_s() <= TIP_OVERLAP_S:
		tip_goal = c.tip_max - (FULL_BACK_DEG if c.full else 0.0)
	if not want and c.tip > 0.0:
		# Tip back first, then the arc reverses.
		u_goal = c.u
	if not is_equal_approx(u_goal, c.u_to):
		c.u_from = c.u
		c.u_to = u_goal
		c.move_t = 0.0
		c.move_s = c.arc_s * absf(u_goal - c.u)
	if c.u != c.u_to:
		c.move_t += delta
		c.u = lerpf(c.u_from, c.u_to, trapezoid(c.move_t / maxf(c.move_s, 1e-4)))
		if c.move_t >= c.move_s:
			c.u = c.u_to
	if c.held and c.hover and c.u >= HOVER_U - 1e-4 and not c.bumped:
		c.bumped = true
		_bump()
	if not is_equal_approx(tip_goal, c.tip_to):
		c.tip_from = c.tip
		c.tip_to = tip_goal
		c.tip_t = 0.0
		c.tip_s = TIP_S if tip_goal > c.tip else TIP_BACK_S
		if tip_goal > c.tip and not c.tipped_sound and c.flour != &"" and audio != null:
			c.tipped_sound = true
			audio.play(JarAudio.BAG_TIP % String(c.flour))
	if c.tip != c.tip_to:
		c.tip_t += delta
		var kt: float = clampf(c.tip_t / maxf(c.tip_s, 1e-4), 0.0, 1.0)
		var e: float = _sine_out(kt) if c.tip_to > c.tip_from else _sine_in_out(kt)
		c.tip = lerpf(c.tip_from, c.tip_to, e)
		if kt >= 1.0:
			c.tip = c.tip_to
	if c.u <= 0.0 and c.tip <= 0.0 and not want:
		c.tipped_sound = false
	# The stream starts as the tip ends.
	var flowing: bool = want and not c.full and tip_goal > 0.0 and c.tip >= tip_goal - 0.01 \
			and (c.held or c.remote_rate > REMOTE_MIN_G_S or c.owed_s > 0.0)
	if not flowing:
		if c.flow_t >= 0.0:
			c.flow_t = -1.0
			if _stream_kind == c.node:
				_stop_stream(false)
		return
	c.flow_t = 0.0 if c.flow_t < 0.0 else c.flow_t + delta
	if not c.held:
		_show_stream(c.node, maxf(c.remote_rate, RATE_FAST_G_S if c.owed_s > 0.0 else 0.0), delta)
		c.owed_s = maxf(c.owed_s - delta, 0.0)
		return
	var rate: float = RATE_START_G_S if c.flow_t < RAMP_S else RATE_FAST_G_S
	var room: float = draft.room_g() if draft != null else 0.0
	var g: float = _limited(rate, room, LIMIT_EASE_G) * delta
	if g <= 0.0:
		c.full = true
		if not _gesture_bound:
			_bound()
		return
	_send_flow(c.op, minf(g, room))
	_show_stream(c.node, g / delta, delta)


## A rate eased to LIMIT_RATE_G_S over the last `ease_g` before 0 g left (ux §25.11), and 0 at the limit.
static func _limited(rate: float, left_g: float, ease_g: float) -> float:
	if left_g <= 1e-4:
		return 0.0
	if left_g >= ease_g:
		return rate
	return minf(rate, lerpf(LIMIT_RATE_G_S, rate, left_g / ease_g))


## One frame's grams of the gesture: the op, feed_hold at the first flow, feed_tick every TICK_G.
func _send_flow(p_op: StringName, g: float) -> void:
	if not _gesture_flowed:
		_gesture_flowed = true
		feedback.emit(&"feed_hold")
	var before: int = floori(_gesture_g / TICK_G)
	_gesture_g += g
	op.emit(p_op, g)
	if floori(_gesture_g / TICK_G) > before:
		feedback.emit(&"feed_tick")


func _bound() -> void:
	_gesture_bound = true
	feedback.emit(&"feed_bound")


func _bump() -> void:
	if _gesture_bumped:
		return
	_gesture_bumped = true
	feedback.emit(&"lid_bump")


## The lip of a carry along its arc.
static func carry_lip(c: Carry, u: float) -> Vector3:
	return c.lip_rest.lerp(c.lip_mouth, u) + Vector3.UP * ARC_H_M * sin(PI * clampf(u, 0.0, 1.0))


static func carry_pose(c: Carry) -> Transform3D:
	var b: Basis = Basis(c.tip_axis, deg_to_rad(c.tip)) * Basis(Vector3.UP, c.yaw_pour * _smooth(c.u))
	return Transform3D(b * c.rest.basis, carry_lip(c, c.u)) * Transform3D(Basis.IDENTITY, -c.lip_local)


## The length of the path from a to b along the arc (ARC_H_M above the line).
static func arc_length(a: Vector3, b: Vector3) -> float:
	var c := Carry.new()
	c.lip_rest = a
	c.lip_mouth = b
	var total: float = 0.0
	var last: Vector3 = a
	for i: int in range(1, 33):
		var p: Vector3 = carry_lip(c, float(i) / 32.0)
		total += p.distance_to(last)
		last = p
	return total


# --- the spoon

func _spoon_node() -> Node3D:
	return HandFeedProps.find(props, HandFeedProps.SPOON) if props != null else null


## The mouth's height and the starter's surface on the scale (props space).
func _mouth_y() -> float:
	return SCALE_H_M + JarGeometry.HEIGHT_M


func _surface_y() -> float:
	return SCALE_H_M + floor_y + _sm_level + _sm_flour + _sm_water


## A spoon standing in the jar, its bowl at `p`, the handle leaning along `out` by `lean` (0 upright).
static func upright_spoon(p: Vector3, out: Vector3, lean: float) -> Transform3D:
	var dir: Vector3 = (Vector3.UP + out * lean).normalized()
	return Transform3D(Basis(Quaternion(HandFeedProps.SPOON_HANDLE_DIR.normalized(), dir)), p)


func _stir_xf(angle: float) -> Transform3D:
	var radial := Vector3(cos(angle), 0.0, sin(angle))
	var p: Vector3 = radial * STIR_R_M + Vector3(0.0, maxf(_surface_y() - 0.006, SCALE_H_M + floor_y + 0.004), 0.0)
	return upright_spoon(p, radial, SPOON_LEAN)


func _spoon_now() -> Transform3D:
	var s: Node3D = _spoon_node()
	if s == null:
		return _rest.get(HandFeedProps.SPOON, Transform3D())
	return Transform3D(s.transform.basis, s.transform.origin - _slide_offset(HandFeedProps.SPOON))


## The spoon goes in (or turns around on its way out) from where it is, over the mouth and down to the stir.
func _spoon_go_in() -> void:
	if not (lid_off or lid_hover) or _spoon == Spoon.IN or _spoon == Spoon.STIR:
		return
	_spoon_from = _spoon_now()
	var a: Vector3 = _spoon_from.origin
	var inside: bool = a.y < _mouth_y() and Vector2(a.x, a.z).length() < JarGeometry.INNER_RADIUS_M
	_spoon_path = PackedVector3Array([a])
	if not inside:
		_spoon_path.append(Vector3(0.0, _mouth_y() + 0.03, 0.0))
	_spoon_path.append(_stir_xf(_spoon_angle).origin)
	_spoon = Spoon.IN
	_spoon_t = 0.0
	_spoon_s = maxf(SPOON_IN_S, ARC_S_PER_M * _path_length(_spoon_path))
	_scrape_sounded = true


func _spoon_hover() -> void:
	_spoon_from = _spoon_now()
	_spoon_path = PackedVector3Array([_spoon_from.origin, Vector3(0.025, _mouth_y() + 0.045, 0.025)])
	_spoon = Spoon.HOVER
	_spoon_t = 0.0
	_spoon_s = maxf(SPOON_IN_S, ARC_S_PER_M * _path_length(_spoon_path))


## Out with the scrape (from the stir), or straight back (from a hover, or a spoon not in yet).
func _spoon_go_out() -> void:
	var was_in: bool = _spoon == Spoon.STIR or (_spoon == Spoon.IN and _spoon_t >= _spoon_s * 0.7)
	_spoon_from = _spoon_now()
	var a: Vector3 = _spoon_from.origin
	var rest: Vector3 = _rest.get(HandFeedProps.SPOON, Transform3D()).origin
	if was_in:
		var radial := Vector3(a.x, 0.0, a.z)
		radial = radial.normalized() if radial.length() > 1e-4 else Vector3(cos(_spoon_angle), 0.0, sin(_spoon_angle))
		var wall_r: float = JarGeometry.INNER_RADIUS_M - SCRAPE_GAP_M
		_spoon_path = PackedVector3Array([a, radial * wall_r + Vector3(0.0, a.y, 0.0),
				radial * wall_r + Vector3(0.0, _mouth_y() + 0.005, 0.0), rest])
		_scrape_sounded = false
		# The scrape keeps its times (they match feed_scrape.wav); the way home from the rim is at least SPOON_OUT_S
		# in all, and slow enough for the 1.5 m/s bound: max(the rest of SPOON_OUT_S, ARC_S_PER_M x its length).
		_spoon_s = SCRAPE_RIM_S + maxf(SPOON_OUT_S - SCRAPE_RIM_S, ARC_S_PER_M * _path_length(_home_path()))
	else:
		_spoon_path = PackedVector3Array([a, Vector3(a.x, maxf(a.y, _mouth_y() + 0.03), a.z), rest])
		_spoon_s = maxf(SPOON_IN_S, ARC_S_PER_M * _path_length(_spoon_path))
	_spoon = Spoon.OUT
	_spoon_t = 0.0


## The scrape's way out by time: to the wall, up it, then home (each leg eases in and out).
func _scrape_point(t: float) -> Vector3:
	if t < SCRAPE_WALL_S:
		return _spoon_path[0].lerp(_spoon_path[1], _smooth(t / SCRAPE_WALL_S))
	if t < SCRAPE_RIM_S:
		return _spoon_path[1].lerp(_spoon_path[2], _smooth((t - SCRAPE_WALL_S) / (SCRAPE_RIM_S - SCRAPE_WALL_S)))
	return _path_point(_home_path(), trapezoid((t - SCRAPE_RIM_S) / maxf(_spoon_s - SCRAPE_RIM_S, 1e-3)))


## The scrape's last leg: from over the rim, up a little, then home to the spoon's spot.
func _home_path() -> PackedVector3Array:
	return PackedVector3Array([_spoon_path[2], Vector3(_spoon_path[2].x, _spoon_path[2].y + 0.02, _spoon_path[2].z),
			_spoon_path[3]])


func _step_spoon(delta: float) -> void:
	var remote: bool = active and _gesture != JarDraft.OP_STIR and _clock < _spoon_remote_until
	if _stir_back_in >= 0.0:
		_stir_back_in -= delta
		if _stir_back_in < 0.0 and _gesture != JarDraft.OP_STIR and not remote:
			_stir_view = false
			if active:
				_camera_to(counter, STIR_VIEW_S)
	if remote and (_spoon == Spoon.STIR or _spoon == Spoon.IN):
		_spoon_angle_goal += TAU * delta / REMOTE_CIRCLE_S
		if not _stir_view:
			_stir_view = true
			_stir_back_in = -1.0
			_camera_to(stir_pose(), STIR_VIEW_S)
	elif not remote and _gesture != JarDraft.OP_STIR and _spoon_remote_until >= 0.0:
		_spoon_remote_until = -1.0
		if _spoon == Spoon.STIR or _spoon == Spoon.IN:
			_spoon_go_out()
		if _stir_view:
			_stir_back_in = STIR_BACK_S
	_spoon_angle += (_spoon_angle_goal - _spoon_angle) * (1.0 - exp(-delta / FINGER_SMOOTH_S))
	match _spoon:
		Spoon.IN, Spoon.HOVER:
			_spoon_t += delta
			if _spoon_t >= _spoon_s:
				if _spoon == Spoon.IN:
					_spoon = Spoon.STIR
				elif _gesture == JarDraft.OP_STIR:
					_bump()
		Spoon.OUT:
			_spoon_t += delta
			if not _scrape_sounded and _spoon_t >= SCRAPE_WALL_S:
				# The spoon meets the glass (audio-direction §11.2).
				_scrape_sounded = true
				if audio != null:
					audio.play(JarAudio.SCRAPE)
			if _spoon_t >= _spoon_s:
				_spoon = Spoon.REST


func _pose_spoon() -> Transform3D:
	var rest: Transform3D = _rest.get(HandFeedProps.SPOON, Transform3D())
	match _spoon:
		Spoon.STIR:
			return _stir_xf(_spoon_angle)
		Spoon.IN, Spoon.HOVER:
			var k: float = trapezoid(_spoon_t / maxf(_spoon_s, 1e-4))
			if _spoon == Spoon.IN:
				_spoon_path[_spoon_path.size() - 1] = _stir_xf(_spoon_angle).origin
			var p: Vector3 = _path_point(_spoon_path, k)
			var goal: Basis = _stir_xf(_spoon_angle).basis if _spoon == Spoon.IN \
					else upright_spoon(p, Vector3.RIGHT, 0.3).basis
			return Transform3D(_spoon_from.basis.slerp(goal, _smooth(k * 1.6)), p)
		Spoon.OUT:
			if _spoon_path.size() == 4:
				var p2: Vector3 = _scrape_point(_spoon_t)
				var radial := Vector3(_spoon_path[1].x, 0.0, _spoon_path[1].z).normalized()
				# The scrape leans the handle inward, so it stays inside the glass (art §24.6.8).
				var wall: Basis = upright_spoon(p2, -radial, SPOON_LEAN).basis
				var home: float = _smooth((_spoon_t - SCRAPE_RIM_S) / maxf(_spoon_s - SCRAPE_RIM_S, 1e-3))
				var b: Basis = _spoon_from.basis.slerp(wall, _smooth(_spoon_t / SCRAPE_WALL_S)).slerp(rest.basis, home)
				return Transform3D(b, p2)
			var k2: float = trapezoid(_spoon_t / maxf(_spoon_s, 1e-4))
			return Transform3D(_spoon_from.basis.slerp(rest.basis, _smooth(k2 * 1.4)), _path_point(_spoon_path, k2))
	return rest


static func _path_length(pts: PackedVector3Array) -> float:
	var total: float = 0.0
	for i: int in range(1, pts.size()):
		total += pts[i].distance_to(pts[i - 1])
	return total


## A point `k` (0..1) of the way along a polyline, by length.
static func _path_point(pts: PackedVector3Array, k: float) -> Vector3:
	if pts.size() == 1:
		return pts[0]
	var want: float = clampf(k, 0.0, 1.0) * _path_length(pts)
	for i: int in range(1, pts.size()):
		var seg: float = pts[i].distance_to(pts[i - 1])
		if want <= seg or i == pts.size() - 1:
			return pts[i - 1].lerp(pts[i], clampf(want / maxf(seg, 1e-6), 0.0, 1.0))
		want -= seg
	return pts[pts.size() - 1]


# --- the stream and its sound

## Shows the pour from `kind` (starter, hooch, or a carry's node) at `rate` g/s, smoothed (rule 7). Its loop
## starts as it shows and follows the rate (audio-direction §11.2).
func _show_stream(kind: StringName, rate: float, delta: float) -> void:
	if kind != _stream_kind:
		_stream_rate = rate
		_stream_kind = kind
		_set_loop(_loop_for(kind))
	else:
		_stream_rate += (rate - _stream_rate) * (1.0 - exp(-delta / RATE_SMOOTH_S))
	if audio != null and _loop != "":
		audio.set_loop_rate(_loop, _stream_rate)


## The pour flowing now, for FeedFrameTrace's `stream` column: "water", "flour", "starter", "hooch", or "" when
## nothing flows. It names the pour even while QualityTier.streams_off() hides it.
func stream_name() -> String:
	match _stream_kind:
		&"":
			return ""
		&"hooch", &"starter":
			return String(_stream_kind)
		HandFeedProps.JUG:
			return "water"
	return "flour"


func _stop_stream(at_once: bool) -> void:
	if _stream_kind == &"":
		return
	_stream_kind = &""
	if streams != null:
		if at_once:
			streams.cut()
		else:
			streams.stop()
	_set_loop("")


## The hooch-to-starter switch fades one loop and starts the next in the same frame.
func _set_loop(file: String) -> void:
	if file == _loop:
		return
	if audio != null and _loop != "":
		audio.stop_loop(_loop)
	_loop = file
	if audio != null and file != "":
		audio.start_loop(file)


func _loop_for(kind: StringName) -> String:
	match kind:
		&"hooch":
			return "hooch_pour"
		&"starter":
			return "starter_pour"
		HandFeedProps.JUG:
			return "feed_water"
	return "flour_pour"


func _step_stream(delta: float) -> void:
	if streams == null:
		return
	if _stream_kind != &"":
		_place_stream(delta)
	streams.step(delta)


## The stream's lip, exit and landing for what pours now (art §25.1): the jar's rim along its tip into the bowl,
## the jug's spout or a bag's lip into the jar.
func _place_stream(delta: float) -> void:
	var k: PourStreams.Kind
	var spout: Vector3
	var dir: Vector3
	var land_y: float
	var center: Vector3
	var max_r: float
	if _stream_kind == &"hooch" or _stream_kind == &"starter":
		k = PourStreams.Kind.HOOCH if _stream_kind == &"hooch" else PourStreams.Kind.STARTER
		var pivot: Vector3 = tip_pivot()
		var tip := Basis(Vector3.BACK, deg_to_rad(_tip))
		var lip := Vector3(-JarGeometry.INNER_RADIUS_M, lift_m() + JarGeometry.HEIGHT_M, 0.0)
		spout = pivot + tip * (lip - pivot)
		dir = tip * Vector3.LEFT
		var spot: Node3D = HandFeedProps.find(props, HandFeedProps.SPOT_POUR_BOWL)
		center = spot.position if spot != null else HandFeedProps.POS[HandFeedProps.SPOT_POUR_BOWL]
		land_y = _pile_top_y()
		max_r = _bowl_inner_r - STREAM_BOWL_GAP_M
		var tint: Color = visuals.tint if visuals != null else Color.WHITE
		streams.set_paste_color(Color(FILL_BASE.r * tint.r, FILL_BASE.g * tint.g, FILL_BASE.b * tint.b))
	elif _carries.has(_stream_kind):
		var c: Carry = _carries[_stream_kind]
		k = PourStreams.Kind.WATER if c.flour == &"" else PourStreams.Kind.FLOUR
		spout = carry_lip(c, c.u)
		var axis: Vector3 = carry_pose(c).basis * c.face_local
		dir = PourStreams.exit_dir(axis, PourStreams.EXIT_DOWN_DEG[k])
		land_y = _surface_y()
		center = Vector3.ZERO
		max_r = JarGeometry.INNER_RADIUS_M - STREAM_GLASS_GAP_M
		if c.flour != &"":
			streams.set_flour_color(HandFeedProps.FLOUR_DRY.get(c.flour, Color.WHITE))
	else:
		return
	var v: Vector3 = PourStreams.aim(spout, dir, PourStreams.EXIT_SPEED[k], land_y, center, max_r)
	streams.pour(k, spout, v, land_y, _stream_rate, delta)


## Where the discard lands: the top of the bowl's pile, or the bowl's floor while it is empty.
func _pile_top_y() -> float:
	var base: float = _rest[HandFeedProps.FILL].origin.y if _rest.has(HandFeedProps.FILL) else 0.0
	var s: float = HandFeedProps.fill_scale(_fill_table, _sm_bowl)
	return base + maxf(_fill_top_m * s, BOWL_FLOOR_M)


# --- the shown values

func _snap_smoothing() -> void:
	if visuals != null:
		_sm_level = visuals.level_m
		_sm_flour = visuals.feed_flour_m
		_sm_water = visuals.feed_water_m
		_sm_hooch = visuals.hooch_depth
	_sm_bowl = bowl_g()
	_smoothing = false


func _step_smoothing(delta: float) -> void:
	if visuals == null:
		return
	var k: float = 1.0 - exp(-delta / RATE_SMOOTH_S)
	# Grams that landed before their prop got there wait for its stream (a tap from the controls).
	var hold_flour: bool = false
	var hold_water: bool = false
	for c: Carry in _carries.values():
		if c.owed_s > 0.0 and c.flow_t < 0.0:
			hold_flour = hold_flour or c.flour != &""
			hold_water = hold_water or c.flour == &""
	var hold_jar: bool = _jar_owed_s > 0.0 and _jar_flow <= 0.0
	if not hold_jar:
		_sm_level = _ease_to(_sm_level, visuals.level_m, k)
		_sm_bowl = _ease_to(_sm_bowl, bowl_g(), k)
	if not hold_flour:
		_sm_flour = _ease_to(_sm_flour, visuals.feed_flour_m, k)
	if not hold_water:
		_sm_water = _ease_to(_sm_water, visuals.feed_water_m, k)
	if _hooch_left > 0.0:
		_sm_hooch = lerpf(visuals.hooch_depth, _hooch_from, _hooch_left / maxf(_hooch_s, 1e-3))
	else:
		_sm_hooch = _ease_to(_sm_hooch, visuals.hooch_depth, k)
	_smoothing = _sm_level != visuals.level_m or _sm_flour != visuals.feed_flour_m \
			or _sm_water != visuals.feed_water_m or _sm_hooch != visuals.hooch_depth or _sm_bowl != bowl_g()


## Eases toward `goal` by `k`, landing on it once within 1e-5 (a hundredth of a millimeter, or of a gram).
static func _ease_to(x: float, goal: float, k: float) -> float:
	var y: float = x + (goal - x) * k
	return goal if absf(goal - y) < 1e-5 else y


## The jar tip's finger smoother: critically damped, about FINGER_SMOOTH_S (rule 6).
func _damp(x: float, goal: float, delta: float) -> float:
	var omega: float = 2.0 / FINGER_SMOOTH_S
	var e: float = exp(-omega * delta)
	var change: float = x - goal
	var temp: float = (_tip_vel + omega * change) * delta
	_tip_vel = (_tip_vel - omega * temp) * e
	var y: float = goal + (change + temp) * e
	if absf(y - goal) < 1e-3 and absf(_tip_vel) < 1e-2:
		_tip_vel = 0.0
		return goal
	return y


# --- the scale and the bowl

func _update_label(force: bool) -> void:
	if draft == null or label == null:
		return
	var g: int = roundi(draft.total_g())
	if g == _shown_g and not force:
		return
	_shown_g = g
	label.text = Keys.format(&"INFO_WEIGHT", {"grams": g})
	label.pixel_size = LABEL_PIXEL_M * minf(1.0, LABEL_MAX_W_M / maxf(label_width_m(LABEL_PIXEL_M), 1e-6))


## The reading's width in m at a pixel size, from the label's font.
func label_width_m(pixel_m: float) -> float:
	var f: Font = label.font if label.font != null else ThemeDB.fallback_font
	return f.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, label.font_size).x * pixel_m


## Grams in the discard bowl: everything poured out, the hooch included.
func bowl_g() -> float:
	if draft == null:
		return 0.0
	return maxf(draft.jar_g - draft.kept_g, 0.0)


# ------------------------------------------------------------------ poses

func _pose_props() -> void:
	if props == null:
		return
	for n: StringName in [HandFeedProps.SCALE] + SLIDE_ORDER:
		var node: Node3D = HandFeedProps.find(props, n)
		if node == null or not _rest.has(n):
			continue
		var xf: Transform3D = _rest[n]
		if n == HandFeedProps.SPOON:
			xf = _pose_spoon()
		elif _carries.has(n):
			xf = carry_pose(_carries[n])
		node.transform = Transform3D(xf.basis, xf.origin + _slide_offset(n))
	var fill: MeshInstance3D = HandFeedProps.find(props, HandFeedProps.FILL) as MeshInstance3D
	if fill != null and _rest.has(HandFeedProps.FILL):
		var s: float = HandFeedProps.fill_scale(_fill_table, _sm_bowl)
		fill.visible = s > 0.0
		if s > 0.0:
			fill.transform = Transform3D(Basis.from_scale(Vector3.ONE * s),
					_rest[HandFeedProps.FILL].origin + _slide_offset(HandFeedProps.BOWL))
			var tint: Color = visuals.tint if visuals != null else Color.WHITE
			var starter := Color(FILL_BASE.r * tint.r, FILL_BASE.g * tint.g, FILL_BASE.b * tint.b)
			var hk: float = clampf(draft.hooch_g / maxf(bowl_g(), 1e-3), 0.0, 1.0) \
					if draft != null and draft.hooch_state == JarDraft.HOOCH_POURED else 0.0
			material.set_shader_parameter(&"fill_tint", starter.lerp(HOOCH_COLOR, hk))


## How far a prop is from its spot during the entry and the exit (away from the jar, SLIDE_M at most).
func _slide_offset(n: StringName) -> Vector3:
	if not _rest.has(n):
		return Vector3.ZERO
	var away: Vector3
	var k: float
	if n == HandFeedProps.SCALE:
		away = Vector3(1.0, 0.0, 0.35).normalized()
		if _t_out >= 0.0:
			k = _cubic_in((_t_out - EXIT_JAR_S * 0.2) / (EXIT_JAR_S * 0.5))
		elif _t_in >= 0.0:
			k = 1.0 - _cubic_out((_t_in - ENTRY_SCALE_AT_S) / ENTRY_SCALE_S)
		else:
			k = 1.0
	else:
		var o: Vector3 = _rest[n].origin
		away = Vector3(o.x, 0.0, o.z)
		away = away.normalized() if away.length() > 1e-4 else Vector3.LEFT
		var i: int = SLIDE_ORDER.find(n)
		if _t_out >= 0.0:
			k = _cubic_in((_t_out - PROP_GAP_S * float(SLIDE_ORDER.size() - 1 - i)) / EXIT_PROP_S)
		elif _t_in >= 0.0:
			k = 1.0 - _cubic_out((_t_in - ENTRY_PROPS_AT_S - PROP_GAP_S * float(i)) / PROP_SLIDE_S)
		else:
			k = 1.0
	return away * SLIDE_M * clampf(k, 0.0, 1.0)


func _finish_exit() -> void:
	_t_out = -1.0
	_t_in = -1.0
	visible = false
	set_process(false)
	draft = null
	visuals = null
	_reset_motion()
	if props != null:
		streams.cut()
		_sm_bowl = 0.0
		_pose_props()
	if label != null:
		label.visible = false


# ------------------------------------------------------------------ rects and points (QA seams)

## A prop's projected rect in viewport units, plus 8 pt (WorldView.prop_rect). Rect2() when hidden.
func prop_rect(id: StringName) -> Rect2:
	if not showing() or props == null or rig == null or rig.camera == null or not PROP_IDS.has(id):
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


## The points PROP_STEP_MAX_MM is measured at (FeedFrameTrace): each bag's pour lip and the jug's spout (the
## arc's own point, ux §25.11), and the spoon's bowl. Props space.
func tracked_points() -> Dictionary[StringName, Vector3]:
	var out: Dictionary[StringName, Vector3] = {}
	if props == null:
		return out
	for n: StringName in _carries:
		var c: Carry = _carries[n]
		out[n] = carry_lip(c, c.u) + _slide_offset(n)
	var s: Node3D = _spoon_node()
	if s != null:
		out[HandFeedProps.SPOON] = s.position
	return out


## What the counter is doing now, for the frame trace's rows: entry, exit, the gesture's op (pour_out,
## pour_flour, pour_water, stir, band, lid) or counter.
func phase() -> StringName:
	if _t_out >= 0.0:
		return &"exit"
	if _t_in >= 0.0 and _t_in < ENTRY_S:
		return &"entry"
	return _gesture if _gesture != &"" and _gesture != &"none" else &"counter"


## A bag's or the jug's carry (tests and the trace).
func carry(node_name: StringName) -> Carry:
	return _carries.get(node_name, null)


func spoon_state() -> Spoon:
	return _spoon


func stir_view() -> bool:
	return _stir_view


# ------------------------------------------------------------------ easing

## ux §25.11's trapezoid: ease in over the first third, steady, ease out over the last third (peak 1.5).
static func trapezoid(t: float) -> float:
	var x: float = clampf(t, 0.0, 1.0)
	if x < 1.0 / 3.0:
		return 2.25 * x * x
	if x > 2.0 / 3.0:
		return 1.0 - 2.25 * (1.0 - x) * (1.0 - x)
	return 0.25 + 1.5 * (x - 1.0 / 3.0)


static func _smooth(x: float) -> float:
	var t: float = clampf(x, 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


static func _sine_out(x: float) -> float:
	return sin(clampf(x, 0.0, 1.0) * PI * 0.5)


static func _sine_in_out(x: float) -> float:
	return 0.5 - 0.5 * cos(clampf(x, 0.0, 1.0) * PI)


static func _cubic_out(x: float) -> float:
	var t: float = 1.0 - clampf(x, 0.0, 1.0)
	return 1.0 - t * t * t


static func _cubic_in(x: float) -> float:
	var t: float = clampf(x, 0.0, 1.0)
	return t * t * t


static func _cubic_in_out(x: float) -> float:
	var t: float = clampf(x, 0.0, 1.0)
	return 4.0 * t * t * t if t < 0.5 else 1.0 - pow(-2.0 * t + 2.0, 3.0) * 0.5
