class_name QualityTier
extends RefCounted
## Glass quality tiers (D-008, D-009, architecture.md §8.1).
## - Tier B: Mobile renderer and "reduce effects" off. Front faces only, screen-texture refraction.
## - Tier A: Compatibility, or "reduce effects". Back faces (priority -1) then front faces (+1).
##   Never samples the screen (AC-01.7).
## Switching tiers swaps the glass material. There is no bool uniform for it: a runtime bool can't
## turn off the screen copy (spike: Tier B with refraction off still cost 4.52 ms GPU vs 3.63, Mac estimate).

enum Tier { A, B }

const RENDERER_MOBILE: String = "mobile"
const RENDERER_FORWARD_PLUS: String = "forward_plus"
const RENDERER_COMPATIBILITY: String = "gl_compatibility"

const SHADER_BACK: String = "res://src/view/shaders/glass_back.gdshader"
const SHADER_FRONT_A: String = "res://src/view/shaders/glass_front_a.gdshader"
const SHADER_FRONT_B: String = "res://src/view/shaders/glass_front_b.gdshader"
const PRIORITY_BACK: int = -1
const PRIORITY_FRONT: int = 1

## QA's A/B switches (test-plan §7, architecture §18.9): tools/qa/perf_6d_mac.sh sets them by name through
## tests/perf/perf_switch.gd, and the view reads them live each frame. Release builds ignore them: read them through
## streams_off() and close_bubbles_off(), never directly. The F3 overlay shows dev_line().
## - dbg_streams_off: the pour streams (art §25.1) hide, while the pour itself, its grams and its sound go on.
## - dbg_close_bubbles_off: the close-up bubble layer (art §25.8.6) stays at its 1x look at every zoom.
static var dbg_streams_off: bool = false
static var dbg_close_bubbles_off: bool = false

var back_a: ShaderMaterial
var front_a: ShaderMaterial
var front_b: ShaderMaterial


static func streams_off() -> bool:
	return dbg_streams_off and OS.is_debug_build()


static func close_bubbles_off() -> bool:
	return dbg_close_bubbles_off and OS.is_debug_build()


## The overlay's line for the switches, "" when none is on.
static func dev_line() -> String:
	var on: PackedStringArray = []
	if streams_off():
		on.append("streams off")
	if close_bubbles_off():
		on.append("close bubbles off")
	return "" if on.is_empty() else "A/B: " + ", ".join(on)


## The tier for a renderer and the player's "reduce effects" setting.
static func choose(renderer: String, reduce_effects: bool) -> Tier:
	if supports_b(renderer) and not reduce_effects:
		return Tier.B
	return Tier.A


## Tier B needs the screen texture, which only the RenderingDevice renderers have.
static func supports_b(renderer: String) -> bool:
	return renderer == RENDERER_MOBILE or renderer == RENDERER_FORWARD_PLUS


static func tier_name(tier: Tier) -> String:
	return "B" if tier == Tier.B else "A"


func _init(env_cube: Cubemap) -> void:
	back_a = _make(SHADER_BACK, PRIORITY_BACK, env_cube)
	front_a = _make(SHADER_FRONT_A, PRIORITY_FRONT, env_cube)
	front_b = _make(SHADER_FRONT_B, PRIORITY_FRONT, env_cube)
	back_a.next_pass = front_a


## The material to put on Jar_Glass (material_override) for a tier.
func material_for(tier: Tier) -> ShaderMaterial:
	return front_b if tier == Tier.B else back_a


## Every glass material in both tiers, for shared parameters (light directions, fog).
func all_materials() -> Array[ShaderMaterial]:
	return [back_a, front_a, front_b]


func set_shared(param: StringName, value: Variant) -> void:
	for m: ShaderMaterial in all_materials():
		m.set_shader_parameter(param, value)


func _make(path: String, priority: int, env_cube: Cubemap) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(path) as Shader
	m.render_priority = priority
	m.set_shader_parameter(&"env_cube", env_cube)
	return m
