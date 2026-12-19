"""QA's reference table for 6D's soft notes and the jar's hydration (test-plan AC-42.4, AC-42.25, §3C.10).

Reads the reference model by path (tools/sim-reference/sim.py, spec v1.3 §22) and writes, for a fixed set of
states and feeds, what sim.py says:
- `notes`: usual_notes(), the soft notes in display order (small_feed or big_feed, then dry, stiff or runny);
- `hyd`: jar_hydration(), the culture_hydration feed() stores, which the live line shows;
- `dry`: dry_factor() of the fed state, which the sim's `dormant` cause `dry` and the crumb look read.
tests/lint/test_lint_free_feed_vs_sim.gd checks FeedLimits.notes(), JarDraft's hydration (through Sim.feed())
and Sim.dry_factor() against every row. tests/run.sh's golden-fresh lint regenerates the table and fails when it
differs from the committed one, so a sim.py change can't leave it stale.

Usage: python3 -I tools/qa/free_feed_ref.py OUT.json
Deterministic: the same sim.py gives the same bytes. Python standard library only.
"""

import importlib.util
import json
import os
import random
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
SIM_PATH = os.path.join(HERE, '..', 'sim-reference', 'sim.py')
SEED = 20261218
CASES = 1600

# Spec §22's range: jars from under the scrape to over the capacity, culture hydration from a crumb to a soup.
MASSES = [3.0, 6.0, 12.0, 50.0, 150.0, 182.0]
CULTURE = [20.0, 33.0, 45.0, 60.0, 100.0, 125.0, 250.0, 600.0, 1000.0]
MIXES = [
    {'white_bread': 1.0},
    {'rye': 1.0},
    {'whole_wheat': 0.7, 'white_bread': 0.3},
    {'white_bread': 0.5, 'whole_wheat': 0.2, 'rye': 0.2, 'spelt': 0.1},
]
HOOCH = [0.0, 0.6]
FLOURS = ['white_bread', 'whole_wheat', 'rye', 'spelt']
# Edge feeds on a 50 g white starter at 100% (kept 25 g flour + 25 g water): 1:1, 1:10, 125%, 60%, just under
# 1:1, over 1:10 and stiff, and V37's crumb (50 g + 100 g flour, 20%).
EDGES = [
    (50.0, {'white_bread': 50.0}, 50.0),
    (10.0, {'white_bread': 100.0}, 90.0),
    (50.0, {'white_bread': 40.0}, 56.25),
    (50.0, {'white_bread': 55.0}, 23.0),
    (50.0, {'white_bread': 49.99}, 50.0),
    (10.0, {'white_bread': 120.0}, 60.0),
    (50.0, {'white_bread': 100.0}, 0.0),
]
# Stored fields, as StarterState.to_dict() and the golden traces name them (data-models §2).
STORED = ['food', 'food_at_feed', 'yeast', 'lab', 'acid', 'rise', 'peak_rise', 'peak_rate', 'hooch', 'dryness',
          'vigor', 'vigor_at_feed', 'maturity', 'starved_h', 'mold_risk', 'moldy', 'temp_c', 'since_feed_s',
          'mass_g', 'culture_hydration', 'flour_mix', 'feed_u', 'feed_jitter']


def load_sim():
    spec = importlib.util.spec_from_file_location('qa_sim_reference', SIM_PATH)
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


def state_dict(s):
    d = {}
    for f in STORED:
        v = getattr(s, f)
        d[f] = dict(v) if isinstance(v, dict) else v
    return d


def feeds_for(rng, kept_max):
    """A few feeds a player could make on this jar: any keep, any flours (blends too), any water, or none."""
    out = []
    keeps = [kept_max, kept_max * 0.5, min(5.0, kept_max), 0.5 if kept_max > 0.5 else kept_max]
    for _ in range(6):
        kept = rng.choice(keeps) if rng.random() < 0.6 else round(rng.uniform(0.001, kept_max), 3)
        pick = rng.random()
        flours = {}
        if pick < 0.15:
            flours = {}
        elif pick < 0.65:
            flours = {rng.choice(FLOURS): round(kept * rng.choice([0.3, 0.9, 1.0, 1.5, 4.0, 10.0, 12.0]), 3)}
        else:
            for f in rng.sample(FLOURS, rng.choice([2, 3, 4])):
                flours[f] = round(rng.uniform(0.5, 60.0), 3)
        flour = sum(flours.values())
        if rng.random() < 0.2:
            water = 0.0
        elif flour > 0.0:
            water = round(flour * rng.choice([0.2, 0.5, 0.55, 0.6, 1.0, 1.25, 1.3, 3.0, 10.0]), 3)
        else:
            water = round(rng.uniform(0.0, 60.0), 3)
        if kept + flour + water > max(200.0, kept_max):
            continue
        out.append((kept, flours, water))
    return out


def build():
    sim = load_sim()
    rng = random.Random(SEED)
    base = sim.mature()
    states = []
    cases = []
    for mass in MASSES:
        for hyd in CULTURE:
            for mix in MIXES:
                for hooch in HOOCH:
                    s = sim.copy_state(base, mass_g=mass, culture_hydration=hyd, hooch=hooch)
                    s.flour_mix = dict(mix)
                    states.append(state_dict(s))
    def add(i, kept, flours, water, stir_in):
        sd = states[i]
        s = sim.copy_state(base, **{k: v for k, v in sd.items() if k != 'flour_mix'})
        s.flour_mix = dict(sd['flour_mix'])
        fed = sim.feed(s, kept, flours, water, 0.5, stir_in)
        cases.append({
            'state': i, 'kept_g': kept, 'flours': flours, 'water_g': water, 'stir_in': stir_in,
            'notes': sim.usual_notes(s, kept, flours, water, stir_in),
            'hyd': sim.jar_hydration(s, kept, flours, water, stir_in),
            'dry': sim.dry_factor(fed),
        })

    # The usual range's edges, both inclusive (spec §22.7, BT-28, AC-42.25), on a 50 g white starter at 100%.
    home = ((MASSES.index(50.0) * len(CULTURE) + CULTURE.index(100.0)) * len(MIXES) + 0) * len(HOOCH) + 0
    for kept, flours, water in EDGES:
        add(home, kept, flours, water, False)
    order = list(range(len(states)))
    while len(cases) < CASES:
        rng.shuffle(order)
        for i in order:
            if len(cases) >= CASES:
                break
            sd = states[i]
            choices = [False, True] if sd['hooch'] >= 0.1 else [False]
            for kept, flours, water in feeds_for(rng, sd['mass_g']):
                add(i, kept, flours, water, rng.choice(choices))
                if len(cases) >= CASES:
                    break
    return {
        'tool': 'tools/qa/free_feed_ref.py',
        'spec': 'starter-simulation-spec.md v1.3 §22.1, §22.4, §22.7',
        'seed': SEED,
        'free': sim.FREE,
        'states': states,
        'cases': cases,
    }


def main(argv):
    if len(argv) != 1:
        print('usage: python3 -I tools/qa/free_feed_ref.py OUT.json', file=sys.stderr)
        return 2
    doc = build()
    with open(argv[0], 'w') as fh:
        fh.write(json.dumps(doc, indent=0, sort_keys=True) + '\n')
    notes = sum(1 for c in doc['cases'] if c['notes'])
    print(f"free_feed_ref: {len(doc['states'])} states, {len(doc['cases'])} cases, {notes} with notes")
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
