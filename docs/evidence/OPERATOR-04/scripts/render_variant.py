"""OPERATOR-04 light EEVEE preview renders of the ECHO variant.

Same world, lights, cameras, resolution and samples as OPERATOR-03 render_echo.py so
original and variant are comparable frame-for-frame.
"""
from __future__ import annotations

import math
from pathlib import Path

import bpy
from mathutils import Vector

SRC_ROOT = Path(r"C:\Users\user\Desktop\VANTA_FRONT_AGENT_PACK\local-work\art-sources")
OUT = SRC_ROOT / "OPERATOR-04_ECHO_VARIANT"
BLEND = OUT / "candidate" / "ECHO_variant_cream_black.blend"
RENDER = OUT / "renders"

bpy.ops.wm.open_mainfile(filepath=str(BLEND))
arm = bpy.data.objects["Bip01"]
scene = bpy.context.scene

scene.render.engine = "BLENDER_EEVEE"
scene.render.image_settings.file_format = "PNG"
scene.render.film_transparent = False
scene.render.fps = 30
world = bpy.data.worlds.new("ReviewWorld")
scene.world = world
world.use_nodes = True
bg = world.node_tree.nodes["Background"]
bg.inputs["Color"].default_value = (0.08, 0.085, 0.09, 1.0)
bg.inputs["Strength"].default_value = 0.6
bpy.ops.mesh.primitive_plane_add(size=8.0, location=(0.0, 0.0, 0.0))
ground = bpy.context.active_object
ground.name = "ReviewGround"
gmat = bpy.data.materials.new("ReviewGroundMat")
gmat.use_nodes = True
gmat.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.18, 0.18, 0.19, 1.0)
gmat.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 0.85
ground.data.materials.append(gmat)
sun = bpy.data.lights.new("Key", "SUN")
sun.energy = 3.2
sun_obj = bpy.data.objects.new("Key", sun)
scene.collection.objects.link(sun_obj)
sun_obj.rotation_euler = (math.radians(48), math.radians(12), math.radians(35))
fill = bpy.data.lights.new("Fill", "AREA")
fill.energy = 180
fill.size = 3.0
fill_obj = bpy.data.objects.new("Fill", fill)
scene.collection.objects.link(fill_obj)
fill_obj.location = (-1.8, -1.6, 2.2)
rim = bpy.data.lights.new("Rim", "AREA")
rim.energy = 120
rim.size = 2.0
rim_obj = bpy.data.objects.new("Rim", rim)
scene.collection.objects.link(rim_obj)
rim_obj.location = (1.4, 1.8, 2.0)


def make_cam(name, loc, target, lens=50):
    cam_data = bpy.data.cameras.new(name)
    cam = bpy.data.objects.new(name, cam_data)
    scene.collection.objects.link(cam)
    cam.location = loc
    direction = Vector(target) - cam.location
    cam.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()
    cam_data.lens = lens
    return cam


TARGET = (0.0, 0.0, 0.95)
cams = {
    "front": make_cam("CamFront", (0.0, -3.15, 1.05), TARGET),
    "tq": make_cam("CamTQ", (1.85, -2.55, 1.15), TARGET),
    "bust": make_cam("CamBust", (0.0, -1.35, 1.72), (0.0, 0.0, 1.72)),
    "bust_tq": make_cam("CamBustTQ", (0.85, -1.20, 1.74), (0.0, 0.0, 1.72)),
}


def render(cam_key, path, w, h, action_name=None, frame=0):
    if action_name is None:
        if arm.animation_data:
            arm.animation_data.action = None
        for pb in arm.pose.bones:
            pb.matrix_basis.identity()
        arm.location = (0.0, 0.0, 0.8952)
    else:
        act = bpy.data.actions[action_name]
        if arm.animation_data is None:
            arm.animation_data_create()
        arm.animation_data.action = act
        if hasattr(arm.animation_data, "action_slot") and getattr(act, "slots", None):
            try:
                arm.animation_data.action_slot = act.slots[0]
            except Exception as exc:
                print("SLOT_ERR", exc, flush=True)
    scene.frame_set(frame)
    bpy.context.view_layer.update()
    scene.camera = cams[cam_key]
    scene.render.resolution_x = w
    scene.render.resolution_y = h
    scene.render.resolution_percentage = 100
    scene.render.filepath = str(path)
    bpy.ops.render.render(write_still=True)
    print("RENDER", path.name, flush=True)


RENDER.mkdir(parents=True, exist_ok=True)
render("front", RENDER / "VARIANT_rest_front.png", 640, 960)
render("tq", RENDER / "VARIANT_rest_threequarter.png", 640, 960)
render("front", RENDER / "VARIANT_idle_front.png", 640, 960, "ECHO_Idle", 0)
render("tq", RENDER / "VARIANT_idle_threequarter.png", 640, 960, "ECHO_Idle", 0)
render("tq", RENDER / "VARIANT_idle_frame43.png", 640, 960, "ECHO_Idle", 43)
render("tq", RENDER / "VARIANT_walk_frame16.png", 640, 960, "ECHO_Walk", 16)
render("tq", RENDER / "VARIANT_walk_frame31.png", 640, 960, "ECHO_Walk", 31)
render("bust", RENDER / "VARIANT_bust_front.png", 560, 560, "ECHO_Idle", 0)
render("bust_tq", RENDER / "VARIANT_bust_threequarter.png", 560, 560, "ECHO_Idle", 0)
# small tiles for the comparison contact sheet
for tag, action_name, frame in (
    ("sheet_idle_00", "ECHO_Idle", 0),
    ("sheet_idle_43", "ECHO_Idle", 43),
    ("sheet_walk_16", "ECHO_Walk", 16),
):
    render("tq", RENDER / f"{tag}.png", 384, 576, action_name, frame)
print("RENDER_DONE", flush=True)
