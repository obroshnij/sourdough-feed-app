"""The jar's own sounds: glass_tink, starter_poke, lid_lift, band_snap, and the 6B hold: jar_lift and
jar_set_down (docs/audio-direction.md). The screw lid's sounds, lid_set among them, are in lid.py.

The jar is thick glass (84 mm across, 3.5 mm wall) with a rubber band around it, standing on an oak
butcher block (art-direction sections 8, 12 and 24). Every sound keeps its character above 300 Hz, so it
still reads on a phone speaker. lid_lift is the Phase 1 plug lid's sound: it retires when JarLid replaces
LidOpener (audio-direction section 9.4), and the automatic trip is then built from lid.py's parts.

Rebuild: python3 -I art/audio/scripts/jar.py
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import numpy as np  # noqa: E402

import audio_lib as A  # noqa: E402

# Oak lid, about 90 mm across: a short, woody knock.
LID_FREQS = (640.0, 1530.0, 2710.0, 3920.0)
LID_TAUS = (0.030, 0.018, 0.010, 0.006)
LID_AMPS = (1.0, 0.6, 0.35, 0.15)


def glass_tink() -> np.ndarray:
    """A fingertip on the glass (ux-design section 6): a small clean ring over a soft knock, damped
    because the jar has starter in it."""
    n = A.n_of(0.6)
    ring = A.strike(A.jar_ring(n, damp=1.0, bright=1.8), 6000.0)
    knock = A.strike(A.modes(n, [420.0, 260.0], [0.012, 0.016], [0.8, 0.5]), 1500.0)
    x = A.filt(ring + 0.5 * knock, A.rbj("lowpass", 9000.0, 0.7))
    return A.finish(x, -24.0, fade_in=0.001, fade_out=0.08)


def starter_poke() -> np.ndarray:
    """A poke on the starter's top: a soft, muted blob that wobbles down in pitch, plus a little squish.
    T2 plays 1 to 3 bubble pops with it, matching the pops the view draws."""
    rand = A.Rand(201)
    n = A.n_of(0.3)
    blob = A.strike(A.modes(n, [360.0, 540.0], [0.035, 0.02], [1.0, 0.35], glide=-3.0), 900.0)
    squish = A.burst(n, rand, 0.05, 350.0, 1600.0) * 0.35
    x = A.filt(blob + squish, A.rbj("lowpass", 2000.0, 0.7))
    return A.finish(x, -27.0, fade_in=0.002, fade_out=0.06)


def lid_lift() -> np.ndarray:
    """The oak plug slides up out of the glass neck (a short stick-slip rub), then lets go with a soft
    knock and a faint ring of the glass. Starts with the lid's 0.5 s lift."""
    rand = A.Rand(202)
    n = A.n_of(0.45)
    rub = A.scrape(n, rand, 170.0, [900.0, 1750.0, 2650.0], [0.006, 0.004, 0.003], [1.0, 0.6, 0.3],
                   [(0.01, 0.0), (0.06, 0.5), (0.17, 1.0), (0.21, 0.0)], 700.0, 2800.0, 0.04, 3800.0)
    release = np.zeros(n)
    knock = A.strike(A.modes(n, LID_FREQS, LID_TAUS, [a * 0.35 for a in LID_AMPS]), 2000.0)
    puff = A.burst(n, rand, 0.018, 300.0, 1500.0) * 0.25
    glass = A.strike(A.jar_ring(n, gain=0.12, damp=0.6), 4000.0)
    A.place(release, knock + puff + glass, 0.205)
    x = rub * 0.35 + release
    return A.finish(x, -24.0, fade_in=0.005, fade_out=0.08)


def band_snap() -> np.ndarray:
    """The rubber band slides to the new level and taps the glass: a soft, dull thup that falls in pitch,
    with a hint of glass behind it (art-direction section 8, "a soft rubber tick")."""
    rand = A.Rand(203)
    n = A.n_of(0.3)
    thup = A.strike(A.modes(n, [520.0, 870.0], [0.018, 0.01], [1.0, 0.3], glide=-14.0), 1500.0)
    glass = A.strike(A.jar_ring(n, gain=0.16, damp=0.4), 3000.0)
    snap = A.burst(n, rand, 0.006, 800.0, 3500.0, tau=0.0015) * 0.3
    x = A.filt(thup + glass + snap, A.rbj("lowpass", 5000.0, 0.7))
    return A.finish(x, -24.0, fade_in=0.001, fade_out=0.06)


# The jar standing on the oak counter: the counter's dull body under the jar's weight.
FOOT_FREQS = (300.0, 470.0, 760.0, 1150.0)
FOOT_TAUS = (0.022, 0.014, 0.009, 0.006)
FOOT_AMPS = (1.0, 0.6, 0.35, 0.2)


def jar_lift() -> np.ndarray:
    """The jar leaves the counter (6B, ux-design section 23.2): the glass foot slides a hair on the oak as
    the weight comes off, a few dry catches, then the foot's edge lets go with a soft touch and the jar,
    free in the hand, glints once. Everything is in the first 80 ms, where the lift starts; the jar then
    moves in silence. No whoosh."""
    rand = A.Rand(204)
    n = A.n_of(0.42)
    slide = A.scrape(n, rand, 150.0, [560.0, 910.0, 1480.0], [0.006, 0.004, 0.012], [0.8, 0.5, 0.35],
                     [(0.0, 0.0), (0.012, 1.0), (0.045, 0.6), (0.06, 0.0)], 500.0, 2600.0, 0.05, 3500.0)
    letgo = A.strike(A.modes(n, FOOT_FREQS, FOOT_TAUS, [a * 0.35 for a in FOOT_AMPS]), 1500.0)
    glint = A.strike(A.jar_ring(n, gain=0.16, damp=0.25, bright=0.9), 3500.0)
    x = slide * 0.45
    A.place(x, letgo + glint, 0.055)
    x = A.filt(x, A.rbj("lowpass", 6000.0, 0.7))
    return A.finish(x, -28.0, fade_in=0.002, fade_out=0.1)


def jar_set_down() -> np.ndarray:
    """The jar is put back (6B): the glass foot lands on the oak, a soft, dull body with the starter inside
    damping the glass, and a lighter second touch 21 ms later as the foot rocks flat. The contact is 5 ms
    in, so T2 plays it the moment JarHold reaches on_counter."""
    rand = A.Rand(205)
    n = A.n_of(0.5)
    body = A.strike(A.modes(n, FOOT_FREQS, FOOT_TAUS, FOOT_AMPS), 1400.0)
    glass = A.strike(A.jar_ring(n, gain=0.2, damp=0.35, bright=0.8), 2500.0)
    settle = A.burst(n, rand, 0.03, 300.0, 900.0) * 0.12
    hit = body + glass + settle
    x = np.zeros(n)
    A.place(x, hit, 0.005)
    A.place(x, hit, 0.026, gain=0.3)
    x = A.filt(x, A.rbj("lowpass", 5000.0, 0.7))
    return A.finish(x, -26.0, fade_in=0.001, fade_out=0.1)


def main() -> None:
    A.write_wav("glass_tink", glass_tink())
    A.write_wav("starter_poke", starter_poke())
    A.write_wav("lid_lift", lid_lift())
    A.write_wav("band_snap", band_snap())
    A.write_wav("jar_lift", jar_lift())
    A.write_wav("jar_set_down", jar_set_down())


if __name__ == "__main__":
    main()
