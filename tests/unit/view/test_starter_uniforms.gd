extends TestCase
## VisualParams to starter uniforms (architecture.md §8.1, data-models.md §7): every field maps
## 1:1 to a uniform with the same name, in both shaders that take state.

const U := preload("res://tests/unit/view/view_test_util.gd")
const SHADERS: Array[String] = [
	"res://src/view/shaders/starter.gdshader",
	"res://src/view/shaders/liner.gdshader",
]

var jar: JarView


func before_each() -> void:
	await U.tree_ready()


func after_each() -> void:
	if jar != null:
		jar.queue_free()
		jar = null


func test_every_field_is_a_uniform_with_the_same_name_and_type() -> void:
	for path: String in SHADERS:
		var declared: Dictionary[String, String] = U.uniforms(path)
		for f: StringName in VisualParams.UNIFORMS + VisualParams.PENDING_UNIFORMS:
			check_eq(declared.get(String(f), "missing"), _glsl_type(f), "%s declares %s" % [path.get_file(), f])


## The shader type of a VisualParams field: vec3 for tint, bool for 6C's feed_active, float for the rest.
func _glsl_type(f: StringName) -> String:
	if f == &"tint":
		return "vec3"
	return "bool" if typeof(VisualParams.new().get(f)) == TYPE_BOOL else "float"


func test_values_are_exactly_the_contract_fields() -> void:
	var p := VisualParams.new()
	p.rise = 2.3
	p.dome = -0.4
	p.tint = Color(0.84, 0.72, 0.56)
	p.mold = 0.75
	var vals: Dictionary[StringName, Variant] = StarterUniforms.values(p)
	check_eq(vals.size(), VisualParams.UNIFORMS.size(), "one value per field")
	for f: StringName in VisualParams.UNIFORMS:
		check(vals.has(f), "has %s" % f)
		check(values_equal(vals.get(f), p.get(f)), "%s carries the field value" % f)


func test_apply_sets_every_uniform_on_starter_and_liner() -> void:
	jar = U.make_jar()
	var p := VisualParams.new()
	var i: int = 0
	for f: StringName in VisualParams.UNIFORMS + VisualParams.PENDING_UNIFORMS:
		if f != &"tint" and f != &"time_override" and typeof(p.get(f)) == TYPE_FLOAT:
			p.set(f, 0.01 + 0.03 * float(i))
		i += 1
	p.feed_active = true
	p.tint = Color(0.74, 0.62, 0.50)
	p.time_override = 10.0
	jar.apply_visuals(p)
	for m: ShaderMaterial in jar.starter_materials():
		for f: StringName in VisualParams.UNIFORMS + VisualParams.PENDING_UNIFORMS:
			check(values_equal(m.get_shader_parameter(f), p.get(f)), "%s on %s" % [f, m.shader.resource_path.get_file()])


func test_band_follows_the_fed_level_and_cover_picks_the_lid() -> void:
	jar = U.make_jar()
	var p := VisualParams.new()
	p.level_m = 0.036
	p.cover = &"cloth"
	jar.apply_visuals(p)
	check_close(jar.band.position.y, JarGeometry.FLOOR_Y_M + 0.036, 0.0, 1e-6, "band at floor + level_m")
	check(jar.covers[&"cloth"].visible, "cloth visible")
	check(not jar.covers[&"loose_lid"].visible, "loose lid hidden")
	check(not jar.covers[&"tight_lid"].visible, "tight lid hidden")


func test_glb_matches_the_mesh_contract() -> void:
	jar = U.make_jar()
	check_eq(jar.contract_errors.size(), 0, "contract errors: %s" % ", ".join(jar.contract_errors))
	check(jar.starter.material_override == jar.starter_mat, "starter uses the starter shader")
	check(jar.liner.material_override == jar.liner_mat, "liner uses the liner shader")


func test_liner_is_alpha_scissor_and_everything_inside_is_opaque() -> void:
	var liner: String = U.source("res://src/view/shaders/liner.gdshader")
	check(liner.contains("ALPHA_SCISSOR_THRESHOLD"), "liner uses alpha scissor (opaque pass)")
	var starter: String = U.source("res://src/view/shaders/starter.gdshader")
	check(not starter.contains("ALPHA ="), "starter writes no alpha")
	check(not starter.contains("blend_"), "starter has no blend mode")


func test_shader_constants_mirror_jar_geometry() -> void:
	var path: String = "res://src/view/shaders/starter_common.gdshaderinc"
	check_close(U.shader_const(path, "DOME_MAX_M"), JarGeometry.DOME_MAX_M, 0.0, 1e-9, "DOME_MAX_M")
	check_close(U.shader_const(path, "LUMPS_MAX_M"), JarGeometry.LUMPS_MAX_M, 0.0, 1e-9, "LUMPS_MAX_M")
	check_close(U.shader_const(path, "BREATH_M"), JarGeometry.BREATH_M, 0.0, 1e-9, "BREATH_M")
	check_close(U.shader_const(path, "HOOCH_MAX_M"), JarGeometry.HOOCH_MAX_M, 0.0, 1e-9, "HOOCH_MAX_M")
	check_close(JarGeometry.HOOCH_MAX_M, VisualMapper.HOOCH_M_MAX, 0.0, 1e-9, "HOOCH_MAX_M is T1's HOOCH_M_MAX")
	var brim: Dictionary[String, float] = {
		"BRIM_H_M": JarGeometry.BRIM_H_M, "SHOULDER_LO_M": JarGeometry.SHOULDER_LO_M,
		"SHOULDER_HI_M": JarGeometry.SHOULDER_HI_M, "NECK_INNER_R_M": JarGeometry.NECK_INNER_R_M,
		"CLAMP_GAP_M": JarGeometry.CLAMP_GAP_M,
	}
	for c: String in brim:
		check_close(U.shader_const(path, c), brim[c], 0.0, 1e-9, c)
	check_close(U.shader_const(path, "GLASS_INNER_R_M"), JarGeometry.INNER_RADIUS_M, 0.0, 1e-9, "GLASS_INNER_R_M")


## Art §24.3's table: the 6C band keeps its share of the fed column (50, 150 and 200 g at hooch 1.0 and 0.1).
func test_hooch_band_follows_the_fill() -> void:
	var per_g: float = 0.030 / 150.0
	var rows: Array[Array] = [
		[50.0, 1.0, 0.0033333], [150.0, 1.0, 0.010], [200.0, 1.0, 0.0133333],
		[50.0, 0.1, 0.0008], [150.0, 0.1, 0.0010], [200.0, 0.1, 0.0013333], [150.0, 0.0, 0.0],
	]
	for r: Array in rows:
		var th: float = JarGeometry.hooch_th(r[1] as float, (r[0] as float) * per_g)
		check_close(th, r[2] as float, 0.0, 2e-6, "%s g at hooch %s" % [r[0], r[1]])
	check_close(JarGeometry.hooch_th(1.0, 0.090), JarGeometry.HOOCH_MAX_M, 0.0, 1e-9, "capped at 25 mm")
	var src: String = U.source("res://src/view/shaders/starter_common.gdshaderinc")
	check(src.contains("hooch_depth * level_m / 3.0"), "the shader uses the fed level_m")
	# Phase 8: T1's hooch_m wins when given, still capped.
	check_close(JarGeometry.hooch_th(1.0, 0.030, 0.0123), 0.0123, 0.0, 1e-9, "hooch_m when given")
	check_close(JarGeometry.hooch_th(1.0, 0.030, 0.040), JarGeometry.HOOCH_MAX_M, 0.0, 1e-9, "hooch_m capped")
	check(src.contains("if (hooch_m > 0.0)"), "the shader reads hooch_m first")
