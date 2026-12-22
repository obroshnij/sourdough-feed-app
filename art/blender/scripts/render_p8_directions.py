"""Sourdough Phase 8: three scene directions for the visual refresh (art-direction §25.4 draft).

Render only. It builds the jar, the counter, the tiled wall and the 6D feed props from the existing
build scripts, recolors them per direction and writes JPEG plates for ux's mockups. It saves no .blend
and exports nothing.

Run headless from the repo root:
  /Applications/Blender.app/Contents/MacOS/Blender -b -P art/blender/scripts/render_p8_directions.py
Options after "--": --samples N (default 64), --dirs a,b,c, --frames home,counter,share, --no-sheet,
  --home-band KEY=TOP,BOTTOM (a direction's home band in pt of 844, for example b=197,722, B's first band)

Writes art/previews/p8/:
  dir_<a|b|c>_home.jpg     780 x 1688 (390 x 844 pt at 2x), the home pose (yaw -12, pitch 15, FOV 33.4),
                           the jar (base to knob top) fitted into ux's band for that direction, lid on, at_peak
  dir_<a|b|c>_counter.jpg  780 x 1688, the 6D counter view: the jar on the scale, the lid at Spot_Lid_Feed,
                           the props, the jar on its scale centered in y 190 to 690 pt
  dir_<a|b|c>_share.jpg    1080 x 1350, the share card's hero: the jar alone on a short slab in front of a
                           plain backdrop in the direction's card color
  dir_b_share_unhealthy.jpg the same card with the unhealthy look (STATES["unhealthy"], art §6)
  dir_sheet.jpg            the nine plates, one row per direction
Every render prints its time, its share of reserved hues (§2.3) and the counter's measured hue.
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
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import build_jar as bj  # noqa: E402
import bake_kitchen_set as bks  # noqa: E402
import bake_kitchen_wall as bkw  # noqa: E402
import build_places as bp  # noqa: E402
import build_props as bpr  # noqa: E402

OUT = os.path.join(bj.REPO, "art", "previews", "p8")
SCREEN_PT = (390, 844)
PLATE_PX = (780, 1688)
SHARE_PX = (1080, 1350)
JPEG_Q = 88

# --- The three directions (ux-p7 and art-p8). Hex in sRGB. Light energies are multipliers of the
# signed-off look-dev rig (bj.setup_lights_camera: key KEY_W, fill 0.16, rim 0.85, top 0.15 of it).
DIRS = {
    "a": dict(
        name="Sage and Honey", band_pt=(202, 730),
        tile=("#6E987F", "#628C73"), grout="#D9CDB6", cabinet="#E2D8C3",
        wood=("#C6A566", "#A0804A"), band="#5F7F55",
        key=("#FFE4C8", 1.15), fill=("#F4EEE4", 1.00), rim=("#FFEBD6", 1.10), top=("#FFEFD9", 1.10),
        key_pos=(-0.50, -0.34, 0.36), world=("#F2E4CC", "#57524A", 1.00), card="#8FAA82"),
    "b": dict(
        name="Cobalt Morning", band_pt=(161, 630), share_states=["unhealthy"],   # band 197 to 722 before the caption strip
        tile=("#2F4E7A", "#3A5C8C"), grout="#E8E2D6", cabinet="#ECE8E0",
        wood=("#D9C8A8", "#C4AF8C"), band="#D8B85A",
        key=("#FAF3E8", 1.30), fill=("#E4EBF5", 1.15), rim=("#F2F6FC", 1.25), top=("#F7F8FA", 1.10),
        key_pos=(-0.50, -0.34, 0.36), world=("#EEF0F2", "#4E545C", 1.10), card="#2F4E7A"),
    "c": dict(
        name="Pantry Evening", band_pt=(151, 730),
        tile=("#2D5A4A", "#275043"), grout="#8C8572", cabinet="#36443B",
        wood=("#5E5039", "#4B4131"), band="#9A8A45",
        key=("#FFDDB2", 1.15), fill=("#D6E0EA", 0.60), rim=("#FFE4C4", 0.95), top=("#FFE6C6", 1.20),
        key_pos=(-0.34, -0.24, 0.58), world=("#B9C3C6", "#24272A", 0.60), card="#2E4A3E"),
}
DEFAULT_KEY_POS = (-0.50, -0.34, 0.36)
LIGHT_TARGET = (0.0, 0.0, 0.07)

# The share card (Godot renders the same in a 1080 x 1350 SubViewport, D-to-come).
SHARE = dict(yaw=-18.0, pitch=7.0, jar_frac=0.62, center_from_top=0.46,
             rim_mul=1.5, rim2_pos=(-0.32, 0.36, 0.30), rim2_mul=0.6,
             slab=(0.20, 0.14, 0.028), backdrop_gap=0.60)
# The counter view (hand_feed_view.gd counter_pose): yaw -12, pitch 30, the jar on its scale at
# max(0.40 x region share, 160 pt) of the screen, centered in ux's free region.
COUNTER_REGION_PT = (190, 690)

COUNTER_PATCH_G = (-0.06, 0.0, 0.10)     # a counter-top spot in front of the jar, lit by the key
WALL_PATCH = (0.15, 0.18)                # a wall spot in the home plate, as shares of width and height
SCRATCH = tempfile.mkdtemp(prefix="p8dirs_")


def srgb(hexc):
    h = hexc.lstrip("#")
    return np.array([int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4)])


def to_lin(c):
    c = np.asarray(c, dtype=np.float64)
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def hue_sat(rgb):
    r, g, b = rgb
    mx, mn = max(rgb), min(rgb)
    if mx <= mn:
        return 0.0, 0.0
    if mx == r:
        h = (60.0 * (g - b) / (mx - mn)) % 360.0
    elif mx == g:
        h = 60.0 * (b - r) / (mx - mn) + 120.0
    else:
        h = 60.0 * (r - g) / (mx - mn) + 240.0
    return h, (mx - mn) / mx


def hexof(rgb):
    return "#%02X%02X%02X" % tuple(int(round(min(max(c, 0.0), 1.0) * 255)) for c in rgb)


# =============================================================================
# Materials per direction
# =============================================================================
def mat_counter_dir(name, lt, dk):
    """bp.mat_oak_counter with the direction's two wood colors (the game's M_Counter_Wood: the same
    counter_oak_detail.png mixes between them)."""
    m, t = bj.new_mat(name)
    tc = t.n("ShaderNodeTexCoord")
    d = bks.detail_node(t, "counter_oak_detail.png", tc.outputs["Object"], bks.COUNTER_TILE_M)
    col = t.mix_col(d, bj.hexcol(dk), bj.hexcol(lt))
    p = t.principled(Base_Color=col)
    t.put(p.inputs["Roughness"], t.maprange(d, 0.0, 1.0, 0.62, 0.42, smooth_step=False))
    t.out(p.outputs[0])
    return m


def mats_for(key, d):
    saved = dict(bj.C)
    saved_cab = bkw.CABINET
    bj.C["tile_a"], bj.C["tile_b"] = d["tile"]
    bj.C["grout"] = d["grout"]
    bkw.CABINET = d["cabinet"]
    try:
        wall, cab = bkw.mat_wall_tiles(), bkw.mat_cabinet()
    finally:
        bj.C.clear()
        bj.C.update(saved)
        bkw.CABINET = saved_cab
    wall.name, cab.name = "M_Wall_%s" % key, "M_Cabinet_%s" % key
    return dict(wall=wall, cab=cab, wood=mat_counter_dir("M_Counter_%s" % key, *d["wood"]),
                band=bj.mat_simple("M_Band_%s" % key, d["band"], 0.55, subsurf=0.1))


def set_mat(ob, m):
    for i in range(len(ob.data.materials)):
        ob.data.materials[i] = m


def mat_backdrop():
    m, t = bj.new_mat("M_Backdrop")
    em = t.n("ShaderNodeEmission")
    em.name = "bd"
    em.inputs["Strength"].default_value = 1.0
    t.out(em.outputs[0])
    return m, em


# =============================================================================
# Scene
# =============================================================================
def build_slab(coll, mat):
    w, dpt, th = SHARE["slab"]
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        v.co.x *= w
        v.co.y *= dpt
        v.co.z = 0.0 if v.co.z > 0 else -th
    top = [e for e in bm.edges if all(abs(v.co.z) < 1e-6 for v in e.verts)]
    bmesh.ops.bevel(bm, geom=top, offset=0.005, segments=4, profile=0.5, affect="EDGES", clamp_overlap=True)
    me = bpy.data.meshes.new("Share_Slab")
    bm.to_mesh(me)
    bm.free()
    for p in me.polygons:
        p.use_smooth = True
    me.materials.append(mat)
    ob = bpy.data.objects.new("Share_Slab", me)
    coll.objects.link(ob)
    return ob


def build_backdrop(coll, mat):
    me = bpy.data.meshes.new("Share_Backdrop")
    s = 1.6
    me.from_pydata([(-s, -s, 0), (s, -s, 0), (s, s, 0), (-s, s, 0)], [], [(0, 1, 2, 3)])
    me.materials.append(mat)
    ob = bpy.data.objects.new("Share_Backdrop", me)
    coll.objects.link(ob)
    ob.visible_diffuse = False         # it never lights the slab or the starter, as an unshaded quad
    ob.visible_shadow = False
    return ob


def build_scene(samples):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    sc.unit_settings.system = "METRIC"
    coll = bpy.data.collections.new("P8")
    sc.collection.children.link(coll)
    bj.setup_world()
    jar = bp.jar_objects(coll, "at_peak")
    counter = bj.build_counter(coll, (bp.mat_oak_counter(),))
    jar.update(bj.build_wall_preview(coll))
    bp.preset_lights(coll, "counter")
    mat, _ = bpr.mat_prop()
    scale, disp = bpr.build_scale(coll, mat)
    props = [scale, bpr.build_bowl(coll, mat), bpr.build_jug(coll, mat)[0], bpr.build_spoon(coll, mat)]
    props += [bpr.build_bag(coll, mat, fl) for fl in bpr.BAGS]
    props.append(bpr.add_digits(coll, disp))
    for o in props:
        o.visible_shadow = False        # as build_props: Godot draws no shadow maps for the props
    bd_mat, bd_node = mat_backdrop()
    extra = dict(slab=build_slab(coll, bp.mat_oak_counter()), backdrop=build_backdrop(coll, bd_mat),
                 bd_node=bd_node, counter=counter, props=props)
    rim2 = bj.add_area(coll, "Rim_Share", SHARE["rim2_pos"], (0.0, 0.0, 0.08), 0.10, 0.55, 1.0, "#FFFFFF", 60)
    extra["rim2"] = rim2
    bj.setup_render(samples, 100)
    cam = sc.camera
    cam.data.dof.use_dof = False
    cam.data.sensor_fit = "AUTO"
    img = sc.render.image_settings
    img.file_format = "JPEG"
    img.quality = JPEG_Q
    img.color_mode = "RGB"
    lid = jar["Jar_Lid_Loose"]
    extra["lid_home"] = (lid.location.copy(), lid.rotation_euler.copy())
    extra["base_z"] = {n: jar[n].location.z for n in ("Jar_Glass", "Starter_Body", "Starter_Liner", "Rubber_Band")}
    # bp.jar_objects keeps the starter's and liner's value nodes to itself: find them by name for bj.apply_state.
    extra["sv"] = {n.name: n for n in jar["Starter_Body"].data.materials[0].node_tree.nodes}
    extra["lv"] = {n.name: n for n in jar["Starter_Liner"].data.materials[0].node_tree.nodes}
    return sc, cam, jar, extra


def apply_direction(sc, jar, extra, d, mats):
    set_mat(jar["Kitchen_Wall_preview"], mats["wall"])
    set_mat(jar["Kitchen_Cabinet_preview"], mats["cab"])
    set_mat(extra["counter"], mats["wood"])
    set_mat(extra["slab"], mats["wood"])
    set_mat(jar["Rubber_Band"], mats["band"])
    lights = {o.name: o for o in sc.objects if o.type == "LIGHT"}
    for name, (hexc, mul), base in (("Key", d["key"], 1.0), ("Fill", d["fill"], 0.16),
                                    ("Rim", d["rim"], 0.85), ("Top", d["top"], 0.15)):
        lights[name].data.color = tuple(to_lin(srgb(hexc)))
        lights[name].data.energy = bj.KEY_W * base * mul
    lights["Key"].location = d["key_pos"]
    bj.aim(lights["Key"], LIGHT_TARGET)
    lights["Rim_Share"].data.color = tuple(to_lin(srgb(d["rim"][0])))
    nodes = sc.world.node_tree.nodes
    top, bottom, wmul = d["world"]
    nodes["Background"].inputs["Strength"].default_value = bj.WORLD_STRENGTH * wmul
    for nd in nodes:
        if nd.bl_idname == "ShaderNodeMix":
            ins = [s for s in nd.inputs if s.type == "RGBA"]
            ins[0].default_value = bj.hexcol(bottom)
            ins[1].default_value = bj.hexcol(top)
    return lights


# =============================================================================
# Cameras
# =============================================================================
def span_ndc(pts, yaw, pitch, dist, target, tan_h):
    """hand_feed_view.gd _span_ndc: the points' lowest and highest screen y in NDC (Godot coordinates)."""
    y, p = math.radians(yaw), math.radians(pitch)
    back = Vector((math.cos(p) * math.sin(y), math.sin(p), math.cos(p) * math.cos(y)))
    eye = target + back * dist
    right = Vector((0.0, 1.0, 0.0)).cross(back).normalized()
    up = back.cross(right)
    lo, hi = math.inf, -math.inf
    for q in pts:
        dv = q - eye
        depth = -dv.dot(back)
        s = dv.dot(up) / max(depth, 1e-4) / tan_h
        lo, hi = min(lo, s), max(hi, s)
    return lo, hi


def fit(pts, yaw, pitch, want, target_y):
    """hand_feed_view.gd counter_pose in closed form: the distance at which the points span `want` of the
    screen height, and the target height that centers them (before the region's frustum shift)."""
    tan_h = 18.0 / bj.CAM_LENS
    dist, target = 1.0, Vector((0.0, target_y, 0.0))
    for _ in range(32):
        lo, hi = span_ndc(pts, yaw, pitch, dist, target, tan_h)
        ext, mid = (hi - lo) * 0.5, (hi + lo) * 0.5
        target.y += mid * dist * tan_h / math.cos(math.radians(pitch))
        dist *= ext / want
    return dist, target


def ring(y, r, n=24):
    return [Vector((math.cos(2 * math.pi * i / n) * r, y, math.sin(2 * math.pi * i / n) * r)) for i in range(n)]


def jar_points(jar, lifted=0.0, with_lid=True):
    lid = jar["Jar_Lid_Loose"]
    bpy.context.view_layer.update()
    top = bj.JAR_H + lifted
    lid_r = bj.JAR_OUTER_R
    if with_lid:
        zs = [(lid.matrix_world @ Vector(c)).z for c in lid.bound_box]
        xs = [abs(c[0]) for c in lid.bound_box]
        top, lid_r = max(zs), max(xs)
    return ring(lifted, bj.JAR_OUTER_R) + ring(bj.JAR_H + lifted, bj.JAR_OUTER_R) + ring(top, lid_r)


def measure_pt(sc, cam, pts_godot, screen_h_pt):
    ys = []
    for q in pts_godot:
        v = world_to_camera_view(sc, cam, bpr.g2b(q.x, q.y, q.z))  # noqa: E501
        ys.append((1.0 - v.y) * screen_h_pt)
    return min(ys), max(ys)


def project_px(sc, cam, p_godot, w, h):
    v = world_to_camera_view(sc, cam, bpr.g2b(*p_godot))
    return int(round(v.x * w)), int(round((1.0 - v.y) * h))


def cam_home(cam, band):
    dist, shift = bpr.home_fit(SCREEN_PT[1], band[0], band[1])
    cam.data.shift_y = shift
    bkw.place_camera(cam, bj.HOME_YAW_DEG, bj.HOME_PITCH_DEG, dist, (0.0, bj.JAR_CENTER_Y, 0.0))
    return dict(yaw=bj.HOME_YAW_DEG, pitch=bj.HOME_PITCH_DEG, dist=dist, target=(0.0, bj.JAR_CENTER_Y, 0.0),
                shift_y=shift)


def cam_counter(cam, jar):
    top, bottom = COUNTER_REGION_PT
    region = (bottom - top) / SCREEN_PT[1]
    want = max(0.40 * region, 160.0 / SCREEN_PT[1])
    pts = ring(bpr.SCALE_TOP, bj.JAR_OUTER_R) + ring(bpr.SCALE_TOP + bj.JAR_H, bj.JAR_OUTER_R)
    for x in (-0.07, 0.07):
        for z in (-0.06, 0.06):
            pts += [Vector((x, 0.0, z)), Vector((x, bpr.SCALE_TOP, z))]
    dist, target = fit(pts, bpr.COUNTER_CAM[0], bpr.COUNTER_CAM[1], want, 0.10)
    shift = (top + bottom) * 0.5 / SCREEN_PT[1] - 0.5
    cam.data.shift_y = shift
    bkw.place_camera(cam, bpr.COUNTER_CAM[0], bpr.COUNTER_CAM[1], dist, tuple(target))
    return dict(yaw=bpr.COUNTER_CAM[0], pitch=bpr.COUNTER_CAM[1], dist=dist, target=tuple(target),
                shift_y=shift, want=want), pts


def cam_share(cam, jar):
    pts = jar_points(jar)
    dist, target = fit(pts, SHARE["yaw"], SHARE["pitch"], SHARE["jar_frac"], bj.JAR_CENTER_Y)
    shift = SHARE["center_from_top"] - 0.5
    cam.data.shift_y = shift
    bkw.place_camera(cam, SHARE["yaw"], SHARE["pitch"], dist, tuple(target))
    return dict(yaw=SHARE["yaw"], pitch=SHARE["pitch"], dist=dist, target=tuple(target), shift_y=shift), pts


def place_backdrop(bd, cam_info):
    y, p = math.radians(cam_info["yaw"]), math.radians(cam_info["pitch"])
    back = Vector((math.cos(p) * math.sin(y), math.sin(p), math.cos(p) * math.cos(y)))
    c = Vector(cam_info["target"]) - back * SHARE["backdrop_gap"]
    bd.location = bpr.g2b(c.x, c.y, c.z)
    far = Vector(cam_info["target"]) - back * 5.0
    bj.aim(bd, bpr.g2b(far.x, far.y, far.z))        # -Z away from the camera: the face (+Z) looks at it


# =============================================================================
# Render and checks
# =============================================================================
def render(sc, path, w, h, samples):
    sc.render.resolution_x, sc.render.resolution_y = w, h
    sc.render.resolution_percentage = 100
    sc.cycles.samples = samples
    sc.render.filepath = path
    t0 = time.time()
    bpy.ops.render.render(write_still=True)
    dt = time.time() - t0
    a = bpr.load_rgb(path)
    rs = bp.reserved_share(a)
    if rs > 0.0005:
        ys, xs = np.nonzero(reserved_mask(a))
        print("  RESERVED pixels %d in x %d to %d, y %d to %d" % (len(xs), xs.min(), xs.max(), ys.min(), ys.max()))
    print("RENDERED %s %dx%d in %.1f s (Mac estimate), %d KB, reserved hues %.3f%%"
          % (os.path.relpath(path, bj.REPO), w, h, dt, os.path.getsize(path) // 1024, 100 * rs))
    return a, dt, rs


def reserved_mask(a):
    """bp.reserved_share's test, per pixel."""
    mx, mn = a.max(axis=2), a.min(axis=2)
    sat = (mx - mn) / np.maximum(mx, 1e-6)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    with np.errstate(divide="ignore", invalid="ignore"):
        hue = np.where(mx == r, (60 * (g - b) / (mx - mn)) % 360, 0.0)
    return (mx == r) & (sat > 0.5) & ((hue < 25) | (hue > 330)) & (mx > 0.08)


def patch(a, x, y, r=10):
    h, w = a.shape[:2]
    x, y = min(max(x, r), w - r - 1), min(max(y, r), h - r - 1)
    return a[y - r:y + r + 1, x - r:x + r + 1].reshape(-1, 3).mean(0)


def calibrate_backdrop(sc, extra, hexc):
    """Find the emission color that comes out of AgX as the card color (a few 16 x 16 renders)."""
    hide = [o for o in sc.objects if o.type in ("MESH", "FONT", "CURVE") and o is not extra["backdrop"]]
    was = {o.name: o.hide_render for o in hide}
    for o in hide:
        o.hide_render = True
    den = sc.cycles.use_denoising
    sc.cycles.use_denoising = False
    target = srgb(hexc)
    e = to_lin(target)
    node = extra["bd_node"]
    img = sc.render.image_settings
    img.file_format = "PNG"
    path = os.path.join(SCRATCH, "calib.png")
    got = target
    for i in range(8):
        node.inputs["Color"].default_value = (float(e[0]), float(e[1]), float(e[2]), 1.0)
        sc.render.resolution_x = sc.render.resolution_y = 16
        sc.cycles.samples = 2
        sc.render.filepath = path
        bpy.ops.render.render(write_still=True)
        got = bpr.load_rgb(path).reshape(-1, 3).mean(0)
        err = np.abs(got - target).max() * 255.0
        if err < 1.5:
            break
        e = e * (to_lin(target) / np.maximum(to_lin(got), 1e-5)) ** 0.8
    img.file_format = "JPEG"
    img.quality = JPEG_Q
    sc.cycles.use_denoising = den
    for o in hide:
        o.hide_render = was[o.name]
    print("BACKDROP %s: emission (linear) %.4f %.4f %.4f -> renders %s (%d steps, max error %.1f/255)"
          % (hexc, e[0], e[1], e[2], hexof(got), i + 1, np.abs(got - target).max() * 255.0))
    return tuple(float(v) for v in e)


def set_visible(sc, jar, extra, frame):
    room = frame in ("home", "counter")
    for n in ("Kitchen_Wall_preview", "Kitchen_Cabinet_preview"):
        jar[n].hide_render = not room
    extra["counter"].hide_render = not room
    for o in extra["props"]:
        o.hide_render = frame != "counter"
    extra["slab"].hide_render = frame != "share"
    extra["backdrop"].hide_render = frame != "share"
    extra["rim2"].hide_render = frame != "share"


def jar_on_scale(jar, extra, on):
    lift = bpr.SCALE_TOP if on else 0.0
    for n, z in extra["base_z"].items():
        jar[n].location.z = z + lift
    lid = jar["Jar_Lid_Loose"]
    if on:
        lid.location = bpr.g2b(bpr.LID_FEED[0], bj.LID_SKIRT - bj.LID_SEAT_GAP, bpr.LID_FEED[1])
        lid.rotation_euler = (0.0, 0.0, 0.0)
    else:
        lid.location, lid.rotation_euler = extra["lid_home"][0].copy(), extra["lid_home"][1].copy()
    bpy.context.view_layer.update()


def sheet(rows, path):
    """Rows of plates scaled to one height, with a swatch strip on the left. Display values, JPEG."""
    H, gap, sw = 760, 8, 44
    tiles = []
    for paths, swatches in rows:
        row = []
        for p in paths:
            img = bpy.data.images.load(p, check_existing=False)
            w, h = img.size
            img.scale(max(1, int(round(w * H / h))), H)
            w2, h2 = img.size
            px = np.empty(w2 * h2 * 4, np.float32)
            img.pixels.foreach_get(px)
            row.append(px.reshape(h2, w2, 4)[::-1, :, :3].copy())
            bpy.data.images.remove(img)
        tiles.append((row, swatches))
    width = sw + gap + max(sum(t.shape[1] for t in r) + gap * (len(r) - 1) for r, _ in tiles) + 2 * gap
    height = len(tiles) * H + (len(tiles) + 1) * gap
    out = np.full((height, width, 3), 0.94, np.float32)
    for i, (row, swatches) in enumerate(tiles):
        y0 = gap + i * (H + gap)
        n = len(swatches)
        for j, hc in enumerate(swatches):
            a, b = y0 + j * H // n, y0 + (j + 1) * H // n
            out[a:b - 2, gap:gap + sw] = srgb(hc)
        x = sw + 2 * gap
        for t in row:
            out[y0:y0 + t.shape[0], x:x + t.shape[1]] = t
            x += t.shape[1] + gap
    img = bpy.data.images.new("p8_sheet", width, height, alpha=False, float_buffer=False)
    px = np.ones((height, width, 4), np.float32)
    px[..., :3] = out[::-1]
    img.pixels.foreach_set(px.ravel())
    img.filepath_raw = path
    img.file_format = "JPEG"
    try:
        img.save(filepath=path, quality=84)
    except TypeError:
        img.save()
    print("WROTE %s %dx%d, %d KB, reserved hues %.3f%%" % (os.path.relpath(path, bj.REPO), width, height,
                                                          os.path.getsize(path) // 1024, 100 * bp.reserved_share(out)))


def main():
    t0 = time.time()
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    samples = int(argv[argv.index("--samples") + 1]) if "--samples" in argv else 64
    dirs = argv[argv.index("--dirs") + 1].split(",") if "--dirs" in argv else list(DIRS)
    frames = argv[argv.index("--frames") + 1].split(",") if "--frames" in argv else ["home", "counter", "share"]
    if "--home-band" in argv:
        k, band = argv[argv.index("--home-band") + 1].split("=")
        DIRS[k]["band_pt"] = tuple(int(v) for v in band.split(","))
    os.makedirs(OUT, exist_ok=True)
    sc, cam, jar, extra = build_scene(samples)
    w, h = PLATE_PX
    report = []
    for key in dirs:
        d = DIRS[key]
        mats = mats_for(key, d)
        apply_direction(sc, jar, extra, d, mats)
        print("DIRECTION %s %s" % (key.upper(), d["name"]))
        if "home" in frames:
            set_visible(sc, jar, extra, "home")
            jar_on_scale(jar, extra, False)
            info = cam_home(cam, d["band_pt"])
            bpy.context.view_layer.update()
            lo, hi = measure_pt(sc, cam, jar_points(jar), SCREEN_PT[1])
            path = os.path.join(OUT, "dir_%s_home.jpg" % key)
            a, dt, rs = render(sc, path, w, h, samples)
            px, py = project_px(sc, cam, COUNTER_PATCH_G, w, h)
            c = patch(a, px, py)
            hue, sat = hue_sat(c)
            wc = patch(a, int(WALL_PATCH[0] * w), int(WALL_PATCH[1] * h))
            whue, wsat = hue_sat(wc)
            print("  HOME camera yaw %.1f pitch %.1f dist %.4f m target %s shift_y %.4f; jar spans y %.1f to %.1f pt "
                  "(band %d to %d); counter at (%d, %d) px %s hue %.1f sat %.2f; wall %s hue %.1f sat %.2f"
                  % (info["yaw"], info["pitch"], info["dist"], info["target"], info["shift_y"], lo, hi,
                     d["band_pt"][0], d["band_pt"][1], px, py, hexof(c), hue, sat, hexof(wc), whue, wsat))
            report.append((key, "home", dt, rs))
        if "counter" in frames:
            set_visible(sc, jar, extra, "counter")
            jar_on_scale(jar, extra, True)
            info, pts = cam_counter(cam, jar)
            bpy.context.view_layer.update()
            lo, hi = measure_pt(sc, cam, pts, SCREEN_PT[1])
            path = os.path.join(OUT, "dir_%s_counter.jpg" % key)
            a, dt, rs = render(sc, path, w, h, samples)
            print("  COUNTER camera yaw %.1f pitch %.1f dist %.4f m target (%.4f, %.4f, %.4f) shift_y %.4f; "
                  "jar on scale spans y %.1f to %.1f pt (region %d to %d, want %.3f of the height)"
                  % (info["yaw"], info["pitch"], info["dist"], *info["target"], info["shift_y"], lo, hi,
                     COUNTER_REGION_PT[0], COUNTER_REGION_PT[1], info["want"]))
            jar_on_scale(jar, extra, False)
            report.append((key, "counter", dt, rs))
        if "share" in frames:
            set_visible(sc, jar, extra, "share")
            jar_on_scale(jar, extra, False)
            info, pts = cam_share(cam, jar)
            place_backdrop(extra["backdrop"], info)
            extra["slab"].rotation_euler = (0.0, 0.0, math.radians(SHARE["yaw"]))   # its front faces the camera
            lights = {o.name: o for o in sc.objects if o.type == "LIGHT"}
            rim_e = lights["Rim"].data.energy
            lights["Rim"].data.energy = rim_e * SHARE["rim_mul"]
            lights["Rim_Share"].data.energy = rim_e * SHARE["rim2_mul"]
            calibrate_backdrop(sc, extra, d["card"])
            bpy.context.view_layer.update()
            sw, sh = SHARE_PX
            lo, hi = measure_pt(sc, cam, pts, sh)
            path = os.path.join(OUT, "dir_%s_share.jpg" % key)
            a, dt, rs = render(sc, path, sw, sh, samples)
            corner = patch(a, 30, 30)
            print("  SHARE camera yaw %.1f pitch %.1f dist %.4f m target (%.4f, %.4f, %.4f) shift_y %.4f "
                  "vertical FOV %.1f; jar spans y %.0f to %.0f px of %d (%.1f%%); backdrop renders %s; "
                  "lights key %.2f W, fill %.2f W, rim %.2f W, rim2 %.2f W at %s, top %.2f W"
                  % (info["yaw"], info["pitch"], info["dist"], *info["target"], info["shift_y"],
                     math.degrees(2 * math.atan(18.0 / bj.CAM_LENS)), lo, hi, sh, 100 * (hi - lo) / sh,
                     hexof(corner), lights["Key"].data.energy, lights["Fill"].data.energy,
                     lights["Rim"].data.energy, lights["Rim_Share"].data.energy, SHARE["rim2_pos"],
                     lights["Top"].data.energy))
            report.append((key, "share", dt, rs))
            for st in d.get("share_states", []):
                bj.apply_state(st, jar, extra["sv"], extra["lv"])
                bpy.context.view_layer.update()
                path = os.path.join(OUT, "dir_%s_share_%s.jpg" % (key, st))
                a, dt, rs = render(sc, path, sw, sh, samples)
                print("  SHARE %s: same camera, lights and backdrop" % st)
                report.append((key, "share_" + st, dt, rs))
                bj.apply_state("at_peak", jar, extra["sv"], extra["lv"])
            lights["Rim"].data.energy = rim_e
    if "--no-sheet" not in argv and all(os.path.exists(os.path.join(OUT, "dir_%s_%s.jpg" % (k, f)))
                                        for k in DIRS for f in ("home", "counter", "share")):
        rows = []
        for k, d in DIRS.items():
            rows.append(([os.path.join(OUT, "dir_%s_%s.jpg" % (k, f)) for f in ("home", "counter", "share")],
                         [d["tile"][0], d["grout"], d["wood"][0], d["band"], d["card"]]))
        sheet(rows, os.path.join(OUT, "dir_sheet.jpg"))
    worst = max((r[3] for r in report), default=0.0)
    print("SUMMARY %d renders, %.1f s of rendering, worst reserved-hue share %.3f%%, total %.1f s (Mac estimate)"
          % (len(report), sum(r[2] for r in report), 100 * worst, time.time() - t0))
    shutil.rmtree(SCRATCH, ignore_errors=True)


if __name__ == "__main__":
    main()
