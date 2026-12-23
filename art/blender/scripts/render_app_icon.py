"""App icon and launch screen fill (Phase 5, art-direction §23).

Run from the repo root:
    /Applications/Blender.app/Contents/MacOS/Blender -b -P art/blender/scripts/render_app_icon.py
Options (after a bare "--"):
    --samples N      Cycles samples (default ICON_SAMPLES)
    --size N         render size in px (default 1024). Use with --out for quick look tests
    --out PATH       write the render to PATH instead of the master, and skip the sheets
    --sheet-only     no render: rebuild the fill and both check sheets from the current master

Writes:
    assets/icons/app/app_icon_1024.png   the master. 1024 x 1024, 8-bit RGB, no alpha, square
                                         corners (iOS masks them). Godot's iOS export resizes it to
                                         every slot with Lanczos (application/icon_interpolation=4)
    assets/icons/app/launch_fill.png     the launch screen fill: one flat LAUNCH_BG color
    art/previews/app_icon_check.png      the master at 1024, then 180, 120, 80, 60 and 40 px with the
                                         iOS corner mask on a light and a dark wallpaper, plus 60 and
                                         40 px magnified 4x
    art/previews/launch_check.png        launch fill next to direction B's day and night first frames

The scene is the game's jar (build_jar.py) with the runtime-mask starter at `at_peak`
(render_starter_reference.py, the same masks and math as the Godot shader), so the icon shows what
the game draws. The icon's own changes are the camera and lens, a slightly warmer key on the jar,
less key (in daylight) on the wall, a stronger rim and softened grout. All are parameters below.
assets/icons/app/ has a .gdignore: these files are read by the exporter, never shipped as textures.
The sheets need ImageMagick (`magick`), like the icon sheet in §11. Never touches the GLB, the
.blend or any other preview.
"""

import math
import os
import shutil
import subprocess
import sys
import tempfile
import time

import bpy

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import build_jar as bj  # noqa: E402
import bake_kitchen_set as bks  # noqa: E402
import render_starter_reference as rs  # noqa: E402

# =============================================================================
# PARAMETERS
# =============================================================================
ICON_SIZE = 1024
ICON_SAMPLES = 256
STATE = "at_peak"              # the most alive moment: tallest, domed, big pockets at the glass
STARTER_TINT = "#F5EBD6"       # white_bread, the signed-off value (§2.1)

# Camera: a telephoto from a little above the counter. The low pitch puts the sage wall, not the
# pale counter, behind the starter's top, so the cream reads against a darker field at 40 px. The
# long lens blurs the wall more than a short one at the same framing and the same jar sharpness.
ICON_LENS = 135.0              # mm on a 36 mm square sensor: vertical FOV 15.2 degrees
ICON_PITCH_DEG = 4.0           # down. Shows a sliver of the lid top and the starter's top
ICON_DIST = 0.93               # m from the target: jar and lid fill about 82% of the height
ICON_TARGET_Z = 0.098          # m, the middle of glass + lid (0 to 0.196 m)
ICON_FSTOP = 2.8               # jar crisp front to back (knob blur about 3 px), wall soft
RIM_GAIN = 1.7                 # stronger glass edge on the shadow side, so the outline holds small
WALL_KEY_GAIN = 0.45           # share of the key light the wall gets (a photographer's flag, by light linking)
COUNTER_KEY_GAIN = 1.0         # same for the counter. The jar always gets the whole key
ICON_KEY_COLOR = "#FFE4CA"     # the key on the jar: a little warmer than the preview key #FFEAD6 (§3)
WALL_KEY_COLOR = "#E8F0EC"     # the key's copy on the wall: daylight, so the tiles stay sage, not khaki
WORLD_GAIN = 1.0               # times the preview world strength
GROUT_SOFTEN = 0.75            # 0 = grout as authored, 1 = grout the tile color. Blur alone can't
                               # hide the grid at icon scale without softening the jar too

# Launch screen (§23.3, B since Phase 8, art-direction 25.8.7): the mean color of direction B's day first frame,
# the re-baked cobalt kitchen in Godot with B's HUD plates laid in (#B4B4B2), checked against ux's B home mockup
# (#ADB3B7). The 6D oat value was #C2B79E. Flat, no logo, no text. Ink #13213A on it is 7.70:1.
LAUNCH_BG = "#B1B4B5"
LAUNCH_FILL_PX = 64

# Check sheet
SHEET_SIZES = (180, 120, 80, 60, 40)
IOS_CORNER = 0.2237            # rounded-rect stand-in for the iOS mask (radius / size)
SHEET_BG = "#FBF6EC"           # UI surface
INK = "#33241A"
WALL_LIGHT = ("#EEF1F4", "#D5DEE6")
WALL_DARK = ("#22252C", "#0C0E12")

ICON_DIR = os.path.join(bj.REPO, "assets", "icons", "app")
MASTER = os.path.join(ICON_DIR, "app_icon_1024.png")
LAUNCH_FILL = os.path.join(ICON_DIR, "launch_fill.png")
SHEET = os.path.join(bj.REPO, "art", "previews", "app_icon_check.png")
LAUNCH_SHEET = os.path.join(bj.REPO, "art", "previews", "launch_check.png")
# Direction B's kitchen in Godot (3D only, no HUD yet), from art/godot/kitchen_b_capture.gd. Mac estimate.
FIRST_FRAMES = (("B day, 3D", os.path.join(bj.REPO, "art", "previews", "p8", "kitchen_b_home_day.jpg")),
                ("B night, 3D", os.path.join(bj.REPO, "art", "previews", "p8", "kitchen_b_home_night.jpg")))
FONT = os.path.join(bj.REPO, "assets", "fonts", "figtree", "Figtree-Variable.ttf")


def parse_args():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    opts = {"samples": ICON_SAMPLES, "size": ICON_SIZE, "out": None, "sheet_only": False}
    i = 0
    while i < len(argv):
        a = argv[i]
        if a == "--samples":
            i += 1
            opts["samples"] = int(argv[i])
        elif a == "--size":
            i += 1
            opts["size"] = int(argv[i])
        elif a == "--out":
            i += 1
            opts["out"] = os.path.abspath(argv[i])
        elif a == "--sheet-only":
            opts["sheet_only"] = True
        i += 1
    return opts


# =============================================================================
# RENDER
# =============================================================================
def _link(name, objects, state):
    c = bpy.data.collections.new(name)
    for ob in objects:
        c.objects.link(ob)
    for i in range(len(c.collection_objects)):
        c.collection_objects[i].light_linking.link_state = state
    return c


def flag_key(coll, groups):
    """A photographer's flag, by light linking. The jar keeps the whole key; each group in
    `groups` ({name: (objects, gain, hex color)}) gets its own copy of the key at `gain`. A darker
    set behind the jar is what makes the cream and the glass edge read at 40 px."""
    key = bpy.data.objects["Key"]
    groups = {n: g for n, g in groups.items() if abs(g[1] - 1.0) > 1e-6 or g[2] != ICON_KEY_COLOR}
    if not groups:
        return
    flagged = [ob for objects, _gain, _col in groups.values() for ob in objects]
    key.light_linking.receiver_collection = _link("Icon_Key_Jar", flagged, "EXCLUDE")
    for name, (objects, gain, color) in groups.items():
        k = key.copy()
        k.data = key.data.copy()
        k.name = k.data.name = "Key_" + name
        k.data.energy = key.data.energy * gain
        k.data.color = bj.hexcol(color)[:3]
        coll.objects.link(k)
        k.light_linking.receiver_collection = _link("Icon_Key_" + name, objects, "INCLUDE")


def soften_grout(wall):
    """Pull the grout toward the tile color, so the wall reads as one soft sage field at 40 px."""
    if GROUT_SOFTEN <= 0.0:
        return
    for slot in wall.material_slots:
        for n in slot.material.node_tree.nodes:
            if n.bl_idname == "ShaderNodeTexBrick":
                a, b = n.inputs["Color1"].default_value, n.inputs["Color2"].default_value
                g = n.inputs["Mortar"].default_value
                tile = [(a[i] + b[i]) * 0.5 for i in range(3)]
                n.inputs["Mortar"].default_value = tuple(g[i] + (tile[i] - g[i]) * GROUT_SOFTEN
                                                         for i in range(3)) + (1.0,)


def render_icon(path, size, samples):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    sc.unit_settings.system = "METRIC"
    coll = bpy.data.collections.new("Scene_Icon")
    sc.collection.children.link(coll)

    m_starter, sv = rs.mat_starter_masked(rs.load_mask(rs.SIDE_MASK),
                                          rs.load_mask("starter_top_pits.png"))
    m_liner, lv = rs.mat_liner_masked(rs.load_mask("starter_liner_streaks.png"))
    objs = {
        "Jar_Glass": bj.build_glass(coll, (bj.mat_glass("M_Glass"), bj.mat_glass("M_Glass_Inner"))),
        "Starter_Body": bj.build_starter(coll, (m_starter,)),
        "Starter_Liner": bj.build_liner(coll, (m_liner,)),
        "Jar_Lid_Loose": bj.build_lid_loose(coll, (bj.mat_lid_wood(),)),
        # The signed-off icon (art-direction 23) keeps its sage band; a B icon is an open decision (25.9.1).
        "Rubber_Band": bj.build_band(coll, (bj.mat_simple("M_Rubber_Band", bj.C["band_sage"], 0.55, subsurf=0.1),)),
        "Counter": bj.build_counter(coll, (bj.mat_counter(),)),
    }
    bj.add_starter_shape_modifier(objs["Starter_Body"], bj.mat_mold_fuzz())
    objs.update(bj.build_wall_preview(coll))
    soften_grout(objs["Kitchen_Wall_preview"])
    bj.setup_world()
    bj.setup_lights_camera(coll)
    bpy.data.objects["Rim"].data.energy *= RIM_GAIN
    bpy.data.objects["Key"].data.color = bj.hexcol(ICON_KEY_COLOR)[:3]
    for n in sc.world.node_tree.nodes:
        if n.bl_idname == "ShaderNodeBackground":
            n.inputs["Strength"].default_value *= WORLD_GAIN
    flag_key(coll, {"Wall": ([objs["Kitchen_Wall_preview"], objs["Kitchen_Cabinet_preview"]],
                             WALL_KEY_GAIN, WALL_KEY_COLOR),
                    "Counter": ([objs["Counter"]], COUNTER_KEY_GAIN, ICON_KEY_COLOR)})
    bj.setup_render(samples, 100)
    sc.render.resolution_x = sc.render.resolution_y = size
    sc.render.image_settings.color_depth = "8"

    level = rs.apply_state(STATE, objs, sv, lv)
    sv["base_color"].outputs[0].default_value = bj.hexcol(STARTER_TINT)

    p = math.radians(ICON_PITCH_DEG)
    tgt = (0.0, 0.0, ICON_TARGET_Z)
    loc = (0.0, -ICON_DIST * math.cos(p), ICON_TARGET_Z + ICON_DIST * math.sin(p))
    focus = (0.0, -bj.JAR_OUTER_R * 0.3, bj.BASE_T + level * 0.8)
    cam, _fo = rs.make_camera("IconCam", loc, tgt, ICON_LENS, ICON_FSTOP, focus)
    sc.camera = cam

    os.makedirs(os.path.dirname(path), exist_ok=True)
    sc.render.filepath = path
    t1 = time.time()
    bpy.ops.render.render(write_still=True)
    print("RENDERED %s (%d px, %d samples) in %.1fs" % (path, size, samples, time.time() - t1))


def write_launch_fill():
    import numpy as np
    h = LAUNCH_BG.lstrip("#")
    rgb = np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], dtype=np.uint8)
    bks._png(LAUNCH_FILL, np.tile(rgb, (LAUNCH_FILL_PX, LAUNCH_FILL_PX, 1)), 2)
    print("WROTE %s (%d px, %s)" % (os.path.relpath(LAUNCH_FILL, bj.REPO), LAUNCH_FILL_PX, LAUNCH_BG))


# =============================================================================
# CHECK SHEETS (ImageMagick)
# =============================================================================
def magick(*args):
    subprocess.run([shutil.which("magick") or "magick", *[str(a) for a in args]], check=True)


def masked(src, size, out):
    """Lanczos resize (as Godot's export) and the iOS corner mask."""
    r = round(IOS_CORNER * size, 2)
    magick(src, "-filter", "Lanczos", "-resize", "%dx%d" % (size, size), "-alpha", "set",
           "(", "-size", "%dx%d" % (size, size), "xc:none", "-fill", "white",
           "-draw", "roundrectangle 0,0,%d,%d,%s,%s" % (size - 1, size - 1, r, r), ")",
           "-compose", "DstIn", "-composite", out)


def build_sheet(master):
    tmp = tempfile.mkdtemp(prefix="app_icon_")
    for s in SHEET_SIZES:
        masked(master, s, os.path.join(tmp, "m%d.png" % s))

    pad, pw, ph = 32, 940, 330
    W = pad + 1024 + pad + pw + pad
    H = pad + 44 + 1024 + pad
    x_r = pad + 1024 + pad
    y0 = pad + 44

    cmd = ["-size", "%dx%d" % (W, H), "xc:%s" % SHEET_BG]
    # The master at 1:1 with the iOS mask outline.
    r = round(IOS_CORNER * 1024, 1)
    cmd += [master, "-geometry", "+%d+%d" % (pad, y0), "-composite",
            "-fill", "none", "-stroke", "#FFFFFFB0", "-strokewidth", "3",
            "-draw", "roundrectangle %d,%d,%d,%d,%s,%s" % (pad, y0, pad + 1023, y0 + 1023, r, r),
            "-stroke", "none"]
    cmd += ["-font", FONT, "-pointsize", 24, "-fill", INK,
            "-annotate", "+%d+%d" % (pad, pad + 26), "Master, 1024 px. The white line is where iOS masks the corners"]

    def wallpaper(y, cols, label, label_col):
        out = os.path.join(tmp, "wall_%d.png" % y)
        icons = []
        x = 48
        for s in SHEET_SIZES:
            icons += [os.path.join(tmp, "m%d.png" % s), "-geometry", "+%d+%d" % (x, 60 + (180 - s) // 2), "-composite"]
            icons += ["-font", FONT, "-pointsize", 20, "-fill", label_col,
                      "-annotate", "+%d+%d" % (x + s // 2 - 22, 60 + 180 + 40), "%d px" % s]
            x += s + 64
        magick("-size", "%dx%d" % (pw, ph), "gradient:%s-%s" % cols, *icons,
               "-font", FONT, "-pointsize", 22, "-fill", label_col, "-annotate", "+24+36", label, out)
        return [out, "-geometry", "+%d+%d" % (x_r, y), "-composite"]

    cmd += wallpaper(y0, WALL_LIGHT, "Light wallpaper (Lanczos resize, as the export)", INK)
    cmd += wallpaper(y0 + ph + pad, WALL_DARK, "Dark wallpaper", "#E8E2D8")

    # 60 and 40 px magnified 4x, nearest neighbor: what each pixel carries.
    yz = y0 + 2 * (ph + pad)
    zoom = os.path.join(tmp, "zoom.png")
    z60, z40 = os.path.join(tmp, "z60.png"), os.path.join(tmp, "z40.png")
    magick(os.path.join(tmp, "m60.png"), "-filter", "point", "-resize", "400%", z60)
    magick(os.path.join(tmp, "m40.png"), "-filter", "point", "-resize", "400%", z40)
    zh = H - pad - yz
    zy = (zh - 240 + 24) // 2
    magick("-size", "%dx%d" % (pw, zh), "xc:#E9E1D3",
           z60, "-geometry", "+48+%d" % zy, "-composite",
           z40, "-geometry", "+%d+%d" % (48 + 240 + 64, zy + 40), "-composite",
           "-font", FONT, "-pointsize", 22, "-fill", INK, "-annotate", "+24+36",
           "60 px and 40 px, magnified 4x (nearest neighbor)", zoom)
    cmd += [zoom, "-geometry", "+%d+%d" % (x_r, yz), "-composite"]
    magick(*cmd, "-alpha", "off", SHEET)
    shutil.rmtree(tmp, ignore_errors=True)
    print("WROTE %s %dx%d" % (os.path.relpath(SHEET, bj.REPO), W, H))


def build_launch_sheet(master):
    """Icon, then the launch fill, then the day and night first frames, at phone proportions."""
    tmp = tempfile.mkdtemp(prefix="launch_")
    pw, ph, pad = 390, 844, 32
    frames = [("Launch screen, %s" % LAUNCH_BG, None)] + [f for f in FIRST_FRAMES if os.path.exists(f[1])]
    W = pad + 180 + pad + len(frames) * (pw + pad)
    H = pad + 44 + ph + pad
    icon = os.path.join(tmp, "m180.png")
    masked(master, 180, icon)
    cmd = ["-size", "%dx%d" % (W, H), "xc:%s" % SHEET_BG,
           icon, "-geometry", "+%d+%d" % (pad, pad + 44), "-composite",
           "-font", FONT, "-pointsize", 22, "-fill", INK, "-annotate", "+%d+%d" % (pad, pad + 26), "Icon"]
    x = pad + 180 + pad
    for label, path in frames:
        cell = os.path.join(tmp, "cell_%d.png" % x)
        if path is None:
            magick("-size", "%dx%d" % (pw, ph), "xc:%s" % LAUNCH_BG, cell)
        else:
            magick(path, "-resize", "%dx%d!" % (pw, ph), cell)
        cmd += [cell, "-geometry", "+%d+%d" % (x, pad + 44), "-composite",
                "-font", FONT, "-pointsize", 22, "-fill", INK, "-annotate", "+%d+%d" % (x, pad + 26), label]
        x += pw + pad
    magick(*cmd, "-alpha", "off", LAUNCH_SHEET)
    shutil.rmtree(tmp, ignore_errors=True)
    print("WROTE %s %dx%d" % (os.path.relpath(LAUNCH_SHEET, bj.REPO), W, H))


def main():
    t0 = time.time()
    opts = parse_args()
    if opts["out"]:
        render_icon(opts["out"], opts["size"], opts["samples"])
        print("DONE in %.1fs" % (time.time() - t0))
        return
    if not opts["sheet_only"]:
        render_icon(MASTER, opts["size"], opts["samples"])
    write_launch_fill()
    build_sheet(MASTER)
    build_launch_sheet(MASTER)
    print("DONE in %.1fs" % (time.time() - t0))


if __name__ == "__main__":
    main()
