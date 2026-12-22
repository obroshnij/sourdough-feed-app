extends TestCase
## The starter's custom_aabb (D-010): vertices move in the shader, so the bounds must cover the
## highest surface it can draw (max level x max rise, plus dome, lumps and breath) and a collapsed
## dome at the lowest level. A wrong box made the starter vanish in the spike.

const U := preload("res://tests/unit/view/view_test_util.gd")

var jar: JarView


func before_each() -> void:
	await U.tree_ready()


func after_each() -> void:
	if jar != null:
		jar.queue_free()
		jar = null


## Phase 8 (art §25.8.1): the shader clamps every vertex to the brim, so the box's top is the brim plus the dome,
## world y 0.180 (0.172 above the floor at 0.008).
func test_box_covers_max_rise_plus_dome() -> void:
	var box: AABB = JarGeometry.starter_aabb()
	var top: float = JarGeometry.surface_top_m(JarGeometry.LEVEL_MAX_M, JarGeometry.RISE_MAX, 1.0)
	check(box.end.y >= top - 1e-6, "box top %s covers rise 3.0 at max level with full dome %s" % [box.end.y, top])
	check_close(top, JarGeometry.BRIM_H_M, 0.0, 1e-9, "max surface at the brim, 8 mm under the 170 mm jar top")
	check_close(JarGeometry.FLOOR_Y_M + box.end.y, 0.180, 0.0, 1e-6, "box top at world y 0.180")
	var pre_brim: float = JarGeometry.surface_top_m(0.042, JarGeometry.RISE_MAX, 1.0)
	check_between(pre_brim, 0.13, 0.14, "the pre-brim maximum (200 g at rise 3) is unchanged")


func test_box_covers_a_collapsed_dome_at_level_zero() -> void:
	var box: AABB = JarGeometry.starter_aabb()
	var lowest: float = -JarGeometry.DOME_MAX_M - JarGeometry.LUMPS_MAX_M * 0.5 - JarGeometry.BREATH_M
	check(box.position.y <= lowest + 1e-6, "box bottom %s covers %s" % [box.position.y, lowest])


func test_box_covers_the_starter_radius() -> void:
	var box: AABB = JarGeometry.starter_aabb()
	for corner: Vector3 in [Vector3(-1, 0, -1), Vector3(1, 0, 1), Vector3(1, 0, -1), Vector3(-1, 0, 1)]:
		var p: Vector3 = Vector3(corner.x * JarGeometry.STARTER_RADIUS_M * 0.7071, 0.02, corner.z * JarGeometry.STARTER_RADIUS_M * 0.7071)
		check(box.has_point(p), "rim point %s inside" % p)


func test_every_art_state_fits_the_box() -> void:
	var box: AABB = JarGeometry.starter_aabb()
	for s: StringName in StateLooks.states():
		var p: VisualParams = StateLooks.look_for(s)
		var top: float = JarGeometry.surface_top_m(p.level_m, p.rise, p.dome)
		check(top <= box.end.y + 1e-6, "%s top %s inside" % [s, top])


func test_bound_starter_uses_the_box() -> void:
	jar = U.make_jar()
	check(jar.starter.custom_aabb.is_equal_approx(JarGeometry.starter_aabb()), "custom_aabb set on Starter_Body_Brim")
	check_eq(jar.starter.name, "Starter_Body_Brim", "the brim body is bound")
	var mesh_box: AABB = jar.starter.mesh.get_aabb()
	check(jar.starter.custom_aabb.encloses(mesh_box), "custom box encloses the authored mesh %s" % mesh_box)


## Phase 8 (art §25.8.1): the brim nodes are bound and the old ones hidden. The old meshes stay on them while nothing
## reaches 120 mm, so today's jar looks the same to the pixel; the brim meshes take over above it, for a high fill,
## a feed's layers, a tip and mold on the glass.
func test_the_brim_meshes_take_over_only_toward_the_shoulder() -> void:
	jar = U.make_jar()
	check_eq(jar.liner.name, "Starter_Liner_Brim", "the brim liner is bound")
	var model: Node = jar.starter.get_parent()
	var old_body: MeshInstance3D = model.find_child("Starter_Body", true, false) as MeshInstance3D
	var old_liner: MeshInstance3D = model.find_child("Starter_Liner", true, false) as MeshInstance3D
	check(not old_body.visible and not old_liner.visible, "the old nodes are hidden")
	check(jar.starter.visible and jar.liner.visible, "the brim nodes are shown")
	for s: StringName in StateLooks.states():
		jar.apply_visuals(StateLooks.look_for(s))
		check(not jar.brim_meshes, "%s: the old meshes" % s)
		check(jar.starter.mesh == old_body.mesh and jar.liner.mesh == old_liner.mesh, "%s: today's meshes in use" % s)
	var p: VisualParams = StateLooks.look_for(&"at_peak")
	p.surface_m = 0.100
	jar.apply_visuals(p)
	check(not jar.brim_meshes, "a 100 mm surface (with its dome) stays on the old meshes")
	jar.set_tip(30.0)
	check(jar.brim_meshes, "tipped 30 degrees, the high side passes 120 mm")
	jar.set_tip(0.0)
	check(not jar.brim_meshes, "level again, back to the old meshes")
	p.surface_m = 0.140
	jar.apply_visuals(p)
	check(jar.brim_meshes, "a 140 mm surface takes the brim meshes")
	check(jar.starter.mesh != old_body.mesh and jar.liner.mesh != old_liner.mesh, "brim meshes in use")
	var m: VisualParams = StateLooks.look_for(&"moldy")
	m.surface_m = 0.105
	jar.apply_visuals(m)
	check(jar.brim_meshes, "mold colonies reach 22 mm over a 105 mm surface")
	var f: VisualParams = StateLooks.look_for(&"at_peak")
	f.surface_m = 0.095
	f.feed_active = true
	f.feed_flour_m = 0.015
	f.feed_water_m = 0.010
	jar.apply_visuals(f)
	check(jar.brim_meshes, "a feed's layers on a 95 mm surface reach past 120 mm")
	check(JarGeometry.BRIM_MESH_FROM_M < 0.125 and JarGeometry.BRIM_MESH_FROM_M < JarGeometry.SHOULDER_LO_M,
			"the switch sits under the old liner's top and the shoulder")
	check_close(JarGeometry.neck_scale(JarGeometry.SHOULDER_LO_M), 1.0, 0.0, 1e-6, "no neck scale below the shoulder")
	check_close(JarGeometry.band_y(JarGeometry.FLOOR_Y_M, 0.162), JarGeometry.BAND_PARK_Y_M, 0.0, 1e-9, "the band parks")
	check_close(JarGeometry.band_y(JarGeometry.FLOOR_Y_M, 0.030), JarGeometry.FLOOR_Y_M + 0.030, 0.0, 1e-9,
			"under the park it follows the level")
