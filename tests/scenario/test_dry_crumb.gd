extends TestCase
## BT-32 and AC-42.29's sim side: the dry crumb (spec v1.3 §22.4, §22.9; mechanics §16.5; D-116, D-117, D-119).
## MATURE, keep 50 g + 100 g white flour and no water (20%), at the counter. Pure sim, minute steps, with the
## state read before each step the way sim.py's advance() reads it, so every time below is sim.py's to the minute.
## The expected numbers are sim.py's (spec v1.3, 2026-12-18), from V37 and the same calls:
## - left at the counter: `dormant` with cause `dry` from the first minute, mold_risk at the watch stage from
##   70.6 h, `unhealthy` from 102.63 h, `moldy` at 208.65 h (never before 168 h); rise exactly 1.0 and hooch
##   exactly 0 throughout, and a crumb (dry_f under 0.5, crumb amount 1.0) in every state;
## - 0 to 12 g of water on the crumb (20 to 29.6%): rise exactly 1.0 for 48 h; 13 g (30.4%) rises (1.03x);
## - revival with 1:1:1 every 12 h (mechanics BT-32): after 1 day dry, vigor 0.906 and feed 1 at 120% of a normal
##   1:1:1 peak; after 3 and 5 days, feed 2 at 104% and 106%; 14 days dry in the fridge, one `recovering` feed,
##   then feed 2 at 108%.
## DIFF-01 already replays T28 (the crumb for 10 days) and T29 (a crumb revived with water) row by row. This file
## checks the claims the ACs make, so a change that moves a trace and its golden together still has to keep them.
## Requires T1's p6d_core (spec §22 in the GDScript sim, `dormant` cause `dry`, the crumb readouts).

const SIM_PATH: String = "res://src/sim/sim.gd"
const FLOUR: StringName = &"white_bread"
const STEPS_PER_H: int = 60
## sim.py's first times, in hours. Within 3 minutes: the GDScript sim follows sim.py to 1e-9 relative.
const WATCH_H: float = 70.6
const UNHEALTHY_H: float = 102.633
const MOLDY_H: float = 208.65
const TIME_TOL_H: float = 0.05
## mechanics §16.5: a crumb left dry molds no sooner than 7 days (168 h).
const MOLDY_NOT_BEFORE_H: float = 168.0
## BT-32's "back to 85% of a normal rise on feed 1" (after 1 day dry only) and "normal on feed 2", as a share of
## MATURE's 1:1:1 peak. After 5 days and after 14 in the fridge, feed 1 is under 85% (0.78 and 0.79 at p6d_core) and
## BT-32 claims nothing for it.
const FEED_1_SHARE: float = 0.85
const NORMAL_SHARE: float = 0.95

var _sim: GDScript = null
var _counter: EnvironmentState = null
var _fridge: EnvironmentState = null


func before_each() -> void:
	_sim = load(SIM_PATH)
	_counter = EnvironmentState.at_location(&"counter")
	_fridge = EnvironmentState.at_location(&"fridge")


func _ready_for_crumb() -> bool:
	if not (require(&"m2_sim") and require(&"p6d_core")):
		return false
	var ok: bool = true
	for m: StringName in [&"dry_factor", &"is_crumb", &"crumb_amount"]:
		ok = check(_has_method(m), "Sim.%s(state) exists (spec v1.3 §22.4, §22.9)" % m) and ok
	return ok


## BT-32, AC-42.29: the crumb left at the counter for 10 days.
func test_bt_32_a_crumb_left_at_the_counter_never_rises_and_molds_no_sooner_than_168_h() -> void:
	if not _ready_for_crumb():
		return
	var s: StarterState = _crumb(0.0)
	var d0: DerivedState = StateDeriver.derive(s, _counter)
	check(d0.state == &"dormant" and d0.dormant_cause == &"dry",
		"At once: dormant with cause dry, got %s (%s)" % [d0.state, d0.dormant_cause])
	var first: Dictionary[StringName, float] = {}
	var order: Array[StringName] = []
	var wrong_status: String = ""
	var risen: String = ""
	var not_crumb: String = ""
	for i: int in 240 * STEPS_PER_H:
		var h: float = float(i) / STEPS_PER_H
		var d: DerivedState = StateDeriver.derive(s, _counter)
		if not first.has(d.state):
			first[d.state] = h
			order.append(d.state)
		if not first.has(&"watch") and s.mold_risk >= SimConstants.MOLD_WATCH:
			first[&"watch"] = h
			order.append(&"watch")
		if wrong_status.is_empty() and d.state != &"unhealthy" and d.state != &"moldy" \
				and not (d.state == &"dormant" and d.dormant_cause == &"dry"):
			wrong_status = "%.3f h: %s (%s)" % [h, d.state, d.dormant_cause]
		if risen.is_empty() and (s.rise != 1.0 or s.peak_rise != 1.0 or s.hooch != 0.0):
			risen = "%.3f h: rise %s, peak %s, hooch %s" % [h, show(s.rise), show(s.peak_rise), show(s.hooch)]
		if not_crumb.is_empty() and not (_is_crumb(s) and _crumb_amount(s) == 1.0):
			not_crumb = "%.3f h: dry_f %s, crumb amount %s" % [h, show(_dry_f(s)), show(_crumb_amount(s))]
		Sim.step(s, _counter)
	check(wrong_status.is_empty(),
		"Until unhealthy the status reads dormant with cause dry; first other: %s" % wrong_status)
	check(risen.is_empty(), "A crumb never rises and makes no hooch (D-119, spec §22.4); first change: %s" % risen)
	check(not_crumb.is_empty(), "A crumb in every state, moldy included (spec §22.9, V37); first miss: %s" % not_crumb)
	_check_first(first, &"watch", WATCH_H, "mold_risk reaches the watch stage")
	_check_first(first, &"unhealthy", UNHEALTHY_H, "unhealthy")
	_check_first(first, &"moldy", MOLDY_H, "moldy")
	check(first.get(&"moldy", 0.0) >= MOLDY_NOT_BEFORE_H,
		"Moldy no sooner than 168 h (mechanics §16.5), got %s h" % show(first.get(&"moldy", -1.0)))
	var want: Array[StringName] = [&"dormant", &"watch", &"unhealthy", &"moldy"]
	check_eq(order, want, "The order of what happens")


## AC-42.29 and spec §14 (D-116, D-117): the readouts say crumb in every state, and mold always wins the surface.
func test_bt_32_the_readouts_say_crumb_until_mold() -> void:
	if not _ready_for_crumb():
		return
	var at: Array[Dictionary] = [
		{"h": 1, "env": _counter, "state": &"dormant", "cause": &"dry", "warn": false},
		{"h": 72, "env": _counter, "state": &"dormant", "cause": &"dry", "warn": true},
		{"h": 110, "env": _counter, "state": &"unhealthy", "cause": &"", "warn": true},
		{"h": 14 * 24, "env": _fridge, "state": &"dormant", "cause": &"cold", "warn": false},
	]
	for c: Dictionary in at:
		var env: EnvironmentState = c["env"]
		var hours: int = c["h"]
		var s: StarterState = _advance(_crumb(0.0), hours, env)
		var where: String = "%d h at the %s" % [hours, env.location]
		var d: DerivedState = StateDeriver.derive(s, env)
		check(d.state == c["state"] and d.dormant_cause == c["cause"],
			"%s: %s (%s), got %s (%s)" % [where, c["state"], c["cause"], d.state, d.dormant_cause])
		var cons: InspectionReadout = Inspection.read(s, env, &"consistency")
		var want: Array[StringName] = [&"dry_crumb"]
		check(cons.observations == want, "%s: consistency dry_crumb, got %s" % [where, str(cons.observations)])
		var surf: InspectionReadout = Inspection.read(s, env, &"surface")
		check(not surf.observations.is_empty() and surf.observations[0] == &"crumbly",
			"%s: the surface's shape is crumbly, got %s" % [where, str(surf.observations)])
		check_eq(surf.is_warning, c["warn"], "%s: the surface is a warning only from the watch stage" % where)
	var moldy: StarterState = _advance(_crumb(0.0), 14 * 24, _counter)
	var top: InspectionReadout = Inspection.read(moldy, _counter, &"surface")
	check(moldy.moldy and _is_crumb(moldy), "14 d at the counter: moldy and still a crumb (V37)")
	check(not top.observations.is_empty() and top.observations[0] == &"fuzzy_spots",
		"14 d at the counter: fuzzy_spots wins over crumbly (hard rule 5), got %s" % str(top.observations))


## D-119, spec §22.4: under an effective 30% a crumb's rise stays exactly 1.0, and from 30% it rises.
func test_bt_32_rise_stays_exactly_1_below_30_percent() -> void:
	if not _ready_for_crumb():
		return
	for water: float in [0.0, 3.0, 6.0, 9.0, 12.0, 13.0, 15.0]:
		var s: StarterState = _crumb(water)
		var hyd: String = "%s g water (%.1f%%)" % [show(water), s.culture_hydration]
		var d0: DerivedState = StateDeriver.derive(s, _counter)
		var crumb0: bool = _is_crumb(s)
		var top: float = s.rise
		for i: int in 48 * STEPS_PER_H:
			Sim.step(s, _counter)
			top = maxf(top, s.rise)
		if water <= 12.0:
			check(top == 1.0, "%s: rise exactly 1.0 for 48 h, got a top of %s" % [hyd, show(top)])
			check(crumb0 and d0.state == &"dormant" and d0.dormant_cause == &"dry",
				"%s: a crumb, dormant with cause dry, got %s (%s)" % [hyd, d0.state, d0.dormant_cause])
		else:
			check(top > 1.0 + 1e-6, "%s: a stiff dough that rises, got a top of %s" % [hyd, show(top)])
			check(not crumb0 and d0.state != &"dormant",
				"%s: not a crumb and not dormant, got %s (%s)" % [hyd, d0.state, d0.dormant_cause])


## BT-32's revival: dry for a while, then 1:1:1 every 12 h at the counter.
func test_bt_32_water_and_a_feed_bring_it_back() -> void:
	if not _ready_for_crumb():
		return
	var base: StarterState = SimFixtures.mature()
	Sim.feed(base, 50.0, {FLOUR: 50.0}, 50.0, 0.5, false)
	var normal: float = _peak_12h(base, [false])
	var cases: Array[Dictionary] = [
		{"name": "1 day dry", "h": 24, "env": _counter, "state": &"dormant", "cause": &"dry", "normal_on": 1},
		{"name": "3 days dry", "h": 72, "env": _counter, "state": &"dormant", "cause": &"dry", "normal_on": 2},
		{"name": "5 days dry", "h": 120, "env": _counter, "state": &"unhealthy", "cause": &"", "normal_on": 2},
		{"name": "14 days dry in the fridge", "h": 14 * 24, "env": _fridge, "state": &"dormant", "cause": &"cold",
			"normal_on": 2},
	]
	for c: Dictionary in cases:
		var env: EnvironmentState = c["env"]
		var hours: int = c["h"]
		var s: StarterState = _advance(_crumb(0.0), hours, env)
		var d: DerivedState = StateDeriver.derive(s, env)
		check(d.state == c["state"] and d.dormant_cause == c["cause"],
			"%s: %s (%s) before the feed, got %s (%s)" % [c["name"], c["state"], c["cause"], d.state, d.dormant_cause])
		if hours == 24:
			check_close(s.vigor, 0.906, 0.0, 0.01, "1 day dry: vigor about 0.91 (BT-32)")
		var peaks: PackedFloat64Array = PackedFloat64Array()
		var recovering: Array[bool] = []
		for k: int in 3:
			Sim.feed(s, 50.0, {FLOUR: 50.0}, 50.0, 0.5, false)
			var saw: Array[bool] = [false]
			peaks.append(_peak_12h(s, saw))
			recovering.append(saw[0])
		var shares: String = "%.3f, %.3f, %.3f of a normal peak of %.3f" % [
			peaks[0] / normal, peaks[1] / normal, peaks[2] / normal, normal]
		if hours == 24:
			check(peaks[0] >= FEED_1_SHARE * normal, "1 day dry: feed 1 back to at least 85%% (%s)" % shares)
		var on: int = c["normal_on"]
		check(peaks[on - 1] >= NORMAL_SHARE * normal and peaks[2] >= NORMAL_SHARE * normal,
			"%s: normal from feed %d (%s)" % [c["name"], on, shares])
		if env == _fridge:
			check(recovering[0] and not recovering[1] and not recovering[2],
				"14 days in the fridge: one recovering feed, then none (as L-8), got %s" % str(recovering))


func _check_first(first: Dictionary[StringName, float], key: StringName, want_h: float, what: String) -> void:
	if not check(first.has(key), "%s within 240 h" % what):
		return
	check_close(first[key], want_h, 0.0, TIME_TOL_H, "%s first at sim.py's %s h" % [what, show(want_h)])


## MATURE fed 50 g kept + 100 g white flour + `water`, feed_u 0.5, no hooch. Not stepped.
func _crumb(water: float) -> StarterState:
	var s: StarterState = SimFixtures.mature()
	Sim.feed(s, 50.0, {FLOUR: 100.0}, water, 0.5, false)
	return s


func _advance(s: StarterState, hours: int, env: EnvironmentState) -> StarterState:
	for i: int in hours * STEPS_PER_H:
		Sim.step(s, env)
	return s


## The highest rise in 12 h at the counter, stepping `s` in place. `saw_recovering[0]` turns true when any
## minute reads `recovering`.
func _peak_12h(s: StarterState, saw_recovering: Array[bool]) -> float:
	var top: float = s.rise
	for i: int in 12 * STEPS_PER_H:
		if StateDeriver.derive(s, _counter).state == &"recovering":
			saw_recovering[0] = true
		Sim.step(s, _counter)
		top = maxf(top, s.rise)
	return top


func _has_method(method: StringName) -> bool:
	for m: Dictionary in _sim.get_script_method_list():
		if StringName(m.get("name", "")) == method:
			return true
	return false


func _dry_f(s: StarterState) -> float:
	return float(_sim.call(&"dry_factor", s))


func _is_crumb(s: StarterState) -> bool:
	return bool(_sim.call(&"is_crumb", s))


func _crumb_amount(s: StarterState) -> float:
	return float(_sim.call(&"crumb_amount", s))
