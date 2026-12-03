class_name InspectSpoon
extends Node3D
## The consistency inspection's spoon (ux-design §10, AC-17.5): while the camera moves to the jar mouth
## the lid lifts and slides aside, then a spoon dips into the starter, lifts a strand and lets it fall,
## and leaves. The lid goes back on. Child of the Jar (jar space, floor at floor_y).
## - The spoon only says where it wants the lid (lid_now). World moves it, together with any other
##   mover (D-079), so the two never fight over it.
## - The strand and the spoonful take the starter's tint. The motion is the same for every state:
##   the readout's words say how this starter behaves, the spoon only shows where to look.
## - Never at mold or in an empty jar (World checks before start()).
## - Reduce motion: a still spoon held over the starter, the strand at full stretch, until stop().
## Opaque everywhere, so it never sorts against the glass (D-009).

## The camera's move to the mouth (OrbitCamera.FOCUS_S). The lid comes off meanwhile.
const WAIT_S: float = 0.5
const DIP_S: float = 0.4
const LIFT_S: float = 1.0
const DROP_S: float = 0.35
const HOLD_S: float = 0.3
const OUT_S: float = 0.45
## The bowl's height above the surface: before the dip, at the top of the lift, and out of frame.
const ABOVE_M: float = 0.05
const DIP_M: float = -0.004
const LIFT_M: float = 0.045
const OUT_M: float = 0.12
## Strand radius where it leaves the starter and where it meets the bowl, at full stretch.
const STRAND_BASE_R_M: float = 0.0026
const STRAND_TIP_R_M: float = 0.0009
## Where the bowl works: a little off center, toward the camera's right.
const BOWL_XZ: Vector2 = Vector2(0.006, 0.004)
const HANDLE_LEAN_DEG: float = 10.0
## Long enough to leave the top of the 50 degree close-up, so it never ends in mid air.
const HANDLE_M: float = 0.2
const STEEL: Color = Color(0.78, 0.79, 0.80)
const CREAM: Color = Color(0.93, 0.89, 0.80)

var floor_y: float = JarGeometry.FLOOR_Y_M
## Starter surface height in jar space, set by start().
var top_y: float = 0.1
var reduce_motion: bool = false
var t: float = -1.0
## The spoon's pivot at the bowl's center; bowl, handle and spoonful hang from it.
var spoon: Node3D
var bowl: MeshInstance3D
var handle: MeshInstance3D
var spoonful: MeshInstance3D
var strand: MeshInstance3D
var _cream: StandardMaterial3D


## Total length of the animated version.
static func duration() -> float:
	return WAIT_S + DIP_S + LIFT_S + DROP_S + HOLD_S + OUT_S


func _init() -> void:
	name = "InspectSpoon"
	visible = false
	var steel := StandardMaterial3D.new()
	steel.albedo_color = STEEL
	steel.metallic = 0.85
	steel.roughness = 0.3
	_cream = StandardMaterial3D.new()
	_cream.albedo_color = CREAM
	_cream.roughness = 0.55
	spoon = Node3D.new()
	spoon.name = "Spoon"
	add_child(spoon)
	var bowl_mesh := SphereMesh.new()
	bowl_mesh.radius = 0.010
	bowl_mesh.height = 0.007
	bowl_mesh.material = steel
	bowl = _mesh("Bowl", bowl_mesh)
	bowl.scale = Vector3(1.0, 1.0, 1.4)
	var handle_mesh := CylinderMesh.new()
	handle_mesh.top_radius = 0.0022
	handle_mesh.bottom_radius = 0.0026
	handle_mesh.height = HANDLE_M
	handle_mesh.material = steel
	handle = _mesh("Handle", handle_mesh)
	# Leans toward the camera's right, out of the jar mouth. 10 degrees clears the rim (inner radius
	# 38.5 mm) from the lowest surface: 6 mm + tan(10) x 134 mm = 30 mm. 18 degrees grazed it.
	handle.basis = Basis(Vector3(0.0, 0.0, 1.0), deg_to_rad(-HANDLE_LEAN_DEG))
	handle.position = handle.basis * Vector3(0.0, HANDLE_M * 0.5, 0.0) + Vector3(0.0, 0.002, 0.0)
	var full_mesh := SphereMesh.new()
	full_mesh.radius = 0.0075
	full_mesh.height = 0.005
	full_mesh.material = _cream
	spoonful = _mesh("Spoonful", full_mesh)
	spoonful.scale = Vector3(1.0, 1.0, 1.35)
	spoonful.position = Vector3(0.0, 0.0015, 0.0)
	var strand_mesh := CylinderMesh.new()
	strand_mesh.top_radius = STRAND_TIP_R_M / STRAND_BASE_R_M
	strand_mesh.bottom_radius = 1.0
	strand_mesh.height = 1.0
	strand_mesh.radial_segments = 12
	strand_mesh.rings = 1
	strand_mesh.material = _cream
	strand = MeshInstance3D.new()
	strand.name = "Strand"
	strand.mesh = strand_mesh
	strand.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(strand)
	for mi: MeshInstance3D in [bowl, handle, spoonful]:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _mesh(node_name: String, mesh: Mesh) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = mesh
	spoon.add_child(mi)
	return mi


func active() -> bool:
	return t >= 0.0


## Starts over the starter whose surface is at `surface_y` (jar space), tinted like it.
func start(surface_y: float, tint: Color, p_reduce_motion: bool) -> void:
	top_y = surface_y
	reduce_motion = p_reduce_motion
	_cream.albedo_color = Color(CREAM.r * tint.r, CREAM.g * tint.g, CREAM.b * tint.b)
	t = 0.0
	visible = true
	_pose(0.0)


## Ends at once (the focus was released): spoon gone. Its lid is World's to put back (lid_k first).
func stop() -> void:
	if t < 0.0:
		return
	t = -1.0
	visible = false


func step(dt: float) -> void:
	if t < 0.0:
		return
	if reduce_motion:
		_pose(0.0)
		return
	t += dt
	if t >= duration():
		stop()
		return
	_pose(t)


## Bowl height above the surface (m) and the strand's top end above the surface (m, 0 = none) at time x.
## Reduce motion holds the top of the lift.
func shape_at(x: float) -> Vector2:
	if reduce_motion:
		return Vector2(LIFT_M, LIFT_M)
	var a: float = WAIT_S
	if x < a:
		return Vector2(ABOVE_M, 0.0)
	if x < a + DIP_S:
		return Vector2(lerpf(ABOVE_M, DIP_M, _smooth((x - a) / DIP_S)), 0.0)
	a += DIP_S
	if x < a + LIFT_S:
		var h: float = lerpf(DIP_M, LIFT_M, _smooth((x - a) / LIFT_S))
		return Vector2(h, maxf(h, 0.0))
	a += LIFT_S
	if x < a + DROP_S:
		# The strand lets go of the bowl and falls back into the starter.
		var k: float = (x - a) / DROP_S
		return Vector2(LIFT_M, LIFT_M * (1.0 - k * k))
	a += DROP_S
	if x < a + HOLD_S:
		return Vector2(LIFT_M, 0.0)
	a += HOLD_S
	return Vector2(lerpf(LIFT_M, OUT_M, _smooth(clampf((x - a) / OUT_S, 0.0, 1.0))), 0.0)


## Lid lift and lid aside (0..1 each) at time x: off during the camera move, back on as the spoon leaves.
## The first half lifts it, the second slides it aside, and the reverse going back (LidOpener.pose_for).
func lid_at(x: float) -> Vector2:
	return LidOpener.pose_for(lid_k_at(x))


## Where the lid is on its trip (0 on, 1 lifted and aside) at time x.
func lid_k_at(x: float) -> float:
	if reduce_motion:
		return 1.0
	var back: float = WAIT_S + DIP_S + LIFT_S + DROP_S + HOLD_S
	if x < WAIT_S:
		return clampf(x / WAIT_S, 0.0, 1.0)
	if x < back:
		return 1.0
	return 1.0 - clampf((x - back) / OUT_S, 0.0, 1.0)


## The lid the spoon wants right now: none once it has gone.
func lid_now() -> Vector2:
	return lid_at(t) if t >= 0.0 else Vector2.ZERO


## Its trip position right now, 0 once it has gone.
func lid_k() -> float:
	return lid_k_at(t) if t >= 0.0 else 0.0


func _pose(x: float) -> void:
	var s: Vector2 = shape_at(x)
	spoon.position = Vector3(BOWL_XZ.x, top_y + s.x, BOWL_XZ.y)
	var reach: float = s.y
	strand.visible = reach > 0.0005
	if strand.visible:
		# Thins as it stretches, down to 60% of the base radius at full stretch.
		var r: float = STRAND_BASE_R_M * lerpf(1.0, 0.6, clampf(reach / LIFT_M, 0.0, 1.0))
		strand.scale = Vector3(r, reach, r)
		strand.position = Vector3(BOWL_XZ.x, top_y + reach * 0.5, BOWL_XZ.y)


## The strand's length above the surface right now (m).
func strand_length() -> float:
	return strand.scale.y if strand.visible else 0.0


static func _smooth(k: float) -> float:
	var x: float = clampf(k, 0.0, 1.0)
	return x * x * (3.0 - 2.0 * x)
