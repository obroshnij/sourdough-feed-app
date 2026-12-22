"""Measure the classic_jar's inner volume from the shipped GLB (Phase 8 design, art-direction §25.5).

Plain Python 3, no dependencies. Reads Jar_Glass surface 1 (M_Glass_Inner) from assets/3d/jar_v0.glb,
rebuilds the inner radius profile r(y) ring by ring, and integrates the volume of revolution from the
inner floor up to each named height. Also reads the Rubber_Band node and the game's level conversion.

    python3 -I art/blender/scripts/measure_jar_volume.py [path/to/jar_v0.glb]

Prints a table in ml and in grams at the game's own level conversion. Exit 0.
"""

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


def main():
    path = sys.argv[1] if len(sys.argv) > 1 else DEFAULT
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
    return 0


if __name__ == "__main__":
    sys.exit(main())
