"""The share card's slab (Phase 8 wave 2, art-direction.md §25.9.1): the little wooden board the jar stands on
in the share picture. T2's ShareCapture puts it under the jar in its own World3D (§25.4).

Headless, about 2 s:
    /Applications/Blender.app/Contents/MacOS/Blender -b -P art/blender/scripts/build_share_card.py

Writes:
    assets/3d/share_card.glb     node Card_Slab: one mesh, one surface, placeholder material M_Counter_Wood
    art/blender/share_card.blend

The slab is 0.20 x 0.028 x 0.14 m (x, y, z in Godot), its top face at y = 0 and centered on the origin, so it
goes in at the jar root with no offset. Its four top edges are rounded 5 mm in 4 segments, as the Blender plates
(render_p8_directions.build_slab). The vertical corners stay square. The node is untransformed: the card turns it
-18 degrees about +Y (extras card_yaw_deg) so its front faces the card camera.

Material: Godot draws it with the jar's own counter shader (world space, no UVs read), recolored to B's pale ash
(§25.4). UV0 is still planar per face in meters, as the jar's Counter, so a textured material would also work.
Godot axes in comments (+Y up, the front faces +Z). Blender: (x, -z, y).
"""

import math
import os
import sys

import bmesh
import bpy

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import build_jar as bj  # noqa: E402

REPO = bj.REPO
GLB_OUT = os.path.join(REPO, "assets", "3d", "share_card.glb")
BLEND_OUT = os.path.join(REPO, "art", "blender", "share_card.blend")

SLAB_W, SLAB_D, SLAB_T = 0.20, 0.14, 0.028   # Godot x, z, y (m)
BEVEL_M, BEVEL_SEG = 0.005, 4
SHARP_DEG = 40.0          # the bevel's steps are 22.5 degrees (smooth); the box's own corners are 90 (sharp)
CARD_YAW_DEG = -18.0      # applied by the card at runtime, never baked
PALE_ASH = ("#D9C8A8", "#C4AF8C")   # B's counter wood (§25.4), what the card's shader is given


def build_slab(coll):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        v.co.x *= SLAB_W
        v.co.y *= SLAB_D
        v.co.z = 0.0 if v.co.z > 0 else -SLAB_T
    top = [e for e in bm.edges if all(abs(v.co.z) < 1e-6 for v in e.verts)]
    bmesh.ops.bevel(bm, geom=top, offset=BEVEL_M, segments=BEVEL_SEG, profile=0.5, affect="EDGES",
                    clamp_overlap=True)
    bm.normal_update()
    uv = bm.loops.layers.uv.new("UVMap")
    for f in bm.faces:
        n = f.normal
        for loop in f.loops:
            co = loop.vert.co
            if abs(n.z) >= max(abs(n.x), abs(n.y)):
                loop[uv].uv = (co.x, co.y)
            elif abs(n.y) >= abs(n.x):
                loop[uv].uv = (co.x, co.z)
            else:
                loop[uv].uv = (co.y, co.z)
    m, t = bj.new_mat("M_Counter_Wood")
    t.out(t.principled(Base_Color=bj.hexcol(PALE_ASH[0]), Roughness=0.5).outputs[0])
    ob = bj.make_object("Card_Slab", bm, coll, sharp_angle=SHARP_DEG, mats=(m,))
    # Face-area weighted normals: the big flat top and sides stay flat right to their edges, and the 5 mm
    # round turns smoothly between them (plain smooth shading tilted the whole top toward its corners).
    wn = ob.modifiers.new("WeightedNormal", "WEIGHTED_NORMAL")
    wn.mode = "FACE_AREA"
    wn.keep_sharp = True
    bpy.context.view_layer.objects.active = ob
    bpy.ops.object.modifier_apply(modifier=wn.name)
    ob["size_m"] = [SLAB_W, SLAB_T, SLAB_D]
    ob["top_y_m"] = 0.0
    ob["bevel_m"] = BEVEL_M
    ob["card_yaw_deg"] = CARD_YAW_DEG
    ob["wood_light_dark"] = list(PALE_ASH)
    return ob


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    sc.unit_settings.system = "METRIC"
    coll = bpy.data.collections.new("ShareCard")
    sc.collection.children.link(coll)
    slab = build_slab(coll)
    for o in sc.objects:
        o.select_set(False)
    slab.select_set(True)
    bpy.context.view_layer.objects.active = slab
    bpy.ops.export_scene.gltf(
        filepath=GLB_OUT, export_format="GLB", use_selection=True, export_apply=False, export_yup=True,
        export_extras=True, export_cameras=False, export_lights=False, export_animations=False,
        export_texcoords=True, export_normals=True, export_tangents=False, export_materials="EXPORT",
        export_image_format="NONE")
    bpy.ops.wm.save_as_mainfile(filepath=BLEND_OUT, compress=True)
    tris = sum(len(p.vertices) - 2 for p in slab.data.polygons)
    print("EXPORTED %s %d bytes, Card_Slab %d verts, %d tris, %.3f x %.3f x %.3f m, top at y 0"
          % (os.path.relpath(GLB_OUT, REPO), os.path.getsize(GLB_OUT), len(slab.data.vertices), tris,
             SLAB_W, SLAB_T, SLAB_D))
    print("WROTE %s" % os.path.relpath(BLEND_OUT, REPO))


if __name__ == "__main__":
    main()
