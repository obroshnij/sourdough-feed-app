"""Checks every file in assets/audio against docs/audio-direction.md, then the loudest overlaps the game
plays, and prints what it measures.

Per file: channels, rate, length, size, sample peak, true peak (4x), integrated and momentary-max
loudness (ITU-R BS.1770-4 K-weighting and gating, mono as one channel), spectral centroid, the share of
energy under 250 Hz (mostly lost on a phone speaker), 250 Hz to 4 kHz and above 4 kHz, attack (start to the
loudest 5 ms), tail (loudest point to 30 dB down) and the edge samples.

Overlaps (doc section 5, OD-56): the files mixed sample by sample at the times the game plays them, and
the 4x true peak of the sum on Master. The feed sequence (later and first feed, with and without hooch),
a Skip tried every 10 ms through a later feed, the discard ceremony, and fast taps through the Sfx pool.
Every time, fade, pool size and step-to-file map is read from the GDScript sources (UiRoot, JarAudio,
JarHold, JarLid, TouchGestures), never copied here, so a change there is checked here. A source line this
script can no longer read fails the check instead of being guessed.

6B (doc section 9): the screw lid's trips through JarLid's sound rules (a tick at each 45 degrees, lid_free,
lid_snug, lid_set, lid_rest), the rattle, the double tap's lift and put back, smell with the lid, and the
feed with the lid's automatic trip. The trip and hold times are the SIX_B consts below.

6C (doc section 10): spoonfuls and scoops at the densest the gap rule allows, with the scale's tare and target
beeps; the two pour loops held, caught at the target and tapped; the stir's circles and the scrape-down; the
lid screwed on at Close with the settle's band_snap after it. Three lengths must fit game times: scale_beep
inside the target's catch, one circle inside the Stir button's circle time, the scrape inside the scrape-down.
Until T2's hand_feed_view.gd exists, the SIX_C times are placeholders from ux-design 24.2 and 24.8 (printed as
such); once it exists, each must be read from the code.

6D (doc section 11): the jar tipped into the bowl, hooch then starter, crossfaded on every frame of a hooch
period; a bag's tip and pour with the next bag's tip swept over the first one's release, for every pair of
bags; the stir's circles at the gap rule's pace with the release scrape swept after the last; the close stir,
the scrape and the lid seated by the button's assist or by the carry, with the settle; a Skip of "Do it for
me" mid-pour; the entry's beep with the lid-off assist and the first bag; and lid_bump through the Sfx pool.
Every pour loop plays at full volume, the top of the rate rule (11.2). One length must fit a game time:
feed_scrape inside the spoon's 600 ms way out. Until jar_audio.gd's LOOPS names starter_pour (T2 has wired
6D), the SIX_D times are placeholders from ux-design 25 (printed as such); from then on each must be read
from the code.

Loops (6C's two pours and 6D's two, D-108): a loop file starts on silence (a fade-in head) and carries a smpl chunk
whose region runs to its last sample but one; the last sample is a guard equal to the loop's first. Its loudness
and peaks are measured on the loop playing on, and its wrap step must be an ordinary step of the loop.

Fails (exit 1) on: a missing or unexpected file, a file that isn't mono 16-bit WAV at 44.1 or 48 kHz, a
sample peak over -3 dBFS, a loudness more than 1 LU off its target, a first or last sample above -60 dBFS
(a loop: its first sample, its guard and its wrap), a loop region on a one-shot or none on a loop, a set over
2.5 MB of WAV (D-108), a 6C length longer than its game time, an overlap whose true peak is over 0 dBFS, or a
moment that needs more Sfx voices than the pool has (the mix assumes no steal). Needs numpy only: no ffmpeg.

Run: python3 -I art/audio/scripts/verify_audio.py
     python3 -I art/audio/scripts/verify_audio.py --mutant snap-at-tap
         Applies one mutation to jar_audio.gd in memory (a Skip's band_snap starts at the tap instead of
         when the Skip fade ends) and must FAIL. Proves the overlap check catches it.
"""
from __future__ import annotations

import ast
import math
import re
import sys
import wave
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import numpy as np  # noqa: E402

import audio_lib as A  # noqa: E402

# id: target LUFS (loudest 400 ms window). The doc's sound list is the source of these numbers.
MANIFEST = {
    **{f"bubble_pop_{i}": -34.0 for i in range(1, 7)},
    "glass_tink": -24.0,
    "starter_poke": -27.0,
    "lid_set": -26.0,
    "band_snap": -24.0,
    "feed_hooch": -23.0,
    "feed_discard": -21.0,
    "feed_scoop": -21.0,
    "feed_pour": -21.0,
    "feed_stir": -23.0,
    "smell_swell": -23.0,
    "ui_tap": -32.0,
    "ui_tick": -35.0,
    "ui_toggle_on": -32.0,
    "ui_toggle_off": -32.0,
    "sheet_open": -31.0,
    "sheet_close": -32.0,
    "event_chime": -23.0,
    "event_chime_soft": -26.0,
    "status_tick": -30.0,
    "starter_new": -24.0,
    "mold_found": -23.0,
    "mold_discard": -22.0,
    # 6B (section 9)
    "jar_lift": -28.0,
    "jar_set_down": -26.0,
    **{f"lid_thread_tick_{i}": -36.0 for i in range(1, 5)},
    "lid_free": -26.5,
    "lid_snug": -27.5,
    "lid_rattle": -28.0,
    "lid_rest": -27.0,
    # 6C (section 10)
    **{f"feed_spoon_{i}": -27.0 for i in range(1, 4)},
    **{f"feed_flour_{i}": -29.0 for i in range(1, 4)},
    **{f"stir_circle_{i}": -28.0 for i in range(1, 3)},
    "feed_scrape": -27.0,
    "scale_beep": -31.0,
    "hooch_pour": -28.0,
    "feed_water": -27.0,
    # 6D (section 11)
    "starter_pour": -28.0,
    "flour_pour": -29.0,
    **{f"bag_tip_{f}": -33.0 for f in ("white_bread", "whole_wheat", "rye", "spelt")},
    "lid_bump": -30.0,
}
# Loop files (section 10): measured on the loop playing on. Every other file is a one-shot.
LOOPS = ("hooch_pour", "feed_water", "starter_pour", "flour_pour")
SPOONS = tuple(f"feed_spoon_{i}" for i in range(1, 4))
SCOOPS = tuple(f"feed_flour_{i}" for i in range(1, 4))
CIRCLES = tuple(f"stir_circle_{i}" for i in range(1, 3))
BAG_TIPS = tuple(f"bag_tip_{f}" for f in ("white_bread", "whole_wheat", "rye", "spelt"))
# D-108: 2.5 MB of WAV sources. What ships is Godot's QOA import, about a quarter of that (section 4).
SET_LIMIT_BYTES = 2560 * 1024
AUDIO_SUFFIXES = (".wav", ".ogg", ".mp3", ".flac", ".aiff")
OVERLAP_CEILING_DB = 0.0
# The game moves the lid, the beats and the voice clock once per frame (JarLid, UiRoot._sleep,
# JarAudio.tick), so the overlaps are stepped at the rates the iPhone runs: 30 (the idle cap), 60 and 120.
FRAME_RATES = (30, 60, 120)
CONTINUOUS_STEP_S = 0.01

SRC = A.ROOT / "src"
UI_ROOT = SRC / "ui" / "ui_root.gd"
JAR_AUDIO = SRC / "view" / "jar_audio.gd"
TOUCH = SRC / "view" / "touch_gestures.gd"
JAR_LID = SRC / "view" / "jar_lid.gd"
JAR_HOLD = SRC / "view" / "jar_hold.gd"
# 6B times: key -> (file, const), each read from its file (audio-direction 9.5).
SIX_B = {
    "lift_s": (JAR_HOLD, "LIFT_S"),
    "set_down_s": (JAR_HOLD, "SET_DOWN_S"),
    "unscrew_s": (JAR_LID, "UNSCREW_S"),
    "carry_s": (JAR_LID, "CARRY_S"),
    "arc_s": (JAR_LID, "ARC_S"),
    "assist_s": (JAR_LID, "ASSIST_S"),
    "thread_gap_s": (JAR_AUDIO, "THREAD_GAP_S"),
}
LID_STEPS = 8  # 45 degree steps in the one turn (ux-design 23.6)
HAND_FEED_VIEW = SRC / "view" / "hand_feed_view.gd"
# 6C times: key -> (const, the placeholder used until hand_feed_view.gd exists). Once it exists, each const must
# be found in hand_feed_view.gd, jar_audio.gd or a script under src/ui/feed/ (the hold and the assists are shared
# by T2's view and T3's panel), and must have one value wherever it is. audio-direction 10.5.
SIX_C = {
    "catch_s": ("HOLD_CATCH_S", 0.4),         # ux 24.2: at the target the reading stops 400 ms
    "stir_fill_s": ("STIR_FILL_S", 3.0),      # ux 24.2: the Stir button fills the ring over 3 s
    "stir_circle_s": ("STIR_CIRCLE_S", 0.75), # one circle of the spoon while the Stir button fills the ring
    "scrape_s": ("SCRAPE_S", 1.0),            # ux 24.2: the scrape-down plays for 1 s
    "spoon_gap_s": ("SPOON_GAP_S", 0.2),      # JarAudio: at most one spoonful or scoop per this
    "pour_fade_s": ("POUR_FADE_S", 0.08),     # JarAudio: a pour loop's fade out (T2's 80 ms)
    "pour_tap_s": ("POUR_TAP_S", 0.15),       # JarAudio: a 1 g tap pours this long, then fades
    "snug_clear_s": ("SNUG_CLEAR_S", 0.05),   # JarAudio: band_snap never starts sooner than this after lid_snug
}
# 6D times: key -> (const, the placeholder used until T2 wires 6D's sounds, audio-direction 11.5). T2 has wired
# them once jar_audio.gd's LOOPS names starter_pour; from then on each const must be found in jar_audio.gd, a
# script in src/view/ or one under src/ui/feed/, with one value wherever it is.
SIX_D = {
    "tip_s": ("TIP_S", 0.18),                # ux 25.4: a bag or the jug tips over 180 ms; the stream starts as it ends
    "spoon_out_s": ("SPOON_OUT_S", 0.6),     # ux 25.4, 25.11: on release the spoon scrapes down and returns in 600 ms
    "close_stir_s": ("CLOSE_STIR_S", 1.0),   # architecture 17.5: the close stir, 2 circles over 1.0 s
}
SIX_D_SIGN = re.compile(r'const LOOPS\b[^\n]*"starter_pour"')
# How long the jar pours hooch before the starter comes in the 6D rows, and how long a bag pours.
HOOCH_LEAD_S = 0.6
BAG_POUR_S = 1.2
# Tap spacing for the 6C rows: a fast finger. Taps closer than SPOON_GAP_S are thinned by the gap rule anyway.
TAP_SPACING_S = 0.1
# The settle after a hand feed comes once the lid is on (ux 24.6); swept this far after lid_snug.
SETTLE_SWEEP_S = 0.3
SNAP_LINE = re.compile(r"_snap_at\s*=\s*_clock(?:\s*\+\s*(\w+))?")
MUTANTS = ("snap-at-tap",)


def read_wav(path: Path) -> tuple[np.ndarray, int]:
    with wave.open(str(path), "rb") as w:
        ch, sr, n = w.getnchannels(), w.getframerate(), w.getnframes()
        if w.getsampwidth() != 2:
            raise SystemExit(f"{path.name}: expected 16-bit PCM")
        x = np.frombuffer(w.readframes(n), "<i2").astype(np.float64) / 32768.0
    return (x if ch == 1 else x.reshape(-1, ch)), sr


def describe(x: np.ndarray, sr: int) -> dict:
    mono = x if x.ndim == 1 else x.mean(axis=1)
    spec = np.abs(np.fft.rfft(mono)) ** 2
    f = np.fft.rfftfreq(len(mono), 1.0 / sr)
    total = max(float(spec.sum()), 1e-30)
    w = max(int(0.005 * sr), 1)
    frames = len(mono) // w
    rms = np.sqrt((mono[:frames * w].reshape(frames, w) ** 2).mean(axis=1) + 1e-20)
    db = 20.0 * np.log10(rms)
    top = int(db.argmax())
    above = np.nonzero(db >= db[top] - 30.0)[0]
    return {
        "centroid": float((f * spec).sum() / total),
        "low": float(spec[f < 250.0].sum() / total),
        "mid": float(spec[(f >= 250.0) & (f < 4000.0)].sum() / total),
        "high": float(spec[f >= 4000.0].sum() / total),
        "attack_ms": top * 5.0,
        "tail_ms": (int(above.max()) - top) * 5.0,
    }


def db(v: float) -> float:
    return 20.0 * math.log10(max(abs(v), 1e-12))


# ------------------------------------------------------------------ reading the GDScript sources
class SourceError(Exception):
    """A value the overlap check needs could not be read from the game's code."""


def _number(expr: str, where: str) -> float:
    """A constant arithmetic expression such as `0.5` or `6.0 / 4.2`. Anything else is refused."""
    def ev(node: ast.AST) -> float:
        if isinstance(node, ast.Constant) and isinstance(node.value, (int, float)):
            return float(node.value)
        if isinstance(node, ast.UnaryOp) and isinstance(node.op, ast.USub):
            return -ev(node.operand)
        if isinstance(node, ast.BinOp) and isinstance(node.op, (ast.Add, ast.Sub, ast.Mult, ast.Div)):
            a, b = ev(node.left), ev(node.right)
            return {ast.Add: a + b, ast.Sub: a - b, ast.Mult: a * b, ast.Div: a / b if b else math.nan}[
                type(node.op)]
        raise SourceError(f"{where}: `{expr}` is not a plain number")
    try:
        return ev(ast.parse(expr.strip(), mode="eval").body)
    except SyntaxError as e:
        raise SourceError(f"{where}: `{expr}` is not a plain number") from e


def _const(src: str, name: str, file: Path) -> float:
    m = re.search(rf"^const {name}\s*:\s*(?:float|int)\s*=\s*([^#\n]+)", src, re.M)
    if m is None:
        raise SourceError(f"{file.name}: const {name} not found")
    return _number(m.group(1), f"{file.name} {name}")


def _block(src: str, start: str, file: Path) -> str:
    """The text from `start` to its closing bracket (const blocks) or to the next top-level func."""
    i = src.find(start)
    if i < 0:
        raise SourceError(f"{file.name}: `{start}` not found")
    if start.startswith("func "):
        j = src.find("\nfunc ", i + 1)
        return src[i:j if j >= 0 else len(src)]
    eq = src.find("=", i)
    opener = src.find("{" if "Dictionary" in start else "[", eq)
    if eq < 0 or opener < 0:
        raise SourceError(f"{file.name}: `{start}` has no value")
    closer = "}" if src[opener] == "{" else "]"
    depth = 0
    for k in range(opener, len(src)):
        depth += {src[opener]: 1, closer: -1}.get(src[k], 0)
        if depth == 0:
            return src[i:k + 1]
    raise SourceError(f"{file.name}: `{start}` never closes")


def _string_map(block: str, file: Path, name: str) -> dict[str, str]:
    pairs = dict(re.findall(r'&"(\w+)"\s*:\s*"(\w+)"', block))
    if not pairs:
        raise SourceError(f"{file.name}: {name} has no entries")
    return pairs


def read_timing(mutant: str = "") -> dict:
    """Every number the overlap check uses, read from the sources."""
    ui, ja = (p.read_text(encoding="utf-8") for p in (UI_ROOT, JAR_AUDIO))
    if mutant == "snap-at-tap":
        if len(SNAP_LINE.findall(ja)) != 1 or SNAP_LINE.search(ja).group(1) is None:
            raise SourceError("mutant snap-at-tap no longer applies: jar_audio.gd has no `_snap_at = _clock + X`")
        ja = SNAP_LINE.sub("_snap_at = _clock", ja)
    beats_block = _block(ui, "const FEED_BEATS", UI_ROOT)
    beats = [(s, _number(v, f"{UI_ROOT.name} FEED_BEATS")) for s, v in
             re.findall(r'\[\s*&"(\w+)"\s*,\s*([^\]]+?)\s*\]', beats_block)]
    if not beats:
        raise SourceError(f"{UI_ROOT.name}: FEED_BEATS has no beats")
    feed = _string_map(_block(ja, "const FEED: Dictionary", JAR_AUDIO), JAR_AUDIO, "FEED")
    feedback = _string_map(_block(ja, "const FEEDBACK: Dictionary", JAR_AUDIO), JAR_AUDIO, "FEEDBACK")
    for step in [s for s, _ in beats] + ["hooch", "settle"]:
        if step not in feed:
            raise SourceError(f"{JAR_AUDIO.name}: FEED has no file for the `{step}` step")
    for moment in ("mix", "tap"):
        if moment not in feedback:
            raise SourceError(f"{JAR_AUDIO.name}: FEEDBACK has no file for `{moment}`")
    snaps = SNAP_LINE.findall(ja)
    if len(snaps) != 1:
        raise SourceError(f"{JAR_AUDIO.name}: expected one `_snap_at = _clock ...` line, found {len(snaps)}")
    snap_delay = _const(ja, snaps[0], JAR_AUDIO) if snaps[0] else 0.0
    pitch_block = _block(ja, "const PITCH_CYCLE", JAR_AUDIO)
    pitch = [_number(v, f"{JAR_AUDIO.name} PITCH_CYCLE") for v in
             re.findall(r"-?[0-9.]+", pitch_block.split("=", 1)[1])]
    pitched = re.findall(r'file == "(\w+)"', _block(ja, "func _start(", JAR_AUDIO))
    six_b, six_b_from = {}, {}
    for key, (file, name) in SIX_B.items():
        if not file.exists():
            raise SourceError(f"{file.name} is missing (audio-direction 9.5)")
        six_b[key] = _const(ja if file == JAR_AUDIO else file.read_text(encoding="utf-8"), name, file)
        six_b_from[key] = f"{file.name} {name}"
    six_c, six_c_from = read_six_c(ja)
    six_d, six_d_from = read_six_d(ja)
    touch = TOUCH.read_text(encoding="utf-8")
    return {
        "six_b": six_b,
        "six_b_from": six_b_from,
        "six_c": six_c,
        "six_c_from": six_c_from,
        "six_c_built": HAND_FEED_VIEW.exists(),
        "six_d": six_d,
        "six_d_from": six_d_from,
        "six_d_built": SIX_D_SIGN.search(ja) is not None,
        # The snug rule as jar_audio.gd has it today (None until T2 adds it): the feed rows model the code.
        "snug_clear_now": (_const(ja, "SNUG_CLEAR_S", JAR_AUDIO)
                           if re.search(r"^const SNUG_CLEAR_S\b", ja, re.M) else None),
        "smell_s": _const(ui, "SMELL_S", UI_ROOT),
        "double_tap_s": _const(touch, "DOUBLE_TAP_MS", TOUCH) / 1000.0,
        "tap_max_s": _const(touch, "TAP_MAX_MS", TOUCH) / 1000.0,
        "beats": beats,
        "hooch_s": _const(ui, "FEED_HOOCH_S", UI_ROOT),
        "first_stretch": _const(ui, "FIRST_FEED_STRETCH", UI_ROOT),
        "feed": feed,
        "feedback": feedback,
        "sfx_pool": int(_const(ja, "SFX_POOL", JAR_AUDIO)),
        "max_pops": int(_const(ja, "MAX_POPS", JAR_AUDIO)),
        "steal_fade_s": _const(ja, "STEAL_FADE_S", JAR_AUDIO),
        "settle_fade_s": _const(ja, "SETTLE_FADE_S", JAR_AUDIO),
        "skip_fade_s": _const(ja, "SKIP_FADE_S", JAR_AUDIO),
        "snap_delay_s": snap_delay,
        "snap_name": snaps[0] or "0",
        "pitch": pitch or [1.0],
        "pitched": pitched,
    }


def read_six_c(jar_audio_src: str) -> tuple[dict, dict]:
    """The 6C times (audio-direction 10.5): the placeholders until hand_feed_view.gd exists, then each const
    from hand_feed_view.gd, jar_audio.gd or src/ui/feed/*.gd. A const that is missing, or that two files give
    different values, fails the check."""
    if not HAND_FEED_VIEW.exists():
        return ({k: v for k, (_, v) in SIX_C.items()}, {k: "placeholder" for k in SIX_C})
    sources = [(HAND_FEED_VIEW, HAND_FEED_VIEW.read_text(encoding="utf-8")), (JAR_AUDIO, jar_audio_src)]
    sources += [(f, f.read_text(encoding="utf-8")) for f in sorted((SRC / "ui" / "feed").glob("*.gd"))]
    values, where = {}, {}
    for key, (name, _) in SIX_C.items():
        found = []
        for file, src in sources:
            try:
                found.append((_const(src, name, file), file.name))
            except SourceError:
                continue
        if not found:
            raise SourceError(f"const {name} not found in hand_feed_view.gd, jar_audio.gd or src/ui/feed/ "
                              f"(audio-direction 10.5)")
        if len({v for v, _ in found}) > 1:
            raise SourceError(f"const {name} has different values: " + ", ".join(f"{f} {v:g}" for v, f in found))
        values[key], where[key] = found[0][0], f"{found[0][1]} {name}"
    return values, where


def read_six_d(jar_audio_src: str) -> tuple[dict, dict]:
    """The 6D times (audio-direction 11.5): the placeholders until jar_audio.gd's LOOPS names starter_pour, then
    each const from jar_audio.gd, src/view/*.gd or src/ui/feed/*.gd. A const that is missing, or that two files
    give different values, fails the check."""
    if SIX_D_SIGN.search(jar_audio_src) is None:
        return ({k: v for k, (_, v) in SIX_D.items()}, {k: "placeholder" for k in SIX_D})
    files = [f for f in sorted((SRC / "view").glob("*.gd")) if f != JAR_AUDIO]
    files += sorted((SRC / "ui" / "feed").glob("*.gd"))
    sources = [(JAR_AUDIO, jar_audio_src)] + [(f, f.read_text(encoding="utf-8")) for f in files]
    values, where = {}, {}
    for key, (name, _) in SIX_D.items():
        found = []
        for file, src in sources:
            try:
                found.append((_const(src, name, file), file.name))
            except SourceError:
                continue
        if not found:
            raise SourceError(f"const {name} not found in jar_audio.gd, src/view/ or src/ui/feed/ (audio-direction "
                              f"11.5; jar_audio.gd's LOOPS names starter_pour, so 6D is wired)")
        if len({v for v, _ in found}) > 1:
            raise SourceError(f"const {name} has different values: " + ", ".join(f"{f} {v:g}" for v, f in found))
        values[key], where[key] = found[0][0], f"{found[0][1]} {name}"
    return values, where


# ------------------------------------------------------------------ the overlap model
def _smoothstep(u: float) -> float:
    u = min(max(u, 0.0), 1.0)
    return u * u * (3.0 - 2.0 * u)


class Voice:
    """One sound on Master: a file from `start` (s), at `pitch`, with an optional linear fade (JarAudio fades
    volume linearly, then stops the player) that starts at `fade_at` and lasts `fade_s`."""

    def __init__(self, file: str, start: float, pitch: float = 1.0) -> None:
        self.file, self.start, self.pitch = file, start, pitch
        self.fade_at: float | None = None
        self.fade_s = 0.0

    def fade(self, at: float, seconds: float) -> None:
        if self.fade_at is None or at + seconds < self.fade_at + self.fade_s:
            self.fade_at, self.fade_s = at, seconds


def _signal(clips: dict, v: Voice, sr: int) -> np.ndarray:
    x = clips[v.file]
    if v.pitch != 1.0:
        x = np.interp(np.arange(int(len(x) / v.pitch)) * v.pitch, np.arange(len(x)), x)
    if v.fade_at is None:
        return x
    x = x.copy()
    i0 = int(round((v.fade_at - v.start) * sr))
    k = max(int(round(v.fade_s * sr)), 1)
    if i0 < len(x):
        i0 = max(i0, 0)
        end = min(len(x), i0 + k)
        x[i0:end] *= np.linspace(1.0, 0.0, k, endpoint=False)[:end - i0]
        x[end:] = 0.0
    return x


def render(clips: dict, voices: list[Voice], sr: int, t0: float = 0.0, t1: float | None = None) -> np.ndarray:
    if t1 is None:
        t1 = max(v.start + len(clips[v.file]) / sr / v.pitch for v in voices)
    out = np.zeros(int(math.ceil((t1 - t0) * sr)) + 1)
    for v in voices:
        x = _signal(clips, v, sr)
        i = int(round((v.start - t0) * sr))
        a, b = max(i, 0), min(len(out), i + len(x))
        if b > a:
            out[a:b] += x[a - i:b - i]
    return out


def _on_frame(x: float, fps: int | None) -> float:
    """The first frame at or after x (a beat waits for it, JarAudio.tick starts a voice on it)."""
    return x if fps is None else math.ceil(x * fps - 1e-9) / fps


# ------------------------------------------------------------------ the 6B lid (section 9.2)
class LidSounds:
    """JarLid's sound rules, fed the lid's trip value t (0 on, 1 free, 2 resting) once per frame, as World
    will: a tick at each k/8 crossed (variant k % 4 + 1, at most one per THREAD_GAP_S, extra crossings
    dropped), lid_free at 1 going up, lid_snug at 0 going down after t reached 1/8, lid_set at 1 from above
    after t reached 1.1, lid_rest at 2 after t was 1.9 or less."""

    def __init__(self, gap_s: float, t0: float = 0.0) -> None:
        self.gap = gap_s
        self.prev = t0
        self.last_tick = -1e9
        self.snug_armed = t0 >= 1.0 / LID_STEPS
        self.set_armed = t0 >= 1.1
        self.rest_armed = t0 <= 1.9
        self.voices: list[Voice] = []

    def step(self, now: float, cur: float) -> None:
        a, b = self.prev, cur
        self.prev = cur
        if a == b:
            return
        up = b > a
        marks = [k for k in range(1, LID_STEPS) if (a < k / LID_STEPS <= b if up else b <= k / LID_STEPS < a)]
        if marks and now - self.last_tick >= self.gap - 1e-9:
            k = marks[0] if up else marks[-1]
            self.voices.append(Voice(f"lid_thread_tick_{k % 4 + 1}", now))
            self.last_tick = now
        if up and a < 1.0 <= b:
            self.voices.append(Voice("lid_free", now))
        if not up and b <= 0.0 < a and self.snug_armed:
            self.voices.append(Voice("lid_snug", now))
            self.snug_armed = False
        if not up and b <= 1.0 < a and self.set_armed:
            self.voices.append(Voice("lid_set", now))
            self.set_armed = False
        if up and a < 2.0 <= b and self.rest_armed:
            self.voices.append(Voice("lid_rest", now))
            self.rest_armed = False
        self.snug_armed |= cur >= 1.0 / LID_STEPS
        self.set_armed |= cur >= 1.1
        self.rest_armed |= cur <= 1.9


def _ease(segments: list[tuple[float, float, float]], at: float, linear: bool = False) -> float:
    """t at `at` seconds into back-to-back segments (t_from, t_to, seconds), each eased with smoothstep (the
    automatic trips) or linear (a finger's steady twist)."""
    acc = 0.0
    for a, b, secs in segments:
        if at < acc + secs and secs > 0.0:
            u = (at - acc) / secs
            return a + (b - a) * (u if linear else _smoothstep(u))
        acc += secs
    return segments[-1][1]


def lid_path(segments: list[tuple[float, float, float]], start: float, fps: int | None,
             until: float | None = None, linear: bool = False) -> list[tuple[float, float]]:
    """(time, t) once per frame from `start` (on a frame) until the path ends or `until`; every 1 ms with fps
    None."""
    total = sum(s for _, _, s in segments)
    dt = 1.0 / fps if fps else 0.001
    out, k = [], 1
    while True:
        rel = k * dt
        now = start + rel
        if until is not None and now >= until - 1e-9:
            break
        out.append((now, _ease(segments, min(rel, total), linear)))
        if rel >= total:
            break
        k += 1
    return out


def lid_open(t: dict) -> list[tuple[float, float, float]]:
    b = t["six_b"]
    return [(0.0, 1.0, b["unscrew_s"]), (1.0, 2.0, b["carry_s"])]


def lid_close_from(t: dict, at: float) -> list[tuple[float, float, float]]:
    """The automatic trip back on from t = `at`: the carry for what is left of it, then the screw."""
    b = t["six_b"]
    segs = []
    if at > 1.0:
        segs.append((at, 1.0, b["carry_s"] * (at - 1.0)))
    segs.append((min(at, 1.0), 0.0, b["unscrew_s"] * min(at, 1.0)))
    return segs


def lid_voices(paths: list[list[tuple[float, float]]], t: dict, t0: float = 0.0) -> list[Voice]:
    sounds = LidSounds(t["six_b"]["thread_gap_s"], t0)
    for path in paths:
        for now, val in path:
            sounds.step(now, val)
    return sounds.voices


def feed_voices(t: dict, hooch: bool, stretch: float, skip_at: float | None = None,
                fps: int | None = None) -> list[Voice]:
    """The feed as UiRoot.play_feed_sequence() plays it after Mix (t = 0): the Mix tap and the sheet closing,
    hooch if present, each beat, then the settle (JarAudio.on_feed): a normal settle fades feed_stir over
    SETTLE_FADE_S and starts band_snap at once. A Skip at `skip_at` stops the beats, taps, fades every live
    feed step over SKIP_FADE_S, and starts band_snap after JarAudio's snap delay. The lid's automatic trip
    (section 9.4) opens from the first step into the jar and closes from wherever it is at the settle, with
    LidSounds' rules. With fps, every event lands on a frame and the lid moves one step per frame."""
    feed = t["feed"]
    v = [Voice(t["feedback"]["mix"], 0.0), Voice("sheet_close", 0.0)]
    steps = ([("hooch", t["hooch_s"])] if hooch else []) + t["beats"]
    starts, now = [], 0.0
    for step, secs in steps:
        starts.append((step, now))
        now = _on_frame(now + secs * stretch, fps)
    skipped = skip_at is not None and skip_at < now
    settle = skip_at if skipped else now
    lift_at = None
    for step, at in starts:
        if skipped and at >= skip_at:
            break
        v.append(Voice(feed[step], at))
        if step in ("hooch", "discard") and lift_at is None:
            lift_at = at
    feed_files = {f for s, f in feed.items() if s != "settle"}
    if skipped:
        v.append(Voice(t["feedback"]["tap"], settle))
        for x in v:
            if x.file in feed_files:
                x.fade(settle, t["skip_fade_s"])
        v.append(Voice(feed["settle"], settle + _on_frame(t["snap_delay_s"], fps)))
    else:
        for x in v:
            if x.file == feed["stir"]:
                x.fade(settle, t["settle_fade_s"])
        v.append(Voice(feed["settle"], settle))
    if lift_at is not None:
        opening = lid_path(lid_open(t), lift_at, fps, until=settle)
        reached = opening[-1][1] if opening else 0.0
        closing = lid_path(lid_close_from(t, reached), settle, fps) if reached > 0.0 else []
        v += lid_voices([opening, closing], t)
    return clear_snug(v, t["snug_clear_now"], fps)


def clear_snug(v: list[Voice], clear: float | None, fps: int | None) -> list[Voice]:
    """JarAudio's SNUG_CLEAR_S (section 10.2): a band_snap asked for less than SNUG_CLEAR_S after a lid_snug
    started waits until then (on a frame). One that starts before the snug can't be moved, and isn't."""
    if clear is None:
        return v
    snugs = [x.start for x in v if x.file == "lid_snug"]
    for x in v:
        if x.file == "band_snap":
            for s in snugs:
                if s <= x.start < s + clear - 1e-9:
                    x.start = _on_frame(s + clear, fps)
    return v


def _max_sfx_voices(clips: dict, voices: list[Voice], sr: int) -> int:
    ui = {"ui_tap", "ui_tick", "ui_toggle_on", "ui_toggle_off", "sheet_open", "sheet_close"}
    spans = [(x.start, x.start + len(clips[x.file]) / sr / x.pitch if x.fade_at is None
              else min(x.start + len(clips[x.file]) / sr / x.pitch, x.fade_at + x.fade_s))
             for x in voices if x.file not in ui]
    return max(sum(1 for a, b in spans if a <= s < b) for s, _ in spans)


def tap_storm(clips: dict, t: dict, file: str, spacing: float, count: int, sr: int) -> list[Voice]:
    """`count` taps `spacing` apart through the Sfx pool: when it is full the oldest voice fades over
    STEAL_FADE_S and the new sound starts as that fade ends (JarAudio.play). Pitch cycles as JarAudio's."""
    def end(x: Voice) -> float:
        e = x.start + len(clips[x.file]) / sr / x.pitch
        return e if x.fade_at is None else min(e, x.fade_at + x.fade_s)

    voices: list[Voice] = []
    for k in range(count):
        at = k * spacing
        pitch = t["pitch"][k % len(t["pitch"])] if file in t["pitched"] else 1.0
        live = [x for x in voices if end(x) > at]
        start = at
        if len(live) >= t["sfx_pool"]:
            oldest = min(live, key=lambda x: x.start)
            oldest.fade(at, t["steal_fade_s"])
            start = at + t["steal_fade_s"]
        voices.append(Voice(file, start, pitch))
    return voices


def _with_pops_in_phase(mix: np.ndarray, clips: dict, t: dict, until: int | None = None) -> np.ndarray:
    """The loudest MAX_POPS pops at full volume, each placed so its peak lands on the mix's peak in phase.
    With `until` (a sample), only a peak before it: no new pop starts once the jar or lid moves (9.2)."""
    out = mix.copy()
    pops = sorted((f for f in clips if f.startswith("bubble_pop_")), key=lambda f: -np.abs(clips[f]).max())
    for f in pops[:t["max_pops"]]:
        y = clips[f]
        p, q = int(np.argmax(np.abs(out[:until]))), int(np.argmax(np.abs(y)))
        sign = 1.0 if np.sign(out[p]) == np.sign(y[q]) else -1.0
        a = p - q
        lo, hi = max(a, 0), min(len(out), a + len(y))
        out[lo:hi] += sign * y[lo - a:hi - a]
    return out


def check_overlaps(clips: dict, sr: int, t: dict, failures: list[str]) -> None:
    rows: list[tuple[str, float]] = []
    tp = A.true_peak_db

    def pool_check(label: str, v: list[Voice]) -> None:
        n = _max_sfx_voices(clips, v, sr)
        if n > t["sfx_pool"]:
            failures.append(f"overlap {label}: needs {n} Sfx voices, the pool has {t['sfx_pool']}")

    def feed_row(label: str, hooch: bool, stretch: float) -> None:
        worst = (-math.inf, 0)
        for fps in FRAME_RATES:
            v = feed_voices(t, hooch, stretch, fps=fps)
            pool_check(f"{label} at {fps} fps", v)
            worst = max(worst, (tp(render(clips, v, sr)), fps))
        rows.append((f"{label}, {worst[1]} fps", worst[0]))

    def skip_sweep(hooch: bool, fps: int | None) -> tuple[float, float]:
        """A Skip on every frame (or every 10 ms with fps None) until the settle. Sample peaks pick the
        candidates, then the true peak of the loudest few. Returns (true peak, Skip time)."""
        length = max(x.start for x in feed_voices(t, hooch, 1.0, fps=fps))  # the last sound
        step = CONTINUOUS_STEP_S if fps is None else 1.0 / fps
        cands = []
        for k in range(1, int(length / step) + 1):
            at = k * step
            v = feed_voices(t, hooch, 1.0, skip_at=at, fps=fps)
            if not any(x.file == t["feedback"]["tap"] and x.start == at for x in v):
                break  # the settle came first: a Skip from here does nothing
            if fps is not None:
                pool_check(f"Skip at {at:.3f} s, {fps} fps", v)
            win = render(clips, v, sr, at - 0.01, at + 1.0)
            cands.append((float(np.abs(win).max()), at, v))
        if not cands:
            return -math.inf, 0.0
        cands.sort(key=lambda c: -c[0])
        top = [c for c in cands if c[0] >= cands[0][0] * 10 ** (-1.0 / 20.0)][:8]
        return max((tp(render(clips, v, sr)), at) for _, at, v in top)

    feed_row("later feed", False, 1.0)
    feed_row("later feed with hooch", True, 1.0)
    feed_row(f"first feed (x{t['first_stretch']:.2f})", False, t["first_stretch"])
    feed_row(f"first feed with hooch (x{t['first_stretch']:.2f})", True, t["first_stretch"])
    # Skip (the pill shows from the second feed on, so stretch 1), on every frame until the settle.
    for hooch in (False, True):
        worst = max((*skip_sweep(hooch, fps), fps) for fps in FRAME_RATES)
        rows.append((f"Skip{' with hooch' if hooch else ''}, worst at {worst[1]:.3f} s, {worst[2]} fps "
                     f"(snap +{t['snap_delay_s'] * 1000:.0f} ms)", worst[0]))
    cont = skip_sweep(False, None)
    six_b_rows = check_6b(clips, sr, t, pool_check)
    six_c_rows = check_6c(clips, sr, t, pool_check)
    check_6c_lengths(clips, sr, t, failures)
    six_d_rows = check_6d(clips, sr, t, pool_check)
    check_6d_lengths(clips, sr, t, failures)

    ceremony = [Voice("sheet_close", 0.0), Voice("mold_discard", 0.0)]
    rows.append(("discard ceremony", tp(render(clips, ceremony, sr))))
    for f in ("glass_tink", "starter_poke"):
        storm = tap_storm(clips, t, f, 0.01, 20, sr)
        rows.append((f"{f} every 10 ms (pool {t['sfx_pool']})", tp(render(clips, storm, sr))))
    pokes = render(clips, tap_storm(clips, t, "starter_poke", 0.1, 10, sr), sr)
    rows.append((f"starter_poke every 100 ms + {t['max_pops']} pops in phase",
                 tp(_with_pops_in_phase(pokes, clips, t))))

    print(f"overlaps, from src: beats {', '.join(f'{s} {v:g}' for s, v in t['beats'])}; hooch {t['hooch_s']:g}; "
          f"lid: JarLid; settle fade {t['settle_fade_s']:g}; "
          f"skip fade {t['skip_fade_s']:g}; Skip snap at +{t['snap_name']} ({t['snap_delay_s']:g} s); "
          f"pool {t['sfx_pool']}, steal {t['steal_fade_s']:g}, pops {t['max_pops']}")
    b, src = t["six_b"], t["six_b_from"]
    print("6B, from src: " + "; ".join(f"{k} {b[k]:g} ({src[k]})" for k in b)
          + f"; double tap {t['double_tap_s']:g} s, tap {t['tap_max_s']:g} s, smell {t['smell_s']:g} s")
    c, src = t["six_c"], t["six_c_from"]
    print("6C, " + ("from src" if t["six_c_built"] else "placeholders until hand_feed_view.gd exists") + ": "
          + "; ".join(f"{k} {c[k]:g}" + ("" if src[k] == "placeholder" else f" ({src[k]})") for k in c))
    d, src = t["six_d"], t["six_d_from"]
    print("6D, " + ("from src" if t["six_d_built"] else "placeholders until jar_audio.gd's LOOPS has starter_pour")
          + ": " + "; ".join(f"{k} {d[k]:g}" + ("" if src[k] == "placeholder" else f" ({src[k]})") for k in d))
    print(f"{'overlap':<62}{'TP dBFS':>9}{'margin':>8}")
    for label, peak in rows + six_b_rows + six_c_rows + six_d_rows:
        print(f"{label:<62}{peak:>9.2f}{OVERLAP_CEILING_DB - peak:>8.2f}")
        if peak > OVERLAP_CEILING_DB:
            failures.append(f"overlap {label}: true peak {peak:.2f} dBFS is over {OVERLAP_CEILING_DB:.0f}")
    print(f"info: in continuous time (no frame grid), the worst Skip is {cont[0]:.2f} dBFS at "
          f"{cont[1]:.2f} s (audio-direction section 9.6). Not a pass or fail.")


def check_6b(clips: dict, sr: int, t: dict, pool_check) -> list[tuple[str, float]]:
    """The 6B rows (section 9.6), each the worst over the frame rates (and the swept times). Pops are off
    while the lid or the jar moves (section 9.2), so only the double tap's first tap brings its own pops."""
    tp = A.true_peak_db
    b = t["six_b"]
    rows: list[tuple[str, float]] = []

    def loudest(mixes) -> tuple[float, str]:
        """Sample peaks pick the candidates, then the true peak of the loudest few (as the Skip sweep)."""
        cands = sorted(((float(np.abs(x).max()), note, x) for note, x in mixes), key=lambda c: -c[0])
        top = [c for c in cands if c[0] >= cands[0][0] * 10 ** (-1.0 / 20.0)][:8]
        return max((tp(x), note) for _, note, x in top)

    def worst_of(label: str, cases) -> None:
        def mixes():
            for note, v in cases:
                pool_check(f"{label} {note}", v)
                yield note, render(clips, v, sr)
        best = loudest(mixes())
        rows.append((f"{label}, worst {best[1]}", best[0]))

    def twists(close: bool):
        for fps in FRAME_RATES:
            for turn_s in (0.1, 0.2, 0.35, 0.6, 1.0):  # a full turn's drag, from a flick to a slow twist
                if close:  # carried back and seated, then screwed on at once
                    p0 = lid_path([(2.0, 1.0, 0.3)], 0.0, fps, linear=True)
                    p1 = lid_path([(1.0, 0.0, turn_s)], p0[-1][0], fps, linear=True)
                    v = lid_voices([p0, p1], t, 2.0)
                else:  # twisted off, then the arc to its spot right away
                    p0 = lid_path([(0.0, 1.0, turn_s)], 0.0, fps, linear=True)
                    p1 = lid_path([(1.0, 2.0, b["arc_s"])], p0[-1][0], fps)
                    v = lid_voices([p0, p1], t)
                yield f"{turn_s:g} s turn, {fps} fps", v

    worst_of("6B lid: twist off and arc", twists(False))
    worst_of("6B lid: seat and twist on", twists(True))

    def trips():
        half = b["assist_s"] / 2.0
        for fps in FRAME_RATES:
            for name, segs in (("auto", lid_open(t)), ("assist", [(0.0, 1.0, half), (1.0, 2.0, half)])):
                opened = lid_path(segs, 0.0, fps)
                back = [(c, a, s) for a, c, s in reversed(segs)]
                yield f"{name} open, {fps} fps", lid_voices([opened], t)
                yield f"{name} close, {fps} fps", lid_voices([lid_path(back, 0.0, fps)], t, 2.0)

    worst_of("6B lid: automatic and assist trips", trips())

    gap = t["double_tap_s"]
    rattles = [Voice("lid_rattle", k * gap) for k in range(4)]
    worst_of("6B lid: rattle on every tap", [(f"{gap:g} s apart", rattles)])

    def smell_cases():
        open_s = b["unscrew_s"] + b["carry_s"]
        for fps in FRAME_RATES:
            for k in range(0, int(open_s * fps) + 2):  # smell starts with the trip, or waits for it
                at = k / fps
                opened = lid_path(lid_open(t), 0.0, fps)
                end = _on_frame(at + t["smell_s"], fps)
                closed = lid_path(lid_close_from(t, 2.0), max(end, opened[-1][0]), fps)
                yield f"smell at +{at:.3f} s, {fps} fps", [Voice("smell_swell", at)] + lid_voices([opened, closed], t)

    worst_of("6B lid: smell with the trip", smell_cases())

    def double_taps(first: str, then: str, delay: float):
        """The first tap's sound at 0, then `then` at the second release plus `delay`, swept over every frame
        a double tap can take (TouchGestures)."""
        for fps in FRAME_RATES:
            for k in range(2, int((gap + t["tap_max_s"]) * fps) + 1):
                at = k / fps + _on_frame(delay, fps)
                yield f"{then} at +{at:.3f} s, {fps} fps", [Voice(first, 0.0), Voice(then, at)]

    worst_of("6B hold: tink, then lift", double_taps("glass_tink", "jar_lift", 0.0))
    worst_of("6B hold: tink, then put back", double_taps("glass_tink", "jar_set_down", b["set_down_s"]))
    for then, delay in (("jar_lift", 0.0), ("jar_set_down", b["set_down_s"])):
        def poked(then=then, delay=delay):
            for note, v in double_taps("starter_poke", then, delay):
                moves = int(round((v[1].start - delay) * sr))  # the second release: the jar starts to move
                yield note, _with_pops_in_phase(render(clips, v, sr), clips, t, moves + 1)
        best = loudest(poked())
        rows.append((f"6B hold: poke + {t['max_pops']} pops in phase, then {then.split('_', 1)[1]}, worst "
                     f"{best[1].split(' at ')[1]}", best[0]))
    return rows


def check_6c_lengths(clips: dict, sr: int, t: dict, failures: list[str]) -> None:
    """The 6C files whose length must fit a game time (section 10.5)."""
    c, src = t["six_c"], t["six_c_from"]
    checks = [("scale_beep", c["catch_s"], "the target's catch", src["catch_s"]),
              *((f, c["stir_circle_s"], "one circle at the Stir button's pace", src["stir_circle_s"])
                for f in CIRCLES),
              ("feed_scrape", c["scrape_s"], "the scrape-down", src["scrape_s"])]
    for file, limit, what, where in checks:
        length = len(clips[file]) / sr
        print(f"6C length: {file} {length:.3f} s within {what}, {limit:.3f} s ({where})")
        if length > limit + 1e-9:
            failures.append(f"6C length: {file} is {length:.3f} s, longer than {what} ({limit:.3f} s, {where})")


def check_6c(clips: dict, sr: int, t: dict, pool_check) -> list[tuple[str, float]]:
    """The 6C rows (section 10.6), each the worst over the frame rates and the swept times. Pops are off for the
    whole hand feed (section 10.2), so none are mixed in."""
    tp = A.true_peak_db
    c = t["six_c"]
    gap, fade, tap = c["spoon_gap_s"], c["pour_fade_s"], c["pour_tap_s"]
    rows: list[tuple[str, float]] = []

    def worst_of(label: str, cases) -> None:
        cands = []
        for note, v in cases:
            pool_check(f"{label} {note}", v)
            x = render(clips, v, sr)
            cands.append((float(np.abs(x).max()), note, x))
        cands.sort(key=lambda q: -q[0])
        top = [q for q in cands if q[0] >= cands[0][0] * 10 ** (-1.0 / 20.0)][:8]
        best = max((tp(x), note) for _, note, x in top)
        rows.append((f"{label}, worst {best[1]}", best[0]))

    def stream(files: tuple, beep_at_start: bool):
        """A crossing on every frame (a dense assist, or taps faster than the gap), thinned to one sound per
        SPOON_GAP_S, variants in turn; the target beep swept over every frame within 0.3 s of the last one."""
        for fps in FRAME_RATES:
            times = [0.0]
            while len(times) < 12:
                times.append(_on_frame(times[-1] + gap, fps))
            base = [Voice(files[k % len(files)], at) for k, at in enumerate(times)]
            if beep_at_start:
                base.append(Voice("scale_beep", 0.0))
            end = times[-1]
            for j in range(-int(0.3 * fps), int(0.3 * fps) + 1):
                yield f"beep {j / fps:+.3f} s from the last, {fps} fps", base + [Voice("scale_beep", end + j / fps)]

    def pour(file: str, beep: bool):
        for fps in FRAME_RATES:
            held = _on_frame(1.6, fps)
            again = _on_frame(held + c["catch_s"], fps)
            first, second = Voice(file, 0.0), Voice(file, again)
            first.fade(held, fade)
            second.fade(_on_frame(again + 1.0, fps), fade)
            v = [first, second] + ([Voice("scale_beep", 0.0), Voice("scale_beep", held)] if beep else [])
            yield f"held, caught and held on, {fps} fps", v
            taps = []
            for k in range(8):
                at = _on_frame(k * TAP_SPACING_S, fps)
                x = Voice(file, at)
                x.fade(_on_frame(at + tap, fps), fade)
                taps.append(x)
            yield f"1 g taps {TAP_SPACING_S:g} s apart, {fps} fps", taps

    def stir():
        for fps in FRAME_RATES:
            for each in (c["stir_circle_s"], 0.3, 0.15):  # the button's pace, a brisk hand, a frantic one
                count = int(math.ceil(c["stir_fill_s"] / each - 1e-9))
                v = [Voice(CIRCLES[k % len(CIRCLES)], _on_frame(k * each, fps)) for k in range(count)]
                v.append(Voice("feed_scrape", _on_frame(c["stir_fill_s"], fps)))
                yield f"a circle every {each:g} s, {fps} fps", v

    def close():
        b = t["six_b"]
        for fps in FRAME_RATES:
            trips = []
            for turn_s in (0.1, 0.35, 1.0):  # carried onto the mouth and seated, then screwed on
                p0 = lid_path([(2.0, 1.0, 0.3)], 0.0, fps, linear=True)
                p1 = lid_path([(1.0, 0.0, turn_s)], p0[-1][0], fps, linear=True)
                trips.append((f"{turn_s:g} s turn", lid_voices([p0, p1], t, 2.0)))
            half = b["assist_s"] / 2.0
            trips.append(("assist", lid_voices([lid_path([(2.0, 1.0, half), (1.0, 0.0, half)], 0.0, fps)], t, 2.0)))
            for name, v in trips:
                snug = next(x.start for x in v if x.file == "lid_snug")
                for k in range(int(SETTLE_SWEEP_S * fps) + 1):
                    yield (f"{name}, settle +{k / fps:.3f} s, {fps} fps",
                           clear_snug(v + [Voice(t["feed"]["settle"], snug + k / fps)], c["snug_clear_s"], fps))

    worst_of("6C discard: spoonfuls and the target beep", stream(SPOONS, False))
    worst_of("6C flour: scoops, tare and target beeps", stream(SCOOPS, True))
    worst_of("6C water: the pour loop and the beeps", pour("feed_water", True))
    worst_of("6C hooch: the pour loop", pour("hooch_pour", False))
    worst_of("6C stir: circles, then the scrape-down", stir())
    worst_of("6C close: lid_snug, then the settle", close())
    return rows


def check_6d_lengths(clips: dict, sr: int, t: dict, failures: list[str]) -> None:
    """The 6D file whose length must fit a game time (section 11.5)."""
    d, src = t["six_d"], t["six_d_from"]
    length = len(clips["feed_scrape"]) / sr
    print(f"6D length: feed_scrape {length:.3f} s within the spoon's way out, {d['spoon_out_s']:.3f} s "
          f"({src['spoon_out_s']})")
    if length > d["spoon_out_s"] + 1e-9:
        failures.append(f"6D length: feed_scrape is {length:.3f} s, longer than the spoon's way out "
                        f"({d['spoon_out_s']:.3f} s, {src['spoon_out_s']})")


def check_6d(clips: dict, sr: int, t: dict, pool_check) -> list[tuple[str, float]]:
    """The 6D rows (section 11.6), each the worst over the frame rates and the swept times. Every pour loop
    plays at full volume (0 dB), the top of the rate rule (11.2), so a slower stream is quieter than its row.
    Pops are off for the whole hand feed, so none are mixed in."""
    tp = A.true_peak_db
    c, d, b = t["six_c"], t["six_d"], t["six_b"]
    fade, gap, tap, tip = c["pour_fade_s"], c["spoon_gap_s"], c["pour_tap_s"], d["tip_s"]
    rows: list[tuple[str, float]] = []

    def worst_of(label: str, cases) -> None:
        cands = []
        for note, v in cases:
            pool_check(f"{label} {note}", v)
            x = render(clips, v, sr)
            cands.append((float(np.abs(x).max()), note, x))
        cands.sort(key=lambda q: -q[0])
        top = [q for q in cands if q[0] >= cands[0][0] * 10 ** (-1.0 / 20.0)][:8]
        best = max((tp(x), note) for _, note, x in top)
        rows.append((f"{label}, worst {best[1]}", best[0]))

    def loop(file: str, start: float, stop: float, fade_s: float = fade) -> Voice:
        v = Voice(file, start)
        v.fade(stop, fade_s)
        return v

    def pour_out():
        """The jar tipped: the hooch first, then the starter, crossfaded at every frame of one hooch period (the
        assist's 120 g/s or a hand, both at full volume); then 1 g taps on Pour out."""
        for fps in FRAME_RATES:
            for k in range(int(0.5 * fps) + 1):
                sw = _on_frame(HOOCH_LEAD_S + k / fps, fps)
                yield (f"starter from {sw:.3f} s, {fps} fps",
                       [loop("hooch_pour", 0.0, sw), loop("starter_pour", sw, _on_frame(sw + 1.6, fps))])
            taps = []
            for k in range(8):
                at = _on_frame(k * TAP_SPACING_S, fps)
                taps.append(loop("starter_pour", at, _on_frame(at + tap, fps)))
            yield f"1 g taps {TAP_SPACING_S:g} s apart, {fps} fps", taps

    def bags():
        """Bag A tips and pours, then bag B's tip swept over every frame from 0.1 s before A's release to 0.4 s
        after it (the assist's next arc overlaps the return; a hand can't be faster), for every pair of bags."""
        for fps in FRAME_RATES:
            for a in BAG_TIPS:
                for bb in BAG_TIPS:
                    pour_at = _on_frame(tip, fps)
                    release = _on_frame(pour_at + BAG_POUR_S, fps)
                    first = [Voice(a, 0.0), loop("flour_pour", pour_at, release)]
                    for j in range(-int(0.1 * fps), int(0.4 * fps) + 1):
                        tb = release + j / fps
                        second = [Voice(bb, tb), loop("flour_pour", _on_frame(tb + tip, fps),
                                                      _on_frame(tb + tip + 1.0, fps))]
                        yield f"{a[8:]} then {bb[8:]} at {j / fps:+.3f} s, {fps} fps", first + second

    def stir():
        """Circles at a slow hand's pace, the assist's 0.3 s and a fast 0.1 s (any pace under the gap is the same),
        thinned to one per SPOON_GAP_S (play_land), then the release scrape swept over 0.3 s after the last circle."""
        for fps in FRAME_RATES:
            for each in (0.75, 0.3, 0.1):
                times: list[float] = []
                k = 0
                while len(times) < 8:
                    at = _on_frame(k * each, fps)
                    if not times or at - times[-1] >= gap - 1e-9:
                        times.append(at)
                    k += 1
                base = [Voice(CIRCLES[i % len(CIRCLES)], at) for i, at in enumerate(times)]
                for j in range(int(0.3 * fps) + 1):
                    yield (f"a circle every {each:g} s, scrape +{j / fps:.3f} s, {fps} fps",
                           base + [Voice("feed_scrape", times[-1] + j / fps)])

    def close():
        """The close stir (2 circles over CLOSE_STIR_S), the scrape as the spoon leaves, then the lid: the
        button's assist (carry and screw over ASSIST_S), or the carried lid seated from 20 mm above the mouth
        and screwed by a twist of 0.1 or 0.35 s or the 1.0 s self-screw. The lid starts anywhere in the spoon's way
        out; the settle swept after lid_snug."""
        cs = d["close_stir_s"]
        half = b["assist_s"] / 2.0
        for fps in FRAME_RATES:
            stir_v = [Voice(CIRCLES[0], 0.0), Voice(CIRCLES[1], _on_frame(cs / 2.0, fps)),
                      Voice("feed_scrape", _on_frame(cs, fps))]
            for k in range(int(d["spoon_out_s"] / 0.05) + 1):
                start = _on_frame(cs + k * 0.05, fps)
                trips = [("button", lid_voices([lid_path([(2.0, 1.0, half), (1.0, 0.0, half)], start, fps)], t, 2.0))]
                # A twist (linear) or the self-screw (eased, 1.0 s per architecture 17.5).
                for turn_s, twist in ((0.1, True), (0.35, True), (1.0, False)):
                    p0 = lid_path([(1.15, 1.0, 0.15)], start, fps)
                    p1 = lid_path([(1.0, 0.0, turn_s)], p0[-1][0], fps, linear=twist)
                    trips.append((f"carry, {turn_s:g} s {'twist' if twist else 'self-screw'}",
                                  lid_voices([p0, p1], t, 1.15)))
                for name, v in trips:
                    snug = next(x.start for x in v if x.file == "lid_snug")
                    for s in range(0, int(SETTLE_SWEEP_S * fps) + 1, max(1, fps // 30)):
                        yield (f"{name} from +{k * 0.05:.2f} s, settle +{s / fps:.3f} s, {fps} fps",
                               clear_snug(stir_v + v + [Voice(t["feed"]["settle"], snug + s / fps)],
                                          c["snug_clear_s"], fps))

    def skip():
        """A Skip of "Do it for me" mid-pour: the live loop fades over POUR_FADE_S, then the lid's assist puts the
        lid on and the settle follows, swept after lid_snug."""
        half = b["assist_s"] / 2.0
        for fps in FRAME_RATES:
            for file in ("hooch_pour", "starter_pour", "flour_pour", "feed_water"):
                at = _on_frame(1.0, fps)
                lid = lid_voices([lid_path([(2.0, 1.0, half), (1.0, 0.0, half)], at, fps)], t, 2.0)
                snug = next(x.start for x in lid if x.file == "lid_snug")
                for s in range(0, int(SETTLE_SWEEP_S * fps) + 1, max(1, fps // 30)):
                    yield (f"{file}, settle +{s / fps:.3f} s, {fps} fps",
                           clear_snug([loop(file, 0.0, at)] + lid + [Voice(t["feed"]["settle"], snug + s / fps)],
                                      c["snug_clear_s"], fps))

    def entry():
        """The scale's display comes on with its beep at 550 ms (ux 25.11) while the player already presses a
        bag: the lid-off assist runs first (ux 25.4), then the bag arcs (350 ms), tips and pours."""
        half = b["assist_s"] / 2.0
        for fps in FRAME_RATES:
            for k in range(int(0.6 * fps) + 1):
                press = k / fps
                lid = lid_voices([lid_path([(0.0, 1.0, half), (1.0, 2.0, half)], press, fps)], t)
                tb = _on_frame(press + b["assist_s"] + 0.35 - tip, fps)
                v = [Voice("scale_beep", 0.55), Voice(BAG_TIPS[0], tb),
                     loop("flour_pour", _on_frame(tb + tip, fps), _on_frame(tb + tip + 1.0, fps))]
                yield f"press at {press:.3f} s, {fps} fps", lid + v

    worst_of("6D pour out: hooch, then starter", pour_out())
    worst_of("6D flour: a bag, then the next bag's tip", bags())
    worst_of("6D stir: circles at the gap, the release scrape", stir())
    worst_of("6D close: stir, scrape, the lid, the settle", close())
    worst_of("6D Skip mid-pour: fade, the lid, the settle", skip())
    worst_of("6D entry: beep, lid-off assist, first bag", entry())
    storm = tap_storm(clips, t, "lid_bump", 0.01, 20, sr)
    rows.append((f"6D lid_bump every 10 ms (pool {t['sfx_pool']})", tp(render(clips, storm, sr))))
    return rows


# ------------------------------------------------------------------ main
def check_loop(name: str, x: np.ndarray, region: tuple[int, int] | None, failures: list[str]) -> np.ndarray | None:
    """A loop file (section 10.1): silent first sample, a smpl region from after the head to the last sample
    but one, a guard sample equal to the loop's first, and a wrap step no bigger than the loop's own steps.
    Returns the loop's body, or None when the region is unusable."""
    if region is None:
        failures.append(f"{name}: a loop file needs a smpl loop region")
        return None
    begin, end = region
    if not (0 < begin < end == len(x) - 1):
        failures.append(f"{name}: loop region {begin} to {end} must run from after the head to the last sample "
                        f"but one ({len(x) - 1})")
        return None
    if x[end] != x[begin]:
        failures.append(f"{name}: the guard sample differs from the loop's first")
    if db(float(x[0])) > -60.0:
        failures.append(f"{name}: first sample above -60 dBFS ({db(float(x[0])):.1f})")
    body = x[begin:end]
    steps = np.abs(np.diff(np.concatenate((body, body[:1]))))
    if (steps < steps[-1]).mean() > 0.999:
        failures.append(f"{name}: the wrap step is larger than 99.9% of the loop's steps (a click)")
    return body


def main(argv: list[str] | None = None) -> int:
    argv = sys.argv[1:] if argv is None else argv
    mutant = ""
    if argv[:1] == ["--mutant"] and len(argv) == 2 and argv[1] in MUTANTS:
        mutant = argv[1]
        print(f"MUTANT {mutant}: jar_audio.gd changed in memory (a Skip's band_snap starts at the tap)")
    elif argv:
        print(f"usage: verify_audio.py [--mutant {'|'.join(MUTANTS)}]")
        return 2
    folder = A.OUT
    failures: list[str] = []
    found = {p.stem: p for p in sorted(folder.glob("*")) if p.suffix in AUDIO_SUFFIXES}
    for name in sorted(set(found) - set(MANIFEST)):
        failures.append(f"{found[name].name}: not in the manifest (add it to the doc and to MANIFEST)")
    total_bytes = 0
    clips: dict[str, np.ndarray] = {}
    rate = A.SR
    print(f"{'file':<22}{'ch':>3}{'s':>6}{'KB':>7}{'peak':>7}{'TP':>7}{'int':>7}{'mom':>7}{'target':>8}"
          f"{'cent Hz':>9}{'<250':>6}{'mid':>6}{'>4k':>6}{'att ms':>8}{'tail ms':>8}  edges")
    for name, target in MANIFEST.items():
        path = folder / f"{name}.wav"
        if not path.exists():
            failures.append(f"{name}.wav: missing")
            continue
        total_bytes += path.stat().st_size
        x, sr = read_wav(path)
        ch = 1 if x.ndim == 1 else x.shape[1]
        if ch != 1:
            failures.append(f"{name}: files are mono")
            x = x.mean(axis=1)
        clips[name], rate = x, sr
        region = A.read_loop(path)
        measured, edges = x, ""
        if name in LOOPS:
            body = check_loop(name, x, region, failures)
            if body is not None:
                measured = np.tile(body, 4)
                # The overlap rows play a loop for as long as they need, then fade it (section 10.2).
                clips[name] = np.concatenate((x[:region[1]], np.tile(body, int(math.ceil(8.0 * sr / len(body))))))
                steps = np.abs(np.diff(np.concatenate((body, body[:1]))))
                edges = (f"first {db(float(x[0])):.0f} dBFS, loop {region[0]} to {region[1]}, wrap step "
                         f"{(steps < steps[-1]).mean():.0%} rank")
        elif region is not None:
            failures.append(f"{name}: a one-shot carries a smpl loop region {region}")
        peak = db(float(np.abs(x).max()))
        tp = A.loop_true_peak_db(measured[:len(measured) // 4]) if name in LOOPS and edges else A.true_peak_db(x)
        integ = A.integrated_lufs(measured, sr)
        mom = A.momentary_max_lufs(measured, sr)
        d = describe(measured[:len(measured) // 4] if edges else x, sr)
        e0, e1 = db(float(x[0])), db(float(x[-1]))
        if not edges and (e0 > -60.0 or e1 > -60.0):
            failures.append(f"{name}: edge sample above -60 dBFS (first {e0:.1f}, last {e1:.1f})")
        edges = edges or f"first {e0:.0f} dBFS, last {e1:.0f} dBFS"
        if sr not in (44100, 48000):
            failures.append(f"{name}: sample rate {sr}")
        if peak > -3.0:
            failures.append(f"{name}: sample peak {peak:.2f} dBFS is over -3")
        if abs(mom - target) > 1.0 and not (tp > -3.5 and mom < target):
            failures.append(f"{name}: momentary {mom:.1f} LUFS, target {target:.1f}")
        limited = " (peak-limited)" if tp > -3.5 and mom < target - 1.0 else ""
        print(f"{name:<22}{ch:>3}{len(x) / sr:>6.2f}{path.stat().st_size / 1024:>7.1f}{peak:>7.1f}{tp:>7.1f}"
              f"{integ:>7.1f}{mom:>7.1f}{target:>8.1f}{d['centroid']:>9.0f}{d['low']:>6.0%}{d['mid']:>6.0%}"
              f"{d['high']:>6.0%}{d['attack_ms']:>8.0f}{d['tail_ms']:>8.0f}  {edges}{limited}")
    print(f"set size {total_bytes / 1024:.1f} KB of {SET_LIMIT_BYTES / 1024:.0f} KB")
    if total_bytes > SET_LIMIT_BYTES:
        failures.append(f"set is {total_bytes} bytes, over {SET_LIMIT_BYTES}")
    if set(MANIFEST) <= set(clips):
        try:
            t = read_timing(mutant)
            check_overlaps(clips, rate, t, failures)
        except (SourceError, OSError) as e:
            failures.append(f"overlap check could not read the game's code: {e}")
    else:
        failures.append("overlap check skipped: files are missing")
    for f in failures:
        print("FAIL", f)
    print("RESULT:", "PASS" if not failures else f"FAIL ({len(failures)})")
    return 0 if not failures else 1


if __name__ == "__main__":
    sys.exit(main())
