extends TestCase
## AC-42.29's mapper side (D-118, art §24.7.2, spec v1.3 §22.9, hard rule 2): seeded states from free feeds of 15 to
## 1,000% water, any mix of the four flours, kept 5 to 60 g, aged 0 to 150 h at any place. Every fifth walk is a
## crumb (50 g + 100 g white, no water) left 200 h at the counter, so it molds during the walk. For every state,
## VisualMapper.from_state():
## - `crumb` = 1 - Sim.dry_factor() and `liquid` = smoothstep(125, 250, h_eff), both 0 to 1; `crumb` is 0 from an
##   effective 40% up and 1 at 20% and below, and both are 0 on a usual paste (h_eff 40 to 125%);
## - the look and the words agree: `crumb` above 0.5 exactly when Sim.is_crumb(), exactly when consistency says
##   `dry_crumb` and the surface's shape says `crumbly` (or `fuzzy_spots`, which always wins); `watery` only at
##   `liquid` 1;
## - a crumb is still and matte: `activity` and `bubble_density` scale by 1 - smoothstep(0.35, 0.5, crumb), so both
##   are 0 at crumb 0.5 and up, and `sheen` is 0 there;
## - `dullness` never comes from the crumb: the same state with only culture_hydration moved to 100% has the same
##   `dullness`, to the bit (D-118, mechanics §16.5). A starving or moldy crumb still dulls, through mold_risk.
## `--seeds=<n>` sets the walks (default 100, 5 states each). Requires T1's p6d_core.

const SIM_PATH: String = "res://src/sim/sim.gd"
const SEED_BASE: int = 20_261_218
const SAMPLES_PER_WALK: int = 5
## Coarse steps keep 500 states under a few seconds. The property is about the mapper, so any sim state will do.
const STEP_S: float = 300.0
const NEGLECTED_EVERY: int = 5
## sim.py: a crumb at the counter turns moldy at 208.65 h.
const NEGLECTED_H: int = 200
const AGES_H: Array[float] = [0.0, 0.5, 2.0, 6.0, 12.0, 24.0, 48.0, 72.0]

var _sim: GDScript = null
var _neglected: StarterState = null


func before_each() -> void:
	_sim = load(SIM_PATH)


func test_prop_crumb_and_liquid_follow_the_sim_and_never_dull() -> void:
	if not (require(&"m2_sim") and require(&"p6d_core")):
		return
	for m: StringName in [&"dry_factor", &"is_crumb"]:
		if not check(_has_method(m), "Sim.%s(state) exists (spec v1.3 §22.4, §22.9)" % m):
			return
	var bad: PackedStringArray = PackedStringArray()
	var seen: Dictionary[String, int] = {"crumb": 0, "between": 0, "paste": 0, "liquid": 0, "some liquid": 0,
		"moldy": 0, "moldy crumb": 0, "dull": 0, "dormant dry": 0}
	var samples: int = 0
	for w: int in seeds():
		var rng := RandomNumberGenerator.new()
		rng.seed = SEED_BASE + w
		var neglected: bool = w % NEGLECTED_EVERY == NEGLECTED_EVERY - 1
		var s: StarterState = _neglected_crumb() if neglected else SimFixtures.mature()
		var env: EnvironmentState = EnvironmentState.at_location(&"counter" if neglected
			else SimConstants.LOCATION_IDS[rng.randi_range(0, SimConstants.LOCATION_IDS.size() - 1)])
		var fed: String = "a crumb left %d h" % NEGLECTED_H if neglected else _feed(s, rng)
		for k: int in SAMPLES_PER_WALK:
			if k > 0:
				var hours: float = AGES_H[rng.randi_range(0, AGES_H.size() - 1)] * rng.randf_range(0.5, 2.0)
				for i: int in int(hours * 3600.0 / STEP_S):
					Sim.step(s, env, STEP_S)
			var problem: String = _check_state(s, env, seen)
			samples += 1
			if not problem.is_empty() and bad.size() < 8:
				bad.append("walk %d (%s, %s), sample %d: %s" % [w, fed, env.location, k, problem])
	check(bad.is_empty(), "%d of %d states broke the crumb look:\n      %s" % [bad.size(), samples,
		"\n      ".join(bad)])
	if seeds() >= 100:
		for key: String in seen:
			check(seen[key] >= 5, "Coverage: at least 5 states that are %s, got %d (%s)" % [key, seen[key],
				str(seen)])


## The first broken rule for this state, or "".
func _check_state(s: StarterState, env: EnvironmentState, seen: Dictionary[String, int]) -> String:
	var v: VisualParams = VisualMapper.from_state(s, env)
	var d: DerivedState = StateDeriver.derive(s, env)
	var h_eff: float = _h_eff(s)
	var dry_f: float = float(_sim.call(&"dry_factor", s))
	var crumb_now: bool = bool(_sim.call(&"is_crumb", s))
	var at: String = "h_eff %s, %s (%s), mold_risk %s%s: crumb %s, liquid %s" % [show(h_eff), d.state,
		d.dormant_cause, show(s.mold_risk), ", moldy" if s.moldy else "", show(v.crumb), show(v.liquid)]
	_count(v, d, s, seen)
	if not is_close(v.crumb, 1.0 - dry_f, 0.0, 1e-9) or v.crumb < 0.0 or v.crumb > 1.0:
		return "%s; crumb is not 1 - dry_f (%s)" % [at, show(1.0 - dry_f)]
	if not is_close(v.liquid, smoothstep(125.0, 250.0, h_eff), 0.0, 1e-9) or v.liquid < 0.0 or v.liquid > 1.0:
		return "%s; liquid is not smoothstep(125, 250, h_eff)" % at
	if h_eff >= 40.0 and v.crumb != 0.0:
		return "%s; a paste from an effective 40%% up has crumb 0 (spec §22.9)" % at
	if h_eff <= 20.0 and v.crumb != 1.0:
		return "%s; at an effective 20%% and below crumb is 1 (spec §22.9)" % at
	if h_eff >= 40.0 and h_eff <= 125.0 and (v.crumb != 0.0 or v.liquid != 0.0):
		return "%s; a usual paste is neutral (D-118)" % at
	if crumb_now != (v.crumb > 0.5):
		return "%s; is_crumb() is %s, so the look and the words disagree (hard rule 2)" % [at, crumb_now]
	var cons: Array[StringName] = Inspection.read(s, env, &"consistency").observations
	if cons.has(&"dry_crumb") != crumb_now:
		return "%s; consistency %s, is_crumb() %s" % [at, str(cons), crumb_now]
	if cons.has(&"watery") and v.liquid != 1.0:
		return "%s; consistency says watery below liquid 1" % at
	var surf: Array[StringName] = Inspection.read(s, env, &"surface").observations
	var shape: StringName = surf[0] if not surf.is_empty() else &""
	var want_shape: StringName = &"fuzzy_spots" if s.moldy else (&"crumbly" if crumb_now else shape)
	if shape != want_shape or (not crumb_now and shape == &"crumbly"):
		return "%s; the surface's shape is %s" % [at, shape]
	var c_on: float = smoothstep(0.35, 0.5, v.crumb)
	var act: float = 0.0 if s.moldy else d.activity
	var dens: float = 0.0 if s.moldy else clampf(0.05 + 0.85 * d.activity, 0.0, 1.0)
	if not is_close(v.activity, act * (1.0 - c_on), 0.0, 1e-9) \
			or not is_close(v.bubble_density, dens * (1.0 - c_on), 0.0, 1e-9):
		return "%s; activity %s and bubble_density %s are not scaled by 1 - c_on (%s)" % [at, show(v.activity),
			show(v.bubble_density), show(c_on)]
	if v.crumb >= 0.5 and (v.activity != 0.0 or v.bubble_density != 0.0 or v.sheen != 0.0):
		return "%s; a crumb is still and matte, got activity %s, bubble_density %s, sheen %s" % [at,
			show(v.activity), show(v.bubble_density), show(v.sheen)]
	var paste: StarterState = s.copy()
	paste.culture_hydration = 100.0
	var dull_paste: float = VisualMapper.from_state(paste, env).dullness
	if v.dullness != dull_paste:
		return "%s; dullness %s, but %s with only the water moved to 100%% (D-118)" % [at, show(v.dullness),
			show(dull_paste)]
	return ""


func _count(v: VisualParams, d: DerivedState, s: StarterState, seen: Dictionary[String, int]) -> void:
	if v.crumb > 0.5:
		seen["crumb"] += 1
	elif v.crumb > 0.0:
		seen["between"] += 1
	else:
		seen["paste"] += 1
	if v.liquid == 1.0:
		seen["liquid"] += 1
	elif v.liquid > 0.0:
		seen["some liquid"] += 1
	if s.moldy:
		seen["moldy"] += 1
		if v.crumb > 0.5:
			seen["moldy crumb"] += 1
	if v.dullness > 0.0:
		seen["dull"] += 1
	if d.state == &"dormant" and d.dormant_cause == &"dry":
		seen["dormant dry"] += 1


## One free feed in place, aimed at a jar hydration from 15 to 1,000% (log-uniform). Returns its description.
func _feed(s: StarterState, rng: RandomNumberGenerator) -> String:
	var kept: float = minf(rng.randf_range(5.0, 60.0), s.mass_g)
	var flour: float = rng.randf_range(5.0, 140.0)
	var mix: Dictionary[StringName, float] = {}
	var n: int = rng.randi_range(1, SimConstants.FLOUR_IDS.size())
	var left: float = flour
	for i: int in n:
		var id: StringName = SimConstants.FLOUR_IDS[rng.randi_range(0, SimConstants.FLOUR_IDS.size() - 1)]
		var g: float = left if i == n - 1 else left * rng.randf_range(0.2, 0.8)
		mix[id] = mix.get(id, 0.0) + g
		left -= g
	var target: float = exp(rng.randf_range(log(15.0), log(1000.0)))
	var kept_flour: float = kept * 100.0 / (100.0 + s.culture_hydration)
	var kept_water: float = kept - kept_flour
	var water: float = maxf(0.0, target / 100.0 * (kept_flour + flour) - kept_water)
	Sim.feed(s, kept, mix, water, rng.randf(), false)
	return "kept %.1f + %s + %.1f water, %.0f%%" % [kept, str(mix), water, s.culture_hydration]


## MATURE fed 50 g kept + 100 g white flour and no water, then NEGLECTED_H hours at the counter (unhealthy, about
## 9 h from mold), computed once.
func _neglected_crumb() -> StarterState:
	if _neglected == null:
		var s: StarterState = SimFixtures.mature()
		Sim.feed(s, 50.0, {&"white_bread": 100.0}, 0.0, 0.5, false)
		var counter: EnvironmentState = EnvironmentState.at_location(&"counter")
		for i: int in int(NEGLECTED_H * 3600.0 / STEP_S):
			Sim.step(s, counter, STEP_S)
		_neglected = s
	return _neglected.copy()


## spec §5: culture hydration over the mix's absorption. Written out here, not read from VisualMapper.
static func _h_eff(s: StarterState) -> float:
	var ab: float = 0.0
	for id: StringName in s.flour_mix:
		var row: Array = SimConstants.FLOURS[id]
		var absorb: float = row[2]
		ab += s.flour_mix[id] * absorb
	return s.culture_hydration / ab


func _has_method(method: StringName) -> bool:
	for m: Dictionary in _sim.get_script_method_list():
		if StringName(m.get("name", "")) == method:
			return true
	return false
