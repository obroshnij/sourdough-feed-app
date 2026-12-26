"""Check a GLB against its mesh contract in docs/art-direction.md: the jar (§12), or, when the file
holds a Kitchen_Wall node, the kitchen wall (§18), or, with a Place_Proofing_Box node, the places (§19),
or, with a Prop_Scale node, the hand-feed props (§24.4, 6D in §24.6), or, with a Card_Slab node, the
share card's slab (§25.9.1).

Plain Python 3, no dependencies:
    python3 art/blender/scripts/verify_glb.py [path/to/file.glb]
Exits 1 if any contract check fails.
"""

import json
import math
import os
import struct
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
DEFAULT = os.path.join(HERE, "..", "..", "..", "assets", "3d", "jar_v0.glb")

MESH_NODES = {
    # name: (expected surfaces, needs TEXCOORD_1)
    "Jar_Glass": (2, False),
    "Starter_Body": (1, True),
    "Starter_Liner": (1, False),
    "Jar_Lid_Loose": (1, False),
    "Jar_Lid_Tight": (1, False),
    "Cloth_Cover": (2, False),
    "Rubber_Band": (1, False),
    "Counter": (1, False),
    # Phase 8 brim range (art-direction 25.8.1): shipped hidden until T2 switches to them.
    "Starter_Body_Brim": (1, True),
    "Starter_Liner_Brim": (1, False),
    "Overflow_Smear": (1, False),
}
EMPTY_NODES = ("StarterFloor", "StarterRim", "Spot_Lid")
HIDDEN_NODES = ("Starter_Body_Brim", "Starter_Liner_Brim", "Overflow_Smear")
LINERS = ("Starter_Liner", "Starter_Liner_Brim")
# Starter_Body_Brim must carry Starter_Body's contract extras unchanged, so T2's switch keeps check_extras.
BRIM_SAME_EXTRAS = ("inner_radius_m", "starter_radius_m", "starter_authored_height_m", "starter_foot_top_m", "floor_y_m")
BRIM_EXTRAS = ("brim_h_m", "shoulder_h_m", "neck_inner_r_m", "clamp_gap_m", "inner_profile", "t2_switch")
OUTER_SHOULDER_Y = 0.138      # the outer straight body ends; the parked band must stay under it
# Phase 6B (art-direction §24.1): the screw lid rests at Spot_Lid, right side up on its skirt. It must sit
# on the counter, clear the jar, and fit inside the proofing box (inner back wall at z -0.14, §19.3).
JAR_R = 0.042
BOX_INNER_BACK_Z = -0.14
BOX_INNER_HALF_X = 0.282
TRI_BUDGET = {"Jar_Glass": 5000, "Starter_Body": 4000, "Starter_Body_Brim": 4000, "Starter_Liner_Brim": 800,
              "Overflow_Smear": 600, "_total": 30000}
# architecture.md section 11: the rendered scene is 16k tris or fewer. Only one cover
# shows at a time, so check the base set plus the heaviest cover. The kitchen wall lives in
# kitchen_wall.glb; its check adds the wall to this set.
VISIBLE_BASE = ("Jar_Glass", "Starter_Body", "Starter_Liner", "Rubber_Band", "Counter")
# After T2's Phase 8 switch: the brim nodes, plus the smear in the home view after an overflow (never during
# the feed, which wipes it, art-direction 25.8.1).
VISIBLE_BASE_BRIM = ("Jar_Glass", "Starter_Body_Brim", "Starter_Liner_Brim", "Rubber_Band", "Counter")
HOME_EXTRA = ("Overflow_Smear",)
COVERS = ("Jar_Lid_Loose", "Jar_Lid_Tight", "Cloth_Cover")
VISIBLE_BUDGET = 16000


def jar_base_tris(node_tris, home=True):
    """The heavier of today's jar set and the Phase 8 brim set (with the smear in a home view)."""
    today = sum(node_tris(nm) for nm in VISIBLE_BASE)
    brim = sum(node_tris(nm) for nm in VISIBLE_BASE_BRIM) + (sum(node_tris(nm) for nm in HOME_EXTRA) if home else 0)
    return max(today, brim)


def load(path):
    """Return (json, binary chunk)."""
    with open(path, "rb") as f:
        data = f.read()
    magic, version, _length = struct.unpack_from("<4sII", data, 0)
    assert magic == b"glTF" and version == 2, "not a glTF 2 binary"
    clen, ctype = struct.unpack_from("<I4s", data, 12)
    assert ctype == b"JSON"
    g = json.loads(data[20:20 + clen])
    boff = 20 + clen
    blen, _ = struct.unpack_from("<I4s", data, boff)
    return g, data[boff + 8:boff + 8 + blen]


def read_floats(g, binary, index):
    a = g["accessors"][index]
    bv = g["bufferViews"][a["bufferView"]]
    n = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[a["type"]]
    assert a["componentType"] == 5126, "expected float accessor"
    off = bv.get("byteOffset", 0) + a.get("byteOffset", 0)
    stride = bv.get("byteStride", 4 * n)
    return [struct.unpack_from("<%df" % n, binary, off + i * stride) for i in range(a["count"])]


# Kitchen wall (§18, D-078): one node, one surface, UV0 = the kitchen_wall.png atlas (1024 x 640).
# Atlas rows (glTF v = row / 640, row 0 at the top): the arc 0..452, the cabinet front 456..552
# (y -0.45 at row 516, two row densities), the left side return 556..592, the right one 596..632.
# The side returns lie on their side: rows run across the return from its seam with the arc, u runs
# down it from the wall top to the foot.
WALL_TRI_BUDGET = 500
WALL_ATLAS_H = 640
WALL_ATLAS = {"arc": (0, 452), "cabinet": (456, 552), "side_l": (556, 592), "side_r": (596, 632)}
CAB_SPLIT = (516, -0.45)        # cabinet row where its row density changes, and that row's y
WALL_EXTRAS = ("wall_center_z_m", "wall_radius_m", "wall_end_deg", "arc_end_deg", "wall_top_m", "wall_foot_m",
               "arc_foot_m", "cabinet_z_m", "texture", "atlas_px")


def verify_wall(path, g, binary):
    errors = []
    by_name = {n.get("name"): n for n in g["nodes"]}
    extra = sorted(set(by_name) - {"Kitchen_Wall"})
    if extra:
        errors.append("unexpected nodes: " + ", ".join(extra))
    n = by_name["Kitchen_Wall"]
    if any(k in n for k in ("rotation", "scale", "matrix")):
        errors.append("Kitchen_Wall has rotation/scale/matrix (must be identity)")
    if any(abs(c) > 1e-9 for c in n.get("translation", [0.0, 0.0, 0.0])):
        errors.append("Kitchen_Wall origin must be (0, 0, 0), the jar axis on the counter top")
    ex = n.get("extras", {})
    for k in WALL_EXTRAS:
        if k not in ex:
            errors.append("Kitchen_Wall extras has no " + k)
    if list(ex.get("atlas_px", [])) != [1024, WALL_ATLAS_H]:
        errors.append("atlas_px is %s, expected [1024, %d]" % (ex.get("atlas_px"), WALL_ATLAS_H))
    prims = g["meshes"][n["mesh"]]["primitives"]
    if len(prims) != 1:
        errors.append("Kitchen_Wall has %d surfaces, expected 1 (one draw call)" % len(prims))
    p = prims[0]
    a = p["attributes"]
    mat = g["materials"][p["material"]]["name"] if "material" in p else None
    if mat != "M_Kitchen_Wall":
        errors.append("Kitchen_Wall material is %s, expected M_Kitchen_Wall" % mat)
    if g.get("images") or g.get("textures"):
        errors.append("the GLB embeds images; the wall texture ships as a separate PNG")
    for attr in ("NORMAL", "TEXCOORD_0"):
        if attr not in a:
            errors.append("Kitchen_Wall has no " + attr)
    tris = g["accessors"][p["indices"]]["count"] // 3
    if tris > WALL_TRI_BUDGET:
        errors.append("Kitchen_Wall has %d tris, budget %d" % (tris, WALL_TRI_BUDGET))
    pos = read_floats(g, binary, a["POSITION"])
    nrm = read_floats(g, binary, a["NORMAL"])
    uv = read_floats(g, binary, a["TEXCOORD_0"])
    cz, r = float(ex.get("wall_center_z_m", 0.65)), float(ex.get("wall_radius_m", 1.10))
    cab_z = float(ex.get("cabinet_z_m", 0.22))
    end = math.radians(float(ex.get("arc_end_deg", 67.0)))
    wrap = math.radians(float(ex.get("wall_end_deg", 82.0)))
    top, foot = float(ex.get("wall_top_m", 0.80)), float(ex.get("wall_foot_m", -1.10))
    arc_foot = float(ex.get("arc_foot_m", -0.02))
    half_w = (r * r - (cz - cab_z) ** 2) ** 0.5
    if min(c for t in uv for c in t) < -1e-6 or max(c for t in uv for c in t) > 1 + 1e-6:
        errors.append("UV0 outside 0..1")
    parts = {k: [] for k in WALL_ATLAS}
    for q, nn, t in zip(pos, nrm, uv):
        row = t[1] * WALL_ATLAS_H
        k = [k for k, (r0, r1) in WALL_ATLAS.items() if r0 - 1e-3 <= row <= r1 + 1e-3]
        if len(k) != 1:
            errors.append("vertex with atlas row %.2f outside every island" % row)
            break
        parts[k[0]].append((q, nn, t))
    bad_n, worst_uv, off = 0, 0.0, 0
    rng = {}
    for k, vs in parts.items():
        for (x, y, z), (nx, _ny, nz), (u, v) in vs:
            row = v * WALL_ATLAS_H
            if k == "cabinet":                             # faces the camera (+z), on its plane
                bad_n += nz <= 0.999
                off += abs(z - cab_z) > 1e-4 or abs(x) > half_w + 1e-4
                want_u = (x + half_w) / (2 * half_w)
                ctop = max(q[0][1] for q in vs)
                r0, r1 = WALL_ATLAS["cabinet"]
                if y >= CAB_SPLIT[1]:
                    want_row = r0 + (ctop - y) / (ctop - CAB_SPLIT[1]) * (CAB_SPLIT[0] - r0)
                else:
                    want_row = CAB_SPLIT[0] + (CAB_SPLIT[1] - y) / (CAB_SPLIT[1] - foot) * (r1 - CAB_SPLIT[0])
            else:                                          # on the circle, faces its center
                bad_n += (nx * -x + nz * (cz - z)) <= 0.0
                off += abs((x * x + (z - cz) ** 2) ** 0.5 - r) > 1e-3
                psi = math.atan2(x, cz - z)
                if k == "arc":
                    off += abs(psi) > end + 1e-4
                    want_u = (psi + end) / (2 * end)
                    want_row = (top - y) / (top - arc_foot) * (WALL_ATLAS["arc"][1] - WALL_ATLAS["arc"][0])
                else:
                    side = -1 if k == "side_l" else 1
                    off += side * psi < end - 1e-4 or side * psi > wrap + 1e-4
                    want_u = (top - y) / (top - foot)
                    r0, r1 = WALL_ATLAS[k]
                    want_row = r0 + (abs(psi) - end) / (wrap - end) * (r1 - r0)
            worst_uv = max(worst_uv, abs(u - want_u), abs(row - want_row) / WALL_ATLAS_H)
            lo, hi = rng.get(k, ((9.0,) * 3, (-9.0,) * 3))
            rng[k] = (tuple(min(a_, b_) for a_, b_ in zip(lo, (x, y, z))), tuple(max(a_, b_) for a_, b_ in zip(hi, (x, y, z))))
    if bad_n:
        errors.append("%d vertex normals face away from the camera side" % bad_n)
    if off:
        errors.append("%d vertices off their surface (circle, angle range or cabinet plane)" % off)
    if worst_uv > 1e-4:
        errors.append("UV0 does not follow the atlas layout (worst error %.5f)" % worst_uv)
    for k in WALL_ATLAS:
        if not parts[k]:
            errors.append("no %s vertices" % k)
    if errors and not all(parts.values()):
        print("FAIL")
        for e in errors:
            print("  -", e)
        sys.exit(1)
    ys = [y for k in ("side_l", "side_r") for (_, y, _), _, _ in parts[k]]
    if abs(max(ys) - top) > 1e-4 or abs(min(ys) - foot) > 1e-4:
        errors.append("side returns run y %.3f..%.3f, expected %.3f..%.3f" % (min(ys), max(ys), foot, top))
    print("file:", path, os.path.getsize(path), "bytes")
    print("Kitchen_Wall: %d verts, %d tris, material %s" % (len(pos), tris, mat))
    for k, label in (("arc", "arc"), ("side_l", "left side return"), ("side_r", "right side return"),
                     ("cabinet", "cabinet front")):
        lo, hi = rng[k]
        print("  %-18s %3d verts, x %.3f..%.3f, y %.3f..%.3f, z %.3f..%.3f, atlas rows %d..%d"
              % (label, len(parts[k]), lo[0], hi[0], lo[1], hi[1], lo[2], hi[2], *WALL_ATLAS[k]))
    print("UV0: worst per-vertex error %.6f (u, and rows / %d)" % (worst_uv, WALL_ATLAS_H))
    print("extras: " + ", ".join("%s=%s" % (k, ex[k]) for k in WALL_EXTRAS if k in ex))
    jar = os.path.abspath(DEFAULT)
    if os.path.exists(jar):
        jg, _ = load(jar)
        jn = {nd.get("name"): nd for nd in jg["nodes"]}

        def node_tris(name):
            if name not in jn:
                return 0
            return sum(jg["accessors"][pr["indices"]]["count"] // 3 for pr in jg["meshes"][jn[name]["mesh"]]["primitives"])
        base = jar_base_tris(node_tris)
        worst = base + max(node_tris(c) for c in COVERS) + tris
        print("visible scene with this wall, heaviest cover: %d tris (budget %d)"
              % (worst, VISIBLE_BUDGET))
        if worst > VISIBLE_BUDGET:
            errors.append("visible scene with the wall is %d tris, over %d" % (worst, VISIBLE_BUDGET))
    if errors:
        print("FAIL")
        for e in errors:
            print("  -", e)
        sys.exit(1)
    print("PASS: kitchen wall node, identity transform, one surface, inward normals, atlas UVs, extras, budgets")


# Places (§19): places.glb holds the proofing box. The jar root never moves, so the box must stand
# on the counter around the jar without touching it, under the visible budget with the jar and wall.
BOX_TRI_BUDGET = 1500
BOX_EXTRAS = ("texture", "inner_half_width_m", "inner_back_z_m", "front_z_m", "wall_top_m", "floor_top_m",
              "footprint_m", "night_mult")
JAR_CLEAR_R = 0.055        # nothing of the box above its heat plate comes closer to the jar axis
PLATE_TOP_MAX = 0.002      # the jar root stays at y = 0: the plate under it is at most 2 mm


def verify_places(path, g, binary):
    errors = []
    by_name = {n.get("name"): n for n in g["nodes"]}
    extra = sorted(set(by_name) - {"Place_Proofing_Box"})
    if extra:
        errors.append("unexpected nodes: " + ", ".join(extra))
    n = by_name["Place_Proofing_Box"]
    if any(k in n for k in ("rotation", "scale", "matrix")):
        errors.append("Place_Proofing_Box has rotation/scale/matrix (must be identity)")
    if any(abs(c) > 1e-9 for c in n.get("translation", [0.0, 0.0, 0.0])):
        errors.append("Place_Proofing_Box origin must be (0, 0, 0), the jar axis on the counter top")
    ex = n.get("extras", {})
    for k in BOX_EXTRAS:
        if k not in ex:
            errors.append("Place_Proofing_Box extras has no " + k)
    prims = g["meshes"][n["mesh"]]["primitives"]
    if len(prims) != 1:
        errors.append("Place_Proofing_Box has %d surfaces, expected 1 (one draw call)" % len(prims))
    p = prims[0]
    a = p["attributes"]
    mat = g["materials"][p["material"]]["name"] if "material" in p else None
    if mat != "M_Proofing_Box":
        errors.append("material is %s, expected M_Proofing_Box" % mat)
    if g.get("images") or g.get("textures"):
        errors.append("the GLB embeds images; the box texture ships as a separate PNG")
    for attr in ("NORMAL", "TEXCOORD_0"):
        if attr not in a:
            errors.append("Place_Proofing_Box has no " + attr)
    tris = g["accessors"][p["indices"]]["count"] // 3
    if tris > BOX_TRI_BUDGET:
        errors.append("Place_Proofing_Box has %d tris, budget %d" % (tris, BOX_TRI_BUDGET))
    pos = read_floats(g, binary, a["POSITION"])
    uv = read_floats(g, binary, a["TEXCOORD_0"])
    if min(c for t in uv for c in t) < -1e-6 or max(c for t in uv for c in t) > 1 + 1e-6:
        errors.append("UV0 outside 0..1")
    ymin = min(q[1] for q in pos)
    if ymin < -1e-6:
        errors.append("the box reaches below the counter top (y %.4f)" % ymin)
    plate_top = float(ex.get("floor_top_m", 1.0))
    near = [q for q in pos if q[1] > plate_top + 1e-4 and (q[0] ** 2 + q[2] ** 2) ** 0.5 < JAR_CLEAR_R]
    if near:
        errors.append("%d vertices above the floor within %.3f m of the jar axis" % (len(near), JAR_CLEAR_R))
    # The floor the jar stands on is the heat plate: every vertex near the axis at floor height.
    under = [q[1] for q in pos if (q[0] ** 2 + q[2] ** 2) ** 0.5 < 0.30 and q[1] < 0.005 and q[2] < 0.06]
    if under and max(under) > plate_top + 1e-4 and max(under) > PLATE_TOP_MAX:
        errors.append("geometry under the jar reaches %.4f m" % max(under))
    if plate_top > PLATE_TOP_MAX:
        errors.append("the floor under the jar is %.4f m high; the jar root stays at 0" % plate_top)
    lo = [min(q[i] for q in pos) for i in range(3)]
    hi = [max(q[i] for q in pos) for i in range(3)]
    print("file:", path, os.path.getsize(path), "bytes")
    print("Place_Proofing_Box: %d verts, %d tris, material %s, bounds x %.3f..%.3f, y %.4f..%.3f, z %.3f..%.3f, "
          "floor under the jar %.4f m" % (len(pos), tris, mat, lo[0], hi[0], lo[1], hi[1], lo[2], hi[2], plate_top))
    print("extras: " + ", ".join("%s=%s" % (k, ex[k]) for k in BOX_EXTRAS if k in ex))
    jar = os.path.abspath(DEFAULT)
    wall = os.path.join(os.path.dirname(jar), "kitchen_wall.glb")
    if os.path.exists(jar) and os.path.exists(wall):
        jg, _ = load(jar)
        jn = {nd.get("name"): nd for nd in jg["nodes"]}
        wg, _ = load(wall)

        def node_tris(gg, nodes, name):
            if name not in nodes:
                return 0
            return sum(gg["accessors"][pr["indices"]]["count"] // 3 for pr in gg["meshes"][nodes[name]["mesh"]]["primitives"])
        base = jar_base_tris(lambda nm: node_tris(jg, jn, nm))
        wall_tris = node_tris(wg, {nd.get("name"): nd for nd in wg["nodes"]}, "Kitchen_Wall")
        worst = base + max(node_tris(jg, jn, c) for c in COVERS) + wall_tris + tris
        print("visible scene in the proofing box (jar, heaviest cover, wall, box): %d tris (budget %d)"
              % (worst, VISIBLE_BUDGET))
        if worst > VISIBLE_BUDGET:
            errors.append("visible scene with the box is %d tris, over %d" % (worst, VISIBLE_BUDGET))
    if errors:
        print("FAIL")
        for e in errors:
            print("  -", e)
        sys.exit(1)
    print("PASS: places node, identity transform, one surface, UVs, extras, clear of the jar, budgets")


# The share card's slab (§25.9.1): one node, one surface, the top face at y 0 under the jar root.
SLAB_SIZE = (0.20, 0.028, 0.14)     # x, y, z (m)
SLAB_BEVEL = 0.005
SLAB_TRI_BUDGET = 200
SLAB_EXTRAS = ("size_m", "top_y_m", "bevel_m", "card_yaw_deg", "wood_light_dark")


def verify_share_card(path, g, binary):
    errors = []
    by_name = {n.get("name"): n for n in g["nodes"]}
    extra = sorted(set(by_name) - {"Card_Slab"})
    if extra:
        errors.append("unexpected nodes: " + ", ".join(extra))
    n = by_name["Card_Slab"]
    if any(k in n for k in ("rotation", "scale", "matrix")):
        errors.append("Card_Slab has rotation/scale/matrix (must be identity; the card turns it at runtime)")
    if any(abs(c) > 1e-9 for c in n.get("translation", [0.0, 0.0, 0.0])):
        errors.append("Card_Slab origin must be (0, 0, 0), the center of its top face")
    ex = n.get("extras", {})
    for k in SLAB_EXTRAS:
        if k not in ex:
            errors.append("Card_Slab extras has no " + k)
    prims = g["meshes"][n["mesh"]]["primitives"]
    if len(prims) != 1:
        errors.append("Card_Slab has %d surfaces, expected 1 (one draw call)" % len(prims))
    p = prims[0]
    a = p["attributes"]
    mat = g["materials"][p["material"]]["name"] if "material" in p else None
    if mat != "M_Counter_Wood":
        errors.append("material is %s, expected M_Counter_Wood (Godot swaps in the counter shader)" % mat)
    if g.get("images") or g.get("textures"):
        errors.append("the GLB embeds images")
    for attr in ("NORMAL", "TEXCOORD_0"):
        if attr not in a:
            errors.append("Card_Slab has no " + attr)
    tris = g["accessors"][p["indices"]]["count"] // 3
    if tris > SLAB_TRI_BUDGET:
        errors.append("Card_Slab has %d tris, budget %d" % (tris, SLAB_TRI_BUDGET))
    pos = read_floats(g, binary, a["POSITION"])
    nrm = read_floats(g, binary, a["NORMAL"])
    lo = [min(q[i] for q in pos) for i in range(3)]
    hi = [max(q[i] for q in pos) for i in range(3)]
    want_lo = (-SLAB_SIZE[0] / 2, -SLAB_SIZE[1], -SLAB_SIZE[2] / 2)
    want_hi = (SLAB_SIZE[0] / 2, 0.0, SLAB_SIZE[2] / 2)
    for i, ax in enumerate("xyz"):
        if abs(lo[i] - want_lo[i]) > 5e-4 or abs(hi[i] - want_hi[i]) > 5e-4:
            errors.append("%s spans %.4f..%.4f, expected %.4f..%.4f" % (ax, lo[i], hi[i], want_lo[i], want_hi[i]))
    bad_len = sum(1 for q in nrm if abs(math.sqrt(q[0] ** 2 + q[1] ** 2 + q[2] ** 2) - 1.0) > 1e-3)
    if bad_len:
        errors.append("%d normals are not unit length" % bad_len)
    # The flat top: every vertex at y 0 points straight up and sits inside the 5 mm rounded edge.
    top = [(q, m) for q, m in zip(pos, nrm) if abs(q[1]) < 1e-5]
    tilted = sum(1 for _q, m in top if m[1] < 0.999)
    if tilted:
        errors.append("%d top vertices are not facing straight up" % tilted)
    flat = (max(abs(q[0]) for q, _m in top) if top else 0.0, max(abs(q[2]) for q, _m in top) if top else 0.0)
    if abs(flat[0] - (SLAB_SIZE[0] / 2 - SLAB_BEVEL)) > 5e-4 or abs(flat[1] - (SLAB_SIZE[2] / 2 - SLAB_BEVEL)) > 5e-4:
        errors.append("the flat top reaches x %.4f, z %.4f; expected the %.3f m rounded edge inside the size"
                      % (flat[0], flat[1], SLAB_BEVEL))
    # Each side face points straight out: the vertical corners stay square, the rounded edge only on top.
    sides = [m for q, m in zip(pos, nrm) if q[1] < -SLAB_BEVEL - 1e-4]
    soft = sum(1 for m in sides if max(abs(m[0]), abs(m[1]), abs(m[2])) < 0.999)
    if soft:
        errors.append("%d side vertices have blended normals (the side faces must be flat)" % soft)
    if min(flat) < JAR_R:
        errors.append("the flat top (%.3f m) is narrower than the jar's base radius %.3f m" % (min(flat), JAR_R))
    print("file:", path, os.path.getsize(path), "bytes")
    print("Card_Slab: %d verts, %d tris, material %s, bounds x %.4f..%.4f, y %.4f..%.4f, z %.4f..%.4f, flat top "
          "half %.4f x %.4f m" % (len(pos), tris, mat, lo[0], hi[0], lo[1], hi[1], lo[2], hi[2], flat[0], flat[1]))
    print("extras: " + ", ".join("%s=%s" % (k, ex[k]) for k in SLAB_EXTRAS if k in ex))
    jar = os.path.abspath(DEFAULT)
    if os.path.exists(jar):
        jg, _ = load(jar)
        jn = {nd.get("name"): nd for nd in jg["nodes"]}

        def node_tris(name):
            if name not in jn:
                return 0
            return sum(jg["accessors"][pr["indices"]]["count"] // 3 for pr in jg["meshes"][jn[name]["mesh"]]["primitives"])
        # The card hides the jar's counter and shows the slab instead; the heaviest cover, no wall.
        worst = jar_base_tris(node_tris) - node_tris("Counter") + max(node_tris(c) for c in COVERS) + tris
        print("card scene (jar without its counter, heaviest cover, slab): %d tris (budget %d)" % (worst, VISIBLE_BUDGET))
        if worst > VISIBLE_BUDGET:
            errors.append("the card scene is %d tris, over %d" % (worst, VISIBLE_BUDGET))
    else:
        errors.append("jar_v0.glb not found next to the slab; the card budget is not checked")
    if errors:
        print("FAIL")
        for e in errors:
            print("  -", e)
        sys.exit(1)
    print("PASS: share card slab node, identity transform, one surface, size, flat top inside a %.0f mm rounded "
          "edge, square corners, unit normals, extras, budgets" % (SLAB_BEVEL * 1000))


def read_attr(g, binary, index):
    """Floats, scalars or vectors, from float or normalized unsigned accessors."""
    a = g["accessors"][index]
    bv = g["bufferViews"][a["bufferView"]]
    n = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[a["type"]]
    fmt, size, scale = {5126: ("f", 4, None), 5123: ("H", 2, 65535.0), 5121: ("B", 1, 255.0),
                        5125: ("I", 4, None)}[a["componentType"]]
    if scale is not None and not a.get("normalized", False):
        scale = None
    off = bv.get("byteOffset", 0) + a.get("byteOffset", 0)
    stride = bv.get("byteStride", size * n)
    out = []
    for i in range(a["count"]):
        v = struct.unpack_from("<%d%s" % (n, fmt), binary, off + i * stride)
        out.append(tuple(c / scale for c in v) if scale else v)
    return out


# Hand-feed props (§24.4, D-097; 6D in §24.6): one flat GLB, one material M_Prop driven by the vertex contract.
#   COLOR_0.a codes 1 oak, 0.5 flour surface, 0.25 the discard, 0 plain (one code per face).
#   TEXCOORD_0.x roughness, .y glaze speckle.
FLOURS = ("white_bread", "whole_wheat", "rye", "spelt")      # vision.md's canonical flour ids
BAG = "Prop_Flour_Bag_"
PROPS = {
    # name: (Godot position or None if derived, allowed alpha codes, sits on the counter)
    "Prop_Scale": ((0.0, 0.0, 0.0), {0.0, 1.0}, True),
    "Prop_Discard_Bowl": ((-0.150, 0.0, 0.0), {0.0}, True),
    "Prop_Discard_Fill": ((-0.150, 0.0, 0.0), {0.25}, False),
    "Prop_Water_Jug": ((0.140, 0.0, -0.080), {0.0}, True),
    "Prop_Spoon": (None, {1.0}, True),
    BAG + "white_bread": ((0.117, 0.0, 0.090), {0.0}, True),
    BAG + "whole_wheat": ((-0.128, 0.0, -0.120), {0.0}, True),
    BAG + "rye": ((0.212, 0.0, -0.380), {0.0}, True),
    BAG + "spelt": ((-0.080, 0.0, -0.398), {0.0}, True),
}
PROP_EMPTIES = {
    "Spot_Scale_Top": (0.0, 0.020, 0.0),
    "Spot_Tip_Pivot": (-0.035, 0.027, 0.0),
    "Spot_Pour_Bowl": (-0.142, 0.050, 0.0),
    "Spot_Scale_Display": None,
    "Spot_Jug_Spout": None,
    "Spot_Lid_Feed": None,
}
BAG_EXTRAS = ("flour", "mouth_center_m", "mouth_half_m", "mouth_u", "mouth_w", "pour_lip_m", "flour_y_m", "grip_m",
              "height_m", "footprint_m", "front_yaw_deg")
PROP_EXTRAS = {
    "Prop_Scale": ("display_center_m", "label_rotation_deg", "label_cap_height_m", "label_em_m"),
    "Prop_Discard_Fill": ("fill_scale_table", "rule"),
    "Prop_Water_Jug": ("spout_dir", "spout_tip_m"),
    "Prop_Spoon": ("handle_dir", "up_dir", "length_m"),
    "Spot_Tip_Pivot": ("axis", "max_deg"),
    "Spot_Scale_Display": ("label_rotation_deg", "em_m", "max_text_width_m"),
    "Spot_Jug_Spout": ("dir",),
    "Spot_Lid_Feed": ("lid",),
}
for _f in FLOURS:
    PROP_EXTRAS[BAG + _f] = BAG_EXTRAS
PROPS_TRI_CAP = 2600            # D-112; QA's props test caps 2,600 too
# D-131 (art §25.8.2): the feed set's budget is 19k, amending D-031's 16k for the feed only; frame time on the
# iPhone stays the real gate. The check counts the shown labels and the heaviest pour stream, which is built in
# T2's code (the starter rope, 16 sides x 64 rings, about 2,030 tris), so it is a reserve here, not a mesh.
FEED_BUDGET = 19000
STREAM_RESERVE = 2030
PROPS_DRAW_SURFACES = 9         # one per prop; the scale's Label3D is one more draw call
CODES = (0.0, 0.25, 0.5, 1.0)
GAP_MIN = 0.005                 # props on the counter keep 5 mm apart at every height
GAP_NEAR = 0.03                 # pairs farther apart than this (bounding boxes) are reported as "> 30"
# P8 container labels (art §25.3, §25.8.3): one child mesh per container under its prop, exported hidden
# (KHR_node_visibility) until T2 shows them with a Label3D each. Not in QA's 2,600 props cap.
LABELS = {
    "Label_White_Bread": BAG + "white_bread",
    "Label_Whole_Wheat": BAG + "whole_wheat",
    "Label_Rye": BAG + "rye",
    "Label_Spelt": BAG + "spelt",
    "Label_Water": "Prop_Water_Jug",
}
LABEL_EXTRAS = ("text_key", "panel_center_m", "panel_size_m", "front_normal", "label3d_yaw_deg", "word_bottom_m",
                "baseline_cap_k", "inner_width_m", "cap_max_m", "font", "font_weight", "font_size", "cap_em",
                "pixel_size_lookdev", "modulate", "label3d", "pixel_size_rule", "t2_switch")
LABEL_TRI_CAP = 600             # all five together; 5 more draw calls (+ 5 Label3D) while T2 shows them
LABEL_CAP_MAX = 0.011


def _hull(pts):
    pts = sorted(set((round(x, 6), round(z, 6)) for x, z in pts))
    if len(pts) < 3:
        return pts

    def cross(o, a, b):
        return (a[0] - o[0]) * (b[1] - o[1]) - (a[1] - o[1]) * (b[0] - o[0])
    lo, hi = [], []
    for p in pts:
        while len(lo) >= 2 and cross(lo[-2], lo[-1], p) <= 0:
            lo.pop()
        lo.append(p)
    for p in reversed(pts):
        while len(hi) >= 2 and cross(hi[-2], hi[-1], p) <= 0:
            hi.pop()
        hi.append(p)
    return lo[:-1] + hi[:-1]


def slice_hulls(tris, bin_m=0.002):
    """Plan-view convex hull (x, z) of a prop's surface in each height bin. `tris` are world-space triangles
    ((x, y, z), (x, y, z), (x, y, z)), Godot axes. Each triangle is cut at the bin's middle height."""
    pts = {}
    for a, b, c in tris:
        lo, hi = min(a[1], b[1], c[1]), max(a[1], b[1], c[1])
        for k in range(int(math.floor(lo / bin_m)), int(math.floor(hi / bin_m)) + 1):
            h = min(max((k + 0.5) * bin_m, lo), hi)
            out = pts.setdefault(k, [])
            for p, q in ((a, b), (b, c), (c, a)):
                if p[1] == h:
                    out.append((p[0], p[2]))
                if (p[1] - h) * (q[1] - h) < 0.0:
                    t = (h - p[1]) / (q[1] - p[1])
                    out.append((p[0] + (q[0] - p[0]) * t, p[2] + (q[2] - p[2]) * t))
    return {k: _hull(v) for k, v in pts.items() if v}


def _seg_dist(p, a, b):
    dx, dz = b[0] - a[0], b[1] - a[1]
    L = dx * dx + dz * dz
    t = 0.0 if L == 0.0 else max(0.0, min(1.0, ((p[0] - a[0]) * dx + (p[1] - a[1]) * dz) / L))
    return math.hypot(p[0] - a[0] - t * dx, p[1] - a[1] - t * dz)


def _inside(p, poly):
    if len(poly) < 3:
        return False
    s = None
    for i in range(len(poly)):
        a, b = poly[i], poly[(i + 1) % len(poly)]
        c = (b[0] - a[0]) * (p[1] - a[1]) - (b[1] - a[1]) * (p[0] - a[0])
        if c != 0.0:
            if s is None:
                s = c > 0
            elif (c > 0) != s:
                return False
    return True


def _cross_segs(a, b, c, d):
    def o(p, q, r):
        return (q[0] - p[0]) * (r[1] - p[1]) - (q[1] - p[1]) * (r[0] - p[0])
    return o(a, b, c) * o(a, b, d) < 0 and o(c, d, a) * o(c, d, b) < 0


def poly_gap(A, B):
    """Distance between two convex plan polygons, or -1 if they overlap."""
    if any(_inside(p, B) for p in A) or any(_inside(p, A) for p in B):
        return -1.0
    ea = [(A[i], A[(i + 1) % len(A)]) for i in range(len(A))]
    eb = [(B[i], B[(i + 1) % len(B)]) for i in range(len(B))]
    if any(_cross_segs(a0, a1, b0, b1) for a0, a1 in ea for b0, b1 in eb):
        return -1.0
    d = min(_seg_dist(p, b0, b1) for p in A for b0, b1 in eb)
    return min(d, min(_seg_dist(p, a0, a1) for p in B for a0, a1 in ea))


def hull_gap(ha, hb):
    """The smallest plan-view gap between two props, height bin by height bin (neighbor bins too)."""
    best = 1.0
    for k, A in ha.items():
        for kk in (k - 1, k, k + 1):
            B = hb.get(kk)
            if B:
                best = min(best, poly_gap(A, B))
    return best


def bbox_gap(ta, tb):
    xa = [p[0] for t in ta for p in t]
    za = [p[2] for t in ta for p in t]
    xb = [p[0] for t in tb for p in t]
    zb = [p[2] for t in tb for p in t]
    dx = max(min(xb) - max(xa), min(xa) - max(xb), 0.0)
    dz = max(min(zb) - max(za), min(za) - max(zb), 0.0)
    return math.hypot(dx, dz)


def counter_gaps(world_tris):
    """{(a, b): gap in m} for every pair, exact (convex slices) when the pair is near, else a lower bound."""
    hulls = {}
    out = {}
    names = list(world_tris)
    for i, a in enumerate(names):
        for b in names[i + 1:]:
            near = bbox_gap(world_tris[a], world_tris[b])
            if near > GAP_NEAR:
                out[(a, b)] = near
                continue
            for n in (a, b):
                if n not in hulls:
                    hulls[n] = slice_hulls(world_tris[n])
            out[(a, b)] = hull_gap(hulls[a], hulls[b])
    return out


def verify_props(path, g, binary):
    errors = []
    acc = g["accessors"]
    by_name = {n.get("name"): n for n in g["nodes"]}
    extra = sorted(set(by_name) - set(PROPS) - set(PROP_EMPTIES) - set(LABELS))
    if extra:
        errors.append("unexpected nodes: " + ", ".join(extra))
    if [m["name"] for m in g.get("materials", [])] != ["M_Prop"]:
        errors.append("materials are %s, expected only M_Prop" % [m["name"] for m in g.get("materials", [])])
    if g.get("images") or g.get("textures"):
        errors.append("the props GLB carries images or textures (no new textures, §24.4)")
    print("file:", path, os.path.getsize(path), "bytes")
    print("%-20s %-27s %5s %5s %-11s %s" % ("node", "translation (m, +Y up)", "verts", "tris", "codes", "notes"))
    total = 0
    surfaces = 0
    foot = {}
    for name, (want, allowed, on_counter) in PROPS.items():
        n = by_name.get(name)
        if n is None:
            errors.append("missing node " + name)
            continue
        if any(k in n for k in ("rotation", "scale", "matrix")):
            errors.append("%s has rotation/scale/matrix (must be identity)" % name)
        t = n.get("translation", [0.0, 0.0, 0.0])
        if want is not None and max(abs(a - b) for a, b in zip(t, want)) > 1e-5:
            errors.append("%s at %s, expected %s" % (name, t, want))
        prims = g["meshes"][n["mesh"]]["primitives"]
        surfaces += len(prims)
        if len(prims) != 1:
            errors.append("%s has %d surfaces, expected 1" % (name, len(prims)))
        p = prims[0]
        a = p["attributes"]
        for attr in ("POSITION", "NORMAL", "TEXCOORD_0", "COLOR_0"):
            if attr not in a:
                errors.append("%s has no %s" % (name, attr))
        if "material" not in p or g["materials"][p["material"]]["name"] != "M_Prop":
            errors.append(name + " is not on M_Prop")
        if "COLOR_0" in a and acc[a["COLOR_0"]]["type"] != "VEC4":
            errors.append(name + " COLOR_0 is not VEC4 (alpha carries the material code)")
        pos = read_attr(g, binary, a["POSITION"])
        tris = acc[p["indices"]]["count"] // 3
        total += tris
        codes = set()
        if "COLOR_0" in a and "TEXCOORD_0" in a:
            col = read_attr(g, binary, a["COLOR_0"])
            uv = read_attr(g, binary, a["TEXCOORD_0"])
            idx = read_attr(g, binary, p["indices"])
            snap = []
            for c in col:
                k = min(CODES, key=lambda x: abs(x - c[3]))
                if abs(k - c[3]) > 1.0 / 255.0:
                    errors.append("%s has alpha %.4f, not a code" % (name, c[3]))
                    break
                snap.append(k)
            codes = set(snap)
            if not codes <= allowed:
                errors.append("%s uses codes %s, allowed %s" % (name, sorted(codes), sorted(allowed)))
            mixed = sum(1 for i in range(0, len(idx), 3)
                        if len({snap[idx[i][0]], snap[idx[i + 1][0]], snap[idx[i + 2][0]]}) > 1)
            if mixed:
                errors.append("%s has %d triangles that mix codes (would interpolate)" % (name, mixed))
            if min(min(u) for u in uv) < -1e-6 or max(max(u) for u in uv) > 1 + 1e-6:
                errors.append(name + " UV0 outside 0..1")
            if min(c[0] for c in col) < 0.02:
                errors.append(name + " has a near-black vertex color")
        lo = [min(q[i] for q in pos) for i in range(3)]
        hi = [max(q[i] for q in pos) for i in range(3)]
        r = max(math.hypot(q[0], q[2]) for q in pos)
        if on_counter:
            if abs(t[1] + lo[1]) > 1e-5:
                errors.append("%s's foot is at y %.5f, not on the counter" % (name, t[1] + lo[1]))
            idx = read_attr(g, binary, p["indices"])
            foot[name] = [tuple(tuple(pos[idx[i + k][0]][j] + t[j] for j in range(3)) for k in range(3))
                          for i in range(0, len(idx), 3)]
        for k in PROP_EXTRAS.get(name, ()):
            if k not in n.get("extras", {}):
                errors.append("%s extras has no %s" % (name, k))
        print("%-20s %-27s %5d %5d %-11s y %.4f..%.4f, r %.4f" % (
            name, "(%.4f, %.4f, %.4f)" % tuple(t), len(pos), tris, ",".join("%g" % c for c in sorted(codes)),
            t[1] + lo[1], t[1] + hi[1], r))
    for name, want in PROP_EMPTIES.items():
        n = by_name.get(name)
        if n is None:
            errors.append("missing node " + name)
            continue
        if "mesh" in n or any(k in n for k in ("rotation", "scale", "matrix")):
            errors.append("%s must be an Empty with a translation only" % name)
        t = n.get("translation", [0.0, 0.0, 0.0])
        if want is not None and max(abs(a - b) for a, b in zip(t, want)) > 1e-5:
            errors.append("%s at %s, expected %s" % (name, t, want))
        for k in PROP_EXTRAS.get(name, ()):
            if k not in n.get("extras", {}):
                errors.append("%s extras has no %s" % (name, k))
        print("%-20s %-27s" % (name, "(%.4f, %.4f, %.4f)" % tuple(t)))
    # The fill rule: a table of (grams, uniform scale), rising, ending at s = 1.
    fill = by_name.get("Prop_Discard_Fill", {}).get("extras", {}).get("fill_scale_table")
    if fill:
        gs, ss = [f[0] for f in fill], [f[1] for f in fill]
        if gs != sorted(gs) or ss != sorted(ss) or abs(ss[-1] - 1.0) > 1e-6 or not 0.0 < ss[0] < 1.0:
            errors.append("fill_scale_table must rise and end at s = 1")
        print("fill_scale_table: %d rows, %g g -> s %.3f ... %g g -> s %.3f" % (len(fill), gs[0], ss[0], gs[-1], ss[-1]))
    for f in FLOURS:
        ex = by_name.get(BAG + f, {}).get("extras", {})
        if ex and ex.get("flour") != f:
            errors.append("%s%s says flour %s" % (BAG, f, ex.get("flour")))
        for key in ("mouth_u", "mouth_w"):
            v = ex.get(key)
            if v and abs(math.sqrt(sum(c * c for c in v)) - 1.0) > 1e-3:
                errors.append("%s%s %s is not a unit vector" % (BAG, f, key))
        if ex.get("mouth_center_m") and ex.get("flour_y_m") is not None \
                and not 0.0 < ex["flour_y_m"] < ex["mouth_center_m"][1]:
            errors.append("%s%s flour_y_m is not below the mouth" % (BAG, f))
    for name, key in (("Prop_Spoon", "handle_dir"), ("Prop_Spoon", "up_dir"), ("Prop_Water_Jug", "spout_dir"),
                      ("Spot_Tip_Pivot", "axis")):
        v = by_name.get(name, {}).get("extras", {}).get(key)
        if v and abs(math.sqrt(sum(c * c for c in v)) - 1.0) > 1e-3:
            errors.append("%s %s is not a unit vector" % (name, key))
    disp = by_name.get("Spot_Scale_Display", {}).get("translation")
    if disp and not (math.hypot(disp[0], disp[2]) < 0.075 and 0.015 < disp[1] < 0.0185):
        errors.append("Spot_Scale_Display is not in the scale's top face")
    # Clearance between the props on the counter and the lid at Spot_Lid_Feed (its mesh from jar_v0.glb),
    # height by height: a jug's spout may overhang the scale's footprint, never its body. The lid's 6B spot
    # (Spot_Lid) is reported too, for information only: in the feed the lid rests at Spot_Lid_Feed.
    jar = os.path.abspath(DEFAULT)
    jg = jn = None
    info = {}
    if os.path.exists(jar):
        jg, jbin = load(jar)
        jn = {nd.get("name"): nd for nd in jg["nodes"]}
        lid = jn.get("Jar_Lid_Loose")
        if lid is not None:
            q = jg["meshes"][lid["mesh"]]["primitives"][0]
            lpos = read_attr(jg, jbin, q["attributes"]["POSITION"])
            lidx = read_attr(jg, jbin, q["indices"])
            for label, node in (("lid (feed spot)", by_name.get("Spot_Lid_Feed")), ("lid (6B spot)", jn.get("Spot_Lid"))):
                if node is None:
                    continue
                st = node.get("translation", [0.0, 0.0, 0.0])
                tris = [tuple(tuple(lpos[lidx[i + k][0]][j] + st[j] for j in range(3)) for k in range(3))
                        for i in range(0, len(lidx), 3)]
                if label == "lid (feed spot)":
                    foot[label] = tris
                    if abs(min(p[1] for t in tris for p in t)) > 1e-4:
                        errors.append("the lid at Spot_Lid_Feed does not sit on the counter")
                else:
                    info[label] = tris
    gaps = counter_gaps(foot)
    for (a, b), gap in sorted(gaps.items(), key=lambda kv: kv[1]):
        shown = "%6.1f mm" % (gap * 1000.0) if gap <= GAP_NEAR else "  > %d mm" % int(GAP_NEAR * 1000)
        print("gap %-27s %-27s %s" % (a, b, shown))
        if gap < GAP_MIN:
            errors.append("%s and %s are %.1f mm apart (want %d or more)" % (a, b, gap * 1000.0, GAP_MIN * 1000))
    for label, tris in info.items():
        g2 = counter_gaps(dict(foot, **{label: tris}))
        worst = min((v, k) for k, v in g2.items() if label in k)
        other = [n for n in worst[1] if n != label][0]
        if worst[0] < 0.0:
            print("info: %s overlaps %s (the feed uses Spot_Lid_Feed)" % (label, other))
        else:
            print("info: %s is %.1f mm from %s (the feed uses Spot_Lid_Feed)" % (label, worst[0] * 1000.0, other))
    print("props: %d tris (cap %d), %d surfaces (+ the scale's Label3D)" % (total, PROPS_TRI_CAP, surfaces))
    label_total = verify_labels(g, binary, by_name, errors)
    if total > PROPS_TRI_CAP:
        errors.append("props are %d tris, over the %d cap" % (total, PROPS_TRI_CAP))
    if surfaces != PROPS_DRAW_SURFACES:
        errors.append("props have %d surfaces, expected %d" % (surfaces, PROPS_DRAW_SURFACES))
    # The visible feed set: the jar, one cover (on the counter while off), the wall and every prop.
    wall_path = os.path.join(os.path.dirname(jar), "kitchen_wall.glb")
    if jg is not None and os.path.exists(wall_path):
        wg, _ = load(wall_path)
        wall = sum(wg["accessors"][q["indices"]]["count"] // 3 for m in wg["meshes"] for q in m["primitives"])

        def node_tris(name):
            if name not in jn:
                return 0
            return sum(jg["accessors"][q["indices"]]["count"] // 3 for q in jg["meshes"][jn[name]["mesh"]]["primitives"])
        base = jar_base_tris(node_tris, home=False)
        for cover in COVERS:
            vis = base + node_tris(cover) + wall + total
            heaviest = vis + label_total + STREAM_RESERVE
            print("feed set with %-14s %d + %d + %d = %d tris; with the labels (%d) and the heaviest stream (%d) "
                  "%d (budget %d, D-131)" % (cover + ":", base + node_tris(cover), wall, total, vis, label_total,
                                             STREAM_RESERVE, heaviest, FEED_BUDGET))
            if heaviest > FEED_BUDGET:
                errors.append("feed set with %s, the labels and a stream is %d tris, over %d"
                              % (cover, heaviest, FEED_BUDGET))
    else:
        errors.append("jar_v0.glb or kitchen_wall.glb not found next to the props; feed set not checked")
    if errors:
        print("FAIL")
        for e in errors:
            print("  -", e)
        sys.exit(1)
    print("PASS: props nodes, identity rotation/scale, positions, one M_Prop surface each, vertex codes, UVs, extras, "
          "footprints, %d tris, feed set under 19k with the labels and a stream (D-131); %d hidden labels, %d tris"
          % (total, len(LABELS), label_total))
    return total


def verify_labels(g, binary, by_name, errors):
    """The P8 container labels: each a hidden child of its prop with no transform of its own, one M_Prop
    surface, plain code only, and the Label3D placement in its extras. Returns their triangle total."""
    acc = g["accessors"]
    index = {n.get("name"): i for i, n in enumerate(g["nodes"])}
    used = g.get("extensionsUsed", [])
    if "KHR_node_visibility" not in used:
        errors.append("extensionsUsed has no KHR_node_visibility (the labels must ship hidden)")
    if "KHR_node_visibility" in g.get("extensionsRequired", []):
        errors.append("KHR_node_visibility is in extensionsRequired; it belongs in extensionsUsed only")
    total = 0
    for name, parent in LABELS.items():
        n = by_name.get(name)
        if n is None:
            errors.append("missing label node " + name)
            continue
        par = by_name.get(parent)
        if par is None or index[name] not in par.get("children", []):
            errors.append("%s is not a child of %s" % (name, parent))
        if any(k in n for k in ("translation", "rotation", "scale", "matrix")):
            errors.append("%s has its own transform (it must sit at its prop's origin)" % name)
        vis = n.get("extensions", {}).get("KHR_node_visibility", {})
        if vis.get("visible") is not False:
            errors.append("%s is not hidden (KHR_node_visibility visible false)" % name)
        if n.get("children"):
            errors.append("%s has children" % name)
        prims = g["meshes"][n["mesh"]]["primitives"] if "mesh" in n else []
        if len(prims) != 1:
            errors.append("%s has %d surfaces, expected 1" % (name, len(prims)))
            continue
        p = prims[0]
        a = p["attributes"]
        if any(attr not in a for attr in ("POSITION", "NORMAL", "TEXCOORD_0", "COLOR_0")):
            errors.append("%s lacks POSITION, NORMAL, TEXCOORD_0 or COLOR_0" % name)
            continue
        if "material" not in p or g["materials"][p["material"]]["name"] != "M_Prop":
            errors.append(name + " is not on M_Prop")
        col = read_attr(g, binary, a["COLOR_0"])
        uv = read_attr(g, binary, a["TEXCOORD_0"])
        if any(abs(c[3]) > 1.0 / 255.0 for c in col):
            errors.append("%s has a non-plain vertex code (labels are code 0)" % name)
        if min(min(u) for u in uv) < -1e-6 or max(max(u) for u in uv) > 1 + 1e-6:
            errors.append(name + " UV0 outside 0..1")
        if min(c[0] for c in col) < 0.02:
            errors.append(name + " has a near-black vertex color")
        tris = acc[p["indices"]]["count"] // 3
        total += tris
        ex = n.get("extras", {})
        for k in LABEL_EXTRAS:
            if k not in ex:
                errors.append("%s extras has no %s" % (name, k))
        fn = ex.get("front_normal")
        if fn and (abs(math.sqrt(sum(c * c for c in fn)) - 1.0) > 1e-3 or abs(fn[1]) > 1e-6):
            errors.append("%s front_normal is not a level unit vector" % name)
        if ex.get("cap_max_m", 0.0) > LABEL_CAP_MAX + 1e-9:
            errors.append("%s cap_max_m is over %g" % (name, LABEL_CAP_MAX))
        if ex.get("modulate") != "#2B3A52" or ex.get("font_size") != 64:
            errors.append("%s Label3D modulate or font_size differs from art §25.3" % name)
        pos = read_attr(g, binary, a["POSITION"])
        lo = min(q[1] for q in pos)
        hi = max(q[1] for q in pos)
        c = ex.get("panel_center_m", [0.0, 0.0, 0.0])
        print("%-20s under %-27s %4d tris, y %.4f..%.4f, center (%.4f, %.4f, %.4f), yaw %s, key %s, hidden %s"
              % (name, parent, tris, lo, hi, c[0], c[1], c[2], ex.get("label3d_yaw_deg"), ex.get("text_key"),
                 vis.get("visible") is False))
    print("labels: %d tris (cap %d), %d surfaces, hidden until T2 shows them (then +%d draw calls with their Label3D)"
          % (total, LABEL_TRI_CAP, len(LABELS), 2 * len(LABELS)))
    if total > LABEL_TRI_CAP:
        errors.append("labels are %d tris, over the %d cap" % (total, LABEL_TRI_CAP))
    return total


def main():
    path = os.path.abspath(sys.argv[1] if len(sys.argv) > 1 else DEFAULT)
    g, binary = load(path)
    if any(n.get("name") == "Prop_Scale" for n in g["nodes"]):
        verify_props(path, g, binary)
        return
    if any(n.get("name") == "Kitchen_Wall" for n in g["nodes"]):
        verify_wall(path, g, binary)
        return
    if any(n.get("name") == "Place_Proofing_Box" for n in g["nodes"]):
        verify_places(path, g, binary)
        return
    if any(n.get("name") == "Card_Slab" for n in g["nodes"]):
        verify_share_card(path, g, binary)
        return
    acc = g["accessors"]
    errors = []
    total_tris = 0
    tris_by_node = {}
    print("file:", path, os.path.getsize(path), "bytes")
    print("%-22s %-28s %6s %6s %s" % ("node", "translation (m, +Y up)", "verts", "tris", "notes"))
    by_name = {n.get("name"): n for n in g["nodes"]}
    for name in list(MESH_NODES) + list(EMPTY_NODES):
        n = by_name.get(name)
        if n is None:
            errors.append("missing node " + name)
            continue
        if any(k in n for k in ("rotation", "scale", "matrix")):
            errors.append("%s has rotation/scale/matrix (must be identity)" % name)
        t = n.get("translation", [0.0, 0.0, 0.0])
        notes = []
        verts = tris = 0
        if name in MESH_NODES:
            want_surf, want_uv2 = MESH_NODES[name]
            mesh = g["meshes"][n["mesh"]]
            prims = mesh["primitives"]
            if len(prims) != want_surf:
                errors.append("%s has %d surfaces, expected %d" % (name, len(prims), want_surf))
            mats = [g["materials"][p["material"]]["name"] for p in prims if "material" in p]
            notes.append("mats=" + ",".join(mats))
            lo = [1e9] * 3
            hi = [-1e9] * 3
            for p in prims:
                a = p["attributes"]
                verts += acc[a["POSITION"]]["count"]
                tris += acc[p["indices"]]["count"] // 3
                for i in range(3):
                    lo[i] = min(lo[i], acc[a["POSITION"]]["min"][i])
                    hi[i] = max(hi[i], acc[a["POSITION"]]["max"][i])
                if "NORMAL" not in a:
                    errors.append(name + " has no normals")
                if want_uv2:
                    if "TEXCOORD_1" not in a:
                        errors.append(name + " is missing TEXCOORD_1 (UV2)")
                    else:
                        uv2 = read_floats(g, binary, a["TEXCOORD_1"])
                        pos = read_floats(g, binary, a["POSITION"])
                        flat = [c for uv in uv2 for c in uv]
                        if min(flat) < -1e-6 or max(flat) > 1 + 1e-6:
                            errors.append(name + " UV2 outside 0..1")
                        top = max(range(len(pos)), key=lambda i: pos[i][1])
                        low = min(range(len(pos)), key=lambda i: pos[i][1])
                        # Contract, as Godot reads it: UV2.y = 1 on the top cap, 0 at the floor.
                        if uv2[top][1] < 0.999 or uv2[low][1] > 1e-6:
                            errors.append("%s UV2.y orientation wrong (top %.3f, floor %.3f)"
                                          % (name, uv2[top][1], uv2[low][1]))
                        notes.append("uv2.y top=%.2f floor=%.2f" % (uv2[top][1], uv2[low][1]))
                if name in LINERS:
                    uv0 = read_floats(g, binary, a["TEXCOORD_0"])
                    pos = read_floats(g, binary, a["POSITION"])
                    top = max(range(len(pos)), key=lambda i: pos[i][1])
                    if abs(uv0[top][1] - 1.0) > 1e-4:
                        errors.append("%s v at the top is %.3f, expected 1" % (name, uv0[top][1]))
                    lh = (n.get("extras") or {}).get("liner_height_m", 0.0)
                    if abs(pos[top][1] - lh) > 1e-5:
                        errors.append("%s top is at %.5f, liner_height_m says %.5f" % (name, pos[top][1], lh))
                    worst_v = max(abs(uv[1] - p[1] / lh) for uv, p in zip(uv0, pos)) if lh else 1.0
                    if worst_v > 1e-4:
                        errors.append("%s v is not height / liner_height_m (off by %.5f)" % (name, worst_v))
                    notes.append("v top=%.3f" % uv0[top][1])
            notes.append("bounds y %.4f..%.4f, r %.4f" % (lo[1], hi[1], max(abs(lo[0]), hi[0])))
            total_tris += tris
            tris_by_node[name] = tris
            budget = TRI_BUDGET.get(name)
            if budget and tris > budget:
                errors.append("%s has %d tris, budget %d" % (name, tris, budget))
        if n.get("extras"):
            notes.append("extras=" + ",".join(sorted(n["extras"])))
        print("%-22s %-28s %6s %6s %s" % (
            name, "(%.4f, %.4f, %.4f)" % tuple(t), verts or "-", tris or "-", "; ".join(notes)))
    extra = sorted(set(by_name) - set(MESH_NODES) - set(EMPTY_NODES))
    if extra:
        errors.append("unexpected nodes: " + ", ".join(extra))
    # Phase 8 (art-direction 25.8.1): the brim nodes ship hidden, everything the game reads today stays shown.
    hidden = sorted(nm for nm, nd in by_name.items()
                    if ((nd.get("extensions") or {}).get("KHR_node_visibility") or {}).get("visible", True) is False)
    if hidden != sorted(HIDDEN_NODES):
        errors.append("hidden nodes are [%s], expected [%s]" % (", ".join(hidden), ", ".join(sorted(HIDDEN_NODES))))
    if hidden and "KHR_node_visibility" not in g.get("extensionsUsed", []):
        errors.append("KHR_node_visibility is not in extensionsUsed")
    body, brim = by_name.get("Starter_Body"), by_name.get("Starter_Body_Brim")
    if body is not None and brim is not None:
        be, xe = body.get("extras") or {}, brim.get("extras") or {}
        for k in BRIM_SAME_EXTRAS:
            if be.get(k) != xe.get(k):
                errors.append("Starter_Body_Brim extra %s is %s, Starter_Body has %s" % (k, xe.get(k), be.get(k)))
        for k in BRIM_EXTRAS:
            if k not in xe:
                errors.append("Starter_Body_Brim has no %s extra" % k)
        if tris_by_node.get("Starter_Body_Brim") != tris_by_node.get("Starter_Body"):
            errors.append("Starter_Body_Brim has %s tris, Starter_Body %s (the switch is meant to cost nothing)"
                          % (tris_by_node.get("Starter_Body_Brim"), tris_by_node.get("Starter_Body")))
    band = by_name.get("Rubber_Band")
    if band is not None:
        park = (band.get("extras") or {}).get("park_y_m")
        half = max(abs(acc[p["attributes"]["POSITION"]]["min"][1]) for p in g["meshes"][band["mesh"]]["primitives"])
        if park is None:
            errors.append("Rubber_Band has no park_y_m extra")
        elif park + half > OUTER_SHOULDER_Y:
            errors.append("the parked band reaches y %.4f, over the outer shoulder at %.3f" % (park + half, OUTER_SHOULDER_Y))
        else:
            print("Rubber_Band parks at y %.3f: its top at %.4f, under the outer shoulder at %.3f"
                  % (park, park + half, OUTER_SHOULDER_Y))
    spot, lid = by_name.get("Spot_Lid"), by_name.get("Jar_Lid_Loose")
    if spot is not None and lid is not None:
        prims = g["meshes"][lid["mesh"]]["primitives"]
        lo_y = min(acc[p["attributes"]["POSITION"]]["min"][1] for p in prims)
        lid_r = max(max(abs(acc[p["attributes"]["POSITION"]]["min"][i]), abs(acc[p["attributes"]["POSITION"]]["max"][i]))
                    for p in prims for i in (0, 2))
        sx, sy, sz = spot.get("translation", [0.0, 0.0, 0.0])
        clear = math.hypot(sx, sz) - JAR_R - lid_r
        print("Spot_Lid: lid rests with its foot at y %.5f, %.1f mm clear of the jar, back edge z %.4f, side edge x %.4f"
              % (sy + lo_y, clear * 1000.0, sz - lid_r, abs(sx) + lid_r))
        if abs(sy + lo_y) > 1e-5:
            errors.append("Spot_Lid puts the lid's foot at y %.5f, not on the counter" % (sy + lo_y))
        if clear < 0.02:
            errors.append("the lid at Spot_Lid is %.1f mm from the jar (want 20 or more)" % (clear * 1000.0))
        if sz - lid_r < BOX_INNER_BACK_Z or abs(sx) + lid_r > BOX_INNER_HALF_X:
            errors.append("the lid at Spot_Lid leaves the proofing box's inside")
    print("total tris:", total_tris, "(budget %d)" % TRI_BUDGET["_total"])
    sets = (("", VISIBLE_BASE), ("brim, smear, ", VISIBLE_BASE_BRIM + HOME_EXTRA))
    for label, names in sets:
        base = sum(tris_by_node.get(n, 0) for n in names)
        for cover in COVERS:
            vis = base + tris_by_node.get(cover, 0)
            print("visible with %s%-14s %6d tris (budget %d)" % (label, cover + ":", vis, VISIBLE_BUDGET))
            if vis > VISIBLE_BUDGET:
                errors.append("visible set with %s%s is %d tris, over %d" % (label, cover, vis, VISIBLE_BUDGET))
    if total_tris > TRI_BUDGET["_total"]:
        errors.append("total tris over budget")
    if errors:
        print("FAIL")
        for e in errors:
            print("  -", e)
        sys.exit(1)
    print("PASS: contract nodes, identity rotation/scale, surfaces, UV2, lid spot, budgets (all-variants and visible 16k); "
          "brim nodes hidden, extras, liner v, band park")


if __name__ == "__main__":
    main()
