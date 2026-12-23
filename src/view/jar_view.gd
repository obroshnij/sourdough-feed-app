class_name JarView
extends Node3D
## The jar: binds the jar_v0 GLB by its contract node names (art-direction.md §12), owns every
## material on it, and shows a VisualParams. Reads sim types only; never mutates state.
## Everything inside the glass is opaque (D-009): the starter, the liner (alpha scissor) and the band.
## Phase 8 (architecture §18.7): this node is JarAnchor (position, lift, the hooch tip). Its child JarTurn
## (turn_node) holds the yaw and the model, so the glass, the starter, the band, the pops and a lid on the jar
## turn, while children added to the anchor (the inspect spoon) keep facing the camera. World writes both.

const STARTER_SHADER: String = "res://src/view/shaders/starter.gdshader"
## art §24.7.5: Starter_Body's foot top, when the GLB has no starter_foot_top_m extra.
const STARTER_FOOT_TOP_M: float = 0.004
const LINER_SHADER: String = "res://src/view/shaders/liner.gdshader"
## Phase 8 (art §25.8.1): the overflow smear on Overflow_Smear.
const SMEAR_SHADER: String = "res://src/view/shaders/smear.gdshader"
const LID_WOOD_SHADER: String = "res://src/view/shaders/lid_wood.gdshader"
const COUNTER_SHADER: String = "res://src/view/shaders/counter.gdshader"
const BACKDROP_SHADER: String = "res://src/view/shaders/backdrop.gdshader"
## One wrap-around mask (art §24.2), so a turned jar never shows the same bubbles twice (SIDE_REPEATS 1). Phase 8
## wave 2 binds side mask v2 (art §25.8.6: same size, scale, channels and wrap, about 60% coverage at rise 3.0 with
## VisualMapper's side amounts); the Phase 7 wrap mask stays the fallback if v2 isn't in the build.
const SIDE_MASK_V2: String = "res://assets/textures/starter_side_mask_v2.png"
const SIDE_MASK: String = "res://assets/textures/starter_side_bubbles_wrap.png"
## Close-up bubbles (art §25.2, D-128): p8_depth follows the camera's zoom, 0 up to CLOSE_FROM_ZOOM (the 1x home
## view keeps its approved look) and 1 from CLOSE_FULL_ZOOM (the bubbles close-up is 1.6x, the held zoom 1x to 3x).
const CLOSE_FROM_ZOOM: float = 1.1
const CLOSE_FULL_ZOOM: float = 1.5
const TOP_MASK: String = "res://assets/textures/starter_top_pits.png"
const LINER_MASK: String = "res://assets/textures/starter_liner_streaks.png"
const WALL_TEX: String = "res://assets/textures/kitchen_wall.png"
const WALL_NIGHT_TEX: String = "res://assets/textures/kitchen_wall_night.png"
const WALL_NODE: StringName = &"Kitchen_Wall"
const COUNTER_DETAIL: String = "res://assets/textures/counter_oak_detail.png"
const LID_DETAIL: String = "res://assets/textures/lid_oak_detail.png"

## Direction B's butter (director's ruling, Phase 8 wave 2) on the live jar and on the share card: art's #D8B85A,
## lifted as the sage was until its lit side reads about #DBC79E, as in art's plate (art §25.9.1). It was sage
## #7A9271 (art #5F7458) through Phase 7.
const BAND_COLOR: Color = Color("#D8C384")
const ENAMEL_COLOR: Color = Color("#EFE7D8")
const LINEN_COLOR: Color = Color("#E6DCCA")
const TWINE_COLOR: Color = Color("#B79C74")

var glass: MeshInstance3D
var starter: MeshInstance3D
var liner: MeshInstance3D
var band: MeshInstance3D
var counter: MeshInstance3D
var covers: Dictionary[StringName, MeshInstance3D] = {}
var floor_y: float = JarGeometry.FLOOR_Y_M

var starter_mat: ShaderMaterial
var liner_mat: ShaderMaterial
## Phase 8 (art §25.8.1): starter that ran down the outside. Shown while VisualParams.spill_g > 0, except during a
## feed (smear_blocked, set by World) and in the empty jar.
var smear: MeshInstance3D
var smear_mat: ShaderMaterial
var smear_blocked: bool = false
## True when side mask v2 is bound (art §25.8.6). The bubbles close-up's turn to the big bubble needs it.
var side_mask_v2: bool = false
## The starter's p8_depth now (set_close_depth).
var close_depth: float = 0.0
var _empty: bool = false
var counter_mat: ShaderMaterial
var backdrop_mat: ShaderMaterial
var lid_mat: ShaderMaterial
var quality: QualityTier
var tier: QualityTier.Tier = QualityTier.Tier.A
var visuals: VisualParams = VisualParams.new()
var pops: BubblePops
## JarTurn: the model's parent, the jar's yaw (set_turn). Made at bind when the model hangs on the anchor.
var turn_node: Node3D
## The lid's resting spot on the counter (art's Spot_Lid Empty, jar space at bind, which is the counter's
## own space: the jar stands at the origin then). The loose lid's origin when set down, upright.
var lid_spot: Transform3D = Transform3D(Basis.IDENTITY, Vector3(0.095, 0.01095, -0.085))
## The screw lid's GLB extras (unscrew_turns, thread_pitch_m, seat_gap_m, lift_clear_m) for JarLid.
var lid_extras: Dictionary = {}
## Contract problems found at bind time. Empty when the GLB matches.
var contract_errors: PackedStringArray = PackedStringArray()
## Phase 8 brim: true while the bound starter and liner show the brim meshes (JarGeometry.needs_brim_meshes()).
var brim_meshes: bool = true
var _body_low: Mesh = null
var _body_brim: Mesh = null
var _liner_low: Mesh = null
var _liner_brim: Mesh = null
var _tip_slope: float = 0.0
## QA-P6-57: every wall texture stays loaded once used (4 files, about 0.8 MB compressed). A feed away from the
## counter swaps the place's wall for the counter's and back. Without this the wall not shown was freed and read
## from disk again at each swap, in the Feed tap's frame and in the commit frame (about 1.4 ms each, Mac estimate).
var _wall_cache: Dictionary[String, Texture2D] = {}


## Finds the contract nodes under `model` and puts the view materials on them. The model's parent is the turn
## node; a model hung straight on the anchor gets a JarTurn put between them.
func bind(model: Node3D) -> PackedStringArray:
	contract_errors = PackedStringArray()
	_bind_turn(model)
	for n: StringName in JarGeometry.REQUIRED_NODES:
		if model.find_child(String(n), true, false) == null:
			contract_errors.append("missing node %s" % n)
	glass = model.find_child(String(JarGeometry.NODE_GLASS), true, false) as MeshInstance3D
	starter = model.find_child(String(JarGeometry.NODE_STARTER), true, false) as MeshInstance3D
	liner = model.find_child(String(JarGeometry.NODE_LINER), true, false) as MeshInstance3D
	band = model.find_child(String(JarGeometry.NODE_BAND), true, false) as MeshInstance3D
	counter = model.find_child(String(JarGeometry.NODE_COUNTER), true, false) as MeshInstance3D
	smear = model.find_child(String(JarGeometry.NODE_SMEAR), true, false) as MeshInstance3D
	# Phase 8 (art §25.8.1): the brim starter and liner replace the old two, which stay in the GLB, hidden. The old
	# meshes stay in use on the brim nodes while nothing reaches the shoulder (JarGeometry.BRIM_MESH_FROM_M).
	var old_body: MeshInstance3D = model.find_child(String(JarGeometry.NODE_STARTER_OLD), true, false) as MeshInstance3D
	var old_liner: MeshInstance3D = model.find_child(String(JarGeometry.NODE_LINER_OLD), true, false) as MeshInstance3D
	for o: MeshInstance3D in [old_body, old_liner]:
		if o != null:
			o.visible = false
	for mi: MeshInstance3D in [starter, liner]:
		if mi != null:
			mi.visible = true
	_body_brim = starter.mesh if starter != null else null
	_liner_brim = liner.mesh if liner != null else null
	_body_low = old_body.mesh if old_body != null else null
	_liner_low = old_liner.mesh if old_liner != null else null
	brim_meshes = true
	_pick_meshes()
	for cover: StringName in JarGeometry.COVER_NODES:
		var node: MeshInstance3D = model.find_child(String(JarGeometry.COVER_NODES[cover]), true, false) as MeshInstance3D
		if node != null:
			covers[cover] = node
			_cover_rest_box[cover] = _jar_space(node) * node.get_aabb()
	var floor_node: Node3D = model.find_child(String(JarGeometry.NODE_FLOOR), true, false) as Node3D
	if floor_node != null:
		floor_y = floor_node.position.y
	for mi: MeshInstance3D in [glass, starter, liner, band, smear]:
		if mi != null:
			var extras: Dictionary = mi.get_meta("extras", {}) as Dictionary
			contract_errors.append_array(JarGeometry.check_extras(StringName(mi.name), extras))
	for e: String in contract_errors:
		push_error("JarView contract: " + e)
	_make_materials()
	for cover: StringName in covers:
		_cover_seat[cover] = covers[cover].transform
	if covers.has(&"loose_lid"):
		lid_extras = covers[&"loose_lid"].get_meta("extras", {}) as Dictionary
	var spot: Node3D = model.find_child(String(NODE_SPOT_LID), true, false) as Node3D
	if spot != null:
		lid_spot = _jar_space(spot)
	pops = BubblePops.new()
	pops.name = "BubblePops"
	pops.floor_y = floor_y
	turn_node.add_child(pops)
	return contract_errors


func _bind_turn(model: Node3D) -> void:
	var parent: Node = model.get_parent()
	if parent != null and parent != self and parent is Node3D:
		turn_node = parent as Node3D
		return
	turn_node = Node3D.new()
	turn_node.name = "JarTurn"
	add_child(turn_node)
	if parent != null:
		parent.remove_child(model)
	turn_node.add_child(model)


## The jar's yaw (JarHold.basis()). Only World's _apply_jar_transform and ShareCapture call it.
func set_turn(b: Basis) -> void:
	if turn_node != null and not turn_node.basis.is_equal_approx(b):
		turn_node.basis = b


func _make_materials() -> void:
	quality = QualityTier.new(ReflectionCubemap.get_shared())
	starter_mat = ShaderMaterial.new()
	starter_mat.shader = load(STARTER_SHADER) as Shader
	side_mask_v2 = ResourceLoader.exists(SIDE_MASK_V2)
	starter_mat.set_shader_parameter(&"side_mask", load(SIDE_MASK_V2 if side_mask_v2 else SIDE_MASK) as Texture2D)
	starter_mat.set_shader_parameter(&"top_mask", load(TOP_MASK) as Texture2D)
	starter_mat.set_shader_parameter(&"p8_depth", close_depth)
	liner_mat = ShaderMaterial.new()
	liner_mat.shader = load(LINER_SHADER) as Shader
	liner_mat.set_shader_parameter(&"liner_mask", load(LINER_MASK) as Texture2D)
	if starter != null:
		starter.material_override = starter_mat
		starter.custom_aabb = JarGeometry.starter_aabb()
		var extras: Dictionary = starter.get_meta("extras", {}) as Dictionary
		var authored: float = float(extras.get("starter_authored_height_m", JarGeometry.STARTER_AUTHORED_H_M))
		var radius: float = float(extras.get("starter_radius_m", JarGeometry.STARTER_RADIUS_M))
		# 6D low fills (art §24.7.4): the foot's top, where the clamp's corner fillet sits.
		var foot: float = float(extras.get("starter_foot_top_m", STARTER_FOOT_TOP_M))
		for m: ShaderMaterial in starter_materials():
			m.set_shader_parameter(&"authored_h", authored)
			m.set_shader_parameter(&"starter_r", radius)
			m.set_shader_parameter(&"foot_top_m", foot)
	if liner != null:
		liner.material_override = liner_mat
		liner.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if smear != null:
		smear_mat = ShaderMaterial.new()
		smear_mat.shader = load(SMEAR_SHADER) as Shader
		smear.material_override = smear_mat
		smear.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		smear.visible = false
	if glass != null:
		glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var axis: Vector3 = glass.global_position if glass.is_inside_tree() else glass.position
		quality.set_shared(&"jar_axis", Vector2(axis.x, axis.z))
		set_tier(tier)
	if band != null:
		band.material_override = _standard(BAND_COLOR, 0.55)
	if counter != null:
		counter_mat = ShaderMaterial.new()
		counter_mat.shader = load(COUNTER_SHADER) as Shader
		counter_mat.set_shader_parameter(&"jar_radius", JarGeometry.OUTER_RADIUS_M)
		counter_mat.set_shader_parameter(&"oak_detail", load(COUNTER_DETAIL) as Texture2D)
		counter.material_override = counter_mat
	backdrop_mat = ShaderMaterial.new()
	backdrop_mat.shader = load(BACKDROP_SHADER) as Shader
	backdrop_mat.set_shader_parameter(&"wall_tex", load(WALL_TEX) as Texture2D)
	backdrop_mat.set_shader_parameter(&"night_tex", load(WALL_NIGHT_TEX) as Texture2D)
	if covers.has(&"loose_lid"):
		lid_mat = ShaderMaterial.new()
		lid_mat.shader = load(LID_WOOD_SHADER) as Shader
		lid_mat.set_shader_parameter(&"grain", load(LID_DETAIL) as Texture2D)
		covers[&"loose_lid"].material_override = lid_mat
	if covers.has(&"tight_lid"):
		var enamel: StandardMaterial3D = _standard(ENAMEL_COLOR, 0.35)
		enamel.clearcoat_enabled = true
		enamel.clearcoat = 0.6
		covers[&"tight_lid"].material_override = enamel
	if covers.has(&"cloth"):
		var cloth: MeshInstance3D = covers[&"cloth"]
		var linen: StandardMaterial3D = _standard(LINEN_COLOR, 0.85)
		linen.cull_mode = BaseMaterial3D.CULL_DISABLED
		linen.rim_enabled = true
		linen.rim = 0.4
		cloth.set_surface_override_material(0, linen)
		if cloth.mesh != null and cloth.mesh.get_surface_count() > 1:
			cloth.set_surface_override_material(1, _standard(TWINE_COLOR, 0.8))


func _standard(color: Color, roughness: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	return m


## The wide kitchen wall (kitchen_wall.glb, §18.2): the backdrop material on Kitchen_Wall.
func bind_wall(wall_root: Node3D) -> bool:
	var wall: MeshInstance3D = wall_root.find_child(String(WALL_NODE), true, false) as MeshInstance3D
	if wall == null or backdrop_mat == null:
		push_error("JarView: no Kitchen_Wall to bind")
		return false
	wall.material_override = backdrop_mat
	wall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return true


const BOX_SHADER: String = "res://src/view/shaders/box.gdshader"
const BOX_TEX: String = "res://assets/textures/place_proofing_box.png"
var box: MeshInstance3D
var box_mat: ShaderMaterial


## The proofing box (places.glb, §19.3): the box shader on Place_Proofing_Box, hidden until shown.
func bind_places(places_root: Node3D) -> bool:
	box = places_root.find_child("Place_Proofing_Box", true, false) as MeshInstance3D
	if box == null:
		push_error("JarView: no Place_Proofing_Box to bind")
		return false
	box_mat = ShaderMaterial.new()
	box_mat.shader = load(BOX_SHADER) as Shader
	box_mat.set_shader_parameter(&"box_tex", load(BOX_TEX) as Texture2D)
	var extras: Dictionary = box.get_meta("extras", {}) as Dictionary
	if extras.has("night_mult"):
		var nm: Array = extras["night_mult"]
		box_mat.set_shader_parameter(&"night_mult", Vector3(float(nm[0]), float(nm[1]), float(nm[2])))
	box.material_override = box_mat
	box.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	box.visible = false
	return true


## The set for a place blend: wall textures (a, plus b fading in), sill, box (art-direction §19).
func set_place_look(p: Dictionary, wall_b_mix: float, night_n: float) -> void:
	if counter_mat != null:
		counter_mat.set_shader_parameter(&"sill_k", float(p["sill"]))
		counter_mat.set_shader_parameter(&"box_k", float(p["box"]))
	if backdrop_mat != null:
		backdrop_mat.set_shader_parameter(&"place_mix", wall_b_mix)
	if box != null:
		var f: float = float(p["box"])
		box.visible = f > 0.001
		box_mat.set_shader_parameter(&"fade", f)
		box_mat.set_shader_parameter(&"night", night_n)
	if quality != null:
		quality.set_shared(&"fog", float(p["fog"]))


## Wall texture set a (shown) and b (fading in). Paths from PlacePresets.
func set_wall_textures(a_day: String, a_night: String, a_floor: Color, b_day: String, b_night: String, b_floor: Color) -> void:
	if backdrop_mat == null:
		return
	backdrop_mat.set_shader_parameter(&"wall_tex", _wall_tex(a_day))
	backdrop_mat.set_shader_parameter(&"night_tex", _wall_tex(a_night))
	backdrop_mat.set_shader_parameter(&"night_floor", a_floor)
	backdrop_mat.set_shader_parameter(&"wall_tex_b", _wall_tex(b_day))
	backdrop_mat.set_shader_parameter(&"night_tex_b", _wall_tex(b_night))
	backdrop_mat.set_shader_parameter(&"night_floor_b", b_floor)


## A wall texture, loaded the first time and kept (_wall_cache).
func _wall_tex(path: String) -> Texture2D:
	if not _wall_cache.has(path):
		_wall_cache[path] = load(path) as Texture2D
	return _wall_cache[path]


## Night factor for the wall (D-043), 0 day to 1 night.
func set_wall_night(n: float) -> void:
	if backdrop_mat != null:
		backdrop_mat.set_shader_parameter(&"night", n)


## The starter-shaped materials that take VisualParams uniforms.
func starter_materials() -> Array[ShaderMaterial]:
	return [starter_mat, liner_mat]


## Close-up bubbles' depth (art §25.2) for a camera zoom: 0 at the 1x home view, 1 from CLOSE_FULL_ZOOM.
static func close_depth_for(zoom: float) -> float:
	return smoothstep(CLOSE_FROM_ZOOM, CLOSE_FULL_ZOOM, zoom)


## Sets the starter's p8_depth from the camera's zoom (World, every frame). QA's dbg_close_bubbles_off holds it at
## 0. Only a change reaches the material.
func set_close_depth(zoom: float) -> void:
	var d: float = 0.0 if QualityTier.close_bubbles_off() else close_depth_for(zoom)
	if is_equal_approx(d, close_depth) or starter_mat == null:
		return
	close_depth = d
	starter_mat.set_shader_parameter(&"p8_depth", d)


## Shows a VisualParams. The band sits at the fed level (or at band_level_m while it snaps after a
## feed); the cover picks the visible lid node.
func apply_visuals(p: VisualParams, band_level_m: float = -1.0) -> void:
	visuals = p
	StarterUniforms.apply(p, starter_materials())
	if smear_mat != null:
		StarterUniforms.apply_smear(p, smear_mat)
	_update_smear()
	_pick_meshes()
	if pops != null:
		pops.set_params(p)
	if band != null:
		band.position.y = JarGeometry.band_y(floor_y, p.level_m if band_level_m < 0.0 else band_level_m)
	for cover: StringName in covers:
		covers[cover].visible = cover == p.cover
	if counter_mat != null:
		counter_mat.set_shader_parameter(&"starter_top", floor_y + JarGeometry.u_level(p))
		counter_mat.set_shader_parameter(&"lid_on", 1.0 if p.cover == &"loose_lid" or p.cover == &"tight_lid" else 0.0)


## The covers that are screw lids: JarLid moves them. The cloth stays.
const LID_COVERS: Array[StringName] = [&"loose_lid", &"tight_lid"]
const NODE_SPOT_LID: StringName = &"Spot_Lid"
## Each cover's local transform at bind: seated on the jar.
var _cover_seat: Dictionary[StringName, Transform3D] = {}


## The visible cover when it's a screw lid, else &"" (the cloth, or no cover node).
func lid_cover() -> StringName:
	return visuals.cover if visuals.cover in LID_COVERS and covers.has(visuals.cover) else &""


## A lid cover's seated transform in the anchor's space, through the jar's current turn.
func seated_lid(cover: StringName) -> Transform3D:
	var mi: MeshInstance3D = covers[cover]
	return _jar_space(mi.get_parent() as Node3D) * _cover_seat[cover]


## Puts every screw lid at `pose`, given in the jar's parent space, where the jar stands at `jar_xf` now
## (World's _apply_jar_transform): seated, unscrewing, carried or resting on the counter (JarLid.world_pose
## for each lid's own seat). Only the visible one shows.
func set_lid_poses(poses: Dictionary[StringName, Transform3D], jar_xf: Transform3D) -> void:
	for cover: StringName in poses:
		if not covers.has(cover):
			continue
		var mi: MeshInstance3D = covers[cover]
		var parent_xf: Transform3D = jar_xf * _jar_space(mi.get_parent() as Node3D)
		mi.transform = parent_xf.affine_inverse() * poses[cover]


## Each cover's box at rest in jar space, read at bind time, before anything moves a lid (D-079).
var _cover_rest_box: Dictionary[StringName, AABB] = {}


## The visible cover's box at rest, in jar space. Empty when no cover node matches.
func lid_rest_box() -> AABB:
	return _cover_rest_box.get(visuals.cover, AABB()) as AABB


## A model node's transform in jar space, from the transforms between them (no scene tree needed).
func _jar_space(n: Node3D) -> Transform3D:
	var t: Transform3D = Transform3D.IDENTITY
	var at: Node = n
	while at != null and at != self:
		if at is Node3D:
			t = (at as Node3D).transform * t
		at = at.get_parent()
	return t


## The smear shows while the sim has spilled grams, except during a feed (which wipes it) and in the empty jar.
func set_smear_blocked(blocked: bool) -> void:
	smear_blocked = blocked
	_update_smear()


func _update_smear() -> void:
	if smear != null:
		smear.visible = visuals != null and visuals.spill_g > 0.0 and not smear_blocked and not _empty


## The empty jar (after Discard, until Start again): no starter, no residue, no band, no pops, no smear.
func set_empty(empty: bool) -> void:
	_empty = empty
	_update_smear()
	for mi: MeshInstance3D in [starter, liner, band]:
		if mi != null:
			mi.visible = not empty
	if pops != null:
		pops.visible = not empty
		pops.set_process(not empty)


## Reduce motion turns off breathing and pops (ux-design.md §15).
func set_motion(on: bool) -> void:
	for m: ShaderMaterial in starter_materials():
		m.set_shader_parameter(&"motion_k", 1.0 if on else 0.0)
	if pops != null:
		pops.motion_on = on


## 6C: the jar's tip in degrees about its +Z (HandFeedView's hooch pour). The starter's surface and the hooch
## stay level with the world while the glass tips (tip_slope in starter_common).
func set_tip(deg: float, turn_deg: float = 0.0) -> void:
	var slope: float = tan(deg_to_rad(clampf(deg, -60.0, 60.0)))
	_tip_slope = slope
	_pick_meshes()
	# The world's +X seen from the turned jar (JarTurn's yaw undone): (cos, sin) of the turn.
	var a: float = deg_to_rad(turn_deg)
	var dir := Vector2(cos(a), sin(a))
	for m: ShaderMaterial in starter_materials():
		m.set_shader_parameter(&"tip_slope", slope)
		m.set_shader_parameter(&"tip_dir", dir)



## The brim meshes once something drawn can reach the shoulder, the pre-brim ones below it (they look exactly as
## before Phase 8). Without the old nodes in the model it keeps the brim meshes.
func _pick_meshes() -> void:
	var want: bool = _body_low == null or _liner_low == null or (visuals != null
			and JarGeometry.needs_brim_meshes(visuals, _tip_slope))
	if want == brim_meshes:
		return
	brim_meshes = want
	if starter != null:
		starter.mesh = _body_brim if want else _body_low
	if liner != null:
		liner.mesh = _liner_brim if want else _liner_low


## Freezes or frees the shader clock (captures and tests use a fixed time).
func set_time_override(t: float) -> void:
	visuals.time_override = t
	for m: ShaderMaterial in starter_materials():
		m.set_shader_parameter(&"time_override", t)


func set_tier(t: QualityTier.Tier) -> void:
	tier = t
	if glass != null and quality != null:
		glass.material_override = quality.material_for(t)


## The per-renderer grade (ViewLook) and the light directions the glass highlights follow.
func apply_look(look: ViewLook, key_dir: Vector3, rim_dir: Vector3) -> void:
	var graded: Array[ShaderMaterial] = starter_materials()
	if smear_mat != null:
		graded.append(smear_mat)
		smear_mat.set_shader_parameter(&"clearcoat_on", look.clearcoat_on)
	for m: ShaderMaterial in graded:
		m.set_shader_parameter(&"grade_saturation", look.starter_saturation)
		m.set_shader_parameter(&"grade_value", look.starter_value)
	starter_mat.set_shader_parameter(&"key_dir_world", key_dir)
	starter_mat.set_shader_parameter(&"backlight_k", look.backlight_k)
	starter_mat.set_shader_parameter(&"clearcoat_on", look.clearcoat_on)
	starter_mat.set_shader_parameter(&"pocket_tilt", look.pocket_tilt)
	starter_mat.set_shader_parameter(&"pocket_k", look.pocket_k)
	starter_mat.set_shader_parameter(&"cap_spec", look.cap_spec)
	starter_mat.set_shader_parameter(&"cap_value", look.cap_value)
	starter_mat.set_shader_parameter(&"hooch_value", look.hooch_value)
	starter_mat.set_shader_parameter(&"hooch_desat", look.hooch_desat)
	starter_mat.set_shader_parameter(&"hooch_dark_lift", look.hooch_dark_lift)
	starter_mat.set_shader_parameter(&"flake_k", look.flake_k)
	starter_mat.set_shader_parameter(&"flake_desat", look.flake_desat)
	if backdrop_mat != null:
		backdrop_mat.set_shader_parameter(&"energy", look.backdrop_energy)
		backdrop_mat.set_shader_parameter(&"night_gain", look.wall_night_gain)
		backdrop_mat.set_shader_parameter(&"night_keep_hue", look.wall_keep_hue)
		backdrop_mat.set_shader_parameter(&"lamp_color", look.wall_lamp_color)
		backdrop_mat.set_shader_parameter(&"night_floor", Color("#1A1310") * look.wall_floor_mul)
	if box_mat != null:
		box_mat.set_shader_parameter(&"energy", look.box_energy)
		box_mat.set_shader_parameter(&"saturation", look.box_saturation)
		box_mat.set_shader_parameter(&"night_k", look.box_night_k)
	if counter_mat != null:
		counter_mat.set_shader_parameter(&"sill_value", look.sill_value)
		counter_mat.set_shader_parameter(&"grade_value", look.dressing_value)
		counter_mat.set_shader_parameter(&"key_dir", key_dir)
	if lid_mat != null:
		lid_mat.set_shader_parameter(&"grade_value", look.dressing_value)
		lid_mat.set_shader_parameter(&"grade_saturation", look.lid_saturation)
	if quality != null:
		quality.set_shared(&"reflection_strength", look.glass_reflection)
		quality.set_shared(&"spec_strength", look.glass_spec)
		quality.set_shared(&"edge_absorb", look.glass_edge_absorb)
		quality.set_shared(&"key_dir", key_dir)
		quality.set_shared(&"rim_dir", rim_dir)


## Dev only: a stock StandardMaterial3D starter, to tell our shader apart from the pipeline.
func use_stock_starter(on: bool) -> void:
	if starter == null:
		return
	if on:
		var stock := StandardMaterial3D.new()
		stock.albedo_color = Color(visuals.tint.r, visuals.tint.g, visuals.tint.b)
		stock.roughness = 0.45
		starter.material_override = stock
	else:
		starter.material_override = starter_mat
