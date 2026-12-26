"""Sourdough: the hand-feed props (art-direction §24.4, 6D changes in §24.6), built procedurally.

Run headless from the repo root:
  /Applications/Blender.app/Contents/MacOS/Blender -b -P art/blender/scripts/build_props.py
Options after "--": --no-preview, --preview-samples N (default 64), --check-only

Writes:
  assets/3d/kitchen_props.glb      9 props (4 of them flour bags) and 6 Empties. Flat, translation only, meters,
                                   one material M_Prop
  art/blender/kitchen_props.blend  the props with the preview set (jar on the scale, counter, wall, lights)
  art/previews/props_v0_*.png      the step framings and a check sheet
  art/previews/props_v1_*.png      6D: the bags, the spoon close up

The vertex contract for M_Prop (T2 rebuilds the material as a shader, the GLB's is a placeholder):
  COLOR.a    1.0 oak (lid_oak_detail.png, triplanar in object space, as on the lid)
             0.5 a flour surface tinted by `flour_tint` (kept in the contract; no 6D prop uses it: each bag's
                 flour is plain, in its own flour's color)
             0.25 the discard in the bowl, tinted by `fill_tint` (the starter's tint)
             0.0 plain
             Every face carries one code, so a code is never interpolated. Decode with 0.75 / 0.375 / 0.125.
  COLOR.rgb  plain faces: the albedo with the baked ambient occlusion multiplied in.
             Coded faces: a gray AO factor that multiplies the oak or the tint.
  UV0.x      roughness
  UV0.y      glaze speckle amount, 0..1 (procedural dark dots, about 0.5 to 1 mm)
No textures are added: oak reuses lid_oak_detail.png.
"""

import math
import os
import sys
import time

import bmesh
import bpy
import numpy as np
from mathutils import Matrix, Vector
from mathutils.geometry import tessellate_polygon
from mathutils.bvhtree import BVHTree

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import build_jar as bj  # noqa: E402
import bake_kitchen_set as bks  # noqa: E402  (oak detail node, PNG writer)
import bake_kitchen_wall as bkw  # noqa: E402  (wall mesh, camera placement, render to array)
import build_places as bp  # noqa: E402  (jar objects, counter material, light presets)
import verify_glb as vg  # noqa: E402  (the counter gap check, shared with the GLB's)

REPO = bj.REPO
GLB_OUT = os.path.join(REPO, "assets", "3d", "kitchen_props.glb")
BLEND_OUT = os.path.join(REPO, "art", "blender", "kitchen_props.blend")
PREV = bj.PREVIEW_DIR
FONT = os.path.join(REPO, "assets", "fonts", "figtree", "Figtree-Variable.ttf")

OAK, FLOUR, FILL, PLAIN = 1.0, 0.5, 0.25, 0.0

# name: (albedo sRGB hex or None for coded faces, code, roughness, speckle)
LOOKS = {
    "enamel": ("#EFE7D8", PLAIN, 0.32, 0.0),    # scale body, as the tight lid's enamel
    "oak":    (None, OAK, 0.50, 0.0),           # scale platter, spoon (the shader's oak path)
    "glass":  ("#3B3732", PLAIN, 0.08, 0.0),    # display glass, dark and warm
    "bezel":  ("#3B3732", PLAIN, 0.45, 0.0),    # the display recess walls
    "tare":   ("#8E9F86", PLAIN, 0.50, 0.0),    # tare button, the set's sage
    "glaze":  ("#E6DCCA", PLAIN, 0.34, 1.0),    # discard bowl, oat glaze with speckle
    "foot":   ("#CDBB98", PLAIN, 0.85, 0.5),    # unglazed stoneware
    "fill":   (None, FILL, 0.28, 0.0),          # the discard, wet and soft
    "flour":  (None, FLOUR, 0.95, 0.0),         # a tinted flour surface (contract only, unused in 6D)
    "jug":    ("#F0E8DA", PLAIN, 0.24, 0.3),    # jug, cream glaze
    "jug_in": ("#8E9F86", PLAIN, 0.28, 0.2),    # sage inside the lip
    # 6D flour bags (§24.6): paper and linen, told apart by shape and print as well as color (hard rule 7)
    "paper_white": ("#F2EBDD", PLAIN, 0.86, 0.08),   # white_bread: tall bleached-paper bag
    # P8 (art §25.3): moved off peach toward 40 degrees. The old pair (#C4A47C, #9A7D5E) read peach under the
    # warm key; these render at hue 36 to 37 on the SE counter view (Mac estimate).
    "kraft":       ("#BDAA7A", PLAIN, 0.86, 0.12),   # whole_wheat: kraft paper
    "kraft_dark":  ("#93835F", PLAIN, 0.88, 0.12),   # rye: darker kraft, squat
    "linen":       ("#E3D8C3", PLAIN, 0.92, 0.18),   # spelt: a round linen sack
    "print_sage":  ("#8E9F86", PLAIN, 0.72, 0.0),    # printed band and sack stripes
    "print_cream": ("#F3EADB", PLAIN, 0.72, 0.0),    # printed label and stripes
    "flour_white_bread": ("#F4EFE6", PLAIN, 0.95, 0.0),   # each flour in its own color (FLOUR_TINTS),
    "flour_whole_wheat": ("#D9C6A6", PLAIN, 0.95, 0.75),  # speckle as bran
    "flour_rye":         ("#C8B9A5", PLAIN, 0.95, 0.45),
    "flour_spelt":       ("#EDE1C6", PLAIN, 0.95, 0.20),
    # P8 container labels (art §25.3): cream paper, B's ink navy, and the jug glaze for the drop's highlight cut
    "label_paper": ("#F3EADB", PLAIN, 0.78, 0.0),
    "label_ink":   ("#2B3A52", PLAIN, 0.55, 0.0),
    "label_cut":   ("#F0E8DA", PLAIN, 0.24, 0.3),
}
LOOK_NAMES = list(LOOKS)
SPECK_HEX = "#7A6A55"
DIGIT_HEX = "#F1E7D6"
FILL_TINT_WHITE = "#F5EBD6"     # the starter's signed-off white_bread tint (SimCatalog.TINTS, art §2.1)
FLOUR_TINTS = {"white_bread": "#F4EFE6", "whole_wheat": "#D9C6A6", "rye": "#C8B9A5", "spelt": "#EDE1C6"}

# --- Placement (Godot meters, counter top y 0; the jar's axis at x = z = 0) ----------------------------
# 6D (§24.6): the canister and the scoop are gone (each bag pours), the jug moved to free the front right
# for the first bag, the spoon rests on the counter in front, and the lid has its own spot for the feed.
# Every touchable prop's place comes from the counter-view layout check (art/godot/layout_check.gd).
POS = {
    "Prop_Scale": (0.0, 0.0, 0.0),
    "Prop_Discard_Bowl": (-0.150, 0.0, 0.0),
    "Prop_Water_Jug": (0.140, 0.0, -0.080),
}
# flour id: (Godot x, z of the footprint center, extra turn in degrees from facing the counter camera)
BAG_POS = {
    "white_bread": (0.117, 0.090, 6.0),
    "whole_wheat": (-0.128, -0.120, -4.0),
    "rye":         (0.212, -0.380, 4.0),
    "spelt":       (-0.080, -0.398, 0.0),
}
SPOON_REST = (-0.035, 0.120)      # Godot x, z of the spoon bowl's rim center at rest, on the counter in front
SPOON_HANDLE_YAW = 48.0           # Godot yaw of the handle at rest (from +Z toward +X): toward the front right
LID_FEED = (-0.130, 0.130)        # Godot x, z where the lid rests during the hand feed (Spot_Lid_Feed)
COUNTER_CAM = (-12.0, 30.0, 1.40) # yaw, pitch, distance of the counter view (ux §25): bags face this camera
SCALE_TOP = 0.020                       # the platter's top: the jar's floor while it's on the scale
PIVOT = (-(bj.JAR_OUTER_R - bj.BASE_CORNER_R), SCALE_TOP + bj.BASE_CORNER_R, 0.0)   # base fillet center
POUR_SPOT = (-0.142, 0.050, 0.0)
TIP_MAX_DEG = 35.0

# --- Scale ---------------------------------------------------------------------------------------
SCALE_SEG = 32
SCALE_R = 0.075
BODY_TOP = 0.018
PLATTER_R = 0.047
WIN_W, WIN_D, WIN_RC = 0.044, 0.016, 0.003    # display glass, corner radius
WIN_R = 0.060                                 # its center from the axis
WIN_THETA = -12.0                             # faces the home camera (Godot yaw)
WIN_SINK = 0.0008                             # glass below the top face, 45 degree bezel
TARE_R, TARE_POS_R, TARE_THETA = 0.004, 0.060, 18.0
DIGIT_CAP_M = 0.009                           # Label3D cap height
FIGTREE_CAP_EM = 0.700                        # Figtree capHeight / unitsPerEm (700 / 1000)

# --- Bowl and the discard ------------------------------------------------------------------------
BOWL_SEG = 28
BOWL_PROF = [(0.0400, 0.0000), (0.0425, 0.0060), (0.0545, 0.0160), (0.0605, 0.0320), (0.0625, 0.0460),
             (0.0604, 0.0497), (0.0578, 0.0455), (0.0510, 0.0290), (0.0340, 0.0145), (0.0, 0.0100)]
BOWL_LOOKS = ["foot"] + ["glaze"] * 8
BOWL_LIP = 5          # index of the lip top in BOWL_PROF
BOWL_IN = 6           # first interior point
FILL_SEG = 28
FILL_MAX_G = 200.0    # s = 1. The bowl takes the discard (at most 195 g) and any hooch
FILL_VISUAL = 0.65    # the mound shows 65% of the true volume (1 g taken as 1 ml), so it never looks brimful
FILL_GRAMS = [1, 5, 10, 20, 35, 50, 75, 100, 125, 150, 175, 200]

# --- Flour bags (§24.6) --------------------------------------------------------------------------
# Paper bags: a rounded-rectangle section (3 points per corner, 12 around), the top rolled down into a soft
# cuff, the flour a little below it. The spelt sack is round (14 around) with a folded top.
#   W, D: footprint (m), RC: corner radius, H: body height below the roll, ROLL: the roll's height
BAGS = {
    "white_bread": dict(kind="paper", W=0.074, D=0.052, RC=0.009, H=0.118, ROLL=0.011, look="paper_white",
                        prints=[("band", "print_sage", 0.050, 0.066)]),
    "whole_wheat": dict(kind="paper", W=0.078, D=0.056, RC=0.009, H=0.096, ROLL=0.011, look="kraft",
                        prints=[("label", "print_cream", 0.050, 0.042, 0.034)]),
    "rye":         dict(kind="paper", W=0.088, D=0.062, RC=0.010, H=0.070, ROLL=0.010, look="kraft_dark",
                        prints=[("band", "print_cream", 0.024, 0.030), ("band", "print_cream", 0.037, 0.043)]),
    "spelt":       dict(kind="sack", R=0.040, H=0.086, look="linen",
                        prints=[("stripes", "print_sage", 3, 0.0040, 0.0060, 0.012, 0.074)]),
}
BAG_FLOUR_DROP = 0.012       # flour surface below the top of the roll
BAG_MOUND = 0.004            # the flour's soft heap in the middle
BAG_PRINT_OFF = 0.0004       # printed decals sit this far off the paper
SACK_SEG = 14

# --- Jug ------------------------------------------------------------------------------------------
JUG_SEG = 24
JUG_PROF = [(0.0, 0.0025), (0.0330, 0.0000), (0.0385, 0.0060), (0.0425, 0.0320), (0.0400, 0.0680),
            (0.0345, 0.0960), (0.0362, 0.1075), (0.0346, 0.1100), (0.0326, 0.1072), (0.0318, 0.0880),
            (0.0, 0.0640)]
JUG_LOOKS = ["foot", "jug", "jug", "jug", "jug", "jug", "jug", "jug_in", "jug_in", "jug_in"]
JUG_HANDLE = [(0.0330, 0.0920), (0.0500, 0.0962), (0.0645, 0.0880), (0.0690, 0.0680), (0.0650, 0.0470),
              (0.0530, 0.0350), (0.0395, 0.0300)]
JUG_HANDLE_SIDES = 8        # a round handle (6C's was a flat hexagon)

# --- Spoon (6D, §24.6) ----------------------------------------------------------------------------
# One continuous loft along local +X (toward the handle end), +Z out of the bowl, origin at the bowl's rim
# center. Every section has 2 * SPOON_M + 2 points: the bowl's underside, a soft rim and the dish on top, then
# the same points on a round handle, so the bowl flows into the handle with smooth normals and no caps.
SPOON_M = 5
SPOON_A_TIP, SPOON_A_BACK, SPOON_B = 0.0265, 0.0290, 0.0178    # bowl half lengths (tip, neck side), half width
SPOON_DEPTH, SPOON_DISH, SPOON_RIM = 0.0088, 0.0060, 0.0016     # underside depth, dish depth, rim width
SPOON_TIP_DEG = (15.0, 31.0, 47.0, 63.0, 78.0, 90.0)            # bowl stations, tip side (ellipse angles):
SPOON_BACK_DEG = (18.0, 38.0, 56.0, 73.0)                       # and on the neck side. 20 degree steps at most,
                                                                # so the outline stays round in the stir view
SPOON_NECK_DEG, SPOON_NECK_BLEND = 70.0, 0.6                    # neck stations blend toward a round section
# handle stations: (x, half width, half height, center z)
SPOON_HANDLE = [(0.0335, 0.0041, 0.0030, -0.0030), (0.1250, 0.0052, 0.0033, -0.0025),
                (0.1660, 0.0058, 0.0035, -0.0021), (0.1726, 0.0045, 0.0028, -0.0021)]
SPOON_END = 0.1752

# --- Container labels (P8, art §25.3, built in wave 1: §25.8.3) --------------------------------------
# One child mesh per container, under its bag or the jug, so it follows the prop when carried. Cream paper with
# a thin ink rule and a flat ink icon, all geometry on M_Prop (code 0, plain), no texture. Never a word: the
# name is a Label3D from tr() that T2 adds (hard rule 3). Exported hidden (KHR_node_visibility), so the game
# looks the same until T2 shows them. Kept out of the prop meshes: QA's props test caps those at 2,600 tris.
LABEL_PAPER_OFF = 0.0006     # the paper above the prop's print plane (bags: BAG_PRINT_OFF off the paper)
LABEL_INK_OFF = 0.0011       # the ink above the same plane
LABEL_CUT_OFF = 0.0014       # the drop's highlight cut, above the ink
LABEL_PAD = 0.0028           # inner margin: the icon's top and the word's box keep this off the edge
LABEL_RC = 0.0035            # paper corner radius
LABEL_RULE_IN = 0.0018       # the ink rule's centerline, inside the edge
LABEL_RULE_W = 0.00045
LABEL_CAP_MAX = 0.011        # one size class: short names stop at 11 mm caps
LABEL_FONT_SIZE = 64
LABEL_BASELINE_K = 0.31      # the baseline sits LABEL_PAD + 0.31 cap above the panel's bottom edge (Rye 0.36:
                             # its "y" descends, as in the look-dev)
INK_HEX = "#2B3A52"
# key: node, parent, w, h (m; arc length on round props), center height on the prop, icon, tr() key,
#      the look-dev's fitted English cap (mm) and pixel_size (§25.3), paper or not, turn from the camera (deg)
LABELS = {
    "white_bread": dict(node="Label_White_Bread", parent="Prop_Flour_Bag_white_bread", w=0.052, h=0.046,
                        zc=0.091, icon="ear", key="FLOUR_WHITE_BREAD", cap_mm=7.6, px=0.000170),
    "whole_wheat": dict(node="Label_Whole_Wheat", parent="Prop_Flour_Bag_whole_wheat", w=0.058, h=0.046,
                        zc=0.052, icon="ear_bran", key="FLOUR_WHOLE_WHEAT", cap_mm=7.0, px=0.000156),
    "rye":         dict(node="Label_Rye", parent="Prop_Flour_Bag_rye", w=0.064, h=0.042,
                        zc=0.038, icon="ear_awns", key="FLOUR_RYE", cap_mm=11.0, px=0.000246, base_k=0.36),
    "spelt":       dict(node="Label_Spelt", parent="Prop_Flour_Bag_spelt", w=0.052, h=0.046,
                        zc=0.046, icon="ear_two_row", key="FLOUR_SPELT", cap_mm=11.0, px=0.000246),
    "water":       dict(node="Label_Water", parent="Prop_Water_Jug", w=0.036, h=0.032,
                        zc=0.076, icon="drop", key="COUNTER_BTN_WATER", cap_mm=7.8, px=0.000174,
                        paper=False, turn=-18.0),
}
LABEL_TRI_CAP = 600          # all five; shown only in the feed (5 draw calls + 5 Label3D)

AO_RAYS = 64
AO_DIST = 0.03
AO_STRENGTH = 0.6

BUDGET_TRIS = 2600          # D-112 feed set under 16k with every cover; QA's props test caps 2,600
TRAPZ = getattr(np, "trapezoid", None) or np.trapz


def g2b(x, y, z):
    return Vector((x, -z, y))


def b2g(v):
    return (v[0], v[2], -v[1])


def gdir(theta_deg):
    """Godot yaw (from +Z toward +X) to a Blender XY unit vector."""
    t = math.radians(theta_deg)
    return Vector((math.sin(t), -math.cos(t), 0.0))


def lin(hexc):
    return Vector(bj.hexcol(hexc)[:3])


def r4(v):
    return [round(float(c), 5) for c in v]


# =============================================================================
# MESH BUILDING
# =============================================================================
class PropMesh:
    """A bmesh with a look per face and an optional custom normal per corner (zero = automatic)."""

    def __init__(self, name):
        self.name = name
        self.bm = bmesh.new()
        self.look = self.bm.faces.layers.int.new("look")
        self.nxy = self.bm.loops.layers.uv.new("nxy")
        self.nz = self.bm.loops.layers.uv.new("nz")
        self.sharp = []

    def v(self, co):
        return self.bm.verts.new(co)

    def face(self, verts, look, normals=None, want=None):
        vs, ns = [], []
        for i, x in enumerate(verts):
            if vs and vs[-1] is x:
                continue
            vs.append(x)
            ns.append(normals[i] if normals else None)
        if len(vs) > 2 and vs[0] is vs[-1]:
            vs.pop()
            ns.pop()
        f = self.bm.faces.new(vs)
        f.normal_update()
        if want is not None and f.normal.dot(want) < 0.0:
            f.normal_flip()
        f[self.look] = LOOK_NAMES.index(look)
        f.smooth = True
        by_vert = {v: n for v, n in zip(vs, ns)}
        for lp in f.loops:
            n = by_vert.get(lp.vert)
            n = n if n is not None else Vector((0.0, 0.0, 0.0))
            lp[self.nxy].uv = (n[0], n[1])
            lp[self.nz].uv = (n[2], 0.0)
        return f

    def mark_ring_sharp(self, ring):
        if len(set(ring)) < 2:
            return
        for i in range(len(ring)):
            self.sharp.append((ring[i], ring[(i + 1) % len(ring)]))


def profile_normals(prof, hard=(), fixed=None):
    """2D (radial, up) normals per profile point: (below, above) for the segments on each side.
    A segment's own normal is (dz, -dr). Hard points keep each segment's own normal; soft points
    share the average, or a fixed one."""
    fixed = fixed or {}
    seg = []
    for (r0, z0), (r1, z1) in zip(prof, prof[1:]):
        n = Vector((z1 - z0, -(r1 - r0)))
        seg.append(n.normalized() if n.length > 0 else Vector((0.0, 1.0)))
    out = []
    for k in range(len(prof)):
        lo = seg[k - 1] if k > 0 else None
        hi = seg[k] if k < len(seg) else None
        if k in fixed:
            f = Vector(fixed[k]).normalized()
            out.append((f, f))
        elif k in hard or lo is None or hi is None:
            out.append((lo if lo is not None else hi, hi if hi is not None else lo))
        else:
            a = (lo + hi).normalized()
            out.append((a, a))
    return out


def lathe(pm, prof, looks, n, phase=0.0, center=(0.0, 0.0), hard=(), fixed=None, custom=True,
          warp=None, rings_in=None, pole_dirs=None):
    """Revolves a (r, z) profile about +Z through `center`. Order the profile outside up, over the
    lip, inside down, so every face points into the air. r = 0 makes a pole. Returns the rings."""
    rings_in = rings_in or {}
    cx, cy = center
    rings = []
    for k, (r, z) in enumerate(prof):
        if k in rings_in:
            rings.append(rings_in[k])
        elif r <= 1e-9:
            rings.append([pm.v((cx, cy, z))] * n)
        else:
            ring = []
            for i in range(n):
                a = phase + 2.0 * math.pi * i / n
                co = Vector((cx + r * math.cos(a), cy + r * math.sin(a), z))
                if warp is not None:
                    co = warp(k, a, co)
                ring.append(pm.v(co))
            rings.append(ring)
    pn = profile_normals(prof, hard, fixed) if custom else None

    def n3(k, i, which):
        if pn is None:
            return None
        nr, nz = pn[k][which]
        a = phase + 2.0 * math.pi * i / n
        return Vector((nr * math.cos(a), nr * math.sin(a), nz)).normalized()

    for k in range(len(prof) - 1):
        A, B = rings[k], rings[k + 1]
        for i in range(n):
            j = (i + 1) % n
            ns = None
            if pn is not None:
                ns = [n3(k, i, 1), n3(k, j, 1), n3(k + 1, j, 0), n3(k + 1, i, 0)]
            pm.face([A[i], A[j], B[j], B[i]], looks[k], ns)
    for k in hard:
        if 0 < k < len(prof) - 1 or k in rings_in:
            pm.mark_ring_sharp(rings[k])
    return rings


def hemisphere(nr):
    out = []
    for i in range(nr):
        u = (i + 0.5) / nr
        v = (i * 0.6180339887) % 1.0
        r = math.sqrt(u)
        p = 2.0 * math.pi * v
        out.append((r * math.cos(p), r * math.sin(p), math.sqrt(max(0.0, 1.0 - u))))
    return out


HEMI = hemisphere(AO_RAYS)


def finish(pm, coll, loc_godot, counter=True, counter_weight=1.0, mat=None, ao_bvh=None):
    """Triangulates, sets the custom normals, bakes AO into the vertex color, writes UV0 and makes the
    object at its Godot position (translation only). ao_bvh: occlude with this tree instead of the mesh's
    own (the labels take their prop's, so a label shades like the paper under it)."""
    bm = pm.bm
    for a, b in pm.sharp:
        e = bm.edges.get((a, b))
        if e is not None:
            e.smooth = False
    bmesh.ops.triangulate(bm, faces=bm.faces[:], quad_method="BEAUTY", ngon_method="BEAUTY")
    loose = [v for v in bm.verts if not v.link_faces]
    if loose:
        bmesh.ops.delete(bm, geom=loose, context="VERTS")
    bm.normal_update()
    bvh = ao_bvh if ao_bvh is not None else BVHTree.FromBMesh(bm)
    me = bpy.data.meshes.new(pm.name)
    bm.to_mesh(me)
    bm.free()

    nl = len(me.loops)
    nxy = np.empty(nl * 2, np.float32)
    nz = np.empty(nl * 2, np.float32)
    me.uv_layers["nxy"].data.foreach_get("uv", nxy)
    me.uv_layers["nz"].data.foreach_get("uv", nz)
    stash = np.stack([nxy[0::2], nxy[1::2], nz[0::2]], axis=1)
    me.normals_split_custom_set([tuple(s) for s in stash])
    me.uv_layers.remove(me.uv_layers["nz"])
    me.uv_layers.remove(me.uv_layers["nxy"])

    looks = np.empty(len(me.polygons), np.int32)
    me.attributes["look"].data.foreach_get("value", looks)
    me.attributes.remove(me.attributes["look"])

    cn = [Vector(c.vector) for c in me.corner_normals]
    loop_vert = np.empty(nl, np.int32)
    me.loops.foreach_get("vertex_index", loop_vert)
    loop_poly = np.empty(nl, np.int32)
    for p in me.polygons:
        loop_poly[p.loop_start:p.loop_start + p.loop_total] = p.index

    cache = {}
    cols = np.zeros((nl, 4), np.float32)
    uvs = np.zeros((nl, 2), np.float32)
    for li in range(nl):
        vi = int(loop_vert[li])
        n = cn[li]
        key = (vi, round(n.x, 3), round(n.y, 3), round(n.z, 3))
        ao = cache.get(key)
        if ao is None:
            ao = occlusion(bvh, Vector(me.vertices[vi].co), n, 0.0 if counter else None, counter_weight)
            cache[key] = ao
        hexc, code, rough, speck = LOOKS[LOOK_NAMES[looks[loop_poly[li]]]]
        rgb = lin(hexc) * ao if hexc else Vector((ao, ao, ao))
        cols[li] = (rgb[0], rgb[1], rgb[2], code)
        uvs[li] = (rough, 1.0 - speck)        # the glTF exporter writes v as 1 - v, so UV0.y = speckle
    ca = me.color_attributes.new("Color", "FLOAT_COLOR", "CORNER")
    ca.data.foreach_set("color", cols.ravel())
    try:
        me.color_attributes.active_color = ca
        me.color_attributes.render_color_index = me.color_attributes.active_color_index
    except Exception:
        pass
    uvl = me.uv_layers.new(name="UVMap")
    uvl.data.foreach_set("uv", uvs.ravel())
    if mat is not None:
        me.materials.append(mat)
    ob = bpy.data.objects.new(pm.name, me)
    ob.location = g2b(*loc_godot)
    coll.objects.link(ob)
    return ob


def occlusion(bvh, co, n, counter_z, counter_weight):
    if n.length < 1e-6:
        return 1.0
    n = n.normalized()
    t = n.orthogonal().normalized()
    b = n.cross(t)
    o = co + n * 2e-4
    occ = 0.0
    for x, y, z in HEMI:
        d = t * x + b * y + n * z
        hit = bvh.ray_cast(o, d, AO_DIST)
        h = hit[3] if hit[0] is not None else None
        w = 1.0
        if counter_z is not None and d.z < -1e-6:
            tc = (counter_z - o.z) / d.z
            if 0.0 < tc < AO_DIST and (h is None or tc < h):
                h, w = tc, counter_weight
        if h is not None:
            occ += w * (1.0 - h / AO_DIST)
    return 1.0 - AO_STRENGTH * occ / len(HEMI)


def rounded_rect(center, u, w, half_u, half_w, rc, per_corner=3):
    pts = []
    for cu, cw, a0 in ((1, 1, 0.0), (-1, 1, 90.0), (-1, -1, 180.0), (1, -1, 270.0)):
        for k in range(per_corner):
            a = math.radians(a0 + 90.0 * k / (per_corner - 1))
            pu = cu * (half_u - rc) + rc * math.cos(a)
            pw = cw * (half_w - rc) + rc * math.sin(a)
            pts.append(center + u * pu + w * pw)
    return pts


# =============================================================================
# THE PROPS
# =============================================================================
def build_scale(coll, mat):
    pm = PropMesh("Prop_Scale")
    up = Vector((0.0, 0.0, 1.0))
    body = [(0.0715, 0.0), (SCALE_R, 0.0028), (SCALE_R, 0.0158), (0.0732, BODY_TOP)]
    rings = lathe(pm, body, ["enamel"] * 3, SCALE_SEG, hard=(0,), fixed={1: (1, 0), 2: (1, 0), 3: (0, 1)})
    outer = rings[-1]
    plat = [(PLATTER_R, BODY_TOP), (PLATTER_R, 0.0193), (PLATTER_R - 0.0013, SCALE_TOP), (0.0, SCALE_TOP)]
    prings = lathe(pm, plat, ["oak"] * 3, SCALE_SEG, hard=(0,), fixed={1: (1, 0), 2: (0, 1), 3: (0, 1)})
    inner = prings[0]
    pm.mark_ring_sharp(inner)

    # The display: a rounded window in the top face, a 45 degree bezel, the glass 0.8 mm down.
    u = gdir(WIN_THETA + 90.0)          # along the text, the camera's right
    w = gdir(WIN_THETA)                 # radial, toward the home camera
    c = w * WIN_R
    c.z = BODY_TOP
    hole = [pm.v(p) for p in rounded_rect(c, u, w, WIN_W / 2 + WIN_SINK, WIN_D / 2 + WIN_SINK, WIN_RC + WIN_SINK)]
    gc = c - Vector((0.0, 0.0, WIN_SINK))
    glass = [pm.v(p) for p in rounded_rect(gc, u, w, WIN_W / 2, WIN_D / 2, WIN_RC)]
    # The top face: an annulus with the window cut out.
    loops = [[v.co.copy() for v in outer], [v.co.copy() for v in inner], [v.co.copy() for v in hole]]
    allv = outer + inner + hole
    for tri in tessellate_polygon(loops):
        pm.face([allv[i] for i in tri], "enamel", [up, up, up], want=up)
    for i in range(len(hole)):
        j = (i + 1) % len(hole)
        pm.face([hole[i], hole[j], glass[j], glass[i]], "bezel", want=up)
    pm.face(glass, "glass", [up] * len(glass), want=up)
    pm.mark_ring_sharp(hole)
    pm.mark_ring_sharp(glass)

    # The tare button, a low dome sitting in the top face.
    tc = gdir(TARE_THETA) * TARE_POS_R
    lathe(pm, [(TARE_R, BODY_TOP - 0.0002), (TARE_R * 0.75, BODY_TOP + 0.0010), (0.0, BODY_TOP + 0.0014)],
          ["tare"] * 2, 12, center=(tc.x, tc.y), custom=False)
    ob = finish(pm, coll, POS["Prop_Scale"], mat=mat)
    disp = gc + Vector((0.0, 0.0, 0.0003))
    em = 1000.0 * DIGIT_CAP_M / FIGTREE_CAP_EM
    ob["display_center_m"] = r4(b2g(disp))
    ob["display_glass_m"] = [WIN_W, WIN_D]
    ob["label_rotation_deg"] = [-90.0, WIN_THETA, 0.0]      # Node3D.rotation_degrees (Godot's default YXZ order)
    ob["label_cap_height_m"] = DIGIT_CAP_M
    ob["label_em_m"] = round(em / 1000.0, 5)
    ob["tare_center_m"] = r4(b2g(tc + Vector((0.0, 0.0, BODY_TOP + 0.0014))))
    return ob, disp


def bowl_interior(r):
    """Height (relative to the bowl's base) of its inside surface at radius r."""
    pts = BOWL_PROF[BOWL_IN:][::-1]
    return float(np.interp(r, [p[0] for p in pts], [p[1] for p in pts]))


def bowl_outer(r):
    pts = BOWL_PROF[:BOWL_LIP]
    return float(np.interp(r, [p[0] for p in pts], [p[1] for p in pts]))


def build_bowl(coll, mat):
    pm = PropMesh("Prop_Discard_Bowl")
    lathe(pm, BOWL_PROF, BOWL_LOOKS, BOWL_SEG, hard=(0, 1), fixed={len(BOWL_PROF) - 1: (0, 1)})
    ob = finish(pm, coll, POS["Prop_Discard_Bowl"], mat=mat)
    ob["rim_y_m"] = BOWL_PROF[BOWL_LIP][1]
    ob["inner_radius_m"] = BOWL_PROF[BOWL_IN][0]
    return ob


def fill_profile(top):
    """The discard mound at s = 1, relative to the bowl's base center: a soft heap whose edge stays
    tucked inside the bowl's wall at every scale (checked in fill_checks)."""
    return [(0.0560, 0.0220), (0.0440, top - 0.0065), (0.0240, top - 0.0016), (0.0, top)]


def fill_volume(prof, s):
    """Visible volume (m3) of the mound scaled by s: the part above the bowl's inside surface."""
    rs = np.linspace(0.0, prof[0][0] * s, 600)
    mp = prof[::-1]
    m = s * np.interp(rs / s, [p[0] for p in mp], [p[1] for p in mp]) if s > 0 else np.zeros_like(rs)
    b = np.array([bowl_interior(r) for r in rs])
    d = np.maximum(m - b, 0.0)
    return float(TRAPZ(2.0 * math.pi * rs * d, rs))


def solve_fill():
    target = FILL_VISUAL * FILL_MAX_G * 1e-6
    lo, hi = 0.020, 0.0480
    for _ in range(50):
        mid = 0.5 * (lo + hi)
        if fill_volume(fill_profile(mid), 1.0) < target:
            lo = mid
        else:
            hi = mid
    prof = fill_profile(0.5 * (lo + hi))
    table = []
    for g in FILL_GRAMS:
        want = FILL_VISUAL * g * 1e-6
        a, b = 0.0, 1.0
        for _ in range(50):
            m = 0.5 * (a + b)
            if fill_volume(prof, m) < want:
                a = m
            else:
                b = m
        table.append([float(g), round(0.5 * (a + b), 4)])
    return prof, table


def fill_checks(prof):
    """Every point of the scaled mound is either above the bowl's inside surface (seen, in the bowl)
    or hidden inside the bowl's wall or under its floor. Returns the worst miss in meters (<= 0 is good)."""
    worst = -1.0
    for s in np.linspace(0.05, 1.0, 40):
        for (r0, z0), (r1, z1) in zip(prof, prof[1:]):
            for t in np.linspace(0.0, 1.0, 12):
                r, z = s * (r0 + (r1 - r0) * t), s * (z0 + (z1 - z0) * t)
                if z >= bowl_interior(r):
                    miss = max(r - BOWL_PROF[BOWL_IN][0], z - BOWL_PROF[BOWL_IN][1])
                elif r <= BOWL_PROF[1][0]:
                    miss = -z
                else:
                    miss = bowl_outer(r) - z
                worst = max(worst, miss)
    return worst


def build_fill(coll, mat, prof):
    pm = PropMesh("Prop_Discard_Fill")
    rng = np.random.default_rng(7)
    bumps = rng.uniform(-1.0, 1.0, (len(prof), FILL_SEG))

    def warp(k, a, co):
        if k in (1, 2):           # a soft, spooned heap, never a perfect dome
            co.z += 0.0008 * bumps[k][int(round((a / (2 * math.pi)) * FILL_SEG)) % FILL_SEG]
        return co

    lathe(pm, prof, ["fill"] * 3, FILL_SEG, warp=warp, custom=False)
    bx, _, bz = POS["Prop_Discard_Bowl"]
    return finish(pm, coll, (bx, 0.0, bz), counter=False, mat=mat)


def tube(pm, path, sections, look, cap_end=False, cap_start=False, binormal=None, n=6):
    """A prism along `path` (Blender points) with n sides. sections[k] = (half width, half thickness); width
    runs along `binormal` (or the horizontal perpendicular), thickness in the path's own plane."""
    rings = []
    for k, p in enumerate(path):
        t = (path[min(k + 1, len(path) - 1)] - path[max(k - 1, 0)]).normalized()
        bn = binormal if binormal is not None else Vector((0.0, 0.0, 1.0)).cross(t).normalized()
        nn = t.cross(bn).normalized()
        hw, ht = sections[k]
        ring = []
        for i in range(n):
            a = 2.0 * math.pi * i / n
            ring.append(pm.v(p + bn * (hw * math.cos(a)) + nn * (ht * math.sin(a))))
        rings.append(ring)
    for k in range(len(path) - 1):
        mid = (path[k] + path[k + 1]) * 0.5
        for i in range(n):
            j = (i + 1) % n
            q = [rings[k][i], rings[k][j], rings[k + 1][j], rings[k + 1][i]]
            ctr = sum((v.co for v in q), Vector()) / 4.0
            pm.face(q, look, want=ctr - mid)
    if cap_end:
        t = (path[-1] - path[-2]).normalized()
        pm.face(rings[-1], look, want=t)
        pm.mark_ring_sharp(rings[-1])
    if cap_start:
        t = (path[0] - path[1]).normalized()
        pm.face(rings[0], look, want=t)
        pm.mark_ring_sharp(rings[0])
    return rings


def build_jug(coll, mat):
    pm = PropMesh("Prop_Water_Jug")
    jx, _, jz = POS["Prop_Water_Jug"]
    to_jar = Vector((-jx, jz, 0.0)).normalized()     # Blender XY from the jug toward the jar axis
    phi_s = math.atan2(to_jar.y, to_jar.x)
    push = {5: (0.004, 0.0), 6: (0.011, 0.0025), 7: (0.012, 0.0030), 8: (0.011, 0.0025)}

    def warp(k, a, co):
        if k not in push:
            return co
        d = abs((a - phi_s + math.pi) % (2.0 * math.pi) - math.pi)
        wgt = max(0.0, 1.0 - d / math.radians(40.0)) ** 1.5
        dr, dz = push[k]
        radial = Vector((math.cos(a), math.sin(a), 0.0))
        return co + radial * (dr * wgt) + Vector((0.0, 0.0, dz * wgt))

    rings = lathe(pm, JUG_PROF, JUG_LOOKS, JUG_SEG, phase=phi_s, hard=(1, 9), custom=False, warp=warp)
    tip = (rings[6][0].co + rings[7][0].co) * 0.5
    hdir = -to_jar
    path = [hdir * rho + Vector((0.0, 0.0, z)) for rho, z in JUG_HANDLE]
    bn = Vector((0.0, 0.0, 1.0)).cross(hdir).normalized()
    tube(pm, path, [(0.0062, 0.0040)] * len(path), "jug", binormal=bn, n=JUG_HANDLE_SIDES)
    ob = finish(pm, coll, POS["Prop_Water_Jug"], mat=mat)
    ob["spout_dir"] = r4(b2g(to_jar))
    ob["spout_tip_m"] = r4(b2g(tip))
    return ob, tip


def spoon_sections():
    """The spoon's sections in its own frame (+X toward the handle end, +Z out of the bowl, origin at the
    bowl's rim center), each with 2 * SPOON_M + 2 points in the same order: the bowl's underside from +Y to
    -Y, then the dish from -Y back to +Y. Handle sections put the same points round an ellipse, so the loft
    never changes topology. Returns (sections, tip pole, end pole)."""
    M = SPOON_M

    def bowl(x, w, dmin=0.0):
        f = w / SPOON_B
        d = max(0.001 + (SPOON_DEPTH - 0.001) * f ** 0.7, dmin)
        dish = SPOON_DISH * f ** 1.1
        rim = min(SPOON_RIM, 0.45 * w)
        pts = [Vector((x, w * math.cos(math.pi * i / M), -0.0010 - (d - 0.0010) * math.sin(math.pi * i / M)))
               for i in range(M + 1)]
        pts += [Vector((x, -(w - rim) * math.cos(math.pi * j / M), -dish * math.sin(math.pi * j / M)))
                for j in range(M + 1)]
        return pts

    def ellipse(x, hw, hh, zc):
        pts = []
        for k in range(2 * M + 2):
            if k <= M:
                a = -math.pi * (k + 0.5) / (M + 1)
            else:
                a = math.pi - math.pi * (k - M - 1 + 0.5) / (M + 1)
            pts.append(Vector((x, hw * math.cos(a), zc + hh * math.sin(a))))
        return pts

    secs = []
    for deg in SPOON_TIP_DEG:
        t = math.radians(deg)
        secs.append(bowl(-SPOON_A_TIP * math.cos(t), SPOON_B * math.sin(t)))
    for deg in SPOON_BACK_DEG:
        t = math.radians(deg)
        x, w = SPOON_A_BACK * math.sin(t), SPOON_B * math.cos(t)
        # Toward the neck the bowl never gets thinner than the handle: a side view showed a waist there.
        _, _, hh, zc = SPOON_HANDLE[0]
        sec = bowl(x, w, hh - zc)
        if deg >= SPOON_NECK_DEG:
            # The neck: most of the way from the bowl's dished section to the handle's round one, so the top
            # goes from concave to convex over two stations, not one (a side view showed a crease there).
            rnd = ellipse(x, w, hh, zc)
            sec = [a.lerp(b, SPOON_NECK_BLEND) for a, b in zip(sec, rnd)]
        secs.append(sec)
    for x, hw, hh, zc in SPOON_HANDLE:
        secs.append(ellipse(x, hw, hh, zc))
    tip = Vector((-SPOON_A_TIP, 0.0, -0.0009))
    end = Vector((SPOON_END, 0.0, SPOON_HANDLE[-1][3]))
    return secs, tip, end


def spoon_rest():
    """The spoon lying on the counter: turned to SPOON_HANDLE_YAW and tilted until the bowl's underside and
    the handle's end both touch. Returns (rotation, lift of the origin above the counter, tilt in degrees)."""
    secs, tip, end = spoon_sections()
    pts = [p for sec in secs for p in sec] + [tip, end]
    h = gdir(SPOON_HANDLE_YAW)
    yaw = Matrix.Rotation(math.atan2(h.y, h.x), 3, "Z")

    def gap(beta):
        r = Matrix.Rotation(-math.radians(beta), 3, "Y")
        q = [r @ p for p in pts]
        zb = min(v.z for v, p in zip(q, pts) if p.x < 0.04)
        zh = min(v.z for v, p in zip(q, pts) if p.x > 0.10)
        return zb - zh

    lo, hi = -12.0, 12.0
    for _ in range(50):
        mid = 0.5 * (lo + hi)
        if gap(mid) > 0.0:
            lo = mid
        else:
            hi = mid
    beta = 0.5 * (lo + hi)
    rot = yaw @ Matrix.Rotation(-math.radians(beta), 3, "Y")
    lift = -min((rot @ p).z for p in pts)
    return rot, lift, beta


def build_spoon(coll, mat):
    pm = PropMesh("Prop_Spoon")
    rot, lift, beta = spoon_rest()
    secs, tip, end = spoon_sections()
    n = len(secs[0])
    ring = [[pm.v(rot @ p) for p in sec] for sec in secs]
    # The loop's turning sense, so each quad's outward normal is known from its section edge.
    loop = secs[3]
    area = sum(loop[i].y * loop[(i + 1) % n].z - loop[(i + 1) % n].y * loop[i].z for i in range(n))
    sgn = 1.0 if area > 0.0 else -1.0
    for k in range(len(secs) - 1):
        for i in range(n):
            j = (i + 1) % n
            e = (secs[k][j] - secs[k][i]) + (secs[k + 1][j] - secs[k + 1][i])
            want = rot @ Vector((0.0, sgn * e.z, -sgn * e.y))
            pm.face([ring[k][i], ring[k][j], ring[k + 1][j], ring[k + 1][i]], "oak", want=want)
    vt, ve = pm.v(rot @ tip), pm.v(rot @ end)
    for i in range(n):
        j = (i + 1) % n
        pm.face([vt, ring[0][j], ring[0][i]], "oak", want=rot @ Vector((-1.0, 0.0, 0.0)))
        pm.face([ve, ring[-1][i], ring[-1][j]], "oak", want=rot @ Vector((1.0, 0.0, 0.0)))
    sx, sz = SPOON_REST
    ob = finish(pm, coll, (sx, lift, sz), mat=mat)
    ob["handle_dir"] = r4(b2g(rot @ Vector((1.0, 0.0, 0.0))))
    ob["up_dir"] = r4(b2g(rot @ Vector((0.0, 0.0, 1.0))))
    ob["length_m"] = round(SPOON_END + SPOON_A_TIP, 4)
    ob["bowl_m"] = [round(SPOON_A_TIP + SPOON_A_BACK, 4), round(2.0 * SPOON_B, 4)]
    ob["rest_tilt_deg"] = round(beta, 2)
    return ob


# =============================================================================
# THE FLOUR BAGS (6D, §24.6)
# =============================================================================
def counter_cam_xz():
    yaw, pitch, dist = COUNTER_CAM
    h = dist * math.cos(math.radians(pitch))
    return h * math.sin(math.radians(yaw)), h * math.cos(math.radians(yaw))


def bag_axes(flour):
    """Blender (u, w): w is the bag's front normal (toward the counter camera, plus its turn), u along its
    width, with u x w = +Z so rounded_rect() runs counterclockwise from above."""
    x, z, turn = BAG_POS[flour]
    cx, cz = counter_cam_xz()
    face = math.degrees(math.atan2(cx - x, cz - z)) + turn
    return gdir(face - 90.0), gdir(face), face


def build_bag(coll, mat, flour):
    spec = BAGS[flour]
    pm = PropMesh("Prop_Flour_Bag_" + flour)
    u, w, face = bag_axes(flour)
    up = Vector((0.0, 0.0, 1.0))
    o = Vector((0.0, 0.0, 0.0))
    look = spec["look"]
    if spec["kind"] == "paper":
        W, D, RC, H, ROLL = spec["W"], spec["D"], spec["RC"], spec["H"], spec["ROLL"]
        top = H + ROLL
        # (offset from the footprint's outline, height): bottom edge, body top, the roll, its top, the flour
        prof = [(0.0, 0.0), (0.0006, H), (0.0032, H + ROLL * 0.45), (0.0012, top), (-0.0016, top - BAG_FLOUR_DROP)]

        def ring_at(off, zz):
            return [pm.v(p) for p in rounded_rect(o + up * zz, u, w, W / 2 + off, D / 2 + off, RC + off)]
        mouth_half = [W / 2 - 0.0016, D / 2 - 0.0016]
        lip_out = D / 2 + 0.0012
    else:
        R, H = spec["R"], spec["H"]
        top = H + 0.0115
        prof = [(R - 0.0045, 0.0), (R, 0.032), (R - 0.0045, H), (R - 0.0005, H + 0.0060), (R - 0.0030, top),
                (R - 0.0060, top - BAG_FLOUR_DROP)]
        phase = math.atan2(w.y, w.x)

        def ring_at(r, zz):
            return [pm.v((math.cos(phase + 2 * math.pi * i / SACK_SEG) * r,
                          math.sin(phase + 2 * math.pi * i / SACK_SEG) * r, zz)) for i in range(SACK_SEG)]
        mouth_half = [R - 0.0060, R - 0.0060]
        lip_out = R - 0.0030
    rings = [ring_at(a, b) for a, b in prof]
    n = len(rings[0])
    for k in range(len(rings) - 1):
        for i in range(n):
            j = (i + 1) % n
            q = [rings[k][i], rings[k][j], rings[k + 1][j], rings[k + 1][i]]
            ctr = sum((v.co for v in q), Vector()) / 4.0
            inside = k == len(rings) - 2          # the inner wall faces the bag's axis
            want = Vector((-ctr.x, -ctr.y, 0.0)) if inside else Vector((ctr.x, ctr.y, 0.0))
            pm.face(q, look, want=want)
    pm.face(list(reversed(rings[0])), look, [-up] * n, want=-up)
    fz = prof[-1][1]
    pole = pm.v((0.0, 0.0, fz + BAG_MOUND))
    for i in range(n):
        j = (i + 1) % n
        pm.face([pole, rings[-1][i], rings[-1][j]], "flour_" + flour, want=up)
    pm.mark_ring_sharp(rings[0])
    pm.mark_ring_sharp(rings[-1])

    # Prints: decals a hair off the paper, never words (hard rule 3).
    for pr in spec["prints"]:
        if pr[0] == "band":
            _, plook, z0, z1 = pr
            ra = [pm.v(p) for p in rounded_rect(o + up * z0, u, w, W / 2 + 0.0006 * z0 / H + BAG_PRINT_OFF,
                                                D / 2 + 0.0006 * z0 / H + BAG_PRINT_OFF, RC + BAG_PRINT_OFF)]
            rb = [pm.v(p) for p in rounded_rect(o + up * z1, u, w, W / 2 + 0.0006 * z1 / H + BAG_PRINT_OFF,
                                                D / 2 + 0.0006 * z1 / H + BAG_PRINT_OFF, RC + BAG_PRINT_OFF)]
            for i in range(len(ra)):
                j = (i + 1) % len(ra)
                ctr = (ra[i].co + ra[j].co) * 0.5
                pm.face([ra[i], ra[j], rb[j], rb[i]], plook, want=Vector((ctr.x, ctr.y, 0.0)))
        elif pr[0] == "label":
            _, plook, zc, lw, lh = pr
            c = o + up * zc + w * (D / 2 + 0.0006 * zc / H + BAG_PRINT_OFF)
            pts = rounded_rect(c, u, up, lw / 2, lh / 2, 0.0045)
            pm.face([pm.v(p) for p in pts], plook, [w] * len(pts), want=w)
        elif pr[0] == "stripes":
            _, plook, count, sw, gap, z0, z1 = pr
            # On the sack's facets: the radius of the faceted surface at angle a from the front vertex.
            seg = 2.0 * math.pi / SACK_SEG

            def facet_r(r, a):
                m = (math.floor(a / seg) + 0.5) * seg
                return r * math.cos(seg / 2.0) / math.cos(a - m)

            def prof_r(zz):
                zs = [p[1] for p in prof[:3]]
                return float(np.interp(zz, zs, [p[0] for p in prof[:3]]))
            for s_i in range(count):
                ac = (s_i - (count - 1) / 2.0) * (sw + gap) / R
                cols = []
                for a in (ac - 0.5 * sw / R, ac + 0.5 * sw / R):
                    col = []
                    for zz in (z0, prof[1][1], z1):
                        r = facet_r(prof_r(zz), a % (2.0 * math.pi)) + BAG_PRINT_OFF
                        col.append(pm.v((math.cos(phase + a) * r, math.sin(phase + a) * r, zz)))
                    cols.append(col)
                for k in range(2):
                    q = [cols[0][k], cols[1][k], cols[1][k + 1], cols[0][k + 1]]
                    ctr = sum((v.co for v in q), Vector()) / 4.0
                    pm.face(q, plook, want=Vector((ctr.x, ctr.y, 0.0)))

    x, z, _ = BAG_POS[flour]
    ob = finish(pm, coll, (x, 0.0, z), mat=mat)
    base = Vector((x, 0.0, z))
    gu, gw = Vector(b2g(u)), Vector(b2g(w))
    ob["flour"] = flour
    ob["mouth_center_m"] = r4(base + Vector((0.0, top, 0.0)))
    ob["mouth_half_m"] = [round(mouth_half[0], 4), round(mouth_half[1], 4)]
    ob["mouth_u"] = r4(gu)
    ob["mouth_w"] = r4(gw)
    ob["pour_lip_m"] = r4(base + Vector((0.0, top, 0.0)) + gw * lip_out)
    ob["flour_y_m"] = round(fz, 4)
    ob["grip_m"] = r4(base + Vector((0.0, 0.6 * top, 0.0)))
    ob["height_m"] = round(top + 0.0, 4)
    ob["footprint_m"] = ([spec["W"], spec["D"]] if spec["kind"] == "paper" else [2 * spec["R"], 2 * spec["R"]])
    ob["front_yaw_deg"] = round(face, 2)
    return ob


# =============================================================================
# CONTAINER LABELS (P8, §25.3)
# =============================================================================
def _ell(cx, cy, a, b, rot, n):
    c, s = math.cos(rot), math.sin(rot)
    return [(cx + a * math.cos(t) * c - b * math.sin(t) * s, cy + a * math.cos(t) * s + b * math.sin(t) * c)
            for t in (2.0 * math.pi * k / n for k in range(n))]


def _bar(x0, y0, x1, y1, w):
    dx, dy = x1 - x0, y1 - y0
    L = math.hypot(dx, dy)
    nx, ny = -dy / L * w / 2, dx / L * w / 2
    return [(x0 + nx, y0 + ny), (x0 - nx, y0 - ny), (x1 - nx, y1 - ny), (x1 + nx, y1 + ny)]


def label_icon(kind):
    """The §25.3 icons, lean for the feed set's budget: flat polygons in mm, bottom at y 0, centered on x 0.
    Returns (ink polygons, cut polygons). The shapes match the look-dev (render_p8_pours.py) with fewer sides."""
    P, cut = [], []
    if kind in ("ear", "ear_bran"):
        P.append(_bar(0, 0, 0, 12.5, 0.75))
        for k in range(4):
            y = 4.2 + 2.9 * k
            P.append(_ell(-1.45, y, 2.15, 1.05, math.radians(90 + 32), 8))
            P.append(_ell(1.45, y, 2.15, 1.05, math.radians(90 - 32), 8))
        P.append(_ell(0, 4.2 + 2.9 * 4 - 0.4, 2.1, 1.0, math.radians(90), 8))
        if kind == "ear_bran":
            for x, y in ((-5.0, 3.0), (5.2, 4.2), (-5.6, 8.0), (5.6, 9.4), (-4.6, 12.6), (4.4, 14.4),
                         (-3.0, 16.4), (2.6, 1.2), (-2.8, 0.6)):
                P.append(_ell(x, y, 0.5, 0.5, 0.0, 6))
    elif kind == "ear_awns":
        P.append(_bar(0, 0, 0, 12.0, 0.6))
        for k in range(5):
            y = 3.4 + 2.15 * k
            for sgn in (-1, 1):
                ang = math.radians(90 - sgn * 24)
                cx, cy = sgn * 1.05, y
                P.append(_ell(cx, cy, 1.65, 0.8, ang, 8))
                tx, ty = cx + 1.65 * math.cos(ang), cy + 1.65 * math.sin(ang)
                P.append(_bar(tx, ty, tx + 5.2 * math.cos(ang - sgn * 0.12), ty + 5.2 * math.sin(ang - sgn * 0.12),
                              0.32))
        P.append(_ell(0, 3.4 + 2.15 * 5, 1.6, 0.8, math.radians(90), 8))
        P.append(_bar(0, 3.4 + 2.15 * 5 + 1.5, 0, 3.4 + 2.15 * 5 + 7.0, 0.32))
    elif kind == "ear_two_row":
        P.append(_bar(0, 0, 0, 14.0, 0.75))
        for k in range(4):
            y = 3.6 + 3.2 * k
            for sgn in (-1, 1):
                rot = math.radians(90 - sgn * 10)
                outer = _ell(sgn * 1.55, y, 2.0, 1.3, rot, 8)
                inner = _ell(sgn * 1.55, y, 2.0 - 0.42, 1.3 - 0.42, rot, 8)
                P += [[outer[i], outer[(i + 1) % 8], inner[(i + 1) % 8], inner[i]] for i in range(8)]
                P.append(_ell(sgn * 1.55, y, 1.05, 0.55, rot, 6))
    elif kind == "drop":
        tip, cy, r = 15.0, 6.2, 4.6
        al = math.asin(r / (tip - cy))
        a0, a1 = math.pi / 2 + (math.pi / 2 - al), math.pi / 2 - (math.pi / 2 - al) + 2 * math.pi
        P.append([(0.0, tip)] + [(r * math.cos(a), cy + r * math.sin(a)) for a in np.linspace(a0, a1, 12)])
        cut.append(_ell(-1.7, 6.6, 0.7, 1.8, math.radians(-20), 8))     # a highlight cut, in the jug's glaze
    return P, cut


def _facet_r(r, a, seg):
    m = (math.floor(a / seg) + 0.5) * seg
    return r * math.cos(seg / 2.0) / math.cos(a - m)


def label_surface(key):
    """The label's frame on its prop, in the prop's local Blender space (origin = the prop's footprint center
    on the counter). Returns S(x, y, off) -> point, N(x, y) -> unit normal, the x breaks where the surface
    folds (facet ridges) and the y breaks (profile rings), with x right as seen from the front, y up from the
    label's center and off out of the surface. Ported from render_p8_pours.py's look-dev."""
    spec = LABELS[key]
    up = Vector((0.0, 0.0, 1.0))
    if key == "water":
        jx, _, jz = POS["Prop_Water_Jug"]
        cx, cz = counter_cam_xz()
        f = Vector((cx - jx, -(cz - jz), 0.0)).normalized()          # Blender XY from the jug toward the camera
        phase = math.atan2(jz, -jx)                                  # build_jug's lathe phase: toward the jar
        prof = JUG_PROF[1:6]
        zs, rs = [p[1] for p in prof], [p[0] for p in prof]
        seg = 2.0 * math.pi / JUG_SEG
        a_front = math.atan2(f.y, f.x) + math.radians(spec.get("turn", 0.0))

        def ang(x, y):
            z = spec["zc"] + y
            return a_front + x / float(np.interp(z, zs, rs))

        def S(x, y, off):
            z = spec["zc"] + y
            r = float(np.interp(z, zs, rs))
            a = a_front + x / r
            # build_jug's spout warp: ring 5 (z 0.096) bulges up to 4 mm within 40 degrees of the spout
            d = abs((a - phase + math.pi) % (2.0 * math.pi) - math.pi)
            push = 0.004 * max(0.0, 1.0 - d / math.radians(40.0)) ** 1.5
            rr = _facet_r(r, (a - phase) % (2.0 * math.pi), seg) + off + float(np.interp(z, [0.068, 0.096], [0.0, push]))
            return Vector((math.cos(a) * rr, math.sin(a) * rr, z))

        def N(x, y):
            z = spec["zc"] + y
            a = ang(x, y)
            dr = (float(np.interp(z + 1e-4, zs, rs)) - float(np.interp(z - 1e-4, zs, rs))) / 2e-4
            return Vector((math.cos(a), math.sin(a), -dr)).normalized()
        return S, N, [], [], a_front
    u, w, face = bag_axes(key)
    b = BAGS[key]
    right = up.cross(w)
    if b["kind"] == "paper":
        D, H = b["D"], b["H"]

        def S(x, y, off):
            z = spec["zc"] + y
            return right * x + up * z + w * (D / 2 + 0.0006 * z / H + BAG_PRINT_OFF + off)
        return S, (lambda x, y: w.copy()), [], [], math.atan2(w.y, w.x)
    R, H = b["R"], b["H"]
    prof = [(R - 0.0045, 0.0), (R, 0.032), (R - 0.0045, H)]
    zs, rs = [p[1] for p in prof], [p[0] for p in prof]
    seg = 2.0 * math.pi / SACK_SEG
    phase = math.atan2(w.y, w.x)

    def S(x, y, off):
        z = spec["zc"] + y
        r = float(np.interp(z, zs, rs))
        a = x / R
        rr = _facet_r(r, a % (2.0 * math.pi), seg) + BAG_PRINT_OFF + off
        return Vector((math.cos(phase + a) * rr, math.sin(phase + a) * rr, z))

    def N(x, y):
        z = spec["zc"] + y
        a = phase + x / R
        dr = (float(np.interp(z + 1e-4, zs, rs)) - float(np.interp(z - 1e-4, zs, rs))) / 2e-4
        return Vector((math.cos(a), math.sin(a), -dr)).normalized()
    half = spec["w"] / 2.0
    xb = [k * seg * R for k in range(-3, 4) if abs(k * seg * R) < half - 1e-4]
    yb = [p[1] - spec["zc"] for p in prof if abs(p[1] - spec["zc"]) < spec["h"] / 2.0 - 1e-4]
    return S, N, xb, yb, phase


def _breaks(lo, hi, cuts):
    return [lo] + [c for c in cuts if lo + 1e-5 < c < hi - 1e-5] + [hi]


def build_label(coll, mat, key, parent):
    """One label as a child mesh of its prop. Returns (object, Label3D placement extras)."""
    spec = LABELS[key]
    pm = PropMesh(spec["node"])
    S, N, xb, yb, a_front = label_surface(key)
    w, h, rc = spec["w"], spec["h"], LABEL_RC
    has_paper = spec.get("paper", True)

    def poly(pts2d, off, look):
        vs = [pm.v(S(x, y, off)) for x, y in pts2d]
        ns = [N(x, y) for x, y in pts2d]
        cx = sum(p[0] for p in pts2d) / len(pts2d)
        cy = sum(p[1] for p in pts2d) / len(pts2d)
        pm.face(vs, look, ns, want=N(cx, cy))

    if has_paper:
        # The paper: cells split at every fold of the surface (the sack's ridges and its profile ring), with
        # rounded corners (3 points each). A flat bag is one outline polygon.
        xs = _breaks(-w / 2 + rc, w / 2 - rc, xb)
        ys = _breaks(-h / 2 + rc, h / 2 - rc, yb)
        if not xb and not yb:
            outline = []
            for cu, cw, a0 in ((1, 1, 0.0), (-1, 1, 90.0), (-1, -1, 180.0), (1, -1, 270.0)):
                for k in range(3):
                    a = math.radians(a0 + 45.0 * k)
                    outline.append((cu * (w / 2 - rc) + rc * math.cos(a), cw * (h / 2 - rc) + rc * math.sin(a)))
            poly(outline, LABEL_PAPER_OFF, "label_paper")
        else:
            gx = [-w / 2] + xs + [w / 2]
            gy = [-h / 2] + ys + [h / 2]
            for j in range(len(gy) - 1):
                for i in range(len(gx) - 1):
                    x0, x1, y0, y1 = gx[i], gx[i + 1], gy[j], gy[j + 1]
                    corner = (i in (0, len(gx) - 2)) and (j in (0, len(gy) - 2))
                    if corner:
                        sx = 1.0 if i else -1.0
                        sy = 1.0 if j else -1.0
                        ccx, ccy = sx * (w / 2 - rc), sy * (h / 2 - rc)
                        arc = [(ccx + rc * math.cos(math.radians(t)) * sx, ccy + rc * math.sin(math.radians(t)) * sy)
                               for t in (0.0, 45.0, 90.0)]
                        poly([(ccx, ccy)] + arc, LABEL_PAPER_OFF, "label_paper")
                    else:
                        poly([(x0, y0), (x1, y0), (x1, y1), (x0, y1)], LABEL_PAPER_OFF, "label_paper")
        # The thin ink rule, its bars split at the same folds.
        bw, bh, t = w / 2 - LABEL_RULE_IN, h / 2 - LABEL_RULE_IN, LABEL_RULE_W
        for yy in (-bh, bh):
            xx = _breaks(-bw, bw, xb)
            for xa, xc in zip(xx, xx[1:]):
                poly(_bar(xa, yy, xc, yy, t), LABEL_INK_OFF, "label_ink")
        for xx0 in (-bw, bw):
            yy = _breaks(-bh, bh, yb)
            for ya, yc in zip(yy, yy[1:]):
                poly(_bar(xx0, ya, xx0, yc, t), LABEL_INK_OFF, "label_ink")
    # The icon on top, the word's box below it.
    ih = min(0.0175, 0.40 * h) if has_paper else 0.42 * h
    top = h / 2 - LABEL_PAD - 0.0006
    ink, cut = label_icon(spec["icon"])
    ys_all = [p[1] for pl in ink for p in pl]
    k = ih / (max(ys_all) - min(ys_all))       # meters per icon unit
    y_off = top - ih - min(ys_all) * k
    for pl in ink:
        poly([(x * k, y * k + y_off) for x, y in pl], LABEL_INK_OFF, "label_ink")
    for pl in cut:
        poly([(x * k, y * k + y_off) for x, y in pl], LABEL_CUT_OFF, "label_cut")

    pme = parent.data
    pbvh = BVHTree.FromPolygons([v.co.copy() for v in pme.vertices], [tuple(q.vertices) for q in pme.polygons])
    ob = finish(pm, coll, (0.0, 0.0, 0.0), mat=mat, ao_bvh=pbvh)
    ob.parent = parent
    ob.matrix_parent_inverse = Matrix.Identity(4)
    ob.location = (0.0, 0.0, 0.0)

    icon_bottom = top - ih
    cap_max = min((icon_bottom - 0.0022 + h / 2 - LABEL_PAD) / 1.31, LABEL_CAP_MAX)
    n0 = N(0.0, 0.0)
    nh = Vector((n0.x, n0.y, 0.0)).normalized()                     # the Label3D stands upright
    ng = Vector(b2g(nh))
    yaw = math.degrees(math.atan2(ng.x, ng.z))
    inner_w = w - 2 * LABEL_PAD - 0.0012
    ex = {
        "text_key": spec["key"],
        "panel_center_m": r4(b2g(S(0.0, 0.0, LABEL_PAPER_OFF))),
        "panel_size_m": [w, h],
        "front_normal": r4(b2g(nh)),
        "label3d_yaw_deg": round(yaw, 2),
        "word_bottom_m": r4(b2g(S(0.0, -h / 2 + LABEL_PAD, LABEL_INK_OFF))),
        "baseline_cap_k": spec.get("base_k", LABEL_BASELINE_K),
        "inner_width_m": round(inner_w, 5),
        "cap_max_m": round(cap_max, 5),
        "font": "res://assets/fonts/figtree/Figtree-Variable.ttf",
        "font_weight": 500,
        "font_size": LABEL_FONT_SIZE,
        "cap_em": FIGTREE_CAP_EM,
        "pixel_size_lookdev": spec["px"],
        "cap_lookdev_mm": spec["cap_mm"],
        "modulate": INK_HEX,
        "label3d": ("shaded true, alpha_cut ALPHA_CUT_OPAQUE_PREPASS, double_sided false, billboard disabled, "
                    "no_depth_test false, fixed_size false, cast_shadow off"),
        "pixel_size_rule": "min(cap_max_m / (cap_em * font_size), inner_width_m / text width in px at font_size)",
        "t2_switch": ("Hidden in the GLB (KHR_node_visibility), so the game is unchanged until T2. To show it: "
                      "1) give this mesh the props' material (material_override = HandFeedProps.make_material(), "
                      "as the props get in HandFeedView.build()), cast_shadow off, visible = true while the feed "
                      "shows. 2) Add one Label3D child: text tr(text_key), font at font_weight, font_size, "
                      "modulate, the label3d settings, rotation_degrees (0, label3d_yaw_deg, 0), pixel_size by "
                      "pixel_size_rule. 3) Its baseline's center goes at word_bottom_m + (0, baseline_cap_k * cap, "
                      "0), cap = pixel_size * cap_em * font_size; with Label3D's default centered alignment, raise "
                      "the node by (font.get_ascent(font_size) - font.get_descent(font_size)) / 2 * pixel_size. "
                      "Positions are in the parent prop's space, so the label follows a carried prop. Round props "
                      "(spelt, jug): the flat word floats up to 3.1 mm (sack) or 2.1 mm (jug) off the surface at "
                      "its ends, as in art-direction 25.3. 2 more draw calls per label while shown."),
        "meaning": ("the container's label: cream paper, ink rule and icon as geometry (code 0, plain); the "
                    "name is the Label3D, never baked (hard rule 3). art-direction §25.3 and §25.8.3"),
    }
    for kk, vv in ex.items():
        ob[kk] = vv
    return ob, ex


def hide_in_glb(path, prefix):
    """Marks every node whose name starts with prefix as hidden (glTF KHR_node_visibility, which Godot 4.7.2
    imports as visible = false). Blender 5.3's exporter does not write the extension. Returns the names."""
    import json
    import struct
    with open(path, "rb") as fh:
        data = fh.read()
    jlen = struct.unpack("<I", data[12:16])[0]
    j = json.loads(data[20:20 + jlen])
    rest = data[20 + jlen:]
    hidden = []
    for n in j["nodes"]:
        if n.get("name", "").startswith(prefix):
            n.setdefault("extensions", {})["KHR_node_visibility"] = {"visible": False}
            hidden.append(n["name"])
    used = j.setdefault("extensionsUsed", [])
    if hidden and "KHR_node_visibility" not in used:
        used.append("KHR_node_visibility")
    js = json.dumps(j, separators=(",", ":")).encode("utf-8")
    js += b" " * ((4 - len(js) % 4) % 4)
    out = struct.pack("<III", 0x46546C67, 2, 12 + 8 + len(js) + len(rest)) + struct.pack("<II", len(js), 0x4E4F534A) \
        + js + rest
    with open(path, "wb") as fh:
        fh.write(out)
    return hidden


def empty(coll, name, pos_godot, **extras):
    e = bpy.data.objects.new(name, None)
    e.empty_display_type = "PLAIN_AXES"
    e.empty_display_size = 0.01
    e.location = g2b(*pos_godot)
    for k, v in extras.items():
        e[k] = v
    coll.objects.link(e)
    return e


# =============================================================================
# MATERIAL (Blender look-dev; Godot rebuilds it from the vertex contract)
# =============================================================================
def mat_prop():
    m, t = bj.new_mat("M_Prop")
    m.use_backface_culling = True       # every prop is closed or sits on the counter: one-sided in the GLB
    attr = t.n("ShaderNodeAttribute", attribute_type="GEOMETRY", attribute_name="Color")
    uvn = t.n("ShaderNodeUVMap")
    uvn.uv_map = "UVMap"
    uv = t.sep(uvn.outputs["UV"])
    code = attr.outputs["Alpha"]
    ao = attr.outputs["Color"]
    is_oak = t.math("GREATER_THAN", code, 0.75)
    is_flour = t.math("MULTIPLY", t.math("GREATER_THAN", code, 0.375), t.math("LESS_THAN", code, 0.75))
    is_fill = t.math("MULTIPLY", t.math("GREATER_THAN", code, 0.125), t.math("LESS_THAN", code, 0.375))
    tc = t.n("ShaderNodeTexCoord")
    obj = tc.outputs["Object"]
    d = bks.detail_node(t, "lid_oak_detail.png", obj, bks.LID_TILE_M, box=True)
    oak = t.mix_col(d, bj.hexcol(bj.C["lid_wood_dk"]), bj.hexcol(bj.C["lid_wood_lt"]))
    flour_tint = t.rgb("flour_tint", bj.hexcol(FLOUR_TINTS["white_bread"]))
    fill_tint = t.rgb("fill_tint", bj.hexcol(FILL_TINT_WHITE))
    # Speckle: sparse dark dots from Voronoi cells, about 0.5 to 1 mm.
    vor = t.n("ShaderNodeTexVoronoi")
    t.put(vor.inputs["Vector"], obj)
    vor.inputs["Scale"].default_value = 420.0
    dot = t.math("MULTIPLY", t.math("LESS_THAN", vor.outputs["Distance"], 0.16),
                 t.math("GREATER_THAN", vor.outputs["Color"], 0.0))
    pick = t.n("ShaderNodeSeparateColor")
    t.put(pick.inputs[0], vor.outputs["Color"])
    dot = t.math("MULTIPLY", dot, t.math("GREATER_THAN", pick.outputs[0], 0.72))
    speck = t.math("MULTIPLY", dot, t.math("SUBTRACT", 1.0, uv[1]))
    col = t.mix_col(t.math("MULTIPLY", speck, 0.85), ao, bj.hexcol(SPECK_HEX))
    col = t.mix_col(is_fill, col, fill_tint)
    col = t.mix_col(is_flour, col, flour_tint)
    col = t.mix_col(is_oak, col, oak)
    shade = t.mix_col(t.math("ADD", t.math("ADD", is_oak, is_flour), is_fill), (1, 1, 1, 1), ao)
    mul = t.n("ShaderNodeMix", data_type="RGBA", blend_type="MULTIPLY", clamp_factor=True)
    mul.inputs["Factor"].default_value = 1.0
    ins = [s for s in mul.inputs if s.type == "RGBA"]
    t.put(ins[0], col)
    t.put(ins[1], shade)
    base = [s for s in mul.outputs if s.type == "RGBA"][0]
    rough = t.n("ShaderNodeMix", data_type="FLOAT", clamp_factor=True)
    t.put(rough.inputs["Factor"], is_oak)
    fl = [s for s in rough.inputs if s.type == "VALUE" and s.name in ("A", "B")]
    t.put(fl[0], uv[0])
    t.put(fl[1], t.maprange(d, 0.0, 1.0, 0.6, 0.4, smooth_step=False))
    p = t.principled(Base_Color=base)
    t.put(p.inputs["Roughness"], [s for s in rough.outputs if s.type == "VALUE"][0])
    t.out(p.outputs[0])
    return m, t


def mat_emission(name, hexc, strength=1.0):
    m, t = bj.new_mat(name)
    em = t.n("ShaderNodeEmission")
    em.inputs["Color"].default_value = bj.hexcol(hexc)
    em.inputs["Strength"].default_value = strength
    t.out(em.outputs[0])
    return m


# =============================================================================
# EXPORT AND CHECKS
# =============================================================================
def tri_count(ob):
    return sum(len(p.vertices) - 2 for p in ob.data.polygons)


def export(objs):
    for o in bpy.context.scene.objects:
        o.select_set(False)
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.export_scene.gltf(
        filepath=GLB_OUT, export_format="GLB", use_selection=True, export_apply=False, export_yup=True,
        export_extras=True, export_cameras=False, export_lights=False, export_animations=False,
        export_texcoords=True, export_normals=True, export_tangents=False, export_materials="EXPORT",
        export_image_format="NONE", export_vertex_color="ACTIVE", export_all_vertex_colors=False,
        export_attributes=False)
    print("EXPORTED %s %d bytes" % (os.path.relpath(GLB_OUT, REPO), os.path.getsize(GLB_OUT)))


def tip_check(glass, bowl, scale):
    """The jar on the scale tipped about Spot_Tip_Pivot from 0 to 35 degrees: never below the scale's
    top, never into the bowl. Returns (lowest y, bowl clearance, low lip) in Godot meters."""
    dg = bpy.context.evaluated_depsgraph_get()
    ev = glass.evaluated_get(dg)
    me = ev.to_mesh()
    pts = [Vector((v.co.x, v.co.y, v.co.z + SCALE_TOP)) for v in me.vertices]
    lip = [p for p in pts if p.z > SCALE_TOP + bj.JAR_H - 0.004 and math.hypot(p.x, p.y) < bj.NECK_R]
    ev.to_mesh_clear()
    bvh_b = BVHTree.FromObject(bowl, dg)
    inv_b = bowl.matrix_world.inverted()
    piv = g2b(*PIVOT)
    lowest, clear = 1.0, 1.0
    for deg in range(0, int(TIP_MAX_DEG) + 1):
        rot = Matrix.Rotation(-math.radians(deg), 3, "Y")
        for p in pts:
            q = rot @ (p - piv) + piv
            if math.hypot(q.x, q.y) <= SCALE_R:
                lowest = min(lowest, q.z)
        if deg == int(TIP_MAX_DEG):
            for p in pts[::3]:
                q = rot @ (p - piv) + piv
                hit = bvh_b.find_nearest(inv_b @ q)
                if hit[0] is not None:
                    clear = min(clear, hit[3])
    rot = Matrix.Rotation(-math.radians(TIP_MAX_DEG), 3, "Y")
    low = min((rot @ (p - piv) + piv for p in lip), key=lambda q: q.z)
    return lowest, clear, b2g(low)


def world_tris(ob):
    """An object's triangles in Godot world space, for verify_glb's counter gap check."""
    dg = bpy.context.evaluated_depsgraph_get()
    ev = ob.evaluated_get(dg)
    me = ev.to_mesh()
    me.calc_loop_triangles()
    mw = ob.matrix_world
    co = [b2g(mw @ v.co) for v in me.vertices]
    out = [tuple(co[i] for i in t.vertices) for t in me.loop_triangles]
    ev.to_mesh_clear()
    return out


def footprint_gaps(objs):
    """Plan-view gaps (mm) between the props on the counter and the lid at Spot_Lid_Feed, height by height
    (verify_glb.counter_gaps, the same check the GLB gets)."""
    gaps = vg.counter_gaps({n: world_tris(o) for n, o in objs.items()})
    return {"%s - %s" % k: (round(1000.0 * v, 1) if v <= vg.GAP_NEAR else ">30") for k, v in
            sorted(gaps.items(), key=lambda kv: kv[1])}


WALL_GAP_MIN = 0.004              # every prop stays this far in front of the curved kitchen wall, in plan


def wall_gap(ob):
    """The smallest plan distance (m) from a prop to the kitchen wall's arc (bake_kitchen_wall: a circle of
    WALL_R about Godot z WALL_CZ). Negative means the prop goes through the wall."""
    best = 1e9
    for t in world_tris(ob):
        for x, _, z in t:
            best = min(best, bkw.WALL_R - math.hypot(x, z - bkw.WALL_CZ))
    return best


POUR_TIPS = (100.0, 125.0)        # tip angles (deg) the pour check tries: past level, so the flour slides out
POUR_INSET = 0.010                # the lip sits this far inside the mouth's inner edge, in plan
POUR_LIFT = 0.010                 # and this far above the rim


def pour_check(ob):
    """ux §25.3's pour, as geometry: the bag turned so its lip faces the mouth's center, tipped about the lip,
    the lip POUR_INSET inside the mouth and POUR_LIFT above the rim. For each tip angle, returns the lowest
    bag point above the rim (m, must stay > 0 so nothing touches the glass). The stream falls from the lip,
    POUR_INSET inside the mouth's inner edge. A recommendation for T2's motion, not a measurement of it."""
    mouth_r = bj.NECK_R - bj.WALL
    rim_y = SCALE_TOP + bj.JAR_H
    lip = Vector(ob["pour_lip_m"])
    w = Vector(ob["mouth_w"])
    u = Vector(ob["mouth_u"])
    pts = [Vector(c) for t in world_tris(ob) for c in t]
    side = Vector((lip.x, 0.0, lip.z))
    side = side.normalized() if side.length > 1e-6 else Vector((1.0, 0.0, 0.0))
    target = Vector((0.0, rim_y + POUR_LIFT, 0.0)) + side * (mouth_r - POUR_INSET)
    # Yaw so the front (w) points at the jar's axis, in plan.
    yaw = math.atan2(-side.x, -side.z) - math.atan2(w.x, w.z)
    out = []
    for tip in POUR_TIPS:
        q_yaw = Matrix.Rotation(yaw, 3, Vector((0.0, 1.0, 0.0)))
        u2 = q_yaw @ u
        w2 = q_yaw @ w
        # Tip about the lip's axis so up goes toward the front: R(up) = cos t up + sin t w.
        axis = Vector((0.0, 1.0, 0.0)).cross(w2).normalized() * -1.0
        q_tip = Matrix.Rotation(math.radians(tip), 3, axis)
        if (q_tip @ Vector((0.0, 1.0, 0.0))).dot(w2) < 0.0:
            q_tip = Matrix.Rotation(-math.radians(tip), 3, axis)
        low = min((q_tip @ (q_yaw @ (pt - lip))).y for pt in pts) + target.y - rim_y
        out.append((tip, low))
    return out, target


# =============================================================================
# PREVIEWS
# =============================================================================
def preview_set(coll):
    objs = bp.jar_objects(coll, "hungry")
    for n, o in objs.items():
        if n != "Jar_Lid_Loose":
            o.location.z += SCALE_TOP
    objs["Jar_Lid_Loose"].location = g2b(LID_FEED[0], bj.LID_SKIRT - bj.LID_SEAT_GAP, LID_FEED[1])
    bj.build_counter(coll, (bp.mat_oak_counter(),))
    img = bpy.data.images.load(bkw.WALL_PNG)
    img.colorspace_settings.name = "sRGB"
    wall = bkw.build_wall_mesh("Kitchen_Wall", coll, (bp.emission_mat("M_Kitchen_Wall", img),), "atlas")
    wall.visible_shadow = False
    bp.preset_lights(coll, "counter")
    rig = bpy.data.objects.new("JarTip_preview", None)
    rig.location = g2b(*PIVOT)
    coll.objects.link(rig)
    bpy.context.view_layer.update()
    for n, o in objs.items():
        if n != "Jar_Lid_Loose":
            mw = o.matrix_world.copy()
            o.parent = rig
            o.matrix_world = mw
    return objs, rig


def add_digits(coll, disp):
    cu = bpy.data.curves.new("Scale_Digits_preview", "FONT")
    cu.body = "148 g"
    try:
        cu.font = bpy.data.fonts.load(FONT)
    except Exception as exc:
        print("Figtree not loaded, default font:", exc)
    cu.align_x, cu.align_y = "CENTER", "CENTER"
    cu.size = DIGIT_CAP_M / FIGTREE_CAP_EM
    ob = bpy.data.objects.new("Scale_Digits_preview", cu)
    ob.location = disp
    ob.rotation_euler = (0.0, 0.0, math.radians(WIN_THETA))
    cu.materials.append(mat_emission("M_Digits_preview", DIGIT_HEX, 1.0))
    ob.visible_shadow = False
    coll.objects.link(ob)
    return ob


def set_tip(rig, deg):
    rig.rotation_euler = (0.0, -math.radians(deg), 0.0)
    bpy.context.view_layer.update()


def set_fill(fill, table, grams):
    s = float(np.interp(grams, [g for g, _ in table], [v for _, v in table])) if grams >= 1 else 0.0
    fill.scale = (s, s, s)
    fill.hide_render = grams < 1


def render(sc, path, w, h, samples):
    sc.render.resolution_x, sc.render.resolution_y = w, h
    sc.render.resolution_percentage = 100
    sc.cycles.samples = samples
    sc.render.filepath = path
    t0 = time.time()
    bpy.ops.render.render(write_still=True)
    a = load_rgb(path)
    print("RENDERED %s %dx%d in %.1fs, reserved hues %.3f%%"
          % (os.path.relpath(path, REPO), w, h, time.time() - t0, 100 * bp.reserved_share(a)))
    return a


def load_rgb(path):
    img = bpy.data.images.load(path, check_existing=False)
    w, h = img.size
    px = np.empty(w * h * img.channels, np.float32)
    img.pixels.foreach_get(px)
    a = px.reshape(h, w, img.channels)[::-1, :, :3].copy()
    bpy.data.images.remove(img)
    return a


def home_fit(screen_h, top, bottom):
    fov = 2.0 * math.atan(18.0 / bj.CAM_LENS)
    frac = (bottom - top) / screen_h
    dist = bj.JAR_EXTENT_M / (2.0 * math.tan(fov / 2.0) * frac * (1.0 - 2.0 * bj.FRAME_MARGIN))
    shift = -(0.5 - (top + bottom) * 0.5 / screen_h)
    return dist, shift


HOOCH_13PRO = (-40.0, 10.0, 1.02, (-0.07, 0.08, 0.0))     # §24.4 starting framing (T2 tunes)
STEP_BAND = (0.06, 0.50)                                  # the 3D stays in this share of the screen height
DEVICES = [("SE", 375, 667, 172, 587), ("13 Pro", 390, 844, 199, 730), ("17 Pro Max", 440, 956, 214, 842)]


def bag_camera(cam, flour, dist, pitch):
    """A close look at one bag, from the counter camera's side."""
    x, z, _ = BAG_POS[flour]
    _, _, face = bag_axes(flour)
    spec = BAGS[flour]
    h = spec["H"] + spec.get("ROLL", 0.0115)
    cam.data.shift_y = 0.0
    bkw.place_camera(cam, face - 8.0, pitch, dist, (x, 0.48 * h, z))


def v1_previews(sc, cam, samples, fill, table):
    """6D: the counter view, the four bags and the spoon close up."""
    set_fill(fill, table, 0.0)
    cam.data.shift_y = 0.0
    yaw, pitch, _ = COUNTER_CAM
    bkw.place_camera(cam, yaw, pitch, 0.88, (0.0, 0.075, -0.045))
    render(sc, os.path.join(PREV, "props_v1_counter.png"), 720, 1280, samples)
    tiles = []
    for fl in BAGS:
        bag_camera(cam, fl, 0.36, 22.0)
        tiles.append(render(sc, os.path.join(bpy.app.tempdir, "bag_big_%s.png" % fl), 480, 480, samples))
    gap = 6
    sheet = np.ones((2 * 480 + gap, 2 * 480 + gap, 3), np.float32)
    for i, t in enumerate(tiles):
        r, c = divmod(i, 2)
        sheet[r * (480 + gap):r * (480 + gap) + 480, c * (480 + gap):c * (480 + gap) + 480] = t
    out = os.path.join(PREV, "props_v1_bags.png")
    bks._png(out, np.clip(np.round(sheet * 255.0), 0, 255).astype(np.uint8), 2)
    print("WROTE %s, reserved hues %.3f%%" % (os.path.relpath(out, REPO), 100 * bp.reserved_share(sheet)))
    sx, sz = SPOON_REST
    h = gdir(SPOON_HANDLE_YAW)
    mid = Vector(b2g(h)) * 0.06 + Vector((sx, 0.004, sz))
    bkw.place_camera(cam, SPOON_HANDLE_YAW - 80.0, 38.0, 0.30, tuple(mid))
    render(sc, os.path.join(PREV, "props_v1_spoon.png"), 900, 700, samples)
    set_fill(fill, table, 60.0)


def _hue_sat(rgb):
    mx, mn = max(rgb), min(rgb)
    sat = (mx - mn) / max(mx, 1e-6)
    r, g, b = rgb
    if mx - mn < 1e-6:
        return 0.0, sat
    if mx == r:
        hue = (60.0 * (g - b) / (mx - mn)) % 360.0
    elif mx == g:
        hue = 60.0 * (b - r) / (mx - mn) + 120.0
    else:
        hue = 60.0 * (r - g) / (mx - mn) + 240.0
    return hue, sat


def labels_preview(samples, fill, table):
    """P8 (§25.8.3): the counter view and the five labels close up, one JPEG. The labels show here; in the
    game they stay hidden until T2 adds the Label3D words. Measures the kraft bags' rendered hue."""
    from bpy_extras.object_utils import world_to_camera_view
    sc = bpy.context.scene
    cam = sc.camera
    cam.data.dof.use_dof = False
    set_fill(fill, table, 0.0)
    out_dir = os.path.join(PREV, "p8")
    os.makedirs(out_dir, exist_ok=True)
    yaw, pitch, _ = COUNTER_CAM
    cam.data.shift_y = 0.0
    bkw.place_camera(cam, yaw, pitch, 0.88, (0.0, 0.075, -0.045))
    W0, H0 = 640, 1138
    counter = render(sc, os.path.join(bpy.app.tempdir, "labels_counter.png"), W0, H0, samples)
    def kraft(arr, where):
        """The kraft bags' paper as rendered: a 7 x 7 patch on the front above each label (display values)."""
        hh, ww = arr.shape[:2]
        for fl, zz in (("whole_wheat", 0.085), ("rye", 0.064)):
            bag = bpy.data.objects["Prop_Flour_Bag_" + fl]
            _, w, _ = bag_axes(fl)
            b = BAGS[fl]
            p = bag.matrix_world @ (Vector((0.0, 0.0, zz)) + w * (b["D"] / 2 + 0.0006 * zz / b["H"]))
            v = world_to_camera_view(sc, cam, p)
            px, py = int(round(v.x * ww)), int(round((1.0 - v.y) * hh))
            if not (3 <= px < ww - 3 and 3 <= py < hh - 3) or v.z <= 0.0:
                continue
            patch = arr[py - 3:py + 4, px - 3:px + 4].reshape(-1, 3).mean(axis=0)
            hue, sat = _hue_sat([float(c) for c in patch])
            print("KRAFT %-12s %s in the %s at pixel (%d, %d): hue %.1f, saturation %.2f (Mac estimate, Cycles AgX)"
                  % (fl, LOOKS[b["look"]][0], where, px, py, hue, sat))

    kraft(counter, "counter view")
    tiles = []
    T = 360
    shown = {"Counter", "Kitchen_Wall"}
    for key, spec in LABELS.items():
        ob = bpy.data.objects[spec["node"]]
        c = Vector(list(ob["panel_center_m"]))
        par = ob.parent
        target = Vector(b2g(par.location)) + c
        # A clean close-up: only this prop, its label, the counter and the wall render.
        hidden = [o for o in sc.objects if o.type in ("MESH", "FONT") and not o.hide_render
                  and o.name not in shown | {par.name, ob.name}]
        for o in hidden:
            o.hide_render = True
        bkw.place_camera(cam, ob["label3d_yaw_deg"] - 8.0, 14.0, 0.15 if spec.get("paper", True) else 0.12,
                         tuple(target))
        tiles.append(render(sc, os.path.join(bpy.app.tempdir, "label_%s.png" % key), T, T, samples))
        if key in ("whole_wheat", "rye"):
            kraft(tiles[-1], "close-up")
        for o in hidden:
            o.hide_render = False
    gap = 6
    Wd, Hd = W0 + gap + 2 * T + gap, max(H0, 3 * T + 2 * gap)
    sheet = np.ones((Hd, Wd, 3), np.float32)
    sheet[0:H0, 0:W0] = counter
    for i, t in enumerate(tiles):
        r, cc = divmod(i, 2)
        y0, x0 = r * (T + gap), W0 + gap + cc * (T + gap)
        sheet[y0:y0 + T, x0:x0 + T] = t
    path = os.path.join(out_dir, "labels_v1.jpg")
    img = bpy.data.images.new("labels_v1", Wd, Hd, alpha=False, float_buffer=False)
    px4 = np.ones((Hd, Wd, 4), np.float32)
    px4[..., :3] = np.clip(sheet[::-1], 0.0, 1.0)
    img.pixels.foreach_set(px4.ravel())
    img.filepath_raw = path
    img.file_format = "JPEG"
    try:
        img.save(filepath=path, quality=84)
    except TypeError:
        img.save()
    bpy.data.images.remove(img)
    print("WROTE %s %dx%d, %d KB, reserved hues %.3f%% (counter view %.3f%%)"
          % (os.path.relpath(path, REPO), Wd, Hd, os.path.getsize(path) // 1024, 100 * bp.reserved_share(sheet),
             100 * bp.reserved_share(counter)))
    set_fill(fill, table, 60.0)


def previews(samples, objs, rig, mat_t, fill, table):
    sc = bpy.context.scene
    cam = sc.camera
    cam.data.dof.use_dof = False
    os.makedirs(PREV, exist_ok=True)
    fill_tint = mat_t.vals["fill_tint"].outputs[0]
    flour_tint = mat_t.vals["flour_tint"].outputs[0]
    shots = [
        # name, tip, grams, yaw, pitch, dist, target (Godot), step framing
        ("on_scale", 0.0, 60.0, -12.0, 28.0, 0.50, (0.0, 0.085, 0.012), False),
        # The hooch step at §24.4's 13 Pro starting framing: 3D between 6% and 50% of the screen height
        ("bowl", TIP_MAX_DEG, 5.0, HOOCH_13PRO[0], HOOCH_13PRO[1], HOOCH_13PRO[2], HOOCH_13PRO[3], True),
        ("jug", 0.0, 60.0, 14.0, 25.0, 0.58, (0.070, 0.100, -0.050), False),
    ]
    starter = [objs[n] for n in ("Starter_Body", "Starter_Liner") if n in objs]
    for name, tip, grams, yaw, pitch, dist, target, step in shots:
        set_tip(rig, tip)
        set_fill(fill, table, grams)
        for o in starter:          # the starter's pour is T2's shader; a rigid tipped starter would mislead
            o.hide_render = tip > 0.0
        path = os.path.join(PREV, "props_v0_%s.png" % name)
        if step:
            cam.data.shift_y = -(0.5 - 0.5 * (STEP_BAND[0] + STEP_BAND[1]))
            bkw.place_camera(cam, yaw, pitch, dist, target)
            a = render(sc, path, 720, int(round(720 * 844 / 390)), samples)
            cut = int(round(a.shape[0] * STEP_BAND[1]))
            a[cut:] = 0.55 * a[cut:] + 0.45 * np.array(bj.hexcol("#3B3732")[:3]) ** (1 / 2.2)
            a[cut:cut + 2] = 0.25
            bks._png(path, np.clip(np.round(a * 255.0), 0, 255).astype(np.uint8), 2)
        else:
            cam.data.shift_y = 0.0
            bkw.place_camera(cam, yaw, pitch, dist, target)
            render(sc, path, 720, 1280, samples)
    set_tip(rig, 0.0)
    for o in starter:
        o.hide_render = False
    v1_previews(sc, cam, samples, fill, table)

    # The check sheet: the home frame on three phones (the jar on the scale, the target 20 mm higher),
    # a plan view, the four flour tints and the discard at four weights.
    s_samples = max(16, samples // 2)
    tiles = []
    set_fill(fill, table, 60.0)
    for label, w, h, top, bottom in DEVICES:
        dist, shift = home_fit(h, top, bottom)
        cam.data.shift_y = shift
        bkw.place_camera(cam, bj.HOME_YAW_DEG, bj.HOME_PITCH_DEG, dist,
                         (0.0, bj.JAR_CENTER_Y + SCALE_TOP, 0.0))
        ph = 600
        pw = int(round(ph * w / h))
        a = render(sc, os.path.join(bpy.app.tempdir, "home_%s.png" % label.replace(" ", "_")), pw, ph, s_samples)
        print("HOME %s: distance %.3f m, shift %.3f" % (label, dist, shift))
        tiles.append(a)
    cam.data.shift_y = 0.0
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = 0.54
    cam.location = g2b(-0.050, 1.0, -0.030)
    cam.rotation_euler = (0.0, 0.0, 0.0)
    plan = render(sc, os.path.join(bpy.app.tempdir, "plan.png"), 600, 600, s_samples)
    cam.data.type = "PERSP"
    row2 = []
    for fl in BAGS:
        bag_camera(cam, fl, 0.34, 24.0)
        row2.append(render(sc, os.path.join(bpy.app.tempdir, "bag_%s.png" % fl), 372, 300, s_samples))
    row3 = []
    for g in (10.0, 50.0, 120.0, 200.0):
        set_fill(fill, table, g)
        bkw.place_camera(cam, -12.0, 42.0, 0.34, (-0.150, 0.030, 0.0))
        row3.append(render(sc, os.path.join(bpy.app.tempdir, "fill_%d.png" % g), 372, 300, s_samples))
    set_fill(fill, table, 60.0)
    gap = 6
    W = sum(t.shape[1] for t in tiles) + plan.shape[1] + 3 * gap
    H = 600 + 300 * 2 + 2 * gap
    sheet = np.ones((H, W, 3), np.float32)
    x = 0
    for t in tiles + [plan]:
        sheet[0:t.shape[0], x:x + t.shape[1]] = t
        x += t.shape[1] + gap
    for r, row in enumerate((row2, row3)):
        y0 = 600 + gap + r * (300 + gap)
        x = 0
        for t in row:
            sheet[y0:y0 + 300, x:x + t.shape[1]] = t
            x += t.shape[1] + gap
    out = os.path.join(PREV, "props_v0_check.png")
    bks._png(out, np.clip(np.round(sheet * 255.0), 0, 255).astype(np.uint8), 2)
    print("WROTE %s %dx%d, reserved hues %.3f%%" % (os.path.relpath(out, REPO), W, H, 100 * bp.reserved_share(sheet)))


# =============================================================================
def main():
    t0 = time.time()
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    samples = int(argv[argv.index("--preview-samples") + 1]) if "--preview-samples" in argv else 64

    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    sc.unit_settings.system = "METRIC"
    coll = bpy.data.collections.new("GLB_Export")
    sc.collection.children.link(coll)
    bj.setup_world()
    mat, mat_t = mat_prop()

    fill_prof, table = solve_fill()
    worst = fill_checks(fill_prof)
    print("FILL mound top %.4f m above the bowl's base at s = 1 (%.0f g); worst edge miss %.2f mm (<= 0 is hidden)"
          % (fill_prof[-1][1], FILL_MAX_G, 1000.0 * worst))
    print("FILL table (grams, s):", table)

    scale, disp = build_scale(coll, mat)
    bowl = build_bowl(coll, mat)
    fill = build_fill(coll, mat, fill_prof)
    fill["fill_scale_table"] = table
    fill["rule"] = ("Scale uniformly (s, s, s) from this origin, s from fill_scale_table by grams in the bowl "
                    "(discard plus any hooch), linear in between. Hide under 1 g. Never above 1.")
    fill["visual_share"] = FILL_VISUAL
    jug, tip = build_jug(coll, mat)
    spoon = build_spoon(coll, mat)
    bags = [build_bag(coll, mat, fl) for fl in BAGS]
    props = [scale, bowl, fill, jug, spoon] + bags
    by_node = {o.name: o for o in props}
    labels = []
    for key, spec in LABELS.items():
        ob, ex = build_label(coll, mat, key, by_node[spec["parent"]])
        labels.append(ob)
    bpy.context.view_layer.update()

    jx, _, jz = POS["Prop_Water_Jug"]
    spout_g = Vector(b2g(tip)) + Vector((jx, 0.0, jz))
    empties = [
        empty(coll, "Spot_Scale_Top", (0.0, SCALE_TOP, 0.0),
              meaning="the jar's root while it's on the scale; every step framing's target moves up 20 mm"),
        empty(coll, "Spot_Tip_Pivot", PIVOT, axis=[0.0, 0.0, 1.0], max_deg=TIP_MAX_DEG,
              sign="a positive angle about +Z tips the mouth toward -X, over the bowl",
              meaning="the hooch pour tips the jar about the line through here parallel to Godot Z, toward -X: "
                      "the center of the glass's rounded base edge, so it rolls on the scale with no gap"),
        empty(coll, "Spot_Pour_Bowl", POUR_SPOT, meaning="where the hooch stream and the discard spoon land"),
        empty(coll, "Spot_Scale_Display", b2g(disp),
              label_rotation_deg=[-90.0, WIN_THETA, 0.0], glass_m=[WIN_W, WIN_D], cap_height_m=DIGIT_CAP_M,
              em_m=round(DIGIT_CAP_M / FIGTREE_CAP_EM, 5), max_text_width_m=0.040,
              meaning="the scale's Label3D: position here, rotation_degrees (-90, -12, 0), pixel_size = em_m / font_size"),
        empty(coll, "Spot_Jug_Spout", tuple(spout_g), dir=r4(b2g((Vector((-jx, jz, 0.0))).normalized())),
              meaning="the jug's spout tip at rest: the water stream starts here (it moves with the jug)"),
        empty(coll, "Spot_Lid_Feed", (LID_FEED[0], bj.LID_SKIRT - bj.LID_SEAT_GAP, LID_FEED[1]), lid="Jar_Lid_Loose",
              meaning="where the screw lid rests on the counter during the hand feed (as Spot_Lid in jar_v0.glb: "
                      "the lid's origin here, right side up). Spot_Lid's 6B place is too close to the jar "
                      "in the counter view"),
    ]
    total = 0
    print("%-20s %-28s %6s %6s" % ("node", "Godot position (m)", "verts", "tris"))
    for o in props:
        n = tri_count(o)
        total += n
        print("%-20s %-28s %6d %6d" % (o.name, "(%.4f, %.4f, %.4f)" % b2g(o.location), len(o.data.vertices), n))
    for e in empties:
        print("%-20s %-28s" % (e.name, "(%.4f, %.4f, %.4f)" % b2g(e.location)))
    print("TOTAL props tris %d (cap %d), mesh surfaces %d" % (total, BUDGET_TRIS, len(props)))
    label_total = 0
    for o in labels:
        n = tri_count(o)
        label_total += n
        print("LABEL %-18s under %-27s %5d verts %4d tris, yaw %7.2f, cap_max %.1f mm, center %s"
              % (o.name, o.parent.name, len(o.data.vertices), n, o["label3d_yaw_deg"], 1000.0 * o["cap_max_m"],
                 list(o["panel_center_m"])))
    print("TOTAL label tris %d (cap %d), 5 surfaces, hidden until T2 shows them" % (label_total, LABEL_TRI_CAP))
    print("SPOON rests tilted %.2f degrees, handle_dir %s, up_dir %s" % (spoon["rest_tilt_deg"], list(spoon["handle_dir"]),
                                                                         list(spoon["up_dir"])))
    for b in bags:
        print("BAG %-12s front %6.1f deg, mouth %s half %s, pour lip %s, flour y %.4f, tris %d"
              % (b["flour"], b["front_yaw_deg"], list(b["mouth_center_m"]), list(b["mouth_half_m"]),
                 list(b["pour_lip_m"]), b["flour_y_m"], tri_count(b)))

    os.makedirs(os.path.dirname(GLB_OUT), exist_ok=True)
    if "--check-only" not in argv:
        export(props + empties + labels)
        hidden = hide_in_glb(GLB_OUT, "Label_")
        print("HIDDEN (KHR_node_visibility) %s, %d bytes" % (", ".join(hidden), os.path.getsize(GLB_OUT)))

    # --- The preview set (never exported) ---------------------------------------------------------------
    rcoll = bpy.data.collections.new("Render_Only")
    sc.collection.children.link(rcoll)
    objs, rig = preview_set(rcoll)
    add_digits(rcoll, disp)
    for o in props + labels:
        o.visible_shadow = False        # Godot draws no shadow maps; the counter shader fakes the jar's only
    bj.setup_render(samples, 100)
    sc.camera.data.dof.use_dof = False
    counter = {o.name: o for o in [scale, bowl, jug, spoon] + bags}
    counter["lid (feed spot)"] = objs["Jar_Lid_Loose"]
    gaps = footprint_gaps(counter)
    print("FOOTPRINT gaps (mm):", gaps)
    gap_ok = all(v == ">30" or v >= 1000.0 * vg.GAP_MIN for v in gaps.values())
    lowest, clear, low_lip = tip_check(objs["Jar_Glass"], bowl, scale)
    print("TIP 0 to %.0f deg about (%.4f, %.4f, %.4f): lowest glass point y %.5f (scale top %.3f), "
          "glass to bowl %.1f mm at %.0f deg, low lip at (%.4f, %.4f, %.4f)"
          % (TIP_MAX_DEG, PIVOT[0], PIVOT[1], PIVOT[2], lowest, SCALE_TOP, 1000.0 * clear, TIP_MAX_DEG, *low_lip))
    tip_ok = lowest >= SCALE_TOP - 1e-5 and clear > 0.002
    walls = {o.name: wall_gap(o) for o in [scale, bowl, jug, spoon] + bags}
    wall_ok = all(v >= WALL_GAP_MIN for v in walls.values())
    print("WALL nearest: " + ", ".join("%s %.1f mm" % (n, 1000.0 * v) for n, v in
                                       sorted(walls.items(), key=lambda kv: kv[1])[:3]))
    pour_ok = True
    for b in bags:
        tips, target = pour_check(b)
        pour_ok = pour_ok and all(low > 0.0 for _, low in tips)
        print("POUR %-12s lip at (%.4f, %.4f, %.4f), %.0f mm inside the mouth; lowest bag point above the rim: %s"
              % (b["flour"], *target, 1000.0 * POUR_INSET,
                 ", ".join("%.1f mm at %.0f deg" % (1000.0 * low, t) for t, low in tips)))
    set_fill(fill, table, 60.0)
    bpy.context.preferences.filepaths.save_version = 0
    if "--check-only" not in argv:
        bpy.ops.wm.save_as_mainfile(filepath=BLEND_OUT, compress=True)
        print("SAVED", os.path.relpath(BLEND_OUT, REPO))
    if "--labels-preview" in argv:
        labels_preview(samples, fill, table)
    elif "--no-preview" not in argv and "--check-only" not in argv:
        previews(samples, objs, rig, mat_t, fill, table)
    ok = total <= BUDGET_TRIS and worst <= 0.0 and tip_ok and gap_ok and pour_ok and wall_ok \
        and label_total <= LABEL_TRI_CAP
    print("%s: props %d tris, labels %d tris, fill edge hidden %s, tip clear %s, counter gaps %s, pour clear %s, "
          "wall clear %s" % ("PASS" if ok else "FAIL", total, label_total, worst <= 0.0, tip_ok, gap_ok, pour_ok,
                             wall_ok))
    print("DONE in %.1fs" % (time.time() - t0))
    if not ok:
        sys.exit(1)


if __name__ == "__main__":
    main()
