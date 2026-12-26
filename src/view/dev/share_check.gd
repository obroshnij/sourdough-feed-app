extends SceneTree
## Dev only: the share card picture, windowed (the headless renderer draws nothing). Never instanced by the game.
## It builds the real World, turns the jar, asks for the picture through the Bus like T3b does, saves it and
## measures it: the backdrop's color against the card hex, and the jar's top row (art §25.4: 203 px of 1350).
##   Godot --path . -s res://src/view/dev/share_check.gd -- --out=<dir> [--state=at_peak] [--turn=<deg>]
##       [--tier=a|b] [--calibrate]
## --calibrate finds the backdrop albedo whose output is the card hex, in 6 renders, and prints it.
## Every number is a Mac estimate.

const SIZE: Vector2i = Vector2i(1080, 1350)

var world: WorldView = null
var args: Dictionary[String, String] = {}
var _image: Image = null
var _got_id: int = -1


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
	var turn: float = float(args.get("turn", "0"))
	world.hold.drag_turn(turn / JarHold.TURN_DEG_PER_PT)
	world._apply_jar_transform()
	var bus: Node = root.get_node(^"Bus")
	bus.connect(&"jar_picture_ready", _on_ready)
	for i: int in 3:
		await process_frame
	var out: String = args.get("out", "user://share_check")
	DirAccess.make_dir_recursive_absolute(out)
	if args.has("calibrate"):
		await _calibrate(bus)
	var img: Image = await _ask(bus, 7, null)
	var name: String = "share_%s_turn%d_tier%s.png" % [args.get("state", "at_peak"), int(turn),
			QualityTier.tier_name(world.tier)]
	img.save_png(out.path_join(name))
	print("SHARE_CHECK wrote %s (%dx%d)" % [out.path_join(name), img.get_width(), img.get_height()])
	_measure(img)
	quit()


func _ask(bus: Node, id: int, override: Variant) -> Image:
	world.share.backdrop_albedo_override = override as Color if override != null else Color(0.0, 0.0, 0.0, 0.0)
	_image = null
	_got_id = -1
	bus.emit_signal(&"jar_picture_requested", id, SIZE, world.easer.shown.copy())
	while _image == null:
		await process_frame
	if _got_id != id:
		push_error("share_check: answer %d for request %d" % [_got_id, id])
	return _image


func _on_ready(request_id: int, image: Image) -> void:
	_got_id = request_id
	_image = image


## The backdrop's mean color in two corners away from the jar and the slab.
static func backdrop_mean(img: Image) -> Color:
	var sum := Color(0.0, 0.0, 0.0, 0.0)
	var n: int = 0
	for r: Rect2i in [Rect2i(10, 10, 60, 60), Rect2i(img.get_width() - 70, 10, 60, 60)]:
		for y: int in range(r.position.y, r.end.y):
			for x: int in range(r.position.x, r.end.x):
				sum += img.get_pixel(x, y)
				n += 1
	return Color(sum.r / n, sum.g / n, sum.b / n)


func _calibrate(bus: Node) -> void:
	var target: Color = ShareCapture.CARD_COLOR
	var c: Color = target
	for i: int in 6:
		var img: Image = await _ask(bus, 100 + i, c)
		var o: Color = backdrop_mean(img)
		print("SHARE_CALIBRATE %d albedo #%s -> output #%s (target #%s), off %d, %d, %d of 255" % [i,
				c.to_html(false), o.to_html(false), target.to_html(false), roundi((o.r - target.r) * 255.0),
				roundi((o.g - target.g) * 255.0), roundi((o.b - target.b) * 255.0)])
		var cl: Color = c.srgb_to_linear()
		var ol: Color = o.srgb_to_linear()
		var tl: Color = target.srgb_to_linear()
		cl = Color(cl.r * tl.r / maxf(ol.r, 1e-4), cl.g * tl.g / maxf(ol.g, 1e-4), cl.b * tl.b / maxf(ol.b, 1e-4))
		c = Color(clampf(cl.r, 0.0, 1.0), clampf(cl.g, 0.0, 1.0), clampf(cl.b, 0.0, 1.0)).linear_to_srgb()
	print("SHARE_CALIBRATE result for %s: Color(\"#%s\")" % [world.renderer, c.to_html(false)])


func _measure(img: Image) -> void:
	var bg: Color = backdrop_mean(img)
	var t: Color = ShareCapture.CARD_COLOR
	print("SHARE_CHECK backdrop #%s against the card #%s: off %d, %d, %d of 255 (Mac estimate)" % [bg.to_html(false),
			t.to_html(false), roundi((bg.r - t.r) * 255.0), roundi((bg.g - t.g) * 255.0), roundi((bg.b - t.b) * 255.0)])
	# The jar's top: the first row, in the middle third, with a pixel far from the backdrop.
	var top: int = -1
	for y: int in img.get_height():
		for x: int in range(img.get_width() / 3, img.get_width() * 2 / 3, 2):
			var p: Color = img.get_pixel(x, y)
			if absf(p.r - bg.r) + absf(p.g - bg.g) + absf(p.b - bg.b) > 0.12:
				top = y
				break
		if top >= 0:
			break
	print("SHARE_CHECK jar top row %d of %d (art §25.4: 203) (Mac estimate)" % [top, img.get_height()])
