class_name PourStreams
extends Node3D
## The pour streams of a hand feed (art-direction §25.1 and §25.8.2, architecture §18.8): water from the jug, flour
## from a bag, and the starter or its hooch from the tipped jar. Each is one static mesh built here once and bent in
## its vertex shader from uniforms (spout, exit velocity, gravity, landing height, rate, start and stop clocks), so no
## mesh is rebuilt per frame. Opaque pass only (D-009): the flour uses alpha scissor. No GPUParticles, no screen
## reads, one stream at a time, at most 64 particle instances and 2 systems (art §9).
##
## HandFeedView drives it: pour() every frame something flows, stop() when it stops, step() every frame. Positions
## are in HandFeedView's space: this node and its meshes sit at identity under it.
##
## The landing is aimed: a real jet from the jug would hit the far glass, and a slow rope from a slightly tipped jar
## would miss the bowl. aim() bends the exit velocity so the stream lands inside the mouth or the bowl, a stylized
## cheat (art §25.1 "Jar side"). The thickness still follows the nominal exit speed.
##
## Reduce motion drops the splash (the crown, the ripples, the droplets) and the dust puff. QA's A/B switch
## QualityTier.streams_off() hides every stream while the pour, its grams and its sound go on.

enum Kind { NONE, WATER, HOOCH, FLOUR, STARTER }

const GRAVITY: float = 9.81
## Meshes (art §25.8.2): sides or columns x rings.
const WATER_SIDES: int = 14
const WATER_RINGS: int = 40
const STARTER_SIDES: int = 16
const STARTER_RINGS: int = 64
const FLOUR_COLUMNS: int = 9
const FLOUR_RINGS: int = 40
const LANDING_SEGMENTS: int = 24
const LANDING_RINGS: int = 7
const MOUND_SEGMENTS: int = 24
const MOUND_RINGS: int = 8
const DROPS: int = 8
const CLUMPS: int = 6
const PUFF: int = 48
## Nominal exit speeds, m/s, and the angle below the lip's axis (art §25.1). The jar's streams leave along its tip.
const EXIT_SPEED: Dictionary[Kind, float] = {
	Kind.WATER: 0.30, Kind.HOOCH: 0.15, Kind.FLOUR: 0.12, Kind.STARTER: 0.06,
}
const EXIT_DOWN_DEG: Dictionary[Kind, float] = {Kind.WATER: 30.0, Kind.FLOUR: 40.0}
## Every vertex moves in the shader: one box over the whole feed set, so nothing is culled by the static mesh's bounds.
const BOUNDS: AABB = AABB(Vector3(-0.32, -0.05, -0.32), Vector3(0.64, 0.45, 0.64))
## The flour's mound where it lands: r 11.5 mm, 4.8 mm high, grown over MOUND_G of flour, flattened after the pour.
const MOUND_R_M: float = 0.0115
const MOUND_H_M: float = 0.0048
const MOUND_G: float = 12.0
const MOUND_SINK_S: float = 1.0
## The rope's coil grows to COIL_TURNS over COIL_G poured.
const COIL_TURNS: float = 1.8
const COIL_G: float = 40.0
## The puddle and the splash linger this long after the tail lands.
const LINGER_S: float = 0.6
## Liquid colors (art §25.1): facing, grazing, streaks.
const WATER_FACING: Color = Color("A3B8C1")
const WATER_GRAZING: Color = Color("64808D")
const WATER_STREAK: Color = Color("EEF4F6")
## The paste's stretched bubbles against its own color (art: #C4AA80 on #E5D3A9).
const BUBBLE_K: Color = Color(0.769 / 0.898, 0.667 / 0.827, 0.502 / 0.663)

const SHADER_WATER: String = "res://src/view/shaders/pour_water.gdshader"
const SHADER_LANDING: String = "res://src/view/shaders/pour_landing.gdshader"
const SHADER_DROPS: String = "res://src/view/shaders/pour_drops.gdshader"
const SHADER_FLOUR: String = "res://src/view/shaders/pour_flour.gdshader"
const SHADER_CLUMPS: String = "res://src/view/shaders/pour_clumps.gdshader"
const SHADER_STARTER: String = "res://src/view/shaders/pour_starter.gdshader"

var water: MeshInstance3D
var landing: MeshInstance3D
var drops: MultiMeshInstance3D
var flour: MeshInstance3D
var clumps: MultiMeshInstance3D
var puff: CPUParticles3D
var mound: MeshInstance3D
var starter: MeshInstance3D

var water_mat: ShaderMaterial
var hooch_mat: ShaderMaterial
var landing_mat: ShaderMaterial
var drops_mat: ShaderMaterial
var flour_mat: ShaderMaterial
var clumps_mat: ShaderMaterial
var starter_mat: ShaderMaterial
var mound_mat: StandardMaterial3D
var puff_mat: StandardMaterial3D

var reduce_motion: bool = false

## What pours (or is still falling after a stop), its clocks and its grams.
var kind: Kind = Kind.NONE
var _t_start: float = 0.0
var _t_stop: float = -1.0
var _clock: float = 0.0
var _grams: float = 0.0
var _landed_g: float = 0.0
var _spout: Vector3 = Vector3.ZERO
var _exit_vel: Vector3 = Vector3.DOWN * 0.1
var _land_y: float = 0.0
var _rate: float = 0.0


func _init() -> void:
	name = "PourStreams"
	water_mat = _shader_mat(SHADER_WATER)
	hooch_mat = _shader_mat(SHADER_WATER)
	landing_mat = _shader_mat(SHADER_LANDING)
	drops_mat = _shader_mat(SHADER_DROPS)
	flour_mat = _shader_mat(SHADER_FLOUR)
	clumps_mat = _shader_mat(SHADER_CLUMPS)
	starter_mat = _shader_mat(SHADER_STARTER)
	water_mat.set_shader_parameter(&"facing_color", WATER_FACING)
	water_mat.set_shader_parameter(&"grazing_color", WATER_GRAZING)
	water_mat.set_shader_parameter(&"streak_color", WATER_STREAK)
	water = _mesh_node("PourWater", tube_mesh(WATER_SIDES, WATER_RINGS), water_mat)
	landing = _mesh_node("PourLanding", disc_mesh(LANDING_SEGMENTS, LANDING_RINGS, false), landing_mat)
	drops = _multi_node("PourDrops", DROPS, drops_mat)
	flour = _mesh_node("PourFlour", ribbon_mesh(FLOUR_COLUMNS, FLOUR_RINGS), flour_mat)
	clumps = _multi_node("PourClumps", CLUMPS, clumps_mat)
	starter = _mesh_node("PourStarter", tube_mesh(STARTER_SIDES, STARTER_RINGS), starter_mat)
	mound_mat = StandardMaterial3D.new()
	mound_mat.roughness = 1.0
	mound_mat.metallic_specular = 0.0
	mound_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mound = _mesh_node("PourMound", disc_mesh(MOUND_SEGMENTS, MOUND_RINGS, true), mound_mat)
	mound.custom_aabb = AABB()
	_make_puff()
	_hide_all()


# ------------------------------------------------------------------ driving

## Something pours this frame: `k` from `spout` at `exit_vel` (from aim()), landing at height `land_y`, at `rate`
## g/s. A new kind starts a new stream from the lip, except the jar's hooch giving way to its starter.
func pour(k: Kind, spout: Vector3, exit_vel: Vector3, land_y: float, rate: float, delta: float) -> void:
	var same_lip: bool = (kind == Kind.HOOCH and k == Kind.STARTER) or (kind == Kind.STARTER and k == Kind.HOOCH)
	if (k != kind and not same_lip) or _t_stop >= 0.0:
		_t_start = 0.0
		_grams = 0.0
		_landed_g = 0.0
	else:
		_t_start += delta
	kind = k
	_t_stop = -1.0
	_spout = spout
	_exit_vel = exit_vel
	_land_y = land_y
	_rate = rate
	_grams += rate * delta
	if _t_start >= fall_time(spout.y, exit_vel.y, land_y):
		_landed_g += rate * delta


## The flow stopped: the stream leaves the lip and its tail falls from where it was.
func stop() -> void:
	if kind != Kind.NONE and _t_stop < 0.0:
		_t_stop = 0.0


## Gone at once (the exit, a reset).
func cut() -> void:
	kind = Kind.NONE
	_t_stop = -1.0
	_hide_all()


## Still showing something: a stream, its falling tail, or its landing settling.
func busy() -> bool:
	return kind != Kind.NONE


func step(delta: float) -> void:
	_clock += delta
	if kind == Kind.NONE:
		return
	var tf: float = fall_time(_spout.y, _exit_vel.y, _land_y)
	if _t_stop >= 0.0:
		_t_stop += delta
		if _t_stop > tf + _linger_s():
			cut()
			return
	if QualityTier.streams_off():
		_hide_all()
		return
	_show(tf)


func _linger_s() -> float:
	match kind:
		Kind.FLOUR:
			return MOUND_SINK_S
		Kind.STARTER:
			return 0.4
	return LINGER_S


func _show(tf: float) -> void:
	var liquid: bool = kind == Kind.WATER or kind == Kind.HOOCH
	water.visible = liquid
	water.material_override = hooch_mat if kind == Kind.HOOCH else water_mat
	landing.visible = liquid and _t_start > tf
	drops.visible = liquid and not reduce_motion and _t_start > tf
	flour.visible = kind == Kind.FLOUR
	clumps.visible = kind == Kind.FLOUR
	starter.visible = kind == Kind.STARTER
	var falling: Array[ShaderMaterial] = []
	if liquid:
		falling = [water.material_override as ShaderMaterial, landing_mat, drops_mat]
		landing_mat.set_shader_parameter(&"splash_on", 0.0 if reduce_motion else 1.0)
	elif kind == Kind.FLOUR:
		falling = [flour_mat, clumps_mat]
	else:
		falling = [starter_mat]
		starter_mat.set_shader_parameter(&"coil_turns", COIL_TURNS * clampf(_grams / COIL_G, 0.0, 1.0))
	for m: ShaderMaterial in falling:
		m.set_shader_parameter(&"spout", _spout)
		m.set_shader_parameter(&"exit_vel", _exit_vel)
		m.set_shader_parameter(&"gravity", GRAVITY)
		m.set_shader_parameter(&"land_y", _land_y)
		m.set_shader_parameter(&"exit_speed", EXIT_SPEED[kind])
		m.set_shader_parameter(&"rate", _rate)
		m.set_shader_parameter(&"t_start", _t_start)
		m.set_shader_parameter(&"t_stop", _t_stop)
		m.set_shader_parameter(&"t_now", _clock)
	_show_flour_landing(tf)


## The mound and the puff where flour lands (art §25.1 "Flour").
func _show_flour_landing(tf: float) -> void:
	var on: bool = kind == Kind.FLOUR and _t_start > tf
	var land: Vector3 = landing_point()
	var k: float = pow(clampf(_landed_g / MOUND_G, 0.0, 1.0), 1.0 / 3.0)
	var sink: float = clampf((_t_stop - tf) / MOUND_SINK_S, 0.0, 1.0) if _t_stop >= 0.0 else 0.0
	mound.visible = on and k > 0.0 and sink < 1.0
	if mound.visible:
		mound.transform = Transform3D(Basis.from_scale(Vector3(MOUND_R_M * k, MOUND_H_M * k * (1.0 - sink),
				MOUND_R_M * k)), Vector3(land.x, _land_y - 0.0003, land.z))
	var dust: bool = on and not reduce_motion and _t_stop < 0.0
	puff.visible = on and not reduce_motion
	puff.position = Vector3(land.x, _land_y + 0.001, land.z)
	if puff.emitting != dust:
		puff.emitting = dust


func set_flour_color(c: Color) -> void:
	flour_mat.set_shader_parameter(&"flour_color", c)
	clumps_mat.set_shader_parameter(&"flour_color", c)
	mound_mat.albedo_color = c
	puff_mat.albedo_color = c


func set_paste_color(c: Color) -> void:
	starter_mat.set_shader_parameter(&"paste_color", c)
	starter_mat.set_shader_parameter(&"bubble_color", Color(c.r * BUBBLE_K.r, c.g * BUBBLE_K.g, c.b * BUBBLE_K.b))


## The hooch is the water's tube in the hooch's own color.
func set_hooch_color(c: Color) -> void:
	hooch_mat.set_shader_parameter(&"facing_color", c)
	hooch_mat.set_shader_parameter(&"grazing_color", c.darkened(0.35))
	hooch_mat.set_shader_parameter(&"streak_color", c.lightened(0.4))


## Where the current stream lands (the shaders' path at its fall time).
func landing_point() -> Vector3:
	var tf: float = fall_time(_spout.y, _exit_vel.y, _land_y)
	return path_at(_spout, _exit_vel, tf)


# ------------------------------------------------------------------ the physics (shared with the shaders)

## Seconds from height `y0`, leaving at vertical speed `vy`, down to `land_y` (pour_common.gdshaderinc fall_time()).
static func fall_time(y0: float, vy: float, land_y: float) -> float:
	var h: float = maxf(y0 - land_y, 0.0)
	var down: float = -vy
	return (-down + sqrt(down * down + 2.0 * GRAVITY * h)) / GRAVITY


static func path_at(spout: Vector3, exit_vel: Vector3, tau: float) -> Vector3:
	return spout + exit_vel * tau + Vector3(0.0, -0.5 * GRAVITY * tau * tau, 0.0)


## The exit direction `down_deg` below a lip's axis, in the axis' vertical plane.
static func exit_dir(axis: Vector3, down_deg: float) -> Vector3:
	var h := Vector3(axis.x, 0.0, axis.z)
	if h.length() < 1e-5:
		return Vector3.DOWN
	var below: float = asin(clampf(-axis.normalized().y, -1.0, 1.0)) + deg_to_rad(down_deg)
	below = clampf(below, -PI * 0.5, PI * 0.5)
	return h.normalized() * cos(below) + Vector3.DOWN * sin(below)


## The exit velocity for a stream leaving `spout` along `dir` at `speed`, its landing at `land_y` kept within
## `max_r` of `center` (x and z): the horizontal speed is bent just enough, the vertical one kept.
static func aim(spout: Vector3, dir: Vector3, speed: float, land_y: float, center: Vector3, max_r: float) -> Vector3:
	var v: Vector3 = dir.normalized() * speed
	var tf: float = fall_time(spout.y, v.y, land_y)
	if tf <= 1e-4:
		return v
	var land: Vector3 = path_at(spout, v, tf)
	var off := Vector2(land.x - center.x, land.z - center.z)
	if off.length() <= max_r:
		return v
	var want := Vector2(center.x, center.z) + off.normalized() * maxf(max_r, 0.0)
	return Vector3((want.x - spout.x) / tf, v.y, (want.y - spout.z) / tf)


# ------------------------------------------------------------------ budget

## Triangles of what shows now (art §25.8.2, D-131's 19k feed budget).
func shown_tris() -> int:
	var n: int = 0
	for mi: MeshInstance3D in [water, landing, flour, mound, starter]:
		if mi.visible:
			n += mesh_tris(mi.mesh)
	for mm: MultiMeshInstance3D in [drops, clumps]:
		if mm.visible:
			n += mesh_tris(mm.multimesh.mesh) * mm.multimesh.instance_count
	if puff.visible:
		n += mesh_tris(puff.mesh) * puff.amount
	return n


## Each stream's triangles, everything it can show at once.
func kind_tris(k: Kind) -> int:
	match k:
		Kind.WATER, Kind.HOOCH:
			return mesh_tris(water.mesh) + mesh_tris(landing.mesh) + mesh_tris(drops.multimesh.mesh) * DROPS
		Kind.FLOUR:
			return mesh_tris(flour.mesh) + mesh_tris(clumps.multimesh.mesh) * CLUMPS + mesh_tris(mound.mesh) \
					+ mesh_tris(puff.mesh) * PUFF
		Kind.STARTER:
			return mesh_tris(starter.mesh)
	return 0


static func mesh_tris(m: Mesh) -> int:
	var n: int = 0
	for s: int in m.get_surface_count():
		var arr: Array = m.surface_get_arrays(s)
		var count: int = (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		if arr[Mesh.ARRAY_INDEX] != null:
			count = (arr[Mesh.ARRAY_INDEX] as PackedInt32Array).size()
		n += count / 3
	return n


# ------------------------------------------------------------------ meshes, built once

## A tube with no caps: `sides` + 1 columns (the seam repeats for its UVs) by `rings`. UV.x = angle 0 to 1,
## UV.y = s 0 to 1. Positions are left at 0: the shader places every vertex. Clockwise from outside (Godot's front).
static func tube_mesh(sides: int, rings: int) -> ArrayMesh:
	var uvs := PackedVector2Array()
	for j: int in rings:
		for i: int in sides + 1:
			uvs.append(Vector2(float(i) / sides, float(j) / (rings - 1)))
	var idx := PackedInt32Array()
	for j: int in rings - 1:
		for i: int in sides:
			var a: int = j * (sides + 1) + i
			var b: int = a + 1
			var c: int = a + sides + 1
			var d: int = c + 1
			idx.append_array([a, c, b, b, c, d])
	return _array_mesh(uvs, idx)


## A ribbon `columns` across by `rings` along. UV.x = across 0 to 1, UV.y = s.
static func ribbon_mesh(columns: int, rings: int) -> ArrayMesh:
	var uvs := PackedVector2Array()
	for j: int in rings:
		for i: int in columns:
			uvs.append(Vector2(float(i) / (columns - 1), float(j) / (rings - 1)))
	var idx := PackedInt32Array()
	for j: int in rings - 1:
		for i: int in columns - 1:
			var a: int = j * columns + i
			idx.append_array([a, a + columns, a + 1, a + 1, a + columns, a + columns + 1])
	return _array_mesh(uvs, idx)


## A disc of `segments` around by `rings` out: a center fan, then quads. UV.x = angle 0 to 1, UV.y = radius 0 to 1.
## `shaped` builds the flour mound's unit cone (radius 1, height 1, a little noise) with real positions and
## normals; otherwise positions are left to the shader.
static func disc_mesh(segments: int, rings: int, shaped: bool) -> ArrayMesh:
	var uvs := PackedVector2Array([Vector2(0.0, 0.0)])
	var pos := PackedVector3Array([Vector3(0.0, 1.0, 0.0)])
	var nor := PackedVector3Array([Vector3.UP])
	for j: int in range(1, rings + 1):
		var rho: float = float(j) / rings
		for i: int in segments + 1:
			var u: float = float(i) / segments
			uvs.append(Vector2(u, rho))
			var a: float = u * TAU
			var wob: float = 1.0 + 0.12 * sin(3.0 * a + 1.3) * sin(5.0 * a + 0.4) * (1.0 - rho)
			var h: float = pow(1.0 - rho, 1.4) * wob
			var slope: float = 1.4 * pow(maxf(1.0 - rho, 0.0), 0.4) * wob
			pos.append(Vector3(rho * cos(a), h, rho * sin(a)))
			nor.append(Vector3(slope * cos(a), 1.0, slope * sin(a)).normalized())
	var idx := PackedInt32Array()
	# Clockwise seen from above, so the front faces up.
	for i: int in segments:
		idx.append_array([0, 1 + i, 2 + i])
	for j: int in rings - 1:
		for i: int in segments:
			var a: int = 1 + j * (segments + 1) + i
			var c: int = a + segments + 1
			idx.append_array([a, c, a + 1, a + 1, c, c + 1])
	if not shaped:
		return _array_mesh(uvs, idx)
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = pos
	arr[Mesh.ARRAY_NORMAL] = nor
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


## A 20-triangle unit sphere (an icosahedron), for the droplets and the clumps.
static func icosa_mesh() -> ArrayMesh:
	var t: float = (1.0 + sqrt(5.0)) * 0.5
	var raw: Array[Vector3] = [
		Vector3(-1, t, 0), Vector3(1, t, 0), Vector3(-1, -t, 0), Vector3(1, -t, 0),
		Vector3(0, -1, t), Vector3(0, 1, t), Vector3(0, -1, -t), Vector3(0, 1, -t),
		Vector3(t, 0, -1), Vector3(t, 0, 1), Vector3(-t, 0, -1), Vector3(-t, 0, 1),
	]
	var pos := PackedVector3Array()
	for p: Vector3 in raw:
		pos.append(p.normalized())
	var idx := PackedInt32Array([0, 11, 5, 0, 5, 1, 0, 1, 7, 0, 7, 10, 0, 10, 11, 1, 5, 9, 5, 11, 4, 11, 10, 2,
			10, 7, 6, 7, 1, 8, 3, 9, 4, 3, 4, 2, 3, 2, 6, 3, 6, 8, 3, 8, 9, 4, 9, 5, 2, 4, 11, 6, 2, 10, 8, 6, 7,
			9, 8, 1])
	# That list winds counterclockwise from outside: swap two corners, so the front faces out in Godot.
	for f: int in idx.size() / 3:
		var k: int = idx[f * 3 + 1]
		idx[f * 3 + 1] = idx[f * 3 + 2]
		idx[f * 3 + 2] = k
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = pos
	arr[Mesh.ARRAY_NORMAL] = pos
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


static func _array_mesh(uvs: PackedVector2Array, idx: PackedInt32Array) -> ArrayMesh:
	var pos := PackedVector3Array()
	pos.resize(uvs.size())
	var nor := PackedVector3Array()
	nor.resize(uvs.size())
	nor.fill(Vector3.UP)
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = pos
	arr[Mesh.ARRAY_NORMAL] = nor
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


func _shader_mat(path: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(path) as Shader
	return m


func _mesh_node(n: String, mesh: Mesh, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = n
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = BOUNDS
	add_child(mi)
	return mi


func _multi_node(n: String, count: int, mat: Material) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = icosa_mesh()
	mm.instance_count = count
	for i: int in count:
		mm.set_instance_transform(i, Transform3D.IDENTITY)
	mm.custom_aabb = BOUNDS
	var mi := MultiMeshInstance3D.new()
	mi.name = n
	mi.multimesh = mm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = BOUNDS
	add_child(mi)
	return mi


## The dust puff (art §25.1): 48 small round quads, r 0.7 to 2.2 mm, rising up to about 20 mm. Opaque with alpha
## scissor on a round mask; they fade by shrinking, not by alpha (D-009).
func _make_puff() -> void:
	puff = CPUParticles3D.new()
	puff.name = "PourPuff"
	puff.amount = PUFF
	puff.lifetime = 0.7
	puff.local_coords = false
	puff.emitting = false
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	puff.mesh = q
	puff_mat = StandardMaterial3D.new()
	puff_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	# Without this the billboard drops the particles' scale and every quad draws 1 m wide.
	puff_mat.billboard_keep_scale = true
	puff_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	puff_mat.alpha_scissor_threshold = 0.5
	puff_mat.roughness = 1.0
	puff_mat.metallic_specular = 0.0
	var g := GradientTexture2D.new()
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(1.0, 0.5)
	g.width = 32
	g.height = 32
	var grad := Gradient.new()
	grad.set_color(0, Color(1, 1, 1, 1))
	grad.set_color(1, Color(1, 1, 1, 0))
	g.gradient = grad
	puff_mat.albedo_texture = g
	puff.material_override = puff_mat
	puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	puff.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	puff.emission_sphere_radius = 0.004
	puff.direction = Vector3.UP
	puff.spread = 25.0
	puff.initial_velocity_min = 0.03
	puff.initial_velocity_max = 0.075
	puff.gravity = Vector3(0.0, -0.15, 0.0)
	puff.damping_min = 0.05
	puff.damping_max = 0.1
	puff.scale_amount_min = 0.0014
	puff.scale_amount_max = 0.0044
	var shrink := Curve.new()
	shrink.add_point(Vector2(0.0, 1.0))
	shrink.add_point(Vector2(1.0, 0.0))
	puff.scale_amount_curve = shrink
	puff.visibility_aabb = BOUNDS
	add_child(puff)


func _hide_all() -> void:
	for n: Node in get_children():
		(n as GeometryInstance3D).visible = false
	if puff != null and puff.emitting:
		puff.emitting = false
