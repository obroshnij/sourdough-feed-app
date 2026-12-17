"""Check a GLB against its mesh contract in docs/art-direction.md: the jar (§12), or, when the file
holds a Kitchen_Wall node, the kitchen wall (§18), or, with a Place_Proofing_Box node, the places (§19),
or, with a Prop_Scale node, the 6C hand-feed props (§24.4).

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
}
EMPTY_NODES = ("StarterFloor", "StarterRim", "Spot_Lid")
# Phase 6B (art-direction §24.1): the screw lid rests at Spot_Lid, right side up on its skirt. It must sit
# on the counter, clear the jar, and fit inside the proofing box (inner back wall at z -0.14, §19.3).
JAR_R = 0.042
BOX_INNER_BACK_Z = -0.14
BOX_INNER_HALF_X = 0.282
TRI_BUDGET = {"Jar_Glass": 5000, "Starter_Body": 4000, "_total": 30000}
# architecture.md section 11: the rendered scene is 16k tris or fewer. Only one cover
# shows at a time, so check the base set plus the heaviest cover. The kitchen wall lives in
# kitchen_wall.glb; its check adds the wall to this set.
VISIBLE_BASE = ("Jar_Glass", "Starter_Body", "Starter_Liner", "Rubber_Band", "Counter")
COVERS = ("Jar_Lid_Loose", "Jar_Lid_Tight", "Cloth_Cover")
VISIBLE_BUDGET = 16000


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
        base = sum(node_tris(nm) for nm in VISIBLE_BASE)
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
        base = sum(node_tris(jg, jn, nm) for nm in VISIBLE_BASE)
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


# 6C hand-feed props (§24.4, D-097): one flat GLB, one material M_Prop driven by the vertex contract.
#   COLOR_0.a codes 1 oak, 0.5 flour surface, 0.25 the discard, 0 plain (one code per face).
#   TEXCOORD_0.x roughness, .y glaze speckle.
PROPS = {
    # name: (Godot position or None if derived, allowed alpha codes, sits on the counter)
    "Prop_Scale": ((0.0, 0.0, 0.0), {0.0, 1.0}, True),
    "Prop_Discard_Bowl": ((-0.150, 0.0, 0.0), {0.0}, True),
    "Prop_Discard_Fill": ((-0.150, 0.0, 0.0), {0.25}, False),
    "Prop_Flour_Canister": ((-0.105, 0.0, -0.140), {0.0, 0.5}, True),
    "Prop_Flour_Scoop": (None, {1.0}, False),
    "Prop_Water_Jug": ((0.120, 0.0, 0.070), {0.0}, True),
    "Prop_Spoon": (None, {1.0}, False),
}
PROP_EMPTIES = {
    "Spot_Scale_Top": (0.0, 0.020, 0.0),
    "Spot_Tip_Pivot": (-0.035, 0.027, 0.0),
    "Spot_Pour_Bowl": (-0.142, 0.050, 0.0),
    "Spot_Scale_Display": None,
    "Spot_Jug_Spout": None,
}
PROP_EXTRAS = {
    "Prop_Scale": ("display_center_m", "label_rotation_deg", "label_cap_height_m", "label_em_m"),
    "Prop_Discard_Fill": ("fill_scale_table", "rule"),
    "Prop_Flour_Canister": ("rim_y_m", "flour_y_m"),
    "Prop_Flour_Scoop": ("handle_dir",),
    "Prop_Water_Jug": ("spout_dir", "spout_tip_m"),
    "Prop_Spoon": ("handle_dir",),
    "Spot_Tip_Pivot": ("axis", "max_deg"),
    "Spot_Scale_Display": ("label_rotation_deg", "em_m", "max_text_width_m"),
    "Spot_Jug_Spout": ("dir",),
}
PROPS_TRI_CAP = 2300            # D-097
PROPS_DRAW_SURFACES = 7         # one per prop; the scale's Label3D is the 8th draw call (open decision)
CODES = (0.0, 0.25, 0.5, 1.0)


def edge_samples(pos, idx):
    """Points along every triangle edge (local space), so a profile is measured between its vertices too."""
    out = set()
    for i in range(0, len(idx), 3):
        tri = (pos[idx[i][0]], pos[idx[i + 1][0]], pos[idx[i + 2][0]])
        for a, b in ((0, 1), (1, 2), (2, 0)):
            for k in range(5):
                f = k / 4.0
                out.add(tuple(round(tri[a][j] + (tri[b][j] - tri[a][j]) * f, 5) for j in range(3)))
    return list(out)


def clearance(a, b, bin_m=0.002):
    """Plan-view gap from a's surface to b's, height by height, with b treated as round about its origin
    (its widest radius at each height). Exact when b is round, conservative when it isn't."""
    (ta, sa), (tb, sb) = a, b
    prof = {}
    for x, y, z in sb:
        k = int((y + tb[1]) // bin_m)
        prof[k] = max(prof.get(k, 0.0), math.hypot(x, z))
    best = 1.0
    for x, y, z in sa:
        k = int((y + ta[1]) // bin_m)
        rb = max(prof.get(k, -1.0), prof.get(k - 1, -1.0), prof.get(k + 1, -1.0))
        if rb < 0.0:
            continue
        best = min(best, math.hypot(x + ta[0] - tb[0], z + ta[2] - tb[2]) - rb)
    return best


def verify_props(path, g, binary):
    errors = []
    acc = g["accessors"]
    by_name = {n.get("name"): n for n in g["nodes"]}
    extra = sorted(set(by_name) - set(PROPS) - set(PROP_EMPTIES))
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
            foot[name] = (t, edge_samples(pos, read_attr(g, binary, p["indices"])))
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
    for name, key in (("Prop_Flour_Scoop", "handle_dir"), ("Prop_Spoon", "handle_dir"), ("Prop_Water_Jug", "spout_dir"),
                      ("Spot_Tip_Pivot", "axis")):
        v = by_name.get(name, {}).get("extras", {}).get(key)
        if v and abs(math.sqrt(sum(c * c for c in v)) - 1.0) > 1e-3:
            errors.append("%s %s is not a unit vector" % (name, key))
    disp = by_name.get("Spot_Scale_Display", {}).get("translation")
    if disp and not (math.hypot(disp[0], disp[2]) < 0.075 and 0.015 < disp[1] < 0.0185):
        errors.append("Spot_Scale_Display is not in the scale's top face")
    # Clearance between the props on the counter, and the lid at its resting spot (from jar_v0.glb),
    # measured at the same heights: a jug's spout may overhang the scale's footprint, never its body.
    jar = os.path.abspath(DEFAULT)
    jg = jn = None
    if os.path.exists(jar):
        jg, jbin = load(jar)
        jn = {nd.get("name"): nd for nd in jg["nodes"]}
        sp, lid = jn.get("Spot_Lid"), jn.get("Jar_Lid_Loose")
        if sp is not None and lid is not None:
            q = jg["meshes"][lid["mesh"]]["primitives"][0]
            st = sp.get("translation", [0.0, 0.0, 0.0])
            lpos = read_attr(jg, jbin, q["attributes"]["POSITION"])
            ly = min(v[1] for v in lpos)
            foot["lid spot"] = ((st[0], st[1] + ly, st[2]),
                                edge_samples([(v[0], v[1] - ly, v[2]) for v in lpos], read_attr(jg, jbin, q["indices"])))
    names = list(foot)
    for i, a in enumerate(names):
        for b in names[i + 1:]:
            gap = max(clearance(foot[a], foot[b]), clearance(foot[b], foot[a]))
            print("gap %-20s %-20s %6.1f mm" % (a, b, gap * 1000.0))
            if gap < 0.005:
                errors.append("%s and %s are %.1f mm apart (want 5 or more)" % (a, b, gap * 1000.0))
    print("props: %d tris (cap %d), %d surfaces (+ the scale's Label3D)" % (total, PROPS_TRI_CAP, surfaces))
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
        base = sum(node_tris(nm) for nm in VISIBLE_BASE)
        for cover in COVERS:
            vis = base + node_tris(cover) + wall + total
            print("feed set with %-14s %d + %d + %d = %d tris (budget %d)"
                  % (cover + ":", base + node_tris(cover), wall, total, vis, VISIBLE_BUDGET))
            if vis > VISIBLE_BUDGET:
                errors.append("feed set with %s is %d tris, over %d" % (cover, vis, VISIBLE_BUDGET))
    else:
        errors.append("jar_v0.glb or kitchen_wall.glb not found next to the props; feed set not checked")
    if errors:
        print("FAIL")
        for e in errors:
            print("  -", e)
        sys.exit(1)
    print("PASS: props nodes, identity rotation/scale, positions, one M_Prop surface each, vertex codes, UVs, extras, "
          "footprints, %d tris, feed set under 16k" % total)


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
                if name == "Starter_Liner":
                    uv0 = read_floats(g, binary, a["TEXCOORD_0"])
                    pos = read_floats(g, binary, a["POSITION"])
                    top = max(range(len(pos)), key=lambda i: pos[i][1])
                    if abs(uv0[top][1] - 1.0) > 1e-4:
                        errors.append("Starter_Liner v at the top is %.3f, expected 1" % uv0[top][1])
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
    base = sum(tris_by_node.get(n, 0) for n in VISIBLE_BASE)
    for cover in COVERS:
        vis = base + tris_by_node.get(cover, 0)
        print("visible with %-14s %6d tris (budget %d)" % (cover + ":", vis, VISIBLE_BUDGET))
        if vis > VISIBLE_BUDGET:
            errors.append("visible set with %s is %d tris, over %d" % (cover, vis, VISIBLE_BUDGET))
    if total_tris > TRI_BUDGET["_total"]:
        errors.append("total tris over budget")
    if errors:
        print("FAIL")
        for e in errors:
            print("  -", e)
        sys.exit(1)
    print("PASS: contract nodes, identity rotation/scale, surfaces, UV2, lid spot, budgets (all-variants and visible 16k)")


if __name__ == "__main__":
    main()
