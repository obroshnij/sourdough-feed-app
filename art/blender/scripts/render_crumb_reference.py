"""The 6D ends of the consistency range (art-direction.md §24.7, D-116, spec v1.3 §22.9): the dry crumb
and the watery batter, next to a normal paste, as the look target for T2's starter shader.

    /Applications/Blender.app/Contents/MacOS/Blender -b -P art/blender/scripts/render_crumb_reference.py
Options (after a bare "--"): --samples N (default 48)

Reuses render_starter_reference.py's masked starter (the same masks and math as T2's shader) and adds
only what §24.7 adds:
- crumb (1 - dry_f): rounded lumps of two sizes piled on each other (3D Voronoi domes, the highest
  wins), shadowed gaps between them at the damp end, loose flour in the gaps at the floury end, matte,
  no clear coat, less scatter, no bubbles. The same model as art/godot/starter_6d_proto.gdshader.
- liquid (smoothstep(125, 250, h_eff)): the mapper terms only (no dome, no lumps, high sheen, small
  bubbles). The meniscus is a shader term and is shown by the Godot captures, not here.

Writes art/previews/starter_6d_reference.png: one column per look, side close-up on top, surface
close-up below. Prints the measured paste color per tile. Never touches the GLB, the .blend or any
other preview.
"""

import os
import sys
import time

import bpy
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import build_jar as bj  # noqa: E402
import bake_kitchen_set as bks  # noqa: E402
import render_starter_reference as rs  # noqa: E402
import render_flour_reference as rf  # noqa: E402

OUT = os.path.join(bj.REPO, "art", "previews", "starter_6d_reference.png")

# §24.7 constants, the same numbers as the Godot prototype.
CRUMB_CELL_M = 0.0050
CRUMB_FINE_M = 0.0016
CRUMB_HEAP_M = 0.0036

# VisualParams per look from the proposed mapper (art §24.7.2) over spec v1.3 states, the values in
# §24.7.3's table. tint: SimCatalog.TINTS. crumb and liquid are the new fields.
LOOKS = {
    #                tint       crumb liquid rise  dome  lumps sheen bubble_d bubble_s
    "paste_100":    ("#F5EBD6", 0.00, 0.00, 1.03, 0.12, 0.70, 0.36, 0.33, 0.12),
    "crumb_29":     ("#F5EBD6", 0.55, 0.00, 1.00, 0.045, 0.49, 0.00, 0.05, 0.10),   # sim.py at 3d2ad3e: no rise
    "crumb_20":     ("#F5EBD6", 1.00, 0.00, 1.00, 0.00, 0.49, 0.00, 0.05, 0.10),
    "crumb_20_ww":  ("#D8BD98", 1.00, 0.00, 1.00, 0.00, 0.49, 0.00, 0.05, 0.09),
    "crumb_20_rye": ("#AA9379", 1.00, 0.00, 1.00, 0.00, 0.49, 0.00, 0.05, 0.08),
    "watery_300":   ("#F5EBD6", 0.00, 1.00, 1.39, 0.00, 0.00, 0.85, 0.22, 0.15),
}


def smoothstep(a, b, x):
    t = min(max((x - a) / (b - a), 0.0), 1.0)
    return t * t * (3 - 2 * t)


def extend_material(m, vals):
    """Insert the crumb into the masked starter. Returns the new value nodes."""
    nt = m.node_tree
    t = bj.NT.__new__(bj.NT)
    t.nt, t.vals = nt, {}
    p = [n for n in nt.nodes if n.bl_idname == "ShaderNodeBsdfPrincipled"][0]
    base = vals["base_color"].outputs[0]
    col_link = [l for l in nt.links if l.to_socket == p.inputs["Base Color"]][0]
    col_in = col_link.from_socket
    tc = t.n("ShaderNodeTexCoord")
    obj = tc.outputs["Object"]
    geo = t.n("ShaderNodeNewGeometry")
    top_w = t.maprange(t.sep(geo.outputs["Normal"])[2], 0.55, 0.85)
    crumb = t.value("crumb", 0.0)
    c_on = t.maprange(crumb, 0.35, 0.5)
    c_dry = t.maprange(crumb, 0.5, 1.0)

    def lumps(scale, seed):
        v = t.n("ShaderNodeTexVoronoi", voronoi_dimensions="3D", feature="F1")
        off = t.n("ShaderNodeVectorMath", operation="ADD")
        t.put(off.inputs[0], obj)
        off.inputs[1].default_value = (seed * 0.0131, seed * 0.0277, seed * 0.0071)
        t.put(v.inputs["Vector"], off.outputs[0])
        v.inputs["Scale"].default_value = scale
        v.inputs["Randomness"].default_value = 1.0
        rnd = t.sep(v.outputs["Color"])[0]
        rho = t.math("DIVIDE", v.outputs["Distance"], t.maprange(rnd, 0.0, 1.0, 0.50, 0.66, smooth_step=False))
        dome = t.math("SQRT", t.math("MAXIMUM", t.math("SUBTRACT", 1.0, t.math("MULTIPLY", rho, rho)), 0.0))
        return t.math("MULTIPLY", dome, t.maprange(rnd, 0.0, 1.0, 0.75, 1.0, smooth_step=False)), rnd

    h1, r1 = lumps(1.0 / CRUMB_CELL_M, 1.0)
    h2, r2 = lumps(1.0 / CRUMB_FINE_M, 2.0)
    h2 = t.math("MULTIPLY", h2, 0.5)
    hc = t.math("MAXIMUM", h1, h2)
    rnd = bj.lerp(t, t.math("GREATER_THAN", h1, h2), r2, r1)

    # Dry dough color: the tint, warmer at the damp end, paler at the floury end, each lump a little
    # different. Crevice shading low on each dome, warm shadow or loose flour in the gaps.
    warm = t.combine(bj.lerp(t, c_dry, 0.95, 1.03), bj.lerp(t, c_dry, 0.925, 1.03), bj.lerp(t, c_dry, 0.88, 1.03))
    k = t.math("MULTIPLY", t.maprange(rnd, 0.0, 1.0, 0.95, 1.04, smooth_step=False),
               t.maprange(hc, 0.0, 0.55, bj.lerp(t, c_dry, 0.66, 0.80), 1.0))
    col = _mul(t, _mul(t, base, warm), t.combine(k, k, k))
    gap = t.maprange(hc, 0.08, 0.0)
    gshade = bj.lerp(t, top_w, 0.46, 0.52)
    gap_dark = _mul(t, base, t.combine(gshade, gshade, gshade))
    gap_col = t.mix_col(t.math("MULTIPLY", c_dry, 0.75), gap_dark, base)
    col = t.mix_col(gap, col, gap_col)
    # Loose flour dusting the tops at the floury end.
    dn = t.n("ShaderNodeTexNoise")
    t.put(dn.inputs["Vector"], obj)
    dn.inputs["Scale"].default_value = 1600.0 / 6.0
    dust = t.math("MULTIPLY", t.math("MULTIPLY", c_dry, t.maprange(dn.outputs["Fac"], 0.5, 0.85)),
                  bj.lerp(t, top_w, 0.35, 1.0))
    col = t.mix_col(t.math("MULTIPLY", dust, 0.45), col, _mul(t, base, t.combine(1.08, 1.08, 1.08)))
    col = t.mix_col(c_on, col_in, col)
    nt.links.new(col, p.inputs["Base Color"])

    # Lumps in the normal: a second bump on top of the paste bump, lower on the side (pressed on glass).
    bump0 = [n for n in nt.nodes if n.bl_idname == "ShaderNodeBump"][0]
    b2 = t.n("ShaderNodeBump")
    b2.inputs["Distance"].default_value = 0.0012
    t.put(b2.inputs["Strength"], t.math("MULTIPLY", t.math("MULTIPLY", c_on, bj.lerp(t, top_w, 0.45, 1.0)),
                                        t.math("SUBTRACT", 1.0, t.math("MULTIPLY", c_dry, 0.4))))
    t.put(b2.inputs["Height"], hc)
    nt.links.new(bump0.outputs[0], b2.inputs["Normal"])
    nt.links.new(b2.outputs[0], p.inputs["Normal"])

    # Matte: rough, no clear coat, lower specular, less scatter.
    def damp(sock_name, to_val):
        link = [l for l in nt.links if l.to_socket == p.inputs[sock_name]]
        src = link[0].from_socket if link else p.inputs[sock_name].default_value
        nt.links.new(bj.lerp(t, c_on, src, to_val), p.inputs[sock_name])

    damp("Roughness", 0.88)
    damp("Coat Weight", 0.0)
    sss_link = [l for l in nt.links if l.to_socket == p.inputs["Subsurface Weight"]][0]
    nt.links.new(t.math("MULTIPLY", sss_link.from_socket, t.math("SUBTRACT", 1.0, t.math("MULTIPLY", c_on, 0.6))),
                 p.inputs["Subsurface Weight"])
    nt.links.new(bj.lerp(t, c_on, 0.55, 0.35), p.inputs["Specular IOR Level"])
    return t.vals


def _mul(t, a, b):
    m = t.n("ShaderNodeMix", data_type="RGBA", blend_type="MULTIPLY", clamp_factor=True)
    m.inputs["Factor"].default_value = 1.0
    ins = [x for x in m.inputs if x.type == "RGBA"]
    t.put(ins[0], a)
    t.put(ins[1], b)
    return [x for x in m.outputs if x.type == "RGBA"][0]


def apply_look(name, objs, sv, lv, ext, pocket_mix):
    tint, crumb, liquid, rise, dome, lumps, sheen, bd, bs = LOOKS[name]
    c_on = smoothstep(0.35, 0.5, crumb)
    c_dry = smoothstep(0.5, 1.0, crumb)
    rs.STATES[name] = dict(rise=rise, dome=dome, lumps=lumps * (1 - c_on), bubble_density=bd * (1 - c_on),
                           bubble_size=bs, peak_line=0.0, streak_amount=0.0, hooch_depth=0.0,
                           surface_dryness=0.0, sheen=sheen, age=0.0)
    level = rs.apply_state(name, objs, sv, lv)
    # The crumb heap rides on the GN lumps input (same fbm as the shader's lump term).
    heap = c_on * CRUMB_HEAP_M * (1 - 0.4 * c_dry)
    bj.set_starter_shape(objs["Starter_Body"], level, dome * rs.DOME_MAX_M,
                         lumps * (1 - c_on) * rs.LUMPS_MAX_M + heap, 0.0)
    sv["base_color"].outputs[0].default_value = bj.hexcol(tint)
    ext["crumb"].outputs[0].default_value = crumb
    pk = np.array(bj.hexcol(rs.POCKET)[:3]) * rf.ratio(tint)
    for n in pocket_mix:
        for s in n.inputs:
            if s.type == "RGBA" and not s.is_linked:
                s.default_value = tuple(pk) + (1.0,)
    return level


def main():
    t0 = time.time()
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    samples = int(argv[argv.index("--samples") + 1]) if "--samples" in argv else 48
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    coll = bpy.data.collections.new("Scene_6D")
    sc.collection.children.link(coll)
    m_starter, sv = rs.mat_starter_masked(rs.load_mask(rs.SIDE_MASK), rs.load_mask("starter_top_pits.png"))
    _ext_fl, pocket_mix = rf.extend_material(m_starter, sv)   # flour flecks and the tinted pockets
    ext = extend_material(m_starter, sv)
    m_liner, lv = rs.mat_liner_masked(rs.load_mask("starter_liner_streaks.png"))
    objs = {
        "Jar_Glass": bj.build_glass(coll, (bj.mat_glass("M_Glass"), bj.mat_glass("M_Glass_Inner"))),
        "Starter_Body": bj.build_starter(coll, (m_starter,)),
        "Starter_Liner": bj.build_liner(coll, (m_liner,)),
        "Jar_Lid_Loose": bj.build_lid_loose(coll, (bj.mat_lid_wood(),)),
        "Rubber_Band": bj.build_band(coll, (bj.mat_simple("M_Rubber_Band", bj.C["band"], 0.55, subsurf=0.1),)),
        "Counter": bj.build_counter(coll, (bj.mat_counter(),)),
    }
    bj.add_starter_shape_modifier(objs["Starter_Body"], bj.mat_mold_fuzz())
    objs.update(bj.build_wall_preview(coll))
    bj.setup_world()
    bj.setup_lights_camera(coll)
    bj.setup_render(samples, 100)
    cam, fo = rs.make_camera("RefCam", (0, -0.2, 0.1), (0, 0, 0.05), 60.0, 5.6, (0, 0, 0.05))
    sc.camera = cam
    pw, ph = 256, 320
    gap = 6
    names = list(LOOKS)
    sheet = np.ones((2 * ph + 3 * gap, len(names) * pw + (len(names) + 1) * gap, 3))
    sheet[...] = (0.984, 0.965, 0.925)
    tmp = os.path.join(bpy.app.tempdir or "/tmp", "crumb_tmp.png")
    for ci, name in enumerate(names):
        _ext_fl["fleck"].outputs[0].default_value = rf.FLOURS[{"#F5EBD6": "white_bread", "#D8BD98": "whole_wheat",
                                                               "#AA9379": "rye"}[LOOKS[name][0]]][1]
        level = apply_look(name, objs, sv, lv, ext, pocket_mix)
        for ri, view in enumerate(("side", "top")):
            if view == "side":
                rs.frame_side(cam, fo, level)
                cam.data.dof.aperture_fstop = 5.6
                objs["Jar_Lid_Loose"].hide_render = False
            else:
                rs.frame_top(cam, fo, level, LOOKS[name][4] * rs.DOME_MAX_M)
                cam.data.dof.aperture_fstop = 8.0
                objs["Jar_Lid_Loose"].hide_render = True
            sc.render.resolution_x, sc.render.resolution_y = pw, ph
            sc.render.filepath = tmp
            bpy.ops.render.render(write_still=True)
            a = rf.to_array(tmp)
            y0, x0 = gap + ri * (ph + gap), gap + ci * (pw + gap)
            sheet[y0:y0 + ph, x0:x0 + pw] = a
            print("ROW %s %s paste %s" % (name, view, rf.paste_stats(a)))
    bks._png(OUT, np.clip(np.round(sheet * 255.0), 0, 255).astype(np.uint8), 2)
    print("WROTE %s %dx%d, %d bytes (%.1f s)" % (os.path.relpath(OUT, bj.REPO), sheet.shape[1], sheet.shape[0],
                                                 os.path.getsize(OUT), time.time() - t0))


if __name__ == "__main__":
    main()
