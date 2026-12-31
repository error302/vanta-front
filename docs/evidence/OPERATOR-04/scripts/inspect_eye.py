"""OPERATOR-04 eye/face profile: head-material polygons only, iris UV box."""
from __future__ import annotations

import json
from pathlib import Path

import bpy

SRC = Path(r"C:\Users\user\Desktop\VANTA_FRONT_AGENT_PACK\local-work\art-sources")
BLEND = SRC / "OPERATOR-03_ECHO_CANDIDATE" / "candidate" / "ECHO_candidate.blend"
OUT = SRC / "OPERATOR-04_ECHO_VARIANT" / "evidence" / "inspect_eye.json"

bpy.ops.wm.open_mainfile(filepath=str(BLEND))
arm = bpy.data.objects["Bip01"]
mesh = bpy.data.objects["m006_hipoly_81_bones_opacity"]
bpy.context.view_layer.update()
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
mat_names = [m.name for m in mesh.data.materials]
head_mat = mat_names.index("m006_head")
uv_layer = em.uv_layers.active.data

gidx = mesh.vertex_groups["Bip01 Head"].index
head_v = set()
for v in mesh.data.vertices:
    for ge in v.groups:
        if ge.group == gidx and ge.weight > 0.5:
            head_v.add(v.index)
            break

iris_pts = []
count = 0
for poly in em.polygons:
    if poly.material_index != head_mat:
        continue
    if not all(vi in head_v for vi in poly.vertices):
        continue
    us = [uv_layer[li].uv.x for li in poly.loop_indices]
    vs = [uv_layer[li].uv.y for li in poly.loop_indices]
    cu = sum(us) / len(us)
    cv = sum(vs) / len(vs)
    if 0.20 <= cu <= 0.29 and 0.06 <= cv <= 0.15:
        count += 1
        for vi in poly.vertices:
            iris_pts.append(verts[vi])

data = {"materials": mat_names, "iris_polys": count}
if iris_pts:
    data["iris_bbox"] = [
        round(min(p.x for p in iris_pts), 4), round(max(p.x for p in iris_pts), 4),
        round(min(p.y for p in iris_pts), 4), round(max(p.y for p in iris_pts), 4),
        round(min(p.z for p in iris_pts), 4), round(max(p.z for p in iris_pts), 4),
    ]

# face front profile (head material only) per z band, for |x| bands
prof = []
for z in [1.66, 1.70, 1.74, 1.76, 1.78, 1.80, 1.82, 1.84]:
    row = {"z": z}
    for label, lo, hi in (("c", 0.0, 0.03), ("m", 0.03, 0.07), ("s", 0.07, 0.11), ("t", 0.11, 0.14)):
        pts = [p for p in iris_pts]  # placeholder
        del pts
    prof.append(row)
# front-most y of head-material verts per z and |x| band
front = {z: {} for z in [1.66, 1.70, 1.74, 1.76, 1.78, 1.80, 1.82, 1.84]}
front_v = set()
for poly in em.polygons:
    if poly.material_index == head_mat and all(vi in head_v for vi in poly.vertices):
        front_v.update(poly.vertices)
for p in front_v:
    co = verts[p]
    for z in front:
        if abs(co.z - z) < 0.01:
            ax = abs(co.x)
            band = "c" if ax < 0.03 else "m" if ax < 0.07 else "s" if ax < 0.11 else "t" if ax < 0.14 else None
            if band and (band not in front[z] or co.y < front[z][band]):
                front[z][band] = round(co.y, 4)
data["front_profile_z_band"] = {str(z): front[z] for z in front}
data["front_verts"] = len(front_v)
eobj.to_mesh_clear()
OUT.write_text(json.dumps(data, indent=2) + "\n", encoding="utf-8")
print(json.dumps(data, indent=2))
