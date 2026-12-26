extends SceneTree
## Phase 8 wave 2 (art-direction.md §25.9.1): the share card's light rig, tried in Godot against the Blender
## plate art/previews/p8/dir_b_share.jpg. Dev only, never part of the game: art/ carries .gdignore, so Godot
## never imports this file. Run it windowed (the headless renderer draws nothing), after an import, holding
## the Godot window lock:
##   Godot --path . -s <absolute path>/art/godot/share_rig_check.gd -- --out=<dir> [--state=at_peak]
##       [--tier=a|b] [--fill=<energy x key>] [--top=<energy x key>] [--slab-glb] [--tag=<name>]
## It builds T2's card SubViewport through world.share.build() (the game's own rig), then adds what is asked:
## --fill and --top add a directional fill and top light (art §3's places, B's colors, energy as a share of
## the card's key), and --slab-glb swaps T2's BoxMesh slab for Card_Slab from assets/3d/share_card.glb.
## Writes share_rig_<tag>.png (1080 x 1350) into --out. Every number from it is a Mac estimate.

const SIZE: Vector2i = Vector2i(1080, 1350)
const CARD_GLB: String = "res://assets/3d/share_card.glb"
# Blender look-dev places (build_jar.setup_lights_camera) in Godot axes, relative to the target: (x, -z, y).
const FILL_FROM: Vector3 = Vector3(0.55, 0.15, 0.45)
const FILL_COLOR: Color = Color("#E4EBF5")
const TOP_FROM: Vector3 = Vector3(-0.05, 0.48, 0.10)
const TOP_COLOR: Color = Color("#F7F8FA")

var world: WorldView = null
var args: Dictionary[String, String] = {}


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		var kv: PackedStringArray = a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	_run.call_deferred()


func _run() -> void:
	world = (load("res://src/view/world.tscn") as PackedScene).instantiate() as WorldView
	world.follow_session = false
	root.add_child(world)
	world.set_visuals(StateLooks.look_for(StringName(args.get("state", "at_peak"))))
	if args.has("tier"):
		world.set_tier(QualityTier.Tier.B if args["tier"] == "b" else QualityTier.Tier.A)
	for i: int in 3:
		await process_frame
	var vp: SubViewport = world.share.build(SIZE, world.easer.shown.copy())
	var key: DirectionalLight3D = vp.get_node(^"Key") as DirectionalLight3D
	var key_e: float = key.light_energy
	if args.has("fill"):
		vp.add_child(ShareCapture._sun("Fill", FILL_FROM, FILL_COLOR, key_e * float(args["fill"])))
	if args.has("top"):
		vp.add_child(ShareCapture._sun("Top", TOP_FROM, TOP_COLOR, key_e * float(args["top"])))
	if args.has("slab-glb"):
		_swap_slab(vp)
	await RenderingServer.frame_post_draw
	var img: Image = vp.get_texture().get_image()
	var out: String = args.get("out", "user://share_rig")
	DirAccess.make_dir_recursive_absolute(out)
	var path: String = out.path_join("share_rig_%s.png" % args.get("tag", "base"))
	img.save_png(path)
	print("SHARE_RIG wrote %s, key %.3f, fill %s, top %s, slab %s, tier %s (Mac estimate)" % [path, key_e,
			args.get("fill", "none"), args.get("top", "none"), "glb" if args.has("slab-glb") else "box",
			QualityTier.tier_name(world.tier)])
	quit()


## Card_Slab from the GLB, with the slab's own transform and material.
func _swap_slab(vp: SubViewport) -> void:
	var old: MeshInstance3D = vp.get_node(^"Slab") as MeshInstance3D
	var scene: Node3D = (load(CARD_GLB) as PackedScene).instantiate() as Node3D
	var src: MeshInstance3D = scene.find_child("Card_Slab", true, false) as MeshInstance3D
	old.mesh = src.mesh
	old.transform = Transform3D(old.transform.basis, Vector3.ZERO)
	scene.free()
