class_name ForwardRun
extends RefCounted
## The starter at chosen times if nothing changes (architecture §18.3, mechanics §17.3): what the share nudge's plan
## reads at each candidate fire time. Pure: steps a copy of the state in one place, and nothing changes while the
## app is closed, so it is exact. Notifier.plan_share() reads it and never steps; tests build one with add().
##
## A sample is the derived state label, the rise phase, mold_risk and the Day (StarterSnapshot.day_number_of()),
## keyed by a wall-clock time. As in Notifier.plan(), only the time left carries over: a wall-clock time R is the
## state's sim time plus (R - real_now_unix), so a debug time scale never divides it. A time not after
## real_now_unix, or more than HORIZON_S after it, is never sampled.

## Architecture §18.3: the share horizon, at most 48 h.
const HORIZON_S: int = 48 * 3600

var times: PackedInt64Array = PackedInt64Array()
var labels: Array[StringName] = []
var phases: Array[StringName] = []
var mold_risks: PackedFloat64Array = PackedFloat64Array()
var days: PackedInt32Array = PackedInt32Array()
## Sim steps run() took (0 for a fake). For the share plan's [timing] line.
var steps: int = 0


## Steps a copy of `state` in `env` and samples it at each of `at_unix` (wall-clock seconds, any order). Steps on
## the sim grid: a time between steps reads the first step at or after it. It stops at the last time asked for, so
## the cost is at most HORIZON_S of steps. `utc_offset_s` is the offset the Day count reads
## (Clock.local_utc_offset_s()). An empty or null state samples nothing.
static func run(state: StarterState, env: EnvironmentState, at_unix: PackedInt64Array, real_now_unix: int,
		utc_offset_s: int) -> ForwardRun:
	var out := ForwardRun.new()
	if state == null or env == null or state.empty:
		return out
	var wanted: Array[int] = []
	for t: int in at_unix:
		if t > real_now_unix and t - real_now_unix <= HORIZON_S and not wanted.has(t):
			wanted.append(t)
	wanted.sort()
	var s: StarterState = state.copy()
	var to_sim: int = state.sim_time_unix - real_now_unix
	for t: int in wanted:
		while s.sim_time_unix < t + to_sim:
			Sim.step(s, env)
			out.steps += 1
		var d: DerivedState = StateDeriver.derive(s, env)
		out.add(t, d.state, d.rise_phase, s.mold_risk, StarterSnapshot.day_number_of(s, utc_offset_s))
	return out


## Records one sample (the run's own, or a test's fake).
func add(at_unix: int, label: StringName, phase: StringName, mold_risk: float, day: int) -> void:
	times.append(at_unix)
	labels.append(label)
	phases.append(phase)
	mold_risks.append(mold_risk)
	days.append(day)


## The sample's index at `at_unix`, -1 when the run has none there.
func find(at_unix: int) -> int:
	for i: int in times.size():
		if times[i] == at_unix:
			return i
	return -1
