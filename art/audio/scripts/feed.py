"""starter_new, the empty jar filling with a new starter (ux-design section 14.5, docs/audio-direction.md).

The quick feed's five beats (feed_hooch, feed_discard, feed_scoop, feed_pour, feed_stir) were built here
until 6D's wave 2 retired the sequence with them (D-116, audio-direction 11.8).

Rebuild: python3 -I art/audio/scripts/feed.py
"""
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import numpy as np  # noqa: E402

import audio_lib as A  # noqa: E402

# A dessert spoon: thin steel, rings high and briefly.
SPOON_FREQS = (2850.0, 4720.0, 7900.0)
SPOON_TAUS = (0.03, 0.018, 0.008)
SPOON_AMPS = (1.0, 0.5, 0.2)


def spoon_tap(n: int, gain: float) -> np.ndarray:
    """The spoon tapping the glass rim: spoon and jar ringing together, very short."""
    x = A.modes(n, SPOON_FREQS, SPOON_TAUS, SPOON_AMPS) + A.jar_ring(n, gain=0.6, damp=0.35, bright=1.4)
    return A.strike(x, 5000.0) * gain


def wet_thud(n: int, rand: A.Rand, pitch: float) -> np.ndarray:
    """Soft starter landing on something: a damped low-mid knock plus a short wet splat."""
    knock = A.strike(A.modes(n, [pitch, pitch * 1.62], [0.04, 0.025], [1.0, 0.4]), 700.0)
    splat = A.burst(n, rand, 0.03, 400.0, 2000.0) * 0.5
    return knock + splat


def starter_new() -> np.ndarray:
    """The empty jar filling with a new starter (ux-design section 14.5): a spoon touches the rim, a
    spoonful lands on the clean glass floor (an empty jar rings longer and brighter), and settles. It
    fits the 600 ms crossfade; band_snap follows when the band snaps on."""
    rand = A.Rand(306)
    n = A.n_of(0.9)
    x = np.zeros(n)
    A.place(x, spoon_tap(A.n_of(0.4), 0.12), 0.0)
    land = wet_thud(A.n_of(0.8), rand, 330.0) * 0.7
    land += A.strike(A.jar_ring(A.n_of(0.8), gain=0.35, damp=0.9, bright=1.2), 2500.0)
    A.place(x, land, 0.10)
    settle_n = A.n_of(0.3)
    settle = A.svf(rand.normal(settle_n), np.linspace(700.0, 350.0, settle_n), 2.5, "bp")
    settle *= A.env(settle_n, [(0.0, 0.0), (0.08, 1.0), (0.3, 0.0)])
    A.place(x, settle, 0.18, gain=0.12)
    x = A.filt(x, A.rbj("lowpass", 6000.0, 0.7))
    return A.finish(x, -24.0, fade_in=0.002, fade_out=0.15)


def main() -> None:
    A.write_wav("starter_new", starter_new())


if __name__ == "__main__":
    main()
