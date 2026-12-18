"""Build the textured A-01 calibration FBX test variant.

Run from the repository root with Blender 5.3:
  "/c/Program Files/Blender Foundation/Blender 5.3/blender.exe" --background \
    assets/art/_shared/calibration/vf_calibration_v001.blend \
    --factory-startup --disable-autoexec --python docs/evidence/A-01/make_textured_fbx.py

Writes vf_calibration_v001_textured.fbx plus six solid-color PNGs into the system
temp folder (vanta_a01). The tested copy is stored in docs/evidence/A-01/ as
vf_calibration_v001_textured_test.fbx.
"""
import tempfile
from pathlib import Path

import bpy

out_dir = Path(tempfile.gettempdir()) / "vanta_a01"
out_dir.mkdir(parents=True, exist_ok=True)
fbx_path = out_dir / "vf_calibration_v001_textured.fbx"

# Bake each Principled Base Color into an 8x8 solid PNG and wire it to Base Color.
for mat in bpy.data.materials:
    if not mat.use_nodes:
        continue
    nt = mat.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    if not bsdf:
        continue
    rgba = tuple(bsdf.inputs["Base Color"].default_value)
    size = 8
    img = bpy.data.images.new("tex_" + mat.name, width=size, height=size, alpha=False)
    pixels = []
    for _ in range(size * size):
        pixels.extend([rgba[0], rgba[1], rgba[2], 1.0])
    img.pixels = pixels
    png = out_dir / ("tex_" + mat.name + ".png")
    img.filepath_raw = str(png)
    img.file_format = "PNG"
    img.save()
    node = nt.nodes.new("ShaderNodeTexImage")
    node.image = bpy.data.images.load(str(png))
    nt.links.new(node.outputs["Color"], bsdf.inputs["Base Color"])

# Add a trivial UV layer so Studio can sample the solid-color texture on every face.
for obj in bpy.data.collections["CAL_Export"].objects:
    if obj.type != "MESH":
        continue
    mesh = obj.data
    if not mesh.uv_layers:
        uv = mesh.uv_layers.new(name="UVMap")
        for loop in mesh.loops:
            uv.data[loop.index].uv = (0.5, 0.5)

col = bpy.data.collections["CAL_Export"]
bpy.ops.object.select_all(action="DESELECT")
for obj in col.objects:
    obj.select_set(True)
props = dict(
    use_selection=True,
    object_types={"ARMATURE", "MESH", "EMPTY"},
    global_scale=1.0,
    apply_scale_options="FBX_SCALE_ALL",
    axis_forward="-Z",
    axis_up="Y",
    use_space_transform=True,
    bake_space_transform=False,
    apply_unit_scale=True,
    add_leaf_bones=False,
    bake_anim=True,
    bake_anim_use_all_bones=True,
    bake_anim_use_nla_strips=False,
    bake_anim_use_all_actions=False,
    bake_anim_force_startend_keying=True,
    bake_anim_step=1.0,
    bake_anim_simplify_factor=0.0,
    path_mode="COPY",
    embed_textures=True,
    mesh_smooth_type="FACE",
)
res = bpy.ops.export_scene.fbx(filepath=str(fbx_path), **props)
print("TEXTURED_EXPORT", res, fbx_path, fbx_path.stat().st_size)
