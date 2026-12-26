extends Node
## Dev only, never in the game (main.tscn never instances it): times the parts of WorldView's cut, the frame a
## crossfade keeps on top (QA-P6-57), in a real window, and checks that the GPU copy holds the same pixels as the
## readback. Mac numbers are estimates (D-004); only the iPhone's are device numbers.
##
## Windowed (headless draws nothing), on a fixture so the real save never changes:
##   Godot --path . res://src/view/dev/cut_timing.tscn -- --fixture=res://tests/unit/ui/fixtures/at_peak.json
##     [--rounds=20] [--fps=120]
## --rounds  samples of each part, one per frame, default 20
## --fps     Engine.max_fps while timing, so the GPU has frames in flight as in a feed, default 120
## Each round, on its own frame: the GPU copy with its texture made fresh (as each feed's first cut does), the GPU
## copy into a texture that exists, the readback (read, convert, upload), and in the first PIXEL_ROUNDS a pixel
## check. Then the set's swaps with the jar at the window sill: staging the counter (a cut and the counter's set)
## and back (the sill's set), each after the last cut's fade. Prints CUT_TIMING lines (median and max in ms) and
## CUT_TIMING done.

const MAIN: String = "res://src/main/main.tscn"
const WAIT_S: float = 30.0
## Rounds that also compare the copy's pixels with the readback's.
const PIXEL_ROUNDS: int = 5

var rounds: int = 20
var fps: int = 120
var world: WorldView

var _copy_new: PackedFloat64Array = PackedFloat64Array()
var _copy_kept: PackedFloat64Array = PackedFloat64Array()
var _read: PackedFloat64Array = PackedFloat64Array()
var _convert: PackedFloat64Array = PackedFloat64Array()
var _upload: PackedFloat64Array = PackedFloat64Array()
var _stage_frame: PackedFloat64Array = PackedFloat64Array()
var _stage_set: PackedFloat64Array = PackedFloat64Array()
var _back_set: PackedFloat64Array = PackedFloat64Array()
var _pixels_checked: int = 0
var _pixels_differ: int = 0
var _alpha_min: int = 255
var _format_note: String = ""
var _wall_cached: int = 0


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--rounds="):
			rounds = maxi(arg.trim_prefix("--rounds=").to_int(), 1)
		elif arg.begins_with("--fps="):
			fps = maxi(arg.trim_prefix("--fps=").to_int(), 1)
	DisplayServer.window_move_to_foreground()
	var main: Node = (load(MAIN) as PackedScene).instantiate()
	add_child(main)
	world = main.get_node(^"World") as WorldView
	_run.call_deferred()


func _run() -> void:
	if not await _until(func() -> bool: return world.visible and not world.covered and world.is_node_ready(), WAIT_S):
		print("CUT_TIMING no world on screen")
		get_tree().quit(2)
		return
	await _frames(60)
	var rd: RenderingDevice = RenderingServer.get_rendering_device()
	var size: Vector2i = get_viewport().get_texture().get_image().get_size()
	print("CUT_TIMING setup (Mac estimate): renderer %s, frame %dx%d px (%.2f Mpx), rendering device %s, rounds %d, cap %d"
		% [world.renderer, size.x, size.y, float(size.x * size.y) / 1e6, "yes" if rd != null else "no", rounds, fps])
	for i: int in rounds:
		Engine.max_fps = fps
		await get_tree().process_frame
		_time_copy(true)
		await get_tree().process_frame
		_time_copy(false)
		await get_tree().process_frame
		_time_readback()
		await get_tree().process_frame
		if i < PIXEL_ROUNDS:
			_check_pixels(rd)
	world._free_snap()
	# The set's swaps, with the jar at the window sill (view only), each after the last cut's fade.
	world.set_place(&"window_sill", false)
	await _frames(10)
	for i: int in rounds:
		Engine.max_fps = fps
		var c := CutCost.new()
		world._cut_cost = c
		world._timed_set(world._stage_counter)
		world._cut_cost = null
		_stage_frame.append(c.frame_ms())
		_stage_set.append(c.set_ms)
		await _until(func() -> bool: return world.cut_left <= 0.0, 2.0)
		await _frames(3)
		_wall_cached += 1 if ResourceLoader.has_cached(PlacePresets.WINDOW_WALL) else 0
		var b := CutCost.new()
		world._cut_cost = b
		world._timed_set(world._unstage_counter)
		world._cut_cost = null
		_back_set.append(b.set_ms)
		await _frames(3)
	_report()
	get_tree().quit()


## One GPU copy of the frame on screen. `fresh`: the cut's texture is made first, as at each feed's first cut.
func _time_copy(fresh: bool) -> void:
	if fresh:
		world._free_snap()
	var c := CutCost.new()
	var tex: Texture2D = world._frame_on_gpu(c)
	if tex == null:
		return
	(_copy_new if fresh else _copy_kept).append(c.copy_ms)


func _time_readback() -> void:
	var c := CutCost.new()
	if world._frame_by_readback(c) == null:
		return
	_read.append(c.read_ms)
	_convert.append(c.convert_ms)
	_upload.append(c.upload_ms)


## The GPU copy against the readback of the same frame (both before this frame's draw): the same RGB bytes. Reading
## the copy back stalls, so this runs on its own frame, untimed. The copy's raw alpha is read too (its view
## shows it as 1 either way).
func _check_pixels(rd: RenderingDevice) -> void:
	if rd == null:
		return
	var tex: Texture2DRD = world._frame_on_gpu(CutCost.new()) as Texture2DRD
	if tex == null:
		return
	var f: RDTextureFormat = rd.texture_get_format(tex.texture_rd_rid)
	var data: PackedByteArray = rd.texture_get_data(tex.texture_rd_rid, 0)
	var img: Image = get_viewport().get_texture().get_image()
	var rgba: bool = f.format == RenderingDevice.DATA_FORMAT_R8G8B8A8_UNORM \
		or f.format == RenderingDevice.DATA_FORMAT_R8G8B8A8_SRGB
	_format_note = "copy format %d (%s), readback %s" % [f.format, "RGBA8" if rgba else "not RGBA8",
		"RGB8" if img.get_format() == Image.FORMAT_RGB8 else "format %d" % img.get_format()]
	if not rgba or data.size() != img.get_width() * img.get_height() * 4:
		return
	var copy: Image = Image.create_from_data(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8, data)
	if copy.detect_alpha() != Image.ALPHA_NONE:
		_alpha_min = mini(_alpha_min, 254)
	copy.convert(Image.FORMAT_RGB8)
	if img.get_format() != Image.FORMAT_RGB8:
		img.convert(Image.FORMAT_RGB8)
	_pixels_checked += img.get_width() * img.get_height()
	var a: PackedByteArray = copy.get_data()
	var b: PackedByteArray = img.get_data()
	if a == b:
		return
	for i: int in range(0, a.size(), 3):
		if a[i] != b[i] or a[i + 1] != b[i + 1] or a[i + 2] != b[i + 2]:
			_pixels_differ += 1


func _report() -> void:
	print(_line("GPU copy, texture made fresh", [_copy_new]))
	print(_line("GPU copy, texture kept", [_copy_kept]))
	print(_line("readback read", [_read]))
	print(_line("readback convert", [_convert]))
	print(_line("readback upload", [_upload]))
	print(_line("readback total", [_read, _convert, _upload]))
	print(_line("stage: the cut's frame", [_stage_frame]))
	print(_line("stage: the counter's set", [_stage_set]))
	print(_line("unstage: the sill's set", [_back_set]))
	print("CUT_TIMING pixels (Mac estimate): %d checked, %d with a different RGB, copy's raw alpha %s, %s;"
		% [_pixels_checked, _pixels_differ, "all 255" if _alpha_min == 255 else "under 255 somewhere", _format_note]
		+ " the sill's wall still cached after staging in %d of %d rounds" % [_wall_cached, _back_set.size()])
	print("CUT_TIMING done")


## "CUT_TIMING <what> (Mac estimate): median <ms>, max <ms>, n <count>", summing the lists sample by sample.
static func _line(what: String, parts: Array[PackedFloat64Array]) -> String:
	var n: int = parts[0].size()
	var sums := PackedFloat64Array()
	for i: int in n:
		var t: float = 0.0
		for p: PackedFloat64Array in parts:
			t += p[i] if i < p.size() else 0.0
		sums.append(t)
	if n == 0:
		return "CUT_TIMING %s (Mac estimate): no samples" % what
	return "CUT_TIMING %s (Mac estimate): median %.2f ms, max %.2f ms, n %d" % [what,
		FeedFrameTrace.percentile(sums, 0.5), FeedFrameTrace.percentile(sums, 1.0), n]


func _frames(n: int) -> void:
	for i: int in n:
		await get_tree().process_frame


func _until(done: Callable, secs: float) -> bool:
	var end_ms: int = Time.get_ticks_msec() + int(secs * 1000.0)
	while not bool(done.call()):
		if Time.get_ticks_msec() > end_ms:
			return false
		await get_tree().process_frame
	return true
