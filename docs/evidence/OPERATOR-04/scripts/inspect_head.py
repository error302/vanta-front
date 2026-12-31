"""OPERATOR-04 head inspection: find eye height from iris UVs, forehead surface, head bounds."""
from __future__ import annotations

import json
from pathlib import Path

import bpy

SRC = Path(r"C:\Users\user\Desktop\VANTA_FRONT_AGENT_PACK\local-work\art-sources")
BLEND = SRC / "OPERATOR-03_ECHO_CANDIDATE" / "candidate" / "ECHO_candidate.blend"
OUT = SRC / "OPERATOR-04_ECHO_VARIANT" / "evidence" / "inspect_head.json"

bpy.ops.wm.open_mainfile(filepath=str(BLEND))
arm = bpy.data.objects["Bip01"]
mesh = bpy.data.objects["m006_hipoly_81_bones_opacity"]
bpy.context.view_layer.update()

# rest pose
if arm.animation_data:
    arm.animation_data.action = None
for pb in arm.pose.bones:
    pb.matrix_basis.identity()
arm.location = (0.0, 0.0, 0.8952)
bpy.context.view_layer.update()

deps = bpy.context.evaluated_depsgraph_get()
eobj = mesh.evaluated_get(deps)
em = eobj.to_mesh()
mw = eobj.matrix_world
verts = [mw @ v.co for v in em.vertices]

# head bone / head-dominated verts
head_bone = arm.data.bones["Bip01 Head"]
hb_head = arm.matrix_world @ arm.pose.bones["Bip01 Head"].head
hb_tail = arm.matrix_world @ arm.pose.bones["Bip01 Head"].tail
gidx = mesh.vertex_groups["Bip01 Head"].index
head_verts = []
for v in mesh.data.vertices:
    for ge in v.groups:
        if ge.group == gidx and ge.weight > 0.5:
            head_verts.append((v.index, verts[v.index]))
            break
xs = [p.x for _i, p in head_verts]
ys = [p.y for _i, p in head_verts]
zs = [p.z for _i, p in head_verts]

# eye region from head atlas UV: iris/swirl area near (u 0.18..0.32, v 0.03..0.18 from bottom)
uv_layer = em.uv_layers.active.data
eye_polys = []
for poly in em.polygons:
    us = [uv_layer[li].uv.x for li in poly.loop_indices]
    vs = [uv_layer[li].uv.y for li in poly.loop_indices]
    cu = sum(us) / len(us)
    cv = sum(vs) / len(vs)
    if 0.18 <= cu <= 0.32 and 0.03 <= cv <= 0.18:
        eye_polys.append(poly.index)
eye_pts = []
for pi in eye_polys:
    for vi in em.polygons[pi].vertices:
        eye_pts.append(verts[vi])

data = {
    "head_bone_head": [round(c, 4) for c in hb_head],
    "head_bone_tail": [round(c, 4) for c in hb_tail],
    "head_verts": len(head_verts),
    "head_bbox": [round(min(xs), 4), round(max(xs), 4), round(min(ys), 4), round(max(ys), 4), round(min(zs), 4), round(max(zs), 4)],
    "eye_polys": len(eye_polys),
}
if eye_pts:
    ex = [p.x for p in eye_pts]
    ey = [p.y for p in eye_pts]
    ez = [p.z for p in eye_pts]
    data["eye_bbox"] = [round(min(ex), 4), round(max(ex), 4), round(min(ey), 4), round(max(ey), 4), round(min(ez), 4), round(max(ez), 4)]

# forehead profile: front-most y per z slice above eye top, for |x| <= 0.05
slices = []
for i in range(60, 110):
    z = 1.50 + i * 0.005
    pts = [p for _i, p in head_verts if abs(p.z - z) < 0.006 and abs(p.x) < 0.05]
    if pts:
        slices.append({
            "z": round(z, 3),
            "front_y": round(min(p.y for p in pts), 4),
            "half_x": round(max(abs(p.x) for p in pts), 4),
            "n": len(pts),
        })
data["forehead_slices"] = slices

# cheek / temple width profile above eyes
widths = []
for z in [1.66, 1.68, 1.70, 1.72, 1.74, 1.76, 1.78, 1.80, 1.82, 1.84, 1.86]:
    pts = [p for _i, p in head_verts if abs(p.z - z) < 0.008]
    if pts:
        widths.append({
            "z": z,
            "x_min": round(min(p.x for p in pts), 4),
            "x_max": round(max(p.x for p in pts), 4),
            "front_y": round(min(p.y for p in pts), 4),
            "back_y": round(max(p.y for p in pts), 4),
        })
data["slices"] = widths
eobj.to_mesh_clear()
OUT.write_text(json.dumps(data, indent=2) + "\n", encoding="utf-8")
print(json.dumps(data, indent=2))
