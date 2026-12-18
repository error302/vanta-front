"""Reopen A-02 exports from disk. No editing or uploading to Studio."""
import bpy
from mathutils import Vector
import json
from hashlib import sha256
from pathlib import Path

root = Path(__file__).resolve().parents[2]
ev = root / "docs/evidence/A-02/v002"
report = json.loads((ev / "a02_blender.json").read_text())
files = report["files"]
atlas = (root / files["atlasPng"]).read_bytes()
assert sha256(atlas).hexdigest() == files["atlasPngSha256"]
cal = json.loads((root / "docs/evidence/A-01/studio_measurements.json").read_text())
assert cal["axisMapping"]["blenderPosX"] == "-X" and cal["axisMapping"]["blenderPosY"] == "+Z"
assert cal["axisMapping"]["blenderPosZ"] == "+Y"
assert report["calibration"]["studsPerBlenderUnit"] == 1
results = {"status":"PROPOSED", "studioImported":False, "artifacts":{}}
blend = root / files["sourceBlend"]
assert sha256(blend.read_bytes()).hexdigest() == files["sourceBlendSha256"]
bpy.ops.wm.open_mainfile(filepath=str(blend), load_ui=False, use_scripts=False)
assert any(i.packed_file for i in bpy.data.images if i.size[0] == 512)
rest = {}
for obj in bpy.data.objects:
    if obj.type == "ARMATURE":
        rest[obj.name] = {b.name: {"parent":b.parent.name if b.parent else None,
                                  "matrix":[list(row) for row in b.matrix_local]} for b in obj.data.bones}
results["rest"]=rest
for key, part in [("bodyFbx","body"),("fpsFbx","fpsArms"),("arcFbx","arc7GripProxy")]:
    path = root / files[key]
    raw = path.read_bytes()
    assert sha256(raw).hexdigest() == files[key+"Sha256"] and atlas in raw
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.fbx(filepath=str(path), use_anim=False)
    bpy.context.view_layer.update()
    mesh, = [o for o in bpy.data.objects if o.type=="MESH"]
    info = report[part]
    mesh.data.calc_loop_triangles()
    assert len(mesh.data.loop_triangles)==info["triangles"] and len(mesh.data.uv_layers)==1
    assert len(mesh.data.materials)==1
    stats = {"mesh":mesh.name, "triangles":info["triangles"], "atlasEmbedded":True}
    if "rig" in info:
        arm = mesh.find_armature()
        assert arm and arm.name == info["rig"]
        assert len(arm.data.bones) == len(rest[arm.name])
        for bone in arm.data.bones:
            ref = rest[arm.name][bone.name]
            assert (bone.parent.name if bone.parent else None)==ref["parent"]
            assert (bone.head_local - Vector([row[3] for row in ref["matrix"][:3]])).length < .0001
        for v in mesh.data.vertices:
            groups = [g for g in v.groups if g.weight>0]
            assert 1 <= len(groups) <= 4 and abs(sum(g.weight for g in groups)-1)<.0001
            assert all(mesh.vertex_groups[g.group].name not in {"Root","VMF_Root"} for g in groups)
        stats["weightedVertices"]=len(mesh.data.vertices)
        def points():
            obj = mesh.evaluated_get(bpy.context.evaluated_depsgraph_get())
            return [obj.matrix_world @ v.co for v in obj.data.vertices]
        stats["wristFlex"] = {}
        for side in ("Left","Right"):
            joint = arm.pose.bones[("VMF_" if part=="fpsArms" else "") + side + "Hand"]
            default = joint.matrix_basis.copy()
            before = points()
            joint.rotation_mode="XYZ"
            joint.rotation_euler.x = .28
            bpy.context.view_layer.update()
            flex = points()
            moved = sum((a-b).length>1e-4 for a,b in zip(before,flex))
            assert 0 < moved < len(before)/2, (part,side,moved)
            joint.matrix_basis = default
            bpy.context.view_layer.update()
            error = max((a-b).length for a,b in zip(before,points()))
            assert error < .0001, error
            stats["wristFlex"][side]={"verticesMoved":moved,"returnError":error}
    if "anchors" in info:
        stats["anchorsStudioPredicted"] = {}
        for name, location in info["anchors"].items():
            actual=bpy.data.objects[name].matrix_world.translation
            assert (actual-Vector(location)).length < .0001, (name, actual, location)
            stats["anchorsStudioPredicted"][name] = [round(n,6) for n in (-actual.x,actual.z,actual.y)]
    results["artifacts"][part] = stats
    print("VERIFIED", part, stats)
fps = results["artifacts"]["fpsArms"]["anchorsStudioPredicted"]
arc = results["artifacts"]["arc7GripProxy"]["anchorsStudioPredicted"]
for a,b in zip(("GripAnchor","SupportGripAnchor","ViewAnchor","EffectAnchor"),
               ("ARC7_GripRear","ARC7_GripFront","ARC7_SightRef","ARC7_MuzzleRef")):
    assert fps[a] == arc[b], (a,b)
(ev / "verified.json").write_text(json.dumps(results, indent=2)+"\n")
