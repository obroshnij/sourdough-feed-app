extends TestCase
## LINT-16 (D-102): screen rays go through OrbitCamera.ray_normal(), never Camera3D's own.
## In Godot 4.7.2, Camera3D.project_ray_normal() ignores the frustum offset OrbitCamera uses to center the jar
## in the UI region, so from Phase 3 until t2-view's 274e3f6 every tap ray landed about 34.5 pt above the finger
## on the 17e home frame. project_local_ray_normal() is the same ray in camera space, so it is banned too. Only
## orbit_camera.gd may call them. HOLD-07's canary compares the two rays: test_hold_07_the_screen_ray_follows_
## the_frame_shift in tests/unit/view/test_world_hold.gd. Comments are skipped: they may name the trap.
## project_ray_origin() is not banned: for a perspective camera it is the camera's position either way.

const SRC_DIR: String = "res://src"
const ALLOWED: PackedStringArray = ["res://src/view/orbit_camera.gd"]
const TOKENS: PackedStringArray = ["project_ray_normal(", "project_local_ray_normal("]
const FIX: String = "use OrbitCamera.ray_normal() and ray_origin() instead, because Camera3D's own ray ignores the frame shift's frustum offset (D-102)"


func test_lint_16_no_engine_screen_rays_outside_orbit_camera() -> void:
	var files: PackedStringArray = QaFiles.find(SRC_DIR, ".gd")
	check(files.size() > 50, "src scanned (%d files)" % files.size())
	check(files.has(ALLOWED[0]), "the exempt file exists: " + ALLOWED[0])
	var hits: PackedStringArray = PackedStringArray()
	for path: String in files:
		if ALLOWED.has(path):
			continue
		hits.append_array(hits_in(path, FileAccess.get_file_as_string(path)))
	check(hits.is_empty(), "Camera3D screen rays outside OrbitCamera; %s:\n    %s" % [FIX, "\n    ".join(hits)])


## The scan catches the call wherever code has it, and skips comments and strings that only name it.
func test_lint_16_catches_the_call_and_skips_comments() -> void:
	var sample: String = "\n".join(PackedStringArray([
		"var d: Vector3 = cam.project_ray_normal(pos)",
		"\tvar o := cam.project_ray_origin(p); var n := cam.project_local_ray_normal(p)",
		"# cam.project_ray_normal(pos) lands off by the frame shift",
		"\t## Never project_ray_normal( here (D-102)",
		"var ok: Vector3 = rig.ray_normal(pos)  # not cam.project_ray_normal(pos)",
		"print(\"project_ray_normal(\" + \"#\")",
		"var c: Color = Color(\"#fff\"); var m := cam.project_ray_normal(q)",
	]))
	var got: PackedStringArray = hits_in("sample.gd", sample)
	check_eq(Array(got), ["sample.gd:1 project_ray_normal(", "sample.gd:2 project_local_ray_normal(",
		"sample.gd:7 project_ray_normal("], "the three calls in code, and nothing in comments or strings")


## "path:line token" for each banned call in `text`'s code (comments and string literals removed).
static func hits_in(path: String, text: String) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	var n: int = 0
	for line: String in text.split("\n"):
		n += 1
		var code: String = code_of(line)
		for token: String in TOKENS:
			if code.contains(token):
				out.append("%s:%d %s" % [path, n, token])
	return out


## `line` without its comment and with each string literal emptied, so a "#" or a name inside quotes can't
## hide or fake a call.
static func code_of(line: String) -> String:
	var out: String = ""
	var quote: String = ""
	var i: int = 0
	while i < line.length():
		var c: String = line[i]
		if quote != "":
			if c == "\\":
				i += 2
				continue
			if c == quote:
				quote = ""
				out += c
		elif c == "\"" or c == "'":
			quote = c
			out += c
		elif c == "#":
			break
		else:
			out += c
		i += 1
	return out
