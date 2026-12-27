"""Render the production builder output with the new maps, for offline art review only.
Run lune run tests/Breakwater.spec.luau export first. Does not edit any source art.
"""
import json
from pathlib import Path

import bpy
from mathutils import Matrix, Vector

root = Path(__file__).resolve().parents[2]
out = root / "local-work/ART-15"
assets = root / "assets/exports"
geometry = json.loads((out / "parts.json").read_text())
basis = Matrix(((1, 0, 0), (0, 0, -1), (0, 1, 0)))


def shader(name):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    return m, m.node_tree.nodes["Principled BSDF"].inputs


def imported(name):
    bpy.ops.import_scene.gltf(filepath=str(assets / (name + ".glb")))
    m, bs = shader(name)
    links, nodes = m.node_tree.links, m.node_tree.nodes
    for tex, prop in (("ColorMap", "Base Color"), ("RoughnessMap", "Roughness"),
                      ("NormalMap", "Normal"), ("MetalnessMap", "Metallic")):
        obj = nodes.new("ShaderNodeTexImage")
        obj.image = bpy.data.images.load(str(assets / "Breakwater" / name / (tex + ".png")))
        if prop != "Base Color":
            obj.image.colorspace_settings.name = "Non-Color"
        if prop == "Normal":
            normal = nodes.new("ShaderNodeNormalMap")
            links.new(obj.outputs[0], normal.inputs["Color"])
            obj = normal
        links.new(obj.outputs[0], bs[prop])
    for obj in list(bpy.context.scene.objects):
        if obj.type != "MESH":
            continue
        if obj.name.startswith("Head"):
            bpy.data.objects.remove(obj, do_unlink=True)
            continue
        obj.location /= .28
        obj.scale /= .28
        obj.data.materials.clear()
        obj.data.materials.append(m)


def part(row):
    label, dims, pose, tint, material, shape = row
    if shape == "MeshSphere":
        bpy.ops.mesh.primitive_uv_sphere_add(segments=32, ring_count=18, radius=.5)
    elif "Cylinder" in shape:
        bpy.ops.mesh.primitive_cylinder_add(vertices=32, radius=.5, depth=1)
    else:
        bpy.ops.mesh.primitive_cube_add(size=1)
    obj = bpy.context.object
    obj.name = label
    for face in obj.data.polygons:
        face.use_smooth = shape == "MeshSphere" or ("Cylinder" in shape and len(face.vertices) == 4)
    loc = basis @ Vector(pose[:3])
    r = Matrix((pose[3:6], pose[6:9], pose[9:12]))
    axis = Matrix.Rotation(1.5707963268, 3, "Y") if shape == "Cylinder" else (
        Matrix.Rotation(-1.5707963268, 3, "X") if shape == "MeshCylinder" else Matrix.Identity(3))
    obj.matrix_world = Matrix.Translation(loc) @ (basis @ r @ Matrix.Diagonal(Vector(dims)) @ axis).to_4x4()
    key = tint + material
    m = bpy.data.materials.get(key)
    if m is None:
        m, bs = shader(key)
        color = tuple(((i/255+.055)/1.055)**2.4 for i in bytes.fromhex(tint)) + (1,)
        bs["Base Color"].default_value = color
        bs["Metallic"].default_value = 0.56 if material == "Metal" else 0
        bs["Roughness"].default_value = {"Metal": .37, "Rubber": .64, "Fabric": .83}.get(material, .48)
        if material == "Neon":
            bs["Emission Color"].default_value = color
            bs["Emission Strength"].default_value = 2.8
        if material == "Glass":
            bs["Transmission Weight"].default_value = .86
            bs["Roughness"].default_value = .17
    obj.data.materials.append(m)


def point(obj, aim):
    obj.rotation_euler = (Vector(aim) - obj.location).to_track_quat("-Z", "Y").to_euler()


def render(name, width, height, aim, offset, span):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    if name != "Spark":
        imported(name)
    for row in geometry[name]:
        part(row)
    sc.world = bpy.data.worlds.new("Cool overcast")
    sc.world.color = (.069, .092, .126)
    sc.render.engine = "CYCLES"
    sc.cycles.samples = 6
    sc.cycles.use_denoising = True
    sc.render.resolution_x, sc.render.resolution_y = width, height
    sc.render.resolution_percentage = 100
    sc.render.image_settings.file_format = "PNG"
    sc.view_settings.view_transform = "AgX"
    sc.view_settings.look = "AgX - Medium High Contrast"
    bpy.ops.object.camera_add(location=Vector(aim) + Vector(offset))
    camera = sc.camera = bpy.context.object
    camera.data.lens = 36 * Vector(offset).length / span
    point(camera, aim)
    for vector, power, size, tint in (((3, 3, 4), 596, 4, (.89, .94, 1)),
                                       ((-3, -3, 2), 817, 2.5, (.38, .67, 1)),
                                       ((3, -3, .65), 543, 2.1, (1, .51, .24)),
                                       ((-3, 4, 1), 224, 3, (.61, .79, .91))):
        bpy.ops.object.light_add(type="AREA", location=Vector(vector) + Vector(aim))
        light = bpy.context.object
        light.data.shape = "DISK"
        light.data.size, light.data.energy, light.data.color = size, power, tint
        point(light, aim)
    sc.render.filepath = str(out / (name + "-offline.png"))
    bpy.ops.render.render(write_still=True)


render("CyberZero", 936, 896, (0, .09, 4.799), (2.65, 6.4, .27), 2.87)
render("ARC7", 1216, 604, (0, .098, .055), (5, -2.69, .99), 3.28)
render("Spark", 880, 684, (0, .244, -.112), (3, -1.4, .55), 1.54)
