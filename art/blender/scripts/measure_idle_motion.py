"""AC-02.1 (art-direction.md §22): how much the starter's idle motion changes the picture in 2 s.

    /Applications/Blender.app/Contents/MacOS/Blender -b -P art/blender/scripts/measure_idle_motion.py
Options (after a bare "--"): --samples N (default 96), --scale P (render size in % of 720 x 1280, default 50)

The only idle motion on the paste is the cap's breathing (starter_common.gdshaderinc cap_offset):
    breath(t) = motion_k * activity * 0.0006 * sin(0.9 t + 1.7) * (1 - hooch_flat)
with the same 1 - r^2 profile as the dome. Side bubbles don't move, and the top pops are tiny
(estimated in §22, not rendered). So frame B is frame A with the dome raised by
breath(2) - breath(0), at the §7 pose without depth of field, as the scrubber's pose capture draws it.
Reported: the mean absolute difference over the starter region (the screen rectangle around the
paste, through the glass), as a percent of full scale, averaged over R, G and B.
Prints only; writes no file in the repo.
"""

import math
import os
import sys
import tempfile

import bpy
import numpy as np
from bpy_extras.object_utils import world_to_camera_view
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import build_jar as bj  # noqa: E402

BREATH_M = 0.0006
T0, T1 = 0.0, 2.0
# activity per state: art-direction §6 (the VisualMapper targets).
ACTIVITY = {"freshly_fed": 0.15, "active": 0.8, "at_peak": 0.5, "collapsing": 0.3}


def breath(activity, t):
    return activity * BREATH_M * math.sin(0.9 * t + 1.7)


def render(sc, path):
    sc.render.filepath = path
    bpy.ops.render.render(write_still=True)
    img = bpy.data.images.load(path)
    w, h = img.size
    px = np.empty(w * h * img.channels, np.float32)
    img.pixels.foreach_get(px)
    bpy.data.images.remove(img)
    return px.reshape(h, w, -1)[::-1, :, :3].astype(np.float64)      # display values, top row first


def starter_rect(sc, cam, level, dome):
    """Pixel rectangle around the paste: a ring of points at the floor and at the cap top."""
    w = sc.render.resolution_x * sc.render.resolution_percentage // 100
    h = sc.render.resolution_y * sc.render.resolution_percentage // 100
    top = bj.BASE_T + level + max(dome, 0.0) + 0.001
    xs, ys = [], []
    for z in (bj.BASE_T, top):
        for k in range(48):
            a = 2 * math.pi * k / 48
            p = world_to_camera_view(sc, cam, Vector((bj.STARTER_R * math.cos(a), bj.STARTER_R * math.sin(a), z)))
            xs.append(p.x * w)
            ys.append((1.0 - p.y) * h)
    return int(min(xs)), int(math.ceil(max(xs))), int(min(ys)), int(math.ceil(max(ys)))


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    samples = int(argv[argv.index("--samples") + 1]) if "--samples" in argv else 96
    scale = int(argv[argv.index("--scale") + 1]) if "--scale" in argv else 50
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    coll = bpy.data.collections.new("Idle")
    sc.collection.children.link(coll)
    m_starter, sv = bj.mat_starter()
    m_liner, lv = bj.mat_liner()
    objs = {
        "Jar_Glass": bj.build_glass(coll, (bj.mat_glass("M_Glass"), bj.mat_glass("M_Glass_Inner"))),
        "Starter_Body": bj.build_starter(coll, (m_starter,)),
        "Starter_Liner": bj.build_liner(coll, (m_liner,)),
        "Jar_Lid_Loose": bj.build_lid_loose(coll, (bj.mat_lid_wood(),)),
        "Rubber_Band": bj.build_band(coll, (bj.mat_simple("M_Rubber_Band", bj.C["band"], 0.55, subsurf=0.1),)),
        "Counter": bj.build_counter(coll, (bj.mat_counter(),)),
    }
    bj.add_starter_shape_modifier(objs["Starter_Body"], bj.mat_mold_fuzz())
    bj.build_wall_preview(coll)
    bj.setup_world()
    bj.setup_lights_camera(coll)
    bj.setup_render(samples, scale)
    sc.cycles.seed = 0
    sc.cycles.use_animated_seed = False
    sc.camera.data.dof.use_dof = False
    tmp = tempfile.mkdtemp(prefix="idle_")
    rows = []
    for name, act in list(ACTIVITY.items()) + [("at_peak@1.0", 1.0)]:
        state = name.split("@")[0]
        bj.apply_state(state, objs, sv, lv)
        s = bj.STATES[state]
        level = s["rise"] * bj.FED_LEVEL
        d0, d1 = breath(act, T0), breath(act, T1)
        frames = []
        for i, d in enumerate((d0, d1)):
            bj.set_starter_shape(objs["Starter_Body"], level, s["dome"] + d, s["lumps"], s["mold"])
            frames.append(render(sc, os.path.join(tmp, "%s_%d.png" % (name, i))))
        x0, x1, y0, y1 = starter_rect(sc, sc.camera, level, s["dome"])
        a, b = frames[0][y0:y1, x0:x1], frames[1][y0:y1, x0:x1]
        diff = np.abs(a - b)
        mean = 100.0 * diff.mean()
        changed = 100.0 * np.mean(diff.max(axis=2) > 2.0 / 255.0)
        whole = 100.0 * np.abs(frames[0] - frames[1]).mean()
        rows.append((name, act, (d1 - d0) * 1000.0, mean, changed, whole, (x1 - x0, y1 - y0)))
        print("IDLE %-12s activity %.2f cap moves %.3f mm in 2 s: starter region %dx%d px, mean |diff| %.4f%%, "
              "pixels changed > 2/255 %.2f%%, whole frame %.4f%%"
              % (name, act, (d1 - d0) * 1000.0, x1 - x0, y1 - y0, mean, changed, whole))
    print("DONE")


if __name__ == "__main__":
    main()
