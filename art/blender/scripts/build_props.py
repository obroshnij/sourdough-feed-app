"""Sourdough: the 6C hand-feed props (art-direction §24.4), built procedurally.

Run headless from the repo root:
  /Applications/Blender.app/Contents/MacOS/Blender -b -P art/blender/scripts/build_props.py
Options after "--": --no-preview, --preview-samples N (default 64), --check-only

Writes:
  assets/3d/kitchen_props.glb      7 props and 5 Empties. Flat, translation only, meters, one material M_Prop
  art/blender/kitchen_props.blend  the props with the preview set (jar on the scale, counter, wall, lights)
  art/previews/props_v0_*.png      the step framings and a check sheet

The vertex contract for M_Prop (T2 rebuilds the material as a shader, the GLB's is a placeholder):
  COLOR.a    1.0 oak (lid_oak_detail.png, triplanar in object space, as on the lid)
             0.5 the flour surface in the canister, tinted by `flour_tint`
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

REPO = bj.REPO
GLB_OUT = os.path.join(REPO, "assets", "3d", "kitchen_props.glb")
BLEND_OUT = os.path.join(REPO, "art", "blender", "kitchen_props.blend")
PREV = bj.PREVIEW_DIR
FONT = os.path.join(REPO, "assets", "fonts", "figtree", "Figtree-Variable.ttf")

OAK, FLOUR, FILL, PLAIN = 1.0, 0.5, 0.25, 0.0

# name: (albedo sRGB hex or None for coded faces, code, roughness, speckle)
LOOKS = {
    "enamel": ("#EFE7D8", PLAIN, 0.32, 0.0),    # scale body, as the tight lid's enamel
    "oak":    (None, OAK, 0.50, 0.0),           # scale platter, scoop, spoon (the shader's oak path)
    "glass":  ("#3B3732", PLAIN, 0.08, 0.0),    # display glass, dark and warm
    "bezel":  ("#3B3732", PLAIN, 0.45, 0.0),    # the display recess walls
    "tare":   ("#8E9F86", PLAIN, 0.50, 0.0),    # tare button, the set's sage
    "glaze":  ("#E6DCCA", PLAIN, 0.34, 1.0),    # discard bowl, oat glaze with speckle
    "foot":   ("#CDBB98", PLAIN, 0.85, 0.5),    # unglazed stoneware
    "fill":   (None, FILL, 0.28, 0.0),          # the discard, wet and soft
    "can":    ("#ECE3D2", PLAIN, 0.58, 0.3),    # canister, matte cream
    "sage":   ("#8E9F86", PLAIN, 0.50, 0.15),   # canister band
    "flour":  (None, FLOUR, 0.95, 0.0),         # flour surface
    "jug":    ("#F0E8DA", PLAIN, 0.24, 0.3),    # jug, cream glaze
    "jug_in": ("#8E9F86", PLAIN, 0.28, 0.2),    # sage inside the lip
}
LOOK_NAMES = list(LOOKS)
SPECK_HEX = "#7A6A55"
DIGIT_HEX = "#F1E7D6"
FILL_TINT_WHITE = "#F5EBD6"     # the starter's signed-off white_bread tint (SimCatalog.TINTS, art §2.1)
FLOUR_TINTS = {"white_bread": "#F4EFE6", "whole_wheat": "#D9C6A6", "rye": "#C8B9A5", "spelt": "#EDE1C6"}

# --- Placement (Godot meters, counter top y 0; the jar's axis at x = z = 0) ----------------------------
POS = {
    "Prop_Scale": (0.0, 0.0, 0.0),
    "Prop_Discard_Bowl": (-0.150, 0.0, 0.0),
    "Prop_Flour_Canister": (-0.105, 0.0, -0.140),
    "Prop_Water_Jug": (0.120, 0.0, 0.070),
}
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
BOWL_SEG = 24
BOWL_PROF = [(0.0400, 0.0000), (0.0425, 0.0060), (0.0545, 0.0160), (0.0605, 0.0320), (0.0625, 0.0460),
             (0.0604, 0.0497), (0.0578, 0.0455), (0.0510, 0.0290), (0.0340, 0.0145), (0.0, 0.0100)]
BOWL_LOOKS = ["foot"] + ["glaze"] * 8
BOWL_LIP = 5          # index of the lip top in BOWL_PROF
BOWL_IN = 6           # first interior point
FILL_SEG = 24
FILL_MAX_G = 200.0    # s = 1. The bowl takes the discard (at most 195 g) and any hooch
FILL_VISUAL = 0.65    # the mound shows 65% of the true volume (1 g taken as 1 ml), so it never looks brimful
FILL_GRAMS = [1, 5, 10, 20, 35, 50, 75, 100, 125, 150, 175, 200]

# --- Canister and scoop ---------------------------------------------------------------------------
CAN_SEG = 32
CAN_PROF = [(0.0500, 0.0000), (0.0500, 0.0740), (0.0500, 0.0860), (0.0500, 0.1165), (0.0486, 0.1200),
            (0.0460, 0.1186), (0.0460, 0.1050), (0.0250, 0.1066), (0.0, 0.1072)]
CAN_LOOKS = ["can", "sage", "can", "can", "can", "can", "flour", "flour"]
SCOOP_SEG = 14
SCOOP_PROF = [(0.0, -0.0270), (0.0190, -0.0170), (0.0210, 0.0000), (0.0185, 0.0000), (0.0140, -0.0190),
              (0.0, -0.0235)]
SCOOP_HANDLE_YAW = 290.0     # Godot yaw of the handle (from +Z toward +X): -X, turned 20 degrees toward the front
SCOOP_HANDLE_ELEV = 20.0
SCOOP_HANDLE_LEN = 0.048
SCOOP_OFFSET = 0.010         # cup center from the canister axis, toward the handle
SCOOP_SINK = 0.0017          # cup bottom into the flour

# --- Jug ------------------------------------------------------------------------------------------
JUG_SEG = 24
JUG_PROF = [(0.0, 0.0025), (0.0330, 0.0000), (0.0385, 0.0060), (0.0425, 0.0320), (0.0400, 0.0680),
            (0.0345, 0.0960), (0.0362, 0.1075), (0.0346, 0.1100), (0.0326, 0.1072), (0.0318, 0.0880),
            (0.0, 0.0640)]
JUG_LOOKS = ["foot", "jug", "jug", "jug", "jug", "jug", "jug", "jug_in", "jug_in", "jug_in"]
JUG_HANDLE = [(0.0330, 0.0920), (0.0450, 0.0965), (0.0590, 0.0935), (0.0675, 0.0805), (0.0690, 0.0620),
              (0.0640, 0.0450), (0.0530, 0.0350), (0.0395, 0.0300)]

# --- Spoon ----------------------------------------------------------------------------------------
SPOON_SEG = 10
SPOON_A, SPOON_B = 0.025, 0.0175        # bowl half length and half width
SPOON_HANDLE_YAW = 250.0                # Godot yaw of the handle: -X, turned 20 degrees toward the back
SPOON_C = -0.006                        # spoon bowl center from the bowl axis, along the handle direction

AO_RAYS = 64
AO_DIST = 0.03
AO_STRENGTH = 0.6

BUDGET_TRIS = 2300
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


def finish(pm, coll, loc_godot, counter=True, counter_weight=1.0, mat=None):
    """Triangulates, sets the custom normals, bakes AO into the vertex color, writes UV0 and makes the
    object at its Godot position (translation only)."""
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
    bvh = BVHTree.FromBMesh(bm)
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
          ["tare"] * 2, 8, center=(tc.x, tc.y), custom=False)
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


def build_canister(coll, mat):
    pm = PropMesh("Prop_Flour_Canister")
    lathe(pm, CAN_PROF, CAN_LOOKS, CAN_SEG, hard=(0, 6),
          fixed={1: (1, 0), 2: (1, 0), 3: (1, 0), 5: (-1, 0), 8: (0, 1)})
    ob = finish(pm, coll, POS["Prop_Flour_Canister"], counter_weight=0.5, mat=mat)
    ob["rim_y_m"] = CAN_PROF[4][1]
    ob["flour_y_m"] = CAN_PROF[6][1]
    ob["inner_radius_m"] = CAN_PROF[5][0]
    return ob


def scoop_origin():
    h = gdir(SCOOP_HANDLE_YAW)
    cx, _, cz = POS["Prop_Flour_Canister"]
    c = g2b(cx, 0.0, cz) + h * SCOOP_OFFSET
    flour = np.interp(SCOOP_OFFSET, [0.0, CAN_PROF[7][0], CAN_PROF[6][0]],
                      [CAN_PROF[8][1], CAN_PROF[7][1], CAN_PROF[6][1]])
    c.z = flour - SCOOP_SINK - SCOOP_PROF[0][1]
    return c, h


def tube(pm, path, sections, look, cap_end=False, cap_start=False, binormal=None):
    """A prism along `path` (Blender points). sections[k] = (half width, half thickness); width runs
    along `binormal` (or the horizontal perpendicular), thickness in the path's own plane."""
    n = 6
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


def build_scoop(coll, mat):
    pm = PropMesh("Prop_Flour_Scoop")
    lathe(pm, SCOOP_PROF, ["oak"] * 5, SCOOP_SEG, custom=False)
    c, h = scoop_origin()
    e = math.radians(SCOOP_HANDLE_ELEV)
    axis = (h * math.cos(e) + Vector((0.0, 0.0, math.sin(e)))).normalized()
    p0 = h * 0.0200 + Vector((0.0, 0.0, -0.0030))
    path = [p0, p0 + axis * (SCOOP_HANDLE_LEN * 0.5), p0 + axis * SCOOP_HANDLE_LEN]
    tube(pm, path, [(0.0045, 0.0030), (0.0040, 0.0027), (0.0036, 0.0025)], "oak", cap_end=True)
    ob = finish(pm, coll, b2g(c), counter=False, mat=mat)
    ob["handle_dir"] = r4(b2g(axis))
    ob["cup_radius_m"] = SCOOP_PROF[2][0]
    ob["cup_depth_m"] = -SCOOP_PROF[0][1]
    return ob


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
    tube(pm, path, [(0.0070, 0.0036)] * len(path), "jug", binormal=bn)
    ob = finish(pm, coll, POS["Prop_Water_Jug"], mat=mat)
    ob["spout_dir"] = r4(b2g(to_jar))
    ob["spout_tip_m"] = r4(b2g(tip))
    return ob, tip


def spoon_local():
    """Spoon points in its own frame: +X toward the handle end, +Z out of the bowl, origin at the bowl's
    rim center. Returns (rings, handle path, sections) as plain vectors."""
    prof = [(0.0, -0.0085, 0.0), (0.64, -0.0072, 0.0015), (1.0, -0.0012, 0.0015), (1.0, 0.0, 0.0),
            (0.62, -0.0040, 0.0), (0.0, -0.0055, 0.0)]
    rings = []
    for f, z, grow in prof:
        if f == 0.0:
            rings.append([Vector((0.0, 0.0, z))])
            continue
        rings.append([Vector(((SPOON_A + grow) * f * math.cos(2 * math.pi * i / SPOON_SEG),
                              (SPOON_B + grow) * f * math.sin(2 * math.pi * i / SPOON_SEG), z))
                      for i in range(SPOON_SEG)])
    path = [Vector((0.0235, 0.0, -0.0035)), Vector((0.075, 0.0, -0.0030)), Vector((0.175, 0.0, -0.0020))]
    secs = [(0.0035, 0.0025), (0.0042, 0.0031), (0.0050, 0.0037)]
    return rings, path, secs


def spoon_pose(alpha_deg, c):
    """Rotation and origin (Blender, relative to the bowl's base center) of the spoon tipped by alpha,
    dropped into the bowl until it touches."""
    h = gdir(SPOON_HANDLE_YAW)
    rot = Matrix.Rotation(math.atan2(h.y, h.x), 3, "Z") @ Matrix.Rotation(-math.radians(alpha_deg), 3, "Y")
    rings, path, secs = spoon_local()
    pts = [p for r in rings for p in r]
    for (hw, ht), p in zip(secs, path):
        for i in range(6):
            a = 2.0 * math.pi * i / 6
            pts.append(p + Vector((0.0, hw * math.cos(a), ht * math.sin(a))))
    for k in range(len(path) - 1):         # extra samples under the handle, where it meets the lip
        for t in np.linspace(0.0, 1.0, 24):
            p = path[k].lerp(path[k + 1], t)
            ht = secs[k][1] + (secs[k + 1][1] - secs[k][1]) * t
            pts.append(p - Vector((0.0, 0.0, ht)))
    base = h * c
    need_in, need_lip = -1.0, -1.0
    lip_r0, lip_r1 = BOWL_PROF[BOWL_IN][0], BOWL_PROF[BOWL_LIP - 1][0]
    lip_pts = BOWL_PROF[BOWL_LIP - 1:BOWL_IN + 1][::-1]
    for p in pts:
        q = rot @ p + base
        r = math.hypot(q.x, q.y)
        if r <= lip_r0:
            need_in = max(need_in, bowl_interior(r) - q.z)
        elif r <= lip_r1:
            need_lip = max(need_lip, float(np.interp(r, [x[0] for x in lip_pts], [x[1] for x in lip_pts])) - q.z)
    return rot, base, need_in, need_lip


def solve_spoon():
    """The tip angle at which the spoon rests on both the bowl's floor and its lip."""
    lo, hi = 5.0, 50.0
    for _ in range(40):
        mid = 0.5 * (lo + hi)
        _, _, a, b = spoon_pose(mid, SPOON_C)
        if b > a:       # the handle sits lower on the lip than the bowl on the floor: tip it more
            lo = mid
        else:
            hi = mid
    alpha = 0.5 * (lo + hi)
    rot, base, a, b = spoon_pose(alpha, SPOON_C)
    base.z += max(a, b)
    return alpha, rot, base


def build_spoon(coll, mat):
    pm = PropMesh("Prop_Spoon")
    alpha, rot, base = solve_spoon()
    rings, path, secs = spoon_local()
    vr = []
    for r in rings:
        verts = [pm.v(rot @ p) for p in r]
        vr.append(verts * SPOON_SEG if len(verts) == 1 else verts)
    for k in range(len(vr) - 1):
        for i in range(SPOON_SEG):
            j = (i + 1) % SPOON_SEG
            pm.face([vr[k][i], vr[k][j], vr[k + 1][j], vr[k + 1][i]], "oak")
    pm.mark_ring_sharp(vr[3])
    tube(pm, [rot @ p for p in path], secs, "oak", cap_end=True, cap_start=True,
         binormal=(rot @ Vector((0.0, 1.0, 0.0))).normalized())
    bx, _, bz = POS["Prop_Discard_Bowl"]
    origin = g2b(bx, 0.0, bz) + base
    ob = finish(pm, coll, b2g(origin), counter=False, mat=mat)
    ob["handle_dir"] = r4(b2g(rot @ Vector((1.0, 0.0, 0.0))))
    ob["length_m"] = round(path[-1].x + SPOON_A + 0.0015, 4)
    ob["rest_tilt_deg"] = round(alpha, 1)
    return ob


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


def footprint_gaps():
    lid = (bj.LID_SPOT[0], -bj.LID_SPOT[1])
    disks = {"scale": ((0.0, 0.0), SCALE_R), "bowl": ((-0.150, 0.0), BOWL_PROF[4][0]),
             "canister": ((-0.105, -0.140), CAN_PROF[0][0]), "jug": ((0.120, 0.070), 0.0425),
             "lid spot": (lid, bj.LID_R)}
    out = {}
    names = list(disks)
    for i, a in enumerate(names):
        for b in names[i + 1:]:
            (pa, ra), (pb, rb) = disks[a], disks[b]
            out["%s - %s" % (a, b)] = round(1000.0 * (math.dist(pa, pb) - ra - rb), 1)
    return out


# =============================================================================
# PREVIEWS
# =============================================================================
def preview_set(coll):
    objs = bp.jar_objects(coll, "hungry")
    for n, o in objs.items():
        if n != "Jar_Lid_Loose":
            o.location.z += SCALE_TOP
    objs["Jar_Lid_Loose"].location = (bj.LID_SPOT[0], bj.LID_SPOT[1], bj.LID_SKIRT - bj.LID_SEAT_GAP)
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
        ("canister", 0.0, 60.0, -28.0, 25.0, 0.60, (-0.055, 0.125, -0.060), False),
        ("jug", 0.0, 60.0, 14.0, 25.0, 0.58, (0.060, 0.115, 0.035), False),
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
    for fl, hexc in FLOUR_TINTS.items():
        flour_tint.default_value = bj.hexcol(hexc)
        bkw.place_camera(cam, -12.0, 38.0, 0.30, (-0.105, 0.108, -0.140))
        row2.append(render(sc, os.path.join(bpy.app.tempdir, "flour_%s.png" % fl), 372, 300, s_samples))
    flour_tint.default_value = bj.hexcol(FLOUR_TINTS["white_bread"])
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
    can = build_canister(coll, mat)
    scoop = build_scoop(coll, mat)
    jug, tip = build_jug(coll, mat)
    spoon = build_spoon(coll, mat)
    props = [scale, bowl, fill, can, scoop, jug, spoon]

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
    print("FOOTPRINT gaps (mm):", footprint_gaps())
    print("SPOON rests tipped %.1f degrees" % spoon["rest_tilt_deg"])

    os.makedirs(os.path.dirname(GLB_OUT), exist_ok=True)
    if "--check-only" not in argv:
        export(props + empties)

    # --- The preview set (never exported) ---------------------------------------------------------------
    rcoll = bpy.data.collections.new("Render_Only")
    sc.collection.children.link(rcoll)
    objs, rig = preview_set(rcoll)
    add_digits(rcoll, disp)
    for o in props:
        o.visible_shadow = False        # Godot draws no shadow maps; the counter shader fakes the jar's only
    bj.setup_render(samples, 100)
    sc.camera.data.dof.use_dof = False
    lowest, clear, low_lip = tip_check(objs["Jar_Glass"], bowl, scale)
    print("TIP 0 to %.0f deg about (%.4f, %.4f, %.4f): lowest glass point y %.5f (scale top %.3f), "
          "glass to bowl %.1f mm at %.0f deg, low lip at (%.4f, %.4f, %.4f)"
          % (TIP_MAX_DEG, PIVOT[0], PIVOT[1], PIVOT[2], lowest, SCALE_TOP, 1000.0 * clear, TIP_MAX_DEG, *low_lip))
    tip_ok = lowest >= SCALE_TOP - 1e-5 and clear > 0.002
    set_fill(fill, table, 60.0)
    bpy.context.preferences.filepaths.save_version = 0
    if "--check-only" not in argv:
        bpy.ops.wm.save_as_mainfile(filepath=BLEND_OUT, compress=True)
        print("SAVED", os.path.relpath(BLEND_OUT, REPO))
    if "--no-preview" not in argv and "--check-only" not in argv:
        previews(samples, objs, rig, mat_t, fill, table)
    ok = total <= BUDGET_TRIS and worst <= 0.0 and tip_ok
    print("%s: props %d tris, fill edge hidden %s, tip clear %s" % ("PASS" if ok else "FAIL", total,
                                                                    worst <= 0.0, tip_ok))
    print("DONE in %.1fs" % (time.time() - t0))
    if not ok:
        sys.exit(1)


if __name__ == "__main__":
    main()
