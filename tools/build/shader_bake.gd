extends SceneTree
## Writes or checks src/main/shader_bake.tscn, the list of materials the iOS shader baker must see (ShaderBakeList,
## D-084). Headless. Owner: T1.
##   Godot --headless --path . -s res://tools/build/shader_bake.gd -- --write
##   Godot --headless --path . -s res://tools/build/shader_bake.gd -- --check     # exit 1 when the scene is stale


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var write: bool = OS.get_cmdline_user_args().has("--write")
	var world: WorldView = (load(ShaderBakeList.WORLD) as PackedScene).instantiate() as WorldView
	world.follow_session = false
	root.add_child(world)
	await process_frame
	var stock: Dictionary[String, BaseMaterial3D] = ShaderBakeList.collect_game(world)
	var want: Array[String] = ShaderBakeList.wanted(stock)
	var held: Array[String] = _held()
	# A fresh save gives every node a new id, so an up to date scene stays as it is.
	if write and held != want:
		var scene_root: Node3D = ShaderBakeList.make_scene(stock)
		var packed := PackedScene.new()
		var err: Error = packed.pack(scene_root)
		if err == OK:
			err = ResourceSaver.save(packed, ShaderBakeList.SCENE)
		scene_root.free()
		if err != OK:
			print("SHADER_BAKE FAIL could not write %s: %s" % [ShaderBakeList.SCENE, error_string(err)])
			quit(1)
			return
		held = _held()
	world.free()
	for k: String in want:
		print("  %s %s" % ["has " if held.has(k) else "MISSING", k])
	for k: String in held:
		if not want.has(k):
			print("  UNUSED %s" % k)
	print("SHADER_BAKE %s %d materials in %s" % ["PASS" if held == want else "FAIL", held.size(), ShaderBakeList.SCENE])
	quit(0 if held == want else 1)


func _held() -> Array[String]:
	if not ResourceLoader.exists(ShaderBakeList.SCENE):
		return []
	var packed: PackedScene = ResourceLoader.load(ShaderBakeList.SCENE, "", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	var saved: Node = packed.instantiate()
	var held: Array[String] = ShaderBakeList.held(saved)
	saved.free()
	return held
