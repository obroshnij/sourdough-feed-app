extends SceneTree
## Rewrites an exported iPhone pack without the shader copies the phone never reads (Phase 9). Owner: T1.
##
##   Godot --headless --path . -s res://tools/build/strip_pack.gd -- --in=FULL.pck --out=SMALL.pck
##
## Godot 4.7.2 always bakes two copies of every 3D shader, one with 16-bit math and one with 32-bit, and has no setting
## for it. Metal always asks for the 16-bit one (check_shader_bake.py, PHONE_GROUP), so on an iPhone the 32-bit copies
## are about 16 MiB that nothing opens. A file is left out only when it is a 3D shader outside the phone's group and the
## same shader is in the phone's group. Everything else is copied byte for byte with PCKPacker, the engine's own pack
## writer, and check_release.py compares both packs afterward. Exit 0 when written, 1 when not (and no file is left).

const SCENE: String = "/shader_cache/SceneForwardMobileShaderRD/"
const MAGIC: int = 0x43504447
const FORMAT: int = 4
const REL_FILEBASE: int = 2
const ALIGNMENT: int = 32


func _initialize() -> void:
	var from: String = ""
	var to: String = ""
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--in="):
			from = arg.trim_prefix("--in=")
		elif arg.begins_with("--out="):
			to = arg.trim_prefix("--out=")
	var why: String = "use --in=PACK --out=PACK" if from.is_empty() or to.is_empty() or from == to else _strip(from, to)
	if not why.is_empty():
		if not to.is_empty() and to != from and FileAccess.file_exists(to):
			DirAccess.remove_absolute(to)
		printerr("STRIP_PACK FAIL %s" % why)
	quit(0 if why.is_empty() else 1)


## "" when `to` is written, or what went wrong.
func _strip(from: String, to: String) -> String:
	var group: String = _phone_group()
	if group.length() != 64:
		return "no PHONE_GROUP in check_shader_bake.py"
	var f: FileAccess = FileAccess.open(from, FileAccess.READ)
	if f == null:
		return "can't read %s" % from
	# The header as Godot 4.7.2 writes it. Anything else (an encrypted pack, a later format) is refused, not guessed at.
	if f.get_32() != MAGIC or f.get_32() != FORMAT:
		return "%s is not a format %d pack" % [from, FORMAT]
	f.seek(20)
	if f.get_32() != REL_FILEBASE:
		return "the pack is encrypted or uses flags this tool doesn't know"
	var base: int = f.get_64()
	f.seek(f.get_64())
	var names: PackedStringArray = PackedStringArray()
	var offsets: PackedInt64Array = PackedInt64Array()
	var sizes: PackedInt64Array = PackedInt64Array()
	var shaders: Dictionary[String, bool] = {}
	for i: int in f.get_32():
		var path: String = f.get_buffer(f.get_32()).get_string_from_utf8()
		names.append(path)
		offsets.append(base + f.get_64())
		sizes.append(f.get_64())
		f.seek(f.get_position() + 16)
		if f.get_32() != 0:
			return "%s has flags this tool doesn't know" % path
		if ("/" + path).contains(SCENE + group + "/"):
			shaders[path.get_file()] = true
	if shaders.is_empty():
		return "no 3D shader in the phone's group: is this a baked iPhone pack?"
	var out := PCKPacker.new()
	if out.pck_start(to, ALIGNMENT) != OK:
		return "can't write %s" % to
	var dropped: int = 0
	var dropped_bytes: int = 0
	for i: int in names.size():
		if ("/" + names[i]).contains(SCENE) and not names[i].contains(group) and shaders.has(names[i].get_file()):
			dropped += 1
			dropped_bytes += sizes[i]
			continue
		f.seek(offsets[i])
		var bytes: PackedByteArray = f.get_buffer(sizes[i])
		if bytes.size() != sizes[i] or out.add_file_from_buffer("res://" + names[i], bytes) != OK:
			return "can't copy %s" % names[i]
	if out.flush() != OK:
		return "can't finish %s" % to
	print("STRIP_PACK OK left out %d shader copies (%.1f MiB) and kept %d files" % [
		dropped, dropped_bytes / 1048576.0, names.size() - dropped])
	return ""


## One source for the phone's shader group: the check that reads it from the phone's own logs.
func _phone_group() -> String:
	var source: String = FileAccess.get_file_as_string("res://tools/build/check_shader_bake.py")
	var m: RegExMatch = RegEx.create_from_string("(?m)^PHONE_GROUP = \"([0-9a-f]{64})\"$").search(source)
	return m.get_string(1) if m != null else ""
