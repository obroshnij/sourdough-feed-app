extends RefCounted
## Planted for LINT-MASS: raw reads on lines 11, 12, 13 and 14. s.mass_g and 200 g in a comment don't count.
## Lines 4, 8 and 9 don't count: a 200 that isn't grams, a snapshot's mass_g (Sim.jar_g()), and a plain write.
const HYDRATION_MAX: float = 200.0


static func readings(s: StarterState, snap: StarterSnapshot) -> Array[float]:
	var shown: float = snap.mass_g
	s.mass_g = 120.0
	# s.mass_g * 200 in a comment
	var weight: float = s.mass_g
	var by_name: float = float(s.get("mass_g"))
	var cap: float = SimConstants.JAR_CAPACITY_G
	var room_g: float = maxf(200.0 - weight, 0.0)
	return [shown, weight, by_name, cap, room_g]
