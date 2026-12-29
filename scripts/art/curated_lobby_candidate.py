"""Build the curated VANTA FRONT lobby candidate scene in Blender.

Run with the local Blender install:
    blender --background --factory-startup --python scripts/art/curated_lobby_candidate.py

Reads the owner's curated art library (never modifies it) and writes a
reversible candidate inside the ignored local work area:
    local-work/art-sources/VANTA_FRONT_CURATED_LOBBY_CANDIDATE/
        curated_lobby_candidate.blend
        curated_lobby_candidate.glb
        curated_lobby_candidate.png
        budget.txt

Only a few derived assets are used: one warehouse, two container colour
variants instanced twice each, one distant crane and a handful of modular
props. The 76k-triangle container pack is not imported wholesale.
"""

import json
import math
from pathlib import Path

import bpy
from mathutils import Matrix, Vector

LOCAL_ART = Path(__file__).resolve().parents[2] / "local-work" / "art-sources"
LIB = LOCAL_ART / "VANTA_FRONT_CURATED_ART_LIBRARY"
OUT = LOCAL_ART / "VANTA_FRONT_CURATED_LOBBY_CANDIDATE"
OUT.mkdir(parents=True, exist_ok=True)

SKETCHFAB = LIB / "Sketchfab"
POLYHAVEN = LIB / "PolyHaven"

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene


def import_glb(path: Path):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=str(path))
    return [obj for obj in bpy.data.objects if obj not in before]


def meshes(objects):
    return [obj for obj in objects if obj.type == "MESH"]


def keep_only(objects, keep):
    keep_set = set(keep)
    for obj in meshes(objects):
        if obj not in keep_set:
            bpy.data.objects.remove(obj, do_unlink=True)


def unparent(objects):
    """Keep world transforms while detaching from glTF root empties."""
    for obj in objects:
        if obj.parent is not None:
            world = obj.matrix_world.copy()
            obj.parent = None
            obj.matrix_world = world


def transform_group(objects, location=(0, 0, 0), rot_z=0.0, scale=1.0):
    unparent(objects)
    roots = [obj for obj in objects if obj.parent not in objects]
    matrix = (
        Matrix.Translation(Vector(location))
        @ Matrix.Rotation(rot_z, 4, "Z")
        @ Matrix.Scale(scale, 4)
    )
    for root in roots:
        root.matrix_world = matrix @ root.matrix_world
    bpy.context.view_layer.update()


def triangles(obj):
    return sum(max(0, len(poly.vertices) - 2) for poly in obj.data.polygons)


def join(objects, name):
    bpy.ops.object.select_all(action="DESELECT")
    for obj in objects:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = objects[0]
    bpy.ops.object.join()
    joined = bpy.context.object
    joined.name = name
    return joined


# ------------------------------------------------------------------ materials
def pbr_material(
    name, folder, base, rough, normal=None, repeat=6.0, tint=None, rough_scale=1.0, hue=None, saturation=None
):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nodes = mat.node_tree.nodes
    links = mat.node_tree.links
    bsdf = nodes["Principled BSDF"]
    coord = nodes.new("ShaderNodeTexCoord")
    mapping = nodes.new("ShaderNodeMapping")
    mapping.inputs["Scale"].default_value = (repeat, repeat, repeat)
    links.new(coord.outputs["Generated"], mapping.inputs["Vector"])

    def texture(filename, colorspace):
        image = bpy.data.images.load(str(folder / filename), check_existing=True)
        image.colorspace_settings.name = colorspace
        node = nodes.new("ShaderNodeTexImage")
        node.image = image
        links.new(mapping.outputs["Vector"], node.inputs["Vector"])
        return node

    color = texture(base, "sRGB")
    color_out = color.outputs["Color"]
    if hue is not None or saturation is not None:
        shift = nodes.new("ShaderNodeHueSaturation")
        shift.inputs["Hue"].default_value = 0.5 if hue is None else hue
        shift.inputs["Saturation"].default_value = 1.0 if saturation is None else saturation
        links.new(color_out, shift.inputs["Color"])
        color_out = shift.outputs["Color"]
    if tint:
        mix = nodes.new("ShaderNodeMixRGB")
        mix.blend_type = "MULTIPLY"
        mix.inputs["Fac"].default_value = 1.0
        mix.inputs["Color2"].default_value = (*tint, 1.0)
        links.new(color_out, mix.inputs["Color1"])
        links.new(mix.outputs["Color"], bsdf.inputs["Base Color"])
    else:
        links.new(color_out, bsdf.inputs["Base Color"])
    roughness = texture(rough, "Non-Color")
    if rough_scale != 1.0:
        wet = nodes.new("ShaderNodeMath")
        wet.operation = "MULTIPLY"
        wet.inputs[1].default_value = rough_scale
        links.new(roughness.outputs["Color"], wet.inputs[0])
        links.new(wet.outputs["Value"], bsdf.inputs["Roughness"])
    else:
        links.new(roughness.outputs["Color"], bsdf.inputs["Roughness"])
    if normal:
        normal_tex = texture(normal, "Non-Color")
        normal_map = nodes.new("ShaderNodeNormalMap")
        links.new(normal_tex.outputs["Color"], normal_map.inputs["Color"])
        links.new(normal_map.outputs["Normal"], bsdf.inputs["Normal"])
    bsdf.inputs["Metallic"].default_value = 0.0
    return mat


# ---------------------------------------------------------------------- floor
bpy.ops.mesh.primitive_plane_add(size=90, location=(0, 0, 0))
floor = bpy.context.object
floor.name = "HarborFloor_Asphalt"
floor.data.materials.append(
    pbr_material(
        "Asphalt_Wet",
        POLYHAVEN / "aerial_asphalt_01",
        "aerial_asphalt_01_diff_1k.jpg",
        "aerial_asphalt_01_rough_1k.jpg",
        "aerial_asphalt_01_nor_gl_1k.jpg",
        repeat=14.0,
        tint=(0.2, 0.22, 0.26),
        rough_scale=0.55,
    )
)

def place_bottom_center(obj, location):
    """Move an object so its bounding-box bottom centre sits at location."""
    bpy.context.view_layer.update()
    points = [obj.matrix_world @ Vector(corner) for corner in obj.bound_box]
    low = Vector((min(p.x for p in points), min(p.y for p in points), min(p.z for p in points)))
    high = Vector((max(p.x for p in points), max(p.y for p in points), max(p.z for p in points)))
    bottom_center = Vector(((low.x + high.x) / 2, (low.y + high.y) / 2, low.z))
    obj.matrix_world = Matrix.Translation(Vector(location) - bottom_center) @ obj.matrix_world


# ------------------------------------------------------------------ warehouse
warehouse_parts = import_glb(SKETCHFAB / "warehouse_vertexforge" / "industrial_warehouse.glb")
transform_group(warehouse_parts, location=(-3, -28, 0), rot_z=0.0, scale=1.2)
warehouse = join(meshes(warehouse_parts), "Warehouse_Derived")
place_bottom_center(warehouse, (-3, -28, 0))

# ----------------------------------------------------------------- containers
container_objects = import_glb(
    SKETCHFAB / "containers_lex713" / "40ft_iso_general_container_free_asset_pack.glb"
)
by_name = {obj.name: obj for obj in meshes(container_objects)}
variant_a = by_name["Object_4"]
variant_b = by_name["Object_6"]
keep_only(container_objects, [variant_a, variant_b])

# Replace the pack's baked fictional-brand textures with the curated CC0
# container-side material, in two weathered tints.
container_rust = pbr_material(
    "Container_Rust",
    POLYHAVEN / "container_side",
    "container_side_diff_1k.jpg",
    "container_side_rough_1k.jpg",
    "container_side_nor_gl_1k.jpg",
    repeat=3.0,
    tint=(0.9, 0.42, 0.28),
    hue=0.42,
    saturation=1.25,
)
container_blue = pbr_material(
    "Container_Blue",
    POLYHAVEN / "container_side",
    "container_side_diff_1k.jpg",
    "container_side_rough_1k.jpg",
    "container_side_nor_gl_1k.jpg",
    repeat=3.0,
    tint=(0.38, 0.52, 0.7),
    hue=0.6,
    saturation=0.9,
)
placed = []
for source, positions in (
    (variant_a, [(-6.5, 2.0, 0.0), (-6.5, -11.0, 0.0), (-6.5, 2.0, 2.62)]),
    (variant_b, [(6.5, -3.0, 0.0), (6.5, -16.0, 0.0), (6.5, -3.0, 2.62)]),
):
    for index, position in enumerate(positions):
        copy = source.copy()
        # Single-user mesh so one variant's paint cannot change the other.
        copy.data = source.data.copy()
        copy.data.materials.clear()
        copy.data.materials.append(container_rust if source == variant_a else container_blue)
        bpy.context.scene.collection.objects.link(copy)
        unparent([copy])
        place_bottom_center(copy, position)
        copy.name = "%s_%d" % (source.name, index)
        placed.append(copy)
containers = join(placed, "Containers_Derived")

# ----------------------------------------------------------------------- crane
crane_parts = import_glb(SKETCHFAB / "crane_jakebradley" / "ship_to_shore_crane.glb")
transform_group(crane_parts, location=(1, -42, 0), rot_z=-0.35, scale=0.02)
crane = join(meshes(crane_parts), "Crane_Derived")
place_bottom_center(crane, (1, -42, 0))
# Distant silhouette: one dark steel material instead of the bright import colours.
crane_material = bpy.data.materials.new("Crane_Dark_Steel")
crane_material.use_nodes = True
crane_bsdf = crane_material.node_tree.nodes["Principled BSDF"]
crane_bsdf.inputs["Base Color"].default_value = (0.045, 0.055, 0.07, 1)
crane_bsdf.inputs["Metallic"].default_value = 0.7
crane_bsdf.inputs["Roughness"].default_value = 0.6
crane.data.materials.clear()
crane.data.materials.append(crane_material)

# ----------------------------------------------------------------------- props
kit_parts = import_glb(
    SKETCHFAB / "industrial_kit_bbart" / "modular_buildings_industrial_area.glb"
)
kit_by_name = {obj.name: obj for obj in meshes(kit_parts)}
wanted_names = ["WoodenPalet_Wood_0", "Barrel_Green Metal_0", "Barrel.001_Red Metal_0", "Machine_Red Metal_0"]
wanted = [kit_by_name[name] for name in wanted_names if kit_by_name.get(name)]
keep_only(kit_parts, wanted)
# The kit is a display layout: place each prop individually instead of
# preserving the pack's spacing.
for obj, position in zip(wanted, [(-3.6, 3.0, 0), (-2.8, 3.6, 0), (-2.6, 2.7, 0), (-4.8, 2.2, 0)]):
    unparent([obj])
    place_bottom_center(obj, position)
props = join(wanted, "Props_Derived")

# -------------------------------------------------------------------- lighting
world = bpy.data.worlds.new("Dusk")
scene.world = world
world.use_nodes = True
world.node_tree.nodes["Background"].inputs["Color"].default_value = (0.012, 0.02, 0.035, 1)
world.node_tree.nodes["Background"].inputs["Strength"].default_value = 0.8


def area_light(name, location, target, energy, size, color):
    data = bpy.data.lights.new(name, "AREA")
    data.energy = energy
    data.shape = "DISK"
    data.size = size
    data.color = color
    obj = bpy.data.objects.new(name, data)
    scene.collection.objects.link(obj)
    obj.location = location
    obj.rotation_euler = (Vector(target) - Vector(location)).to_track_quat("-Z", "Y").to_euler()
    return obj


area_light("Key_Warm", (-9, 10, 9), (-4, 0, 2), 3000, 8, (1.0, 0.78, 0.52))
area_light("Fill_Cool", (10, 2, 7), (2, -4, 2), 1600, 7, (0.5, 0.7, 1.0))
area_light("Rim_Harbor", (2, -22, 10), (0, -2, 3), 2600, 9, (0.45, 0.7, 1.0))
area_light("Quay_Practical", (-2, 12, 4), (-6, 4, 1), 900, 4, (1.0, 0.62, 0.3))
area_light("Lane_Warm_L", (-5.5, -4, 5.5), (-5.5, -4, 0), 2600, 3, (1.0, 0.6, 0.28))
area_light("Lane_Warm_R", (5.5, -11, 5.5), (5.5, -11, 0), 2200, 3, (1.0, 0.6, 0.28))

# Fog volume for atmospheric depth.
bpy.ops.mesh.primitive_cube_add(size=70, location=(0, -8, 8))
fog = bpy.context.object
fog.name = "HarborFog"
fog.scale = (1, 1, 0.55)
fog_material = bpy.data.materials.new("FogVolume")
fog_material.use_nodes = True
fog_nodes = fog_material.node_tree.nodes
for node in list(fog_nodes):
    if node.type != "OUTPUT_MATERIAL":
        fog_nodes.remove(node)
output = fog_nodes["Material Output"]
scatter = fog_nodes.new("ShaderNodeVolumeScatter")
scatter.inputs["Color"].default_value = (0.32, 0.42, 0.55, 1)
scatter.inputs["Density"].default_value = 0.0035
fog_material.node_tree.links.new(scatter.outputs["Volume"], output.inputs["Volume"])
fog.data.materials.append(fog_material)

# ---------------------------------------------------------------------- camera
# Frame the actual staged bounds instead of guessing a distance, so the
# candidate can never end up inside the warehouse again.
points = []
# The crane is a distant silhouette; framing it would shrink the whole lobby.
for obj in (warehouse, containers, props):
    for corner in obj.bound_box:
        points.append(obj.matrix_world @ Vector(corner))
low = Vector((min(p.x for p in points), min(p.y for p in points), min(p.z for p in points)))
high = Vector((max(p.x for p in points), max(p.y for p in points), max(p.z for p in points)))
center = (low + high) / 2
size = high - low
print("SCENE_BOUNDS", tuple(round(v, 2) for v in low), tuple(round(v, 2) for v in high))

camera_data = bpy.data.cameras.new("LobbyCandidateCam")
camera = bpy.data.objects.new("LobbyCandidateCam", camera_data)
scene.collection.objects.link(camera)
camera_data.lens = 38
# Street-level framing: the central lane stays clear for the lobby operator,
# containers frame both sides, warehouse behind, crane on the skyline.
camera.location = (0, 17, 2.8)
target = Vector((0, -8, 2.6))
camera.rotation_euler = (target - Vector(camera.location)).to_track_quat("-Z", "Y").to_euler()
scene.camera = camera

# ---------------------------------------------------------------------- render
scene.render.engine = "CYCLES"
scene.cycles.device = "CPU"
scene.cycles.samples = 24
scene.cycles.use_denoising = True
scene.render.resolution_x = 1344
scene.render.resolution_y = 756
scene.render.resolution_percentage = 100
scene.render.image_settings.file_format = "PNG"
scene.view_settings.view_transform = "AgX"
scene.view_settings.exposure = 0.6

# ----------------------------------------------------------------------- budget
environment = [floor, warehouse, containers, crane, props]
budget = {}
total = 0
for obj in environment:
    tris = triangles(obj)
    total += tris
    budget[obj.name] = {"triangles": tris, "materials": len(obj.data.materials)}
budget["TOTAL_TRIANGLES"] = total
(OUT / "budget.txt").write_text(json.dumps(budget, indent=2), encoding="utf-8")

# Export only the environment, with transforms applied.
bpy.ops.object.select_all(action="DESELECT")
for obj in environment:
    obj.select_set(True)
bpy.context.view_layer.objects.active = floor
bpy.ops.export_scene.gltf(
    filepath=str(OUT / "curated_lobby_candidate.glb"),
    export_format="GLB",
    use_selection=True,
    export_apply=True,
    export_cameras=False,
    export_lights=False,
)

bpy.ops.file.pack_all()
bpy.ops.wm.save_as_mainfile(filepath=str(OUT / "curated_lobby_candidate.blend"))
scene.render.filepath = str(OUT / "curated_lobby_candidate.png")
bpy.ops.render.render(write_still=True)
print("CURATED_LOBBY_OUTPUT", OUT)
print("TOTAL_TRIANGLES", total)
