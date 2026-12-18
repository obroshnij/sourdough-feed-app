"""6C "Feed by hand" (D-088, D-107; docs/audio-direction.md section 10): feed_spoon_1 to _3, hooch_pour,
feed_flour_1 to _3, feed_water, stir_circle_1 and _2 (D-111), feed_scrape and scale_beep.

The jar stands on the round kitchen scale for the whole feed (ux-design 24.2). The discard and the hooch go
into the stoneware bowl beside it, the flour comes from a scoop, the water from a ceramic jug, and one oak
spoon stirs and scrapes (art-direction 24.4 and 24.6: the spoon is oak in 6C and 6D, so its touch on the glass
is wood, not steel; 6D rebuilt stir_circle's touch and feed_scrape as oak, audio-direction 11). Every sound
keeps its character above 250 Hz for the phone speaker.

How each one plays (T2, section 10.2): the spoon and the flour are one-shots, one per spoonful or scoop, on
the grams the hold moves. The two pours are loops that play only while liquid flows (D-108: allowed under
D-082, because they sound only while the player holds): the file starts with a 15 ms fade-in head, then the
loop region, marked in a smpl chunk that Godot reads with the import settings the set already has. The stir
is one file per circle, the scrape plays once as the spoon leaves along the glass, and the beep marks the
tare and the target (6C) or the scale's display coming on (6D).

Rebuild: python3 -I art/audio/scripts/hand_feed.py
"""
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import numpy as np  # noqa: E402

import audio_lib as A  # noqa: E402

# The stoneware discard bowl: thick, glazed, dull. The same three modes as the bowl under feed_discard's plop.
BOWL_FREQS = (880.0, 2350.0, 4100.0)
BOWL_TAUS = (0.09, 0.05, 0.025)
BOWL_AMPS = (0.12, 0.06, 0.03)

# The oak spoon (art-direction 24.6: a round one-piece loft, 202 mm). Wood is soft and lossy: a few low modes that
# die in milliseconds. On the glass it mostly sets the jar ringing, and the soft contact leaves the jar's upper
# modes quiet. That is the wooden "tok" against 6C's steel "tink" (feed.SPOON_FREQS).
OAK_SPOON_FREQS = (760.0, 1980.0, 3650.0)
OAK_SPOON_TAUS = (0.010, 0.006, 0.0035)
OAK_SPOON_AMPS = (1.0, 0.5, 0.2)
OAK_CONTACT_HZ = 2400.0

# Levels (the loudest 400 ms window). The hand feed repeats its sounds, so each sits under the old sequence's
# -21 to -23, with the lid and the jar (-26 to -28): spoonfuls 0.2 to 0.3 s apart add up to about -24 (10.4).
SPOON_LUFS = -27.0
FLOUR_LUFS = -29.0
POUR_LUFS = -27.0
HOOCH_LUFS = -28.0
STIR_LUFS = -28.0
SCRAPE_LUFS = -27.0
BEEP_LUFS = -31.0  # a 0.1 s tone: the 400 ms window under-reads it by about 6 dB, so it sounds near -25

# One row per spoonful: (plop pitch Hz, bowl shift, pull sweep top Hz, rim tap at s or 0, splat gain).
SPOONS = (
    (330.0, 1.00, 1050.0, 0.0, 0.9),
    (365.0, 1.04, 1250.0, 0.0, 0.8),
    (300.0, 0.97, 950.0, 0.165, 1.0),
)
# One row per scoop: (slide length s, grain rate per s, land at s, pat pitch Hz, puff top Hz).
SCOOPS = (
    (0.12, 1800.0, 0.050, 360.0, 2600.0),
    (0.10, 2300.0, 0.042, 400.0, 3000.0),
    (0.14, 1500.0, 0.058, 340.0, 2300.0),
)
# One row per circle: (fold times s, fold pitch shift, air pop times s, glass touch at s, touch gain).
# The touch is the oak spoon's (oak_touch), a little stronger than 6C's steel one to read at the same level.
CIRCLES = (
    ((0.07, 0.31), 1.00, (0.19,), 0.43, 0.05),
    ((0.10, 0.35), 0.93, (0.05, 0.27), 0.21, 0.036),
)
CIRCLE_S = 0.55
# The kitchen scale's beeper: D6, an octave over the status tick's D5, so it sits in the chimes' key.
BEEP_HZ = 1174.66


def bowl(n: int, shift: float = 1.0, damp: float = 1.0) -> np.ndarray:
    return A.modes(n, [f * shift for f in BOWL_FREQS], [t * damp for t in BOWL_TAUS], BOWL_AMPS)


def oak_touch(n: int, gain: float, damp: float = 0.25) -> np.ndarray:
    """The oak spoon touching the glass: the wood's short knock and the jar's ring, damped by the starter
    inside (damp), struck softly so the jar's upper modes stay low."""
    wood = A.modes(n, OAK_SPOON_FREQS, OAK_SPOON_TAUS, OAK_SPOON_AMPS) * 0.5
    glass = A.jar_ring(n, gain=0.6, damp=damp, bright=0.7)
    return A.strike(wood + glass, OAK_CONTACT_HZ) * gain


def feed_spoon(index: int, pitch: float, shift: float, pull_top: float, tap_at: float, splat: float) -> np.ndarray:
    """One spoonful of discard into the bowl: the spoon pulls free of the starter in the jar (a short,
    sticky rising sweep), and the blob lands in the stoneware bowl with a soft wet plop at 45 ms and the
    bowl's dull answer. The third one also taps the oak spoon on the bowl's rim to drop the last of it."""
    rand = A.Rand(900 + index)
    n = A.n_of(0.27)
    x = np.zeros(n)
    pull_n = A.n_of(0.05)
    pull = A.svf(rand.normal(pull_n), np.geomspace(480.0, pull_top, pull_n), 3.0, "bp")
    pull *= A.env(pull_n, [(0.0, 0.0), (0.012, 1.0), (0.03, 0.6), (0.05, 0.0)])
    A.place(x, pull, 0.0, gain=0.25)
    land_n = A.n_of(0.22)
    knock = A.strike(A.modes(land_n, [pitch, pitch * 1.62], [0.03, 0.02], [1.0, 0.45]), 800.0) * 0.6
    splash = A.burst(land_n, rand, 0.03, 500.0, 2600.0) * splat
    ring = A.strike(bowl(land_n, shift, damp=0.8), 2800.0) * 2.2
    A.place(x, knock + splash + ring, 0.045)
    if tap_at > 0.0:
        tap_n = A.n_of(0.09)
        tick = A.strike(A.modes(tap_n, OAK_SPOON_FREQS, OAK_SPOON_TAUS, (0.5, 0.25, 0.1))
                        + bowl(tap_n, shift, damp=0.5), OAK_CONTACT_HZ)
        A.place(x, tick, tap_at, gain=0.3)
    x = A.filt(x, A.rbj("lowpass", 6000.0, 0.7))
    return A.finish(x, SPOON_LUFS, fade_in=0.002, fade_out=0.05)


def feed_flour(index: int, slide_s: float, rate: float, land_at: float, pat_hz: float, puff_top: float) -> np.ndarray:
    """One scoop of flour tipped onto the starter: the dry flour slides off the scoop with a sandy hiss
    (dense fine grains over a soft band of noise), and lands on the wet starter with a muffled puff and a
    faint pat from 42 to 58 ms. No crunch: the scoop is already full."""
    rand = A.Rand(910 + index)
    n = A.n_of(0.25)
    x = np.zeros(n)
    slide_n = A.n_of(slide_s)
    grains = np.zeros(slide_n)
    times = A.poisson_times(rand, rate, 0.0, slide_s)
    idx = np.minimum((times * A.SR).astype(np.int64), slide_n - 1)
    grains[idx] = rand.uniform(len(idx), 0.2, 1.0) * np.where(rand.uniform(len(idx)) < 0.5, -1.0, 1.0)
    grains = A.filt(grains, A.rbj("highpass", 2500.0, 0.7), A.rbj("lowpass", 7500.0, 0.7), tail_s=0.02)
    hiss = A.filt(rand.normal(slide_n), A.rbj("highpass", 1600.0, 0.7), A.rbj("lowpass", 6000.0, 0.7),
                  tail_s=0.02) * 0.06
    slide = (grains + hiss) * A.env(slide_n, [(0.0, 0.0), (0.015, 1.0), (slide_s * 0.55, 0.7), (slide_s, 0.0)])
    A.place(x, slide, 0.0, gain=0.8)
    land_n = A.n_of(0.19)
    src = rand.normal(land_n) * A.env(land_n, [(0.0, 0.0), (0.004, 1.0), (0.19, 0.0)])
    src *= np.exp(-np.arange(land_n) / (0.045 * A.SR)) + 0.1
    puff = A.filt(A.svf(src, np.geomspace(puff_top, 650.0, land_n), 0.7, "lp"), A.rbj("highpass", 380.0, 0.7),
                  tail_s=0.02)
    pat = A.strike(A.modes(land_n, [pat_hz, pat_hz * 1.7], [0.014, 0.009], [1.0, 0.35]), 600.0)
    A.place(x, puff * 0.45 + pat * 0.12, land_at)
    x = A.filt(x, A.rbj("lowpass", 8000.0, 0.7))
    return A.finish(x, FLOUR_LUFS, fade_in=0.002, fade_out=0.04)


def stream_loop(n: int, rand: A.Rand, lo: float, hi: float, flutter: float) -> np.ndarray:
    """A falling stream as one period of a loop: band-limited noise with a slow random flutter, both
    filtered circularly so the end runs into the start."""
    wobble = A.filt(rand.normal(n), A.rbj("lowpass", 30.0, 0.7), circular=True)
    wobble /= max(float(np.abs(wobble).max()), 1e-9)
    bed = A.filt(rand.normal(n), A.rbj("highpass", lo, 0.7), A.rbj("lowpass", hi, 0.7), circular=True)
    return bed * (1.0 + flutter * wobble)


def bubbles_loop(n: int, rand: A.Rand, rate: float, f_lo: float, f_hi: float, tau_lo: float, tau_hi: float,
                 amp_lo: float, amp_hi: float) -> np.ndarray:
    """Small bubbles at random times through one period, wrapping at the end. No bubble stands out, so the
    loop's repeat can't be heard as a rhythm."""
    period = n / A.SR
    x = np.zeros(n)
    times = A.poisson_times(rand, rate, 0.0, period)
    k = len(times)
    f = np.exp(rand.uniform(k, math.log(f_lo), math.log(f_hi)))
    tau = rand.uniform(k, tau_lo, tau_hi)
    gl = rand.uniform(k, 7.0, 15.0)
    a = rand.uniform(k, amp_lo, amp_hi)
    for i in range(k):
        A.place_wrap(x, A.bubble(float(f[i]), float(tau[i]), float(gl[i]), float(a[i])), float(times[i]))
    return x


def hooch_pour() -> tuple[np.ndarray, int, int]:
    """The hooch running off the jar's lip into the empty stoneware bowl, while the jar is tipped: a thin,
    light trickle with fine droplets, colored a little by the bowl. Thinner and higher than the water.
    A loop: 15 ms head, then 0.5 s that repeats."""
    rand = A.Rand(920)
    n = A.n_of(0.5)
    x = stream_loop(n, rand, 950.0, 4600.0, 0.5) * 0.10
    x += bubbles_loop(n, rand, 190.0, 1300.0, 3800.0, 0.0018, 0.005, 0.12, 0.3)
    ir = bowl(A.n_of(0.12), 1.0, damp=0.6)
    x += A.filt(np.real(np.fft.irfft(np.fft.rfft(stream_loop(n, rand, 1200.0, 3000.0, 0.3)) * np.fft.rfft(ir, n), n)),
                A.rbj("highpass", 600.0, 0.7), circular=True) * 0.015
    x = A.filt(x, A.rbj("lowpass", 5500.0, 0.7), circular=True)
    return A.finish_loop(x, HOOCH_LUFS)


def feed_water() -> tuple[np.ndarray, int, int]:
    """The ceramic jug's pour into the jar while held: a steady stream into the paste, a fizz of small
    bubbles, and the glass faintly answering. Fuller and lower than the hooch. A loop: 15 ms head, then
    0.7 s that repeats. No glug stands out, so the repeat isn't heard as a beat."""
    rand = A.Rand(921)
    n = A.n_of(0.7)
    x = stream_loop(n, rand, 380.0, 2900.0, 0.35) * 0.2
    x += bubbles_loop(n, rand, 110.0, 480.0, 1750.0, 0.004, 0.011, 0.12, 0.28)
    glass = A.jar_ring(A.n_of(0.2), gain=1.0, damp=0.12, bright=0.8)
    x += np.real(np.fft.irfft(np.fft.rfft(stream_loop(n, rand, 900.0, 2500.0, 0.3)) * np.fft.rfft(glass, n), n)) \
        * 0.0008
    x = A.filt(x, A.rbj("lowpass", 6000.0, 0.7), circular=True)
    return A.finish_loop(x, POUR_LUFS)


def stir_circle(index: int, folds: tuple, shift: float, pops: tuple, touch_at: float, touch: float) -> np.ndarray:
    """One circle of the spoon through thick, sticky batter: a slow drag that swells and eases, two folds
    where the paste turns over itself (a squelch falling in pitch), the batter letting go of the spoon,
    a small air pocket or two, and one soft touch of the oak spoon on the glass."""
    rand = A.Rand(930 + index)
    n = A.n_of(CIRCLE_S)
    t = A.t_axis(n)
    bed = A.filt(rand.normal(n), A.rbj("highpass", 260.0, 0.7), A.rbj("lowpass", 1150.0, 0.7))
    x = bed * (0.35 + 0.65 * np.sin(math.pi * t / CIRCLE_S) ** 2) * 0.10
    fold_n = A.n_of(0.09)
    for k, at in enumerate(folds):
        src = rand.normal(fold_n) * np.hanning(fold_n)
        fold = A.svf(src, np.geomspace(1150.0 * shift, 430.0 * shift, fold_n), 2.6, "bp")
        A.place(x, fold, at, gain=0.95 if k == 0 else 0.8)
        let_go = A.burst(A.n_of(0.03), rand, 0.012, 1400.0, 3200.0) * 0.12
        A.place(x, let_go, at + 0.085)
    for at in pops:
        A.place(x, A.bubble(rand.one(420.0, 680.0), 0.012, 6.0, 0.14), at)
    A.place(x, oak_touch(A.n_of(0.12), touch), touch_at)
    x *= A.env(n, [(0.0, 0.0), (0.03, 1.0), (CIRCLE_S - 0.08, 1.0), (CIRCLE_S, 0.0)])
    x = A.filt(x, A.rbj("lowpass", 4800.0, 0.7))
    return A.finish(x, STIR_LUFS, fade_in=0.01, fade_out=0.05)


def feed_scrape() -> np.ndarray:
    """The spoon's way out (6D, ux-design 25.4 and 25.11: on release it scrapes down the glass and returns in
    600 ms). The oak spoon runs once down the inside of the glass under a smear of paste: soft stick-slip
    catches, each ringing the wood and the jar, muffled, swelling then easing (0 to 0.26 s). Then it lifts
    over the rim with one light wooden touch (0.31 s). It starts when the spoon meets the glass and is over in
    0.45 s, inside the 600 ms. The same file plays at 6C's scrape-down (1.0 s) until 6D replaces that flow."""
    rand = A.Rand(941)
    n = A.n_of(0.45)
    x = np.zeros(n)
    freqs = OAK_SPOON_FREQS + (A.JAR_FREQS[0], A.JAR_FREQS[2])
    taus = (0.004, 0.003, 0.002, 0.008, 0.004)
    amps = (0.35, 0.18, 0.06, 0.30, 0.08)
    length = 0.26
    pts = [(0.0, 0.0), (0.025, 0.8), (length * 0.65, 1.0), (length, 0.0)]
    stroke = A.scrape(A.n_of(length + 0.05), rand, 220.0, freqs, taus, amps, pts, 500.0, 2400.0, 0.07, 2600.0)
    A.place(x, stroke, 0.0)
    A.place(x, oak_touch(A.n_of(0.12), 0.12, damp=0.35), 0.31)
    x = A.filt(x, A.rbj("lowpass", 5000.0, 0.7))
    return A.finish(x, SCRAPE_LUFS, fade_in=0.002, fade_out=0.05)


def scale_beep() -> np.ndarray:
    """The kitchen scale's beep, for the tare and the target: one soft D6, mostly the fundamental with a
    trace of the second and third harmonics, rounded edges (6 ms in, 35 ms out), no click. Gentle, never
    the bright piezo squeal of a real scale."""
    n = A.n_of(0.13)
    t = A.t_axis(n)
    w = 2.0 * math.pi * BEEP_HZ * t
    tone = np.sin(w) + 0.05 * np.sin(2.0 * w) + 0.02 * np.sin(3.0 * w)
    x = tone * A.env(n, [(0.0, 0.0), (0.006, 1.0), (0.08, 1.0), (0.115, 0.0)])
    return A.finish(x, BEEP_LUFS, fade_in=0.001, fade_out=0.015)


def main() -> None:
    for i, row in enumerate(SPOONS, start=1):
        A.write_wav(f"feed_spoon_{i}", feed_spoon(i, *row))
    for i, row in enumerate(SCOOPS, start=1):
        A.write_wav(f"feed_flour_{i}", feed_flour(i, *row))
    for i, row in enumerate(CIRCLES, start=1):
        A.write_wav(f"stir_circle_{i}", stir_circle(i, *row))
    A.write_wav("feed_scrape", feed_scrape())
    A.write_wav("scale_beep", scale_beep())
    for name, (x, begin, end) in (("hooch_pour", hooch_pour()), ("feed_water", feed_water())):
        A.write_wav(name, x, loop=(begin, end))


if __name__ == "__main__":
    main()
