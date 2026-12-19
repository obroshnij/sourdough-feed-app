class_name VisualMapper
extends RefCounted
## State to shader uniforms (data-models.md §7, art-direction.md §6 and §8). Pure.
## Every field is a continuous function of the stored variables, so a 60 s step never pops (PROP-10).
## The jar never shows what the sim didn't produce (hard rule 2): mold is nonzero only when moldy.
## v0 mapping toward the art-direction §6 look-dev targets; art-director and the scientist tune it.

## About 0.030 m for 150 g in classic_jar v0 (data-models §7).
const LEVEL_M_PER_G: float = 0.030 / 150.0
const LEVEL_M_MAX: float = 0.042
## Art-direction §6: moldy shows colonies at 0.75. The view fades them in over 2 s.
const MOLD_SHOWN: float = 0.75
const BIG_BUBBLE_U: float = 0.85
## The least crack the jar shows once the top cracks (Inspection.shows_cracks), art-direction §20.2.
const CRACK_FLOOR: float = 0.35
## 6C: the feed_u during_feed() feeds its look with. The look right after a feed doesn't depend on it (HF-04).
const FEED_LOOK_U: float = 0.5
## 6C: the flour and water layers' top (data-models §7), about 150 g at the paste's LEVEL_M_PER_G.
const FEED_LAYER_M_MAX: float = 0.03


static func from_state(s: StarterState, env: EnvironmentState) -> VisualParams:
	if s.empty:
		return empty_jar(env)
	return from_derived(s, env, StateDeriver.derive(s, env))


## 6C (architecture §16.3): what the jar shows mid hand feed. Hard rule 2: only the real state and the player's
## own measured grams, nothing invented.
## - Before stirring (feed_mix 0): from_state() of the live state, with level_m from the starter left in the jar
##   (draft.kept_g, which follows the pour and the discard) and hooch_depth thinned by the share poured off.
## - feed_flour_m and feed_water_m: the flour and water grams at the paste's LEVEL_M_PER_G, up to 0.03 m each,
##   times (1 - feed_mix). The view may draw dry flour fluffier; that's a look, not a sim number.
## - feed_mix (draft.stir) blends every other field toward from_state() of the state right after
##   draft.to_action() (feed_u 0.5): level_m is then (kept + feed_mix x (flour + water)) x LEVEL_M_PER_G. At
##   feed_mix 1 every field but the feed_* ones equals that look (HF-04), so the commit can't pop. feed_u only
##   shapes the rates after the feed, so the look right after it doesn't depend on it.
## A refused draft, no draft, an empty jar or a moldy starter gives from_state(): a moldy starter is never shown
## being fed (hard rule 5).
static func during_feed(s: StarterState, env: EnvironmentState, draft: FeedDraft) -> VisualParams:
	if draft == null or draft.is_refused() or s.empty or s.moldy:
		return from_state(s, env)
	var v: VisualParams = from_state(s, env)
	v.level_m = clampf(draft.kept_g * LEVEL_M_PER_G, 0.0, LEVEL_M_MAX)
	if draft.hooch_g > 0.0:
		v.hooch_depth *= clampf(1.0 - draft.hooch_poured_g / draft.hooch_g, 0.0, 1.0)
	var mix: float = clampf(draft.stir, 0.0, 1.0)
	if mix > 0.0:
		var fed: StarterState = s.copy()
		var a: FeedAction = draft.to_action()
		Sim.feed(fed, a.kept_g, a.flour_g, a.water_g, FEED_LOOK_U, a.hooch_choice == FeedDraft.HOOCH_STIR_IN)
		v = _blend_look(v, from_state(fed, env), mix)
	v.feed_active = true
	v.feed_mix = mix
	v.feed_flour_m = clampf(roundf(draft.flour_g) * LEVEL_M_PER_G, 0.0, FEED_LAYER_M_MAX) * (1.0 - mix)
	v.feed_water_m = clampf(roundf(draft.water_g) * LEVEL_M_PER_G, 0.0, FEED_LAYER_M_MAX) * (1.0 - mix)
	return v


## 6D (architecture §17.5): what the jar shows while the counter is open. Replaces during_feed() once 6C is
## removed. Hard rule 2: only the real state and the player's own grams.
## - The body: from_state(s) until draft.body_changed(); after a pour-out or a stir, from_state() of Sim.feed() on
##   a copy of s with the kept grams, the stirred part of each flour and of the water, FEED_LOOK_U and the hooch
##   choice.
## - On top: hooch_depth from the state while hooch_state is on_top, else 0; feed_flour_m and feed_water_m from
##   the loose grams at LEVEL_M_PER_G (up to FEED_LAYER_M_MAX each); feed_mix = draft.mixed_k(); feed_active.
## - No pop (HF-04): with nothing loose and no hooch on top, it equals from_state() of the state after
##   apply(draft.to_action()) with FEED_LOOK_U, within 0.001 per field.
## A refused draft, no draft, an empty jar or a moldy starter gives from_state() (hard rule 5).
static func during_jar(s: StarterState, env: EnvironmentState, draft: JarDraft) -> VisualParams:
	if draft == null or draft.is_refused() or s.empty or s.moldy:
		return from_state(s, env)
	var v: VisualParams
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
	else:
		v = from_state(s, env)
	v.hooch_depth = clampf(s.hooch, 0.0, 1.0) if draft.hooch_state == JarDraft.HOOCH_ON_TOP else 0.0
	var loose_flour: float = 0.0
	for id: StringName in draft.loose_flours_g:
		loose_flour += draft.loose_flours_g[id]
	v.feed_flour_m = clampf(loose_flour * LEVEL_M_PER_G, 0.0, FEED_LAYER_M_MAX)
	v.feed_water_m = clampf(draft.loose_water_g * LEVEL_M_PER_G, 0.0, FEED_LAYER_M_MAX)
	v.feed_mix = draft.mixed_k()
	v.feed_active = true
	return v


## Every look uniform of `a` moved toward `b` by `t` (tint per channel). cover and time_override stay `a`'s,
## and so do the feed_* fields, which during_feed() sets right after (feed_active is a bool, not a float).
static func _blend_look(a: VisualParams, b: VisualParams, t: float) -> VisualParams:
	var v: VisualParams = a.copy()
	for u: StringName in VisualParams.UNIFORMS:
		if u == &"tint" or u == &"time_override" or String(u).begins_with("feed_"):
			continue
		var x: float = a.get(u)
		var y: float = b.get(u)
		v.set(u, x + (y - x) * t)
	v.tint = a.tint.lerp(b.tint, t)
	return v


## Phase 4: a washed, empty jar. level_m 0 and every look at rest; the view hides the starter (and the band)
## when StarterSnapshot.empty_jar is true.
static func empty_jar(env: EnvironmentState) -> VisualParams:
	var v := VisualParams.new()
	v.level_m = 0.0
	v.rise = 1.0
	v.cover = env.cover if env != null else &"loose_lid"
	return v


static func from_derived(s: StarterState, env: EnvironmentState, d: DerivedState) -> VisualParams:
	var v := VisualParams.new()
	var up: float = clampf((s.rise - 1.0) / 1.3, 0.0, 1.0)
	var fallen: float = clampf((s.peak_rise - s.rise) / 0.4, 0.0, 1.0)
	var fresh: float = exp(-s.since_feed_s / 3600.0)
	var dull: float = clampf((s.mold_risk - SimConstants.MOLD_WATCH) / (SimConstants.MOLD_WARN - SimConstants.MOLD_WATCH), 0.0, 1.0)
	if s.moldy:
		dull = 1.0
	v.level_m = clampf(s.mass_g * LEVEL_M_PER_G, 0.0, LEVEL_M_MAX)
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
	v.peak_line = s.peak_rise if s.peak_rise > 1.0 else 0.0
	# art-direction §6: about 0.8 while collapsing, 0.5 once hungry (the residue dries over about 6 h from
	# hunger onset, near 5 weighted starved hours at the counter), 0.6 at unhealthy and moldy (crusted).
	# Continuous, so a step never pops (PROP-10).
	var streak: float = 0.8 - 0.3 * clampf((s.starved_h - 5.0) / 6.0, 0.0, 1.0) + 0.1 * dull
	v.streak_amount = streak * clampf((s.peak_rise - s.rise) / 0.3, 0.0, 1.0)
	v.lumps = clampf((0.15 + 0.7 * fresh + 0.25 * stiff) * (1.0 - 0.5 * loose) * (1.0 - liquid), 0.0, 1.0)
	v.hooch_depth = clampf(s.hooch, 0.0, 1.0)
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
