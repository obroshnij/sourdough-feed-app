"""VisualParams for the 6D looks (art-direction.md §24.7.3): sim.py v1.3 states through a Python port of
VisualMapper.from_derived. Dev only, feeds art/godot/look_6d_capture.gd.

    python3 -I art/godot/looks_6d.py [--sim=DIR] > art/godot/looks_6d.json

--sim=DIR reads sim.py from DIR instead of tools/sim-reference. The committed JSON was first made against sim.py
at 3d2ad3e (spec v1.3 crumb fix: a crumb never rises), before that commit reached this branch:
    git show 3d2ad3e:tools/sim-reference/sim.py > DIR/sim.py
sim.py v1.4 (spec §23, the brim) gives the same looks: on 2026-12-23 both made byte-identical JSON.

Prints JSON: {look: {"today": {...}, "proposed": {...}, "h_eff": x, "state": s, ...}}.
"today" is the mapper as it is (src/sim/visual_mapper.gd, 2026-12-18). "proposed" adds all of art's 6D
terms (§24.7.2: crumb, liquid, and activity and bubble_density scaled by c_on), so the game shader can draw it
once T2 has ported the terms. The prototype shader scales by c_on again, which changes nothing here: every look
has c_on 0 or 1. The port is a look-dev aid, not a test oracle: T1's mapper is the truth.

Phase 8 wave 3 (art-direction §25.9.8): both blocks carry the side layer's own amounts, side_density and side_size,
as VisualMapper.side_rise_of(), side_density_of() and side_size_of() give them (§25.8.6): rise_eff = rise +
clamp(0.5 * (peak_rise - rise), 0, 0.2), the formula StateLooks uses, with the mapper's mold gate on the density
and its flour factor on the size. "proposed" also takes the 6D crumb gate (c_on) on the density and the liquid
factor on the size, as the mapper does. Without them the game drew those sides with no side bubbles. The two blocks
agree on every look that CR1 and LF2 compare (c_on and liquid are 0 there), so those rows still measure only the
6D terms. The size table is art's, read from art/textures/side_mask_v2_coverage.json.
"""
import json
import math
import sys

import os  # noqa: E402

SIM_DIR = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "tools", "sim-reference")
for _a in sys.argv[1:]:
    if _a.startswith("--sim="):
        SIM_DIR = os.path.abspath(_a[len("--sim="):])
sys.path.insert(0, SIM_DIR)
import sim  # noqa: E402

TINTS = {"white_bread": (0.961, 0.922, 0.839), "whole_wheat": (0.847, 0.741, 0.596),
         "rye": (0.667, 0.576, 0.475), "spelt": (0.937, 0.863, 0.675)}
FLECKS = {"white_bread": 0.0, "whole_wheat": 0.6, "rye": 0.3, "spelt": 0.15}
DOME_K = {"white_bread": 1.0, "whole_wheat": 0.7, "rye": 0.3, "spelt": 0.7}
SIZE_K = {"white_bread": 1.0, "whole_wheat": 0.9, "rye": 0.75, "spelt": 1.0}
LEVEL_M_PER_G = 0.030 / 150.0
# Phase 8 side layer (§25.8.6): VisualMapper's SIDE_* constants and art's size table (the mapper keeps a copy of it).
SIDE_DENSITY_BASE, SIDE_DENSITY_SPAN, SIDE_DENSITY_RISE = 0.15, 0.85, 1.5
SIDE_PEAK_SHARE, SIDE_PEAK_CAP, SIDE_RISE_STEP = 0.5, 0.2, 0.1
with open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "textures", "side_mask_v2_coverage.json")) as _f:
    SIDE_SIZE_BY_RISE = [float(r["bubble_size"]) for r in json.load(_f)["rise_table"]["rows"]]


def clamp(x, a=0.0, b=1.0):
    return max(a, min(b, x))


def smoothstep(a, b, x):
    t = clamp((x - a) / (b - a))
    return t * t * (3 - 2 * t)


def blend(s, table):
    return sum(table.get(k, 1.0) * w for k, w in s.flour_mix.items())


def h_eff(s):
    ab = sum(sim.FLOURS[k][2] * w for k, w in s.flour_mix.items())
    return s.culture_hydration / ab


def side_rise_of(s):
    keep = clamp(SIDE_PEAK_SHARE * (s.peak_rise - s.rise), 0.0, SIDE_PEAK_CAP)
    return clamp(s.rise + keep, 1.0, 3.0)


def side_density_of(rise_eff):
    r = clamp(rise_eff, 1.0, 3.0)
    return clamp(SIDE_DENSITY_BASE + SIDE_DENSITY_SPAN * (r - 1.0) / SIDE_DENSITY_RISE)


def side_size_of(rise_eff):
    x = clamp((rise_eff - 1.0) / SIDE_RISE_STEP, 0.0, float(len(SIDE_SIZE_BY_RISE) - 1))
    i = min(int(math.floor(x)), len(SIDE_SIZE_BY_RISE) - 2)
    return SIDE_SIZE_BY_RISE[i] + (SIDE_SIZE_BY_RISE[i + 1] - SIDE_SIZE_BY_RISE[i]) * (x - i)


def mapper(s, env, proposed):
    state, phase, cause = sim.derive(s, env)
    r = sim.rates(s, env)
    activity = clamp(r["gas"])
    up = clamp((s.rise - 1.0) / 1.3)
    fallen = clamp((s.peak_rise - s.rise) / 0.4)
    fresh = math.exp(-s.since_feed_s / 3600.0)
    dull = clamp((s.mold_risk - 0.3) / (0.5 - 0.3))
    if s.moldy:
        dull = 1.0
    v = {}
    v["level_m"] = clamp(s.mass_g * LEVEL_M_PER_G, 0.0, 0.042)
    v["rise"] = clamp(s.rise, 1.0, 3.0)
    dome = 0.1 + 0.7 * up - 1.2 * fallen * clamp((s.peak_rise - 1.0) / 0.5)
    he = h_eff(s)
    firm = clamp((100.0 - he) / 40.0, -0.6, 1.0)
    stiff, loose = max(firm, 0.0), max(-firm, 0.0)
    dome *= blend(s, DOME_K) * (1.0 - 0.4 * loose)
    crumb = 1.0 - sim.dry_factor(s)
    liquid = smoothstep(125.0, 250.0, he)
    if proposed:
        dome *= (1.0 - crumb) * (1.0 - liquid)
    v["dome"] = clamp(dome, -1.0, 1.0)
    v["crack"] = 0.0
    v["activity"] = 0.0 if s.moldy else activity
    v["bubble_density"] = 0.0 if s.moldy else clamp(0.05 + 0.85 * activity)
    c_on = smoothstep(0.35, 0.5, 1.0 - sim.dry_factor(s))
    if proposed:   # §24.7.2: no pops and no breathing on a crumb
        v["activity"] *= 1.0 - c_on
        v["bubble_density"] *= 1.0 - c_on
    bsize = (0.1 + 0.7 * up + 0.3 * fallen) * blend(s, SIZE_K)
    if proposed:
        bsize *= 1.0 - 0.5 * liquid
    v["bubble_size"] = clamp(bsize)
    # Phase 8 (§25.8.6): the side layer's own amounts. The cap and the pops keep bubble_density and bubble_size.
    rise_eff = side_rise_of(s)
    v["side_density"] = (0.0 if s.moldy else side_density_of(rise_eff)) * ((1.0 - c_on) if proposed else 1.0)
    v["side_size"] = clamp(side_size_of(rise_eff) * blend(s, SIZE_K) * ((1.0 - 0.5 * liquid) if proposed else 1.0))
    v["peak_line"] = s.peak_rise if s.peak_rise > 1.0 else 0.0
    streak = 0.8 - 0.3 * clamp((s.starved_h - 5.0) / 6.0) + 0.1 * dull
    v["streak_amount"] = streak * clamp((s.peak_rise - s.rise) / 0.3)
    lumps = (0.15 + 0.7 * fresh + 0.25 * stiff) * (1.0 - 0.5 * loose)
    if proposed:
        lumps *= 1.0 - liquid
    v["lumps"] = clamp(lumps)
    v["hooch_depth"] = clamp(s.hooch)
    v["surface_dryness"] = clamp(s.dryness)
    v["dullness"] = dull
    if proposed:
        base = (0.35 + 0.35 * up) * (1.0 - 0.35 * stiff + 0.25 * loose)
        base = base + (0.85 - base) * liquid
        sheen = base * (1.0 - 0.85 * dull) * (1.0 - smoothstep(0.0, 0.5, crumb))
    else:
        sheen = (0.35 + 0.35 * up) * (1.0 - 0.85 * dull) * (1.0 - 0.35 * stiff + 0.25 * loose)
    v["sheen"] = clamp(sheen)
    tint = [0.0, 0.0, 0.0]
    for k, w in s.flour_mix.items():
        for i in range(3):
            tint[i] += TINTS[k][i] * w
    v["tint"] = tint
    v["fleck"] = clamp(sum(FLECKS[k] * w for k, w in s.flour_mix.items()))
    v["mold"] = 0.75 if s.moldy else 0.0
    v["big_bubble"] = 1.0 if (s.feed_u >= 0.85 and phase in ("near_peak", "at_peak")) else 0.0
    if proposed:
        v["crumb"] = crumb
        v["liquid"] = liquid
    return v, state, phase, cause


def scenario(name, kept, flours, water, hours, flour="white_bread", T=22.0, mold=None):
    env = sim.env_at(T)
    s = sim.mature()
    s = sim.feed(s, kept, flours, water, 0.5)
    s = sim.advance(s, hours, env)
    if mold is not None:   # push mold_risk to a stage (for the unhealthy and moldy crumb looks)
        s = sim.copy_state(s, mold_risk=mold, moldy=mold >= 1.0)
    out = {}
    for prop in (False, True):
        v, state, phase, cause = mapper(s, env, prop)
        out["proposed" if prop else "today"] = v
    out.update(dict(h_eff=round(h_eff(s), 2), state=state, phase=phase, cause=cause,
                    rise=round(s.rise, 3), mass_g=round(s.mass_g, 1), hooch=round(s.hooch, 3),
                    jar_hyd=round(s.culture_hydration, 1)))
    return name, out


def peak_time(kept, flours, water, T=22.0):
    env = sim.env_at(T)
    s = sim.feed(sim.mature(), kept, flours, water, 0.5)
    best, bt = 0.0, 0.0
    for i in range(1, 24 * 12):
        s = sim.advance(s, 1.0 / 12.0, env)
        if s.rise > best:
            best, bt = s.rise, i / 12.0
    return bt, best


def main():
    res = {}
    W = "white_bread"
    # The dry crumb: keep 50 g (100%) + flour only. 25 g water over 25 + F g flour.
    for nm, F in (("crumb_35", 25 / 0.35 - 25), ("crumb_29", 25 / 0.29 - 25), ("crumb_20", 100.0)):
        k, v = scenario(nm, 50.0, {W: F}, 0.0, 2.0)
        res[k] = v
    k, v = scenario("crumb_flour_only", 5.0, {W: 120.0}, 0.0, 2.0)
    res[k] = v
    k, v = scenario("crumb_20_rye", 50.0, {"rye": 100.0}, 0.0, 2.0)
    res[k] = v
    k, v = scenario("crumb_20_ww", 50.0, {"whole_wheat": 100.0}, 0.0, 2.0)
    res[k] = v
    k, v = scenario("crumb_20_watch", 50.0, {W: 100.0}, 0.0, 75.0)
    res[k] = v
    k, v = scenario("crumb_20_unhealthy", 50.0, {W: 100.0}, 0.0, 105.0)
    res[k] = v
    k, v = scenario("crumb_20_moldy", 50.0, {W: 100.0}, 0.0, 105.0, mold=1.0)
    res[k] = v
    # Reference and the wet end: 1:1 feeds at 100%, 167%, 300% and 567% (jar hydration).
    for nm, kept, F, Wt in (("normal_100", 50.0, 50.0, 50.0), ("runny_167", 50.0, 50.0, 100.0),
                            ("watery_300", 20.0, 20.0, 80.0), ("watery_567", 20.0, 20.0, 160.0)):
        bt, best = peak_time(kept, {W: F}, Wt)
        k, v = scenario(nm + "_peak", kept, {W: F}, Wt, bt)
        v["peak_h"] = bt
        res[k] = v
        k, v = scenario(nm + "_48h", kept, {W: F}, Wt, 48.0)
        res[k] = v
        k, v = scenario(nm + "_fed", kept, {W: F}, Wt, 0.25)
        res[k] = v
    json.dump(res, sys.stdout, indent=1)


if __name__ == "__main__":
    main()
