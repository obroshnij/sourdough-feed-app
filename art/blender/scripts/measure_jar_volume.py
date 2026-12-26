"""Measure the classic_jar's inner volume from the shipped GLB (Phase 8 design, art-direction §25.5).

Plain Python 3, no dependencies. Reads Jar_Glass surface 1 (M_Glass_Inner) from assets/3d/jar_v0.glb,
rebuilds the inner radius profile r(y) ring by ring, and integrates the volume of revolution from the
inner floor up to each named height. Also reads the Rubber_Band node and the game's level conversion.

    python3 -I art/blender/scripts/measure_jar_volume.py [path/to/jar_v0.glb] [--table OUT.json]

Prints a table in ml and in grams at the game's own level conversion. Exit 0.
--table also writes the fill table for ContainerProfile (architecture §18.5, data-models §11.5): the
fill height above the inner floor, in m, for every 5 ml from 0 to 725 ml. Volumes past the brim
(723 ml) give the brim height. Heights come from the lathed inner surface, so the shoulder and the
neck are in it.
"""

import json

import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import verify_glb as v  # noqa: E402  (plain-Python GLB reader, same folder)

DEFAULT = os.path.join(HERE, "..", "..", "..", "assets", "3d", "jar_v0.glb")

# The game's level conversion (src/sim/visual_mapper.gd): 0.030 m per 150 g over the straight body.
LEVEL_M_PER_G = 0.030 / 150.0
LEVEL_M_MAX = 0.042             # VisualMapper's cap on level_m today
JAR_CAPACITY_G = 200.0          # SimConstants.JAR_CAPACITY_G today
LINER_TOP_M = 0.125             # Starter_Liner top above the inner floor (§12)
RISE_REF = (1.0, 2.3, 3.0)      # fed, the at_peak look (§6), RISE_MAX in jar_geometry.gd


def inner_profile(path):
    g, b = v.load(path)
    node = next(n for n in g["nodes"] if n.get("name") == "Jar_Glass")
    off = node.get("translation", [0.0, 0.0, 0.0])
    prims = g["meshes"][node["mesh"]]["primitives"]
    prim = next(p for p in prims if g["materials"][p["material"]]["name"] == "M_Glass_Inner")
    pos = v.read_floats(g, b, prim["attributes"]["POSITION"])
    rings = {}
    for x, y, z in pos:
        key = round(y + off[1], 6)
        rings.setdefault(key, []).append(math.hypot(x + off[0], z + off[2]))
    prof = sorted((y, sum(r) / len(r)) for y, r in rings.items())
    band = next(n for n in g["nodes"] if n.get("name") == "Rubber_Band")
    return prof, band.get("translation", [0.0, 0.0, 0.0])[1]


def volume_to(prof, y_top):
    """Volume of revolution (m3) under the inner surface from the lowest ring up to y_top.
    Frustum rule between rings; the lathed polygon's area factor (48 sides) is applied."""
    sides = 48
    k = 0.5 * sides * math.sin(2.0 * math.pi / sides) / math.pi   # polygon area / circle area
    vol = 0.0
    for (y0, r0), (y1, r1) in zip(prof, prof[1:]):
        if y0 >= y_top:
            break
        if y1 > y_top:
            t = (y_top - y0) / (y1 - y0)
            r1 = r0 + (r1 - r0) * t
            y1 = y_top
        h = y1 - y0
        vol += math.pi * h * (r0 * r0 + r0 * r1 + r1 * r1) / 3.0
    return vol * k


def radius_at(prof, y):
    for (y0, r0), (y1, r1) in zip(prof, prof[1:]):
        if y0 <= y <= y1:
            return r0 if y1 == y0 else r0 + (r1 - r0) * (y - y0) / (y1 - y0)
    return prof[-1][1]


STEP_ML = 5.0
TABLE_MAX_ML = 725.0
# The sim's brim (spec §23.1): BRIM_G 776.5 g = 723.0 ml at 1.074 g/ml. The glass measures 723.4 ml, so a
# reader draws any volume at or over 723.0 ml exactly at the lip (no 0.1 mm sliver of light under it).
BRIM_SNAP_ML = 723.0


def height_for(prof, ml):
    """Fill height above the inner floor (m) that holds ml, by bisection on volume_to."""
    floor_y, brim_y = prof[0][0], prof[-1][0]
    target = ml * 1e-6
    if target >= volume_to(prof, brim_y):
        return brim_y - floor_y
    lo, hi = floor_y, brim_y
    for _ in range(60):
        mid = 0.5 * (lo + hi)
        if volume_to(prof, mid) < target:
            lo = mid
        else:
            hi = mid
    return 0.5 * (lo + hi) - floor_y


def write_table(prof, path, out):
    n = int(round(TABLE_MAX_ML / STEP_ML)) + 1
    heights = [round(height_for(prof, i * STEP_ML), 6) for i in range(n)]
    data = {
        "container": "classic_jar",
        "source": "assets/3d/" + os.path.basename(path),
        "made_by": "art/blender/scripts/measure_jar_volume.py --table",
        "step_ml": STEP_ML,
        "brim_ml": round(volume_to(prof, prof[-1][0]) * 1e6, 1),
        "brim_snap_ml": BRIM_SNAP_ML,
        "rule": "height for v ml: linear between the 5 ml entries; v >= brim_snap_ml gives the last entry (the lip)",
        "inner_floor_y_m": round(prof[0][0], 6),
        "heights_m": heights,
    }
    with open(out, "w") as f:
        json.dump(data, f, indent=1)
        f.write("\n")
    print("TABLE %s: %d heights, 0 to %.0f ml every %.0f ml, last %.4f m, brim %.1f ml" %
          (out, n, TABLE_MAX_ML, STEP_ML, heights[-1], data["brim_ml"]))
    # Spot checks: the straight body is linear, the shoulder and neck are not.
    for ml in (100.0, 300.0, 600.0, 650.0, 700.0, 720.0):
        print("  %4.0f ml -> %.4f m" % (ml, heights[int(ml / STEP_ML)]))


def main():
    args = list(sys.argv[1:])
    table_out = None
    if "--table" in args:
        i = args.index("--table")
        table_out = args[i + 1]
        del args[i:i + 2]
    path = args[0] if args else DEFAULT
    prof, band_y = inner_profile(path)
    floor_y = prof[0][0]
    brim_y = prof[-1][0]
    straight_r = radius_at(prof, 0.08)
    # Inner neck: the narrowest radius above the shoulder.
    neck_r = min(r for y, r in prof if y > 0.14)
    shoulder_start = max(y for y, r in prof if abs(r - straight_r) < 1e-5)
    neck_start = min(y for y, r in prof if y > 0.13 and abs(r - neck_r) < 1e-5)
    print("jar: %s" % os.path.relpath(path))
    print("inner floor y %.4f m, brim (lip top) y %.4f m, inner depth %.1f mm" %
          (floor_y, brim_y, (brim_y - floor_y) * 1000))
    print("inner radius: body %.2f mm, neck %.2f mm (mouth %.1f mm); body straight to y %.4f, neck from y %.4f" %
          (straight_r * 1000, neck_r * 1000, 2000 * neck_r, shoulder_start, neck_start))
    print("Rubber_Band in the GLB: y %.4f m (the 150 g fed level; in game it moves to each feed's level)" % band_y)
    ml_per_mm = math.pi * straight_r ** 2 * 1e-3 * 1e6
    print("body: %.2f ml per mm of height; game level conversion %.3f mm per g -> %.3f g/ml implied" %
          (ml_per_mm, LEVEL_M_PER_G * 1000, 1.0 / (ml_per_mm * LEVEL_M_PER_G * 1000)))
    dens = 1.0 / (ml_per_mm * LEVEL_M_PER_G * 1000)
    rows = [
        ("today's cap, 200 g (level 40 mm)", floor_y + JAR_CAPACITY_G * LEVEL_M_PER_G),
        ("LEVEL_M_MAX 42 mm (the band's highest spot)", floor_y + LEVEL_M_MAX),
        ("liner top (streaks end)", floor_y + LINER_TOP_M),
        ("straight body ends (shoulder starts)", shoulder_start),
        ("neck starts (shoulder ends)", neck_start),
        ("brim, lip top", brim_y),
    ]
    print()
    print("%-46s %9s %9s %9s %10s" % ("height", "y above", "fill", "volume", "grams at"))
    print("%-46s %9s %9s %9s %10s" % ("", "base mm", "mm", "ml", "%.2f g/ml" % dens))
    for name, y in rows:
        vol_ml = volume_to(prof, y) * 1e6
        print("%-46s %9.1f %9.1f %9.0f %10.0f" % (name, y * 1000, (y - floor_y) * 1000, vol_ml, vol_ml * dens))
    print()
    print("Rise headroom: the largest fed fill whose rise stays under a height (fill x rise, straight body only)")
    for rise in RISE_REF:
        for name, y in (("shoulder", shoulder_start), ("brim", brim_y)):
            fill_m = (y - floor_y) / rise
            vol_ml = volume_to(prof, floor_y + fill_m) * 1e6
            print("  rise %.1f under the %-8s fed fill %5.1f mm, %4.0f ml, %4.0f g" %
                  (rise, name, fill_m * 1000, vol_ml, vol_ml * dens))
    if table_out:
        print()
        write_table(prof, path, table_out)
    return 0


if __name__ == "__main__":
    sys.exit(main())
