class_name ContainerProfile
extends Resource
## One container (data-models.md §3). MVP: classic_jar only (D-019).

@export var id: StringName = &""
@export var inner_radius_m: float = 0.0385
@export var inner_height_m: float = 0.162
@export var liner_height_m: float = 0.125
@export var scene_path: String = ""
## Spec §2.2 `container_dry`. The sim reads SimConstants.CONTAINER_DRY.
@export var dryness_mult: float = 1.0
## Phase 8 (data-models §11.5): height in m above the inner floor, one entry per JarFill.STEP_ML from 0 ml. Read it
## with JarFill.height_m(). classic_jar's is JarFill.CLASSIC_JAR_M, art's measured table; empty for any other.
@export var fill_table: PackedFloat64Array = PackedFloat64Array()
