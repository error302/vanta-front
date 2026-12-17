"""Build the VANTA FRONT A-01 calibration scene and FBX export copy.

Run from the repository root with Blender 5.3:
  blender --background --factory-startup --disable-autoexec --python scripts/art/build_calibration.py

Writes:
  assets/art/_shared/calibration/vf_calibration_v001.blend
  assets/art/_shared/calibration/vf_calibration_v001.fbx
  assets/art/_shared/export_presets/vf_fbx_calibration_v001.json
  docs/evidence/A-01/calibration_blender.json
The Studio measurement half of A-01 stays pending until the FBX is imported and measured.
"""
import hashlib
import json
import struct
from pathlib import Path

import bpy
from mathutils import Vector

ROOT = Path(__file__).resolve().parents[2]
OUT_DIR = ROOT / "assets/art/_shared/calibration"
PRESET_DIR = ROOT / "assets/art/_shared/export_presets"
EVIDENCE = ROOT / "docs/evidence/A-01"
BLEND = OUT_DIR / "vf_calibration_v001.blend"
FBX = OUT_DIR / "vf_calibration_v001.fbx"
PRESET = PRESET_DIR / "vf_fbx_calibration_v001.json"
REPORT = EVIDENCE / "calibration_blender.json"
H = 1.80

# Landmarks from bible §2.2, relative to H. The dummy marks authoring height, not a hitbox.
LANDMARKS = {
    "sole": 0.0, "ankle": 0.045, "knee": 0.285, "hip": 0.49, "waist": 0.60,
    "shoulder": 0.79, "chin": 0.875, "eye": 0.945, "crown": 1.0,
}
AXES = {"X": (1.0, 0.18, 0.02, 1.0), "Y": (0.15, 0.75, 0.18, 1.0), "Z": (0.1, 0.35, 0.95, 1.0)}

EXPORT_PRESET = {
    "schemaVersion": 1,
    "id": "vf_fbx_calibration_v001",
    "status": "PROPOSED",
    "blenderVersion": None,
    "invocation": "blender --background --factory-startup --disable-autoexec --python scripts/art/build_calibration.py",
    "selection": "Objects in collection CAL_Export only.",
    "properties": {
        "use_selection": True,
        "object_types": ["ARMATURE", "MESH", "EMPTY"],
        "global_scale": 1.0,
        "apply_scale_options": "FBX_SCALE_ALL",
        "axis_forward": "-Z",
        "axis_up": "Y",
        "use_space_transform": True,
        "bake_space_transform": False,
        "apply_unit_scale": True,
        "add_leaf_bones": False,
        "bake_anim": True,
        "bake_anim_use_all_bones": True,
        "bake_anim_use_nla_strips": False,
        "bake_anim_use_all_actions": False,
        "bake_anim_force_startend_keying": True,
        "bake_anim_step": 1.0,
        "bake_anim_simplify_factor": 0.0,
        "path_mode": "AUTO",
        "embed_textures": False,
        "mesh_smooth_type": "FACE",
    },
}


def reset_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.unit_settings.system = "METRIC"
    scene.unit_settings.scale_length = 1.0
    scene.render.fps = 30
    scene.frame_start = 0
    scene.frame_end = 30
    return scene


def sha(path):
    return hashlib.sha256(Path(path).read_bytes()).hexdigest()


def add_box(name, size, location, material, collection, fill=(0.0, 0.0, 0.0)):
    sx, sy, sz = (s / 2 for s in size)
    verts = [(-sx, -sy, -sz), (sx, -sy, -sz), (sx, sy, -sz), (-sx, sy, -sz),
             (-sx, -sy, sz), (sx, -sy, sz), (sx, sy, sz), (-sx, sy, sz)]
    faces = [(0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]
    mesh = bpy.data.meshes.new(name + "_mesh")
    mesh.from_pydata(verts, [], faces)
    mesh.update()
    mesh.materials.append(material)
    obj = bpy.data.objects.new(name, mesh)
    obj.location = location
    collection.objects.link(obj)
    return obj


def add_material(name, rgba):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    mat.diffuse_color = rgba
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = rgba
    bsdf.inputs["Roughness"].default_value = 0.8
    bsdf.inputs["Metallic"].default_value = 0.0
    return mat


def world_bounds(obj):
    corners = [obj.matrix_world @ Vector(c) for c in obj.bound_box]
    lo = [min(c[i] for c in corners) for i in range(3)]
    hi = [max(c[i] for c in corners) for i in range(3)]
    return [round(hi[i] - lo[i], 6) for i in range(3)], lo, hi


scene = reset_scene()
export_col = bpy.data.collections.new("CAL_Export")
scene.collection.children.link(export_col)

mat_white = add_material("mat_cal_white", (0.8, 0.8, 0.8, 1.0))
mat_dark = add_material("mat_cal_dark", (0.05, 0.06, 0.08, 1.0))
mat_axis = {k: add_material(f"mat_cal_axis_{k.lower()}", v) for k, v in AXES.items()}
mat_marker = add_material("mat_cal_asym_marker", (0.9, 0.35, 0.05, 1.0))

# 1 Blender unit cube with its origin at the cube center, resting one half-unit above ground.
add_box("MESH_Cal_Cube_1u", (1.0, 1.0, 1.0), (0.0, 0.0, 0.5), mat_white, export_col)
# Origin marker: dark 0.1-unit cube at the world origin.
add_box("MESH_Cal_Origin", (0.1, 0.1, 0.1), (0.0, 0.0, 0.0), mat_dark, export_col)
# Axis arrows on the ground plane, 0.6 units long. Asymmetric amber marker sits only on +X so flipped axes are visible.
for key, rgba in AXES.items():
    if key == "Z":
        add_box("MESH_Cal_Axis_Z", (0.06, 0.06, 0.6), (0.0, 0.0, 0.3), mat_axis[key], export_col)
    else:
        sign = 1.0 if key == "X" else 1.0
        size = (0.6, 0.06, 0.06) if key == "X" else (0.06, 0.6, 0.06)
        pos = (0.3, 0.0, 0.03) if key == "X" else (0.0, 0.3, 0.03)
        add_box(f"MESH_Cal_Axis_{key}", size, pos, mat_axis[key], export_col)
add_box("MESH_Cal_AxisMarker_PosX", (0.12, 0.12, 0.12), (0.72, 0.0, 0.06), mat_marker, export_col)
add_box("MESH_Cal_AxisMarker_PosY", (0.12, 0.12, 0.12), (0.0, 0.72, 0.06), mat_marker, export_col)

# Known-height dummy: 1.80 units tall, centered at X=0, with landmark tick bars on its front (-Y) face.
dummy_root = bpy.data.objects.new("EMPTY_Cal_Dummy", None)
dummy_root.empty_display_size = 0.1
export_col.objects.link(dummy_root)
core = add_box("MESH_Cal_Dummy_180", (0.16, 0.16, H), (0.0, 0.0, H / 2), mat_dark, export_col)
core.parent = dummy_root
for i, (name, frac) in enumerate(LANDMARKS.items()):
    z = max(frac * H, 0.015)
    tick = add_box(f"MESH_Cal_Tick_{i}_{name}", (0.36, 0.02, 0.012), (0.0, -0.10, z), mat_marker, export_col)
    tick.parent = dummy_root

# Parented animated joint for export and rest-transform checks. Not a runtime rig.
arm = bpy.data.armatures.new("CAL_Rig")
rig = bpy.data.objects.new("RIG_Cal", arm)
export_col.objects.link(rig)
bpy.context.view_layer.objects.active = rig
rig.select_set(True)
bpy.ops.object.mode_set(mode="EDIT")
b1 = arm.edit_bones.new("CalRoot")
b1.head = (0.0, 0.0, 0.0)
b1.tail = (0.0, 0.0, 0.6)
b2 = arm.edit_bones.new("CalJoint1")
b2.head = (0.0, 0.0, 1.0)
b2.tail = (0.0, 0.0, 1.5)
b2.parent = b1
b3 = arm.edit_bones.new("CalJoint2")
b3.head = (0.3, 0.0, 1.5)
b3.tail = (0.6, 0.0, 1.5)
b3.parent = b2
bpy.ops.object.mode_set(mode="OBJECT")
cal_cube_arm = add_box("MESH_Cal_Weighted", (0.2, 0.2, 0.2), (0.3, 0.0, 1.5), mat_axis["Z"], export_col)
cal_cube_arm.parent = rig
vg = cal_cube_arm.vertex_groups.new(name="CalJoint2")
vg.add(list(range(len(cal_cube_arm.data.vertices))), 1.0, "REPLACE")
mod = cal_cube_arm.modifiers.new("CalArmature", "ARMATURE")
mod.object = rig

# One 30-frame Action: CalJoint2 turns 90 degrees about its local Y axis and returns.
action = bpy.data.actions.new("vf_anim_cal_probe_v001")
rig.animation_data_create()
rig.animation_data.action = action
pb = rig.pose.bones["CalJoint2"]
pb.rotation_mode = "XYZ"
for frame, angle in ((0, 0.0), (15, 1.5707963), (30, 0.0)):
    pb.rotation_euler = (0.0, angle, 0.0)
    pb.keyframe_insert(data_path="rotation_euler", frame=frame)
action_name = action.name
scene.frame_set(0)
bpy.context.view_layer.update()

cube = bpy.data.objects["MESH_Cal_Cube_1u"]
cube_size, cube_lo, cube_hi = world_bounds(cube)
dummy_size, dummy_lo, dummy_hi = world_bounds(core)

OUT_DIR.mkdir(parents=True, exist_ok=True)
PRESET_DIR.mkdir(parents=True, exist_ok=True)
EVIDENCE.mkdir(parents=True, exist_ok=True)

blender_version = bpy.app.version_string
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(BLEND), compress=True)

# Export only the calibration collection with the saved preset properties.
bpy.ops.object.select_all(action="DESELECT")
for obj in export_col.objects:
    obj.select_set(True)
props = dict(EXPORT_PRESET["properties"])
props["object_types"] = set(props["object_types"])
export_result = bpy.ops.export_scene.fbx(filepath=str(FBX), **props)
assert "FINISHED" in export_result, export_result

# Reimport into a clean scene to record actual FBX round-trip behavior.
reset_scene()
bpy.ops.import_scene.fbx(filepath=str(FBX))
bpy.context.view_layer.update()
rt_cube = bpy.data.objects["MESH_Cal_Cube_1u"]
rt_size, rt_lo, rt_hi = world_bounds(rt_cube)
rt_dummy = bpy.data.objects["MESH_Cal_Dummy_180"]
rt_dummy_size, rt_dummy_lo, rt_dummy_hi = world_bounds(rt_dummy)


def axis_of(vec, names=("X", "Y", "Z")):
    i = max(range(3), key=lambda k: abs(vec[k]))
    return ("+" if vec[i] >= 0 else "-") + names[i]


rt_axes = {}
for key, rgba in AXES.items():
    ob = bpy.data.objects[f"MESH_Cal_Axis_{key}"]
    local = Vector({"X": (1, 0, 0), "Y": (0, 1, 0), "Z": (0, 0, 1)}[key])
    rt_axes[key] = axis_of(ob.matrix_world.to_3x3() @ local)

# Measured round-trip scale factor inside Blender (expected 1.0).
rt_scale = round(rt_size[0] / cube_size[0], 6) if cube_size[0] else None

preset_out = dict(EXPORT_PRESET)
preset_out["blenderVersion"] = blender_version
preset_out["fbxSha256Policy"] = "Recorded in docs/evidence/A-01/calibration_blender.json after each run."
PRESET.write_text(json.dumps(preset_out, indent=2) + "\n", encoding="utf-8")

report = {
    "ticket": "A-01",
    "status": "BLENDER_MEASURED_STUDIO_PENDING",
    "blenderVersion": blender_version,
    "unitScale": 1.0,
    "fps": 30,
    "source": {
        "blend": str(BLEND.relative_to(ROOT)).replace("\\", "/"),
        "blendSha256": sha(BLEND),
        "fbx": str(FBX.relative_to(ROOT)).replace("\\", "/"),
        "fbxSha256": sha(FBX),
        "fbxBytes": FBX.stat().st_size,
        "preset": str(PRESET.relative_to(ROOT)).replace("\\", "/"),
        "presetSha256": sha(PRESET),
    },
    "blenderSide": {
        "cubeSizeXyz": cube_size,
        "cubeCenterZ": round((cube_lo[2] + cube_hi[2]) / 2, 6),
        "dummyHeightZ": dummy_size[2],
        "dummyBottomZ": round(dummy_lo[2], 6),
        "dummyTopZ": round(dummy_hi[2], 6),
        "landmarks": {k: round(v * H, 4) for k, v in LANDMARKS.items()},
        "originMarkerWorldCenter": [0.0, 0.0, 0.0],
        "positiveMarkers": {"+X amber": [0.72, 0.0, 0.06], "+Y amber": [0.0, 0.72, 0.06]},
        "bones": ["CalRoot", "CalJoint1", "CalJoint2"],
        "action": action_name,
        "actionFrames": [0, 15, 30],
        "objects": sorted(o.name for o in bpy.data.objects) if False else sorted([
            "MESH_Cal_Cube_1u", "MESH_Cal_Origin", "MESH_Cal_Axis_X", "MESH_Cal_Axis_Y",
            "MESH_Cal_Axis_Z", "MESH_Cal_AxisMarker_PosX", "MESH_Cal_AxisMarker_PosY",
            "EMPTY_Cal_Dummy", "MESH_Cal_Dummy_180", "RIG_Cal", "MESH_Cal_Weighted"]),
    },
    "fbxRoundtrip": {
        "cubeSizeXyz": rt_size,
        "dummyHeightZ": rt_dummy_size[2],
        "unitScaleFactorInBlender": rt_scale,
        "axisAfterRoundtrip": rt_axes,
        "objects": sorted(o.name for o in bpy.data.objects),
        "actions": sorted(a.name for a in bpy.data.actions),
        "warning": "Blender round trip only. Roblox Studio import and studsPerBlenderUnit are NOT measured yet.",
    },
    "studioPending": [
        "Import vf_calibration_v001.fbx into a private Roblox test place.",
        "Measure cube and dummy against known Studio Parts and record studsPerBlenderUnit S.",
        "Record Studio axis mapping, import scale, origin behavior and joint rest transforms.",
        "Save Studio screenshot/log under docs/evidence/A-01 and fill import_calibration.json.",
    ],
}
REPORT.write_text(json.dumps(report, indent=2) + "\n", encoding="utf-8")
print("CALIBRATION OK", json.dumps({"blend": report["source"]["blendSha256"][:12],
      "fbx": report["source"]["fbxSha256"][:12], "cube": cube_size,
      "roundtrip": rt_axes, "rtScale": rt_scale}))
