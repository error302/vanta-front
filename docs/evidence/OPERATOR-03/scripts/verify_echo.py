"""OPERATOR-03 independent verification of ECHO candidate, GLB and baseline.

- Opens preserved baseline OPERATOR-01 blend and measures old hand clipping.
- Opens ECHO_candidate.blend and measures all frames: grounding, bbox,
  hand-inside-torso ray parity, clearance, actions, material links.
- Re-imports ECHO_candidate.glb in a factory scene and checks contents.
Writes evidence/verify_log.txt and evidence/verify_metrics.json.
"""
from __future__ import annotations

import json
import math
from pathlib import Path

import bpy
from mathutils import Matrix
from mathutils.bvhtree import BVHTree

ROOT = Path(r"C:\Users\user\Desktop\VANTA_FRONT_AGENT_PACK\local-work\art-sources")
OUT = ROOT / "OPERATOR-03_ECHO_CANDIDATE"
CAND = OUT / "candidate"
EVID = OUT / "evidence"
LOG = EVID / "verify_log.txt"
METRICS = EVID / "verify_metrics.json"
BASELINE = ROOT / "ROCKETBOX_MIT_REVIEW" / "local_review" / "Male_Adult_04_review.blend"

HAND_KEYS = ("Hand", "Finger")
TORSO_KEYS = ("Pelvis", "Spine", "Clavicle", "Thigh", "Calf")
NEAR_CAP_M = 0.15

lines: list[str] = []
data: dict = {}


def log(msg: str) -> None:
    print(msg, flush=True)
    lines.append(msg)


def dominant(mesh):
    names = [g.name for g in mesh.vertex_groups]
    dom = []
    for v in mesh.data.vertices:
        best = None
        bw = -1.0
        for ge in v.groups:
            if ge.weight > bw:
                bw = ge.weight
                best = ge.group
        dom.append(names[best] if best is not None else "")
    is_hand = [any(k in n for k in HAND_KEYS) for n in dom]
    is_torso = [any(k in n for k in TORSO_KEYS) and not any(k in n for k in HAND_KEYS) for n in dom]
    return is_hand, is_torso


def measure_at_frame(mesh, is_hand, is_torso):
    deps = bpy.context.evaluated_depsgraph_get()
    eobj = mesh.evaluated_get(deps)
    em = eobj.to_mesh()
    try:
        mw = eobj.matrix_world
        verts = [mw @ v.co for v in em.vertices]
        polys = []
        for p in em.polygons:
            vi = p.vertices
            if any(is_hand[i] for i in vi):
                continue
            if any(is_torso[i] for i in vi):
                polys.append(tuple(vi))
        bvh = BVHTree.FromPolygons(verts, polys, all_triangles=False)
        dirs = [
            __import__("mathutils").Vector((1.0, 0.0, 0.0)),
            __import__("mathutils").Vector((-1.0, 0.0, 0.0)),
            __import__("mathutils").Vector((0.0, 1.0, 0.0)),
            __import__("mathutils").Vector((0.0, -1.0, 0.0)),
            __import__("mathutils").Vector((0.8, 0.5, 0.15)).normalized(),
            __import__("mathutils").Vector((-0.8, -0.5, 0.15)).normalized(),
        ]
        min_dist = NEAR_CAP_M
        inside = 0
        for i, p in enumerate(verts):
            if not is_hand[i]:
                continue
            loc, _n, _idx, dist = bvh.find_nearest(p)
            if loc is None or dist > NEAR_CAP_M:
                continue
            if dist < min_dist:
                min_dist = dist
            votes = 0
            for d in dirs:
                o = p + d * 1e-4
                hits = 0
                for _ in range(32):
                    hit, _nn, _ff, _dd = bvh.ray_cast(o, d)
                    if hit is None:
                        break
                    hits += 1
                    o = hit + d * 1e-4
                if hits % 2 == 1:
                    votes += 1
            if votes >= 4:
                inside += 1
        min_z = min(p.z for p in verts)
        max_z = max(p.z for p in verts)
        bbox = (
            min(p.x for p in verts), max(p.x for p in verts),
            min(p.y for p in verts), max(p.y for p in verts),
            min(p.z for p in verts), max(p.z for p in verts),
        )
        return inside, min_dist, min_z, max_z, bbox
    finally:
        eobj.to_mesh_clear()


def set_action(arm, act):
    if arm.animation_data is None:
        arm.animation_data_create()
    arm.animation_data.action = act
    if hasattr(arm.animation_data, "action_slot") and getattr(act, "slots", None):
        try:
            arm.animation_data.action_slot = act.slots[0]
        except Exception as exc:
            log(f"SLOT_ERR {act.name} {exc}")


def scan(arm, mesh, actions, is_hand, is_torso, step=1, label=""):
    results = []
    total_bbox = None
    for act in actions:
        set_action(arm, act)
        f0 = int(round(act.frame_range[0]))
        f1 = int(math.floor(act.frame_range[1]))
        worst_inside = 0
        worst_frame = f0
        min_nearest = 999.0
        min_z_all = 999.0
        max_z_all = -999.0
        max_abs_x = 0.0
        bbox = None
        frames_checked = 0
        for frame in range(f0, f1 + 1, step):
            bpy.context.scene.frame_set(frame)
            bpy.context.view_layer.update()
            inside, nearest, min_z, max_z, fb = measure_at_frame(mesh, is_hand, is_torso)
            frames_checked += 1
            if inside > worst_inside:
                worst_inside = inside
                worst_frame = frame
            if nearest < min_nearest:
                min_nearest = nearest
            min_z_all = min(min_z_all, min_z)
            max_z_all = max(max_z_all, max_z)
            bbox = fb if bbox is None else (
                min(bbox[0], fb[0]), max(bbox[1], fb[1]),
                min(bbox[2], fb[2]), max(bbox[3], fb[3]),
                min(bbox[4], fb[4]), max(bbox[5], fb[5]),
            )
        hand_l = arm.matrix_world @ arm.pose.bones["Bip01 L Hand"].head
        log(f"{label} ACTION {act.name} range={f0}..{f1} checked={frames_checked} "
            f"hand_verts_inside_torso_worst={worst_inside} worst_frame={worst_frame} "
            f"nearest_torso_hand_mm={min_nearest * 1000:.2f} ground_min_z={min_z_all:.4f} "
            f"top_z={max_z_all:.4f} bbox=x[{bbox[0]:.4f},{bbox[1]:.4f}] y[{bbox[2]:.4f},{bbox[3]:.4f}] z[{bbox[4]:.4f},{bbox[5]:.4f}]")
        results.append({
            "action": act.name,
            "range": [f0, f1],
            "frames_checked": frames_checked,
            "worst_hand_verts_inside_torso": worst_inside,
            "worst_frame": worst_frame,
            "nearest_torso_hand_mm": round(min_nearest * 1000, 3),
            "ground_min_z": round(min_z_all, 5),
            "top_z": round(max_z_all, 5),
            "bbox": [round(v, 4) for v in bbox],
        })
        total_bbox = bbox if total_bbox is None else (
            min(total_bbox[0], bbox[0]), max(total_bbox[1], bbox[1]),
            min(total_bbox[2], bbox[2]), max(total_bbox[3], bbox[3]),
            min(total_bbox[4], bbox[4]), max(total_bbox[5], bbox[5]),
        )
    return results, total_bbox


def main() -> None:
    # 1) baseline
    bpy.ops.wm.open_mainfile(filepath=str(BASELINE))
    b_act_names = sorted(a.name for a in bpy.data.actions)
    log(f"BASELINE actions={b_act_names}")
    b_arm = bpy.data.objects.get("Bip01")
    b_mesh = bpy.data.objects.get("m006_hipoly_81_bones_opacity")
    if b_arm and b_mesh:
        bh, bt = dominant(b_mesh)
        b_actions = [a for a in bpy.data.actions if a.name.startswith("Idle_relaxed") or a.name.startswith("Walk_forwards")]
        b_actions.sort(key=lambda a: a.name)
        res, _bbox = scan(b_arm, b_mesh, b_actions, bh, bt, step=4, label="BASELINE")
        data["baseline"] = res
    else:
        log(f"BASELINE arm={b_arm} mesh={b_mesh}")

    # 2) candidate blend
    bpy.ops.wm.open_mainfile(filepath=str(CAND / "ECHO_candidate.blend"))
    arm = bpy.data.objects["Bip01"]
    mesh = bpy.data.objects["m006_hipoly_81_bones_opacity"]
    bpy.context.view_layer.update()
    log(f"CAND objects={[(o.name, o.type) for o in bpy.context.scene.objects]}")
    log(f"CAND actions={sorted(a.name for a in bpy.data.actions)}")
    mods = [(m.name, m.type, getattr(m, "object", None).name if getattr(m, "object", None) else None) for m in mesh.modifiers]
    bone_names = {b.name for b in arm.data.bones}
    groups = [g.name for g in mesh.vertex_groups]
    unweighted = sum(1 for v in mesh.data.vertices if sum(ge.weight for ge in v.groups) <= 1e-6)
    log(f"CAND rig bones={len(arm.data.bones)} verts={len(mesh.data.vertices)} polys={len(mesh.data.polygons)} vgroups={len(groups)} "
        f"unmatched={[g for g in groups if g not in bone_names]} unweighted={unweighted} mods={mods}")
    for mat in mesh.data.materials:
        nt = mat.node_tree
        tex = [(n.image.name if n.image else None, Path(bpy.path.abspath(n.image.filepath)).exists() if n.image else False) for n in nt.nodes if n.type == "TEX_IMAGE"]
        bsdf = next((n for n in nt.nodes if n.type == "BSDF_PRINCIPLED"), None)
        out = next((n for n in nt.nodes if n.type == "OUTPUT_MATERIAL"), None)
        log(f"CAND material {mat.name} textures={tex} principled_connected={bool(bsdf and out and bsdf.outputs['BSDF'].is_linked)} "
            f"basecolor={bool(bsdf and bsdf.inputs['Base Color'].is_linked)} normal={bool(bsdf and bsdf.inputs['Normal'].is_linked)} alpha={bool(bsdf and bsdf.inputs['Alpha'].is_linked)}")
    ch, ct = dominant(mesh)
    c_actions = [a for a in bpy.data.actions if a.name in ("ECHO_Idle", "ECHO_Walk")]
    c_actions.sort(key=lambda a: a.name)
    res, total_bbox = scan(arm, mesh, c_actions, ch, ct, step=1, label="CANDIDATE")
    data["candidate"] = res
    data["candidate_inclusive_bbox"] = [round(v, 4) for v in total_bbox] if total_bbox else None
    if total_bbox:
        log(f"CANDIDATE INCLUSIVE_BBOX x={total_bbox[0]:.4f}..{total_bbox[1]:.4f} y={total_bbox[2]:.4f}..{total_bbox[3]:.4f} z={total_bbox[4]:.4f}..{total_bbox[5]:.4f}")
        log(f"CANDIDATE DIMS width={total_bbox[1]-total_bbox[0]:.4f} depth={total_bbox[3]-total_bbox[2]:.4f} height={total_bbox[5]-total_bbox[4]:.4f}")

    # 3) GLB reimport
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(CAND / "ECHO_candidate.glb"))
    bpy.context.view_layer.update()
    objects = [(o.name, o.type) for o in bpy.data.objects]
    arms = [o for o in bpy.data.objects if o.type == "ARMATURE"]
    meshes = [o for o in bpy.data.objects if o.type == "MESH"]
    log(f"GLB objects={objects}")
    log(f"GLB armatures={[(a.name, len(a.data.bones)) for a in arms]} meshes={[(m.name, len(m.data.vertices), len(m.data.polygons), len(m.data.materials)) for m in meshes]}")
    log(f"GLB actions={[(a.name, tuple(round(x, 2) for x in a.frame_range)) for a in bpy.data.actions]}")
    log(f"GLB materials={[m.name for m in bpy.data.materials]} images={[(i.name, tuple(i.size)) for i in bpy.data.images if i.size[0] > 0]}")
    data["glb"] = {
        "objects": objects,
        "armature_bones": {a.name: len(a.data.bones) for a in arms},
        "meshes": {m.name: {"verts": len(m.data.vertices), "polys": len(m.data.polygons), "materials": len(m.data.materials)} for m in meshes},
        "actions": {a.name: [round(x, 2) for x in a.frame_range] for a in bpy.data.actions},
        "materials": sorted(m.name for m in bpy.data.materials),
        "images": {i.name: list(i.size) for i in bpy.data.images if i.size[0] > 0},
    }
    METRICS.write_text(json.dumps(data, indent=2) + "\n", encoding="utf-8")
    LOG.write_text("\n".join(lines) + "\n", encoding="utf-8")
    log("VERIFY_DONE")


if __name__ == "__main__":
    main()
