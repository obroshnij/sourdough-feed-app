class_name VisualMapper
extends RefCounted
## A stub for LINT-MASS's planted case: the constant's own line is fine, the linear height on line 8 is not.

const LEVEL_M_PER_G: float = 0.030 / 150.0

static func level_m_of(s: StarterState) -> float:
	return s.mass_g * LEVEL_M_PER_G
