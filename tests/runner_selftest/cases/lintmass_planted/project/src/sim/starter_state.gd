class_name StarterState
extends RefCounted
## A stub for LINT-MASS's planted case. This file owns the stored grams, so its reads don't count.

var mass_g: float = 100.0


func copy_from(other: StarterState) -> void:
	mass_g = other.mass_g
