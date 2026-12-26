"""Sourdough Phase 8: pour streams and container labels, look-dev renders (art-direction §25.1 and §25.3 drafts).

Render only. It builds direction B's counter scene with render_p8_directions.py (jar on the scale, the feed
props, the tiled wall, B's colors and lights), then poses a prop over the jar's mouth the way the game does
(hand_feed_view.gd: the lip 10 mm inside the mouth and 10 mm above the rim) and renders the pour twice:
today's stream (the game's thin opaque cylinder) and the proposed one. It saves no .blend and exports nothing.

Run headless from the repo root:
  /Applications/Blender.app/Contents/MacOS/Blender -b -P art/blender/scripts/render_p8_pours.py
Options after "--": --samples N (default 56), --only water,flour,starter,labels, --no-sheet,
--keep DIR (also copy each single render to DIR, for review)

Writes art/previews/p8/:
  pour_sheet.jpg       3 rows (water, flour, starter) x 2 columns (today, proposed)
  labels_counter.jpg   the counter view on the iPhone SE (375 x 667 pt at 2x), the bags with their labels
  labels_bags.jpg      the five labels close up (four flour bags and the water jug)
The label words are rendered here only to judge size and layout. In the game they are Label3D nodes whose
text comes from tr() (hard rule 3), never baked into a texture.
"""

import math
import os
import shutil
import sys
import tempfile
import time

import bmesh
import bpy
import numpy as np
from bpy_extras.object_utils import world_to_camera_view
from mathutils import Matrix, Vector, noise
from mathutils.bvhtree import BVHTree

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import build_jar as bj  # noqa: E402
import build_places as bp  # noqa: E402
import build_props as bpr  # noqa: E402
import bake_kitchen_wall as bkw  # noqa: E402
import render_p8_directions as rd  # noqa: E402

OUT = rd.OUT
SCRATCH = tempfile.mkdtemp(prefix="p8pours_")
DIR_KEY = "b"
TILE = (900, 1100)
FONT = bpr.FONT
CAP_EM = bpr.FIGTREE_CAP_EM

# The game's pour geometry (hand_feed_view.gd)
RIM_Y = bpr.SCALE_TOP + bj.JAR_H                 # the mouth's top on the scale (Godot y)
MOUTH_R = bj.NECK_R - bj.WALL                    # 0.034
LIP_IN, LIP_UP = 0.010, 0.010                    # LIP_IN_M, LIP_UP_M
JUG_TIP, BAG_TIP, JAR_TIP = 55.0, 110.0, 35.0    # JUG_TIP_DEG, BAG_TIP_DEG, TIP_MAX_DEG
G = Vector((0.0, -9.81, 0.0))
FEED_LEVEL = 0.016                               # the kept starter before the feed (about 80 g)

# Today's stream (HandFeedView._make_stream): CylinderMesh r 2.2 to 1.6 mm, 8 sides, roughness 0.08
TODAY_R = (0.0022, 0.0016)
WATER_COLOR = (0.80, 0.86, 0.88)                 # sRGB, as Godot's Color()
FLOUR_DRY = "#F4EFE6"                            # HandFeedProps.FLOUR_DRY white_bread
FILL_BASE = (0.93, 0.88, 0.78)
STARTER_TINT = "#F5EBD6"                         # white_bread tint (build_props FILL_TINT_WHITE)
PASTE = "#E5D3A9"                                # the rope's paste, hue 42: no subsurface (its red scatter read peach)

# Labels (§25.3 draft)
# Kraft and dark kraft, moved off peach. The brief's first try (#BFA677, #957E5C: hue 39 and 36 as sRGB) rendered
# at hue 33 to 35 on the SE counter view (the warm key pulls it 2 to 4 degrees), so the pair is nudged yellower.
KRAFT_TRY = ("#BFA677", "#957E5C")
KRAFT = ("#BDAA7A", "#93835F")                   # hue 43 and 42 as sRGB, about 38 to 40 rendered
INK = "#2B3A52"                                  # B's ink navy, printed
PAPER = "#F3EADB"                                # cream label paper (print_cream)
NAMES = {"white_bread": "Bread flour", "whole_wheat": "Whole wheat", "rye": "Rye", "spelt": "Spelt",
         "jug": "Water"}                         # en.csv FLOUR_* and COUNTER_BTN_WATER, for the look-dev only
LABELS = {   # w, h (m, arc length on round props), center height on the prop, icon
    "white_bread": dict(w=0.052, h=0.046, zc=0.091, icon="ear"),
    "whole_wheat": dict(w=0.058, h=0.046, zc=0.052, icon="ear_bran"),
    "rye":         dict(w=0.064, h=0.042, zc=0.038, icon="ear_awns"),
    "spelt":       dict(w=0.052, h=0.046, zc=0.046, icon="ear_two_row"),
    "jug":         dict(w=0.036, h=0.032, zc=0.076, icon="drop", paper=False, turn=-18.0),
}
CAP_MAX = 0.011                                  # one size class: short names stop at 11 mm caps
SE_PT = (375, 667)
SE_REGION = (145, 514)   # ux's counter region (183 to 650 of 844) scaled to the SE's 667 pt: an estimate
SE_PX = (750, 1334)


def g2b(x, y, z):
    return Vector((x, -z, y))


def b2g(v):
    return Vector((v[0], v[2], -v[1]))


C4 = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))    # Godot to Blender


def godot_to_blender_matrix(m):
    return C4 @ m @ C4.inverted()


def srgb_lin(c):
    c = np.asarray(c, dtype=np.float64)
    v = np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)
    return (float(v[0]), float(v[1]), float(v[2]), 1.0)


def hexlin(h):
    return srgb_lin(rd.srgb(h))


def smoothstep(a, b, x):
    t = min(max((x - a) / (b - a), 0.0), 1.0)
    return t * t * (3.0 - 2.0 * t)


# =============================================================================
# Materials
# =============================================================================
def mat_today(name, srgb3):
    m, t = bj.new_mat(name)
    p = t.principled(Base_Color=srgb_lin(srgb3))
    t.put(p.inputs["Roughness"], 0.08)
    t.out(p.outputs[0])
    return m


def periodic_uv(t, k_around, k_along):
    """(cos 2 pi u, sin 2 pi u) * k_around, v * k_along: a seamless coordinate around a tube."""
    uvn = t.n("ShaderNodeUVMap")
    uvn.uv_map = "UVMap"
    uv = t.sep(uvn.outputs["UV"])
    ang = t.math("MULTIPLY", uv[0], 2.0 * math.pi)
    return t.combine(t.math("MULTIPLY", t.math("COSINE", ang), k_around),
                     t.math("MULTIPLY", t.math("SINE", ang), k_around),
                     t.math("MULTIPLY", uv[1], k_along)), uv


def mat_water():
    """Opaque water (D-009: the stream stays in the opaque pass). The body is a tint of what lies behind,
    darker and cooler at grazing angles, with a glossy coat and lengthwise flow streaks in the normal."""
    m, t = bj.new_mat("M_P8_Water")
    co, _ = periodic_uv(t, 1.6, 0.45)
    nz = t.n("ShaderNodeTexNoise")
    t.put(nz.inputs["Vector"], co)
    nz.inputs["Scale"].default_value = 1.0
    nz.inputs["Detail"].default_value = 3.0
    bump = t.n("ShaderNodeBump")
    bump.inputs["Strength"].default_value = 0.35
    bump.inputs["Distance"].default_value = 0.0004
    t.put(bump.inputs["Height"], nz.outputs["Fac"])
    lw = t.n("ShaderNodeLayerWeight")
    lw.inputs["Blend"].default_value = 0.35
    t.put(lw.inputs["Normal"], bump.outputs["Normal"])
    edge = t.maprange(lw.outputs["Facing"], 0.15, 0.85)
    body = t.mix_col(edge, hexlin("#A3B8C1"), hexlin("#64808D"))
    body = t.mix_col(t.maprange(nz.outputs["Fac"], 0.42, 0.66, 0.0, 0.40), body, hexlin("#EEF4F6"))
    p = t.principled(Base_Color=body)
    t.put(p.inputs["Roughness"], 0.03)
    t.put(p.inputs["IOR"], 1.33)
    t.put(p.inputs["Specular IOR Level"], 0.75)
    t.put(p.inputs["Coat Weight"], 0.6)
    t.put(p.inputs["Coat Roughness"], 0.02)
    t.put(p.inputs["Normal"], bump.outputs["Normal"])
    t.out(p.outputs[0])
    return m


def mat_flour_curtain(length_cm):
    """A powdery ribbon: frayed, noisy edges that widen down the fall, lengthwise streaks, holes near the
    bottom. In Godot: alpha scissor plus alpha-to-coverage on the same noise (opaque prepass)."""
    m, t = bj.new_mat("M_P8_Flour_Curtain")
    uvn = t.n("ShaderNodeUVMap")
    uvn.uv_map = "UVMap"
    uv = t.sep(uvn.outputs["UV"])
    f = t.math("DIVIDE", uv[1], length_cm, clamp=True)                      # 0 at the lip, 1 at the landing
    edge = t.math("MULTIPLY", t.math("ABSOLUTE", t.math("SUBTRACT", uv[0], 0.5)), 2.0)

    def noise(sx, sy, w, detail):
        nz = t.n("ShaderNodeTexNoise")
        t.put(nz.inputs["Vector"], t.combine(t.math("MULTIPLY", uv[0], sx), t.math("MULTIPLY", uv[1], sy), w))
        nz.inputs["Scale"].default_value = 1.0
        nz.inputs["Detail"].default_value = detail
        nz.inputs["Roughness"].default_value = 0.6
        return nz.outputs["Fac"]

    def sstep(lo, hi, x):   # smoothstep with socket bounds
        k = t.math("DIVIDE", t.math("SUBTRACT", x, lo), t.math("SUBTRACT", hi, lo), clamp=True)
        return t.math("MULTIPLY", k, t.math("MULTIPLY", k, t.math("SUBTRACT", 3.0, t.math("MULTIPLY", k, 2.0))))
    n1 = noise(4.0, 0.35, 0.0, 5.0)      # broad edge wander
    n2 = noise(24.0, 0.9, 3.7, 2.0)      # lengthwise streaks
    n3 = noise(9.0, 2.2, 7.1, 3.0)       # breaks and holes
    jitter = t.math("MULTIPLY", t.math("SUBTRACT", n1, 0.5), t.math("ADD", 0.6, t.math("MULTIPLY", f, 1.3)))
    fray = t.math("ADD", t.math("ADD", edge, jitter), t.math("MULTIPLY", t.math("SUBTRACT", n2, 0.5), 0.45))
    lo = t.math("SUBTRACT", 0.42, t.math("MULTIPLY", f, 0.32))
    hi = t.math("ADD", lo, t.math("ADD", 0.22, t.math("MULTIPLY", f, 0.25)))
    a_edge = t.math("SUBTRACT", 1.0, sstep(lo, hi, fray))
    holes = sstep(0.30, 0.50, t.math("ADD", n3, t.math("MULTIPLY", t.math("SUBTRACT", 1.0, f), 0.22)))
    streak = t.math("ADD", 0.55, t.math("MULTIPLY", sstep(0.35, 0.65, n2), 0.45))
    alpha = t.math("MULTIPLY", t.math("MULTIPLY", a_edge, holes), streak)
    alpha = t.math("MULTIPLY", alpha, t.math("SUBTRACT", 1.0, t.math("MULTIPLY", f, 0.35)), clamp=True)
    shade = t.maprange(n2, 0.3, 0.7, 0.88, 1.0, smooth_step=False)
    col = t.mix_col(shade, hexlin("#D9D2C4"), hexlin(FLOUR_DRY))
    p = t.principled(Base_Color=col)
    t.put(p.inputs["Roughness"], 1.0)
    t.put(p.inputs["Sheen Weight"], 0.5)
    t.put(p.inputs["Alpha"], alpha)
    t.out(p.outputs[0])
    return m


def mat_flour(name, alpha=1.0, bumpy=True):
    m, t = bj.new_mat(name)
    p = t.principled(Base_Color=hexlin(FLOUR_DRY))
    t.put(p.inputs["Roughness"], 0.95)
    t.put(p.inputs["Specular IOR Level"], 0.2)
    t.put(p.inputs["Sheen Weight"], 0.4)
    t.put(p.inputs["Alpha"], alpha)
    if bumpy:
        tc = t.n("ShaderNodeTexCoord")
        nz = t.n("ShaderNodeTexNoise")
        t.put(nz.inputs["Vector"], tc.outputs["Object"])
        nz.inputs["Scale"].default_value = 900.0
        bump = t.n("ShaderNodeBump")
        bump.inputs["Strength"].default_value = 0.25
        bump.inputs["Distance"].default_value = 0.0002
        t.put(bump.inputs["Height"], nz.outputs["Fac"])
        t.put(p.inputs["Normal"], bump.outputs["Normal"])
    t.out(p.outputs[0])
    return m


def mat_paste(name, rope):
    """Glossy, creamy paste. On the rope the bubbles are pockets stretched along the flow."""
    m, t = bj.new_mat(name)
    if rope:
        co, _ = periodic_uv(t, 2.2, 0.55)
        scale = 1.0
    else:
        co = t.n("ShaderNodeTexCoord").outputs["Object"]
        scale = 260.0
    vor = t.n("ShaderNodeTexVoronoi")
    t.put(vor.inputs["Vector"], co)
    vor.inputs["Scale"].default_value = scale
    pick = t.n("ShaderNodeSeparateColor")
    t.put(pick.inputs[0], vor.outputs["Color"])
    sparse = t.math("GREATER_THAN", pick.outputs[0], 0.45 if rope else 0.55)
    pocket = t.math("MULTIPLY", t.maprange(vor.outputs["Distance"], 0.40 if rope else 0.22, 0.14 if rope else 0.12), sparse)
    base = hexlin(PASTE)
    col = t.mix_col(t.math("MULTIPLY", pocket, 0.85), base, hexlin("#C4AA80"))
    bump = t.n("ShaderNodeBump")
    bump.inputs["Strength"].default_value = 0.6
    bump.inputs["Distance"].default_value = 0.0006
    bump.invert = True
    t.put(bump.inputs["Height"], pocket)
    p = t.principled(Base_Color=col)
    t.put(p.inputs["Roughness"], t.mix_col(pocket, (0.26, 0.26, 0.26, 1), (0.10, 0.10, 0.10, 1)))
    t.put(p.inputs["Coat Weight"], 0.3)
    t.put(p.inputs["Coat Roughness"], 0.12)
    t.put(p.inputs["Normal"], bump.outputs["Normal"])
    t.out(p.outputs[0])
    return m


def mat_plain(name, hexc, rough):
    m, t = bj.new_mat(name)
    p = t.principled(Base_Color=hexlin(hexc))
    t.put(p.inputs["Roughness"], rough)
    t.out(p.outputs[0])
    return m


# =============================================================================
# Geometry
# =============================================================================
def link(ob, coll):
    coll.objects.link(ob)
    return ob


def mesh_object(name, verts, faces, mat, coll, uvs=None, smooth=True):
    me = bpy.data.meshes.new(name)
    me.from_pydata([tuple(v) for v in verts], [], faces)
    if uvs is not None:
        uvl = me.uv_layers.new(name="UVMap")
        uvl.data.foreach_set("uv", np.asarray(uvs, np.float32).ravel())
    me.polygons.foreach_set("use_smooth", [smooth] * len(me.polygons))
    me.materials.append(mat)
    me.update()
    return link(bpy.data.objects.new(name, me), coll)


def resample(pts, attrs, step):
    """Uniform arc-length resampling of a polyline and its per-point attribute tuples."""
    s = [0.0]
    for a, b in zip(pts, pts[1:]):
        s.append(s[-1] + (b - a).length)
    n = max(2, int(round(s[-1] / step)) + 1)
    out_p, out_a = [], []
    j = 0
    for i in range(n):
        si = s[-1] * i / (n - 1)
        while j < len(s) - 2 and s[j + 1] < si:
            j += 1
        f = (si - s[j]) / max(s[j + 1] - s[j], 1e-9)
        out_p.append(pts[j].lerp(pts[j + 1], f))
        out_a.append(tuple(x + (y - x) * f for x, y in zip(attrs[j], attrs[j + 1])))
    return out_p, out_a


def smooth_path(pts, iters, w=0.5, fixed=()):
    p = [q.copy() for q in pts]
    for _ in range(iters):
        q = [x.copy() for x in p]
        for i in range(1, len(p) - 1):
            if i in fixed:
                continue
            q[i] = p[i].lerp((p[i - 1] + p[i + 1]) * 0.5, w)
        p = q
    return p


def tube(name, pts, radii, mat, coll, sides=14, closed=False, cap_end=False, ref=None, v_scale=100.0):
    """A tube along Blender points with parallel-transport frames. radii[i] = (rx, ry): rx along the frame's
    N (seeded by `ref`), ry along B. UV: u around (0..1), v = arc length * v_scale (cm by default)."""
    n = len(pts)
    T = []
    for i in range(n):
        a = pts[(i - 1) % n] if closed else pts[max(i - 1, 0)]
        b = pts[(i + 1) % n] if closed else pts[min(i + 1, n - 1)]
        T.append((b - a).normalized())
    r0 = ref if ref is not None else T[0].cross(Vector((0.0, 0.0, 1.0)))
    if r0.length < 1e-6:
        r0 = T[0].orthogonal()
    nv = (r0 - T[0] * r0.dot(T[0])).normalized()
    N = []
    for i in range(n):
        if i:
            ax = T[i - 1].cross(T[i])
            if ax.length > 1e-9:
                nv = Matrix.Rotation(T[i - 1].angle(T[i]), 3, ax.normalized()) @ nv
            nv = (nv - T[i] * nv.dot(T[i])).normalized()
        N.append(nv.copy())
    verts = []
    for i, p in enumerate(pts):
        rx, ry = radii[i]
        B = T[i].cross(N[i])
        for j in range(sides):
            a = 2.0 * math.pi * j / sides
            verts.append(p + N[i] * (rx * math.cos(a)) + B * (ry * math.sin(a)))
    s = [0.0]
    for a, b in zip(pts, pts[1:]):
        s.append(s[-1] + (b - a).length)
    faces, uvs = [], []
    for i in range(n if closed else n - 1):
        i2 = (i + 1) % n
        v1 = s[i] * v_scale
        v2 = (s[i2] if i2 > i else s[-1] + (pts[0] - pts[-1]).length) * v_scale
        for j in range(sides):
            j2 = (j + 1) % sides
            faces.append((i * sides + j, i * sides + j2, i2 * sides + j2, i2 * sides + j))
            uvs += [(j / sides, v1), ((j + 1) / sides, v1), ((j + 1) / sides, v2), (j / sides, v2)]
    if cap_end and not closed:
        c = len(verts)
        verts.append(pts[-1] + T[-1] * radii[-1][0] * 0.5)
        last = (n - 1) * sides
        for j in range(sides):
            j2 = (j + 1) % sides
            faces.append((last + j, last + j2, c))
            uvs += [(j / sides, s[-1] * v_scale), ((j + 1) / sides, s[-1] * v_scale), (0.5, s[-1] * v_scale)]
    return mesh_object(name, verts, faces, mat, coll, uvs)


class Surface:
    """Height of an object's evaluated surface under a Godot (x, z), by a ray straight down."""

    def __init__(self, ob):
        dg = bpy.context.evaluated_depsgraph_get()
        self.ob = ob
        self.bvh = BVHTree.FromObject(ob, dg)
        self.inv = ob.matrix_world.inverted()

    def y(self, x, z, default=None):
        o = self.inv @ g2b(x, 1.0, z)
        d = (self.inv.to_3x3() @ Vector((0.0, 0.0, -1.0))).normalized()
        hit = self.bvh.ray_cast(o, d)
        if hit[0] is None:
            return default
        return b2g(self.ob.matrix_world @ hit[0]).y


def ballistic(p0, v0, y_end, steps=400):
    """Points (Godot), times and speeds of a fall from p0 at v0 until y <= y_end."""
    a = 0.5 * G.y
    b, c = v0.y, p0.y - y_end
    t_end = (-b - math.sqrt(b * b - 4 * a * c)) / (2 * a)
    out = []
    for i in range(steps + 1):
        tt = t_end * i / steps
        out.append((p0 + v0 * tt + G * (0.5 * tt * tt), tt, (v0 + G * tt).length))
    return out, t_end


def spheres(name, items, mat, coll, subdiv=1):
    """One mesh of icospheres: items = [(center Blender, radius, squash z)]."""
    bm = bmesh.new()
    for c, r, sq in items:
        geom = bmesh.ops.create_icosphere(bm, subdivisions=subdiv, radius=r,
                                          matrix=Matrix.Translation(c) @ Matrix.Diagonal((1.0, 1.0, sq, 1.0)))
        for v in geom["verts"]:
            q = v.co - c
            v.co += q.normalized() * (r * 0.18 * noise.noise(v.co * 900.0)) if q.length > 0 else Vector()
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
    me.materials.append(mat)
    return link(bpy.data.objects.new(name, me), coll)


# =============================================================================
# Posing the props (hand_feed_view.gd)
# =============================================================================
def mouth_target(side):
    return Vector((0.0, RIM_Y + LIP_UP, 0.0)) + side * (MOUTH_R - LIP_IN)


def pose_jug(jug):
    jx, _, jz = bpr.POS["Prop_Water_Jug"]
    spout = Vector((jx, 0.0, jz)) + Vector(jug["spout_tip_m"])
    d = Vector(jug["spout_dir"]).normalized()
    side = -Vector((d.x, 0.0, d.z)).normalized()
    up = Vector((0.0, 1.0, 0.0))
    target = mouth_target(side)
    R = Matrix.Rotation(math.radians(JUG_TIP), 4, up.cross(d).normalized())
    M = Matrix.Translation(target) @ R @ Matrix.Translation(-spout)
    jug.matrix_world = godot_to_blender_matrix(M) @ jug.matrix_world
    return target, d, side


def pose_bag(bag, tip=BAG_TIP):
    """bpr.pour_check's pose: front toward the jar's axis, tipped about the lip, the lip at the mouth."""
    lip = Vector(bag["pour_lip_m"])
    w = Vector(bag["mouth_w"])
    side = Vector((lip.x, 0.0, lip.z)).normalized()
    target = mouth_target(side)
    yaw = math.atan2(-side.x, -side.z) - math.atan2(w.x, w.z)
    up = Vector((0.0, 1.0, 0.0))
    q_yaw = Matrix.Rotation(yaw, 4, up)
    w2 = (q_yaw.to_3x3() @ w)
    axis = -up.cross(w2).normalized()
    q_tip = Matrix.Rotation(math.radians(tip), 4, axis)
    if (q_tip.to_3x3() @ up).dot(w2) < 0.0:
        q_tip = Matrix.Rotation(-math.radians(tip), 4, axis)
    M = Matrix.Translation(target) @ q_tip @ q_yaw @ Matrix.Translation(-lip)
    bag.matrix_world = godot_to_blender_matrix(M) @ bag.matrix_world
    return target, -side, side


def jar_tip_point(local, deg=JAR_TIP):
    """A point of the jar on the scale (Godot) after the tip about Spot_Tip_Pivot, toward -x."""
    P = Vector(bpr.PIVOT)
    t = math.radians(deg)
    q = local - P
    return P + Vector((q.x * math.cos(t) - q.y * math.sin(t), q.x * math.sin(t) + q.y * math.cos(t), q.z))


# =============================================================================
# The three pours
# =============================================================================
def today_stream(name, top, bottom, srgb3, coll):
    m = mat_today("M_Today_" + name, srgb3)
    return tube("Today_" + name, [g2b(*top), g2b(*bottom)], [(TODAY_R[0],) * 2, (TODAY_R[1],) * 2], m, coll,
                sides=8)


def water_proposed(spout, d, surf, coll, cam_pos):
    objs = []
    up = Vector((0.0, 1.0, 0.0))
    v0 = (d * math.cos(math.radians(30.0)) - up * math.sin(math.radians(30.0))) * 0.30
    # Where it lands: the starter's surface under the fall (two passes)
    y_land = surf.y(0.0, 0.0)
    for _ in range(2):
        path, t_end = ballistic(spout, v0, y_land - 0.002)
        end = path[-1][0]
        y_land = surf.y(end.x, end.z, y_land)
    path, t_end = ballistic(spout, v0, y_land - 0.0025)
    land = path[-1][0]
    land.y = y_land
    r0 = 0.0046
    v0l = v0.length
    pts = [g2b(*p) for p, _, _ in path]
    attrs = [(r0 * math.sqrt(v0l / max(v, v0l)),) for _, _, v in path]
    pts, attrs = resample(pts, attrs, 0.0016)
    L = sum((b - a).length for a, b in zip(pts, pts[1:]))
    radii, phase, s = [], 0.0, 0.0
    for i, (p, (r,)) in enumerate(zip(pts, attrs)):
        if i:
            ds = (p - pts[i - 1]).length
            s += ds
            phase += 2.0 * math.pi * ds / (9.0 * r)            # Rayleigh-Plateau: the fastest wave is ~9 r
        amp = 0.11 * smoothstep(0.0, 1.0, s / L)
        rr = r * (1.0 + amp * math.sin(phase))
        e = math.exp(-s / 0.016)                                # flat off the spout lip, round within ~2 cm
        radii.append((rr * (1.0 + 0.45 * e), rr * (1.0 - 0.30 * e)))
    ref = g2b(*d).cross(Vector((0.0, 0.0, 1.0)))
    objs.append(tube("P8_Water_Stream", pts, radii, mat_water(), coll, sides=14, ref=ref))
    wm = bpy.data.materials["M_P8_Water"]
    r_land = radii[-1][0]
    lb = g2b(*land)

    def ring_path(R, off, n=40, wob=0.0, seed=0.0):
        out = []
        for k in range(n):
            a = 2.0 * math.pi * k / n
            rr = R * (1.0 + wob * noise.noise(Vector((math.cos(a) * 3, math.sin(a) * 3, seed))))
            x, z = land.x + rr * math.cos(a), land.z + rr * math.sin(a)
            out.append(g2b(x, surf.y(x, z, y_land) + off, z))
        return out
    # Crown: a low ragged rim of water where the stream plunges, then ripples, then droplets.
    crown = ring_path(r_land * 2.1 + 0.0006, 0.0007, 28, wob=0.12, seed=1.0)
    objs.append(tube("P8_Water_Crown", crown, [(0.00045, 0.0011)] * len(crown), wm, coll, sides=8, closed=True,
                     ref=Vector((0.0, 0.0, 1.0))))
    for i, R in enumerate((0.0062, 0.0102, 0.0150)):
        rp = ring_path(R, 0.00012, 56, wob=0.04, seed=2.0 + i)
        th = 0.00042 - 0.00008 * i
        objs.append(tube("P8_Water_Ripple_%d" % i, rp, [(th * 0.45, th)] * len(rp), wm, coll, sides=6, closed=True,
                         ref=Vector((0.0, 0.0, 1.0))))
    pud = ring_path(0.0175, 0.00005, 48, wob=0.06, seed=9.0)
    c = lb.copy()
    c.z = g2b(0, surf.y(land.x, land.z, y_land) + 0.0004, 0).z
    verts = [c] + pud
    faces = [(0, 1 + k, 1 + (k + 1) % len(pud)) for k in range(len(pud))]
    objs.append(mesh_object("P8_Water_Puddle", verts, faces, wm, coll))
    rng = np.random.default_rng(11)
    drops = []
    for k in range(8):
        a = 2.0 * math.pi * (k + rng.uniform(-0.3, 0.3)) / 8.0
        R = rng.uniform(0.003, 0.009)
        h = rng.uniform(0.002, 0.008) * (1.2 - R / 0.012)
        x, z = land.x + R * math.cos(a), land.z + R * math.sin(a)
        drops.append((g2b(x, surf.y(x, z, y_land) + h, z), rng.uniform(0.00045, 0.0009), 1.15))
    objs.append(spheres("P8_Water_Drops", drops, wm, coll, subdiv=2))
    print("WATER: spout (%.4f, %.4f, %.4f) exit %.2f m/s, falls %.1f mm in %.3f s, lands at %.2f m/s; "
          "radius %.1f mm at the spout, %.1f mm at the landing (continuity), %d rings x 14 sides"
          % (*spout, v0l, 1000 * (spout.y - y_land), t_end, path[-1][2], 1000 * r0, 1000 * r_land, len(pts)))
    return objs, land, y_land


def flour_proposed(lip, d, surf, coll, cam_pos):
    objs = []
    up = Vector((0.0, 1.0, 0.0))
    v0 = (d * math.cos(math.radians(40.0)) - up * math.sin(math.radians(40.0))) * 0.12
    y_land = surf.y(0.0, 0.0)
    for _ in range(2):
        path, _ = ballistic(lip, v0, y_land)
        end = path[-1][0]
        y_land = surf.y(end.x, end.z, y_land)
    path, t_end = ballistic(lip, v0, y_land + 0.001)
    land = path[-1][0]
    pts = [g2b(*p) for p, _, _ in path]
    pts, _ = resample(pts, [(0.0,)] * len(pts), 0.0025)
    L = sum((b - a).length for a, b in zip(pts, pts[1:]))
    cam_b = Vector(cam_pos)
    cols = 8
    verts, faces, uvs = [], [], []
    s = 0.0
    for i, p in enumerate(pts):
        if i:
            s += (p - pts[i - 1]).length
        T = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
        view = (cam_b - p)
        view = (view - T * view.dot(T)).normalized()
        ax = T.cross(view).normalized()
        f = s / L
        width = 0.015 + 0.010 * f ** 0.8
        sway = 0.0012 * f * math.sin(s / 0.018 * 2.0 * math.pi)
        for k in range(cols + 1):
            x = (k / cols - 0.5)
            bow = 0.22 * width * (1.0 - (2.0 * x) ** 2)
            verts.append(p + ax * (x * width + sway) + view * bow)
            if i and k:
                a0 = (i - 1) * (cols + 1) + k - 1
                faces.append((a0, a0 + 1, a0 + cols + 2, a0 + cols + 1))
                v1, v2 = (s - (p - pts[i - 1]).length) * 100.0, s * 100.0
                uvs += [((k - 1) / cols, v1), (k / cols, v1), (k / cols, v2), ((k - 1) / cols, v2)]
    objs.append(mesh_object("P8_Flour_Curtain", verts, faces, mat_flour_curtain(L * 100.0), coll, uvs))
    solid = mat_flour("M_P8_Flour")
    rng = np.random.default_rng(5)
    clumps = []
    for k in range(6):
        fi = rng.uniform(0.30, 0.92)
        i = int(fi * (len(pts) - 1))
        p = pts[i]
        T = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
        view = (cam_b - p)
        view = (view - T * view.dot(T)).normalized()
        ax = T.cross(view).normalized()
        w = 0.015 + 0.010 * fi ** 0.8
        clumps.append((p + ax * (rng.uniform(-0.35, 0.35) * w) + view * 0.002, rng.uniform(0.0007, 0.0014), 0.75))
    objs.append(spheres("P8_Flour_Clumps", clumps, solid, coll, subdiv=2))
    # The soft mound where it lands
    nr, na = 9, 28
    R = 0.0115
    verts = [g2b(land.x, surf.y(land.x, land.z, y_land) + 0.0048, land.z)]
    for i in range(1, nr + 1):
        r = R * i / nr
        for j in range(na):
            a = 2.0 * math.pi * j / na
            x, z = land.x + r * math.cos(a), land.z + r * math.sin(a)
            h = 0.0048 * (1.0 - (r / R) ** 2) ** 1.4 - (0.0006 if i == nr else 0.0)
            h += 0.0004 * noise.noise(Vector((x, z, 0.3)) * 700.0)
            verts.append(g2b(x, surf.y(x, z, y_land) + h, z))
    faces = [(0, 1 + (j + 1) % na, 1 + j) for j in range(na)]
    for i in range(nr - 1):
        for j in range(na):
            a, b = 1 + i * na + j, 1 + i * na + (j + 1) % na
            faces.append((a, b, b + na, a + na))
    objs.append(mesh_object("P8_Flour_Mound", verts, faces, solid, coll))
    # The dust puff: low, wide, sparse
    dust = mat_flour("M_P8_Flour_Dust", alpha=0.32, bumpy=False)
    puff = []
    for k in range(48):
        u = rng.uniform(0.0, 1.0)
        h = 0.002 + 0.018 * u * u
        R = 0.004 + 0.012 * math.sqrt(rng.uniform(0.0, 1.0)) * (0.6 + 0.6 * u)
        a = rng.uniform(0.0, 2.0 * math.pi)
        x, z = land.x + R * math.cos(a), land.z + R * math.sin(a)
        rr = math.hypot(x, z)
        if rr > bj.INNER_R - 0.004:
            x, z = x * (bj.INNER_R - 0.004) / rr, z * (bj.INNER_R - 0.004) / rr
        puff.append((g2b(x, surf.y(x, z, y_land) + h, z), rng.uniform(0.0007, 0.0022), 1.0))
    objs.append(spheres("P8_Flour_Dust", puff, dust, coll, subdiv=1))
    print("FLOUR: lip (%.4f, %.4f, %.4f), exit %.2f m/s, falls %.1f mm in %.3f s; ribbon 15 to 25 mm, %d rings x %d "
          "columns, camera-facing" % (*lip, v0.length, 1000 * (lip.y - y_land), t_end, len(pts), cols + 1))
    return objs, land


def inner_lathe(name, mat, coll):
    """The jar's inside, a hair smaller (jar-local Godot (r, y) from the jar's base, on the scale)."""
    prof = [(0.0, 0.0085), (0.0374, 0.0085), (0.0381, 0.0115), (0.0381, 0.1368), (0.0370, 0.1425),
            (0.0337, 0.1495), (0.0336, 0.1693), (0.0, 0.1693)]
    n = 64
    verts, faces = [], []
    for r, y in prof:
        for j in range(n):
            a = 2.0 * math.pi * j / n
            verts.append(g2b(r * math.cos(a), bpr.SCALE_TOP + y, r * math.sin(a)))
    for k in range(len(prof) - 1):
        for j in range(n):
            j2 = (j + 1) % n
            faces.append((k * n + j, (k + 1) * n + j, (k + 1) * n + j2, k * n + j2))
    me = bpy.data.meshes.new(name)
    me.from_pydata([tuple(v) for v in verts], [], faces)
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-6)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
    me.materials.append(mat)
    return link(bpy.data.objects.new(name, me), coll)


def starter_proposed(jar, fill, coll, rig):
    """The tipped jar's starter (a proxy: the jar's inside below the level of the lip) and the heavy rope."""
    objs = []
    paste = mat_paste("M_P8_Paste", rope=False)
    rope_m = mat_paste("M_P8_Paste_Rope", rope=True)
    lip = jar_tip_point(Vector((-MOUTH_R, RIM_Y, 0.0)))
    y_fs = lip.y + 0.0018
    proxy = inner_lathe("P8_Starter_Proxy", paste, coll)
    bpy.ops.mesh.primitive_cube_add(size=2.0)
    cut = bpy.context.active_object
    cut.name = "P8_Cut"
    cut.scale = (0.3, 0.3, 0.25)
    cut.location = g2b(-0.05, y_fs - 0.25, 0.0)
    cut.hide_render = True
    mod = proxy.modifiers.new("Level", "BOOLEAN")
    mod.operation = "INTERSECT"
    mod.object = cut
    try:
        mod.solver = "EXACT"
    except TypeError:
        pass
    bpy.context.view_layer.update()
    mw = proxy.matrix_world.copy()
    proxy.parent = rig
    proxy.matrix_world = mw
    objs += [proxy, cut]
    rig.rotation_euler = (0.0, -math.radians(JAR_TIP), 0.0)
    bpy.context.view_layer.update()

    r0, rc = 0.0055, 0.0036
    loc = lambda x, y: jar_tip_point(Vector((x, y, 0.0)))  # noqa: E731
    P0 = loc(-0.022, RIM_Y - 0.012)
    P0.y = y_fs - 0.5 * r0
    P1 = loc(-(MOUTH_R + 0.0016), RIM_Y + 0.55 * r0)
    P2 = loc(-(bj.NECK_R + 0.7 * r0), RIM_Y - 0.5 * r0)
    over = [(P0, r0, 0.0), (P0.lerp(P1, 0.5), r0, 0.0), (P1, r0, 0.0), (P2, r0 * 0.97, 0.2)]
    v0 = (P2 - P1).normalized() * 0.06
    # The pile in the bowl and where the coil sits
    pile = Surface(fill)
    bx, _, bz = bpr.POS["Prop_Discard_Bowl"]
    guess, _ = ballistic(P2, v0, 0.03)
    F = guess[-1][0]
    C = Vector((F.x, 0.0, F.z)) + (Vector((bx, 0.0, bz)) - Vector((F.x, 0.0, F.z))).normalized() * 0.0062
    y_pile = pile.y(C.x, C.z, 0.025)
    turns, drop = 1.8, 1.30 * rc
    y_top = y_pile + 0.75 * rc + turns * drop
    fall, t_end = ballistic(P2, v0, y_top, steps=80)
    F = fall[-1][0]
    C = Vector((F.x, 0.0, F.z)) + (Vector((bx, 0.0, bz)) - Vector((F.x, 0.0, F.z))).normalized() * 0.0068
    poly = [(p, r, w) for p, r, w in over]
    for p, tt, v in fall[1:]:
        r = r0 * max(0.66, (0.25 / max(v, 0.25)) ** 0.35)
        poly.append((p, r, 1.0))
    phi0 = math.atan2(F.z - C.z, F.x - C.x)
    steps = 60
    for k in range(1, steps + 1):
        f = k / steps
        phi = phi0 - 2.0 * math.pi * turns * f
        R = 0.0068 + 0.0022 * f
        y = y_top - drop * turns * f
        poly.append((Vector((C.x + R * math.cos(phi), y, C.z + R * math.sin(phi))), rc * (1.0 - 0.15 * f), 0.35))
    end = poly[-1][0]
    poly.append((Vector((end.x, y_pile - rc, end.z)) + (end - Vector((C.x, end.y, C.z))) * 0.3, rc * 0.7, 0.0))
    pts = [g2b(*p) for p, _, _ in poly]
    attrs = [(r, w) for _, r, w in poly]
    pts, attrs = resample(pts, attrs, 0.0012)
    pts = smooth_path(pts, 6, 0.5, fixed=(0,))
    radii, s, L = [], 0.0, 0.0
    for i, (p, (r, w)) in enumerate(zip(pts, attrs)):
        if i:
            s += (p - pts[i - 1]).length
        bulge = 1.0 + w * (0.09 * math.sin(2.0 * math.pi * s / 0.031 + 0.7) + 0.06 * math.sin(2.0 * math.pi * s / 0.013 + 2.1)
                           + 0.05 * noise.noise(Vector((s * 60.0, 0.5, 0.5))))
        e = math.exp(-max(s - 0.020, 0.0) / 0.014) if s > 0.0 else 1.0   # a flat tongue over the lip
        coil = 1.0 - 0.18 * (w < 0.5 and s > 0.05)
        radii.append((r * bulge * (1.0 - 0.28 * e) * coil, r * bulge * (1.0 + 0.40 * e)))
    objs.append(tube("P8_Starter_Rope", pts, radii, rope_m, coll, sides=16, cap_end=True,
                     ref=Vector((0.0, 0.0, 1.0))))
    print("STARTER: lip (%.4f, %.4f, %.4f), rope %.1f mm thick at the lip, %.1f mm at the coil, falls %.1f mm in "
          "%.3f s, %.1f-turn coil on the pile at y %.4f, %d rings x 16 sides"
          % (*lip, 2000 * r0, 2000 * rc, 1000 * (P2.y - y_top), t_end, turns, y_pile, len(pts)))
    return objs, lip, Vector((C.x, y_pile, C.z))


# =============================================================================
# Labels
# =============================================================================
def ellipse(cx, cy, a, b, rot, n=14):
    c, s = math.cos(rot), math.sin(rot)
    return [(cx + a * math.cos(t) * c - b * math.sin(t) * s, cy + a * math.cos(t) * s + b * math.sin(t) * c)
            for t in (2.0 * math.pi * k / n for k in range(n))]


def bar(x0, y0, x1, y1, w):
    dx, dy = x1 - x0, y1 - y0
    L = math.hypot(dx, dy)
    nx, ny = -dy / L * w / 2, dx / L * w / 2
    return [(x0 + nx, y0 + ny), (x0 - nx, y0 - ny), (x1 - nx, y1 - ny), (x1 + nx, y1 + ny)]


def ring2d(cx, cy, a, b, rot, w, n=16):
    outer = ellipse(cx, cy, a, b, rot, n)
    inner = ellipse(cx, cy, a - w, b - w, rot, n)
    return [[outer[k], outer[(k + 1) % n], inner[(k + 1) % n], inner[k]] for k in range(n)]


def icon_polys(kind):
    """Flat icons in mm, about 17 mm tall, bottom at y 0, centered on x 0."""
    P = []
    if kind in ("ear", "ear_bran"):
        P.append(bar(0, 0, 0, 12.5, 0.75))
        for k in range(4):
            y = 4.2 + 2.9 * k
            P.append(ellipse(-1.45, y, 2.15, 1.05, math.radians(90 + 32)))
            P.append(ellipse(1.45, y, 2.15, 1.05, math.radians(90 - 32)))
        P.append(ellipse(0, 4.2 + 2.9 * 4 - 0.4, 2.1, 1.0, math.radians(90)))
        if kind == "ear_bran":
            for x, y in ((-5.0, 3.0), (5.2, 4.2), (-5.6, 8.0), (5.6, 9.4), (-4.6, 12.6), (4.4, 14.4),
                         (-3.0, 16.4), (2.6, 1.2), (-2.8, 0.6)):
                P.append(ellipse(x, y, 0.5, 0.5, 0.0, 8))
    elif kind == "ear_awns":
        P.append(bar(0, 0, 0, 12.0, 0.6))
        for k in range(5):
            y = 3.4 + 2.15 * k
            for sgn in (-1, 1):
                ang = math.radians(90 - sgn * 24)
                cx, cy = sgn * 1.05, y
                P.append(ellipse(cx, cy, 1.65, 0.8, ang))
                tx, ty = cx + 1.65 * math.cos(ang), cy + 1.65 * math.sin(ang)
                P.append(bar(tx, ty, tx + 5.2 * math.cos(ang - sgn * 0.12), ty + 5.2 * math.sin(ang - sgn * 0.12), 0.32))
        P.append(ellipse(0, 3.4 + 2.15 * 5, 1.6, 0.8, math.radians(90)))
        P.append(bar(0, 3.4 + 2.15 * 5 + 1.5, 0, 3.4 + 2.15 * 5 + 7.0, 0.32))
    elif kind == "ear_two_row":
        P.append(bar(0, 0, 0, 14.0, 0.75))
        for k in range(4):
            y = 3.6 + 3.2 * k
            for sgn in (-1, 1):
                rot = math.radians(90 - sgn * 10)
                P += ring2d(sgn * 1.55, y, 2.0, 1.3, rot, 0.42)
                P.append(ellipse(sgn * 1.55, y, 1.05, 0.55, rot, 10))
    elif kind == "drop":
        tip, cy, r = 15.0, 6.2, 4.6
        al = math.asin(r / (tip - cy))
        a0, a1 = math.pi / 2 + (math.pi / 2 - al), math.pi / 2 - (math.pi / 2 - al) + 2 * math.pi
        arc = [(r * math.cos(a), cy + r * math.sin(a)) for a in np.linspace(a0, a1, 22)]
        P.append([(0.0, tip)] + arc)
        P.append(ellipse(-1.7, 6.6, 0.7, 1.8, math.radians(-20), 10))     # a highlight cut (paper colored)
    return P


def text_polys(text, max_w, cap_max):
    """Figtree outlines (2D, meters) with the cap height fitted to max_w and cap_max. Baseline y 0, centered."""
    cu = bpy.data.curves.new("tmp_text", "FONT")
    cu.body = text
    cu.font = bpy.data.fonts.load(FONT, check_existing=True)
    cu.align_x = "CENTER"
    cu.align_y = "BOTTOM_BASELINE"
    cu.size = 1.0
    ob = bpy.data.objects.new("tmp_text", cu)
    bpy.context.scene.collection.objects.link(ob)
    dg = bpy.context.evaluated_depsgraph_get()
    ev = ob.evaluated_get(dg)
    me = ev.to_mesh()
    vs = [(v.co.x, v.co.y) for v in me.vertices]
    polys = [list(p.vertices) for p in me.polygons]
    ev.to_mesh_clear()
    bpy.data.objects.remove(ob)
    bpy.data.curves.remove(cu)
    xs = [v[0] for v in vs]
    width_em = max(xs) - min(xs)
    cap = min(cap_max, max_w / width_em * CAP_EM)
    k = cap / CAP_EM
    return [[(vs[i][0] * k, vs[i][1] * k) for i in p] for p in polys], cap, width_em * k


def rrect_grid(w, h, rc, nx, ny):
    """A rounded rectangle as a grid (so it can bend onto a round prop)."""
    verts, faces = [], []
    for j in range(ny + 1):
        for i in range(nx + 1):
            x, y = -w / 2 + w * i / nx, -h / 2 + h * j / ny
            cx, cy = min(max(x, -w / 2 + rc), w / 2 - rc), min(max(y, -h / 2 + rc), h / 2 - rc)
            dx, dy = x - cx, y - cy
            d = math.hypot(dx, dy)
            if d > rc:
                x, y = cx + dx / d * rc, cy + dy / d * rc
            verts.append((x, y))
    for j in range(ny):
        for i in range(nx):
            a = j * (nx + 1) + i
            faces.append((a, a + 1, a + nx + 2, a + nx + 1))
    return verts, faces


def facet_r(r, a, seg):
    m = (math.floor(a / seg) + 0.5) * seg
    return r * math.cos(seg / 2.0) / math.cos(a - m)


def label_surface(key):
    """S(x, y, off) -> Blender point on the prop's front: x right as seen from the front, y up from the label's
    center, off out of the surface. Also returns the front's Godot yaw and its center height."""
    spec = LABELS[key]
    up = Vector((0.0, 0.0, 1.0))
    if key == "jug":
        jug = bpy.data.objects["Prop_Water_Jug"]
        O = jug.location.copy()
        cam = bpy.context.scene.camera.location
        f = Vector((cam.x - O.x, cam.y - O.y, 0.0)).normalized()
        phase = math.atan2(-O.y, -O.x)                       # build_jug's lathe phase: toward the jar's axis
        prof = bpr.JUG_PROF[1:6]
        seg = 2.0 * math.pi / bpr.JUG_SEG
        a_front = math.atan2(f.y, f.x) + math.radians(spec.get("turn", 0.0))   # turned clear of the bread bag

        def S(x, y, off):
            z = spec["zc"] + y
            r = float(np.interp(z, [p[1] for p in prof], [p[0] for p in prof]))
            a = a_front + x / r
            # build_jug's spout warp: ring 5 (z 0.096) bulges up to 4 mm within 40 degrees of the spout
            d = abs((a - phase + math.pi) % (2.0 * math.pi) - math.pi)
            push = 0.004 * max(0.0, 1.0 - d / math.radians(40.0)) ** 1.5
            rr = facet_r(r, (a - phase) % (2.0 * math.pi), seg) + off + float(np.interp(z, [0.068, 0.096], [0.0, push]))
            return O + Vector((math.cos(a) * rr, math.sin(a) * rr, z))
        face = math.degrees(math.atan2(math.cos(a_front), -math.sin(a_front)))
        return S, face
    bag = bpy.data.objects["Prop_Flour_Bag_" + key]
    O = bag.location.copy()
    u, w, face = bpr.bag_axes(key)
    b = bpr.BAGS[key]
    right = up.cross(w)
    if b["kind"] == "paper":
        D, H = b["D"], b["H"]

        def S(x, y, off):
            z = spec["zc"] + y
            return O + right * x + up * z + w * (D / 2 + 0.0006 * z / H + bpr.BAG_PRINT_OFF + off)
        return S, face
    R, H = b["R"], b["H"]
    prof = [(R - 0.0045, 0.0), (R, 0.032), (R - 0.0045, H)]
    seg = 2.0 * math.pi / bpr.SACK_SEG
    phase = math.atan2(w.y, w.x)

    def S(x, y, off):
        z = spec["zc"] + y
        r = float(np.interp(z, [p[1] for p in prof], [p[0] for p in prof]))
        a = x / R
        rr = facet_r(r, a % (2.0 * math.pi), seg) + bpr.BAG_PRINT_OFF + off
        return O + Vector((math.cos(phase + a) * rr, math.sin(phase + a) * rr, z))
    return S, face


def build_label(key, coll, paper_m, ink_m, cut_m):
    spec = LABELS[key]
    S, face = label_surface(key)
    w, h = spec["w"], spec["h"]
    pad = 0.0028
    objs = []
    has_paper = spec.get("paper", True)
    if has_paper:
        gv, gf = rrect_grid(w, h, 0.0035, 16, 8)
        objs.append(mesh_object("Label_%s_paper" % key, [S(x, y, 0.0006) for x, y in gv], gf, paper_m, coll,
                                smooth=False))
        # a thin printed rule inset from the edge
        bw, bh, t = w - 0.0036, h - 0.0036, 0.00045
        rule = []
        for (x0, y0, x1, y1) in ((-bw / 2, -bh / 2, bw / 2, -bh / 2), (bw / 2, -bh / 2, bw / 2, bh / 2),
                                 (bw / 2, bh / 2, -bw / 2, bh / 2), (-bw / 2, bh / 2, -bw / 2, -bh / 2)):
            for k in range(10):
                xa, ya = x0 + (x1 - x0) * k / 10, y0 + (y1 - y0) * k / 10
                xb, yb = x0 + (x1 - x0) * (k + 1) / 10, y0 + (y1 - y0) * (k + 1) / 10
                rule.append(bar(xa, ya, xb, yb, t))
    else:
        rule = []
    # icon on top, the word below
    ih = min(0.0175, 0.40 * h) if has_paper else 0.42 * h
    top = h / 2 - pad - 0.0006
    icon = icon_polys(spec["icon"])
    ys = [p[1] for poly in icon for p in poly]
    k = ih / (max(ys) - min(ys))
    y_off = top - ih - min(ys) * k
    hl = icon.pop() if spec["icon"] == "drop" else None
    icon2d = [[(x * k, y * k + y_off) for x, y in poly] for poly in icon]
    icon_bottom = top - ih
    cap_max = (icon_bottom - 0.0022 + h / 2 - pad) / 1.31
    words, cap, tw = text_polys(NAMES[key], w - 2 * pad - 0.0012, min(cap_max, CAP_MAX))
    y_base = -h / 2 + pad + 0.31 * cap if NAMES[key] != "Rye" else -h / 2 + pad + 0.36 * cap
    words = [[(x, y + y_base) for x, y in poly] for poly in words]
    ink = icon2d + words + rule
    verts, faces = [], []
    for poly in ink:
        base = len(verts)
        verts += [S(x, y, 0.0011) for x, y in poly]
        faces.append(tuple(range(base, base + len(poly))))
    me_ob = mesh_object("Label_%s_ink" % key, verts, faces, ink_m, coll, smooth=False)
    bm = bmesh.new()
    bm.from_mesh(me_ob.data)
    bmesh.ops.triangulate(bm, faces=bm.faces[:])
    bm.to_mesh(me_ob.data)
    bm.free()
    objs.append(me_ob)
    if hl is not None:
        hv = [(x * k, y * k + y_off) for x, y in hl]
        objs.append(mesh_object("Label_%s_cut" % key, [S(x, y, 0.0014) for x, y in hv], [tuple(range(len(hv)))],
                                cut_m, coll, smooth=False))
    center = S(0.0, 0.0, 0.0)
    cap_pts = (S(0.0, y_base, 0.0011), S(0.0, y_base + cap, 0.0011))
    return objs, dict(cap_mm=1000 * cap, word_w_mm=1000 * tw, icon_mm=1000 * ih, face=face, center=center,
                      cap_pts=cap_pts, S=S)


# =============================================================================
# Render helpers
# =============================================================================
def cam_on(cam, yaw, pitch, dist, target_g):
    cam.data.shift_y = 0.0
    cam.data.shift_x = 0.0
    bkw.place_camera(cam, yaw, pitch, dist, tuple(target_g))


def to_px(sc, cam, p_blender, w, h):
    v = world_to_camera_view(sc, cam, p_blender)
    return v.x * w, (1.0 - v.y) * h


def load_rgba(path):
    img = bpy.data.images.load(path, check_existing=False)
    w, h = img.size
    px = np.empty(w * h * img.channels, np.float32)
    img.pixels.foreach_get(px)
    a = px.reshape(h, w, img.channels)[::-1].copy()
    bpy.data.images.remove(img)
    return a


def scaled(path, W):
    img = bpy.data.images.load(path, check_existing=False)
    w, h = img.size
    H = int(round(h * W / w))
    img.scale(W, H)
    px = np.empty(W * H * 4, np.float32)
    img.pixels.foreach_get(px)
    a = px.reshape(H, W, 4)[::-1, :, :3].copy()
    bpy.data.images.remove(img)
    return a


def save_jpeg(arr, path, quality=86):
    h, w = arr.shape[:2]
    img = bpy.data.images.new("p8_out", w, h, alpha=False, float_buffer=False)
    px = np.ones((h, w, 4), np.float32)
    px[..., :3] = np.clip(arr[::-1], 0.0, 1.0)
    img.pixels.foreach_set(px.ravel())
    img.filepath_raw = path
    img.file_format = "JPEG"
    try:
        img.save(filepath=path, quality=quality)
    except TypeError:
        img.save()
    bpy.data.images.remove(img)
    print("WROTE %s %dx%d, %d KB, reserved hues %.3f%%" % (os.path.relpath(path, bj.REPO), w, h,
                                                          os.path.getsize(path) // 1024, 100 * bp.reserved_share(arr)))


def caption(text, w, h, px):
    """A text strip rendered with Workbench: returns its coverage (h, w), or None if Workbench is unavailable."""
    main_sc = bpy.context.window.scene if bpy.context.window else bpy.context.scene
    sc2 = bpy.data.scenes.new("P8_Caption")
    try:
        sc2.render.engine = "BLENDER_WORKBENCH"
        sc2.display.shading.light = "FLAT"
        sc2.display.shading.color_type = "SINGLE"
        sc2.display.shading.single_color = (1.0, 1.0, 1.0)
        sc2.render.film_transparent = True
        sc2.view_settings.view_transform = "Standard"
        sc2.render.resolution_x, sc2.render.resolution_y = w, h
        sc2.render.resolution_percentage = 100
        sc2.render.image_settings.file_format = "PNG"
        sc2.render.image_settings.color_mode = "RGBA"
        cd = bpy.data.cameras.new("cap_cam")
        cd.type = "ORTHO"
        cd.ortho_scale = w / 100.0
        cam = bpy.data.objects.new("cap_cam", cd)
        cam.location = (w / 200.0, h / 200.0, 5.0)
        sc2.collection.objects.link(cam)
        sc2.camera = cam
        cu = bpy.data.curves.new("cap_txt", "FONT")
        cu.body = text
        cu.font = bpy.data.fonts.load(FONT, check_existing=True)
        cu.size = px / 100.0
        cu.align_y = "CENTER"
        tob = bpy.data.objects.new("cap_txt", cu)
        tob.location = (0.14, h / 200.0, 0.0)
        sc2.collection.objects.link(tob)
        path = os.path.join(SCRATCH, "cap.png")
        sc2.render.filepath = path
        bpy.ops.render.render(write_still=True, scene=sc2.name)
        a = load_rgba(path)[..., 3]
        return a
    except Exception as exc:
        print("caption failed:", exc)
        return None
    finally:
        for o in list(sc2.collection.objects):
            bpy.data.objects.remove(o)
        bpy.data.scenes.remove(sc2)
        if bpy.context.window:
            bpy.context.window.scene = main_sc


# =============================================================================
# Main
# =============================================================================
def main():
    t_all = time.time()
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    samples = int(argv[argv.index("--samples") + 1]) if "--samples" in argv else 56
    only = argv[argv.index("--only") + 1].split(",") if "--only" in argv else ["water", "flour", "starter", "labels"]
    os.makedirs(OUT, exist_ok=True)
    # The label proposal's kraft colors, before the bags are built (their colors live in the vertex colors)
    bpr.LOOKS["kraft"] = (KRAFT[0],) + tuple(bpr.LOOKS["kraft"][1:])
    bpr.LOOKS["kraft_dark"] = (KRAFT[1],) + tuple(bpr.LOOKS["kraft_dark"][1:])
    sc, cam, jar, extra = rd.build_scene(samples)
    d = rd.DIRS[DIR_KEY]
    rd.apply_direction(sc, jar, extra, d, rd.mats_for(DIR_KEY, d))
    rd.set_visible(sc, jar, extra, "counter")
    coll = bpy.data.collections["P8"]
    # The feed's jar: the kept starter, low and flat
    bj.apply_state("freshly_fed", jar, extra["sv"], extra["lv"])
    bj.set_starter_shape(jar["Starter_Body"], FEED_LEVEL, 0.0008, 0.0010, 0.0)
    extra["sv"]["level"].outputs[0].default_value = FEED_LEVEL
    extra["lv"]["level_frac"].outputs[0].default_value = FEED_LEVEL / bj.LINER_H
    rd.jar_on_scale(jar, extra, True)
    bpy.context.view_layer.update()
    starter = jar["Starter_Body"]
    surf = Surface(starter)
    rest = {o.name: o.matrix_world.copy() for o in extra["props"]}
    tiles = {}
    times = []

    def shot(name, w, h):
        path = os.path.join(SCRATCH, name + ".jpg")
        a, dt, rs = rd.render(sc, path, w, h, samples)
        times.append((name, dt))
        tiles[name] = path
        return a

    def show(objs, on):
        for o in objs:
            if o.name != "P8_Cut":
                o.hide_render = not on

    if "water" in only:
        jug = bpy.data.objects["Prop_Water_Jug"]
        spout, dvec, side = pose_jug(jug)
        today = today_stream("water", spout, Vector((spout.x, surf.y(spout.x, spout.z), spout.z)), WATER_COLOR, coll)
        mid = (spout + Vector((0.0, surf.y(0.0, 0.0), 0.0))) * 0.5
        yaw, pitch = -12.0, 14.0
        ext = spout.y - surf.y(0.0, 0.0) + 0.06
        dist = ext / 0.60
        cam_on(cam, yaw, pitch, dist, (mid.x * 0.5, mid.y + 0.004, mid.z * 0.5))
        bpy.context.view_layer.update()
        prop_objs, land, y_land = water_proposed(spout, dvec, surf, coll, cam.location)
        show(prop_objs, False)
        shot("water_today", *TILE)
        show([today], False)
        show(prop_objs, True)
        shot("water_proposed", *TILE)
        show(prop_objs, False)
        jug.matrix_world = rest[jug.name]

    if "flour" in only:
        bag = bpy.data.objects["Prop_Flour_Bag_white_bread"]
        lip, dvec, side = pose_bag(bag)
        today = today_stream("flour", lip, Vector((lip.x, surf.y(lip.x, lip.z), lip.z)), rd.srgb(FLOUR_DRY), coll)
        yaw, pitch = 6.0, 12.0
        ext = lip.y - surf.y(0.0, 0.0) + 0.07
        mid = (lip + Vector((0.0, surf.y(0.0, 0.0), 0.0))) * 0.5
        cam_on(cam, yaw, pitch, ext / 0.60, (mid.x * 0.5, mid.y + 0.006, mid.z * 0.5))
        bpy.context.view_layer.update()
        prop_objs, land = flour_proposed(lip, dvec, surf, coll, cam.location)
        show(prop_objs, False)
        shot("flour_today", *TILE)
        show([today], False)
        show(prop_objs, True)
        shot("flour_proposed", *TILE)
        show(prop_objs, False)
        bag.matrix_world = rest[bag.name]

    if "starter" in only:
        mat_prop = bpy.data.materials["M_Prop"]
        prof, table = bpr.solve_fill()
        fill = bpr.build_fill(coll, mat_prop, prof)
        bpr.set_fill(fill, table, 70.0)
        for i in range(len(fill.data.materials)):
            fill.data.materials[i] = mat_paste("M_P8_Pile", rope=False)
        rig = bpy.data.objects.new("P8_JarTip", None)
        rig.location = g2b(*bpr.PIVOT)
        coll.objects.link(rig)
        bpy.context.view_layer.update()
        movers = [jar[n] for n in ("Jar_Glass", "Starter_Body", "Starter_Liner", "Rubber_Band")]
        for o in movers:
            mw = o.matrix_world.copy()
            o.parent = rig
            o.matrix_world = mw
        jar["Starter_Body"].hide_render = True
        jar["Starter_Liner"].hide_render = True
        bpy.context.view_layer.update()
        prop_objs, lip, coil = starter_proposed(jar, fill, coll, rig)
        tint = rd.srgb(STARTER_TINT)
        today = today_stream("starter", lip, Vector(bpr.POUR_SPOT),
                             tuple(FILL_BASE[i] * tint[i] for i in range(3)), coll)
        mid = (lip + coil) * 0.5
        ext = lip.y - coil.y + 0.075
        cam_on(cam, 8.0, 10.0, ext / 0.60, (mid.x + 0.012, mid.y + 0.004, 0.0))
        bpy.context.view_layer.update()
        rope = [o for o in prop_objs if o.name == "P8_Starter_Rope"]
        show(rope, False)
        shot("starter_today", *TILE)
        show([today], False)
        show(rope, True)
        shot("starter_proposed", *TILE)
        # back to the counter's resting jar for the labels
        rig.rotation_euler = (0.0, 0.0, 0.0)
        bpy.context.view_layer.update()
        show(prop_objs, False)
        fill.hide_render = True
        jar["Starter_Body"].hide_render = False
        jar["Starter_Liner"].hide_render = False

    if all(k in tiles for k in ("water_today", "water_proposed", "flour_today", "flour_proposed",
                                "starter_today", "starter_proposed")) and "--no-sheet" not in argv:
        W, gap, bar_h = 660, 10, 40
        rows = []
        for r in ("water", "flour", "starter"):
            row = []
            for c in ("today", "proposed"):
                a = scaled(tiles["%s_%s" % (r, c)], W)
                cap = caption("%s, %s" % (r.capitalize(), "today (the game now)" if c == "today" else
                                         "proposed (look target)"), W, bar_h, 24)
                strip = np.full((bar_h, W, 3), 0.93, np.float32)
                if cap is not None:
                    strip = strip * (1.0 - cap[..., None]) + np.array(rd.srgb("#2B3A52")) * cap[..., None]
                row.append(np.concatenate([strip, a], axis=0))
            rows.append(row)
        th = rows[0][0].shape[0]
        sheet = np.full((3 * th + 4 * gap, 2 * W + 3 * gap, 3), 0.97, np.float32)
        for i, row in enumerate(rows):
            for j, t in enumerate(row):
                y0, x0 = gap + i * (th + gap), gap + j * (W + gap)
                sheet[y0:y0 + t.shape[0], x0:x0 + W] = t
        save_jpeg(sheet, os.path.join(OUT, "pour_sheet.jpg"), 84)

    if "labels" in only:
        rd.SCREEN_PT, rd.COUNTER_REGION_PT = SE_PT, SE_REGION
        sc.render.resolution_x, sc.render.resolution_y = SE_PX
        info, _ = rd.cam_counter(cam, jar)
        bpy.context.view_layer.update()
        paper_m = mat_plain("M_P8_Label_Paper", PAPER, 0.78)
        ink_m = mat_plain("M_P8_Label_Ink", INK, 0.55)
        cut_m = mat_plain("M_P8_Label_Cut", "#F0E8DA", 0.24)
        meta = {}
        for key in LABELS:
            _, meta[key] = build_label(key, coll, paper_m, ink_m, cut_m)
        bpy.context.view_layer.update()
        a = shot("labels_counter", *SE_PX)
        w, h = SE_PX
        print("LABELS on the SE counter view (camera yaw %.1f pitch %.1f dist %.3f, shift_y %.3f):"
              % (info["yaw"], info["pitch"], info["dist"], info["shift_y"]))
        for key, m in meta.items():
            (_, y0), (_, y1) = (to_px(sc, cam, p, w, h) for p in m["cap_pts"])
            cap_pt = abs(y0 - y1) / 2.0
            l0 = to_px(sc, cam, m["S"](-LABELS[key]["w"] / 2, 0.0, 0.0), w, h)
            l1 = to_px(sc, cam, m["S"](LABELS[key]["w"] / 2, 0.0, 0.0), w, h)
            print("  %-12s word %-12r cap %.1f mm -> %.1f pt on the SE; word %.0f mm wide; icon %.1f mm; label %.0f pt wide"
                  % (key, NAMES[key], m["cap_mm"], cap_pt, m["word_w_mm"], m["icon_mm"], abs(l1[0] - l0[0]) / 2.0))
        # bag paper hue (the roll and a front corner below the label), a: display values
        for key in ("white_bread", "whole_wheat", "rye", "spelt"):
            b = bpr.BAGS[key]
            S = meta[key]["S"]
            zc, top = LABELS[key]["zc"], LABELS[key]["zc"] + LABELS[key]["h"] / 2
            z = 0.030 if key == "white_bread" else 0.5 * (top + b["H"])
            x, y = to_px(sc, cam, S(0.0, z - zc, 0.0), w, h)
            c = rd.patch(a, int(round(x)), int(round(y)), 3)
            hue, sat = rd.hue_sat(c)
            print("  %-12s %-10s paper at (%4d, %4d) px renders %s hue %.1f sat %.2f"
                  % (key, bpr.BAGS[key]["look"], x, y, rd.hexof(c), hue, sat))
        # Is each label in sight? Rays from the camera to a 3 x 3 grid on the label.
        dg = bpy.context.evaluated_depsgraph_get()
        for key, m in meta.items():
            seen = 0
            for gx in (-0.35, 0.0, 0.35):
                for gy in (-0.35, 0.0, 0.35):
                    p = m["S"](gx * LABELS[key]["w"], gy * LABELS[key]["h"], 0.0012)
                    o, d = cam.location.copy(), (p - cam.location).normalized()
                    for _ in range(12):      # step through objects hidden from the render (the pours' leftovers)
                        hit, loc, _, _, ob, _ = sc.ray_cast(dg, o, d, distance=(p - o).length + 0.003)
                        if not hit or not ob.hide_render:
                            break
                        o = loc + d * 1e-5
                    seen += bool(hit and (ob.name.startswith("Label_") or (loc - p).length < 0.0025))
            print("  %-12s label in sight at %d of 9 points" % (key, seen))
        shutil.copy(tiles["labels_counter"], os.path.join(OUT, "labels_counter.jpg"))
        print("WROTE art/previews/p8/labels_counter.jpg %d KB" % (os.path.getsize(os.path.join(OUT, "labels_counter.jpg")) // 1024))
        # close ups
        cl = []
        others = [o for o in list(extra["props"]) + list(jar.values())
                  if o.type == "MESH" and not o.name.startswith("Kitchen_")]
        others += [o for o in coll.objects if o.name.startswith("Label_")]
        for key, m in meta.items():
            subject = "Prop_Water_Jug" if key == "jug" else "Prop_Flour_Bag_" + key
            mine = {o.name for o in coll.objects if o.name.startswith("Label_%s_" % key)}
            was = {o.name: o.hide_render for o in others}
            for o in others:
                o.hide_render = o.hide_render or (o.name != subject and o.name not in mine)
            tg = b2g(m["center"])
            cam_on(cam, m["face"], 10.0, 0.16, tg)
            bpy.context.view_layer.update()
            shot("label_" + key, 440, 440)
            cl.append(tiles["label_" + key])
            for o in others:
                o.hide_render = was[o.name]
        gap = 8
        sheet = np.full((2 * 440 + 3 * gap, 3 * 440 + 4 * gap, 3), 0.97, np.float32)
        for i, p in enumerate(cl):
            r, c = divmod(i, 3)
            t = scaled(p, 440)
            sheet[gap + r * (440 + gap):gap + r * (440 + gap) + 440, gap + c * (440 + gap):gap + c * (440 + gap) + 440] = t
        notes = ["Labels, direction B (look-dev)", "Kraft %s, dark kraft %s" % KRAFT, "In the game the word is a",
                 "Label3D from tr(), never baked", "One icon per flour, a drop", "for water"]
        x0, y0 = gap + 2 * (440 + gap) + 24, gap + 440 + gap + 40
        for i, line in enumerate(notes):
            cov = caption(line, 400, 44, 22)
            if cov is not None:
                y = y0 + i * 48
                reg = sheet[y:y + 44, x0:x0 + 400]
                sheet[y:y + 44, x0:x0 + 400] = reg * (1.0 - cov[..., None]) + np.array(rd.srgb(INK)) * cov[..., None]
        save_jpeg(sheet, os.path.join(OUT, "labels_bags.jpg"), 86)

    if "--keep" in argv:   # copy the single tiles somewhere to look at them (a scratch folder, never the repo)
        keep = argv[argv.index("--keep") + 1]
        os.makedirs(keep, exist_ok=True)
        for p in tiles.values():
            shutil.copy(p, keep)
    print("TIMES (Mac estimate): " + ", ".join("%s %.1f s" % kv for kv in times))
    print("TOTAL %.1f s (Mac estimate)" % (time.time() - t_all))
    shutil.rmtree(SCRATCH, ignore_errors=True)
    shutil.rmtree(rd.SCRATCH, ignore_errors=True)


if __name__ == "__main__":
    main()
