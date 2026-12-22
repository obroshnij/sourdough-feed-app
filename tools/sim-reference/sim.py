#!/usr/bin/env python3
"""Sourdough starter reference model. Implements docs/starter-simulation-spec.md v1.4.

Owner: sourdough-scientist. Pure Python 3, standard library only, one file.
This is the oracle the GDScript sim is tested against. It is not game code.

    python3 -I sim.py vectors       # test vectors V1 to V39 (spec §18, §23.5, §23.10)
    python3 -I sim.py calibration   # calibration rows (spec §15)
    python3 -I sim.py all           # both
    python3 -I sim.py trace OUTDIR  # golden JSON traces for the GDScript port

Exit code: 1 if any test-vector check fails, else 0.
"""
import math
import random
import sys
from dataclasses import dataclass, field, replace

# ------------------------------------------------------------------ parameters (spec §3 to §10, §19)
P = dict(
    y_tmin=8.0, y_topt=27.0, y_tmax=36.0,      # yeast growth, Gaenzle 1998
    l_tmin=3.5, l_topt=32.5, l_tmax=41.0,      # LAB growth, Gaenzle 1998
    mu_y=0.405, mu_l=0.540, ks_food=0.03, cap=1.5, pop_floor=0.001,
    death_y=0.012, death_l=0.006,
    eat=0.16, lab_gas=0.35, gas_gain=0.45, leak=0.085, leak_acid=0.5,
    acid_rate=0.22, acid_starve=0.02, l_acid_stop=0.95, y_acid_stop=1.15,
    hooch_rate=0.022, hooch_delay_h=6.0,
    vigor_grace_h=8.0, vigor_loss=0.0075, vigor_gain=0.11, vigor_floor=0.15,
    mold_onset_h=24.0, mold_rate=0.0070, mold_mult_cap=2.2, mold_slow=0.6,
    mold_feed_keep=0.3, mold_decay=0.02,
    dry_rate=0.045,
    mat_step=0.01024, mat_w_cap=2.5,
    hungry_food=0.10, dormant_cold_ferm=0.30, dormant_starved_h=60.0,
    recover_vigor=0.6, recover_at_feed=0.75, mold_watch=0.3, mold_warn=0.5,
    tau_h=1.5, dt_s=60.0, t_env_min=0.0, t_env_max=40.0,
    # v1.3 free feeding (spec §22). Inside the v1.2 domain every new factor is exactly 1 (or 0), so V1 to V26 and
    # traces T01 to T26 are unchanged to the bit.
    fresh_full=0.40,                                   # §22.3 feed strength q: full at a fresh flour share of 0.40
    kept_min_g=0.001, culture_hyd_max=10000.0,         # §22.1 numeric guards, not game limits
    h_eff_min=1.0, h_eff_max=1000.0,                   # §22.4 effective hydration as the rates read it
    dry_zero=20.0, dry_full=40.0, dry_dormant=0.5,     # §22.4 dry end: dry_f 0 at h_eff 20, 1 from 40; dormant below 0.5
    dry_ramp=0.1,                                      # §22.4 fermentation fades in over dry_f 0.5 to 0.6 (h_eff 30 to 32)
    wet_from=200.0, wet_to=500.0, wet_ret_min=0.1,     # §22.5 wet end: gas held falls from h_eff 200 to 500
    thin_ref=300.0,                                    # §22.5 wet end: food use per culture gram, (100 + h_eff) / 300
)
FLOURS = {  # speed, acid, absorb, retain (spec §4)
    'white_bread': (1.00, 1.00, 1.00, 1.00),
    'whole_wheat': (1.20, 1.35, 1.12, 0.85),
    'rye':         (1.35, 1.70, 1.25, 0.65),
    'spelt':       (1.10, 1.10, 0.95, 0.85),
}
COVER_DRY = {'loose_lid': 0.35, 'cloth': 1.0, 'tight_lid': 0.05}
CONTAINER_DRY = {'classic_jar': 1.0, 'wide_mouth_jar': 1.3, 'ceramic_crock': 1.0, 'fermentation_vessel': 0.3}
LOCATIONS = {'counter': (22.0, 50.0), 'warm_spot': (26.0, 40.0), 'window_sill': (18.0, 55.0),
             'fridge': (4.0, 70.0), 'proofing_box': (26.0, 60.0)}
DESCRIPTORS = ['wet_flour', 'mildly_fruity', 'fresh_yeasty', 'yogurt', 'pleasantly_tangy',
               'strongly_acidic', 'alcohol', 'acetone', 'cheesy', 'musty']


def clamp(x, a=0.0, b=1.0):
    return a if x < a else (b if x > b else x)


# ------------------------------------------------------------------ temperature (spec §3)
def ctmi(T, tmin, topt, tmax):
    if T <= tmin or T >= tmax:
        return 0.0
    dmin = T - tmin
    num = (T - tmax) * dmin * dmin
    den = (topt - tmin) * ((topt - tmin) * (T - topt) - (topt - tmax) * (topt + tmin - 2.0 * T))
    return max(0.0, num / den)


_FERM_REF = ctmi(24.0, -2.0, 34.0, 45.0)


def ferm(T):
    return ctmi(T, -2.0, 34.0, 45.0) / _FERM_REF


def dec(T):
    m = 2.2 ** ((T - 24.0) / 10.0)
    if T > 34.0:
        m *= max(0.0, (45.0 - T) / 11.0)
    return m


def mold_t(T):
    if T > 3.0:
        return clamp(0.05 + 0.05 * (T - 3.0), 0.0, 1.6)
    return max(0.0, 0.05 * T / 3.0)


# ------------------------------------------------------------------ state and environment (spec §1, §2)
@dataclass
class Env:
    temp_c: float = 22.0
    rh: float = 50.0
    cover: str = 'loose_lid'
    container: str = 'classic_jar'


def location(name, cover='loose_lid'):
    t, rh = LOCATIONS[name]
    return Env(t, rh, cover)


@dataclass
class State:  # defaults = the MATURE seed state of spec §18
    food: float = 0.05
    food_at_feed: float = 0.0
    yeast: float = 0.9
    lab: float = 0.95
    acid: float = 0.85
    rise: float = 1.15
    peak_rise: float = 2.2
    peak_rate: float = 0.5
    hooch: float = 0.0
    dryness: float = 0.0
    vigor: float = 1.0
    vigor_at_feed: float = 1.0
    maturity: float = 0.6
    starved_h: float = 0.0
    mold_risk: float = 0.0
    moldy: bool = False
    temp_c: float = 22.0
    since_feed_s: float = 0.0
    mass_g: float = 100.0
    culture_hydration: float = 100.0
    flour_mix: dict = field(default_factory=lambda: {'white_bread': 1.0})
    feed_u: float = 0.5
    feed_jitter: float = 1.0


def copy_state(s, **kw):
    return replace(s, flour_mix=dict(s.flour_mix), **kw)


def flour_props(mix):
    sp = ac = ab = rt = 0.0
    for k, w in mix.items():
        a, b, c, d = FLOURS[k]
        sp += w * a; ac += w * b; ab += w * c; rt += w * d
    return sp, ac, ab, rt


# ------------------------------------------------------------------ the jar to the brim (spec §23, v1.4)
BRIM_ML = 723.0          # §23.1: the jar's volume to the lip top (art, jar_v0.glb)
PASTE_G_PER_ML = 1.074   # §23.1: stirred paste, about 10% air (SCI §14.1); one value for every mix
BRIM_G = 776.5           # §23.1: BRIM_ML * PASTE_G_PER_ML is 776.502; stored as its own literal, never the product
SPILL_LINE_G = 5.0       # §23.3: the smallest overflow that is an event (rose_over_top) and a journal line (tuned)


def jar_g(s):
    """Spec §23.2. Grams in the jar now. The paste that rose past the brim has left with the jar's own composition,
    so this is mass_g capped at what fits at the highest rise since the last action. Equal to mass_g whenever
    mass_g * peak_rise <= BRIM_G (every save before v1.4, and every golden trace). Pure; no stored field."""
    return min(s.mass_g, BRIM_G / s.peak_rise)


def overflow_g(s):
    """Spec §23.2. Grams that ran down the outside since the last action. Never falls between actions;
    the next action makes the loss permanent (its keep is clamped to jar_g)."""
    return s.mass_g - jar_g(s)


def rose_over_top(before, after):
    """Spec §23.3 event rule, evaluated on each 60 s step (catch-up included): True on the one step where the
    overflow since the last action first reaches SPILL_LINE_G. overflow_g never falls between actions, so this is
    true at most once between two actions. An action resets the overflow to 0 (it stirs: peak_rise 1)."""
    return overflow_g(before) < SPILL_LINE_G <= overflow_g(after)


# ------------------------------------------------------------------ feeding (spec §6, §22)
def _kept(s, kept_g):
    """Grams kept, clamped to what is in the jar (jar_g, §23.2). The 0.001 g floor is a numeric guard; the 5 g
    scrape is a UI limit (§22.1)."""
    return max(P['kept_min_g'], min(kept_g, jar_g(s)))


def feed_strength(s, kept_g, flour_g):
    """Spec §22.3. q in [0, 1]: the fresh flour's share of all flour after the action, over fresh_full.
    q = 1 from about 1:0.33 (flour over kept, 100% starter) up; q = 0 with no flour."""
    kept_flour = _kept(s, kept_g) * 100.0 / (100.0 + s.culture_hydration)
    return clamp((flour_g / (kept_flour + flour_g)) / P['fresh_full'])


def feed(s, kept_g, flours, water_g, feed_u=0.5, stir_in=False):
    """Spec §6 and §22. Any action that changed the jar: keep (pour out), add flour(s), add water, stir.
    flours: {flour_id: grams}, may be empty. feed_u: the per-feed uniform draw in [0, 1], used only when flour > 0.
    Refused when moldy. Feed strength q scales the resets that only food can earn (§22.3)."""
    if s.moldy:
        return s
    q = feed_strength(s, kept_g, sum(flours.values()))
    s = copy_state(s)
    flour_g = sum(flours.values())
    kept_g = _kept(s, kept_g)
    total = kept_g + flour_g + water_g
    p = kept_g / total
    if s.peak_rise >= 1.5 and s.vigor >= P['recover_vigor']:
        w = q * min(P['mat_w_cap'], math.log(total / kept_g) / math.log(3.0))
        s.maturity = min(1.0, s.maturity + P['mat_step'] * w * (1.0 - s.maturity))
    kept_flour = kept_g * 100.0 / (100.0 + s.culture_hydration)
    kept_water = kept_g - kept_flour
    if stir_in:
        kept_water += 5.0 * s.hooch * kept_flour / 100.0
    new_flour = kept_flour + flour_g
    s.food = (kept_flour * s.food + flour_g) / new_flour
    mix = {k: w * kept_flour for k, w in s.flour_mix.items()}
    for k, g in flours.items():
        mix[k] = mix.get(k, 0.0) + g
    s.flour_mix = {k: v / new_flour for k, v in mix.items()}
    s.yeast = max(P['pop_floor'], s.yeast * p)
    s.lab = max(P['pop_floor'], s.lab * p)
    s.acid = s.acid * p
    s.culture_hydration = min(P['culture_hyd_max'], (kept_water + water_g) / new_flour * 100.0)
    s.mass_g = total
    # Every action stirs: the dome, the hooch and the dry skin are mixed back in (§22.2).
    s.rise, s.peak_rise, s.peak_rate = 1.0, 1.0, 0.0
    s.hooch = s.dryness = 0.0
    # Only fresh flour earns these, in proportion to q. At q = 1 each is exactly the v1.2 reset.
    s.starved_h = s.starved_h * (1.0 - q)
    s.mold_risk *= P['mold_feed_keep'] + (1.0 - P['mold_feed_keep']) * (1.0 - q)
    s.food_at_feed = (1.0 - q) * s.food_at_feed + q * s.food
    s.vigor_at_feed = (1.0 - q) * s.vigor_at_feed + q * s.vigor
    if flour_g > 0.0:   # a feed starts the clock and draws feed_u; water, a pour-out or a stir does neither
        s.since_feed_s = 0.0
        s.feed_u = feed_u
        s.feed_jitter = 0.95 + 0.10 * feed_u
    return s


def feed_ratio(s, ratio=(1, 1, 1), flour='white_bread', hydration=100.0, kept=50.0, feed_u=0.5, stir_in=False):
    a, b, _ = ratio
    flour_g = kept * b / a
    return feed(s, kept, {flour: flour_g}, flour_g * hydration / 100.0, feed_u, stir_in)


# ------------------------------------------------------------------ rates (spec §5, §7, §10, §11, §22)
def hyd_extremes(h_eff):
    """Spec §22.4 and §22.5. (dry_f, liq_f, thin_f); each is exactly 1.0 for h_eff from 40 to 200."""
    dry_f = clamp((h_eff - P['dry_zero']) / (P['dry_full'] - P['dry_zero']))
    if h_eff <= P['wet_from']:
        return dry_f, 1.0, 1.0
    liq_f = max(P['wet_ret_min'],
                1.0 - (1.0 - P['wet_ret_min']) * (h_eff - P['wet_from']) / (P['wet_to'] - P['wet_from']))
    return dry_f, liq_f, (100.0 + h_eff) / P['thin_ref']


def dry_ferm(dry_f):
    """Spec §22.4: fermentation's share at the dry end. dry_f from 0.6 up; 0 in a crumb (dry_f under 0.5), so a crumb
    never rises, eats or sours; a ramp between (h_eff 30 to 32). Exactly dry_f above dry_f 0.6."""
    return dry_f * clamp((dry_f - P['dry_dormant']) / P['dry_ramp'])


def rates(s, env):
    T = s.temp_c
    sp, ac, ab, rt = flour_props(s.flour_mix)
    h_eff = clamp(s.culture_hydration / ab, P['h_eff_min'], P['h_eff_max'])
    dry_f, liq_f, thin_f = hyd_extremes(h_eff)
    dry_k = dry_ferm(dry_f)
    hyd_speed = clamp((h_eff / 100.0) ** 0.6, 0.6, 1.2)
    hyd_ret = clamp((100.0 / h_eff) ** 0.5, 0.6, 1.35)
    hyd_acid = clamp((100.0 / h_eff) ** 0.3, 0.85, 1.2)
    hyd_hooch = clamp((h_eff - 55.0) / 45.0, 0.0, 1.6)
    mat_f = 0.7 + 0.3 * min(1.0, s.maturity / 0.5)
    f, d = ferm(T), dec(T)
    phy = ctmi(T, P['y_tmin'], P['y_topt'], P['y_tmax'])
    phl = ctmi(T, P['l_tmin'], P['l_topt'], P['l_tmax'])
    sf = s.food / (P['ks_food'] + s.food)
    hunger = max(0.0, 1.0 - sf * (1.0 + P['ks_food']))
    starving = s.food < P['hungry_food']
    k = s.vigor * sp * hyd_speed * s.feed_jitter * mat_f * dry_k
    al = s.acid / P['l_acid_stop']
    ay = s.acid / P['y_acid_stop']
    inh_l = max(0.0, 1.0 - al * al * al * al)
    inh_y = max(0.0, 1.0 - ay * ay * ay)
    g_y = P['mu_y'] * phy * k * sf * inh_y * (1.0 - s.yeast / P['cap'])
    g_l = P['mu_l'] * phl * k * sf * inh_l * (1.0 - s.lab / P['cap'])
    act = (s.yeast + 0.6 * s.lab) * f * sf * min(1.0, 0.5 + 0.5 * s.vigor) * dry_k * thin_f
    gas = (s.yeast + P['lab_gas'] * s.lab) * f * sf * s.vigor * mat_f * dry_k
    r = dict(gas=gas, starving=starving)
    r['yeast'] = g_y * s.yeast - P['death_y'] * d * s.yeast * hunger
    r['lab'] = g_l * s.lab - P['death_l'] * d * s.lab * hunger
    r['food'] = -P['eat'] * act * sp
    r['rise'] = P['gas_gain'] * gas * rt * hyd_ret * liq_f * dry_k - P['leak'] * (s.rise - 1.0) * (1.0 + P['leak_acid'] * s.acid)
    r['acid'] = (P['acid_rate'] * s.lab * f * sf + P['acid_starve'] * s.lab * f * hunger) * ac * hyd_acid * (1.0 - s.acid) * dry_k
    # §22.4: too dry to reach its food, the culture starves with food left, in proportion to (1 - dry_f)
    r['starved_h'] = d if starving else (d * (1.0 - dry_f) if dry_f < 1.0 else 0.0)
    r['hooch'] = P['hooch_rate'] * f * hyd_hooch * hunger if s.starved_h > P['hooch_delay_h'] else 0.0
    if starving and s.starved_h > P['vigor_grace_h']:
        r['vigor'] = -P['vigor_loss'] * d
    elif not starving:
        r['vigor'] = P['vigor_gain'] * (1.0 - s.vigor) * sf * min(1.0, phy + phl) * dry_k
        if dry_f < 1.0 and s.starved_h > P['vigor_grace_h']:
            r['vigor'] -= P['vigor_loss'] * d * (1.0 - dry_f)
    else:
        r['vigor'] = 0.0
    r['dryness'] = (P['dry_rate'] * COVER_DRY[env.cover] * CONTAINER_DRY[env.container]
                    * (1.0 - env.rh / 100.0) * (1.0 - s.dryness) * min(1.5, d))
    if starving and s.starved_h > P['mold_onset_h']:
        mult = min(P['mold_mult_cap'], mold_t(T) * (1.0 + 0.4 * s.dryness))
        r['mold_risk'] = P['mold_rate'] * mult * (1.0 - P['mold_slow'] * s.mold_risk)
    elif not starving:
        if dry_f < 1.0:
            grow = 0.0
            if s.starved_h > P['mold_onset_h']:
                mult = min(P['mold_mult_cap'], mold_t(T) * (1.0 + 0.4 * s.dryness))
                grow = P['mold_rate'] * mult * (1.0 - P['mold_slow'] * s.mold_risk) * (1.0 - dry_f)
            r['mold_risk'] = grow - P['mold_decay'] * sf * dry_k
        else:
            r['mold_risk'] = -P['mold_decay'] * sf
    else:
        r['mold_risk'] = 0.0
    return r


RANGES = dict(food=(0, 1), yeast=(0.001, 1.5), lab=(0.001, 1.5), acid=(0, 1), rise=(1, 3), hooch=(0, 1),
              dryness=(0, 1), vigor=(0.15, 1), starved_h=(0, 336), mold_risk=(0, 1))


# ------------------------------------------------------------------ step (spec §7 per-step procedure)
def step(s, env):
    dt_s = P['dt_s']
    dt_h = dt_s / 3600.0
    t_env = clamp(env.temp_c, P['t_env_min'], P['t_env_max'])          # 1
    if s.moldy:
        return copy_state(s, since_feed_s=s.since_feed_s + dt_s)
    r = rates(s, env)                                                   # 2
    n = copy_state(s)
    for name, (lo, hi) in RANGES.items():                               # 3, 4
        setattr(n, name, clamp(getattr(s, name) + r[name] * dt_h, lo, hi))
    if n.mold_risk >= 1.0:                                              # 5
        n.moldy = True
    n.peak_rise = max(s.peak_rise, n.rise)                              # 6
    n.peak_rate = max(s.peak_rate, r['rise'])
    n.temp_c = s.temp_c + (t_env - s.temp_c) * (1.0 - math.exp(-dt_h / P['tau_h']))  # 7
    n.since_feed_s = s.since_feed_s + dt_s                              # 8
    return n


def advance(s, hours, env, on_step=None):
    for i in range(int(round(hours * 3600.0 / P['dt_s']))):
        if on_step:
            on_step(i * P['dt_s'] / 3600.0, s)
        s = step(s, env)
    return s


# ------------------------------------------------------------------ derivation (spec §12)
def rise_phase(s, rr):
    if s.food < P['hungry_food'] and (s.rise <= 1.0 + 0.5 * (s.peak_rise - 1.0) or s.peak_rise < 1.15):
        return 'hungry'
    if s.since_feed_s < 3600.0 and s.rise < 1.05:
        return 'freshly_fed'
    if s.rise >= 0.94 * s.peak_rise and s.rise > 1.15 and s.peak_rate > 0.0 and rr < 0.2 * s.peak_rate:
        return 'at_peak'
    if rr < 0.0 and s.rise < 0.94 * s.peak_rise:
        return 'collapsing'
    if s.rise < 1.15:
        return 'developing'
    if rr < 0.75 * s.peak_rate or s.food < 0.25 * s.food_at_feed:
        return 'near_peak'
    return 'active'


def derive(s, env):
    """Returns (state, rise_phase, dormant_cause)."""
    if s.moldy:
        return 'moldy', None, None
    phase = rise_phase(s, rates(s, env)['rise'])
    cold = ferm(s.temp_c) < P['dormant_cold_ferm']
    dry = dry_factor(s) < P['dry_dormant']   # §22.4, v1.3
    if s.mold_risk >= P['mold_warn']:
        return 'unhealthy', phase, None
    if cold or dry or s.starved_h >= P['dormant_starved_h']:
        return 'dormant', phase, ('cold' if cold else ('dry' if dry else 'starved'))
    if phase == 'hungry':
        return 'hungry', phase, None
    if s.vigor < P['recover_vigor'] or s.vigor_at_feed < P['recover_at_feed']:
        return 'recovering', phase, None
    return phase, phase, None


def h_eff_of(s):
    """Effective hydration as the rates read it: the jar's hydration over the mix's absorb, clamped (§22.4)."""
    return clamp(s.culture_hydration / flour_props(s.flour_mix)[2], P['h_eff_min'], P['h_eff_max'])


def dry_factor(s):
    return hyd_extremes(h_eff_of(s))[0]


def crumb_amount(s):
    """Spec §22.9: how much of a crumb the jar shows, 1 - dry_f (0 from an effective 40% up, 1 at 20% and below)."""
    return 1.0 - dry_factor(s)


def is_crumb(s):
    """Spec §14, §22.9 (D-116, D-117): consistency `dry_crumb` and surface `crumbly`, in every state.
    The same test as dormant (dry), but read whatever the state and cause. A moldy starter shows `fuzzy_spots` first."""
    return dry_factor(s) < P['dry_dormant']


def mold_stage(s):
    r = s.mold_risk
    return 'mold' if s.moldy else ('warning' if r >= 0.5 else ('watch' if r >= 0.3 else 'none'))


# ------------------------------------------------------------------ smell (spec §13)
def tri(x, a, b, c):
    return clamp((x - a) / (b - a)) if x <= b else clamp((c - x) / (c - b))


def smell_intensities(s, env):
    if s.moldy:
        return {'musty': 1.0}
    gas_n = clamp(rates(s, env)['gas'])
    dry_k = dry_ferm(dry_factor(s))
    p = clamp(1.0 - s.food / s.food_at_feed) if s.food_at_feed > 0 else 1.0
    raw = {
        'wet_flour': clamp(1.0 - p / 0.3),
        'mildly_fruity': 0.9 * gas_n * tri(p, 0.05, 0.3, 0.7),
        'fresh_yeasty': gas_n * clamp(s.yeast / 0.5),
        'yogurt': tri(s.acid, 0.25, 0.45, 0.70) * clamp(0.3 + gas_n),
        'pleasantly_tangy': tri(s.acid, 0.40, 0.58, 0.80),   # v1.1: was 0.72, which left a faint trough at peak
        'strongly_acidic': clamp((s.acid - 0.66) / 0.15),
        'alcohol': (0.8 * clamp(s.starved_h / 10.0) + 0.2 * s.hooch) * dry_k,   # v1.3 §22.9: a crumb that can't
        'acetone': clamp((s.starved_h - 14.0) / 24.0) * dry_k,                   # ferment makes neither
        'cheesy': clamp((0.33 - s.maturity) / 0.13) * (0.5 + 0.5 * gas_n),
    }
    damp = clamp(0.35 + 0.65 * ferm(s.temp_c))
    out = {k: v * damp for k, v in raw.items()}
    out['musty'] = 0.0 if s.mold_risk < 0.3 else max(0.2, clamp((s.mold_risk - 0.2) / 0.5))
    return out


def smells(s, env):
    """Displayed list: top 3 with intensity >= 0.15, musty first, ties by vision.md order."""
    d = {k: v for k, v in smell_intensities(s, env).items() if v >= 0.15}
    order = sorted(d, key=lambda k: (k != 'musty', -d[k], DESCRIPTORS.index(k)))
    return [(k, round(d[k], 2)) for k in order[:3]]


SMELL_FAINT_MAX = 0.30   # spec §13.1: below this for every non-musty descriptor, the nose can't tell


def smell_check(s, env):
    """Spec §13.1. Returns (check, faint_cause). check: 'musty', 'faint' or ''. When check is not '',
    the smell card offers the `surface` inspection. faint_cause: 'cold' or 'mild' when check is 'faint', else ''.
    musty wins over faint, so a starter at the watch stage or worse never gets the "hard to say" line."""
    if s.moldy:
        return '', ''
    v = smell_intensities(s, env)
    if v['musty'] > 0.0:
        return 'musty', ''
    if max(x for k, x in v.items() if k != 'musty') < SMELL_FAINT_MAX:
        return 'faint', ('cold' if ferm(s.temp_c) < P['dormant_cold_ferm'] else 'mild')
    return '', ''


# ------------------------------------------------------------------ Phase 6 readouts and hand-feed bounds (spec §21)
TEMP_TREND_C = 2.0     # spec §21.2: "warming up" / "cooling down" while the starter is more than this from the place
HOOCH_MASS_FRAC = 0.3  # spec §21.3: hooch 1 = a third of the column (1 cm of 3 cm at 150 g), hooch a bit lighter than paste
HAND = dict(kept_min=5.0, kept_max=100.0, flour_min=10.0, flour_per_kept_min=0.5,
            hyd_min=50.0, hyd_max=150.0, total_max=200.0, note_ratio_min=1.0, note_ratio_max=10.0)


def temp_trend(s, env):
    """Spec §21.2. +1 warming up, -1 cooling down, 0 settled. Pure; reads temp_c and the place's temperature."""
    t_env = clamp(env.temp_c, P['t_env_min'], P['t_env_max'])
    if t_env - s.temp_c > TEMP_TREND_C:
        return 1
    if s.temp_c - t_env > TEMP_TREND_C:
        return -1
    return 0


def hooch_g(s):
    """Spec §21.3, §23.2. Grams of hooch in the jar. It is part of jar_g; pouring it off lowers the scale by this much."""
    return HOOCH_MASS_FRAC * s.hooch * jar_g(s)


def cap_hand_feed(jar_g, kept, flour, water):
    """Spec §21.4. Caps measured grams to the hard bounds, in the hand feed's order (keep, flour, water).
    jar_g: grams in the jar when the keep is measured (mass_g, minus hooch_g after a pour-off).
    Returns (kept, flour, water). Every result is a valid FeedAction: the sim only ever sees grams inside the bounds."""
    h = HAND
    k = clamp(kept, min(h['kept_min'], jar_g), min(h['kept_max'], jar_g))   # under 5 g in the jar: keep it all
    f_lo = max(h['flour_min'], h['flour_per_kept_min'] * k)
    f_hi = (h['total_max'] - k) / 2.0   # leaves room for 100% water, so too much flour never forces a stiff starter
    f = clamp(flour, f_lo, f_hi)
    w_lo = f * h['hyd_min'] / 100.0
    w_hi = min(f * h['hyd_max'] / 100.0, h['total_max'] - k - f)
    w = clamp(water, w_lo, w_hi)
    return k, f, w


def hand_feed_notes(kept, flour, water):
    """Spec §21.4 soft range: gentle notes, never caps. Returns a list of note ids."""
    r = flour / kept
    notes = []
    if r < HAND['note_ratio_min']:
        notes.append('thin_feed')      # under 1:1: peaks sooner and lower, hungry sooner
    if r > HAND['note_ratio_max']:
        notes.append('big_feed')       # over 1:10: a long wait to peak
    return notes


# ------------------------------------------------------------------ Phase 6D free feeding (spec §22)
FREE = dict(capacity_g=BRIM_G, scrape_g=5.0, usual_ratio_min=1.0, usual_ratio_max=10.0,   # v1.4: 200 g -> BRIM_G
            usual_hyd_min=60.0, usual_hyd_max=125.0,
            usual_eps=1e-9)   # §22.7 QA-P6-51: absolute, in the ratio's and the % hydration's own units; float noise only
DRY_H_EFF = P['dry_zero'] + P['dry_dormant'] * (P['dry_full'] - P['dry_zero'])   # 30: dormant (dry) below this
RISE_MAX = RANGES['rise'][1]   # 3.0, the clamp in step()
LINER_TOP_MM = 125.0           # art-direction jar: liner top above the floor; the level is 0.2 mm per gram
LITTLE_ROOM_G = BRIM_G / RISE_MAX   # §23.3: 258.83 g; at or under this, even RISE_MAX fits under the brim


def free_feed_bounds(in_jar_g):
    """Spec §22.1, §23.3: the only hard limits. A 5 g scrape always stays (all of it when the jar holds less), and
    the jar holds BRIM_G in all (v1.4; it was 200 g in 6D). in_jar_g is jar_g(s), less hooch_g(s) after a pour-off.
    Everything else is the player's choice."""
    return dict(kept_min=min(FREE['scrape_g'], in_jar_g), kept_max=in_jar_g, capacity_g=FREE['capacity_g'])


def little_room(total_g):
    """Spec §23.3: the quiet "little room to rise" note, never a stop. total_g is the stirred grams after the action
    (= jar_g then, since the action resets peak_rise to 1)."""
    return total_g > LITTLE_ROOM_G


def jar_hydration(s, kept_g, flours, water_g, stir_in=False):
    """Spec §22.7: the hydration the live line shows, all water over all flour with the kept starter counted.
    It is the culture_hydration feed() stores, taken from feed() itself so the two never differ."""
    return feed(s, kept_g, flours, water_g, 0.5, stir_in).culture_hydration


def usual_notes(s, kept_g, flours, water_g, stir_in=False):
    """Spec §22.7: quiet notes, never limits. Ids in display order: small_feed or big_feed (flour over kept,
    usual 1 to 10, inclusive), then dry, stiff or runny (dry by the sim's own dormant test, otherwise the jar's
    hydration, usual 60 to 125%, inclusive). Nothing is said until flour or water has gone in. The edges carry an
    absolute usual_eps (1e-9, QA-P6-51) so float noise from a pour-out (kept 9.999999999999998 g) can't push an
    edge feed outside; the dry test is the state's own and stays exact. FeedLimits.notes() repeats these operations."""
    flour_g = sum(flours.values())
    eps = FREE['usual_eps']
    notes = []
    if flour_g > 0.0:
        r = flour_g / _kept(s, kept_g)
        if r < FREE['usual_ratio_min'] - eps:
            notes.append('small_feed')
        elif r > FREE['usual_ratio_max'] + eps:
            notes.append('big_feed')
    if flour_g > 0.0 or water_g > 0.0:
        n = feed(s, kept_g, flours, water_g, 0.5, stir_in)
        if dry_factor(n) < P['dry_dormant']:
            notes.append('dry')
        elif n.culture_hydration < FREE['usual_hyd_min'] - eps:
            notes.append('stiff')
        elif n.culture_hydration > FREE['usual_hyd_max'] + eps:
            notes.append('runny')
    return notes


# ------------------------------------------------------------------ fixtures and scenario helpers (spec §18)
COUNTER = location('counter')


# ------------------------------------------------------------------ the reference forecast and its early exit (spec §23.10)
REF_TEMP_C = 22.0            # §14.1 warm_and_quick: the same feed at the counter, 22 C
REF_HORIZON_STEPS = 48 * 60  # Forecast.HORIZON_STEPS
AT_PEAK_RISE_MIN = 1.15      # §12.1: at_peak needs rise > 1.15 (the literal in rise_phase)
EXIT_MARGIN = 1e-6           # §23.10: far above float rounding (Phi rose at most 2.2e-16 a step, measured)


def early_exit_bounds(s):
    """Spec §23.10: (C, K), constant between actions at 22 C. G <= C x D (gas gain against food use), and
    G <= K x sf for every state reachable before the next action (yeast, lab <= 1.5; vigor, mat_f <= 1)."""
    sp, ac, ab, rt = flour_props(s.flour_mix)
    h_eff = clamp(s.culture_hydration / ab, P['h_eff_min'], P['h_eff_max'])
    dry_f, liq_f, thin_f = hyd_extremes(h_eff)
    dry_k = dry_ferm(dry_f)
    hyd_ret = clamp((100.0 / h_eff) ** 0.5, 0.6, 1.35)
    c = P['gas_gain'] * rt * hyd_ret * liq_f * dry_k / (P['eat'] * sp * thin_f)
    k = (P['gas_gain'] * rt * hyd_ret * liq_f * dry_k * dry_k * ferm(REF_TEMP_C)
         * (RANGES['yeast'][1] + P['lab_gas'] * RANGES['lab'][1]))
    return c, k


def rise_bounds(s, c, k):
    """Spec §23.10: (Phi, M), two upper bounds on every later rise of a run at 22 C with no action."""
    phi = s.rise + c * s.food
    m = max(s.rise, 1.0 + k * (s.food / (P['ks_food'] + s.food)) / P['leak'])
    return phi, m


def reference_at_peak_s(after_feed, early_exit=True, on_step=None):
    """Forecast.reference_at_peak_s (spec §14.1, §23.10): seconds from the post-feed state to its first at_peak step at
    the counter at 22 C, or -1 within 48 h. Returns (value, steps run). With early_exit, -1 as soon as either bound of
    §23.10 is at or under the at_peak floor: the identical value, proven there and checked by V39."""
    if after_feed.moldy:
        return -1, 0
    s = copy_state(after_feed, temp_c=REF_TEMP_C)
    c, k = early_exit_bounds(s)
    floor = AT_PEAK_RISE_MIN - EXIT_MARGIN
    for i in range(REF_HORIZON_STEPS):
        if on_step:
            on_step(i, s, c, k)
        if early_exit:
            phi, m = rise_bounds(s, c, k)
            if phi <= floor or m <= floor:
                return -1, i
        if derive(s, COUNTER)[1] == 'at_peak':
            return int(round(i * P['dt_s'])), i
        s = step(s, COUNTER)
    return -1, REF_HORIZON_STEPS


def mature():
    """MATURE fixture: seed state, fed 50 g + 50 g white_bread + 50 g water, 12 h at counter, loose lid."""
    s = feed_ratio(State(temp_c=22.0))
    return advance(s, 12.0, COUNTER)


def at_temp(s, T):
    return copy_state(s, temp_c=T)


def env_at(T, rh=50.0, cover='loose_lid'):
    return Env(T, rh, cover)


def trace(s, hours, env, checkpoints=()):
    """Run and record: at_peak start, max-rise time and height, first time of each state, checkpoint rows."""
    rec = dict(at_peak=None, peak=(0.0, s.rise), first={}, rows={})
    cps = set(checkpoints)

    def on(h, x):
        st, ph, _ = derive(x, env)
        if ph == 'at_peak' and rec['at_peak'] is None:
            rec['at_peak'] = h
        if x.rise > rec['peak'][1]:
            rec['peak'] = (h, x.rise)
        rec['first'].setdefault(st, h)
        if round(h, 4) in cps:
            rec['rows'][round(h, 4)] = (st, x.rise, [k for k, _ in smells(x, env)], x.hooch >= 0.1, mold_stage(x))
    s = advance(s, hours, env, on)
    on(hours, s)
    rec['end'] = s
    return rec


U3 = (0.0, 0.5, 1.0)   # feed_u extremes and middle: jitter 0.95, 1.00, 1.05


def rng(lo_hi):
    lo, hi = min(lo_hi), max(lo_hi)
    return f"{lo:.2f}" if abs(hi - lo) < 0.005 else f"{lo:.2f} to {hi:.2f}"


def ratio_vector(name, start, ratio, T, kept, hours=48, cps=(2, 4, 8, 12, 24, 48), flour='white_bread', hyd=100.0,
                 keep_temp=False):
    """keep_temp: leave temp_c as is (a starter coming out of the fridge warms up with the 1.5 h lag)."""
    env = env_at(T)
    begin = start if keep_temp else at_temp(start, T)
    recs = [trace(feed_ratio(begin, ratio, flour, hyd, kept, u), hours, env, cps) for u in U3]
    ap = [r['at_peak'] for r in recs if r['at_peak'] is not None]
    print(f"{name}: at_peak {rng(ap)} h; peak {rng([r['peak'][0] for r in recs])} h "
          f"at {rng([r['peak'][1] for r in recs])}x")
    for c in cps:
        rows = [r['rows'][c] for r in recs]
        sts = sorted({row[0] for row in rows})
        mid = rows[1]
        print(f"    {c:>3} h: {'/'.join(sts):<22} rise {rng([row[1] for row in rows]):<13} smell {mid[2]} "
              f"hooch {'yes' if mid[3] else 'no'}, mold {mid[4]}")
    return recs


def converted(start, flour='white_bread', hyd=100.0):
    s = start
    for _ in range(3):
        s = feed_ratio(s, (1, 1, 1), flour, hyd)
        s = advance(s, 12.0, COUNTER)
    return s


def state_times(s, hours, env):
    first = {}
    marks = {}

    def on(h, x):
        st, _, _ = derive(x, env)
        first.setdefault(st, h)
        for name, ok in (('hooch>=0.1', x.hooch >= 0.1), ('watch', x.mold_risk >= 0.3)):
            if ok:
                marks.setdefault(name, h)
    end = advance(s, hours, env, on)
    return first, marks, end


def cycles(s, n, env, every_h=12.0, ratio=(1, 1, 1), kept=50.0):
    out = []
    for _ in range(n):
        s = feed_ratio(s, ratio, kept=kept)
        rec = trace(s, every_h, env)
        recovering = 'recovering' in rec['first']
        out.append(f"{rec['peak'][1]:.2f}x@{rec['peak'][0]:.1f}h{' R' if recovering else ''}")
        s = rec['end']
    return out


# ------------------------------------------------------------------ reports
TOL_T, TOL_R = 0.3, 0.05   # spec §18 drift allowances: hours, rise


class Checker:
    def __init__(self):
        self.n = 0
        self.fails = []

    def within(self, name, vals, lo, hi, tol=0.0):
        for v in (vals if isinstance(vals, (list, tuple)) else [vals]):
            self.n += 1
            if v is None or not (lo - tol <= v <= hi + tol):
                self.fails.append(f"{name}: {v} outside [{lo}, {hi}] with tolerance {tol}")

    def about(self, name, vals, x, tol):
        self.within(name, vals, 0.95 * x, 1.05 * x, tol)

    def true(self, name, cond, detail=''):
        self.n += 1
        if not cond:
            self.fails.append(f"{name}: failed. {detail}")


def _aps(recs): return [r['at_peak'] for r in recs]
def _peaks(recs): return [r['peak'][0] for r in recs]
def _heights(recs): return [r['peak'][1] for r in recs]
def _col(recs, h, i): return [r['rows'][h][i] for r in recs]


def _check_peak(c, name, recs, ap, pk, ht=None, ht_about=None):
    if ap:
        c.within(f"{name} at_peak", _aps(recs), ap[0], ap[1], TOL_T)
    c.within(f"{name} peak time", _peaks(recs), pk[0], pk[1], TOL_T)
    if ht:
        c.within(f"{name} peak height", _heights(recs), ht[0], ht[1], TOL_R)
    if ht_about:
        c.about(f"{name} peak height", _heights(recs), ht_about, TOL_R)


def _in_range(s):
    return all(lo - 1e-12 <= getattr(s, k) <= hi + 1e-12 for k, (lo, hi) in RANGES.items())


def vectors():
    """Prints V1 to V39 and asserts them against spec §18, §23.5 and §23.10. Returns the number of failed checks."""
    c = Checker()
    base = mature()
    print("== Test vectors (spec §18). Ranges cover feed_u 0, 0.5, 1 (jitter 0.95 to 1.05). Peak = max-rise time.")
    v1 = ratio_vector('V1 1:1:1 24 C', base, (1, 1, 1), 24, 50)
    _check_peak(c, 'V1', v1, (5.3, 5.5), (5.4, 5.6), (2.20, 2.22))
    c.true('V1 2 h active', set(_col(v1, 2, 0)) == {'active'})
    c.within('V1 2 h rise', _col(v1, 2, 1), 1.37, 1.38, TOL_R)
    c.true('V1 4 h state', set(_col(v1, 4, 0)) <= {'active', 'near_peak'})
    c.within('V1 4 h rise', _col(v1, 4, 1), 1.87, 1.92, TOL_R)
    c.true('V1 8 h collapsing', set(_col(v1, 8, 0)) == {'collapsing'})
    c.about('V1 8 h rise', _col(v1, 8, 1), 1.94, TOL_R)
    c.true('V1 12 h state', set(_col(v1, 12, 0)) <= {'collapsing', 'hungry'})
    c.about('V1 12 h rise', _col(v1, 12, 1), 1.60, TOL_R)
    c.true('V1 24 h hungry', set(_col(v1, 24, 0)) == {'hungry'})
    c.within('V1 24 h rise', _col(v1, 24, 1), 1.16, 1.16, TOL_R)
    c.true('V1 24 h hooch', all(_col(v1, 24, 3)))
    for sm in _col(v1, 24, 2):
        c.true('V1 24 h smells', set(sm) == {'alcohol', 'pleasantly_tangy', 'acetone'} and sm[0] == 'alcohol', str(sm))
    c.true('V1 48 h hungry', set(_col(v1, 48, 0)) == {'hungry'})
    c.within('V1 48 h rise', _col(v1, 48, 1), 1.01, 1.01, TOL_R)
    for sm in _col(v1, 48, 2):
        c.true('V1 48 h smells', set(sm) == {'acetone', 'alcohol', 'strongly_acidic'}, str(sm))
    for h in (2, 4, 8, 12, 24, 48):
        c.true(f'V1 {h} h mold none', set(_col(v1, h, 4)) == {'none'})
    v2 = {}
    for T, ap, pk, ht in ((20, (7.0, 7.2), (7.1, 7.4), 2.12), (22, (6.0, 6.2), (6.1, 6.3), 2.17), (28, (4.5, 4.7), (4.6, 4.8), 2.23)):
        v2[T] = ratio_vector(f'V2 1:1:1 {T} C', base, (1, 1, 1), T, 50, cps=(48,))
        _check_peak(c, f'V2 {T} C', v2[T], ap, pk, ht_about=ht)
    for i in range(3):
        c.true('V2 order 28 < 24 < 20', _peaks(v2[28])[i] < _peaks(v1)[i] < _peaks(v2[20])[i])
    c.true('V2 28 C 48 h dormant', set(_col(v2[28], 48, 0)) == {'dormant'})
    v3a = ratio_vector('V3 1:5:5 24 C', base, (1, 5, 5), 24, 10, cps=())
    v3b = ratio_vector('V3 1:10:10 24 C', base, (1, 10, 10), 24, 10, cps=())
    _check_peak(c, 'V3 1:5:5', v3a, (9.5, 10.0), (9.6, 10.1), (2.52, 2.55))
    _check_peak(c, 'V3 1:10:10', v3b, (11.3, 12.0), (11.4, 12.1), (2.57, 2.60))
    c.within('V3 1:5:5 later than V1', [a - b for a, b in zip(_peaks(v3a), _peaks(v1))], 3.9, 4.6, TOL_T)
    c.within('V3 1:10:10 later than V1', [a - b for a, b in zip(_peaks(v3b), _peaks(v1))], 5.8, 6.6, TOL_T)
    v4 = ratio_vector('V4 1:50:50 24 C', base, (1, 50, 50), 24, 2, cps=(24,))
    _check_peak(c, 'V4', v4, None, (15.6, 16.7), (2.60, 2.64))
    v5 = {}
    acid24 = {}
    for fl, pk, ht in (('white_bread', None, None), ('rye', (5.1, 5.3), 1.66), ('whole_wheat', (5.5, 5.7), 1.91), ('spelt', (5.5, 5.8), 1.91)):
        conv = converted(base, fl)
        v5[fl] = ratio_vector(f'V5 {fl} 1:1:1 22 C', conv, (1, 1, 1), 22, 50, cps=(24,), flour=fl)
        acid24[fl] = advance(feed_ratio(at_temp(conv, 22), flour=fl), 24.0, COUNTER).acid
        print(f"    acid at 24 h: {acid24[fl]:.3f}")
        if pk:
            _check_peak(c, f'V5 {fl}', v5[fl], None, pk, ht_about=ht)
    c.true('V5 acid rye > whole_wheat > white', acid24['rye'] > acid24['whole_wheat'] > acid24['white_bread'], str(acid24))
    sp = {fl: _peaks(v5[fl])[1] for fl in v5}
    c.true('V5 speed rye > whole_wheat >= spelt > white',
           sp['rye'] < sp['whole_wheat'] <= sp['spelt'] < sp['white_bread'], str(sp))
    for hyd, pk in ((60.0, (6.75, 7.0)), (100.0, (6.2, 6.4)), (125.0, (6.0, 6.2))):
        rec = ratio_vector(f'V6 white {hyd:.0f}% 22 C', converted(base, hyd=hyd), (1, 1, 1), 22, 50, cps=(48,), hyd=hyd)
        _check_peak(c, f'V6 {hyd:.0f}%', rec, None, pk, (2.33, 2.35) if hyd == 60.0 else None)
        if hyd == 60.0:
            c.true('V6 60% no visible hooch in 48 h', all(r['end'].hooch < 0.1 for r in rec))
    for days in (3, 14):
        s = feed_ratio(base); s = advance(s, 1.0, COUNTER); s = advance(s, days * 24.0, location('fridge'))
        st = derive(s, location('fridge'))
        print(f"V7 fridge {days} d: before feed {st[0]}/{st[2]} hooch {s.hooch:.2f} mold {s.mold_risk:.2f} vigor {s.vigor:.2f}")
        recs = ratio_vector(f'V7 fridge {days} d then 1:1:1 22 C', s, (1, 1, 1), 22, 50, hours=24,
                            cps=(2, 4, 8, 12), keep_temp=True)
        nxt = trace(feed_ratio(recs[1]['end']), 24.0, COUNTER)
        print(f"    next feed: {nxt['peak'][1]:.2f}x@{nxt['peak'][0]:.1f}h, recovering: {'recovering' in nxt['first']}")
        c.true(f'V7 {days} d dormant in fridge', st[0] == 'dormant')
        c.true(f'V7 {days} d next feed not recovering', 'recovering' not in nxt['first'])
        if days == 3:
            c.true('V7 3 d not recovering', all('recovering' not in r['first'] for r in recs))
            _check_peak(c, 'V7 3 d', recs, None, (10.2, 10.6))
        else:
            c.true('V7 14 d hooch >= 0.3', s.hooch >= 0.3, f"{s.hooch}")
            c.true('V7 14 d mold < 0.3', s.mold_risk < 0.3)
            c.within('V7 14 d vigor', s.vigor, 0.6, 0.7)
            for h in (2, 4, 8, 12):
                c.true(f'V7 14 d {h} h recovering', set(_col(recs, h, 0)) == {'recovering'})
            _check_peak(c, 'V7 14 d', recs, None, (13.5, 14.1), ht_about=1.9)
    s = feed_ratio(base); s = advance(s, 24.0, COUNTER)
    print(f"V8 24 h unfed: {derive(s, COUNTER)[0]}, hooch {s.hooch:.2f}, vigor {s.vigor:.2f}")
    c.true('V8 hungry before feed', derive(s, COUNTER)[0] == 'hungry')
    c.true('V8 hooch before feed', s.hooch >= 0.1)
    c.within('V8 vigor before feed', s.vigor, 0.92, 0.96)
    v8 = ratio_vector('V8 then 1:1:1 22 C', s, (1, 1, 1), 22, 50, hours=24, cps=(12,))
    _check_peak(c, 'V8', v8, None, (6.7, 6.9))
    for a, b in zip(_heights(v8), _heights(v2[22])):
        c.true('V8 peak >= 0.85 x V2 22 C', a >= 0.85 * b, f"{a:.3f} vs {b:.3f}")
    c.true('V8 not recovering', all('recovering' not in r['first'] for r in v8))
    first, marks, _ = state_times(feed_ratio(base), 14 * 24.0, COUNTER)
    print("V9 unfed 14 d at counter (h): " + ", ".join(f"{k} {v:.1f}" for k, v in first.items())
          + f"; watch {marks['watch']:.1f}; gap warning to mold {first['moldy'] - first['unhealthy']:.1f} h, "
            f"watch to mold {first['moldy'] - marks['watch']:.1f} h")
    for k, lo, hi in (('hungry', 12.4, 12.8), ('dormant', 74, 77), ('unhealthy', 104, 111), ('moldy', 207, 219)):
        c.within(f'V9 {k} onset', first.get(k), lo, hi, TOL_T)
    c.within('V9 watch onset', marks.get('watch'), 72, 80, TOL_T)
    c.true('V9 warning to mold >= 72 h', first['moldy'] - first['unhealthy'] >= 72)
    c.true('V9 watch to mold >= 96 h', first['moldy'] - marks['watch'] >= 96)
    s = advance(feed_ratio(base), 120.0, COUNTER)
    print(f"V9b at 120 h: {derive(s, COUNTER)[0]}, mold {s.mold_risk:.2f}")
    c.true('V9b unhealthy at 120 h', derive(s, COUNTER)[0] == 'unhealthy')
    c.true('V9b mold < 0.3 after the feed', feed_ratio(s).mold_risk < 0.3)
    rec = ratio_vector('V9b then 1:1:1 22 C', s, (1, 1, 1), 22, 50, hours=24, cps=(2, 12))
    for h in (2, 12):
        c.true(f'V9b {h} h recovering', set(_col(rec, h, 0)) == {'recovering'})
    _check_peak(c, 'V9b', rec, None, (12.8, 13.3), ht_about=1.76)
    nxt = cycles(rec[1]['end'], 2, COUNTER)
    print(f"    mold_risk right after the feed: {feed_ratio(s).mold_risk:.2f}; next feeds: " + ' | '.join(nxt))
    normal = trace(feed_ratio(base), 12.0, COUNTER)['peak'][1]
    c.true('V9b normal (>= 0.95x) by feed 3', float(nxt[1].split('x')[0]) >= 0.95 * normal, f"{nxt[1]} vs {normal:.2f}")
    s = base
    for _ in range(12):
        s = feed_ratio(s); s = advance(s, 1 / 6, COUNTER)
    rec = trace(s, 48.0, COUNTER)
    print(f"V10 12 feeds 10 min apart: yeast {s.yeast:.4f} lab {s.lab:.4f} state {derive(s, COUNTER)[0]}; "
          f"next peak {rec['peak'][0]:.1f} h at {rec['peak'][1]:.2f}x")
    c.true('V10 in range', _in_range(s))
    c.true('V10 populations near the floor', s.yeast <= 0.002 and s.lab <= 0.002)
    c.true('V10 state', derive(s, COUNTER)[0] in ('freshly_fed', 'developing'))
    c.about('V10 next peak time', rec['peak'][0], 25.0, TOL_T)
    c.about('V10 next peak height', rec['peak'][1], 2.6, TOL_R)
    r11a = trace(feed(base, 1.0, {'white_bread': 1.0}, 1.0), 30.0, COUNTER)
    r11b = trace(feed(base, 1.0, {'white_bread': 50.0}, 50.0), 30.0, COUNTER)
    print(f"V11 keep 1 g + 1 g + 1 g: peak {r11a['peak'][0]:.1f} h at {r11a['peak'][1]:.2f}x")
    print(f"V11 keep 1 g + 50 g + 50 g: peak {r11b['peak'][0]:.1f} h at {r11b['peak'][1]:.2f}x")
    c.within('V11 1:1:1 like V2 22 C', r11a['peak'][0], 6.1, 6.3, TOL_T)
    c.about('V11 1:50:50 peak time', r11b['peak'][0], 18.0, TOL_T)
    for T, pk in ((32, (4.5, 4.6)), (35, (5.0, 5.2))):
        rec = ratio_vector(f'V12 1:1:1 {T} C', base, (1, 1, 1), T, 50, cps=(48,))
        _check_peak(c, f'V12 {T} C', rec, None, pk)
        c.true(f'V12 {T} C 48 h dormant + watch + musty first',
               set(_col(rec, 48, 0)) == {'dormant'} and set(_col(rec, 48, 4)) == {'watch'}
               and all(sm[0] == 'musty' for sm in _col(rec, 48, 2)))
    s = advance(feed_ratio(base), 14 * 24.0, COUNTER)
    print(f"V13 counter, 30 d away capped at 14 d: {derive(s, COUNTER)[0]}")
    c.true('V13 counter moldy at the cap', derive(s, COUNTER)[0] == 'moldy')
    f = feed_ratio(base); f = advance(f, 1.0, COUNTER); f = advance(f, 14 * 24.0, location('fridge'))
    print(f"V13 fridge, capped at 14 d: {derive(f, location('fridge'))[0]}, vigor {f.vigor:.2f}, mold {f.mold_risk:.2f}")
    c.true('V13 fridge dormant', derive(f, location('fridge'))[0] == 'dormant')
    c.within('V13 fridge vigor', f.vigor, 0.6, 0.7)
    c.true('V13 fridge mold < 0.3', f.mold_risk < 0.3)
    moldy = s
    fed = feed_ratio(moldy)
    print(f"V14 moldy then feed: refused = {fed is moldy}, state {derive(fed, COUNTER)[0]}")
    c.true('V14 feed refused, state unchanged', fed is moldy and derive(fed, COUNTER)[0] == 'moldy')
    later = advance(moldy, 1.0, COUNTER)
    c.true('V14 only the clock moves', later.since_feed_s == moldy.since_feed_s + 3600.0
           and all(getattr(later, k) == getattr(moldy, k) for k in RANGES))
    print(f"V15 fridge 14 d, then counter unfed: mold at exit {f.mold_risk:.2f}")
    c.within('V15 mold at exit', f.mold_risk, 0.10, 0.18)
    first, _, _ = state_times(f, 10 * 24.0, COUNTER)
    print(f"    after exit (h): unhealthy {first['unhealthy']:.1f}, moldy {first['moldy']:.1f}, "
          f"gap {first['moldy'] - first['unhealthy']:.1f}")
    c.within('V15 unhealthy after exit', first.get('unhealthy'), 55, 65, TOL_T)
    c.within('V15 moldy after exit', first.get('moldy'), 160, 170, TOL_T)
    c.true('V15 gap >= 72 h', first['moldy'] - first['unhealthy'] >= 72)
    for T in (22, 24):
        env = env_at(T); s = at_temp(base, T); minv = 1.0; maxm = 0.0; seen = set()
        for _ in range(14):
            s = feed_ratio(s)

            def on(h, x):
                nonlocal minv, maxm
                minv = min(minv, x.vigor); maxm = max(maxm, x.mold_risk); seen.add(derive(x, env)[0])
            s = advance(s, 24.0, env, on)
        print(f"V16 once a day 1:1:1 {T} C, 14 d: min vigor {minv:.2f}, max mold {maxm:.2f}, states {sorted(seen)}")
        c.true(f'V16 {T} C vigor >= 0.8', minv >= 0.8, f"{minv:.3f}")
        c.true(f'V16 {T} C mold 0', maxm == 0.0)
        c.true(f'V16 {T} C never recovering, dormant or unhealthy', not (seen & {'recovering', 'dormant', 'unhealthy'}))
    a = advance(feed_ratio(base), 5 * 24.0, COUNTER)
    b = feed_ratio(base); t = 0; total = 5 * 24 * 3600; r = random.Random(7)
    while t < total:
        nt = min(total, t + r.randint(1, 120) * 60)
        b = advance(b, (nt - t) / 3600.0, COUNTER); t = nt
    diff = max(abs(getattr(a, k) - getattr(b, k)) for k in RANGES)
    print(f"V17 5 d in one run vs random splits on the 60 s grid: max abs diff {diff}")
    c.true('V17 exact', diff == 0.0)
    v18 = ratio_vector('V18 1:2:2 22 C', base, (1, 2, 2), 22, 10, cps=())
    _check_peak(c, 'V18', v18, (8.0, 8.4), (8.1, 8.5), (2.34, 2.36))
    v19 = ratio_vector('V19 1:5:5 22 C', base, (1, 5, 5), 22, 10, cps=())
    _check_peak(c, 'V19', v19, (10.75, 11.4), (10.85, 11.5), (2.47, 2.50))
    s = advance(feed_ratio(base), 36.0, COUNTER)
    pa, sa = feed_ratio(s, stir_in=False), feed_ratio(s, stir_in=True)
    ra, rb = trace(pa, 24.0, COUNTER), trace(sa, 24.0, COUNTER)
    print(f"V20 hooch {s.hooch:.2f}: pour_off hydration {pa.culture_hydration:.1f}% peak {ra['peak'][0]:.2f} h "
          f"{ra['peak'][1]:.3f}x; stir_in {sa.culture_hydration:.1f}% peak {rb['peak'][0]:.2f} h {rb['peak'][1]:.3f}x; "
          f"acid {pa.acid:.4f} vs {sa.acid:.4f}")
    c.true('V20 hooch 0 after both', pa.hooch == 0.0 and sa.hooch == 0.0)
    c.within('V20 stir-in hydration gain', sa.culture_hydration - pa.culture_hydration, 0.5, 1.1)
    c.true('V20 peaks close', abs(ra['peak'][0] - rb['peak'][0]) <= 0.05 and abs(ra['peak'][1] - rb['peak'][1]) <= 0.01)
    c.true('V20 acid identical', pa.acid == sa.acid)
    _v21(c, base)
    _phase6(c, base)
    _v26(c, base)
    _free(c, base)
    _v37(c, base)
    _v38(c, base)
    _v39(c, base)
    print(f"== Checks: {c.n} run, {len(c.fails)} failed")
    for msg in c.fails:
        print("FAIL " + msg)
    return len(c.fails)


def _checks_over(s, hours, env, every_min=1):
    """[(h, check, faint_cause, moldy)] sampled every `every_min` minutes, then the end state."""
    out = []
    for i in range(int(round(hours * 60))):
        if i % every_min == 0:
            ch, cause = smell_check(s, env)
            out.append((i / 60.0, ch, cause, s.moldy, s.mold_risk))
        s = step(s, env)
    return out, s


def _v21(c, base):
    """Spec §13.1, the smell check ("try inspecting the surface")."""
    for u in U3:
        rows, _ = _checks_over(feed_ratio(at_temp(base, 22.0), feed_u=u), 48.0, COUNTER)
        c.true(f'V21a 1:1:1 22 C u={u} no check in 48 h', all(r[1] == '' for r in rows),
               str([r[:3] for r in rows if r[1]][:3]))
    sill = location('window_sill')
    for u in U3:
        rows, _ = _checks_over(feed_ratio(at_temp(base, 18.0), feed_u=u), 12.0, sill)
        fa = [r[0] for r in rows if r[1] == 'faint']
        c.true(f'V21b window_sill 1:1:1 u={u} faint (mild) at 3.0 h',
               any(abs(r[0] - 3.0) < 1e-9 and r[1] == 'faint' and r[2] == 'mild' for r in rows))
        c.within(f'V21b window_sill u={u} faint span start', fa[0] if fa else None, 2.2, 2.8, TOL_T)
        c.within(f'V21b window_sill u={u} faint span end', fa[-1] if fa else None, 3.6, 4.1, TOL_T)
        c.true(f'V21b window_sill u={u} no check after 6 h', all(r[1] == '' for r in rows if r[0] >= 6.0))
    fr = location('fridge')
    rows, _ = _checks_over(feed_ratio(base), 48.0, fr, every_min=60)
    by_h = {round(r[0]): r for r in rows}
    c.true('V21c fed into the fridge: none at 1 h', by_h[1][1] == '', str(by_h[1]))
    c.true('V21c fed into the fridge: faint (cold) at 24 h and 47 h',
           by_h[24][1:3] == ('faint', 'cold') and by_h[47][1:3] == ('faint', 'cold'), f"{by_h[24]} {by_h[47]}")
    rows, end = _checks_over(feed_ratio(base), 14 * 24.0, COUNTER, every_min=10)
    first_musty = next((r[0] for r in rows if r[1] == 'musty'), None)
    watch = next((r[0] for r in rows if r[4] >= P['mold_watch']), None)
    c.true('V21d neglect: musty check starts exactly at the watch stage', first_musty == watch, f"{first_musty} vs {watch}")
    c.within('V21d neglect: musty check onset', first_musty, 72, 80, TOL_T)
    c.true('V21d neglect: never faint from feed to mold', all(r[1] != 'faint' for r in rows))
    c.true('V21d neglect: musty on every sample from watch until moldy',
           all(r[1] == 'musty' for r in rows if r[4] >= P['mold_watch'] and not r[3]))
    c.true('V21d moldy: no check (smell is locked, the card says discard)', end.moldy and smell_check(end, COUNTER) == ('', ''))
    cold_watch = copy_state(base, temp_c=4.0, mold_risk=0.3)
    c.true('V21e watch stage in the cold: musty beats faint', smell_check(cold_watch, fr) == ('musty', ''))
    rye = converted(base, 'rye', 60.0)
    for u in U3:
        rows, _ = _checks_over(feed_ratio(at_temp(rye, 22.0), (1, 1, 1), 'rye', 60.0, feed_u=u), 24.0, COUNTER)
        c.true(f'V21f rye 60% 1:1:1 22 C u={u}: never faint in 24 h (no trough at peak)',
               all(r[1] == '' for r in rows), str([r[:3] for r in rows if r[1]][:3]))
    print("V21 smell check: 1:1:1 at 22 C none; window_sill mid-rise faint (mild); fridge faint (cold); "
          f"neglect musty from {first_musty:.1f} h; rye 60% at peak not faint")


def _hand_corners():
    """Spec §21.4 hard-bound corners: keep 5, 50, 100 g x least and most flour x 50% and 150% water (total capped)."""
    out = []
    for k in (HAND['kept_min'], 50.0, HAND['kept_max']):
        f_lo = max(HAND['flour_min'], HAND['flour_per_kept_min'] * k)
        f_hi = (HAND['total_max'] - k) / 2.0
        for f in (f_lo, f_hi):
            for hyd in (HAND['hyd_min'], HAND['hyd_max']):
                out.append((k, f, min(f * hyd / 100.0, HAND['total_max'] - k - f)))
    return out


def _phase6(c, base):
    """Spec §21: hand-feed bounds (V22), measured grams (V23), temperature trend (V24), hooch grams and weight (V25)."""
    fr = location('fridge')
    starts = {
        'mature': base,
        'young': copy_state(base, maturity=0.2),
        'hungry 36 h': advance(feed_ratio(base), 36.0, COUNTER),
        'unhealthy 120 h': advance(feed_ratio(base), 120.0, COUNTER),
        'fridge 14 d': advance(advance(feed_ratio(base), 1.0, COUNTER), 14 * 24.0, fr),
        'rye 60%': converted(base, 'rye', 60.0),
    }
    tallest_mm = 0.0
    latest = {}
    for name, st in starts.items():
        for (k, f, w) in _hand_corners():
            for fid in ('white_bread', 'rye'):
                for u in (0.0, 1.0):
                    n = feed(st, k, {fid: f}, w, u)
                    tag = f'V22 {name} keep {k:g} flour {f:g} {fid} water {w:g} u={u:g}'
                    c.within(tag + ' culture hydration', n.culture_hydration, 50.0, 150.0)
                    c.true(tag + ' food after feed >= 0.4', n.food >= 0.4, f"{n.food:.3f}")
                    rec = trace(n, 24.0, COUNTER, checkpoints=(1,))
                    c.true(tag + ' not hungry 1 h after', rec['rows'][1][0] != 'hungry', rec['rows'][1][0])
                    c.true(tag + ' in range for 24 h', _in_range(rec['end']))
                    tallest_mm = max(tallest_mm, rec['peak'][1] * (k + f + w) * 0.2)
                    if name in ('mature', 'young') and rec['peak'][0] >= 23.9:
                        latest[tag] = rec['peak'][0]
    c.true('V22 from mature and young, every hard-bound feed peaks within 24 h', not latest, str(list(latest)[:3]))
    c.within('V22 tallest peak in classic_jar (mm, 0.2 mm per g)', tallest_mm, 0.0, 110.0)
    caps = (((150, 150, 10, 100), (100, 50, 50)), ((150, 2, 200, 0), (5, 97.5, 48.75)), ((40, 50, 50, 50), (40, 50, 50)),
            ((150, 50, 50, 50), (50, 50, 50)), ((150, 37, 63, 58), (37, 63, 58)), ((150, 100, 20, 200), (100, 50, 50)),
            ((3, 50, 50, 50), (3, 50, 50)), ((120, 60, 300, 300), (60, 70, 70)))
    for args, want in caps:
        got = cap_hand_feed(*args)
        c.true(f'V22 cap_hand_feed{args} = {want}', all(abs(a - b) < 1e-9 for a, b in zip(got, want)), str(got))
    c.true('V22 notes', hand_feed_notes(100, 50, 50) == ['thin_feed'] and hand_feed_notes(5, 97.5, 97.5) == ['big_feed']
           and hand_feed_notes(50, 50, 50) == [] and hand_feed_notes(10, 100, 100) == [])
    print(f"V22 hand-feed bounds: {len(starts)} start states x {len(_hand_corners())} corners x 2 flours x 2 draws; "
          f"tallest peak {tallest_mm:.1f} mm")
    odd = [trace(feed(at_temp(base, 22.0), 37.0, {'white_bread': 63.0}, 58.0, u), 30.0, COUNTER) for u in U3]
    mix = [trace(feed(at_temp(base, 22.0), 20.0, {'white_bread': 40.0, 'rye': 20.0}, 60.0, u), 30.0, COUNTER) for u in U3]
    print(f"V23 37 + 63 + 58 g: at_peak {rng(_aps(odd))} h, peak {rng(_peaks(odd))} h at {rng(_heights(odd))}x; "
          f"20 + 40 white + 20 rye + 60 g: at_peak {rng(_aps(mix))} h, peak {rng(_peaks(mix))} h at {rng(_heights(mix))}x")
    _check_peak(c, 'V23 37/63/58', odd, (7.55, 7.9), (7.65, 8.05), (2.34, 2.37))
    _check_peak(c, 'V23 two-flour', mix, (8.55, 9.05), (8.65, 9.15), (2.21, 2.24))
    for i in range(3):
        c.true('V23 37/63/58 lands between V2 22 C and V18', _peaks(odd)[i] > 6.3 and _peaks(odd)[i] < 8.5)
    small = trace(feed(base, 5.0, {'white_bread': 25.0}, 25.0, 0.5), 30.0, COUNTER)
    big = trace(feed(base, 40.0, {'white_bread': 200.0}, 200.0, 0.5), 30.0, COUNTER)
    diff = max(abs(getattr(small['end'], k) - getattr(big['end'], k)) for k in RANGES)
    print(f"V23 batch size: 5/25/25 vs 40/200/200 max abs diff {diff}, peak {small['peak'][0]:.2f} h both")
    c.true('V23 only the ratio matters: 5/25/25 equals 40/200/200 exactly', diff == 0.0 and small['peak'] == big['peak'])
    for name, t0, env, sign, settle in (('fridge to counter', 4.0, COUNTER, 1, 3.30), ('counter to fridge', 22.0, fr, -1, 3.30),
                                         ('counter to warm_spot', 22.0, location('warm_spot'), 1, 1.05),
                                         ('counter to window_sill', 22.0, location('window_sill'), -1, 1.05),
                                         ('counter to proofing_box 30 C', 22.0, env_at(30.0, 60.0), 1, 2.08)):
        s = copy_state(base, temp_c=t0)
        at_move = temp_trend(s, env)
        t, settled = 0.0, None
        while t < 8.0:
            tr = temp_trend(s, env)
            if settled is None and tr == 0:
                settled = t
            if settled is not None and tr != 0:
                settled = -1.0
                break
            s = step(s, env)
            t += 1 / 60
        print(f"V24 {name}: trend {at_move:+d} at the move, settles at {settled:.2f} h")
        c.true(f'V24 {name} trend at the move', at_move == sign)
        c.within(f'V24 {name} settles', settled, settle - 0.05, settle + 0.05)
    far = advance(copy_state(base, temp_c=4.0), 200.0, COUNTER)
    c.true('V24 settled after 200 h (temp_c never quite reaches 22)', temp_trend(far, COUNTER) == 0 and far.temp_c != 22.0)
    hg = []
    for u in U3:
        s = advance(feed_ratio(base, feed_u=u), 36.0, COUNTER)
        hg.append(hooch_g(s))
        c.true(f'V25 u={u:g} mass_g unchanged between feeds', s.mass_g == 150.0)
    c.within('V25 hooch_g at 36 h unfed', hg, 20.4, 21.0)
    s = advance(feed_ratio(base), 36.0, COUNTER)
    flour_c = s.mass_g * 100.0 / (100.0 + s.culture_hydration)
    phys = copy_state(s, mass_g=s.mass_g - hooch_g(s),
                      culture_hydration=(s.mass_g - flour_c - hooch_g(s)) / flour_c * 100.0)
    ra, rb = trace(feed_ratio(s), 24.0, COUNTER), trace(feed_ratio(phys), 24.0, COUNTER)
    print(f"V25 hooch_g at 36 h {rng(hg)} g; pour-off as the sim does it: peak {ra['peak'][0]:.2f} h {ra['peak'][1]:.3f}x; "
          f"with the hooch water removed (paste {phys.culture_hydration:.1f}%): {rb['peak'][0]:.2f} h {rb['peak'][1]:.3f}x")
    c.true('V25 removing the hooch water changes the next peak by <= 0.05 h and <= 0.01x',
           abs(ra['peak'][0] - rb['peak'][0]) <= 0.05 and abs(ra['peak'][1] - rb['peak'][1]) <= 0.01)
    c.true('V25 hooch_g at 120 h unfed is 0.3 x mass', abs(hooch_g(advance(feed_ratio(base), 120.0, COUNTER)) - 45.0) < 1e-9)


# V26 cases: name, kept, flour, water, notes, at_peak, peak time, peak height, hungry onset, peak mm, hooch_g at 48 h
V26_CASES = (
    ('200 g, flour at its cap', 5.0, 97.0, 98.0, ['big_feed'], (14.75, 15.85), (14.85, 15.95), (2.53, 2.57),
     (21.35, 22.45), (101.0, 103.0), (30.8, 32.1)),
    ('50 g, thin', 25.0, 13.0, 12.0, ['thin_feed'], (4.25, 4.4), (4.35, 4.5), (1.96, 1.97),
     (10.9, 11.05), (19.6, 19.7), (9.95, 10.05)),
    ('200 g, 1:1:1', 66.0, 67.0, 67.0, [], (6.05, 6.3), (6.15, 6.4), (2.17, 2.19),
     (12.65, 12.95), (86.9, 87.5), (41.4, 41.75)),
    ('50 g, 1:1:1', 16.0, 17.0, 17.0, [], (6.15, 6.4), (6.25, 6.55), (2.18, 2.21),
     (12.8, 13.1), (21.85, 22.05), (10.3, 10.4)),
)


def _v26(c, base):
    """Spec §18 V26: hand feeds at the 50 g and 200 g totals (§21.4), white_bread, 22 C from MATURE, 48 h."""
    start = at_temp(base, 22.0)
    for name, k, f, w, notes, ap, pk, ht, hungry, mm, hg in V26_CASES:
        tag = f'V26 {name} ({k:g} + {f:g} + {w:g} g)'
        total = k + f + w
        c.true(tag + ' inside the hard bounds (cap leaves it unchanged)',
               all(abs(a - b) < 1e-9 for a, b in zip(cap_hand_feed(150.0, k, f, w), (k, f, w))))
        c.true(tag + ' soft notes', hand_feed_notes(k, f, w) == notes, str(hand_feed_notes(k, f, w)))
        news = [feed(start, k, {'white_bread': f}, w, u) for u in U3]
        c.true(tag + ' mass_g is the total', all(n.mass_g == total for n in news))
        recs = [trace(n, 48.0, COUNTER, checkpoints=(1, 36)) for n in news]
        _check_peak(c, tag, recs, ap, pk, ht)
        c.within(tag + ' hungry onset', [r['first'].get('hungry') for r in recs], hungry[0], hungry[1], TOL_T)
        c.within(tag + ' peak level in classic_jar (mm, 0.2 mm per g)', [r['peak'][1] * total * 0.2 for r in recs],
                 mm[0], mm[1], TOL_R * total * 0.2)
        c.true(tag + ' not hungry 1 h after', all(r['rows'][1][0] != 'hungry' for r in recs))
        c.true(tag + ' hooch visible by 36 h', all(r['rows'][36][3] for r in recs))
        c.within(tag + ' hooch_g at 48 h', [hooch_g(r['end']) for r in recs], hg[0], hg[1])
        c.true(tag + ' in range at 48 h, never moldy', all(_in_range(r['end']) and not r['end'].moldy for r in recs))
        print(f"V26 {name}: at_peak {rng(_aps(recs))} h, peak {rng(_peaks(recs))} h at {rng(_heights(recs))}x, "
              f"level {total * 0.2:.0f} to {rng([r['peak'][1] * total * 0.2 for r in recs])} mm, "
              f"hungry from {rng([r['first']['hungry'] for r in recs])} h, hooch_g at 48 h {rng([hooch_g(r['end']) for r in recs])} g")


def _first_time(s, hours, env, pred):
    """First hour (on the 60 s grid) at which pred(state) holds, or None."""
    hit = [None]

    def on(h, x):
        if hit[0] is None and pred(x):
            hit[0] = h
    end = advance(s, hours, env, on)
    if hit[0] is None and pred(end):
        hit[0] = hours
    return hit[0]


def _finite_in_range(x):
    return (_in_range(x) and all(math.isfinite(v) for v in (x.food, x.yeast, x.lab, x.acid, x.rise, x.vigor,
                                                            x.mold_risk, x.culture_hydration, x.mass_g))
            and 0.0 <= x.culture_hydration <= P['culture_hyd_max'])


def _free(c, base):
    """Spec §18 V27 to V36: Phase 6D free feeding (§22). White flour, MATURE at 22 C, the counter, unless named."""
    start = at_temp(base, 22.0)
    W = 'white_bread'

    # V27 seed ratios at the 200 g total, 1:0.1 to 1:50, 100%. MATURE holds 150 g, so the two smallest
    # ratios keep all of it (180 g and 200 g in all); every other case fills the jar to 200 g.
    v27 = {}
    for r, q, pk, ht, hungry in ((0.1, 0.4167, (1.6, 1.8), (1.33, 1.37), (7.9, 8.3)),
                                 (0.25, 0.8333, (2.8, 3.0), (1.63, 1.67), (9.1, 9.6)),
                                 (0.5, 1.0, (4.3, 4.5), (1.91, 1.95), (10.6, 11.1)),
                                 (1.0, 1.0, (6.1, 6.4), (2.16, 2.19), (12.5, 13.0)),
                                 (10.0, 1.0, (12.9, 13.8), (2.50, 2.56), (19.6, 20.1)),
                                 (50.0, 1.0, (17.7, 19.1), (2.54, 2.60), (24.3, 25.6))):
        kept = min(start.mass_g, 200.0 / (1.0 + 2.0 * r))
        tag = f'V27 1:{r:g}:{r:g} (keep {kept:.1f} g, {kept * (1.0 + 2.0 * r):.0f} g in all)'
        c.within(tag + ' feed strength q', feed_strength(start, kept, kept * r), q - 5e-5, q + 5e-5)
        news = [feed(start, kept, {W: kept * r}, kept * r, u) for u in U3]
        recs = [trace(n, 48.0, COUNTER) for n in news]
        v27[r] = recs
        _check_peak(c, tag, recs, None, pk, ht)
        c.within(tag + ' hungry onset', [x['first'].get('hungry') for x in recs], hungry[0], hungry[1], TOL_T)
        c.true(tag + ' in range at 48 h', all(_in_range(x['end']) for x in recs))
        print(f"V27 1:{r:g}:{r:g}: q {feed_strength(start, kept, kept * r):.3f}, peak {rng(_peaks(recs))} h at "
              f"{rng(_heights(recs))}x, hungry from {rng([x['first']['hungry'] for x in recs])} h")
    rs = sorted(v27)
    for i in range(3):
        c.true(f'V27 peak time rises with the ratio (u={U3[i]})',
               all(_peaks(v27[a])[i] < _peaks(v27[b])[i] for a, b in zip(rs, rs[1:])))

    # V28 hydration from 33% to 567% at 1:1 (20 g + 20 g + water)
    v28 = {}
    for w, hyd, pk, ht in ((0.0, 33.3, (8.4, 8.9), (1.87, 1.92)), (4.0, 46.7, (6.0, 6.3), (2.52, 2.56)),
                           (8.0, 60.0, (6.0, 6.4), (2.46, 2.50)), (20.0, 100.0, (6.1, 6.4), (2.16, 2.19)),
                           (50.0, 200.0, (6.6, 7.0), (1.83, 1.86)), (80.0, 300.0, (6.3, 6.7), (1.37, 1.40)),
                           (100.0, 366.7, (6.2, 6.6), (1.23, 1.25)), (160.0, 566.7, (0.0, 48.0), (1.0, 1.15))):
        tag = f'V28 1:1 at {hyd:g}%'
        news = [feed(start, 20.0, {W: 20.0}, w, u) for u in U3]
        c.within(tag + ' jar hydration', [n.culture_hydration for n in news], hyd - 0.05, hyd + 0.05)
        recs = [trace(n, 48.0, COUNTER, checkpoints=(48,)) for n in news]
        v28[hyd] = recs
        _check_peak(c, tag, recs, None, pk, ht)
        food_low = [_first_time(n, 24.0, COUNTER, lambda x: x.food < P['hungry_food']) for n in news]
        if hyd >= 60.0:
            c.within(tag + ' food under 0.10 (food lasts about as long at any water)', food_low, 5.2, 6.2)
        if hyd <= 55.0:
            c.true(tag + ' no hooch in 48 h', all(x['end'].hooch == 0.0 for x in recs))
        print(f"V28 {hyd:g}%: peak {rng(_peaks(recs))} h at {rng(_heights(recs))}x, food under 0.10 at {rng(food_low)} h, "
              f"hooch at 48 h {rng([x['end'].hooch for x in recs])}")
    hs = [h for h in sorted(v28) if h >= 60.0]
    c.true('V28 from 60% up, the peak gets lower as water rises',
           all(max(_heights(v28[a])) > max(_heights(v28[b])) for a, b in zip(hs, hs[1:])))
    c.true('V28 33% (dry_f 0.67) peaks later and lower than 46.7%',
           all(a > b for a, b in zip(_peaks(v28[33.3]), _peaks(v28[46.7])))
           and all(a < b for a, b in zip(_heights(v28[33.3]), _heights(v28[46.7]))))

    # V29 flour only: the dry crumb (50 g + 100 g flour, 20%)
    crumbs = [feed(start, 50.0, {W: 100.0}, 0.0, u) for u in U3]
    cr = crumbs[1]
    c.within('V29 crumb hydration', cr.culture_hydration, 20.0 - 1e-9, 20.0 + 1e-9)
    c.true('V29 crumb is dormant (dry) at once', all(derive(n, COUNTER)[0::2] == ('dormant', 'dry') for n in crumbs))
    c.true('V29 crumb has q 1 and a fresh clock', all(n.since_feed_s == 0.0 and n.starved_h == 0.0 for n in crumbs))
    held = advance(cr, 48.0, COUNTER)
    c.true('V29 crumb in 48 h: no rise, no hooch, no food eaten, no acid made',
           held.rise == 1.0 and held.hooch == 0.0 and held.food == cr.food and held.acid == cr.acid,
           f'rise {held.rise} hooch {held.hooch} food {held.food} vs {cr.food}')
    sm24 = [k for k, _ in smells(advance(cr, 24.0, COUNTER), COUNTER)]
    sm72 = advance(cr, 72.0, COUNTER)
    c.true('V29 crumb at 24 h smells of flour only (no alcohol or acetone without fermenting)', sm24 == ['wet_flour'], str(sm24))
    c.true('V29 crumb at 72 h (watch stage): musty first, and the smell check offers the surface',
           smells(sm72, COUNTER)[0][0] == 'musty' and smell_check(sm72, COUNTER)[0] == 'musty')
    first, marks, end = state_times(cr, 14 * 24.0, COUNTER)
    ufirst, umarks, _ = state_times(feed_ratio(start), 14 * 24.0, COUNTER)
    print(f"V29 crumb at the counter: watch {marks.get('watch', 0):.1f} h, unhealthy {first.get('unhealthy', 0):.1f} h, "
          f"moldy {first.get('moldy', 0):.1f} h (unfed 1:1:1: {umarks['watch']:.1f}, {ufirst['unhealthy']:.1f}, "
          f"{ufirst['moldy']:.1f} h)")
    c.within('V29 crumb watch stage', marks.get('watch'), 68.0, 73.0)
    c.within('V29 crumb unhealthy', first.get('unhealthy'), 100.0, 105.0)
    c.within('V29 crumb moldy', first.get('moldy'), 205.0, 212.0)
    c.true('V29 crumb molds no later than unfed (a crumb is not a pause)', first['moldy'] <= ufirst['moldy'])
    c.true('V29 leniency L-4, L-5, L-6 hold for the crumb', first['unhealthy'] >= 96.0 and first['moldy'] >= 7 * 24.0
           and first['moldy'] - first['unhealthy'] >= 72.0)
    fr = advance(cr, 14 * 24.0, location('fridge'))
    st = derive(fr, location('fridge'))
    print(f"V29 crumb 14 d in the fridge: {st[0]} ({st[2]}), vigor {fr.vigor:.2f}, mold {fr.mold_risk:.2f}")
    c.true('V29 crumb 14 d fridge dormant (cold), below the watch stage', st[0::2] == ('dormant', 'cold') and fr.mold_risk < 0.3)
    c.within('V29 crumb 14 d fridge vigor', fr.vigor, 0.45, 0.60)
    normal = trace(feed_ratio(start), 12.0, COUNTER)['peak'][1]
    for days, feeds_needed in ((1, 1), (3, 2), (7, 2)):
        s = advance(cr, days * 24.0, COUNTER)
        hts = []
        for _ in range(feeds_needed):
            rec = trace(feed_ratio(s), 12.0, COUNTER)
            hts.append(rec['peak'][1])
            s = rec['end']
        print(f"V29 crumb {days} d, then 1:1:1 every 12 h: " + ', '.join(f'{h:.2f}x' for h in hts) + f" (normal {normal:.2f}x)")
        c.true(f'V29 crumb {days} d back to 85% of the normal height by feed {feeds_needed}', hts[-1] >= 0.85 * normal)
    wet = feed(advance(cr, 24.0, COUNTER), 100.0, {}, 80.0)
    rec = trace(wet, 12.0, COUNTER, checkpoints=(6,))
    print(f"V29 crumb 1 d, then water only (keep 100 g + 80 g water, {wet.culture_hydration:.0f}%): "
          f"peak {rec['peak'][0]:.2f} h at {rec['peak'][1]:.2f}x, 6 h {rec['rows'][6][0]}")
    c.true('V29 water wakes a crumb: it rises past 1.5x within 12 h and is not dormant at 6 h',
           rec['peak'][1] >= 1.5 and rec['rows'][6][0] != 'dormant')

    # V30 actions with no flour: q = 0, nothing that only food can earn
    keep_same = ('food', 'starved_h', 'mold_risk', 'since_feed_s', 'maturity', 'food_at_feed', 'vigor_at_feed',
                 'feed_u', 'feed_jitter', 'vigor')
    hun = advance(feed_ratio(start), 30.0, COUNTER)
    for name, s0, kept, water, p in (('water only on MATURE (50 g + 50 g water)', start, 50.0, 50.0, 0.5),
                                     ('water only on hungry 30 h (100 g + 50 g water)', hun, 100.0, 50.0, 100.0 / 150.0),
                                     ('pour-out only (keep 100 g)', start, 100.0, 0.0, 1.0),
                                     ('stir only (keep all 150 g)', hun, 150.0, 0.0, 1.0)):
        outs = [feed(s0, kept, {}, water, u) for u in U3]
        n = outs[0]
        c.true(f'V30 {name}: q 0', feed_strength(s0, kept, 0.0) == 0.0)
        c.true(f'V30 {name}: unchanged ' + ', '.join(keep_same),
               all(getattr(n, k) == getattr(s0, k) for k in keep_same))
        c.true(f'V30 {name}: no RNG draw (feed_u has no effect)', outs[0] == outs[1] == outs[2])
        c.true(f'V30 {name}: yeast, lab, acid diluted by kept / total',
               abs(n.yeast - max(P['pop_floor'], s0.yeast * p)) < 1e-12 and abs(n.lab - max(P['pop_floor'], s0.lab * p)) < 1e-12
               and abs(n.acid - s0.acid * p) < 1e-12)
        c.true(f'V30 {name}: stirred (rise 1, hooch 0, dryness 0), mass is the total',
               n.rise == 1.0 and n.hooch == 0.0 and n.dryness == 0.0 and n.mass_g == kept + water)
        exp_h = (kept - kept * 100.0 / (100.0 + s0.culture_hydration) + water) / (kept * 100.0 / (100.0 + s0.culture_hydration)) * 100.0
        c.within(f'V30 {name}: hydration', n.culture_hydration, exp_h - 1e-9, exp_h + 1e-9)
    act3 = advance(feed_ratio(start), 3.0, COUNTER)
    for name, kept, water, pk, ht in (('stir only on active (3 h)', 150.0, 0.0, (3.1, 3.6), (1.77, 1.83)),
                                      ('water on active (3 h), keep 100 g + 50 g water', 100.0, 50.0, (3.8, 4.3), (1.53, 1.59))):
        rec = trace(feed(act3, kept, {}, water), 12.0, COUNTER)
        print(f"V30 {name}: re-rises, peak {rec['peak'][0]:.2f} h at {rec['peak'][1]:.2f}x")
        c.within(f'V30 {name} peak time', rec['peak'][0], pk[0], pk[1], TOL_T)
        c.within(f'V30 {name} peak height', rec['peak'][1], ht[0], ht[1], TOL_R)
    rec = trace(feed(hun, 100.0, {}, 50.0), 24.0, COUNTER, checkpoints=(1, 12))
    c.true('V30 water on a hungry starter: still hungry (or worse) at 1 h and 12 h',
           rec['rows'][1][0] in ('hungry', 'dormant') and rec['rows'][12][0] in ('hungry', 'dormant'), str(rec['rows']))

    # V31 a pinch and a small feed on a neglected starter: L-9 holds, but neither is a rescue
    neg = advance(feed_ratio(start), 120.0, COUNTER)
    c.true('V31 start: unhealthy after 120 h unfed', derive(neg, COUNTER)[0] == 'unhealthy')
    for name, kept, fl, w, q, after in (('pinch 150 g + 2 g + 2 g', 150.0, 2.0, 2.0, (0.064, 0.066), ('unhealthy', 'unhealthy', 'unhealthy')),
                                        ('1:0.1 (100 g + 10 g + 10 g)', 100.0, 10.0, 10.0, (0.41, 0.42), ('recovering', None, 'unhealthy')),
                                        ('1:1:1 (50 g + 50 g + 50 g)', 50.0, 50.0, 50.0, (1.0, 1.0), ('recovering', None, 'hungry'))):
        qq = feed_strength(neg, kept, fl)
        news = [feed(neg, kept, {W: fl}, w, u) for u in U3]
        c.within(f'V31 {name} q', qq, q[0], q[1])
        c.true(f'V31 {name} lowers mold_risk by the q rule (L-9)',
               all(n.mold_risk < neg.mold_risk and abs(n.mold_risk - neg.mold_risk * (0.3 + 0.7 * (1.0 - qq))) < 1e-12
                   for n in news))
        recs = [trace(n, 72.0, COUNTER, checkpoints=(1, 24, 72)) for n in news]
        for h, want in zip((1, 24, 72), after):
            if want:
                c.true(f'V31 {name} state at {h} h is {want}', set(_col(recs, h, 0)) == {want}, str(_col(recs, h, 0)))
        print(f"V31 {name}: q {qq:.3f}, mold {neg.mold_risk:.3f} to {news[1].mold_risk:.3f}, "
              f"states at 1, 24, 72 h: {[_col(recs, h, 0)[1] for h in (1, 24, 72)]}")
    wo = feed(neg, 100.0, {}, 50.0)
    c.true('V31 water only on unhealthy: mold_risk unchanged, still unhealthy',
           wo.mold_risk == neg.mold_risk and derive(wo, COUNTER)[0] == 'unhealthy')

    # V32 blends: mixed-flour feeds and the mix over several feeds
    mixed = feed(start, 50.0, {'rye': 25.0, 'whole_wheat': 15.0, W: 10.0}, 50.0)
    want = {W: 35.0 / 75.0, 'rye': 25.0 / 75.0, 'whole_wheat': 15.0 / 75.0}
    c.true('V32 mixed feed: flour_mix by grams of flour, kept flour included',
           all(abs(mixed.flour_mix[k] - v) < 1e-12 for k, v in want.items()) and abs(sum(mixed.flour_mix.values()) - 1.0) < 1e-12,
           str(mixed.flour_mix))
    rye = converted(start, 'rye')
    shares = [rye.flour_mix['rye']]
    s = rye
    for _ in range(3):
        s = advance(feed_ratio(s), 12.0, COUNTER)
        shares.append(s.flour_mix['rye'])
    print('V32 rye starter, then 1:1:1 white feeds, rye share: ' + ', '.join(f'{x:.4f}' for x in shares))
    c.true('V32 each 1:1:1 white feed leaves a third of the old flour', all(abs(b - a / 3.0) < 1e-12 for a, b in zip(shares, shares[1:])))
    c.within('V32 rye share after 3 rye feeds', shares[0], 26.0 / 27.0 - 1e-12, 26.0 / 27.0 + 1e-12)
    pw = [trace(feed(start, 50.0, {W: 50.0}, 50.0, u), 24.0, COUNTER)['peak'] for u in U3]
    ph = [trace(feed(start, 50.0, {W: 25.0, 'rye': 25.0}, 50.0, u), 24.0, COUNTER)['peak'] for u in U3]
    pr = [trace(feed(start, 50.0, {'rye': 50.0}, 50.0, u), 24.0, COUNTER)['peak'] for u in U3]
    print(f"V32 1:1:1 peaks, white / half rye / rye: {rng([x[0] for x in pw])} / {rng([x[0] for x in ph])} / "
          f"{rng([x[0] for x in pr])} h at {rng([x[1] for x in pw])} / {rng([x[1] for x in ph])} / {rng([x[1] for x in pr])}x")
    c.true('V32 half rye sits between white and rye (time and height)',
           all(r[0] < h[0] < w[0] and r[1] < h[1] < w[1] for w, h, r in zip(pw, ph, pr)))
    c.within('V32 half rye peak time', [x[0] for x in ph], 5.5, 5.9, TOL_T)
    c.within('V32 half rye peak height', [x[1] for x in ph], 1.96, 2.00, TOL_R)

    # V33 physical limits: capacity, scrape, the kept floor. v1.4 (§23): the capacity is BRIM_G, 776.5 g.
    c.true('V33 scrape: under 5 g in the jar, keep it all', free_feed_bounds(3.0)['kept_min'] == 3.0)
    c.true('V33 scrape: 5 g otherwise; capacity 776.5 g to the brim (v1.4)',
           free_feed_bounds(150.0) == dict(kept_min=5.0, kept_max=150.0, capacity_g=776.5))
    tiny = feed(start, 0.0, {W: 10.0}, 10.0)
    c.true('V33 kept floor 0.001 g: mass is the total, the culture is near the floor',
           abs(tiny.mass_g - 20.001) < 1e-12 and tiny.yeast < 0.01 and _in_range(tiny))
    best = (0.0, None)
    for kept in (2.0, 5.0, 20.0):
        for hyd in (40.0, 50.0, 60.0, 100.0):
            fl = (200.0 - kept) / (1.0 + hyd / 100.0)
            rec = trace(feed(start, kept, {W: fl}, 200.0 - kept - fl, 1.0), 30.0, COUNTER)
            if rec['peak'][1] > best[0]:
                best = (rec['peak'][1], (kept, round(fl, 1), round(200.0 - kept - fl, 1), rec['peak'][0]))
    print(f"V33 tallest 200 g free feed in the sweep: {best[0]:.3f}x, level {best[0] * 200.0 * 0.2:.1f} mm "
          f"(keep, flour, water, peak h = {best[1]}); RISE_MAX {RISE_MAX}, liner top {LINER_TOP_MM} mm")
    c.within('V33 tallest 200 g free feed stays under RISE_MAX', best[0], 2.80, 2.95)
    c.true('V33 tallest 200 g free feed stays under the liner top', best[0] * 200.0 * 0.2 < LINER_TOP_MM)

    # V34 extremes stay finite and in range (12 h at the counter, 6 h at 30 C)
    bad = []
    n_cases = 0
    for kept in (0.001, 5.0, 150.0):
        for fl in (0.0, 0.1, 10.0, 150.0):
            for w in (0.0, 0.1, 50.0, 150.0):
                if kept + fl + w > 200.0:
                    continue
                for flours in ({W: fl}, {'rye': fl * 0.5, 'spelt': fl * 0.5}):
                    n_cases += 1
                    s = feed(start, kept, flours if fl > 0.0 else {}, w)
                    for env, hours in ((COUNTER, 12.0), (env_at(30.0), 6.0)):
                        ok = [_finite_in_range(s)]
                        advance(s, hours, env, lambda h, x: ok.__setitem__(0, ok[0] and _finite_in_range(x)))
                        if not ok[0]:
                            bad.append((kept, fl, w, env.temp_c))
    c.true(f'V34 {n_cases} extreme actions stay finite and in range', not bad, str(bad[:5]))
    soup = feed(start, 0.001, {}, 199.999)
    c.true('V34 an all-water jar: hydration held at the 10,000% guard', soup.culture_hydration == P['culture_hyd_max'])
    deep = feed(feed(start, 5.0, {}, 195.0), 0.001, {}, 199.999)
    c.true('V34 water onto an all-water jar stays finite', _finite_in_range(advance(deep, 6.0, COUNTER)))

    # V35 one long catch-up equals many short ones, at both ends
    for name, s0 in (('dry crumb', cr), ('567% soup', feed(start, 20.0, {W: 20.0}, 160.0))):
        one = advance(s0, 48.0, COUNTER)
        many = s0
        for _ in range(48):
            many = advance(many, 1.0, COUNTER)
        c.true(f'V35 {name}: 48 h in one step run equals 48 one-hour runs', one == many)

    # V36 the usual range: quiet notes, inclusive edges, the sim's own dry test
    hun36 = advance(feed_ratio(start), 36.0, COUNTER)
    for kept, flours, w, want in ((50.0, {W: 50.0}, 50.0, []), (50.0, {W: 50.0}, 20.0, []), (50.0, {W: 50.0}, 19.0, ['stiff']),
                                  (50.0, {W: 50.0}, 68.75, []), (50.0, {W: 50.0}, 70.0, ['runny']),
                                  (50.0, {W: 49.0}, 49.0, ['small_feed']), (10.0, {W: 100.0}, 80.0, []),
                                  (10.0, {W: 101.0}, 79.0, ['big_feed']), (50.0, {W: 100.0}, 0.0, ['dry']),
                                  (50.0, {W: 100.0}, 10.0, ['dry']), (50.0, {W: 100.0}, 14.0, ['stiff']),
                                  (50.0, {'rye': 100.0}, 19.0, ['dry']), (50.0, {'rye': 100.0}, 21.0, ['stiff']),
                                  (100.0, {}, 50.0, ['runny']), (150.0, {}, 0.0, []), (100.0, {}, 0.0, []),
                                  (40.0, {W: 20.0}, 0.0, ['small_feed', 'stiff'])):
        got = usual_notes(start, kept, flours, w)
        c.true(f'V36 notes for {kept:g} g + {flours} + {w:g} g water', got == want, f'got {got}, want {want}')
        n = feed(start, kept, flours, w)
        c.true(f'V36 the dry note matches the sim for {kept:g} g + {flours} + {w:g} g',
               ('dry' in got) == (derive(advance(n, 1.0 / 60.0, COUNTER), COUNTER)[2] == 'dry') or not (flours or w))
    for kept, fl, w, stir in ((50.0, 50.0, 50.0, False), (40.0, 10.0, 0.0, False), (100.0, 0.0, 60.0, True), (30.0, 60.0, 45.0, True)):
        kf = kept * 100.0 / (100.0 + hun36.culture_hydration)
        kw = kept - kf + (5.0 * hun36.hooch * kf / 100.0 if stir else 0.0)
        want_h = (kw + w) / (kf + fl) * 100.0
        got_h = jar_hydration(hun36, kept, {W: fl} if fl else {}, w, stir)
        c.within(f'V36 jar hydration {kept:g} g + {fl:g} g + {w:g} g, stir_in {stir}', got_h, want_h - 1e-9, want_h + 1e-9)
    # V36 QA-P6-51: float noise in the kept grams (as after a pour-out) never pushes an edge feed outside (usual_eps 1e-9),
    # while a real step past an edge still reads, and so does a value just past eps.
    for kept, flours, w, want, why in (
            (50.00000000000001, {W: 50.0}, 50.0, [], 'ratio 0.9999999999999999'),
            (9.999999999999998, {W: 100.0}, 80.0, [], 'ratio 10.000000000000002'),
            (9.99999999999998, {W: 10.0}, 4.0, [], 'hydration 59.99999999999998%'),
            (9.99999999999998, {W: 10.0}, 13.75, [], 'hydration 125.00000000000003%'),
            (5.0, {W: 4.999}, 4.999, ['small_feed'], 'a 0.001 g step under 1:1'),
            (10.0, {W: 100.01}, 80.0, ['big_feed'], 'a 0.01 g step over 1:10'),
            (10.0, {W: 100.0 + 1e-7}, 80.0, ['big_feed'], 'ratio 10 + 1e-8, past eps')):
        got = usual_notes(start, kept, flours, w)
        c.true(f'V36 edge tolerance, {why}: notes {want}', got == want, f'got {got}')
    print("V36 usual-range notes: 17 cases at and around the edges, 7 for the edge tolerance; jar hydration matches feed() with and without stir_in")


def _v37(c, base):
    """Spec §18 V37: the crumb readouts (§14 `dry_crumb`, `surface` `crumbly`) and look (§22.9) in every state."""
    start = at_temp(base, 22.0)
    W = 'white_bread'
    cr = feed(start, 50.0, {W: 100.0}, 0.0)
    rows = []
    for name, s, env, want_state, want_cause in (
            ('1 h at the counter', advance(cr, 1.0, COUNTER), COUNTER, 'dormant', 'dry'),
            ('72 h at the counter (watch stage)', advance(cr, 72.0, COUNTER), COUNTER, 'dormant', 'dry'),
            ('110 h at the counter', advance(cr, 110.0, COUNTER), COUNTER, 'unhealthy', None),
            ('14 d in the fridge', advance(cr, 14 * 24.0, location('fridge')), location('fridge'), 'dormant', 'cold')):
        st = derive(s, env)
        rows.append((name, st[0], st[2], round(s.mold_risk, 3)))
        c.true(f'V37 crumb {name}: {want_state} ({want_cause}), and still a crumb (dry_crumb, crumbly)',
               st[0] == want_state and st[2] == want_cause and is_crumb(s) and crumb_amount(s) == 1.0, str(st))
    w72 = advance(cr, 72.0, COUNTER)
    c.true('V37 crumb at 72 h: mold_risk at the watch stage, so the surface is a warning (rule unchanged)',
           0.3 <= w72.mold_risk < 0.5 and not w72.moldy)
    m = advance(cr, 14 * 24.0, COUNTER)
    c.true('V37 crumb 14 d at the counter: moldy, so fuzzy_spots wins over crumbly', m.moldy and is_crumb(m))
    rye = feed(start, 50.0, {'rye': 100.0}, 0.0)
    c.true('V37 rye crumb: a crumb, rye share 0.5 or more, never risen to the 1.3x rye-crack test',
           is_crumb(rye) and rye.flour_mix['rye'] >= 0.5 and advance(rye, 24.0, COUNTER).rise < 1.3)
    for w, want, amt in ((12.0, True, None), (13.0, False, None), (0.0, True, 1.0)):
        n = feed(start, 50.0, {W: 100.0}, w)
        c.true(f'V37 50 g + 100 g white + {w:g} g water ({n.culture_hydration:.1f}%): crumb {want}',
               is_crumb(n) == want and (amt is None or crumb_amount(n) == amt))
    st33 = feed(start, 20.0, {W: 20.0}, 0.0)
    c.within('V37 1:1 at 33.3%: crumb amount 1/3, not a crumb', crumb_amount(st33), 1.0 / 3.0 - 0.002, 1.0 / 3.0 + 0.002)
    c.true('V37 1:1 at 33.3% is not a crumb (a stiff dough that still rises)', not is_crumb(st33))
    c.true('V37 46.7% and up: crumb amount exactly 0',
           all(crumb_amount(feed(start, 20.0, {W: 20.0}, w)) == 0.0 for w in (4.0, 8.0, 20.0, 160.0)))
    wet = feed(advance(cr, 24.0, COUNTER), 100.0, {}, 80.0)
    c.true('V37 water on a 1 d crumb: a paste in the same action (crumb amount 0)', crumb_amount(wet) == 0.0 and not is_crumb(wet))
    # §22.4 (art-6d, 2026-12-18): a crumb never rises, eats or sours, whatever its water; fermentation fades in at 30 to 32%
    peaks = {}
    for w in (0.0, 3.0, 6.0, 9.0, 12.0, 13.0, 14.0, 15.0, 16.0, 20.0):
        n = feed(start, 50.0, {W: 100.0}, w)
        hi = [n.rise, n.food, n.acid, n.food, n.acid]
        def look(h, x, hi=hi):
            hi[0] = max(hi[0], x.rise)
            hi[3], hi[4] = min(hi[3], x.food), max(hi[4], x.acid)
        advance(n, 48.0, COUNTER, look)
        peaks[w] = (n.culture_hydration, hi[0])
        if is_crumb(n):
            c.true(f'V37 crumb at {n.culture_hydration:.1f}% ({w:g} g water): over 48 h rise stays exactly 1.0, food and acid unchanged',
                   hi[0] == 1.0 and hi[3] == hi[1] and hi[4] == hi[2], str(hi))
    c.true('V37 just above the crumb (13 g, 30.4%) the rise is small, and the peak grows with every gram of water from 12 g to 20 g',
           1.0 < peaks[13.0][1] < 1.2 and all(peaks[a][1] < peaks[b][1] for a, b in ((12.0, 13.0), (13.0, 14.0), (14.0, 15.0), (15.0, 16.0), (16.0, 20.0))),
           str(peaks))
    c.true('V37 dry_ferm equals dry_f above dry_f 0.6 (at 0.6 within 1e-12), is 0 up to 0.5, and never exceeds dry_f',
           all(dry_ferm(d) == d for d in (0.61, 0.67, 0.8, 1.0)) and abs(dry_ferm(0.6) - 0.6) < 1e-12
           and all(dry_ferm(d) == 0.0 for d in (0.0, 0.25, 0.49, 0.5))
           and all(0.0 <= dry_ferm(d / 100.0) <= d / 100.0 for d in range(101)))
    print('V37 peak over 48 h by water on 50 g + 100 g white: '
          + ', '.join(f'{w:g} g ({h:.1f}%) {r:.3f}x' for w, (h, r) in sorted(peaks.items())))
    print('V37 crumb states: ' + '; '.join(f'{a}: {b} ({d}), mold {e}' for a, b, d, e in rows))
    print(f"V37 crumb amount: 33.3% {crumb_amount(st33):.3f}, 50 g + 100 g + 12 g {crumb_amount(feed(start, 50.0, {W: 100.0}, 12.0)):.3f}, "
          f"+ 13 g {crumb_amount(feed(start, 50.0, {W: 100.0}, 13.0)):.3f}")


def _spill_run(s, segments, on_step=None):
    """Spec §23: steps through [(hours, env)], evaluating the rose_over_top rule on every step as the game does
    (catch-up included). Returns (end state, [event times in h], every-step checks ok). The checks: mass_g never
    changes between actions (D-091), overflow_g never falls, so jar_g never rises."""
    t, events, ok = 0, [], True
    for hours, env in segments:
        for _ in range(int(round(hours * 3600.0 / P['dt_s']))):
            b = s
            s = step(s, env)
            t += 1
            if rose_over_top(b, s):
                events.append(t * P['dt_s'] / 3600.0)
            ok = ok and s.mass_g == b.mass_g and overflow_g(s) >= overflow_g(b) and jar_g(s) <= jar_g(b)
            if on_step:
                on_step(t * P['dt_s'] / 3600.0, s)
    return s, events, ok


def _v38(c, base):
    """Spec §23.5 V38: the jar filled to the brim (v1.4, D-128). jar_g, overflow_g, the rose_over_top rule, and the
    readers that move to jar_g (the keep clamp, hooch_g). MATURE at 22 C, the counter, white flour, feed_u 0.5 unless
    named. A brim-full start is MATURE's culture with more of it in the jar (mass_g raised to BRIM_G): every
    concentration is MATURE's, so only the grams differ (V23: only ratios drive the rates)."""
    start = at_temp(base, 22.0)
    W = 'white_bread'
    k3 = BRIM_G / 3.0                                   # 258.8333... g; three of them sum to exactly 776.5
    big = copy_state(start, mass_g=BRIM_G)
    brim = {u: feed(big, k3, {W: k3}, k3, u) for u in U3}
    fr = location('fridge')

    # 1. Brim-full 1:1:1, feed_u 0.5
    f = brim[0.5]
    c.true('V38.1 brim-full 1:1:1 is exactly 776.5 g, all in the jar at rise 1', f.mass_g == BRIM_G and jar_g(f) == BRIM_G
           and overflow_g(f) == 0.0)
    marks = {}
    end, ev, ok = _spill_run(f, [(72.0, COUNTER)], lambda h, x: marks.setdefault(round(h, 4), (jar_g(x), overflow_g(x), x.peak_rise)))
    c.true('V38.1 overflow from the first step', marks[round(1.0 / 60.0, 4)][1] > 0.0, str(marks[round(1.0 / 60.0, 4)]))
    c.within('V38.1 jar_g at 1 h', marks[1.0][0], 670.0, 680.0)
    c.within('V38.1 jar_g at 4 h', marks[4.0][0], 440.0, 447.0)
    c.within('V38.1 jar_g at 24 h', marks[24.0][0], 355.0, 359.0)
    c.within('V38.1 overflow_g at 24 h', marks[24.0][1], 417.0, 422.0)
    c.within('V38.1 peak_rise', marks[24.0][2], 2.17, 2.19)
    c.true('V38.1 mass_g never changes between actions, overflow_g never falls, jar_g never rises', ok)
    c.true('V38.1 rose_over_top fires once, 3 min after the feed (the spill reaches 5 g)', ev == [0.05], str(ev))
    print(f"V38.1 brim-full 1:1:1 (3 x {k3:.3f} g = {f.mass_g} g): jar_g {marks[1.0][0]:.1f} g at 1 h, {marks[4.0][0]:.1f} g "
          f"at 4 h, {marks[24.0][0]:.2f} g at 24 h; overflow {marks[24.0][1]:.2f} g; peak {marks[24.0][2]:.4f}x; "
          f"rose_over_top at {ev} h")

    # 2. The same at feed_u 0 and 1
    for u, want in ((0.0, 358.0), (1.0, 355.6)):
        e, ev2, ok2 = _spill_run(brim[u], [(24.0, COUNTER)])
        c.within(f'V38.2 brim-full u={u}: jar_g at 24 h', jar_g(e), want - 1.0, want + 1.0)
        c.true(f'V38.2 brim-full u={u}: one rose_over_top, 3 min in; jar_g never rises', ev2 == [0.05] and ok2, str(ev2))
        print(f"V38.2 brim-full u={u}: jar_g at 24 h {jar_g(e):.2f} g, peak {e.peak_rise:.4f}x")

    # 3. A spill changes no state: derive() every hour for 48 h equals a small 1:1:1 at the same ratio
    k9 = BRIM_G / 9.0                                   # 86.28 g each, 258.83 g in all: never spills (case 11)
    small = feed(start, k9, {W: k9}, k9, 0.5)
    a, b, same = f, small, True
    for hour in range(49):
        if derive(a, COUNTER) != derive(b, COUNTER) or smells(a, COUNTER) != smells(b, COUNTER) \
                or smell_check(a, COUNTER) != smell_check(b, COUNTER) or abs(a.rise - b.rise) > 1e-12:
            same = False
        a, b = advance(a, 1.0, COUNTER), advance(b, 1.0, COUNTER)
    c.true('V38.3 brim-full vs 3 x 86.28 g: derive(), smells and the smell check identical every hour for 48 h', same)
    c.true('V38.3 the small feed never spills', overflow_g(b) == 0.0)

    # 4. Hooch grams read jar_g
    c.true('V38.4 72 h: hooch 1.0', end.hooch == 1.0)
    c.within('V38.4 72 h: hooch_g on jar_g (not 232.95 g on mass_g)', hooch_g(end), 106.5, 107.5)
    c.true('V38.4 hooch_g is HOOCH_MASS_FRAC x hooch x jar_g exactly', hooch_g(end) == HOOCH_MASS_FRAC * end.hooch * jar_g(end))
    print(f"V38.4 brim-full at 72 h: hooch {end.hooch}, hooch_g {hooch_g(end):.2f} g on jar_g {jar_g(end):.2f} g "
          f"(on mass_g it would be {HOOCH_MASS_FRAC * end.hooch * end.mass_g:.2f} g)")

    # 5. The keep clamp reads jar_g, and the next action makes the loss permanent
    s24 = advance(f, 24.0, COUNTER)
    kept_all = feed(s24, 500.0, {}, 0.0)
    c.true('V38.5 a keep of 500 g after 24 h is clamped to jar_g', kept_all.mass_g == jar_g(s24) and _kept(s24, 500.0) == jar_g(s24),
           f'{kept_all.mass_g} vs {jar_g(s24)}')
    c.within('V38.5 jar_g after 24 h', jar_g(s24), 356.2, 357.3)
    c.true('V38.5 after the action: overflow 0, mass_g = jar_g (the loss is now permanent)',
           overflow_g(kept_all) == 0.0 and jar_g(kept_all) == kept_all.mass_g)
    c.true('V38.5 free_feed_bounds: the keep tops out at jar_g; capacity 776.5 g',
           free_feed_bounds(jar_g(s24)) == dict(kept_min=5.0, kept_max=jar_g(s24), capacity_g=776.5))
    kf = jar_g(s24) * 100.0 / (100.0 + s24.culture_hydration)
    c.true('V38.5 feed strength reads the clamped keep', feed_strength(s24, 500.0, 50.0) == clamp((50.0 / (kf + 50.0)) / P['fresh_full']))
    print(f"V38.5 keep 500 g after 24 h: kept {kept_all.mass_g:.3f} g = jar_g")

    # 6. Fits, or spills under the line: no event
    recs = [_spill_run(feed(start, 50.0, {W: 100.0}, 100.0, u), [(48.0, COUNTER)]) for u in U3]
    c.true('V38.6 50 g + 100 g + 100 g (250 g): no overflow and no event in 48 h',
           all(overflow_g(e) == 0.0 and not evs and okk for e, evs, okk in recs))
    c.within('V38.6 50 g + 100 g + 100 g peak', [e.peak_rise for e, _, _ in recs], 2.34, 2.37)
    near = copy_state(start, mass_g=400.0)
    for tot, n_ev, lo, hi in ((361.0, 0, 3.5, 4.9), (362.0, 1, 5.0, 6.0)):
        e, evs, _ = _spill_run(feed(near, tot / 3.0, {W: tot / 3.0}, tot / 3.0, 0.5), [(48.0, COUNTER)])
        c.within(f'V38.6 1:1:1 of {tot:g} g: spill at 48 h', overflow_g(e), lo, hi)
        c.true(f'V38.6 1:1:1 of {tot:g} g: rose_over_top {n_ev} time(s)', len(evs) == n_ev, str(evs))
        print(f"V38.6 1:1:1 of {tot:g} g: spill {overflow_g(e):.3f} g, rose_over_top at {evs} h")
    print(f"V38.6 50 g + 100 g + 100 g: peak {rng([e.peak_rise for e, _, _ in recs])}x, "
          f"{rng([e.peak_rise * 250.0 for e, _, _ in recs])} g-equivalent, never spills")

    # 7. 50 g + 250 g + 250 g (550 g): spills from about 5.4 h
    starts, totals, evts = [], [], []
    for u in U3:
        n = feed(start, 50.0, {W: 250.0}, 250.0, u)
        starts.append(_first_time(n, 48.0, COUNTER, lambda x: overflow_g(x) > 0.0))
        e, evs, okk = _spill_run(n, [(48.0, COUNTER)])
        totals.append(overflow_g(e))
        evts.append(evs)
        c.true(f'V38.7 550 g u={u}: one rose_over_top; jar_g never rises', len(evs) == 1 and okk, str(evs))
    c.within('V38.7 550 g: overflow starts', starts, 5.25, 5.6, TOL_T)
    c.within('V38.7 550 g: overflow at 48 h', totals, 235.0, 240.0)
    print(f"V38.7 50 g + 250 g + 250 g: overflow starts {rng(starts)} h, rose_over_top at {rng([x[0] for x in evts])} h, "
          f"{rng(totals)} g at 48 h")

    # 8. Brim-full, 1 h at the counter, then the fridge 48 h
    ov1, ov24, ov48, prs, evs8 = [], [], [], [], []
    for u in U3:
        a1, ev_a, ok_a = _spill_run(brim[u], [(1.0, COUNTER)])
        a24, ev_b, ok_b = _spill_run(a1, [(24.0, fr)])
        a48, ev_c, ok_c = _spill_run(a24, [(24.0, fr)])
        ov1.append(overflow_g(a1)); ov24.append(overflow_g(a24)); ov48.append(overflow_g(a48)); prs.append(a48.peak_rise)
        evs8.append(ev_a + ev_b + ev_c)
        c.true(f'V38.8 fridge u={u}: jar_g never rises', ok_a and ok_b and ok_c)
        c.true(f'V38.8 fridge u={u}: one rose_over_top, in the first hour at the counter (3 min)',
               ev_a == [0.05] and not ev_b and not ev_c, str((ev_a, ev_b, ev_c)))
    c.within('V38.8 fridge: overflow at 48 h in the fridge', ov48, 181.0, 187.0)
    c.true('V38.8 fridge: it keeps creeping while the jar cools, and is final by 24 h in the fridge',
           all(a < b for a, b in zip(ov1, ov24)) and all(abs(a - b) < 1e-9 for a, b in zip(ov24, ov48)), str((ov1, ov24, ov48)))
    c.within('V38.8 fridge: peak_rise', prs, 1.30, 1.32)
    print(f"V38.8 brim-full, 1 h counter, fridge: overflow {rng(ov1)} g at 1 h, {rng(ov24)} g at 24 h and {rng(ov48)} g at "
          f"48 h in the fridge, peak {rng(prs)}x")

    # 9. The same, after 24 h in the fridge, back to the counter 12 h: a second rise with no feed
    peaks9, at9, fin9 = [], [], []
    for u in U3:
        a = advance(advance(brim[u], 1.0, COUNTER), 24.0, fr)
        before = overflow_g(a)
        top = [0.0, a.rise]

        def on(h, x, top=top):
            if x.rise > top[1]:
                top[0], top[1] = h, x.rise
        e, evs, okk = _spill_run(a, [(12.0, COUNTER)], on)
        peaks9.append(top[1]); at9.append(top[0]); fin9.append(overflow_g(e))
        c.true(f'V38.9 back to the counter u={u}: the spill grows, jar_g never rises, no second rose_over_top',
               overflow_g(e) > before and okk and not evs, str(evs))
    c.within('V38.9 second peak with no feed', peaks9, 1.72, 1.76)
    c.within('V38.9 second peak, hours after the move', at9, 5.2, 5.4, TOL_T)
    c.within('V38.9 overflow 12 h after the move', fin9, 328.0, 333.0)
    print(f"V38.9 fridge 24 h, then the counter: second peak {rng(peaks9)}x at {rng(at9)} h after the move; overflow "
          f"{rng(fin9)} g. The spill total is final only at the next action")

    # 10. Brim-full at 30 C
    hot = []
    for u in U3:
        e = advance(feed(at_temp(big, 30.0), k3, {W: k3}, k3, u), 24.0, env_at(30.0, 60.0))
        hot.append((jar_g(e), e.peak_rise))
    c.within('V38.10 30 C: jar_g at 24 h', [x[0] for x in hot], 346.0, 350.0)
    c.within('V38.10 30 C: peak_rise', [x[1] for x in hot], 2.22, 2.24)
    print(f"V38.10 brim-full at 30 C: jar_g at 24 h {rng([x[0] for x in hot])} g, peak {rng([x[1] for x in hot])}x")

    # 11. At or under BRIM_G / RISE_MAX, nothing can spill (rise is clamped at 3.0)
    c.within('V38.11 LITTLE_ROOM_G', LITTLE_ROOM_G, 258.83, 258.84)
    c.true('V38.11 little_room: 258.8 g no, 258.9 g yes', not little_room(258.8) and little_room(258.9))
    rye3 = converted(start, 'rye')
    hun = advance(feed_ratio(start), 36.0, COUNTER)
    bad, n_cases = [], 0
    for s0 in (start, rye3, hun):
        for kept in (5.0, 50.0, 150.0):
            for flours in ({W: 1.0}, {'rye': 1.0}, {'rye': 0.5, 'whole_wheat': 0.25, 'spelt': 0.25}):
                for hyd in (40.0, 60.0, 100.0, 200.0):
                    room = 258.8 - kept
                    fl = room / (1.0 + hyd / 100.0)
                    n = feed(s0, kept, {k: fl * w for k, w in flours.items()}, room - fl)
                    for env, hours in ((COUNTER, 48.0), (env_at(30.0), 24.0)):
                        n_cases += 1
                        e, evs, okk = _spill_run(n, [(hours, env)],
                                                 lambda h, x: bad.append((kept, hyd, env.temp_c, h)) if overflow_g(x) != 0.0 else None)
                        if evs:
                            bad.append((kept, hyd, env.temp_c, 'event'))
    c.true(f'V38.11 {n_cases} actions of 258.8 g in all (3 starts, 3 keeps, 3 flour mixes, 40 to 200%): overflow_g exactly 0 '
           f'at every step, no event', not bad, str(bad[:5]))

    # 12. Split invariance (V17): jar_g, overflow_g and the event count are the same however the run is cut
    r = random.Random(38)
    for name, s0, segs in (('brim-full 5 d at the counter', f, [(120.0, COUNTER)]),
                           ('the fridge case', f, [(1.0, COUNTER), (24.0, fr), (95.0, COUNTER)])):
        one, ev_one, _ = _spill_run(s0, segs)
        cut, n_ev = s0, 0
        for hours, env in segs:
            left = int(round(hours * 60))
            while left > 0:
                k = min(left, r.randint(1, 180))
                cut, evs, _ = _spill_run(cut, [(k / 60.0, env)])
                n_ev += len(evs)
                left -= k
        c.true(f'V38.12 {name}: one run equals random splits (jar_g, overflow_g, every field, events)',
               one == cut and jar_g(one) == jar_g(cut) and overflow_g(one) == overflow_g(cut) and len(ev_one) == n_ev == 1)
    print("V38.12 split runs: jar_g, overflow_g and the rose_over_top count identical")


def _v39_starts(start):
    """The start states of spec §23.10's tests and of V39's sweep, all at 22 C."""
    return {
        'MATURE': start,
        'young': copy_state(start, maturity=0.2),
        '36 h unfed': advance(feed_ratio(start), 36.0, COUNTER),
        '120 h unfed': advance(feed_ratio(start), 120.0, COUNTER),
        '14 d fridge': advance(advance(feed_ratio(start), 1.0, COUNTER), 336.0, location('fridge')),
        'crumb 1 d': advance(feed(start, 50.0, {'white_bread': 100.0}, 0.0), 24.0, COUNTER),
        'rye': converted(start, 'rye'),
        'seed': State(temp_c=22.0),
        '3 h into 1:1:1': advance(feed_ratio(start), 3.0, COUNTER),
        'vigor 0.15': copy_state(start, vigor=0.15, vigor_at_feed=0.15),
        'brim': copy_state(start, mass_g=BRIM_G),
    }


def _v39_actions(s):
    """(kept, flours, water) for V39's sweep: ordinary feeds, pinches, no-flour actions, the crumb and its edge, the
    soups, blends and a brim-full feed. The keep is clamped to what is in the jar."""
    W, j, k3 = 'white_bread', jar_g(s), BRIM_G / 3.0
    return {
        '1:1:1': (min(50.0, j), {W: 50.0}, 50.0), '1:10:10': (min(10.0, j), {W: 100.0}, 100.0),
        '1:50:50': (min(2.0, j), {W: 99.0}, 99.0), 'pinch': (j, {W: 2.0}, 2.0),
        '1:0.1': (min(100.0, j), {W: 10.0}, 10.0), '1:0.25': (min(100.0, j), {W: 25.0}, 25.0),
        'water only': (min(100.0, j), {}, 50.0), 'stir only': (j, {}, 0.0), 'pour-out': (min(60.0, j), {}, 0.0),
        'crumb': (min(50.0, j), {W: 100.0}, 0.0), 'crumb + 12 g': (min(50.0, j), {W: 100.0}, 12.0),
        'crumb + 13 g': (min(50.0, j), {W: 100.0}, 13.0), 'crumb + 14 g': (min(50.0, j), {W: 100.0}, 14.0),
        '1:1 at 33%': (min(20.0, j), {W: 20.0}, 0.0), '1:1 at 300%': (min(20.0, j), {W: 20.0}, 80.0),
        '1:1 at 567%': (min(20.0, j), {W: 20.0}, 160.0), 'soup 1000%': (min(40.0, j), {}, 120.0),
        'rye 1:1:1': (min(50.0, j), {'rye': 50.0}, 50.0),
        'mix 1:1:1': (min(50.0, j), {'rye': 25.0, 'whole_wheat': 15.0, W: 10.0}, 50.0),
        'all water': (0.001, {}, 199.999), 'brim 1:1:1': (min(k3, j), {W: k3}, k3),
    }


def _v39(c, base):
    """Spec §23.10 V39: the reference forecast's early exit returns exactly what the full 48 h run returns. The 17
    tests of §23.10 (exit step and value for each draw), a sweep of 11 starts x 21 actions x 3 draws, and the two
    bounds checked at every step of the sweep's full runs."""
    start = at_temp(base, 22.0)
    st = _v39_starts(start)
    FLOOR = AT_PEAK_RISE_MIN - EXIT_MARGIN

    def both(s0, kept, flours, water, u):
        after = feed(s0, kept, flours, water, u)
        return after, reference_at_peak_s(after, True), reference_at_peak_s(after, False)

    # The 17 tests: (start, action, expected value per draw, expected exit step per draw; None = the exit never fires)
    rows = [
        (1, 'MATURE', (50.0, {'white_bread': 100.0}, 0.0), (-1, -1, -1), (0, 0, 0)),
        (2, 'MATURE', (50.0, {'white_bread': 100.0}, 12.0), (-1, -1, -1), (0, 0, 0)),
        (3, 'MATURE', (50.0, {'white_bread': 100.0}, 13.0), (-1, -1, -1), (0, 0, 0)),
        (4, 'MATURE', (150.0, {'white_bread': 2.0}, 2.0), (-1, -1, -1), (0, 0, 0)),
        (5, '36 h unfed', (150.0, {'white_bread': 2.0}, 2.0), (-1, -1, -1), (0, 0, 0)),
        (6, 'MATURE', (150.0, {}, 0.0), (-1, -1, -1), (0, 0, 0)),
        (7, 'MATURE', (100.0, {}, 50.0), (-1, -1, -1), (0, 0, 0)),
        (8, 'MATURE', (20.0, {'white_bread': 20.0}, 160.0), (-1, -1, -1), (0, 0, 0)),
        (9, 'MATURE', (0.001, {}, 199.999), (-1, -1, -1), (0, 0, 0)),
        (10, 'vigor 0.15', (100.0, {'white_bread': 10.0}, 10.0), (-1, -1, -1), (140, 140, 140)),
        (11, 'rye', (20.0, {'white_bread': 20.0}, 0.0), (-1, -1, -1), (1478, 1465, 1453)),
        (12, 'MATURE', (50.0, {'white_bread': 50.0}, 50.0), (22380, 21960, 21600), (None, None, None)),
        (13, 'MATURE', (10.0, {'white_bread': 100.0}, 100.0), (49200, 47640, 46200), (None, None, None)),
        (14, 'MATURE', (100.0, {'white_bread': 10.0}, 10.0), (5280, 5280, 5220), (None, None, None)),
        (15, '14 d fridge', (50.0, {'white_bread': 100.0}, 14.0), (-1, 171120, 167220), (None, None, None)),
        (16, '120 h unfed', (50.0, {'white_bread': 100.0}, 14.0), (-1, -1, -1), (None, None, None)),
    ]
    for n, sname, (kept, flours, water), values, exits in rows:
        got = []
        for u, want, ex in zip(U3, values, exits):
            after, (v_on, n_on), (v_off, n_off) = both(st[sname], kept, flours, water, u)
            got.append((v_on, n_on))
            c.true(f'V39.{n} {sname} {kept:g}+{sum(flours.values()):g}+{water:g} u={u}: the same value with and without '
                   f'the exit ({want})', v_on == v_off == want, f'{v_on} {v_off}')
            if ex is None:
                c.true(f'V39.{n} u={u}: the exit never fires (same steps)', n_on == n_off, f'{n_on} {n_off}')
            else:
                c.true(f'V39.{n} u={u}: the exit fires at step {ex}', n_on == ex and n_off == REF_HORIZON_STEPS, f'{n_on}')
        print(f"V39.{n} {sname}, {kept:g} + {sum(flours.values()):g} + {water:g}: {[g[0] for g in got]}, steps "
              f"{[g[1] for g in got]}")
    a3 = feed(start, 50.0, {'white_bread': 100.0}, 13.0)
    phi3, m3 = rise_bounds(copy_state(a3, temp_c=22.0), *early_exit_bounds(a3))
    c.true('V39.3 the 13 g crumb exits by M only (Phi 1.3159, M 1.1338)', phi3 > FLOOR and m3 <= FLOOR
           and abs(phi3 - 1.3159) < 1e-4 and abs(m3 - 1.1338) < 1e-4, f'{phi3} {m3}')
    a4 = feed(start, 150.0, {'white_bread': 2.0}, 2.0)
    phi4, m4 = rise_bounds(copy_state(a4, temp_c=22.0), *early_exit_bounds(a4))
    c.true('V39.4 the pinch exits by Phi only (Phi 1.0731)', phi4 <= FLOOR and m4 > FLOOR and abs(phi4 - 1.0731) < 1e-4,
           f'{phi4} {m4}')
    cb = early_exit_bounds(feed(start, 50.0, {'white_bread': 100.0}, 0.0))
    c.true('V39.1 the crumb: C = K = 0', cb == (0.0, 0.0), str(cb))
    v17 = reference_at_peak_s(copy_state(start, moldy=True), True), reference_at_peak_s(copy_state(start, moldy=True), False)
    c.true('V39.17 moldy: -1 before the loop', v17 == ((-1, 0), (-1, 0)), str(v17))

    # The sweep, with both bounds audited at every step of every full run
    audit = dict(phi_up=0.0, over_m=-1.0)

    def watch(i, s, cc, kk, last=[None, 9.0]):
        phi, m = rise_bounds(s, cc, kk)
        if i == 0:
            last[0], last[1] = None, 9.0
        if last[0] is not None:
            audit['phi_up'] = max(audit['phi_up'], phi - last[0])
        audit['over_m'] = max(audit['over_m'], s.rise - last[1])
        last[0], last[1] = phi, min(last[1], m)
    n_cases = n_neg = full_steps = exit_steps = 0
    bad = []
    for sname, s0 in st.items():
        for aname, (kept, flours, water) in _v39_actions(s0).items():
            for u in U3:
                after = feed(s0, kept, flours, water, u)
                v_on, n_on = reference_at_peak_s(after, True)
                v_off, n_off = reference_at_peak_s(after, False, watch)
                n_cases += 1
                if v_on != v_off:
                    bad.append((sname, aname, u, v_on, v_off))
                if v_off == -1:
                    n_neg += 1
                    full_steps += n_off
                    exit_steps += n_on
                elif n_on != n_off:
                    bad.append((sname, aname, u, 'steps', n_on, n_off))
    c.true(f'V39 sweep: {n_cases} cases (11 starts x 21 actions x 3 draws), the same value with and without the exit, '
           f'and the same steps whenever a time is returned', not bad, str(bad[:3]))
    c.true('V39 sweep: Phi never rises by more than float rounding (1e-12), and rise never passes an earlier M',
           audit['phi_up'] <= 1e-12 and audit['over_m'] <= 1e-12, str(audit))
    c.true('V39 sweep: the exit cuts the -1 runs to under a tenth of their steps', exit_steps * 10 < full_steps,
           f'{exit_steps} of {full_steps}')
    print(f"V39 sweep: {n_cases} cases, {n_neg} return -1; their full runs take {full_steps} steps, {exit_steps} with "
          f"the exit. Largest Phi rise in a step {audit['phi_up']:.1e}, largest rise above an earlier M {audit['over_m']:.1e}")


def calibration():
    base = mature()
    print("== Calibration (spec §15), feed_u 0.5")
    for T in (24, 22):
        row = []
        for ratio, kept in (((1, 1, 1), 50), ((1, 2, 2), 10), ((1, 4, 4), 10), ((1, 5, 5), 10), ((1, 10, 10), 10), ((1, 50, 50), 2)):
            rec = trace(feed_ratio(at_temp(base, T), ratio, kept=kept), 30.0, env_at(T))
            row.append(f"{ratio[1]}:{rec['peak'][0]:.2f}h/{rec['peak'][1]:.2f}x")
        print(f"ratios at {T} C: " + '  '.join(row))
    row = []
    for T in (18, 20, 22, 24, 28, 32, 35):
        rec = trace(feed_ratio(at_temp(base, T)), 30.0, env_at(T))
        row.append(f"{T}:{rec['peak'][0]:.2f}h")
    print("1:1:1 by temperature: " + '  '.join(row))
    first, marks, _ = state_times(feed_ratio(base), 48.0, COUNTER)
    print(f"1:1:1 at 22 C: hungry {first['hungry']:.1f} h, hooch visible {marks['hooch>=0.1']:.1f} h")
    f = advance(feed_ratio(base), 1.0, COUNTER)
    food_out = None; hooch_on = None; fr = location('fridge')
    for d in range(1, 15):
        f = advance(f, 24.0, fr)
        if food_out is None and f.food < 0.1:
            food_out = d
        if hooch_on is None and f.hooch >= 0.1:
            hooch_on = d
    print(f"fed then fridge: food out by day {food_out}, hooch visible by day {hooch_on}, vigor at 14 d {f.vigor:.2f}")
    for loc, cover, rh in (('counter', 'loose_lid', None), ('counter', 'cloth', None), ('counter', 'tight_lid', None),
                           ('warm_spot', 'loose_lid', None), ('warm_spot', 'cloth', None),
                           ('window_sill', 'loose_lid', None), ('proofing_box', 'loose_lid', None)):
        env = location(loc, cover)
        first, marks, _ = state_times(feed_ratio(at_temp(base, env.temp_c)), 14 * 24.0, env)
        print(f"neglect {loc} {cover}: dormant {first['dormant'] / 24:.2f} d, watch {marks['watch'] / 24:.2f} d, "
              f"unhealthy {first['unhealthy'] / 24:.2f} d, moldy {first['moldy'] / 24:.2f} d, "
              f"gap {first['moldy'] - first['unhealthy']:.1f} h")
    env = Env(35.0, 30.0, 'cloth')
    first, _, _ = state_times(feed_ratio(at_temp(base, 35.0)), 14 * 24.0, env)
    print(f"neglect 35 C cloth 30% RH: unhealthy {first['unhealthy'] / 24:.2f} d, moldy {first['moldy'] / 24:.2f} d, "
          f"gap {first['moldy'] - first['unhealthy']:.1f} h")
    ref = cycles(base, 1, COUNTER)[0]
    print(f"steady reference cycle: {ref}")
    for away in (24, 72, 120):
        s = advance(feed_ratio(base), float(away), COUNTER)
        print(f"away {away} h, then feeds every 12 h: " + ' | '.join(cycles(s, 3, COUNTER)))
    f = advance(feed_ratio(base), 1.0, COUNTER); f = advance(f, 14 * 24.0, location('fridge'))
    print("fridge 14 d, then feeds every 24 h (first cycle needs over 12 h): " + ' | '.join(cycles(f, 3, COUNTER, every_h=24.0)))


# ------------------------------------------------------------------ golden traces (qa-engineer DIFF-01)
def _feed(t_h, kept=50.0, flour='white_bread', flour_g=50.0, water_g=50.0, u=0.5, stir_in=False, flours=None):
    """flours, when given, replaces {flour: flour_g}; {} is an action with no flour (§22.2)."""
    return {'t_h': t_h, 'kind': 'feed', 'kept_g': kept, 'flours': {flour: flour_g} if flours is None else flours,
            'water_g': water_g, 'feed_u': u, 'stir_in': stir_in}


def _env(t_h, temp_c, rh=50.0, cover='loose_lid', container='classic_jar'):
    return {'t_h': t_h, 'kind': 'env', 'temp_c': temp_c, 'rh': rh, 'cover': cover, 'container': container}


def _ws(t_h):  # 1:5:5 with 10 g kept
    return _feed(t_h, kept=10.0, u=(t_h * 0.0731) % 1.0)


SCHEDULES = [
    ('T01', 'Build the MATURE fixture from the seed state', 'seed', 12, [_feed(0)]),
    ('T02', '1:1:1 at the counter, 48 h', 'mature', 48, [_feed(0)]),
    ('T03', '1:1:1 at 24 C, feed_u 0, 48 h', 'mature', 48, [_env(0, 24.0), _feed(0, u=0.0)]),
    ('T04', '1:1:1 at 28 C, feed_u 1, 48 h', 'mature', 48, [_env(0, 28.0), _feed(0, u=1.0)]),
    ('T05', '1:5:5 (10 g kept) at the counter, 48 h', 'mature', 48, [_feed(0, kept=10.0, u=0.3)]),
    ('T06', '1:10:10 (10 g kept) at 24 C, 48 h', 'mature', 48,
     [_env(0, 24.0), _feed(0, kept=10.0, flour_g=100.0, water_g=100.0, u=0.7)]),
    ('T07', 'Rye: 4 feeds 12 h apart, 84 h', 'mature', 84,
     [_feed(12 * i, flour='rye', u=u) for i, u in enumerate((0.1, 0.4, 0.6, 0.9))]),
    ('T08', 'Whole wheat at 60%: 4 feeds 12 h apart, 84 h', 'mature', 84,
     [_feed(12 * i, flour='whole_wheat', water_g=30.0, u=0.25 * i) for i in range(4)]),
    ('T09', 'Spelt at 125%: 4 feeds 12 h apart, 84 h', 'mature', 84,
     [_feed(12 * i, flour='spelt', water_g=62.5, u=0.2 + 0.2 * i) for i in range(4)]),
    ('T10', 'Neglect at the counter, loose lid, 14 d', 'mature', 336, [_feed(0)]),
    ('T11', 'Neglect at warm_spot under cloth, 14 d', 'mature', 336, [_env(0, 26.0, 40.0, 'cloth'), _feed(0)]),
    ('T12', 'Neglect at 35 C, cloth, 30% RH, wide-mouth jar, 10 d', 'mature', 240,
     [_env(0, 35.0, 30.0, 'cloth', 'wide_mouth_jar'), _feed(0)]),
    ('T13', 'Feed, 1 h out, 14 d fridge, back out and fed, 48 h more', 'mature', 385,
     [_feed(0), _env(1, 4.0, 70.0), _env(337, 22.0, 50.0), _feed(337, u=0.6)]),
    ('T14', 'Feed, 1 h out, 14 d fridge, then 10 d unfed at the counter', 'mature', 577,
     [_feed(0), _env(1, 4.0, 70.0), _env(337, 22.0, 50.0)]),
    ('T15', '12 feeds 10 minutes apart, then 48 h', 'mature', 50,
     [_feed(i / 6.0, u=(i * 0.137) % 1.0) for i in range(12)]),
    ('T16', 'Once a day 1:1:1 at the counter, 14 d', 'mature', 336,
     [_feed(24 * i, u=(i * 0.37) % 1.0) for i in range(14)]),
    ('T17', 'Twice a day 1:5:5 on the window sill, 7 d', 'mature', 168,
     [_env(0, 18.0, 55.0)] + [_ws(12 * i) for i in range(14)]),
    ('T18', 'Neglect 120 h (unhealthy), then 4 feeds 12 h apart', 'mature', 180,
     [_feed(0)] + [_feed(120 + 12 * i, u=0.5) for i in range(4)]),
    ('T19', 'Hunger 36 h, then a stir-in feed, 36 h more', 'mature', 72, [_feed(0), _feed(36, stir_in=True)]),
    ('T20', 'Moves: warm_spot at 2 h, fridge at 4 h, counter at 10 h, proofing box 30 C at 30 h', 'mature', 60,
     [_feed(0), _env(2, 26.0, 40.0), _env(4, 4.0, 70.0), _env(10, 22.0, 50.0), _env(30, 30.0, 60.0)]),
    ('T21', 'Young starter (maturity 0.2), 1:2:2 twice a day, 6 d', 'young', 144,
     [_feed(12 * i, kept=20.0, flour_g=40.0, water_g=40.0, u=(0.15 + i * 0.29) % 1.0) for i in range(12)]),
    ('T22', 'Neglect to mold, then a refused feed at 300 h', 'mature', 336, [_feed(0), _feed(300)]),
    ('T23', 'Domain edge: 40 C, 20% RH, cloth, 5 d', 'mature', 120, [_env(0, 40.0, 20.0, 'cloth'), _feed(0)]),
    ('T24', 'Domain edge: 0 C, 80% RH, fed, 5 d', 'mature', 120, [_env(0, 0.0, 80.0), _feed(0)]),
    ('T25', 'Hand feed at the 200 g total (spec §21.4): keep 5 g + 97 g + 98 g (flour at its cap), '
            'then at 24 h keep 100 g + 50 g + 50 g (keep at its max, flour at its min), 48 h', 'mature', 48,
     [_feed(0, kept=5.0, flour_g=97.0, water_g=98.0, u=0.35), _feed(24, kept=100.0, flour_g=50.0, water_g=50.0, u=0.8)]),
    ('T26', 'Hand feed at the 50 g total (spec §21.4): keep 25 g + 13 g + 12 g (flour near its min), '
            'then at 24 h keep 10 g + 20 g + 20 g, 48 h', 'mature', 48,
     [_feed(0, kept=25.0, flour_g=13.0, water_g=12.0, u=0.6), _feed(24, kept=10.0, flour_g=20.0, water_g=20.0, u=0.15)]),
    ('T27', 'Free feeds at the ratio edges (spec §22): keep 160 g + 16 g + 16 g (1:0.1), then at 24 h keep 2 g + '
            '99 g + 99 g (1:50), 72 h', 'mature', 72,
     [_feed(0, kept=160.0, flour_g=16.0, water_g=16.0, u=0.45), _feed(24, kept=2.0, flour_g=99.0, water_g=99.0, u=0.9)]),
    ('T28', 'Flour only: keep 50 g + 100 g flour (20%), a dry crumb at the counter until it molds, 10 d', 'mature', 240,
     [_feed(0, flour_g=100.0, water_g=0.0, u=0.55)]),
    ('T29', 'Flour-only crumb 24 h, then water only (keep 100 g + 80 g water), then 1:1:1 at 36 h and 48 h, 72 h',
     'mature', 72,
     [_feed(0, flour_g=100.0, water_g=0.0, u=0.2), _feed(24, kept=100.0, flours={}, water_g=80.0, u=0.99),
      _feed(36, u=0.65), _feed(48, u=0.05)]),
    ('T30', 'No-flour actions on a 1:1:1 feed: a stir at 3 h, water (keep 100 g + 50 g) at 6 h, a pour-out to 60 g '
            'at 9 h, a pinch (60 g + 2 g + 2 g) at 36 h, water to about 400% (keep 40 g + 120 g) at 60 h, 84 h', 'mature', 84,
     [_feed(0, u=0.3), _feed(3, kept=150.0, flours={}, water_g=0.0, u=0.7), _feed(6, kept=100.0, flours={}, water_g=50.0),
      _feed(9, kept=60.0, flours={}, water_g=0.0), _feed(36, kept=60.0, flour_g=2.0, water_g=2.0, u=0.8),
      _feed(60, kept=40.0, flours={}, water_g=120.0)]),
    ('T31', 'Blends and wide hydration: keep 50 g + rye 25 g, whole wheat 15 g, white 10 g + 50 g water; at 12 h '
            'keep 30 g + 30 g white + 120 g water (about 300%); at 36 h keep 20 g + 60 g spelt + 20 g water; 60 h',
     'mature', 60,
     [_feed(0, flours={'rye': 25.0, 'whole_wheat': 15.0, 'white_bread': 10.0}, u=0.15),
      _feed(12, kept=30.0, flour_g=30.0, water_g=120.0, u=0.5),
      _feed(36, kept=20.0, flour='spelt', flour_g=60.0, water_g=20.0, u=0.85)]),
]


def _snapshot(t_h, s, env):
    st, ph, cause = derive(s, env)
    row = {'t_h': t_h}
    row.update({k: (dict(v) if isinstance(v, dict) else v) for k, v in vars(s).items()})
    row.update({'state': st, 'rise_phase': ph, 'dormant_cause': cause})
    return row


def run_schedule(start, end_h, events):
    """Rows every whole hour, taken after that minute's events and before that minute's step."""
    if start == 'seed':
        s = State(temp_c=22.0)
    else:
        s = mature()
        if start == 'young':
            s = copy_state(s, maturity=0.2)
    env = Env(22.0, 50.0)
    by_minute = {}
    for e in events:
        by_minute.setdefault(int(round(e['t_h'] * 60.0)), []).append(e)
    rows = []
    for k in range(int(round(end_h * 60.0)) + 1):
        for e in by_minute.get(k, []):
            if e['kind'] == 'env':
                env = Env(e['temp_c'], e['rh'], e['cover'], e['container'])
            else:
                s = feed(s, e['kept_g'], e['flours'], e['water_g'], e['feed_u'], e['stir_in'])
        if k % 60 == 0:
            rows.append(_snapshot(k / 60.0, s, env))
        if k < int(round(end_h * 60.0)):
            s = step(s, env)
    return rows


def write_traces(outdir):
    import json
    import os
    os.makedirs(outdir, exist_ok=True)
    manifest = {'spec': 'starter-simulation-spec.md v1.4', 'dt_s': P['dt_s'],
                'row_rule': 'every whole hour, after that minute\'s events, before that minute\'s step',
                'start_states': {'seed': 'State() defaults, temp_c 22',
                                 'mature': 'mature(): seed fed 50 g + 50 g white_bread + 50 g water, 12 h at the counter',
                                 'young': 'mature() with maturity set to 0.2'},
                'initial_env': 'counter: 22 C, 50% RH, loose_lid, classic_jar',
                'params': P, 'free': FREE, 'flours': FLOURS, 'cover_dry': COVER_DRY, 'container_dry': CONTAINER_DRY,
                'traces': []}
    total = 0
    for tid, desc, start, end_h, events in SCHEDULES:
        rows = run_schedule(start, end_h, events)
        total += len(rows)
        name = f"{tid}.json"
        with open(os.path.join(outdir, name), 'w') as fh:
            json.dump({'id': tid, 'description': desc, 'start': start, 'end_h': end_h, 'events': events,
                       'rows': rows}, fh, indent=1)
        manifest['traces'].append({'id': tid, 'file': name, 'description': desc, 'rows': len(rows),
                                   'final_state': rows[-1]['state']})
        print(f"{tid}: {len(rows)} rows, final state {rows[-1]['state']}  ({desc})")
    with open(os.path.join(outdir, 'manifest.json'), 'w') as fh:
        json.dump(manifest, fh, indent=1)
    print(f"wrote {len(SCHEDULES)} traces, {total} rows, to {outdir}")


# ------------------------------------------------------------------ cap sweep (qa-engineer HF-01, spec §21.4)
CAPS_DOMAIN = dict(jar_g=(1.0, 210.0), kept=(0.0, 250.0), flour=(0.0, 300.0), water=(0.0, 400.0))


def _caps_inputs(seed, count):
    """Seeded inputs: 40% drawn inside the bounds, 40% across the whole domain, 20% on or next to a bound.
    Half of the first two groups are whole grams (what the scale shows), half fractional."""
    r = random.Random(seed)
    d = CAPS_DOMAIN
    out = []
    for _ in range(count):
        u = r.random()
        whole = r.random() < 0.5
        if u < 0.4:
            jar = d['jar_g'][0] + r.random() * (d['jar_g'][1] - d['jar_g'][0])
            k_lo, k_hi = min(HAND['kept_min'], jar), min(HAND['kept_max'], jar)
            k = k_lo + r.random() * (k_hi - k_lo)
            f_lo = max(HAND['flour_min'], HAND['flour_per_kept_min'] * k)
            f = f_lo + r.random() * ((HAND['total_max'] - k) / 2.0 - f_lo)
            w_lo, w_hi = f * HAND['hyd_min'] / 100.0, min(f * HAND['hyd_max'] / 100.0, HAND['total_max'] - k - f)
            w = w_lo + r.random() * (w_hi - w_lo)
            vals = dict(jar_g=jar, kept=k, flour=f, water=w)
            if whole:   # rounding can step just past a bound; the cap then moves it back
                vals = {key: float(round(v)) for key, v in vals.items()}
                vals['jar_g'] = max(d['jar_g'][0], vals['jar_g'])
        elif u < 0.8:
            vals = {}
            for key, (lo, hi) in d.items():
                v = lo + r.random() * (hi - lo)
                vals[key] = float(math.floor(v)) if whole else v
            vals['jar_g'] = max(d['jar_g'][0], vals['jar_g'])
        else:
            jar = 1.0 + math.floor(r.random() * 210.0)
            k = r.choice([jar, jar - 1.0, 4.0, 5.0, 6.0, 99.0, 100.0, 101.0, 0.0])
            kc = clamp(k, min(HAND['kept_min'], jar), min(HAND['kept_max'], jar))
            f_lo = max(HAND['flour_min'], HAND['flour_per_kept_min'] * kc)
            f_hi = (HAND['total_max'] - kc) / 2.0
            f = r.choice([f_lo, f_lo - 1.0, f_lo + 1.0, f_hi, f_hi - 1.0, f_hi + 1.0, 0.0])
            fc = clamp(f, f_lo, f_hi)
            w = r.choice([fc * HAND['hyd_min'] / 100.0, fc * HAND['hyd_max'] / 100.0, HAND['total_max'] - kc - fc,
                          fc, 0.0, fc * HAND['hyd_max'] / 100.0 + 1.0])
            vals = dict(jar_g=jar, kept=max(0.0, k), flour=max(0.0, f), water=max(0.0, w))
        out.append(vals)
    return out


def caps(inputs):
    """cap_hand_feed and hand_feed_notes over each input, plus self-checks. Returns (cases, problems)."""
    h = HAND
    cases, problems = [], []
    for i, x in enumerate(inputs):
        jar, k0, f0, w0 = (float(x[key]) for key in ('jar_g', 'kept', 'flour', 'water'))
        if jar < CAPS_DOMAIN['jar_g'][0]:
            problems.append(f"case {i}: jar_g {jar} is under {CAPS_DOMAIN['jar_g'][0]} g, outside the sweep's domain")
            continue
        k, f, w = cap_hand_feed(jar, k0, f0, w0)
        notes = hand_feed_notes(k, f, w)
        e = 1e-9
        ok = (min(h['kept_min'], jar) - e <= k <= min(h['kept_max'], jar) + e
              and max(h['flour_min'], h['flour_per_kept_min'] * k) - e <= f <= (h['total_max'] - k) / 2.0 + e
              and f * h['hyd_min'] / 100.0 - e <= w <= f * h['hyd_max'] / 100.0 + e
              and k + f + w <= h['total_max'] + e
              and cap_hand_feed(jar, k, f, w) == (k, f, w))
        if not ok:
            problems.append(f"case {i}: {x} -> {(k, f, w)} breaks a §21.4 bound or is not a fixed point")
        cases.append({'jar_g': jar, 'kept': k0, 'flour': f0, 'water': w0,
                      'out': {'kept': k, 'flour': f, 'water': w}, 'notes': notes})
    return cases, problems


def caps_main(argv):
    import argparse
    import json
    ap = argparse.ArgumentParser(prog='sim.py caps', description='cap_hand_feed sweep for HF-01 (spec §21.4)')
    src = ap.add_mutually_exclusive_group(required=True)
    src.add_argument('--seed', type=int, help='seeded random inputs (use with --count)')
    src.add_argument('--in', dest='infile', help='JSON: a list of {jar_g, kept, flour, water}, or {"cases": [...]}')
    ap.add_argument('--count', type=int, default=10000)
    ap.add_argument('--out', help='write the JSON here instead of stdout')
    a = ap.parse_args(argv)
    if a.infile:
        with open(a.infile) as fh:
            data = json.load(fh)
        inputs = data['cases'] if isinstance(data, dict) else data
    else:
        inputs = _caps_inputs(a.seed, a.count)
    cases, problems = caps(inputs)
    doc = {'tool': 'sim.py caps', 'spec': 'starter-simulation-spec.md v1.2 §21.4', 'seed': a.seed,
           'source': a.infile, 'count': len(cases), 'hand': HAND, 'domain': CAPS_DOMAIN,
           'notes_on': 'the capped grams', 'cases': cases}
    text = json.dumps(doc, indent=1)
    if a.out:
        with open(a.out, 'w') as fh:
            fh.write(text + '\n')
    else:
        print(text)
    for p in problems:
        print('FAIL ' + p, file=sys.stderr)
    print(f"caps: {len(cases)} cases, {len(problems)} problems", file=sys.stderr)
    return 1 if problems else 0


if __name__ == '__main__':
    what = sys.argv[1] if len(sys.argv) > 1 else 'all'
    if what == 'caps':
        sys.exit(caps_main(sys.argv[2:]))
    failed = 0
    if what in ('vectors', 'all'):
        failed = vectors()
    if what in ('calibration', 'all'):
        calibration()
    if what == 'trace':
        if len(sys.argv) < 3:
            sys.exit("usage: python3 -I sim.py trace OUTDIR")
        write_traces(sys.argv[2])
    sys.exit(1 if failed else 0)
