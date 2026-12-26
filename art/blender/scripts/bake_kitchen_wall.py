"""Kitchen wall: a curved, baked backdrop that holds over the whole camera orbit
(art-direction.md §10, §17, §18). Headless, deterministic:
    /Applications/Blender.app/Contents/MacOS/Blender -b -P art/blender/scripts/bake_kitchen_wall.py
Options (after a bare "--"):
    --samples N          Cycles bake samples (default 256)
    --preview-samples N  Cycles samples for the check sheets and the yaw 0 check (default 48)
    --no-preview         skip the check sheets and the yaw 0 check
    --coverage-only      only run the camera coverage checks (numpy, no baking), the held jar's included
    --fine               run the jar band sweep at a finer step (yaw 1.5, pitch 1.25 degrees, 21 x 36 rays)

Writes:
    assets/3d/kitchen_wall.glb         node Kitchen_Wall: one mesh, one surface, one placeholder
                                       material M_Kitchen_Wall. UV0 is the atlas below.
    assets/textures/kitchen_wall.png   1024 x 640 RGB atlas: the day look, stored like the old flat
                                       card's texture (§17): scene-linear radiance with the sRGB curve,
                                       no tonemap, pre-blurred by the preview lens.
                                         rows   0..451  the arc, +-67 degrees (row 0 = wall top, y 0.807;
                                                        row 4 = y 0.80, the Phase 3 top)
                                         rows 456..551  the cabinet front (456 = just under the counter,
                                                        516 = y -0.45, 551 = the foot, y -1.10)
                                         rows 556..591  the left side return, turned on its side
                                         rows 596..631  the right side return, turned on its side
                                                        (column 0 = its top, 1023 = its foot; the first
                                                        row is the seam with the arc)
                                         rows 452..455, 552..555, 592..595, 632..639: edge padding
                                       Every island starts on a multiple of 4 rows (VRAM blocks). Rows
                                       4..451 and 456..515 hold the Phase 3 atlas's rows 0..447 and
                                       452..511 on the same texel grid over the surface (D-078).
    assets/textures/kitchen_wall_night.png  512 x 320 gray, same atlas layout at half size: the
                                       night lamp's light alone (§18), luminance normalized so the
                                       brightest arc texel is 1, stored as its square root.
    art/previews/kitchen_wall_check.png        six frames at the home distance (unshaded wall, no DOF)
    art/previews/kitchen_wall_bands_check.png  six frames in the shortest jar band (160 pt on an
                                       iPhone 17 Pro Max): camera rays that miss the set render magenta

The shape: an arc of a circle centered 0.65 m in front of the jar, radius 1.10 m. Its back is at
z = -0.45 m, exactly where the flat card stood, so the yaw 0 look is unchanged. At +-67 degrees the
arc reaches the base-cabinet front (x = +-1.012 m, z = 0.22), which closes the space under the
counter's front edge. D-078 wraps the wall on to +-82 degrees: two side returns come forward past the
counter's front edge and run from the wall top down to y -1.10, and the cabinet front runs down to
-1.10 as well. The wall top rises 7 mm, to 0.807 m, for a held pinch at the far corner of the rubber
bands. The far camera of the shortest jar bands (1.5 m, frustum widened) then never sees past the
set. That camera can leave the circle near a side return: back-face culling makes the near return
see-through, as it must be (§18.2).
Colors (Phase 8, D-128): direction B "Cobalt Morning", cobalt tiles with warm off-white grout and
cabinet paint, baked under B's lights and world (the palette block below, art-direction §25.8.4).
Godot axes in comments (+Y up, the jar front faces +Z). Blender: (x, -z, y).
"""

import math
import os
import re
import sys
import tempfile
import time

import bmesh
import bpy
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import build_jar as bj  # noqa: E402
import bake_kitchen_set as bks  # noqa: E402  (PNG writer, sRGB curve, blur; no side effects)

REPO = bj.REPO
TEX = os.path.join(REPO, "assets", "textures")
WALL_PNG = os.path.join(TEX, "kitchen_wall.png")
NIGHT_PNG = os.path.join(TEX, "kitchen_wall_night.png")
GLB_OUT = os.path.join(REPO, "assets", "3d", "kitchen_wall.glb")
SHEET_OUT = os.path.join(REPO, "art", "previews", "kitchen_wall_check.png")
BANDS_OUT = os.path.join(REPO, "art", "previews", "kitchen_wall_bands_check.png")
RIG_GD = os.path.join(REPO, "src", "view", "orbit_camera.gd")

# --- Shape (Godot meters, jar axis at x = z = 0, counter top at y = 0) -------------------
WALL_CZ = 0.65            # circle center, Godot z: in front of the jar
WALL_R = 1.10             # radius. Back of the arc = WALL_R - WALL_CZ = 0.45 m, where the card was
CAB_Z = 0.22              # the arc meets the cabinet front here, 20 mm behind the counter edge
WALL_BOT = -0.02          # the arc's foot, 2 cm into the counter slab, so it never shows a crack
ROW_M = (0.80 - WALL_BOT) / 448.0   # the Phase 3 arc rows: 1.83 mm each, from y 0.80 down
TOP_ROWS = 4              # D-078: 4 more rows on top (a held pinch in a rubber-band corner sees 0.8006 m)
WALL_TOP = 0.80 + TOP_ROWS * ROW_M  # 0.8073 m
FOOT = -1.10              # D-078: the side returns and the cabinet front run down to here
CAB_TOP = -0.03           # just inside the slab (its underside is at -0.035)
CAB_BOT = -0.45           # the cabinet's Phase 3 atlas rows end here; the rest runs on to FOOT
DOOR_BOT = -0.80          # the doors end here; a recessed toe kick runs down to FLOOR_Y
FLOOR_Y = -0.90           # a real counter stands 0.90 m tall: under this the set shows the floor's tone
SEGMENTS = 64             # the arc: 2.1 degrees per column, chord error 0.2 mm
SIDE_SEGMENTS = 7         # each side return (67 to 82 degrees): 2.1 degrees per column, as the arc
CAB_COLUMNS = 8
HALF_W = math.sqrt(WALL_R ** 2 - (WALL_CZ - CAB_Z) ** 2)          # 1.012 m
END = math.atan2(HALF_W, WALL_CZ - CAB_Z)                          # 67.0 degrees: the arc's ends
WRAP_DEG = 82.0                                                    # D-078: the side returns' ends
WRAP = math.radians(WRAP_DEG)
ARC_LEN = WALL_R * 2.0 * END                                       # 2.57 m
SIDE_LEN = WALL_R * (WRAP - END)                                   # 0.288 m each
# A side return's vertex rows match the cabinet's corner and the arc's foot: no T-junctions.
SIDE_ROWS_Y = (FOOT, CAB_BOT, CAB_TOP, WALL_BOT, WALL_TOP)

# --- Atlas ---------------------------------------------------------------------------------
ATLAS_W, ATLAS_H = 1024, 640
WALL_ROWS = 448 + TOP_ROWS            # the arc: 2.5 mm per texel along it, 1.8 mm up the wall
CAB_ROW0, CAB_ROWS = 456, 60          # cabinet front, y -0.03 to -0.45 (7 mm per row)
CABX_ROW0, CABX_ROWS = 516, 36        # cabinet front, y -0.45 to -1.10 (18 mm per row), no UV seam
SIDE_ROW0 = {-1: 556, 1: 596}         # side returns on their side: u = height, v = angle
SIDE_ROWS = 36                        # 8 mm per row along the arc, 1.9 mm per column down it
PAD_ROWS = ((452, 454, 451), (454, 456, 456), (552, 554, 551), (554, 556, 556),
            (592, 594, 591), (594, 596, 596), (632, 640, 631))   # (first, end, copy of row)
PHASE3_ROWS = ((TOP_ROWS, 0, 448), (CAB_ROW0, 452, 60))         # (row here, Phase 3 row, rows)

# --- Palette: direction B "Cobalt Morning" (D-128, art-direction §25.4 and §25.8.4) ----------
# Phase 3 to 7 was sage tile #A3B69F / #97AB91, grout #DCD4C4, cabinet #D6CCBA. B keeps the kitchen
# cozy with warm off-whites around the cobalt: grout and cabinet both sit at hue 40, and the floor
# tone and the night lamp stay warm oak and #FFD7A8. Nothing here is under hue 25 at S over 50% (§2.3).
TILE_A, TILE_B = "#2F4E7A", "#3A5C8C"   # glazed cobalt, two tones
GROUT = "#E8E2D6"                       # warm off-white
CABINET = "#ECE8E0"                     # warm white paint; reads darker in the counter's shade
# B's lights and world as multipliers of the signed-off rig (bj.setup_lights_camera: key KEY_W, fill
# 0.16, rim 0.85 and top 0.15 of it). The day wall is baked under them, so it matches the jar that T2
# lights with the same values in Godot (§25.4). The night bake is the lamp alone, as before.
LIGHTS_B = {"Key": ("#FAF3E8", 1.30, 1.00), "Fill": ("#E4EBF5", 1.15, 0.16),
            "Rim": ("#F2F6FC", 1.25, 0.85), "Top": ("#F7F8FA", 1.10, 0.15)}
WORLD_B = ("#EEF0F2", "#4E545C", 1.10)  # world top, bottom, strength multiplier


def apply_palette():
    """The kitchen's tile and grout go into build_jar's color table, which mat_wall_tiles() reads, so
    every script that draws the wall (build_jar.py's previews, build_places.py's proofing box bake) draws
    B's tiles. render_p8_directions.py still swaps in each direction's own and restores them."""
    bj.C["tile_a"], bj.C["tile_b"] = TILE_A, TILE_B
    bj.C["grout"] = GROUT


apply_palette()


def apply_lights_b(sc):
    """B's light colors, energies and world on a scene built with bj.setup_lights_camera and
    bj.setup_world (the same recipe as render_p8_directions.apply_direction)."""
    for ob in sc.objects:
        if ob.type == "LIGHT" and ob.name in LIGHTS_B:
            hexc, mul, base = LIGHTS_B[ob.name]
            ob.data.color = bj.hexcol(hexc)[:3]
            ob.data.energy = bj.KEY_W * base * mul
    nodes = sc.world.node_tree.nodes
    top, bottom, wmul = WORLD_B
    nodes["Background"].inputs["Strength"].default_value = bj.WORLD_STRENGTH * wmul
    for nd in nodes:
        if nd.bl_idname == "ShaderNodeMix":
            ins = [s for s in nd.inputs if s.type == "RGBA"]
            ins[0].default_value = bj.hexcol(bottom)
            ins[1].default_value = bj.hexcol(top)


# --- Bake ----------------------------------------------------------------------------------
BAKE_PX_PER_M = 500.0     # 2 mm texels before the blur
BLUR_SIGMA_M = bks.BLUR_SIGMA_M      # 8 mm at the back, as the card (§17)
BLUR_STEP_M = 0.002       # the lens blur blends fixed-sigma passes at most 2 mm apart
LENS_D, LENS_FOCUS = bj.CAM_DIST, 0.556   # preview pose: camera to jar, focus distance (§7)
CAB_SIGMA_M = 0.005       # the cabinet front sits nearer than focus: less blur
CAB_DOOR_W = 0.60         # doors centered on the jar, drawer line 0.15 m under the counter top
FLOOR = "#7A6450"         # warm oak floor tone, darker than the counter (seen only in the rubber bands)
SIDE_MARGIN_M = 0.07      # a side return is blurred with this much of the arc beyond its seam (3 sigma)
NIGHT_LAMP = (-0.10, 0.46, -0.26)   # Godot: a short under-cabinet LED bar above-left of the jar (§3)
NIGHT_LAMP_SIZE = (0.30, 0.03)      # meters along x and z; it faces straight down
NIGHT_COLOR = "#FFD7A8"
HOME_DIST = 0.68          # in-game home distance on a typical phone (set_jar_region)


def g2b(x, y, z):
    """Godot point to Blender."""
    return (x, -z, y)


def arc_point(psi):
    """Godot (x, z) of the wall at angle psi (radians from the back, + toward +x)."""
    return WALL_R * math.sin(psi), WALL_CZ - WALL_R * math.cos(psi)


def wall_xz(psi):
    """arc_point, with the arc's ends snapped to the cabinet front's corners, so the arc, the side
    returns and the cabinet share those positions exactly."""
    if abs(abs(psi) - END) < 1e-12:
        return math.copysign(HALF_W, psi), CAB_Z
    return arc_point(psi)


def jar_to_wall(psi):
    return np.sqrt(WALL_R ** 2 - 2.0 * WALL_CZ * WALL_R * np.cos(psi) + WALL_CZ ** 2)


# =============================================================================
# Coverage: cast rays from the camera poses (pure numpy)
# =============================================================================
TH = math.tan(math.radians(33.4 / 2.0))
JAR_CENTER = np.array([0.0, 0.1018, 0.0])
CLEARANCE = 0.02          # D-049: OrbitCamera keeps the camera this far above the counter top
UP = np.array([0.0, 1.0, 0.0])

# Screens (pt) and the jar regions UiRoot sends: the main region (HUD plate bottom to action bar top)
# at 100% and 150% text, the band top (safe top + 8) and the tallest band a sheet leaves.
# Sources: tests/unit/view/test_orbit_camera.gd and QA's layout matrix (Mac estimates).
SCREENS = (
    ("iPhone SE", 375.0, 667.0, ((172.0, 587.0), (181.0, 587.0)), 28.0, 378.0),
    ("iPhone 17e", 390.0, 844.0, ((199.0, 730.0), (208.0, 730.0)), 55.0, 494.0),
    ("iPhone 17 Pro", 402.0, 874.0, ((214.0, 760.0), (223.0, 760.0)), 70.0, 509.0),
    ("iPhone 17 Pro Max", 440.0, 956.0, ((214.0, 842.0), (223.0, 842.0)), 70.0, 591.0),
)
JAR_BAND_MIN = 160.0      # ux-design §3, D-062: the shortest band a sheet leaves above it
JAR_BAND_STEP = 24.0
STARTER_TOPS = (0.036, 0.085, 0.134)   # starter_top_y: unhealthy, at_peak, maximum rise
STARTER_LEVELS = (0.030, 0.042)


def rig_constants():
    """OrbitCamera's framing constants, read from T2's script so this check follows the real rig."""
    txt = open(RIG_GD).read()
    out = {}
    for name in ("FOV_DEG", "JAR_EXTENT_M", "FRAME_MARGIN", "FIT_DIST_MIN", "FIT_DIST_MAX",
                 "COUNTER_CLEARANCE_M", "YAW_LIMIT", "YAW_BAND", "PITCH_MIN", "PITCH_MAX", "PITCH_BAND",
                 "ZOOM_MAX", "ZOOM_BAND", "HOME_YAW", "HOME_PITCH", "BUBBLES_YAW", "BUBBLES_PITCH",
                 "BUBBLES_DIST_M", "SURFACE_PITCH", "DEV_ORBIT_DEG", "DEV_DIST_MUL", "DEV_STILL_YAW"):
        m = re.search(r"^const %s: float = (-?[0-9.]+)" % name, txt, re.M)
        if m is None:
            raise SystemExit("bake_kitchen_wall: no const %s in %s" % (name, RIG_GD))
        out[name] = float(m.group(1))
    # D-079 lowers the mold close-up's pitch, down to MOLD_PITCH_MIN, until a closed lid no longer hides
    # the top. Before D-079 the pitch is a fixed 38; the defaults sweep the D-079 range either way.
    for name, default in (("MOLD_PITCH", 38.0), ("MOLD_PITCH_MIN", 10.0)):
        m = re.search(r"^const %s: float = (-?[0-9.]+)" % name, txt, re.M)
        out[name] = float(m.group(1)) if m else default
    m = re.search(r"^const JAR_CENTER: Vector3 = Vector3\(([^)]*)\)", txt, re.M)
    if m is None:
        raise SystemExit("bake_kitchen_wall: no const JAR_CENTER in %s" % RIG_GD)
    out["JAR_CENTER"] = np.array([float(v) for v in m.group(1).split(",")])
    return out


def first_hit(pos, D, counter_half_x):
    """The nearest front face each ray meets: 0 none (the sky shows), 1 counter top, 2 counter front
    edge, 3 counter end, 4 cabinet front, 5 the arc, 6 a side return. pos (P, 1, 3), D (P, R, 3).
    Back faces are culled, so the wall counts where a ray leaves the circle: a camera outside the
    circle sees through the near side. Returns (surface id, hit y, wall angle in degrees or nan)."""
    cf, cb, ct = -bj.COUNTER_FRONT_Y, -bj.COUNTER_BACK_Y, bj.COUNTER_T
    px, py, pz = pos[..., 0], pos[..., 1], pos[..., 2]
    dx, dy, dz = D[..., 0], D[..., 1], D[..., 2]
    best = np.full(D.shape[:2], np.inf)
    sid = np.zeros(D.shape[:2], np.int8)
    hy = np.full(D.shape[:2], np.nan)

    def take(t, ok, k, y):
        ok = ok & (t > 0.0) & (t < best)
        best[ok] = t[ok]
        sid[ok] = k
        hy[ok] = y[ok]

    with np.errstate(divide="ignore", invalid="ignore"):
        t = -py / dy
        x, z = px + t * dx, pz + t * dz
        take(t, (py > 0.0) & (np.abs(x) <= counter_half_x) & (z >= cb - 0.02) & (z <= cf), 1, 0.0 * t)
        t = (cf - pz) / dz
        x, y = px + t * dx, py + t * dy
        take(t, (pz > cf) & (np.abs(x) <= counter_half_x) & (y <= 0.0) & (y >= -ct), 2, y)
        for s in (-1.0, 1.0):
            t = (s * counter_half_x - px) / dx
            y, z = py + t * dy, pz + t * dz
            take(t, (s * px > counter_half_x) & (y <= 0.0) & (y >= -ct) & (z >= cb) & (z <= cf), 3, y)
        t = (CAB_Z - pz) / dz
        x, y = px + t * dx, py + t * dy
        take(t, (pz > CAB_Z) & (np.abs(x) <= HALF_W) & (y < -ct) & (y >= FOOT), 4, y)
        ox, oz = px, pz - WALL_CZ
        a = dx * dx + dz * dz
        b = 2.0 * (ox * dx + oz * dz)
        c = ox * ox + oz * oz - WALL_R ** 2
        disc = b * b - 4.0 * a * c
        t = (-b + np.sqrt(np.maximum(disc, 0.0))) / (2.0 * a)
        x, y, z = px + t * dx, py + t * dy, pz + t * dz
        psi = np.arctan2(x, WALL_CZ - z)
        arc = np.abs(psi) <= END + 1e-9
        side = ~arc & (np.abs(psi) <= WRAP + 1e-9)
        on = (disc >= 0.0) & (y <= WALL_TOP)
        take(t, on & arc & (y >= WALL_BOT), 5, y)
        take(t, on & side & (y >= FOOT), 6, y)
        ang = np.where(sid >= 5, np.degrees(np.abs(psi)), np.nan)
    return sid, hy, ang


def rig_rays(yaw, pitch, dist, tgt, sx, sy, aspect, scale, shift, counter_half_x):
    """Cast a ray grid from P camera poses, as OrbitCamera.apply_pose() places the camera: target +
    direction x distance, held CLEARANCE over the counter, looking at the target. KEEP_HEIGHT frustum,
    widened by scale and shifted by shift (fractions of the screen height). sx, sy: (R,) NDC."""
    yr, pr = np.radians(yaw), np.radians(pitch)
    back = np.stack([np.cos(pr) * np.sin(yr), np.sin(pr), np.cos(pr) * np.cos(yr)], 1)
    pos = tgt + back * dist[:, None]
    pos[:, 1] = np.maximum(pos[:, 1], CLEARANCE)
    f = tgt - pos
    f /= np.linalg.norm(f, axis=1, keepdims=True)
    r = np.cross(f, UP)
    r /= np.linalg.norm(r, axis=1, keepdims=True)
    u = np.cross(r, f)
    D = f[:, None, :] + r[:, None, :] * (sx * aspect * TH * scale)[None, :, None] \
        + u[:, None, :] * ((sy - 2.0 * shift) * TH * scale)[None, :, None]
    return pos, first_hit(pos[:, None, :], D, counter_half_x)


class Tally:
    """Misses and what the rays saw, split into poses within the orbit limits and rubber-band poses."""

    def __init__(self, name):
        self.name = name
        self.rays = 0
        self.poses = 0
        self.miss = {True: 0, False: 0}
        self.worst = {True: (0.0, None), False: (0.0, None)}
        self.ang = {True: 0.0, False: 0.0}
        self.top = -9.0
        self.low = 9.0
        self.side = {True: 0, False: 0}
        self.cab_low = {True: 0, False: 0}
        self.outside = 0
        self.dmax = 0.0
        self.t0 = time.time()

    def add(self, pos, hits, in_limits, tags, dist):
        sid, hy, ang = hits
        self.rays += sid.size
        self.poses += sid.shape[0]
        self.dmax = max(self.dmax, float(dist.max()))
        self.outside += int((np.hypot(pos[:, 0], pos[:, 2] - WALL_CZ) > WALL_R).sum())
        miss = (sid == 0).sum(axis=1)
        wall = sid >= 5
        if wall.any():
            self.top = max(self.top, float(np.nanmax(np.where(wall, hy, np.nan))))
        part = sid >= 4
        if part.any():
            self.low = min(self.low, float(np.nanmin(np.where(part, hy, np.nan))))
        for lim in (True, False):
            sel = in_limits == lim
            if not sel.any():
                continue
            self.miss[lim] += int(miss[sel].sum())
            a = ang[sel]
            if np.isfinite(a).any():
                self.ang[lim] = max(self.ang[lim], float(np.nanmax(a)))
            self.side[lim] += int((sid[sel] == 6).sum())
            self.cab_low[lim] += int(((sid[sel] == 4) & (hy[sel] < CAB_BOT)).sum())
            fr = miss[sel] / float(sid.shape[1])
            i = int(np.argmax(fr))
            if fr[i] > self.worst[lim][0]:
                self.worst[lim] = (float(fr[i]), [t for t, s in zip(tags, sel) if s][i])

    def report(self):
        print("COVERAGE %s: %d rays from %d poses (%.1f s). Camera up to %.2f m from its target, outside the "
              "wall circle in %d poses. Widest wall angle seen %.1f deg within the limits, %.1f in the rubber "
              "bands (arc end %.1f, side returns to %.1f). Highest wall point seen %.3f m (top %.3f), lowest "
              "point seen %.3f m (foot %.2f). Rays on a side return %d / %d, on the cabinet below y %.2f %d / %d "
              "(within the limits / rubber bands)."
              % (self.name, self.rays, self.poses, time.time() - self.t0, self.dmax, self.outside,
                 self.ang[True], self.ang[False], math.degrees(END), WRAP_DEG, self.top, WALL_TOP,
                 self.low, FOOT, self.side[True], self.side[False], CAB_BOT, self.cab_low[True],
                 self.cab_low[False]))
        for lim, label in ((True, "within the limits"), (False, "only in the rubber bands past the limits")):
            w = self.worst[lim]
            print("COVERAGE %s misses %s: %d%s" % (self.name, label, self.miss[lim],
                                                    "" if not self.miss[lim] else
                                                    " (worst pose %.2f%% of its rays: %s)" % (100 * w[0], w[1])))


def coverage_poses():
    out = []
    for yaw in np.arange(-78, 78.1, 2.0):              # +-70 plus the 8 degree band
        for pitch in np.arange(-10, 40.1, 2.5):        # -5..35 plus the 5 degree band
            for d in (0.25, 0.4, 0.58, 0.7, 0.82, 0.92):   # 2.2x zoom ... 360x640 phone zoomed out
                # (frame shift, screen fraction a sheet covers): no sheet, then sheets
                for fs, cover in ((-0.05, 0.0), (0.0, 0.0), (0.1, 0.2), (0.2, 0.4), (0.3, 0.6)):
                    out.append((yaw, pitch, d, fs, cover, JAR_CENTER, "orbit"))
    for lvl in (0.030, 0.042):
        y = 0.008 + 0.55 * lvl
        off = np.array([-0.0737, 0.012, 0.1386])
        n = float(np.linalg.norm(off))
        out.append((math.degrees(math.atan2(off[0], off[2])), math.degrees(math.asin(off[1] / n)),
                    n, 0.3, 0.6, np.array([0.0, y, 0.0]), "bubbles"))
    out.append((0.0, 4.0, 0.30, 0.3, 0.6, np.array([0.0, 0.06, 0.0]), "height"))
    out.append((0.0, 50.0, 0.36, 0.3, 0.6, np.array([0.0, 0.15, 0.0]), "top"))
    out.append((0.0, 76.0, 0.20, 0.3, 0.6, np.array([0.0, 0.09, -0.004]), "surface"))
    return out


def coverage_check(counter_half_x):
    """The general sweep (§18.1): yaw +-78, pitch -10..40, distance 0.25..0.92 m, three aspect ratios,
    no sheet or a sheet over 20 to 60% of the screen, and the focus presets. Rays under the HUD plate
    (top 17%), the action bar (bottom 12.5%) or a sheet are skipped. The camera keeps its clearance
    over the counter (D-049). Returns the misses within the limits."""
    tally = Tally("general sweep")
    sx, sy = [a.ravel() for a in np.meshgrid(np.linspace(-1, 1, 11), np.linspace(-1, 1, 21))]
    poses = coverage_poses()
    groups = {}
    for p in poses:
        groups.setdefault((p[3], p[4]), []).append(p)
    for (fs, cover), ps in groups.items():
        vis = (sy >= -1 + 2 * max(cover, 0.125)) & (sy <= 1 - 2 * 0.17)
        yaw = np.array([p[0] for p in ps])
        pitch = np.array([p[1] for p in ps])
        dist = np.array([p[2] for p in ps])
        tgt = np.array([p[5] for p in ps])
        lim = np.array([p[6] != "orbit" or (abs(p[0]) <= 70 and -5 <= p[1] <= 35) for p in ps])
        tags = [(p[6], float(p[0]), float(p[1]), p[2], fs) for p in ps]
        for aspect in (390.0 / 844.0, 9.0 / 16.0, 3.0 / 4.0):
            pos, hits = rig_rays(yaw, pitch, dist, tgt, sx[vis], sy[vis], aspect, 1.0, fs, counter_half_x)
            tally.add(pos, hits, lim, tags, dist)
    tally.report()
    return tally.miss[True]


def jar_framing(region_top, region_h, screen_h, rig):
    """OrbitCamera.set_jar_region(): (home distance, frustum scale, frame shift)."""
    th = math.tan(math.radians(rig["FOV_DEG"]) * 0.5)
    frac = min(max(region_h / screen_h, 0.05), 1.0)
    fit = rig["JAR_EXTENT_M"] / (2.0 * th * frac * (1.0 - 2.0 * rig["FRAME_MARGIN"]))
    home = min(max(fit, rig["FIT_DIST_MIN"]), rig["FIT_DIST_MAX"])
    return home, max(fit / rig["FIT_DIST_MAX"], 1.0), 0.5 - (region_top + region_h * 0.5) / screen_h


def rig_poses(home, rig, fine):
    """Every pose the rig can hold at this home distance: (yaw, pitch, distance, target, in limits, kind).
    The free orbit over its limits and rubber bands at six zooms (the held pinch band past 1x and 2.2x
    included), and every focus preset of OrbitCamera.focus_pose() at three starter heights (the mold
    close-up at every pitch D-079 can pick)."""
    ylim, yb = rig["YAW_LIMIT"], rig["YAW_BAND"]
    p0, p1, pb = rig["PITCH_MIN"], rig["PITCH_MAX"], rig["PITCH_BAND"]
    zmax, zb = rig["ZOOM_MAX"], rig["ZOOM_BAND"]
    ystep, pstep = (1.5, 1.25) if fine else (2.0, 2.5)
    out = []
    for yaw in np.arange(-(ylim + yb), ylim + yb + 1e-6, ystep):
        for pitch in np.arange(p0 - pb, p1 + pb + 1e-6, pstep):
            lim = abs(yaw) <= ylim + 1e-9 and p0 - 1e-9 <= pitch <= p1 + 1e-9
            for zoom in (1.0 / (1.0 + zb), 1.0, 1.3, 1.7, zmax, zmax * (1.0 + zb)):
                out.append((yaw, pitch, home / zoom, JAR_CENTER, lim and 1.0 <= zoom <= zmax, "orbit"))
    floor = 0.008
    for top in STARTER_TOPS:
        mid = max(floor + 0.55 * STARTER_LEVELS[0], top * 0.5)
        out.append((rig["BUBBLES_YAW"], rig["BUBBLES_PITCH"], rig["BUBBLES_DIST_M"],
                    np.array([0.0, max(mid, top - 0.020), 0.0]), True, "bubbles"))
        for pitch in np.arange(rig["MOLD_PITCH_MIN"], rig["MOLD_PITCH"] + 1e-6, 1.0):
            out.append((-20.0, pitch, 0.17, np.array([0.0, top + 0.006, 0.0]), True, "mold"))
        out.append((0.0, rig["SURFACE_PITCH"], math.hypot(0.194, 0.0524), np.array([0.0, top, -0.004]),
                    True, "surface"))
        for lvl in STARTER_LEVELS:
            out.append((0.0, 4.0, 0.30, np.array([0.0, (floor + lvl + top) * 0.5, 0.0]), True, "height"))
    out.append((0.0, 50.0, 0.36, np.array([0.0, 0.15, 0.0]), True, "top"))
    dev = home * rig["DEV_DIST_MUL"]
    half = rig["DEV_ORBIT_DEG"] * 0.5
    for yaw in np.arange(rig["HOME_YAW"] - half, rig["HOME_YAW"] + half + 1e-6, 2.0):
        out.append((yaw, rig["HOME_PITCH"], dev, JAR_CENTER, True, "development"))
    out.append((rig["DEV_STILL_YAW"], rig["HOME_PITCH"], dev, JAR_CENTER, True, "development still"))
    out.append((rig["HOME_YAW"], rig["HOME_PITCH"], home, JAR_CENTER, True, "home"))
    return out


def band_coverage_check(counter_half_x, fine=False):
    """D-078: the jar regions the game really sends, on each screen. The default framing (the main
    region between the HUD plate and the action bar; every ray of the screen counted, as if the plate
    and the bar were clear) and every jar band a sheet leaves, from 160 pt to the tallest, in 24 pt
    steps (rays from the screen top to the sheet's top edge: the HUD tucks away). Each framing runs
    every rig pose (rig_poses). Returns the misses, within the limits plus in the rubber bands."""
    rig = rig_constants()
    assert abs(rig["COUNTER_CLEARANCE_M"] - CLEARANCE) < 1e-9, "the rig's counter clearance moved"
    assert abs(rig["FOV_DEG"] - 33.4) < 1e-9, "the rig's field of view moved"
    assert np.allclose(rig["JAR_CENTER"], JAR_CENTER), "the rig's jar center moved"
    nx, ny = (21, 36) if fine else (15, 26)
    sx_ = np.linspace(-1.0, 1.0, nx)
    tallies = {"default": Tally("default framing"), "band": Tally("jar bands")}
    shortest = {}
    for (name, w, h, mains, band_top, band_max) in SCREENS:
        framings = [("default", top, bot - top, -1.0) for top, bot in mains]
        bands = sorted(set(list(np.arange(JAR_BAND_MIN, band_max + 1e-6, JAR_BAND_STEP)) + [band_max]))
        framings += [("band", band_top, bh, 1.0 - 2.0 * (band_top + bh) / h) for bh in bands]
        for kind, top, rh, ndc_lo in framings:
            home, scale, shift = jar_framing(top, rh, h, rig)
            sx, sy = [a.ravel() for a in np.meshgrid(sx_, np.linspace(ndc_lo, 1.0, ny))]
            ps = rig_poses(home, rig, fine)
            if kind == "band" and rh == JAR_BAND_MIN:
                shortest[name] = (home, scale, shift)
            for i in range(0, len(ps), 3000):
                chunk = ps[i:i + 3000]
                yaw = np.array([p[0] for p in chunk])
                pitch = np.array([p[1] for p in chunk])
                dist = np.array([p[2] for p in chunk])
                tgt = np.array([p[3] for p in chunk])
                lim = np.array([p[4] for p in chunk])
                tags = [(name, "%.0f pt" % rh, p[5], round(float(p[0]), 2), round(float(p[1]), 2),
                         round(float(p[2]), 3)) for p in chunk]
                pos, hits = rig_rays(yaw, pitch, dist, tgt, sx, sy, w / h, scale, shift, counter_half_x)
                tallies[kind].add(pos, hits, lim, tags, dist)
    print("COVERAGE jar bands, %s step: the 160 pt band frames from %s" % (
        "fine" if fine else "default",
        ", ".join("%s %.2f m x%.2f" % (n, v[0], v[1]) for n, v in shortest.items())))
    for t in tallies.values():
        t.report()
    return sum(t.miss[True] + t.miss[False] for t in tallies.values())


def held_coverage_check(counter_half_x):
    """Phase 6B, D-089 (art-direction §24.2): the held jar. The jar is lifted 35 to 80 mm and brought 0 to
    100 mm toward the camera, the camera yaw is fixed while held (-12, today's home, or 0, ux §23.2) and
    the jar turns on its own axis instead. Pitch -10..+65 (-5..+35 lid on, up to +60 lid off, plus the
    5 degree band). Distance from the close-up limit (0.12 m from the glass, 0.162 m from the axis, less
    the 8% pinch band) out to 0.70 m (past the SE's 1x fit of about 0.56 m). The target pans over the
    jar (two-finger pan and zoom-to-fingers keep the jar under the screen center). Three aspects, the
    frame shifted 0 or 5% of the screen up, rays from the top of the screen down to the hold bar (the
    plate is tucked). Every pose counts as within the limits. Returns the misses."""
    tally = Tally("held jar")
    sx, sy = [a.ravel() for a in np.meshgrid(np.linspace(-1, 1, 13), np.linspace(-1 + 2 * 0.13, 1, 24))]
    poses = []
    for cyaw in (-12.0, 0.0):
        toward = np.array([math.sin(math.radians(cyaw)), 0.0, math.cos(math.radians(cyaw))])
        right = np.array([math.cos(math.radians(cyaw)), 0.0, -math.sin(math.radians(cyaw))])
        for up in (0.035, 0.050, 0.080):
            for fwd in (0.0, 0.035, 0.080, 0.100):
                c = JAR_CENTER + np.array([0.0, up, 0.0]) + toward * fwd
                for ox in (-0.042, 0.0, 0.042):
                    for oy in (-0.09, 0.0, 0.10):
                        tgt = c + right * ox + np.array([0.0, oy, 0.0])
                        for pitch in np.arange(-10.0, 65.1, 2.5):
                            for d in (0.15, 0.162, 0.19, 0.25, 0.35, 0.45, 0.56, 0.62, 0.70):
                                poses.append((cyaw, pitch, d, tgt))
    tags = [("held", p[0], round(float(p[1]), 1), p[2], tuple(np.round(p[3], 3))) for p in poses]
    yaw = np.array([p[0] for p in poses])
    pitch = np.array([p[1] for p in poses])
    dist = np.array([p[2] for p in poses])
    tgt = np.array([p[3] for p in poses])
    lim = np.ones(len(poses), bool)
    for shift in (0.0, 0.05):
        for aspect in (390.0 / 844.0, 375.0 / 667.0, 3.0 / 4.0):
            for i in range(0, len(poses), 4000):
                sl = slice(i, i + 4000)
                pos, hits = rig_rays(yaw[sl], pitch[sl], dist[sl], tgt[sl], sx, sy, aspect, 1.0, shift,
                                     counter_half_x)
                tally.add(pos, hits, lim[sl], tags[sl], dist[sl])
    tally.report()
    return tally.miss[True]


# =============================================================================
# Meshes
# =============================================================================
def atlas_uv(u, row):
    """Blender UV for atlas column fraction u and atlas row (row 0 = the PNG's top)."""
    return (u, 1.0 - row / ATLAS_H)


def cab_row(y):
    if y >= CAB_BOT:
        return CAB_ROW0 + (CAB_TOP - y) / (CAB_TOP - CAB_BOT) * CAB_ROWS
    return CABX_ROW0 + (CAB_BOT - y) / (CAB_BOT - FOOT) * CABX_ROWS


def build_wall_mesh(name, coll, mats, uv_mode):
    """The wall set's quads in one UV layout.
    'atlas'        every part, UV0 = the kitchen_wall.png atlas. The export.
    'bake_wall'    the arc and the side returns' upper parts (y -0.02..0.80, +-82 degrees) as one band,
                   UV 0..1 over it. The lit bake, and build_jar's previews.
    'bake_side_l', 'bake_side_r'   one side return's lower part (y -1.10..-0.02), UV 0..1 over it.
    'bake_cab'     the cabinet front (y -1.10..-0.03), UV 0..1 over it.
    The bake modes add 'Unrolled' = (s, y) meters (s along the arc from the back) or (x, y) on the
    cabinet, for the procedural bake materials."""
    bm = bmesh.new()
    uv = bm.loops.layers.uv.new("UVMap")
    unrolled = bm.loops.layers.uv.new("Unrolled") if uv_mode != "atlas" else None
    quads = []     # (part, [(Godot point, uv, unrolled) x 4])

    def cols(p0, p1, n):
        return [p0 + (p1 - p0) * i / n for i in range(n + 1)]

    def grid(part, us, ys, point, uvf, unr):
        for i in range(len(us) - 1):
            for j in range(len(ys) - 1):
                q = []
                for a, y in ((us[i], ys[j]), (us[i + 1], ys[j]), (us[i + 1], ys[j + 1]), (us[i], ys[j + 1])):
                    q.append((point(a, y), uvf(a, y), unr(a, y)))
                quads.append((part, q))

    def on_wall(psi, y):
        x, z = wall_xz(psi)
        return (x, y, z)

    s_wrap = WALL_R * WRAP
    if uv_mode == "atlas":
        grid("arc", cols(-END, END, SEGMENTS), (WALL_BOT, WALL_TOP), on_wall,
             lambda p, y: atlas_uv((p + END) / (2.0 * END), (WALL_TOP - y) / (WALL_TOP - WALL_BOT) * WALL_ROWS),
             lambda p, y: (WALL_R * p, y))
        for side in (-1, 1):
            grid("side%+d" % side, [side * a for a in cols(END, WRAP, SIDE_SEGMENTS)], SIDE_ROWS_Y, on_wall,
                 lambda p, y, side=side: atlas_uv((WALL_TOP - y) / (WALL_TOP - FOOT),
                                                  SIDE_ROW0[side] + (abs(p) - END) / (WRAP - END) * SIDE_ROWS),
                 lambda p, y: (WALL_R * p, y))
    elif uv_mode == "bake_wall":
        band = cols(-WRAP, -END, SIDE_SEGMENTS)[:-1] + cols(-END, END, SEGMENTS) + cols(END, WRAP, SIDE_SEGMENTS)[1:]
        grid("wall", band, (WALL_BOT, WALL_TOP), on_wall,
             lambda p, y: ((WALL_R * p + s_wrap) / (2.0 * s_wrap), (y - WALL_BOT) / (WALL_TOP - WALL_BOT)),
             lambda p, y: (WALL_R * p, y))
    elif uv_mode in ("bake_side_l", "bake_side_r"):
        lo, hi = (-WRAP, -END) if uv_mode == "bake_side_l" else (END, WRAP)
        grid("side", cols(lo, hi, SIDE_SEGMENTS), SIDE_ROWS_Y[:-1], on_wall,
             lambda p, y: ((p - lo) / (hi - lo), (y - FOOT) / (WALL_BOT - FOOT)),
             lambda p, y: (WALL_R * p, y))
    if uv_mode in ("atlas", "bake_cab"):
        if uv_mode == "atlas":
            cuv = lambda x, y: atlas_uv((x + HALF_W) / (2.0 * HALF_W), cab_row(y))
        else:
            cuv = lambda x, y: ((x + HALF_W) / (2.0 * HALF_W), (y - FOOT) / (CAB_TOP - FOOT))
        grid("cab", cols(-HALF_W, HALF_W, CAB_COLUMNS), (FOOT, CAB_BOT, CAB_TOP),
             lambda x, y: (x, y, CAB_Z), cuv, lambda x, y: (x, y))
    cache = {}
    parts = []
    for part, q in quads:
        vs = []
        for co, _, _ in q:
            key = (part,) + tuple(round(c, 7) for c in co)
            if key not in cache:
                cache[key] = bm.verts.new(g2b(*co))
            vs.append(cache[key])
        f = bm.faces.new(vs)
        parts.append(part)
        for loop, (_, uvc, unr) in zip(f.loops, q):
            loop[uv].uv = uvc
            if unrolled is not None:
                loop[unrolled].uv = unr
    bm.normal_update()
    # Normals face the camera: toward the circle center for the wall, +Godot z (Blender -y) for the cabinet.
    for f, part in zip(bm.faces, parts):
        if part == "cab":
            want = -1.0 if f.normal.y > 0 else 1.0
        else:
            c = f.calc_center_median()
            to_center = (0.0 - c.x, -WALL_CZ - c.y)
            want = 1.0 if f.normal.x * to_center[0] + f.normal.y * to_center[1] > 0 else -1.0
        if want < 0:
            f.normal_flip()
    bm.normal_update()
    ob = bj.make_object(name, bm, coll, mats=mats)
    ob.data.uv_layers.active = ob.data.uv_layers["UVMap"]
    ob.data.uv_layers["UVMap"].active_render = True
    return ob


# =============================================================================
# Materials for the bake
# =============================================================================
def mat_wall_tiles():
    """The look-dev zellige tiles on unrolled coordinates: at the back of the arc it is the same
    pattern the old flat card had (Object coords there were (x, 0.45, height)). build_jar.py's
    previews use it too (build_wall_preview)."""
    m, t = bj.new_mat("M_Wall_bake")
    uvn = t.n("ShaderNodeUVMap")
    uvn.uv_map = "Unrolled"
    s, h, _ = t.sep(uvn.outputs["UV"])
    brick_vec = t.combine(s, t.math("MULTIPLY", h, -1.0), bj.COUNTER_BACK_Y)
    noise_vec = t.combine(s, bj.COUNTER_BACK_Y, h)
    brick = t.n("ShaderNodeTexBrick", offset=0.0, offset_frequency=1)
    t.put(brick.inputs["Vector"], brick_vec)
    brick.inputs["Scale"].default_value = 1.0
    brick.inputs["Mortar Size"].default_value = 0.0015
    brick.inputs["Mortar Smooth"].default_value = 0.3
    brick.inputs["Brick Width"].default_value = 0.065
    brick.inputs["Row Height"].default_value = 0.065
    brick.inputs["Bias"].default_value = 0.0
    brick.inputs["Color1"].default_value = bj.hexcol(bj.C["tile_a"])
    brick.inputs["Color2"].default_value = bj.hexcol(bj.C["tile_b"])
    brick.inputs["Mortar"].default_value = bj.hexcol(bj.C["grout"])
    glaze = t.n("ShaderNodeTexNoise")
    t.put(glaze.inputs["Vector"], noise_vec)
    glaze.inputs["Scale"].default_value = 30.0
    glaze.inputs["Detail"].default_value = 3.0
    bump = t.n("ShaderNodeBump")
    bump.inputs["Strength"].default_value = 0.4
    t.put(bump.inputs["Height"], t.math("SUBTRACT", glaze.outputs["Fac"],
                                        t.math("MULTIPLY", brick.outputs["Fac"], 0.6)))
    rough = t.maprange(brick.outputs["Fac"], 0.0, 1.0, 0.18, 0.8, smooth_step=False)
    p = t.principled(Base_Color=brick.outputs["Color"], Roughness=rough, Coat_Weight=0.3)
    t.put(p.inputs["Normal"], bump.outputs[0])
    t.out(p.outputs[0])
    return m


def floor_bands(t, y, col, paint):
    """Under the doors: a recessed toe kick (DOOR_BOT to FLOOR_Y), then the floor's tone. Both the
    cabinet front and the side returns use it, so the bands meet at the corners."""
    kick = t.maprange(y, DOOR_BOT + 0.002, DOOR_BOT - 0.002, 0.0, 1.0, smooth_step=True)
    col = t.mix_col(kick, col, tuple(c * 0.35 for c in paint[:3]) + (1.0,))
    floor = t.maprange(y, FLOOR_Y + 0.002, FLOOR_Y - 0.002, 0.0, 1.0, smooth_step=True)
    return t.mix_col(floor, col, bj.hexcol(FLOOR))


def mat_cabinet():
    """Painted base-cabinet front: a drawer row on top, doors below, a toe kick, then the floor's tone.
    Above y -0.45 it is the Phase 3 cabinet unchanged."""
    m, t = bj.new_mat("M_Cabinet_bake")
    uvn = t.n("ShaderNodeUVMap")
    uvn.uv_map = "Unrolled"
    x, y, _ = t.sep(uvn.outputs["UV"])
    wrap = t.n("ShaderNodeMath", operation="WRAP")
    t.put(wrap.inputs[0], x)
    wrap.inputs[1].default_value = CAB_DOOR_W
    wrap.inputs[2].default_value = 0.0
    dx = t.math("ABSOLUTE", t.math("SUBTRACT", wrap.outputs[0], CAB_DOOR_W / 2.0))
    dy = t.math("ABSOLUTE", t.math("SUBTRACT", y, -bj.COUNTER_T - 0.15))
    gap = t.math("MAXIMUM", t.maprange(dx, 0.0015, 0.004, 1.0, 0.0, smooth_step=True),
                 t.maprange(dy, 0.0015, 0.004, 1.0, 0.0, smooth_step=True))
    paint = bj.hexcol(CABINET)
    col = t.mix_col(gap, paint, tuple(c * 0.25 for c in paint[:3]) + (1.0,))
    p = t.principled(Base_Color=floor_bands(t, y, col, paint), Roughness=0.45)
    t.out(p.outputs[0])
    return m


def mat_cabinet_side():
    """The side returns under the tile line: the cabinet's paint, plain, as a cabinet's end panel."""
    m, t = bj.new_mat("M_Cabinet_side_bake")
    uvn = t.n("ShaderNodeUVMap")
    uvn.uv_map = "Unrolled"
    _, y, _ = t.sep(uvn.outputs["UV"])
    paint = bj.hexcol(CABINET)
    t.out(t.principled(Base_Color=floor_bands(t, y, paint, paint), Roughness=0.45).outputs[0])
    return m


def mat_placeholder():
    m, t = bj.new_mat("M_Kitchen_Wall")
    t.out(t.principled(Base_Color=bj.hexcol("#A49F80"), Roughness=0.6).outputs[0])
    return m


# =============================================================================
# Bake
# =============================================================================
def build_bake_parts(coll, wall_mat, side_mat, cab_mat):
    """The four bake objects: the lit band (arc and upper side returns), the two lower side returns
    and the cabinet front."""
    return (build_wall_mesh("Bake_Wall", coll, (wall_mat,), "bake_wall"),
            build_wall_mesh("Bake_Side_L", coll, (side_mat,), "bake_side_l"),
            build_wall_mesh("Bake_Side_R", coll, (side_mat,), "bake_side_r"),
            build_wall_mesh("Bake_Cabinet", coll, (cab_mat,), "bake_cab"))


def add_night_lamp(coll):
    """Night: the world goes dark and only the under-cabinet lamp lights the set."""
    sc = bpy.context.scene
    sc.world.node_tree.nodes["Background"].inputs["Strength"].default_value = 0.0
    lt = bpy.data.lights.new("NightLamp", "AREA")
    lt.shape = "RECTANGLE"
    lt.size, lt.size_y = NIGHT_LAMP_SIZE
    lt.energy = 2.0
    lt.color = bj.hexcol(NIGHT_COLOR)[:3]
    lamp = bpy.data.objects.new("NightLamp", lt)
    lamp.location = g2b(*NIGHT_LAMP)        # area lights face Blender -Z: straight down
    coll.objects.link(lamp)
    cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
    coll.objects.link(cam)
    sc.camera = cam


def bake_scene(night):
    """The kitchen: wall set, cabinet and the counter (for bounce). Day: the §3 look-dev lights and
    world, as the card's bake. Night: only the under-cabinet lamp."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    coll = bpy.data.collections.new("Bake")
    sc.collection.children.link(coll)
    parts = build_bake_parts(coll, mat_wall_tiles(), mat_cabinet_side(), mat_cabinet())
    bj.build_counter(coll, (bj.mat_counter(),))
    bj.setup_world()
    if night:
        add_night_lamp(coll)
    else:
        bj.setup_lights_camera(coll)
        apply_lights_b(sc)
    bj.setup_render(64, 100)
    return parts


def bake(ob, w, h, samples):
    sc = bpy.context.scene
    sc.cycles.samples = samples
    img = bpy.data.images.new(ob.name + "_img", w, h, alpha=True, float_buffer=True)
    for slot in ob.material_slots:
        nt = slot.material.node_tree
        node = nt.nodes.new("ShaderNodeTexImage")
        node.image = img
        for nd in nt.nodes:
            nd.select = False
        node.select = True
        nt.nodes.active = node
    for o in sc.objects:
        o.select_set(False)
    ob.select_set(True)
    bpy.context.view_layer.objects.active = ob
    sc.render.bake.view_from = "ABOVE_SURFACE"       # seen along the normal, like the card's ortho bake
    bpy.ops.object.bake(type="COMBINED", margin=2, use_clear=True, target="IMAGE_TEXTURES")
    px = np.empty(w * h * 4, dtype=np.float32)
    img.pixels.foreach_get(px)
    return px.reshape(h, w, 4)[::-1, :, :3].astype(np.float64)     # top row first


def blur_sigma(psi):
    """The lens blur grows with the distance behind the jar (object-space circle of confusion):
    8 mm at the back, about 18 mm at the arc's ends, 21 mm at the side returns' ends."""
    k = (LENS_D + jar_to_wall(psi) - LENS_FOCUS) / (LENS_D + (WALL_R - WALL_CZ) - LENS_FOCUS)
    return BLUR_SIGMA_M * k


def blur_wall(lin, psi):
    """Blur each column with its own sigma (psi: the column's angle): blends fixed-sigma passes at
    most BLUR_STEP_M apart."""
    sig = blur_sigma(psi)
    n = max(2, int(math.ceil((sig.max() - sig.min()) / BLUR_STEP_M)) + 1)
    levels = np.linspace(sig.min(), sig.max(), n)
    blurred = [bks.gaussian_blur(lin, s * BAKE_PX_PER_M) for s in levels]
    pos = np.interp(sig, levels, np.arange(n))
    i0 = np.clip(np.floor(pos).astype(int), 0, n - 2)
    f = (pos - i0)[None, :, None]
    out = np.empty_like(lin)
    for i in range(n - 1):
        cols = i0 == i
        out[:, cols] = blurred[i][:, cols] * (1 - f[:, cols]) + blurred[i + 1][:, cols] * f[:, cols]
    return out, sig.min(), sig.max()


def sample(img, px, py):
    """Bilinear sample at fractional texel-center coordinates (px columns, py rows), broadcast."""
    px, py = np.broadcast_arrays(px, py)
    h, w = img.shape[:2]
    px = np.clip(px, 0.0, w - 1.0)
    py = np.clip(py, 0.0, h - 1.0)
    x0 = np.floor(px).astype(int)
    y0 = np.floor(py).astype(int)
    x1 = np.minimum(x0 + 1, w - 1)
    y1 = np.minimum(y0 + 1, h - 1)
    fx = (px - x0)[..., None]
    fy = (py - y0)[..., None]
    top = img[y0, x0] * (1 - fx) + img[y0, x1] * fx
    bot = img[y1, x0] * (1 - fx) + img[y1, x1] * fx
    return top * (1 - fy) + bot * fy


def bake_sizes():
    px = BAKE_PX_PER_M
    return {"wall": (int(round(2.0 * WALL_R * WRAP * px)), int(round((WALL_TOP - WALL_BOT) * px))),
            "side": (int(round(SIDE_LEN * px)), int(round((WALL_BOT - FOOT) * px))),
            "cab": (int(round(2.0 * HALF_W * px)), int(round((CAB_TOP - FOOT) * px)))}


def wall_columns_psi(n, lo, hi):
    return lo + (hi - lo) * (np.arange(n) + 0.5) / n


def side_full(band_raw, low_raw, side):
    """One side return at full height, before the blur: the lit band's columns over the return on top
    of its low bake, seam first, plus SIDE_MARGIN_M of the arc beyond the seam (its low part repeats
    the seam column). Blurring this whole keeps the tile line soft and the seam with the arc smooth.
    Returns (image, column angles, margin columns)."""
    wh, ww = band_raw.shape[:2]
    lw = low_raw.shape[1]
    m = int(round(SIDE_MARGIN_M * BAKE_PX_PER_M))
    k = np.arange(-m, lw)
    s = side * (WALL_R * END + (k + 0.5) * SIDE_LEN / lw)
    s_wrap = WALL_R * WRAP
    upper = sample(band_raw, ((s + s_wrap) / (2.0 * s_wrap) * ww - 0.5)[None, :], np.arange(wh, dtype=float)[:, None])
    low = low_raw if side > 0 else low_raw[:, ::-1]
    low = np.concatenate([np.repeat(low[:, :1], m, axis=1), low], axis=1)
    return np.concatenate([upper, low], axis=0), s / WALL_R, m


def assemble_atlas(band, sides, cab):
    """Resample the blurred bakes into the atlas (ATLAS_H, ATLAS_W, 3). band: the lit band over +-82
    degrees (rows top first). sides: {side: full-height return, seam first, rows top first; the first
    band.shape[0] rows are the band's rows}. cab: the cabinet front, CAB_TOP down to FOOT. The arc and
    the cabinet's first 60 rows sit on the Phase 3 texel grid."""
    out = np.zeros((ATLAS_H, ATLAS_W, band.shape[2]))
    cu = (np.arange(ATLAS_W) + 0.5) / ATLAS_W
    wh, ww = band.shape[:2]
    s_wrap = WALL_R * WRAP

    def band_py(y):
        return (WALL_TOP - y) / (WALL_TOP - WALL_BOT) * wh - 0.5

    # The arc: +-END across, WALL_TOP down to WALL_BOT.
    ys = WALL_TOP - (np.arange(WALL_ROWS) + 0.5) / WALL_ROWS * (WALL_TOP - WALL_BOT)
    out[:WALL_ROWS] = sample(band, ((WALL_R * END * (2.0 * cu - 1.0) + s_wrap) / (2.0 * s_wrap) * ww - 0.5)[None, :],
                             band_py(ys)[:, None])
    # The cabinet front: x across; two row densities, continuous at y -0.45.
    ch, cw = cab.shape[:2]
    ys = np.concatenate([CAB_TOP - (np.arange(CAB_ROWS) + 0.5) / CAB_ROWS * (CAB_TOP - CAB_BOT),
                         CAB_BOT - (np.arange(CABX_ROWS) + 0.5) / CABX_ROWS * (CAB_BOT - FOOT)])
    out[CAB_ROW0:CABX_ROW0 + CABX_ROWS] = sample(cab, (cu * cw - 0.5)[None, :],
                                                 ((CAB_TOP - ys) / (CAB_TOP - FOOT) * ch - 0.5)[:, None])
    # The side returns, on their side: rows across the return from the seam, columns down it.
    ys = WALL_TOP - cu * (WALL_TOP - FOOT)
    for side, img in sides.items():
        lh = img.shape[0] - wh
        py = np.where(ys >= WALL_BOT, band_py(ys), wh + (WALL_BOT - ys) / (WALL_BOT - FOOT) * lh - 0.5)
        kx = (np.arange(SIDE_ROWS) + 0.5) / SIDE_ROWS * img.shape[1] - 0.5
        r0 = SIDE_ROW0[side]
        out[r0:r0 + SIDE_ROWS] = sample(img, kx[:, None], py[None, :])
    for a, b, src in PAD_ROWS:
        out[a:b] = out[src]
    return out


def bake_wall_set(make_scene, samples, label):
    """Bake the wall set in the day and night scenes make_scene(night) builds, blur it and resample it
    into the atlas layout. The band above the counter line is lit by the scene's lights; the side
    returns' low parts and the cabinet front sit at or under the counter line and take only the room
    (world) light, as the cabinet did in Phase 3 (§18.1). Returns {night: linear atlas (ATLAS_H,
    ATLAS_W, 3)}."""
    sz = bake_sizes()
    out = {}
    for night in (False, True):
        t0 = time.time()
        wall, side_l, side_r, cab = make_scene(night)
        wl = bake(wall, sz["wall"][0], sz["wall"][1], samples)
        # The look-dev area lights are studio panels and reach below the counter top, so the parts at
        # and under the counter line are baked with only the room light.
        for ob in bpy.context.scene.objects:
            if ob.type == "LIGHT":
                ob.hide_render = True
        low = {-1: bake(side_l, sz["side"][0], sz["side"][1], samples),
               1: bake(side_r, sz["side"][0], sz["side"][1], samples)}
        # The cabinet front keeps its Phase 3 light: the side returns would shade its ends by up to
        # 5 levels (measured), so they are left out of its bake. The returns still see the cabinet.
        side_l.hide_render = side_r.hide_render = True
        cl = bake(cab, sz["cab"][0], sz["cab"][1], samples)
        side_l.hide_render = side_r.hide_render = False
        sides = {}
        for side in (-1, 1):
            img, psi, m = side_full(wl, low[side], side)
            img, _, _ = blur_wall(img, psi)
            sides[side] = img[:, m:]
        band, s0, s1 = blur_wall(wl, wall_columns_psi(wl.shape[1], -WRAP, WRAP))
        cl = bks.gaussian_blur(cl, CAB_SIGMA_M * BAKE_PX_PER_M)
        out[night] = assemble_atlas(band, sides, cl)
        print("BAKED %s %s: band %dx%d, side returns' low parts 2 x %dx%d, cabinet %dx%d, %d samples, blur "
              "sigma %.1f..%.1f mm (%.1f s)" % (label, "night" if night else "day", wl.shape[1], wl.shape[0],
                                                low[1].shape[1], low[1].shape[0], cl.shape[1], cl.shape[0],
                                                samples, s0 * 1000, s1 * 1000, time.time() - t0))
    return out


def luma(a):
    return a @ np.array([0.2126, 0.7152, 0.0722])


def night_map(night_rgb):
    """The night lamp's light alone: luminance normalized to the brightest arc texel, as its square
    root, box-filtered 2 x 2 to the half-size layout. Every island and padding edge sits on an even
    row, so each half-size row belongs to one island."""
    lum = luma(night_rgb)
    ref = float(lum[:WALL_ROWS].max())
    m = np.sqrt(np.clip(lum / ref, 0, 1))
    return m.reshape(ATLAS_H // 2, 2, ATLAS_W // 2, 2).mean(axis=(1, 3))


def write_atlas(out, png, night_png, label):
    """Write the day atlas and the night map; print what is in them. Returns the sRGB day atlas."""
    rgb = out[False]
    clipped = float(np.mean(rgb.max(axis=2) > 1.0))
    srgb = bks.srgb_encode(rgb)
    bks.write_rgb(png, srgb)
    night = night_map(out[True])
    bks.write_gray(night_png, night)
    mean = lambda a: np.round(a.reshape(-1, 3).mean(0), 3)
    sides = np.concatenate([rgb[r:r + SIDE_ROWS] for r in SIDE_ROW0.values()], axis=0)
    split = int(round((WALL_TOP - WALL_BOT) / (WALL_TOP - FOOT) * ATLAS_W))
    print("WROTE %s %dx%d RGB, %d bytes (%s). Day linear max %.3f, mean arc %s, mean cabinet %s (below y -0.45 %s), "
          "side returns above the tile line %s and below it %s, clipped %.4f%%"
          % (os.path.relpath(png, REPO), ATLAS_W, ATLAS_H, os.path.getsize(png), label, rgb.max(),
             mean(rgb[:WALL_ROWS]), mean(rgb[CAB_ROW0:CABX_ROW0]), mean(rgb[CABX_ROW0:CABX_ROW0 + CABX_ROWS]),
             mean(sides[:, :split]), mean(sides[:, split:]), 100 * clipped))
    wl = night[:WALL_ROWS // 2] ** 2
    sl = np.concatenate([night[r // 2:(r + SIDE_ROWS) // 2] for r in SIDE_ROW0.values()], axis=0) ** 2
    print("WROTE %s %dx%d gray, %d bytes. Linear night light on the arc: median %.3f, 90th pct %.3f, "
          "at the wall foot behind the jar %.3f, at the arc's ends %.3f; side returns max %.3f, cabinet max %.3f"
          % (os.path.relpath(night_png, REPO), ATLAS_W // 2, ATLAS_H // 2, os.path.getsize(night_png),
             float(np.median(wl)), float(np.percentile(wl, 90)), float(wl[-8:, ATLAS_W // 4 - 4:ATLAS_W // 4 + 4].mean()),
             float(wl[:, :8].mean()), float(sl.max()),
             float((night[CAB_ROW0 // 2:(CABX_ROW0 + CABX_ROWS) // 2] ** 2).max())))
    return srgb


def bake_atlas(samples):
    return write_atlas(bake_wall_set(bake_scene, samples, "kitchen"), WALL_PNG, NIGHT_PNG, "kitchen")


# =============================================================================
# GLB
# =============================================================================
def export_glb():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    coll = bpy.data.collections.new("GLB_Export")
    sc.collection.children.link(coll)
    ob = build_wall_mesh("Kitchen_Wall", coll, (mat_placeholder(),), "atlas")
    ob["wall_center_z_m"] = WALL_CZ
    ob["wall_radius_m"] = WALL_R
    ob["wall_end_deg"] = WRAP_DEG
    ob["arc_end_deg"] = round(math.degrees(END), 3)
    ob["wall_top_m"] = round(WALL_TOP, 5)
    ob["wall_foot_m"] = FOOT
    ob["arc_foot_m"] = WALL_BOT
    ob["cabinet_z_m"] = CAB_Z
    ob["texture"] = "kitchen_wall.png"
    ob["atlas_px"] = [ATLAS_W, ATLAS_H]
    bpy.ops.object.select_all(action="DESELECT")
    ob.select_set(True)
    bpy.context.view_layer.objects.active = ob
    os.makedirs(os.path.dirname(GLB_OUT), exist_ok=True)
    bpy.ops.export_scene.gltf(
        filepath=GLB_OUT, export_format="GLB", use_selection=True,
        export_apply=False, export_yup=True, export_extras=True,
        export_cameras=False, export_lights=False, export_animations=False,
        export_texcoords=True, export_normals=True, export_tangents=False,
        export_materials="EXPORT")
    tris = sum(len(p.vertices) - 2 for p in ob.data.polygons)
    print("EXPORTED %s %d bytes, Kitchen_Wall %d tris" % (os.path.relpath(GLB_OUT, REPO), os.path.getsize(GLB_OUT), tris))


# =============================================================================
# Previews: the jar at_peak in front of the wall, as Godot draws it on a phone
# =============================================================================
def preview_scene(sky_check=False):
    """With sky_check, camera rays that leave the set render magenta; the lighting is unchanged."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    coll = bpy.data.collections.new("Check")
    sc.collection.children.link(coll)
    m_starter, sv = bj.mat_starter()
    m_liner, lv = bj.mat_liner()

    m_wall, t = bj.new_mat("M_Kitchen_Wall")
    uvn = t.n("ShaderNodeUVMap")
    uvn.uv_map = "UVMap"
    img = bpy.data.images.load(WALL_PNG)
    img.colorspace_settings.name = "sRGB"
    tex = t.n("ShaderNodeTexImage")
    tex.image = img
    tex.extension = "EXTEND"
    t.put(tex.inputs["Vector"], uvn.outputs["UV"])
    em = t.n("ShaderNodeEmission")
    t.put(em.inputs["Color"], tex.outputs["Color"])
    em.inputs["Strength"].default_value = 1.0
    # Godot culls the wall's back faces (backdrop.gdshader, default cull_back); Cycles draws both
    # sides. A camera outside the circle must see through the near side return, as in game.
    geo = t.n("ShaderNodeNewGeometry")
    clear = t.n("ShaderNodeBsdfTransparent")
    cull = t.n("ShaderNodeMixShader")
    t.put(cull.inputs["Fac"], geo.outputs["Backfacing"])
    t.put(cull.inputs[1], em.outputs[0])
    t.put(cull.inputs[2], clear.outputs[0])
    t.out(cull.outputs[0])

    m_counter, t = bj.new_mat("M_Counter_Wood")
    tc = t.n("ShaderNodeTexCoord")
    d = bks.detail_node(t, "counter_oak_detail.png", tc.outputs["Object"], bks.COUNTER_TILE_M)
    col = t.mix_col(d, bj.hexcol(bj.C["counter_dk"]), bj.hexcol(bj.C["counter_lt"]))
    p = t.principled(Base_Color=col)
    t.put(p.inputs["Roughness"], t.maprange(d, 0.0, 1.0, 0.62, 0.42, smooth_step=False))
    t.out(p.outputs[0])

    m_lid, t = bj.new_mat("M_Lid_Wood")
    tc = t.n("ShaderNodeTexCoord")
    d = bks.detail_node(t, "lid_oak_detail.png", tc.outputs["Object"], bks.LID_TILE_M, box=True)
    col = t.mix_col(d, bj.hexcol(bj.C["lid_wood_dk"]), bj.hexcol(bj.C["lid_wood_lt"]))
    p = t.principled(Base_Color=col, Coat_Weight=0.15)
    t.put(p.inputs["Roughness"], t.maprange(d, 0.0, 1.0, 0.6, 0.4, smooth_step=False))
    t.out(p.outputs[0])

    objs = {}
    objs["Jar_Glass"] = bj.build_glass(coll, (bj.mat_glass("M_Glass"), bj.mat_glass("M_Glass_Inner")))
    objs["Starter_Body"] = bj.build_starter(coll, (m_starter,))
    objs["Starter_Liner"] = bj.build_liner(coll, (m_liner,))
    objs["Jar_Lid_Loose"] = bj.build_lid_loose(coll, (m_lid,))
    objs["Rubber_Band"] = bj.build_band(coll, (bj.mat_simple("M_Rubber_Band", bj.C["band"], 0.55, subsurf=0.1),))
    objs["Counter"] = bj.build_counter(coll, (m_counter,))
    objs["Kitchen_Wall"] = build_wall_mesh("Kitchen_Wall", coll, (m_wall,), "atlas")
    bj.add_starter_shape_modifier(objs["Starter_Body"], bj.mat_mold_fuzz())
    bj.setup_world()
    if sky_check:
        nt = sc.world.node_tree
        bg = nt.nodes["Background"]
        out = [n for n in nt.nodes if n.type == "OUTPUT_WORLD"][0]
        lp = nt.nodes.new("ShaderNodeLightPath")
        flag = nt.nodes.new("ShaderNodeBackground")
        flag.inputs["Color"].default_value = (1.0, 0.0, 1.0, 1.0)
        flag.inputs["Strength"].default_value = 1.0
        mix = nt.nodes.new("ShaderNodeMixShader")
        nt.links.new(lp.outputs["Is Camera Ray"], mix.inputs["Fac"])
        nt.links.new(bg.outputs[0], mix.inputs[1])
        nt.links.new(flag.outputs[0], mix.inputs[2])
        nt.links.new(mix.outputs[0], out.inputs["Surface"])
    bj.setup_lights_camera(coll)
    apply_lights_b(sc)
    bj.setup_render(48, 100)                               # Cycles, AgX Medium High Contrast (§7)
    sc.camera.data.dof.use_dof = False                     # Godot on a phone has no DOF
    bj.apply_state("at_peak", objs, sv, lv)
    return sc


def place_camera(cam, yaw, pitch, dist, target, clearance=False):
    y, p = math.radians(yaw), math.radians(pitch)
    pos = [target[0] + dist * math.cos(p) * math.sin(y), target[1] + dist * math.sin(p),
           target[2] + dist * math.cos(p) * math.cos(y)]
    if clearance:
        pos[1] = max(pos[1], CLEARANCE)
    cam.location = g2b(*pos)
    bj.aim(cam, g2b(*target))


def render_to_array(sc, w, h, samples):
    sc.render.resolution_x, sc.render.resolution_y = w, h
    sc.render.resolution_percentage = 100
    sc.cycles.samples = samples
    path = os.path.join(tempfile.mkdtemp(prefix="wallchk_"), "f.png")
    sc.render.filepath = path
    bpy.ops.render.render(write_still=True)
    img = bpy.data.images.load(path)
    px = np.empty(w * h * img.channels, dtype=np.float32)
    img.pixels.foreach_get(px)
    return px.reshape(h, w, img.channels)[::-1, :, :3]


def patch_hsv(arr, x, y, r=15):
    m = arr[y - r:y + r + 1, x - r:x + r + 1].reshape(-1, 3).mean(0)
    mx, mn = m.max(), m.min()
    hue = 0.0
    if mx > mn:
        if mx == m[0]:
            hue = (60 * ((m[1] - m[2]) / (mx - mn))) % 360
        elif mx == m[1]:
            hue = 60 * ((m[2] - m[0]) / (mx - mn)) + 120
        else:
            hue = 60 * ((m[0] - m[1]) / (mx - mn)) + 240
    hx = "#%02X%02X%02X" % tuple(int(round(c * 255)) for c in m)
    return "%s (H %.0f, S %.0f%%, V %.0f%%)" % (hx, hue, 100 * (mx - mn) / max(mx, 1e-6), 100 * mx)


SHEET_POSES = [   # (yaw, pitch, distance): top row at home pitch, bottom row at the limits
    (-70.0, 15.0, HOME_DIST), (0.0, 15.0, HOME_DIST), (70.0, 15.0, HOME_DIST),
    (0.0, -5.0, HOME_DIST), (-70.0, 35.0, HOME_DIST), (70.0, -5.0, HOME_DIST / 2.2),
]
# The shortest jar band on the tallest screen (iPhone 17 Pro Max, 160 pt under safe top + 8): the
# camera's farthest framing. (yaw, pitch, zoom); the last two are the rubber bands' far corners.
BAND_POSES = [(-70.0, 35.0, 1.0), (70.0, 35.0, 1.0), (-70.0, -5.0, 1.0),
              (70.0, -5.0, 1.0), (-78.0, 40.0, 1.0 / 1.08), (78.0, -10.0, 1.0 / 1.08)]


def previews(samples):
    t0 = time.time()
    sc = preview_scene()
    cam = sc.camera
    # 1. The §7 preview pose at full size, to measure the tile row against the signed-off check.
    arr = render_to_array(sc, bj.RENDER_RES[0], bj.RENDER_RES[1], max(samples, 64))
    print("CHECK yaw 0 preview pose, tile row (360, 150): %s. Direction B's design plate read the wall at "
          "#32608F (H 210); Phase 3 to 7's sage card check was #A49F80 (H 52, S 22%%, V 64%%)"
          % patch_hsv(arr, 360, 150))
    res = arr.reshape(-1, 3)
    mx, mn = res.max(1), res.min(1)
    sat = np.where(mx > 1e-6, (mx - mn) / np.maximum(mx, 1e-6), 0.0)
    d = np.maximum(mx - mn, 1e-6)
    hue = np.where(mx == res[:, 0], (60 * (res[:, 1] - res[:, 2]) / d) % 360,
                   np.where(mx == res[:, 1], 60 * (res[:, 2] - res[:, 0]) / d + 120, 60 * (res[:, 0] - res[:, 1]) / d + 240))
    print("CHECK reserved hues (§2.3, hue under 25 at S over 50%%) in the preview pose: %.3f%%"
          % (100.0 * float(((hue < 25) & (sat > 0.5)).mean())))
    # 2. The sheet: six phone-shaped frames (390 x 844 aspect), 200 x 433.
    pw, ph = 200, 433
    sheet = np.zeros((ph * 2, pw * 3, 3))
    target = tuple(JAR_CENTER)
    for k, (yaw, pitch, dist) in enumerate(SHEET_POSES):
        place_camera(cam, yaw, pitch, dist, target)
        a = render_to_array(sc, pw, ph, samples)
        r, c = divmod(k, 3)
        sheet[r * ph:(r + 1) * ph, c * pw:(c + 1) * pw] = a
        print("SHEET panel %d: yaw %+.0f, pitch %+.0f, distance %.2f m, top-left patch (12, 60) %s"
              % (k + 1, yaw, pitch, dist, patch_hsv(a, 12, 60, 6)))
    sheet[:, pw - 1:pw + 1] = 1.0
    sheet[:, 2 * pw - 1:2 * pw + 1] = 1.0
    sheet[ph - 1:ph + 1, :] = 1.0
    bks._png(SHEET_OUT, np.clip(np.round(sheet * 255.0), 0, 255).astype(np.uint8), 2)
    print("WROTE %s %dx%d, %d bytes (%.1f s)" % (os.path.relpath(SHEET_OUT, REPO), sheet.shape[1], sheet.shape[0],
                                                 os.path.getsize(SHEET_OUT), time.time() - t0))


def band_previews(samples):
    """Six whole-screen frames in the 160 pt band on an iPhone 17 Pro Max, framed as OrbitCamera
    frames them (distance 1.5 m, frustum widened and shifted, 20 mm counter clearance). Escaped camera
    rays render magenta. Counts magenta pixels above the sheet's top edge (must be 0). Below it, the
    sheet is drawn as a light panel."""
    t0 = time.time()
    rig = rig_constants()
    name, w_pt, h_pt, _mains, band_top, _ = SCREENS[-1]
    home, scale, shift = jar_framing(band_top, JAR_BAND_MIN, h_pt, rig)
    sc = preview_scene(sky_check=True)
    cam = sc.camera
    cam.data.sensor_fit = "VERTICAL"
    cam.data.sensor_height = 24.0
    cam.data.lens = 12.0 / (TH * scale)
    cam.data.shift_y = -shift                    # Blender shifts in frame heights for a portrait frame
    pw, ph = 220, 478
    sheet_row = int(round((band_top + JAR_BAND_MIN) / h_pt * ph))
    sheet = np.ones((ph * 2 + 4, pw * 3 + 4, 3))
    flagged = hidden = 0
    for k, (yaw, pitch, zoom) in enumerate(BAND_POSES):
        place_camera(cam, yaw, pitch, home / zoom, tuple(JAR_CENTER), clearance=True)
        a = render_to_array(sc, pw, ph, samples)
        # AgX desaturates the flag to about (0.83, 0.41, 0.85); nothing in the set has blue over green.
        magenta = (a[..., 0] - a[..., 1] > 0.2) & (a[..., 2] - a[..., 1] > 0.2)
        n = int(magenta[:sheet_row].sum())
        flagged += n
        hidden += int(magenta[sheet_row:].sum())
        if k == 0:
            import bpy_extras.object_utils as ou
            from mathutils import Vector
            bpy.context.view_layer.update()
            p = ou.world_to_camera_view(sc, cam, Vector(g2b(*JAR_CENTER)))
            want = (band_top + JAR_BAND_MIN * 0.5) / h_pt
            print("BANDS jar center projects to %.3f of the screen height from the top; the band's middle is %.3f"
                  % (1.0 - p.y, want))
        a[sheet_row:] = a[sheet_row:] * 0.25 + np.array([0.95, 0.93, 0.89]) * 0.75
        a[sheet_row:sheet_row + 2] = 0.55
        r, c = divmod(k, 3)
        sheet[r * (ph + 4):r * (ph + 4) + ph, c * (pw + 2):c * (pw + 2) + pw] = a
        print("BANDS panel %d: yaw %+.0f, pitch %+.0f, distance %.2f m: %d magenta pixels above the sheet, %d under it"
              % (k + 1, yaw, pitch, home / zoom, n, int(magenta[sheet_row:].sum())))
    bks._png(BANDS_OUT, np.clip(np.round(sheet * 255.0), 0, 255).astype(np.uint8), 2)
    print("WROTE %s %dx%d, %d bytes (%.1f s). %s, 160 pt band: home %.2f m, frustum x%.2f, shift %.3f. "
          "Magenta (sky) pixels above the sheet in all frames: %d (under the sheet, where the check can see "
          "them but the player cannot: %d)"
          % (os.path.relpath(BANDS_OUT, REPO), sheet.shape[1], sheet.shape[0], os.path.getsize(BANDS_OUT),
             time.time() - t0, name, home, scale, shift, flagged, hidden))
    return flagged


def main():
    t0 = time.time()
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    samples = int(argv[argv.index("--samples") + 1]) if "--samples" in argv else 256
    psamples = int(argv[argv.index("--preview-samples") + 1]) if "--preview-samples" in argv else 48
    print("WALL arc: center z %.2f m, radius %.2f m, ends +-%.1f deg at x +-%.3f m, length %.3f m. Side returns to "
          "+-%.1f deg, %.3f m each, down to y %.2f with the cabinet front. Counter half width %.2f m"
          % (WALL_CZ, WALL_R, math.degrees(END), HALF_W, ARC_LEN, WRAP_DEG, SIDE_LEN, FOOT, bj.COUNTER_X / 2))
    assert abs((WALL_R - WALL_CZ) - bj.COUNTER_BACK_Y) < 1e-9, "the back of the arc must sit where the card was"
    assert bj.COUNTER_X / 2 > HALF_W + 0.05, "the counter must reach under the arc's ends"
    misses = coverage_check(bj.COUNTER_X / 2)
    misses += band_coverage_check(bj.COUNTER_X / 2, fine="--fine" in argv)
    misses += held_coverage_check(bj.COUNTER_X / 2)
    if "--coverage-only" in argv:
        sys.exit(1 if misses else 0)
    bake_atlas(samples)
    export_glb()
    if "--no-preview" not in argv:
        previews(psamples)
        misses += band_previews(psamples)
    print("DONE in %.1fs" % (time.time() - t0))
    if misses:
        sys.exit(1)


if __name__ == "__main__":
    main()
