"""The screw lid (6B, D-088, D-099; docs/audio-direction.md section 9): lid_thread_tick_1 to _4, lid_free,
lid_snug, lid_rattle, lid_set and lid_rest.

The lid is the Phase 1 turned-oak lid made into a screw cap (art-direction section 24.1): 85 mm across, a
12 mm skirt over a glass thread, wood on glass with no gasket. It never seals, so nothing here hisses or
sucks: no pressure release, no vacuum pop, no gasket squeak (game-mechanics section 14). The "pop" of
lid_free is the lid itself, not air. Every sound keeps its character above 300 Hz for the phone speaker.

JarLid's trip runs t from 0 (screwed on) through 1 (one turn, free) to 2 (resting on its spot). The ticks
mark each 45 degrees of the turn, lid_free and lid_snug its two ends, lid_set the lid seating on the mouth
and lid_rest the lid landing on the counter. The automatic trips (smell, inspect, the feed, the one-tap
assist) play the same parts, so they follow whatever timing the trip has.

Rebuild: python3 -I art/audio/scripts/lid.py
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import numpy as np  # noqa: E402

import audio_lib as A  # noqa: E402

# The oak screw lid: the old lid's modes, a little higher for the stiffer skirt.
OAK_FREQS = (690.0, 1580.0, 2790.0, 4050.0)
OAK_TAUS = (0.030, 0.018, 0.010, 0.006)
OAK_AMPS = (1.0, 0.6, 0.35, 0.15)
# The butcher block under something light: a dull, short body (the slab is 35 mm of oak).
COUNTER_FREQS = (330.0, 560.0, 910.0)
COUNTER_TAUS = (0.016, 0.010, 0.006)
COUNTER_AMPS = (1.0, 0.5, 0.25)

TICK_LUFS = -36.0  # each tick alone, a hair under ui_tick; a brisk full turn reads about -24 (section 9.3)
# A tick catches the skirt's rim, so the lid's upper modes speak more than its lowest.
TICK_AMPS = (0.4, 0.8, 0.65, 0.4)

# One per thread position (variant = k % 4 + 1 for the k-th 45 degrees, so a spot always sounds the same):
# (pitch shift, glass in it, second catch gain, catch gap s, rub lead-in s).
TICKS = (
    (1.00, 0.10, 0.00, 0.000, 0.010),
    (1.05, 0.07, 0.45, 0.005, 0.006),
    (0.96, 0.13, 0.00, 0.000, 0.013),
    (1.02, 0.09, 0.35, 0.004, 0.008),
)


def oak(n: int, damp: float = 1.0, gain: float = 1.0, shift: float = 1.0, amps=OAK_AMPS) -> np.ndarray:
    """The lid's own ring for a unit impulse. damp < 1 shortens it (fingers on the lid)."""
    return A.modes(n, [f * shift for f in OAK_FREQS], [t * damp for t in OAK_TAUS], [a * gain for a in amps])


def counter(n: int, gain: float = 1.0) -> np.ndarray:
    return A.modes(n, COUNTER_FREQS, COUNTER_TAUS, [a * gain for a in COUNTER_AMPS])


def rub(n: int, rand: A.Rand, length_s: float, lo: float = 1200.0, hi: float = 5000.0) -> np.ndarray:
    """Dry wood on glass: a short band of friction noise that rises into whatever follows it."""
    m = max(A.n_of(length_s), 8)
    x = np.zeros(n)
    noise = A.filt(rand.normal(m), A.rbj("highpass", lo, 0.7), A.rbj("lowpass", hi, 0.7), tail_s=0.02)
    x[:m] = noise * A.env(m, [(0.0, 0.0), (length_s * 0.8, 1.0), (length_s, 0.3)])
    return x


def thread_tick(index: int, shift: float, glass: float, second: float, gap: float, lead: float) -> np.ndarray:
    """One 45 degree step of the thread: a hair of dry rub, then the lid's skirt catching on the glass
    ridge. The fingers on the lid damp it to a few milliseconds; the glass glints faintly behind."""
    rand = A.Rand(800 + index)
    n = A.n_of(0.07)
    catch = A.strike(oak(n, damp=0.18, shift=shift, amps=TICK_AMPS)
                     + A.jar_ring(n, gain=glass, damp=0.08, bright=1.3), 6500.0)
    x = rub(n, rand, lead) * 0.06
    A.place(x, catch, lead)
    if second > 0.0:
        A.place(x, catch, lead + gap, gain=second)
    x = A.filt(x, A.rbj("lowpass", 7000.0, 0.7))
    return A.finish(x, TICK_LUFS, fade_in=0.0005, fade_out=0.015)


def lid_free() -> np.ndarray:
    """One full turn: the thread lets go. A small catch, the rounded "pok" of the lid's cup leaving the
    mouth (it rises a little in pitch as the gap opens), and the loose lid dropping back onto the thread
    top 16 ms later, with the glass answering. The medium haptic goes at the file's start."""
    n = A.n_of(0.4)
    snap = A.strike(oak(n, damp=0.25, shift=1.02), 4500.0)
    pok = A.strike(A.modes(n, [820.0, 1310.0], [0.014, 0.008], [1.0, 0.25], glide=2.0), 1800.0)
    land = A.strike(oak(n, damp=0.6, gain=0.5) + A.jar_ring(n, gain=0.18, damp=0.35), 3000.0)
    x = np.zeros(n)
    A.place(x, snap, 0.004, gain=0.35)
    A.place(x, pok, 0.006, gain=0.9)
    A.place(x, land, 0.022, gain=0.55)
    x = A.filt(x, A.rbj("lowpass", 6000.0, 0.7))
    return A.finish(x, -26.5, fade_in=0.001, fade_out=0.08)


def lid_snug() -> np.ndarray:
    """Screwed back on: the thread's grip tightens for a moment, then a firm, dull stop of oak on glass.
    No squeak, no suction, no ring of a sealed jar: the lid stops loose (game-mechanics section 14).
    The stop, and the medium haptic, are 16 ms in."""
    rand = A.Rand(811)
    n = A.n_of(0.3)
    grit = A.scrape(A.n_of(0.03), rand, 900.0, OAK_FREQS[1:], (0.002, 0.0015, 0.001), (0.6, 0.4, 0.2),
                    [(0.0, 0.0), (0.012, 1.0), (0.018, 0.0)], 900.0, 4000.0, 0.05, 5000.0)
    stop = A.strike(oak(n, damp=0.55) + A.modes(n, [420.0, 610.0], [0.012, 0.008], [0.7, 0.35])
                    + A.jar_ring(n, gain=0.06, damp=0.2), 1800.0)
    x = np.zeros(n)
    A.place(x, grit, 0.0, gain=0.3)
    A.place(x, stop, 0.016)
    x = A.filt(x, A.rbj("lowpass", 4500.0, 0.7))
    return A.finish(x, -27.5, fade_in=0.001, fade_out=0.06)


def lid_rattle() -> np.ndarray:
    """A lid that won't open (a moldy or an empty jar): it moves 3 degrees in its play and back, 200 ms
    (ux-design section 23.6). A soft knock at each end of the play, 0.10 and 0.20 s in, where the two
    light haptics go, each with one small chatter. Plain and short, never comic."""
    rand = A.Rand(812)
    n = A.n_of(0.36)
    knock = A.strike(oak(n, damp=0.35) + A.jar_ring(n, gain=0.1, damp=0.15), 3500.0)
    back = A.strike(oak(n, damp=0.35, shift=0.97) + A.jar_ring(n, gain=0.08, damp=0.15), 3200.0)
    x = np.zeros(n)
    A.place(x, rub(A.n_of(0.09), rand, 0.09, 1000.0, 4000.0), 0.01, gain=0.035)
    A.place(x, knock, 0.10)
    A.place(x, knock, 0.108, gain=0.22)
    A.place(x, rub(A.n_of(0.08), rand, 0.08, 1000.0, 4000.0), 0.115, gain=0.025)
    A.place(x, back, 0.20, gain=0.7)
    A.place(x, back, 0.207, gain=0.15)
    x = A.filt(x, A.rbj("lowpass", 6000.0, 0.7))
    return A.finish(x, -28.0, fade_in=0.002, fade_out=0.06)


def lid_set() -> np.ndarray:
    """The lid seats on the mouth, ready to screw on: oak on the glass thread, the glass answering, and a
    lighter second touch as it settles level. The first contact is 5 ms in."""
    n = A.n_of(0.4)
    hit = A.strike(oak(n, gain=0.9) + A.jar_ring(n, gain=0.22, damp=0.5) + A.modes(n, [360.0], [0.016], [0.35]),
                   3200.0)
    x = np.zeros(n)
    A.place(x, hit, 0.005)
    A.place(x, hit, 0.029, gain=0.28)
    x = A.filt(x, A.rbj("lowpass", 7000.0, 0.7))
    return A.finish(x, -26.0, fade_in=0.001, fade_out=0.08)


def lid_rest() -> np.ndarray:
    """The lid lands on its spot beside the jar, right side up on its skirt: oak on oak, the small air
    pocket under the cup giving a hollow "tok", and no glass. A lighter second touch as the skirt's far
    side comes down. The first contact is 5 ms in."""
    n = A.n_of(0.35)
    hit = A.strike(oak(n, damp=0.7) + counter(n, gain=0.5) + A.modes(n, [700.0], [0.018], [0.5]), 2600.0)
    x = np.zeros(n)
    A.place(x, hit, 0.005)
    A.place(x, hit, 0.022, gain=0.35)
    x = A.filt(x, A.rbj("lowpass", 5500.0, 0.7))
    return A.finish(x, -27.0, fade_in=0.001, fade_out=0.08)


def main() -> None:
    for i, v in enumerate(TICKS, start=1):
        A.write_wav(f"lid_thread_tick_{i}", thread_tick(i, *v))
    A.write_wav("lid_free", lid_free())
    A.write_wav("lid_snug", lid_snug())
    A.write_wav("lid_rattle", lid_rattle())
    A.write_wav("lid_set", lid_set())
    A.write_wav("lid_rest", lid_rest())


if __name__ == "__main__":
    main()
