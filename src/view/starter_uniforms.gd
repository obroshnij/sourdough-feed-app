class_name StarterUniforms
extends RefCounted
## The one "state to params" step of the view: VisualParams to the starter and liner shader
## uniforms. Every field maps 1:1 to a uniform with the same name (architecture.md §8.1,
## data-models.md §7). Nothing else writes these uniforms. View-only uniforms (geometry, grade)
## use other names, so they can never collide with a state field.


## Uniform name to value, exactly the fields in VisualParams.UNIFORMS.
static func values(p: VisualParams) -> Dictionary[StringName, Variant]:
	var out: Dictionary[StringName, Variant] = {}
	for u: StringName in VisualParams.UNIFORMS:
		out[u] = p.get(u)
	return out


static func apply(p: VisualParams, materials: Array[ShaderMaterial]) -> void:
	var vals: Dictionary[StringName, Variant] = values(p)
	# Fields T1 still lists as pending are declared in starter_common.gdshaderinc already (the contract's order:
	# T2 declares, then T1 moves the field into UNIFORMS): set them too.
	for u: StringName in VisualParams.PENDING_UNIFORMS + VisualParams.PENDING_FIELDS:
		vals[u] = p.get(u)
	for m: ShaderMaterial in materials:
		for u: StringName in vals:
			m.set_shader_parameter(u, vals[u])


## The overflow smear's state uniforms (art §25.8.1): the paste's own tint, the spilled grams and how dry it is.
## Nothing else writes them.
const SMEAR_FIELDS: Array[StringName] = [&"tint", &"spill_g", &"spill_dry"]


static func apply_smear(p: VisualParams, mat: ShaderMaterial) -> void:
	for u: StringName in SMEAR_FIELDS:
		mat.set_shader_parameter(u, p.get(u))


## Uniforms in `shader` named after a VisualParams field. The starter and liner shaders must
## declare every field (tests/unit/view/test_starter_uniforms.gd).
static func declared(shader: Shader) -> PackedStringArray:
	var names := PackedStringArray()
	for u: Dictionary in shader.get_shader_uniform_list():
		names.append(String(u["name"]))
	return names
