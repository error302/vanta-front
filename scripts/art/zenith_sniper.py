"""Build, export and render the original ZENITH marksman rifle.

Runs inside Blender (headless is fine):
    blender --background --factory-startup --python scripts/art/zenith_sniper.py

Outputs into assets/art/weapons/zenith/:
  zenith.blend          editable source
  zenith.glb            game-ready mesh export
  zenith_side.png       orthographic side view
  zenith_threequarter.png
  zenith_top.png

The rifle is fictional VANTA FRONT game art built from primitives. No real
weapon measurements or blueprints are used.
"""

import math
import os

import bpy
from mathutils import Vector

ROOT = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.abspath(os.path.join(ROOT, "..", "..", "assets", "art", "weapons", "zenith"))
os.makedirs(OUT, exist_ok=True)

# ---------------------------------------------------------------- scene reset
bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)
for group in (bpy.data.meshes, bpy.data.materials, bpy.data.cameras, bpy.data.lights):
    for block in list(group):
        if block.users == 0:
            group.remove(block)

scene = bpy.context.scene
collection = bpy.data.collections.new("ZENITH")
scene.collection.children.link(collection)


def move_to_collection(obj):
    for coll in list(obj.users_collection):
        coll.objects.unlink(obj)
    collection.objects.link(obj)


def material(name, color, metallic=0.0, roughness=0.5, emission=None, strength=0.0, alpha=1.0):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*color, 1.0)
    bsdf.inputs["Metallic"].default_value = metallic
    bsdf.inputs["Roughness"].default_value = roughness
    if alpha < 1.0:
        bsdf.inputs["Alpha"].default_value = alpha
        mat.blend_method = "BLEND"
    if emission:
        bsdf.inputs["Emission Color"].default_value = (*emission, 1.0)
        bsdf.inputs["Emission Strength"].default_value = strength
    return mat


GRAPHITE = material("Zenith_Graphite", (0.055, 0.07, 0.09), 0.75, 0.42)
DARK = material("Zenith_Dark", (0.02, 0.025, 0.032), 0.35, 0.55)
STEEL = material("Zenith_Steel", (0.23, 0.27, 0.32), 0.95, 0.3)
POLYMER = material("Zenith_Polymer", (0.04, 0.045, 0.055), 0.05, 0.75)
ACCENT = material("Zenith_Accent", (0.02, 0.5, 0.58), 0.1, 0.4, (0.05, 0.85, 1.0), 2.5)
AMBER = material("Zenith_Amber", (0.9, 0.45, 0.08), 0.1, 0.4, (1.0, 0.55, 0.1), 1.5)
LENS = material("Zenith_Lens", (0.03, 0.18, 0.22), 0.2, 0.1, (0.1, 0.9, 1.0), 1.2)


def box(name, size, loc, mat, rot=(0, 0, 0), bevel=0.012):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc, rotation=rot)
    obj = bpy.context.object
    obj.name = name
    obj.scale = size
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    if bevel > 0:
        mod = obj.modifiers.new("Bevel", "BEVEL")
        mod.width = bevel
        mod.segments = 2
    obj.data.materials.append(mat)
    move_to_collection(obj)
    return obj


def cyl(name, radius, depth, loc, mat, rot=(0, math.pi / 2, 0), vertices=24, bevel=0.0):
    bpy.ops.mesh.primitive_cylinder_add(
        vertices=vertices, radius=radius, depth=depth, location=loc, rotation=rot
    )
    obj = bpy.context.object
    obj.name = name
    for poly in obj.data.polygons:
        poly.use_smooth = True
    if bevel > 0:
        mod = obj.modifiers.new("Bevel", "BEVEL")
        mod.width = bevel
        mod.segments = 2
    obj.data.materials.append(mat)
    move_to_collection(obj)
    return obj


# ------------------------------------------------------------------ receiver
box("Receiver", (1.15, 0.26, 0.3), (0.0, 0.0, 0.06), GRAPHITE, bevel=0.015)
box("Receiver_Lower", (0.86, 0.22, 0.18), (0.08, 0.0, -0.12), DARK, bevel=0.012)
box("Top_Rail", (1.0, 0.12, 0.045), (0.0, 0.0, 0.23), STEEL, bevel=0.006)
for i in range(9):
    box("Rail_Tooth_%d" % i, (0.05, 0.14, 0.022), (-0.4 + i * 0.1, 0.0, 0.262), DARK, bevel=0.003)

# -------------------------------------------------------------------- barrel
cyl("Barrel_Shroud", 0.105, 0.82, (-0.95, 0.0, 0.05), DARK, bevel=0.008)
for i in range(6):
    angle = i * math.pi / 3
    box(
        "Shroud_Vent_%d" % i,
        (0.5, 0.018, 0.04),
        (-0.95, math.cos(angle) * 0.107, 0.05 + math.sin(angle) * 0.107),
        STEEL,
        rot=(angle, 0, 0),
        bevel=0.002,
    )
cyl("Barrel", 0.045, 1.5, (-1.55, 0.0, 0.05), STEEL)
for i in range(6):
    angle = i * math.pi / 3
    cyl(
        "Flute_%d" % i,
        0.012,
        1.1,
        (-1.55, math.cos(angle) * 0.048, 0.05 + math.sin(angle) * 0.048),
        GRAPHITE,
        vertices=8,
    )
cyl("Muzzle_Brake", 0.075, 0.24, (-2.34, 0.0, 0.05), DARK, bevel=0.006)
for i in range(3):
    box("Brake_Port_%d" % i, (0.05, 0.17, 0.016), (-2.3 - i * 0.06, 0.0, 0.05), STEEL, bevel=0.002)
box("Front_Sight", (0.04, 0.05, 0.11), (-2.18, 0.0, 0.15), STEEL, bevel=0.003)

# --------------------------------------------------------------------- bipod
for side in (-1, 1):
    box(
        "Bipod_Leg_%s" % side,
        (0.035, 0.035, 0.5),
        (-1.12, side * 0.12, -0.2),
        STEEL,
        rot=(side * 0.28, 0, 0),
        bevel=0.004,
    )
    box("Bipod_Foot_%s" % side, (0.09, 0.05, 0.035), (-1.12, side * 0.19, -0.44), DARK, bevel=0.004)
box("Bipod_Mount", (0.1, 0.1, 0.06), (-1.12, 0.0, 0.0), GRAPHITE, bevel=0.006)

# --------------------------------------------------------------------- optic
box("Optic_Base", (0.7, 0.11, 0.06), (-0.06, 0.0, 0.3), DARK, bevel=0.005)
for x in (-0.34, 0.22):
    box("Optic_Ring_%s" % x, (0.06, 0.17, 0.15), (x, 0.0, 0.38), STEEL, bevel=0.005)
cyl("Scope_Tube", 0.075, 0.86, (-0.06, 0.0, 0.4), GRAPHITE)
cyl("Scope_Bell", 0.1, 0.16, (-0.52, 0.0, 0.4), DARK, bevel=0.006)
cyl("Scope_Lens", 0.082, 0.02, (-0.6, 0.0, 0.4), LENS)
cyl("Scope_Eyepiece", 0.082, 0.14, (0.41, 0.0, 0.4), DARK, bevel=0.006)
cyl("Scope_Rear_Lens", 0.062, 0.02, (0.48, 0.0, 0.4), DARK)
cyl("Scope_Turret_Top", 0.045, 0.09, (-0.06, 0.0, 0.5), STEEL, rot=(0, 0, 0))
cyl("Scope_Turret_Side", 0.04, 0.08, (-0.06, 0.08, 0.4), STEEL, rot=(math.pi / 2, 0, 0))

# ---------------------------------------------------------------------- bolt
box("Bolt_Body", (0.18, 0.06, 0.06), (0.22, 0.15, 0.12), STEEL, bevel=0.004)
cyl("Bolt_Knob", 0.035, 0.09, (0.3, 0.22, 0.12), DARK, rot=(math.pi / 2, 0, 0))
box("Ejection_Port", (0.24, 0.015, 0.08), (0.1, 0.135, 0.1), DARK, bevel=0.002)

# ------------------------------------------------------------------ magazine
box("Magazine", (0.3, 0.2, 0.42), (0.08, 0.0, -0.36), POLYMER, rot=(0, -0.08, 0), bevel=0.008)
box("Magazine_Base", (0.32, 0.22, 0.05), (0.1, 0.0, -0.58), STEEL, rot=(0, -0.08, 0), bevel=0.005)

# ---------------------------------------------------------------- grip/trigger
box("Grip", (0.18, 0.18, 0.36), (0.45, 0.0, -0.3), POLYMER, rot=(0, -0.28, 0), bevel=0.01)
box("Grip_Base", (0.19, 0.19, 0.05), (0.5, 0.0, -0.47), STEEL, bevel=0.004)
box("Trigger_Guard", (0.26, 0.03, 0.03), (0.26, 0.0, -0.22), STEEL, bevel=0.002)
box("Trigger", (0.035, 0.025, 0.1), (0.27, 0.0, -0.17), DARK, rot=(0, 0.2, 0), bevel=0.002)

# --------------------------------------------------------------------- stock
box("Stock_Cheek", (0.5, 0.16, 0.09), (0.9, 0.0, 0.2), POLYMER, bevel=0.01)
box("Stock_Spine", (0.72, 0.05, 0.1), (0.98, 0.0, 0.08), GRAPHITE, bevel=0.006)
for side in (-1, 1):
    box("Stock_Rail_%s" % side, (0.62, 0.04, 0.24), (0.98, side * 0.09, -0.05), GRAPHITE, bevel=0.005)
box("Stock_Butt", (0.12, 0.22, 0.44), (1.38, 0.0, 0.0), DARK, bevel=0.012)
box("Stock_Pad", (0.05, 0.2, 0.4), (1.45, 0.0, 0.0), POLYMER, bevel=0.008)
box("Stock_Monopod", (0.035, 0.035, 0.22), (1.2, 0.0, -0.26), STEEL, bevel=0.003)

# ------------------------------------------------------------------- accents
box("Accent_Seam", (0.5, 0.008, 0.035), (-0.55, -0.135, 0.1), ACCENT, bevel=0.002)
box("Accent_Dot", (0.035, 0.02, 0.035), (0.3, -0.14, 0.02), AMBER, bevel=0.002)
box("Charging_Handle", (0.12, 0.05, 0.05), (0.48, 0.18, 0.16), STEEL, bevel=0.004)

# --------------------------------------------------------------- export first
for obj in collection.objects:
    obj.select_set(True)
bpy.context.view_layer.objects.active = collection.objects[0]
bpy.ops.export_scene.gltf(
    filepath=os.path.join(OUT, "zenith.glb"),
    export_format="GLB",
    use_selection=True,
    export_apply=True,
    export_cameras=False,
    export_lights=False,
)
for obj in collection.objects:
    obj.select_set(False)

# ------------------------------------------------------------- render studio
world = bpy.data.worlds.new("Zenith_World")
scene.world = world
world.use_nodes = True
world.node_tree.nodes["Background"].inputs["Color"].default_value = (0.006, 0.008, 0.012, 1)
world.node_tree.nodes["Background"].inputs["Strength"].default_value = 0.35


def add_area(name, loc, rot, energy, size, color):
    data = bpy.data.lights.new(name, "AREA")
    data.energy = energy
    data.shape = "DISK"
    data.size = size
    data.color = color
    obj = bpy.data.objects.new(name, data)
    obj.location = loc
    obj.rotation_euler = rot
    scene.collection.objects.link(obj)
    return obj


add_area("Key", (-2.2, -3.0, 3.4), (math.radians(52), 0, math.radians(-35)), 900, 4.0, (1.0, 0.92, 0.82))
add_area("Fill", (2.6, -2.0, 1.4), (math.radians(70), 0, math.radians(55)), 320, 3.0, (0.55, 0.75, 0.95))
add_area("Rim", (1.2, 3.2, 2.2), (math.radians(115), 0, math.radians(160)), 650, 3.0, (0.4, 0.8, 1.0))

# Ground catches a soft shadow without hiding the transparent background.
bpy.ops.mesh.primitive_plane_add(size=20, location=(0, 0, -0.62))
ground = bpy.context.object
ground.name = "Render_Ground"
ground.data.materials.append(material("Zenith_Ground", (0.012, 0.015, 0.02), 0.0, 0.65))

camera_data = bpy.data.cameras.new("Zenith_Camera")
camera = bpy.data.objects.new("Zenith_Camera", camera_data)
scene.collection.objects.link(camera)
scene.camera = camera
camera_data.lens = 62

scene.render.engine = "CYCLES"
scene.cycles.device = "CPU"
scene.cycles.samples = 32
scene.cycles.use_denoising = True
scene.render.resolution_x = 1280
scene.render.resolution_y = 720
scene.render.resolution_percentage = 100
scene.render.film_transparent = True
scene.render.image_settings.file_format = "PNG"
scene.render.image_settings.color_mode = "RGBA"
scene.view_settings.view_transform = "AgX"

# Save the editable source before rendering.
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, "zenith.blend"))


def aim(location, target):
    camera.location = location
    direction = Vector(target) - Vector(location)
    camera.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()


views = {
    "side": ((-0.45, -6.8, 0.65), (-0.45, 0.0, 0.02), 50),
    "threequarter": ((-3.2, -5.2, 2.4), (-0.35, 0.0, 0.05), 58),
    "top": ((-0.45, -0.15, 7.4), (-0.45, 0.0, 0.0), 48),
}
for name, (location, target, lens) in views.items():
    camera_data.lens = lens
    aim(location, target)
    scene.render.filepath = os.path.join(OUT, "zenith_%s.png" % name)
    bpy.ops.render.render(write_still=True)
    print("Rendered", scene.render.filepath)

print("ZENITH_OUTPUT", OUT)
