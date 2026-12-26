extends CoreCase
## The iOS shader baker must bake what the phone asks for (D-084). It didn't until 2026-12-26: the pack held no usable
## 3D shader, the phone compiled them itself, and its own cache hid that on every launch but the first after a shader
## change (8609.3 ms to the first jar frame, iPhone 13 Pro, device). Two things a headless run can hold still:
## - src/main/shader_bake.tscn lists every material the game builds in code (ShaderBakeList);
## - no phone-only renderer setting changes the shaders, because the Mac bakes with the Mac's settings.
## The pack itself is checked by tools/build/check_shader_bake.py in tools/build/export_ios_device.sh. Owner: T1.

const REGENERATE: String = "run: Godot --headless --path . -s res://tools/build/shader_bake.gd -- --write"
## Phone-only settings that differ from the Mac's and never reach a shader's code or name (checked in the 4.7.2
## source): buffer sizes, filter and sample counts, the driver.
const NOT_IN_SHADERS: Array[String] = [
	"rendering/rendering_device/driver.ios",
	"rendering/lights_and_shadows/directional_shadow/size.mobile",
	"rendering/lights_and_shadows/directional_shadow/soft_shadow_filter_quality.mobile",
	"rendering/lights_and_shadows/positional_shadow/soft_shadow_filter_quality.mobile",
	"rendering/lights_and_shadows/positional_shadow/atlas_size.mobile",
	"rendering/reflections/sky_reflections/ggx_samples.mobile",
	"rendering/reflections/reflection_atlas/reflection_size.mobile",
	"rendering/environment/glow/upscale_mode.mobile",
]

var world: WorldView = null


func after_each() -> void:
	if world != null:
		world.free()
		world = null
	super()


func test_the_bake_scene_holds_every_material_the_game_builds() -> void:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	while not tree.root.is_inside_tree():
		await tree.process_frame
	world = (load(ShaderBakeList.WORLD) as PackedScene).instantiate() as WorldView
	world.follow_session = false
	tree.root.add_child(world)
	var want: Array[String] = ShaderBakeList.wanted(ShaderBakeList.collect_game(world))
	var saved: Node = (load(ShaderBakeList.SCENE) as PackedScene).instantiate()
	var held: Array[String] = ShaderBakeList.held(saved)
	saved.free()
	check(want.size() > 20, "the walk finds the game's materials (%d)" % want.size())
	for key: String in want:
		check(held.has(key), "not baked, so the phone compiles it on first use: %s (%s)" % [key, REGENERATE])
	for key: String in held:
		check(want.has(key), "baked but not in the game: %s (%s)" % [key, REGENERATE])


func test_every_shader_file_is_in_a_folder_the_list_reads() -> void:
	for path: String in QaCode.find_all("res://src", PackedStringArray(["gdshader"])):
		check(ShaderBakeList.shader_paths().has(path), "%s: add its folder to ShaderBakeList.SHADER_DIRS" % path)


func test_no_phone_only_setting_changes_the_shaders() -> void:
	var seen: int = 0
	for p: Dictionary in ProjectSettings.get_property_list():
		var id: String = p["name"]
		if not id.begins_with("rendering/") or not (id.ends_with(".mobile") or id.ends_with(".ios")):
			continue
		seen += 1
		if not NOT_IN_SHADERS.has(id):
			check_eq(ProjectSettings.get_setting(id), ProjectSettings.get_setting(id.get_basename()),
					"%s differs from the Mac's value: the Mac would bake shaders the phone never asks for" % id)
	check(seen >= NOT_IN_SHADERS.size(), "the engine's phone overrides are listed (%d)" % seen)
