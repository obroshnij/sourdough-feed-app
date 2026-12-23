class_name VisualMapper
extends RefCounted
## State to shader uniforms (data-models.md §7, art-direction.md §6 and §8). Pure.
## Every field is a continuous function of the stored variables, so a 60 s step never pops (PROP-10).
## The jar never shows what the sim didn't produce (hard rule 2): mold is nonzero only when moldy.
## v0 mapping toward the art-direction §6 look-dev targets; art-director and the scientist tune it.

## The straight body's rate, about 0.030 m for 150 g in classic_jar v0 (data-models §7). Since Phase 8 wave 1 every
## height comes from JarFill's table (fillet, body, shoulder and neck); this stays as the rate the table matches in
## the straight body (PASTE_G_PER_ML was chosen from it), for the view's eases and the tests.
const LEVEL_M_PER_G: float = 0.030 / 150.0
## The brim above the inner floor: JarFill's last height (data-models §11.5; 0.042 before Phase 8 wave 1). level_m
## and surface_m reach it at BRIM_G; band_k is a share of it.
const LEVEL_M_MAX: float = 0.162
## Art-direction §6: moldy shows colonies at 0.75. The view fades them in over 2 s.
const MOLD_SHOWN: float = 0.75
const BIG_BUBBLE_U: float = 0.85
## The least crack the jar shows once the top cracks (Inspection.shows_cracks), art-direction §20.2.
const CRACK_FLOOR: float = 0.35
## The feed_u during_jar() feeds its look with. The look right after a feed doesn't depend on it (HF-04).
const FEED_LOOK_U: float = 0.5
## The most either loose layer can show (data-models §7). Phase 8 wave 1: the brim, as the layers go through JarFill
## above the body's risen top and stop at the lip with the pour (0.03, about 150 g, before).
const FEED_LAYER_M_MAX: float = LEVEL_M_MAX
## Phase 8 (data-models §11.5, art's fix 2): hooch_m's cap, and its floor, which ramps in with
## smoothstep(HOOCH_M_FLOOR_START, HOOCH_M_FLOOR_FULL, hooch_depth) as the shader's hooch_th() does today, so the
## band never pops on.
const HOOCH_M_MAX: float = 0.025
const HOOCH_M_FLOOR: float = 0.0008
const HOOCH_M_FLOOR_START: float = 0.05
const HOOCH_M_FLOOR_FULL: float = 0.1
## Phase 8 wave 2 (art §25.8.1, the scientist's review): the overflow smear dries from SPILL_DRY_FROM_S to
## SPILL_DRY_TO_S after the feed. Partial fills spill at their peak, so fresh runs always come out wet.
const SPILL_DRY_FROM_S: float = 7.0 * 3600.0
const SPILL_DRY_TO_S: float = 12.0 * 3600.0
## Phase 8 wave 2 (art §25.8.6, D-131): the side layer on side mask v2. side_density is
## clamp(SIDE_DENSITY_BASE + SIDE_DENSITY_SPAN * (rise_eff - 1) / SIDE_DENSITY_RISE), and side_size is read from
## SIDE_SIZE_BY_RISE, linearly between its rows, one per SIDE_RISE_STEP from rise 1.0 to 3.0. rise_eff is the rise
## plus min(SIDE_PEAK_SHARE * (peak_rise - rise), SIDE_PEAK_CAP), so a collapsing starter keeps a little of its
## peak's pockets and never more than the peak's.
const SIDE_DENSITY_BASE: float = 0.15
const SIDE_DENSITY_SPAN: float = 0.85
const SIDE_DENSITY_RISE: float = 1.5
const SIDE_PEAK_SHARE: float = 0.5
const SIDE_PEAK_CAP: float = 0.2
const SIDE_RISE_STEP: float = 0.1
## A copy of art's rise table (art/textures/side_mask_v2_coverage.json, rise_table.rows[].bubble_size), solved for
## white_bread with no liquid so v2's coverage meets max(0, 1 - 0.9 / rise - 0.10). The sim never reads the file
## (hard rule 1); a sim test checks the copy against the JSON.
const SIDE_SIZE_BY_RISE: Array[float] = [
	0.0, 0.505, 0.661, 0.742, 0.764, 0.799, 0.826, 0.844, 0.844, 0.857, 0.866,
	0.871, 0.871, 0.88, 0.893, 0.906, 0.924, 0.938, 0.951, 0.96, 0.973,
]


static func from_state(s: StarterState, env: EnvironmentState) -> VisualParams:
	if s.empty:
		return empty_jar(env)
	return from_derived(s, env, StateDeriver.derive(s, env))


## 6D (architecture §17.5): what the jar shows while the counter is open. It replaced 6C's during_feed(). Hard
## rule 2: only the real state and the player's own grams.
## - The body: from_state(s) until draft.body_changed(); after a pour-out or a stir, from_state() of Sim.feed() on
##   a copy of s with the kept grams, the stirred part of each flour and of the water, FEED_LOOK_U and the hooch
##   choice.
## - On top: hooch_depth from the state while hooch_state is on_top, else 0; feed_flour_m and feed_water_m from
##   the loose grams through JarFill, flour then water above the body's risen top (layers_m(); Phase 8 wave 1:
##   a big feed in the shoulder stacks right, and the top stops at the lip); feed_mix = draft.mixed_k(); feed_active.
## - No pop (HF-04): with nothing loose and no hooch on top, it equals from_state() of the state after
##   apply(draft.to_action()) with FEED_LOOK_U, within 0.001 per field.
## A refused draft, no draft, an empty jar or a moldy starter gives from_state() (hard rule 5).
static func during_jar(s: StarterState, env: EnvironmentState, draft: JarDraft) -> VisualParams:
	if draft == null or draft.is_refused() or s.empty or s.moldy:
		return from_state(s, env)
	var v: VisualParams
	var body: StarterState = s
	if draft.body_changed():
		var fed: StarterState = s.copy()
		var flours: Dictionary[StringName, float] = {}
		for id: StringName in draft.flours_g:
			var stirred: float = draft.flours_g[id] - draft.loose_flours_g.get(id, 0.0)
			if stirred > 0.0:
				flours[id] = stirred
		var water: float = maxf(draft.water_g - draft.loose_water_g, 0.0)
		Sim.feed(fed, draft.kept_g, flours, water, FEED_LOOK_U,
			draft.to_action().hooch_choice == JarDraft.CHOICE_STIR_IN)
		v = from_state(fed, env)
		body = fed
	else:
		v = from_state(s, env)
	v.hooch_depth = clampf(s.hooch, 0.0, 1.0) if draft.hooch_state == JarDraft.HOOCH_ON_TOP else 0.0
	v.hooch_m = hooch_m_of(s, v.hooch_depth) if draft.hooch_state == JarDraft.HOOCH_ON_TOP else 0.0
	var loose_flour: float = 0.0
	for id: StringName in draft.loose_flours_g:
		loose_flour += draft.loose_flours_g[id]
	var layers: Vector2 = layers_m(_risen_ml(body), loose_flour, draft.loose_water_g)
	v.feed_flour_m = layers.x
	v.feed_water_m = layers.y
	v.feed_mix = draft.mixed_k()
	v.feed_active = true
	return v


## Phase 4: a washed, empty jar. level_m 0 and every look at rest; the view hides the starter (and the band)
## when StarterSnapshot.empty_jar is true.
static func empty_jar(env: EnvironmentState) -> VisualParams:
	var v := VisualParams.new()
	v.level_m = 0.0
	v.rise = 1.0
	v.cover = env.cover if env != null else &"loose_lid"
	return v


## Phase 8 wave 2 (art §25.8.6): the rise the side layer reads, rise + min(0.5 * (peak_rise - rise), 0.2), never
## below the rise, clamped to the table's 1.0 to 3.0.
static func side_rise_of(s: StarterState) -> float:
	var keep: float = clampf(SIDE_PEAK_SHARE * (s.peak_rise - s.rise), 0.0, SIDE_PEAK_CAP)
	return clampf(s.rise + keep, 1.0, 3.0)


## Phase 8 wave 2 (art §25.8.6): the side layer's density for `rise_eff` (clamped to the table's 1.0 to 3.0), before
## the mold and crumb gates.
static func side_density_of(rise_eff: float) -> float:
	var r: float = clampf(rise_eff, 1.0, 3.0)
	return clampf(SIDE_DENSITY_BASE + SIDE_DENSITY_SPAN * (r - 1.0) / SIDE_DENSITY_RISE, 0.0, 1.0)


## Phase 8 wave 2 (art §25.8.1): the overflow smear's drying, 0 wet to 1 dry, smoothstep over the time since the
## feed. No save field: it follows since_feed_s.
static func spill_dry_of(s: StarterState) -> float:
	return smoothstep(SPILL_DRY_FROM_S, SPILL_DRY_TO_S, s.since_feed_s)


## Phase 8 wave 2 (art §25.8.6): the side layer's size for `rise_eff` on white_bread with no liquid, linearly
## between SIDE_SIZE_BY_RISE's rows.
static func side_size_of(rise_eff: float) -> float:
	var x: float = clampf((rise_eff - 1.0) / SIDE_RISE_STEP, 0.0, float(SIDE_SIZE_BY_RISE.size() - 1))
	var i: int = mini(floori(x), SIDE_SIZE_BY_RISE.size() - 2)
	return lerpf(SIDE_SIZE_BY_RISE[i], SIDE_SIZE_BY_RISE[i + 1], x - float(i))


static func from_derived(s: StarterState, env: EnvironmentState, d: DerivedState) -> VisualParams:
	var v := VisualParams.new()
	var up: float = clampf((s.rise - 1.0) / 1.3, 0.0, 1.0)
	var fallen: float = clampf((s.peak_rise - s.rise) / 0.4, 0.0, 1.0)
	var fresh: float = exp(-s.since_feed_s / 3600.0)
	var dull: float = clampf((s.mold_risk - SimConstants.MOLD_WATCH) / (SimConstants.MOLD_WARN - SimConstants.MOLD_WATCH), 0.0, 1.0)
	if s.moldy:
		dull = 1.0
	# Phase 8 wave 1 (data-models §11.5): what is in the jar now, through the fill table, up to the brim.
	v.level_m = level_m_of(s)
	v.rise = clampf(s.rise, SimConstants.RISE_MIN, SimConstants.RISE_MAX)
	var dome: float = 0.1 + 0.7 * up - 1.2 * fallen * clampf((s.peak_rise - 1.0) / 0.5, 0.0, 1.0)
	var rye: float = s.flour_mix.get(&"rye", 0.0)
	# art-direction §20.2: per-flour dome, and firmness from the effective hydration (spec §5's h_eff): a stiff
	# paste is duller and lumpier, a loose one glossier and flatter. One rule covers the 60/100/125% presets.
	var firm: float = clampf((100.0 - _h_eff(s)) / 40.0, -0.6, 1.0)
	var stiff: float = maxf(firm, 0.0)
	var loose: float = maxf(-firm, 0.0)
	dome *= _blend(s, SimCatalog.DOME_K) * (1.0 - 0.4 * loose)
	# 6D, art §24.7.2 (D-116, D-118): the dry crumb and the wet end. crumb is 1 - dry_f in every state, mold
	# included (it draws on top); liquid is smoothstep(125, 250, h_eff). Both are 0 on a usual paste, so every
	# earlier look is unchanged. c_on switches off pops and breathing once the crumb shows (art CR8).
	var crumb: float = Sim.crumb_amount(s)
	var liquid: float = smoothstep(125.0, 250.0, _h_eff(s))
	var c_on: float = smoothstep(0.35, 0.5, crumb)
	v.crumb = crumb
	v.liquid = liquid
	dome *= (1.0 - crumb) * (1.0 - liquid)
	v.dome = clampf(dome, -1.0, 1.0)
	# Phase 4: rye's cracked top (spec v1.1 §14). Above 0 exactly when Inspection lists `cracked` or
	# `sunken_cracked` (Inspection.shows_cracks), with a visible floor at the thresholds so the jar and the text
	# always agree (tech-architect, hard rule 2). Floor and ramp ends are first values for art-director to tune.
	if Inspection.shows_cracks(s, d):
		v.crack = CRACK_FLOOR + (1.0 - CRACK_FLOOR) * smoothstep(0.5, 0.8, rye) * smoothstep(1.3, 1.5, s.rise)
	v.activity = (0.0 if s.moldy else d.activity) * (1.0 - c_on)
	v.bubble_density = (0.0 if s.moldy else clampf(0.05 + 0.85 * d.activity, 0.0, 1.0)) * (1.0 - c_on)
	v.bubble_size = clampf((0.1 + 0.7 * up + 0.3 * fallen) * _blend(s, SimCatalog.SIZE_K) * (1.0 - 0.5 * liquid),
		0.0, 1.0)
	# Phase 8 wave 2 (art §25.8.6): the side layer from the rise, with today's gates (mold, the crumb) on the density
	# and today's flour and liquid factors on the size. The cap and the pops keep bubble_density and bubble_size.
	var rise_eff: float = side_rise_of(s)
	v.side_density = (0.0 if s.moldy else side_density_of(rise_eff)) * (1.0 - c_on)
	v.side_size = clampf(side_size_of(rise_eff) * _blend(s, SimCatalog.SIZE_K) * (1.0 - 0.5 * liquid), 0.0, 1.0)
	v.peak_line = s.peak_rise if s.peak_rise > 1.0 else 0.0
	# art-direction §6: about 0.8 while collapsing, 0.5 once hungry (the residue dries over about 6 h from
	# hunger onset, near 5 weighted starved hours at the counter), 0.6 at unhealthy and moldy (crusted).
	# Continuous, so a step never pops (PROP-10).
	var streak: float = 0.8 - 0.3 * clampf((s.starved_h - 5.0) / 6.0, 0.0, 1.0) + 0.1 * dull
	v.streak_amount = streak * clampf((s.peak_rise - s.rise) / 0.3, 0.0, 1.0)
	v.lumps = clampf((0.15 + 0.7 * fresh + 0.25 * stiff) * (1.0 - 0.5 * loose) * (1.0 - liquid), 0.0, 1.0)
	v.hooch_depth = clampf(s.hooch, 0.0, 1.0)
	# Phase 8 contract fields: surface_m and hooch_m are uniforms since wave 2; spill_g waits in PENDING_FIELDS.
	v.surface_m = surface_m_of(s)
	v.spill_g = Sim.overflow_g(s)
	v.spill_dry = spill_dry_of(s)
	v.hooch_m = hooch_m_of(s, v.hooch_depth)
	v.surface_dryness = clampf(s.dryness, 0.0, 1.0)
	# dullness stays on mold_risk only: never the crumb or the hydration (D-118, QA's ask 7).
	v.dullness = dull
	var gloss: float = (0.35 + 0.35 * up) * (1.0 - 0.35 * stiff + 0.25 * loose)
	gloss += (0.85 - gloss) * liquid
	v.sheen = clampf(gloss * (1.0 - 0.85 * dull) * (1.0 - smoothstep(0.0, 0.5, crumb)), 0.0, 1.0)
	v.tint = _tint(s)
	v.fleck = _fleck(s)
	v.mold = MOLD_SHOWN if s.moldy else 0.0
	var big: bool = s.feed_u >= BIG_BUBBLE_U and (d.rise_phase == &"near_peak" or d.rise_phase == &"at_peak")
	v.big_bubble = 1.0 if big else 0.0
	v.time_override = -1.0
	v.cover = env.cover
	return v


## Phase 8 wave 1: the fed level (VisualParams.level_m), JarFill's height of Sim.jar_g() / PASTE_G_PER_ML. 0 to
## LEVEL_M_MAX; exactly the brim at BRIM_G. A spill lowers it, as it lowers jar_g.
static func level_m_of(s: StarterState) -> float:
	return JarFill.classic_height_m(Sim.jar_g(s) / SimConstants.PASTE_G_PER_ML)


## Phase 8: the risen surface's height (VisualParams.surface_m), JarFill's height of jar_g * rise / PASTE_G_PER_ML,
## with rise clamped as from_derived() clamps it.
static func surface_m_of(s: StarterState) -> float:
	return JarFill.classic_height_m(_risen_ml(s))


## Phase 8 wave 1: the loose layers on a body whose risen top holds `top_ml` (data-models §7, §11.5). Flour sits on
## the paste and water on the flour, as the starter shader stacks them: x = height_m(top + flour) - height_m(top),
## y = height_m(top + flour + water) - height_m(top + flour), all at PASTE_G_PER_ML. Through the table, so a layer
## in the shoulder is taller than in the body, and the top never passes the lip. Each at most FEED_LAYER_M_MAX.
static func layers_m(top_ml: float, flour_g: float, water_g: float) -> Vector2:
	var base: float = maxf(top_ml, 0.0)
	var f_ml: float = maxf(flour_g, 0.0) / SimConstants.PASTE_G_PER_ML
	var w_ml: float = maxf(water_g, 0.0) / SimConstants.PASTE_G_PER_ML
	var h0: float = JarFill.classic_height_m(base)
	var h1: float = JarFill.classic_height_m(base + f_ml)
	var h2: float = JarFill.classic_height_m(base + f_ml + w_ml)
	return Vector2(clampf(h1 - h0, 0.0, FEED_LAYER_M_MAX), clampf(h2 - h1, 0.0, FEED_LAYER_M_MAX))


## The body's volume at its risen top, in ml: jar_g x clamped rise / PASTE_G_PER_ML. surface_m_of() and the loose
## layers read it, so they share one top.
static func _risen_ml(s: StarterState) -> float:
	if s.empty:
		return 0.0
	var rise: float = clampf(s.rise, SimConstants.RISE_MIN, SimConstants.RISE_MAX)
	return Sim.jar_g(s) * rise / SimConstants.PASTE_G_PER_ML


## Phase 8 (data-models §11.5, as art fixed it): the hooch layer's thickness (VisualParams.hooch_m), measured
## down from the risen top. v = jar_g x rise / PASTE_G_PER_ML (the one density, hooch too). hooch_m is
## height_m(v) - height_m(max(v - hooch_g / PASTE_G_PER_ML, 0)) (fix 1: the inner clamp), at least
## HOOCH_M_FLOOR x smoothstep(HOOCH_M_FLOOR_START, HOOCH_M_FLOOR_FULL, hooch_depth) (fix 2: today's ramp), at most
## HOOCH_M_MAX. hooch_g is HOOCH_MASS_FRAC x hooch x jar_g. 0 with no hooch.
static func hooch_m_of(s: StarterState, hooch_depth: float) -> float:
	if hooch_depth <= 0.0:
		return 0.0
	var v: float = Sim.jar_g(s) * clampf(s.rise, SimConstants.RISE_MIN, SimConstants.RISE_MAX) \
		/ SimConstants.PASTE_G_PER_ML
	var hooch_ml: float = FeedLimits.hooch_g(s) / SimConstants.PASTE_G_PER_ML
	var m: float = JarFill.classic_height_m(v) - JarFill.classic_height_m(maxf(v - hooch_ml, 0.0))
	var floor_m: float = HOOCH_M_FLOOR * smoothstep(HOOCH_M_FLOOR_START, HOOCH_M_FLOOR_FULL, hooch_depth)
	return minf(maxf(m, floor_m), HOOCH_M_MAX)


static func _tint(s: StarterState) -> Color:
	var c := Color(0.0, 0.0, 0.0, 1.0)
	for k: StringName in s.flour_mix:
		var w: float = s.flour_mix[k]
		var t: Color = SimCatalog.TINTS.get(k, Color(1.0, 1.0, 1.0))
		c.r += t.r * w
		c.g += t.g * w
		c.b += t.b * w
	return c


## A per-flour factor (SimCatalog.DOME_K, SIZE_K) weighted by flour_mix. 1.0 for an unknown flour.
static func _blend(s: StarterState, table: Dictionary) -> float:
	var k: float = 0.0
	for id: StringName in s.flour_mix:
		var x: float = table.get(id, 1.0)
		k += x * s.flour_mix[id]
	return k


## spec §5: h_eff = culture_hydration / the mix's absorption.
static func _h_eff(s: StarterState) -> float:
	var ab: float = 0.0
	for id: StringName in s.flour_mix:
		var row: Array = SimConstants.FLOURS[id]
		var absorb: float = row[2]
		ab += s.flour_mix[id] * absorb
	return s.culture_hydration / ab if ab > 0.0 else s.culture_hydration


static func _fleck(s: StarterState) -> float:
	var f: float = 0.0
	for k: StringName in s.flour_mix:
		var x: float = SimCatalog.FLECKS.get(k, 0.0)
		f += x * s.flour_mix[k]
	return clampf(f, 0.0, 1.0)
