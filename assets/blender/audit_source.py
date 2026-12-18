"""Read-only Blender source inspection. Run with --disable-autoexec and --background."""
import bpy
import hashlib
import json
from pathlib import Path

root = Path(__file__).resolve().parents[2]
source = root / "assets/blender/CyberDistrict.blend"
assert Path(bpy.data.filepath).resolve() == source.resolve(), "Wrong Blender source"
expected = json.loads((root / "assets/exports/Cyber.json").read_text())["vertices_triangles"]
inventory = {
    "blender": bpy.app.version_string,
    "source_sha256": hashlib.sha256(source.read_bytes()).hexdigest(),
    "unit_scale": bpy.context.scene.unit_settings.scale_length,
    "actions": sorted(a.name for a in bpy.data.actions),
    "armatures": {},
    "meshes": {},
}
for obj in bpy.data.objects:
    if obj.type == "ARMATURE":
        inventory["armatures"][obj.name] = [
            {"name": b.name, "parent": b.parent.name if b.parent else None,
             "rest": [list(row) for row in b.matrix_local]} for b in obj.data.bones
        ]
for name, counts in sorted(expected.items()):
    obj = bpy.data.objects[name]
    mesh = obj.data
    mesh.calc_loop_triangles()
    actual = [len(mesh.vertices), len(mesh.loop_triangles)]
    assert actual == counts, (name, actual, counts)
    inventory["meshes"][name] = {
        "triangles": actual[1],
        "local_size_xyz": [round(max(v.co[i] for v in mesh.vertices) -
                                 min(v.co[i] for v in mesh.vertices), 6) for i in range(3)],
        "uv_layers": len(mesh.uv_layers),
        "groups": len(obj.vertex_groups),
        "parent": obj.parent.name if obj.parent else None,
    }
out = root / "docs/evidence/A-00-B/blender.json"
out.write_text(json.dumps(inventory, indent=2, sort_keys=True) + "\n", encoding="utf-8")
print("SOURCE AUDIT", len(expected), "meshes", len(inventory["armatures"]), "armatures",
      len(inventory["actions"]), "actions")
