"""6D "Free feeding" (D-115, D-116; docs/audio-direction.md section 11): starter_pour, flour_pour,
bag_tip_white_bread, bag_tip_whole_wheat, bag_tip_rye, bag_tip_spelt and lid_bump.

In 6D the player pours by hand at the counter (ux-design 25): the jar tips into the stoneware bowl (any hooch
first, then the thick starter), each of the four flour bags lifts, tips and pours into the jar, the ceramic
jug pours water, and the oak spoon stirs. What already covers a 6D moment keeps its file: hooch_pour and
feed_water (the 6C loops), stir_circle_1 and _2 and feed_scrape (rebuilt as an oak spoon in hand_feed.py),
the lid's 6B parts, scale_beep and band_snap. This script adds only what nothing covered:

- starter_pour: a loop, the thick starter folding out of the tipped jar into the bowl
- flour_pour: a loop, one shared by the four bags: flour falling onto the wet starter
- bag_tip_<flour>: one per bag, the bag's material as it tips (three papers and a linen sack, art-direction 24.6)
- lid_bump: a prop that meets the lid when it is on (ux-design 25.4: one light bump, nothing pours)

How each one plays (T2, section 11.2): a loop sounds only while its stream shows (D-082, D-108), and its volume
follows the stream's rate. The bag's tip plays once as the tip starts. The bump plays once per bump. Every sound
keeps its character above 250 Hz for the phone speaker. No room tone, nothing plays when nothing moves.

Rebuild: python3 -I art/audio/scripts/free_feed.py
"""
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import numpy as np  # noqa: E402

import audio_lib as A  # noqa: E402
import hand_feed as H  # noqa: E402
import lid as L  # noqa: E402

# Levels (the loudest 400 ms window, section 11.4). The loops sit with 6C's: the starter with the hooch it often
# follows in the same tip, the flour with 6C's scoop. The tips are quieter than the flour they start, and the
# bump sits with the lid's own small sounds.
STARTER_LUFS = -28.0
FLOUR_POUR_LUFS = -29.0
BAG_LUFS = -33.0
BUMP_LUFS = -30.0

STARTER_PERIOD_S = 0.9
FLOUR_PERIOD_S = 0.8

# One row per bag (art-direction 24.6), in vision.md's flour order:
# (flour id, seed, crackle rate per s, crackle band lo Hz, hi Hz, crackle ring Hz pair, cloth gain, slide gain,
#  length s). Thin white paper is crisp and bright; kraft is heavier and duller; the short wide dark kraft bag is
# the heaviest paper; the linen sack has no crackle at all, only a soft cloth hush.
BAGS = (
    ("white_bread", 960, 260.0, 2200.0, 9000.0, (3100.0, 5300.0), 0.0, 0.30, 0.22),
    ("whole_wheat", 961, 200.0, 1700.0, 7000.0, (2500.0, 4300.0), 0.0, 0.30, 0.22),
    ("rye", 962, 140.0, 1300.0, 5600.0, (1900.0, 3500.0), 0.0, 0.34, 0.20),
    ("spelt", 963, 0.0, 0.0, 0.0, (0.0, 0.0), 1.0, 0.30, 0.22),
)


def _end_fade(x: np.ndarray, seconds: float = 0.008) -> np.ndarray:
    """A short fade at the end of an event, so a ring cut by its own buffer never clicks inside a loop."""
    y = x.copy()
    k = min(max(A.n_of(seconds), 1), len(y))
    y[-k:] *= 0.5 + 0.5 * np.cos(math.pi * (np.arange(k) + 1) / k)
    return y


def _flutter(n: int, rand: A.Rand, hz: float) -> np.ndarray:
    """A slow random wobble from -1 to 1, one period of a loop."""
    w = A.filt(rand.normal(n), A.rbj("lowpass", hz, 0.7), circular=True)
    return w / max(float(np.abs(w).max()), 1e-9)


def starter_pour() -> tuple[np.ndarray, int, int]:
    """Thick starter tipped out of the jar into the stoneware bowl: a slow ribbon that slides off the lip and
    folds onto itself. Soft wet folds falling in pitch (about 1100 to 330 Hz), a sticky slide under them, now and
    then a small air pocket letting go, and the bowl's dull answer, muffled by the starter already in it. Lower,
    thicker and slower than the hooch, never a splash. A loop: 15 ms head, then 0.9 s. No fold stands out, so the
    repeat isn't heard as a beat."""
    rand = A.Rand(950)
    n = A.n_of(STARTER_PERIOD_S)
    # The ribbon sliding off the lip: never silent while it flows, so the folds sit on a sticky bed.
    x = H.stream_loop(n, rand, 350.0, 1400.0, 0.7) * 0.10
    for at in A.poisson_times(rand, 7.5, 0.0, STARTER_PERIOD_S):
        m = A.n_of(rand.one(0.08, 0.14))
        src = rand.normal(m) * np.hanning(m)
        fold = A.svf(src, np.geomspace(rand.one(1100.0, 1400.0), rand.one(380.0, 480.0), m), 2.4, "bp")
        p = rand.one(330.0, 440.0)
        knock = A.strike(A.modes(m, [p, p * 1.6], [0.022, 0.014], [1.0, 0.35]), 650.0) * 0.25
        ring = A.strike(H.bowl(m, rand.one(0.97, 1.03), damp=0.45), 1800.0) * 0.7
        A.place_wrap(x, _end_fade(fold + knock + ring) * rand.one(0.5, 0.9), float(at))
    # The paste letting go of itself: tiny sticky tacks, the sound that says thick and wet, not water.
    for at in A.poisson_times(rand, 18.0, 0.0, STARTER_PERIOD_S):
        A.place_wrap(x, _end_fade(A.burst(A.n_of(0.02), rand, 0.012, 1400.0, 3200.0)) * rand.one(0.03, 0.08),
                     float(at))
    for at in A.poisson_times(rand, 2.5, 0.0, STARTER_PERIOD_S):
        A.place_wrap(x, _end_fade(A.bubble(rand.one(420.0, 680.0), 0.011, 6.0, 0.1)), float(at))
    x = A.filt(x, A.rbj("lowpass", 4500.0, 0.7), circular=True)
    return A.finish_loop(x, STARTER_LUFS)


def flour_pour() -> tuple[np.ndarray, int, int]:
    """Flour falling from a bag's corner onto the wet starter in the jar: a soft sandy hiss of fine grains with a
    slow flutter where the flour comes in small clumps, and a muffled landing under it, the flour settling on the
    paste with a faint puff now and then. No tap, no glass. The same family as 6C's scoop (feed_flour), finer
    and steadier. One loop for all four bags (section 11.1). A loop: 15 ms head, then 0.8 s."""
    rand = A.Rand(951)
    n = A.n_of(FLOUR_PERIOD_S)
    clumps = _flutter(n, rand, 11.0)
    grains = np.zeros(n)
    times = A.poisson_times(rand, 2600.0, 0.0, FLOUR_PERIOD_S)
    idx = np.minimum((times * A.SR).astype(np.int64), n - 1)
    np.add.at(grains, idx, rand.uniform(len(idx), 0.2, 1.0) * np.where(rand.uniform(len(idx)) < 0.5, -1.0, 1.0))
    grains = A.filt(grains, A.rbj("highpass", 2000.0, 0.7), A.rbj("lowpass", 5500.0, 0.7), circular=True)
    hiss = A.filt(rand.normal(n), A.rbj("highpass", 1200.0, 0.7), A.rbj("lowpass", 4500.0, 0.7), circular=True)
    landing = A.filt(rand.normal(n), A.rbj("highpass", 380.0, 0.7), A.rbj("lowpass", 1600.0, 0.7), circular=True)
    x = grains * 0.8 * (1.0 + 0.45 * clumps) + hiss * 0.05 * (1.0 + 0.3 * clumps)
    x += landing * 0.09 * (1.0 + 0.5 * _flutter(n, rand, 6.0))
    for at in A.poisson_times(rand, 5.0, 0.0, FLOUR_PERIOD_S):
        m = A.n_of(0.09)
        src = rand.normal(m) * A.env(m, [(0.0, 0.0), (0.004, 1.0), (0.09, 0.0)])
        puff = A.svf(src, np.geomspace(rand.one(1700.0, 2300.0), 600.0, m), 0.7, "lp")
        A.place_wrap(x, _end_fade(puff) * rand.one(0.12, 0.25), float(at))
    x = A.filt(x, A.rbj("lowpass", 7000.0, 0.7), circular=True)
    return A.finish_loop(x, FLOUR_POUR_LUFS)


def bag_tip(flour: str, seed: int, rate: float, lo: float, hi: float, rings: tuple, cloth: float, slide: float,
            length: float) -> np.ndarray:
    """A flour bag tipping over the jar's mouth (180 ms, ux-design 25.4): the bag's own material and the flour
    shifting inside toward the corner. Paper crinkles as sparse stick-slip clicks, each ringing the sheet a
    little; the linen sack has no clicks, only a soft cloth hush. Under both, the flour slides with a sandy
    whisper that leads into flour_pour. It swells to the middle of the tip and is gone at its end."""
    rand = A.Rand(seed)
    n = A.n_of(length)
    shape = A.env(n, [(0.0, 0.0), (0.02, 0.6), (length * 0.45, 1.0), (length * 0.8, 0.4), (length, 0.0)])
    x = np.zeros(n)
    if rate > 0.0:
        spikes = np.zeros(n)
        times = A.poisson_times(rand, rate, 0.005, length - 0.02)
        idx = np.minimum((times * A.SR).astype(np.int64), n - 1)
        # Paper clicks come in all sizes: many small ones make the rustle, a few larger ones the crinkle.
        size = rand.uniform(len(idx), 0.0, 1.0) ** 1.6
        spikes[idx] = size * np.where(rand.uniform(len(idx)) < 0.5, -1.0, 1.0)
        ir = A.modes(A.n_of(0.012), list(rings), [0.0025, 0.0015], [1.0, 0.6])
        clicks = np.convolve(spikes, ir)[:n] + spikes * 0.5
        x += A.filt(clicks, A.rbj("highpass", lo, 0.7), A.rbj("lowpass", hi, 0.7), tail_s=0.02)
    if cloth > 0.0:
        hush = A.filt(rand.normal(n), A.rbj("highpass", 500.0, 0.7), A.rbj("lowpass", 3200.0, 0.7), tail_s=0.02)
        fibers = np.zeros(n)
        times = A.poisson_times(rand, 40.0, 0.01, length - 0.02)
        fibers[np.minimum((times * A.SR).astype(np.int64), n - 1)] = rand.uniform(len(times), 0.2, 1.0)
        fibers = A.filt(fibers, A.rbj("highpass", 1200.0, 0.7), A.rbj("lowpass", 3000.0, 0.7), tail_s=0.02)
        x += (hush * 0.045 + fibers * 0.25) * cloth
    grains = np.zeros(n)
    times = A.poisson_times(rand, 1500.0, 0.0, length)
    gi = np.minimum((times * A.SR).astype(np.int64), n - 1)
    np.add.at(grains, gi, rand.uniform(len(gi), 0.2, 1.0) * np.where(rand.uniform(len(gi)) < 0.5, -1.0, 1.0))
    grains = A.filt(grains, A.rbj("highpass", 2200.0, 0.7), A.rbj("lowpass", 6500.0, 0.7), tail_s=0.02)
    x += grains * slide * A.env(n, [(0.0, 0.0), (length * 0.5, 0.4), (length * 0.85, 1.0), (length, 0.0)])
    x = A.filt(x * shape, A.rbj("lowpass", 9000.0, 0.7))
    return A.finish(x, BAG_LUFS, fade_in=0.004, fade_out=0.03)


def lid_bump() -> np.ndarray:
    """A prop meeting the oak lid while it is on (a bag, the jug or the spoon, ux-design 25.4): one soft knock
    of the lid, the jar faintly answering under it, and a breath of contact. Soft, short and low, a "nothing
    happens here" more than an impact. One file for every prop: the lid is what speaks."""
    rand = A.Rand(970)
    n = A.n_of(0.2)
    knock = A.strike(L.oak(n, damp=0.7), 1500.0)
    glass = A.strike(A.jar_ring(n, gain=0.08, damp=0.25, bright=0.5), 1500.0)
    contact = A.burst(n, rand, 0.012, 600.0, 3000.0) * 0.04
    x = A.filt(knock + glass + contact, A.rbj("lowpass", 5000.0, 0.7))
    return A.finish(x, BUMP_LUFS, fade_in=0.002, fade_out=0.04)


def main() -> None:
    for name, (x, begin, end) in (("starter_pour", starter_pour()), ("flour_pour", flour_pour())):
        A.write_wav(name, x, loop=(begin, end))
    for flour, *row in BAGS:
        A.write_wav(f"bag_tip_{flour}", bag_tip(flour, *row))
    A.write_wav("lid_bump", lid_bump())


if __name__ == "__main__":
    main()
