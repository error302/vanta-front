"""OPERATOR-04 independent verification of the ECHO cream/black variant.

Checks:
- original OPERATOR-03 blend/GLB and MIT source map hashes are unchanged;
- variant blend: rig binding, material links, complete hands, per-frame hand/torso
  clearance, inclusive bbox, visor binding and placement, idle/walk loop continuity,
  planted-foot speed (foot slide basis);
- variant GLB: container parse (meshes, primitives, triangles, skin, materials,
  images, animations), re-import, export budget against the original GLB.
Writes evidence/verify_log.txt and evidence/verify_metrics.json.
"""
from __future__ import annotations

import hashlib
import json
import math
import struct
from pathlib import Path

import bpy
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

SRC_ROOT = Path(r"C:\Users\user\Desktop\VANTA_FRONT_AGENT_PACK\local-work\art-sources")
OUT = SRC_ROOT / "OPERATOR-04_ECHO_VARIANT"
CAND = OUT / "candidate"
EVID = OUT / "evidence"
LOG = EVID / "verify_log.txt"
METRICS = EVID / "verify_metrics.json"
ORIG_DIR = SRC_ROOT / "OPERATOR-03_ECHO_CANDIDATE"
V_BLEND = CAND / "ECHO_variant_cream_black.blend"
V_GLB = CAND / "ECHO_variant_cream_black.glb"
O_BLEND = ORIG_DIR / "candidate" / "ECHO_candidate.blend"
O_GLB = ORIG_DIR / "candidate" / "ECHO_candidate.glb"
ROCK = SRC_ROOT / "ROCKETBOX_MIT_REVIEW" / "Textures"

HAND_KEYS = ("Hand", "Finger")
TORSO_KEYS = ("Pelvis", "Spine", "Clavicle", "Thigh", "Calf")
NEAR_CAP_M = 0.15

lines: list[str] = []
data: dict = {}


def log(msg: str) -> None:
    print(msg, flush=True)
    lines.append(msg)


def sha256(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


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


def measure_frame(mesh, is_hand, is_torso):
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
            Vector((1.0, 0.0, 0.0)), Vector((-1.0, 0.0, 0.0)),
            Vector((0.0, 1.0, 0.0)), Vector((0.0, -1.0, 0.0)),
            Vector((0.8, 0.5, 0.15)).normalized(), Vector((-0.8, -0.5, 0.15)).normalized(),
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
        bbox = (
            min(p.x for p in verts), max(p.x for p in verts),
            min(p.y for p in verts), max(p.y for p in verts),
            min(p.z for p in verts), max(p.z for p in verts),
        )
        return inside, min_dist, bbox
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


def bone_pose_snapshot(arm):
    snap = {}
    for pb in arm.pose.bones:
        m = arm.matrix_world @ pb.matrix
        snap[pb.name] = (m.translation.copy(), m.to_quaternion())
    return snap


def parse_glb(path: Path) -> dict:
    raw = path.read_bytes()
    magic, version, length = struct.unpack_from("<4sII", raw, 0)
    assert magic == b"glTF" and version == 2
    off = 12
    jlen, jtype = struct.unpack_from("<II", raw, off)
    assert jtype == 0x4E4F534A
    js = json.loads(raw[off + 8: off + 8 + jlen].decode("utf-8"))
    off = off + 8 + jlen
    blen, btype = struct.unpack_from("<II", raw, off)
    assert btype == 0x004E4942
    bin_chunk = raw[off + 8: off + 8 + blen]
    meshes = []
    total_tris = 0
    total_verts = 0
    for m in js.get("meshes", []):
        prims = []
        for p in m.get("primitives", []):
            tri = js["accessors"][p["indices"]]["count"] // 3 if "indices" in p else 0
            pos = js["accessors"][p["attributes"]["POSITION"]]["count"]
            total_tris += tri
            total_verts += pos
            prims.append({"triangles": tri, "verts": pos, "material": js["materials"][p["material"]]["name"] if "material" in p else None})
        meshes.append({"name": m.get("name"), "primitives": prims, "skinned": any("JOINTS_0" in p["attributes"] for p in m["primitives"])})
    imgs = []
    for im in js.get("images", []):
        bv = js["bufferViews"][im["bufferView"]]
        start = bv.get("byteOffset", 0)
        blob = bin_chunk[start:start + bv["byteLength"]]
        dims = None
        if blob[:8] == b"\x89PNG\r\n\x1a\n":
            w, h = struct.unpack_from(">II", blob, 16)
            dims = [w, h]
        imgs.append({"name": im.get("name"), "mime": im.get("mimeType"), "bytes": bv["byteLength"], "dims": dims})
    anims = []
    for a in js.get("animations", []):
        tmax = 0.0
        for s in a["samplers"]:
            acc = js["accessors"][s["input"]]
            if "max" in acc:
                tmax = max(tmax, acc["max"][0])
        anims.append({"name": a.get("name"), "channels": len(a["channels"]), "duration_s": round(tmax, 4)})
    return {
        "file_bytes": len(raw),
        "generator": js.get("asset", {}).get("generator"),
        "scenes": len(js.get("scenes", [])),
        "nodes": len(js.get("nodes", [])),
        "meshes": meshes,
        "mesh_count": len(meshes),
        "total_triangles": total_tris,
        "total_vert_positions": total_verts,
        "skins": [{"name": s.get("name"), "joints": len(s["joints"])} for s in js.get("skins", [])],
        "materials": [m.get("name") for m in js.get("materials", [])],
        "images": imgs,
        "image_count": len(imgs),
        "animations": anims,
        "animation_count": len(anims),
        "extensions_used": js.get("extensionsUsed", []),
    }


def main() -> None:
    # 1) originals untouched
    hashes = {
        "operator03_blend": sha256(O_BLEND),
        "operator03_glb": sha256(O_GLB),
        "mit_body_color": sha256(ROCK / "m006_body_color.tga"),
        "mit_body_normal": sha256(ROCK / "m006_body_normal.tga"),
        "mit_body_specular": sha256(ROCK / "m006_body_specular.tga"),
        "mit_head_color": sha256(ROCK / "m006_head_color.tga"),
        "mit_head_normal": sha256(ROCK / "m006_head_normal.tga"),
        "mit_head_specular": sha256(ROCK / "m006_head_specular.tga"),
        "mit_opacity_color": sha256(ROCK / "m006_opacity_color.tga"),
    }
    expected = {
        "operator03_blend": "d4254546365f68af60c9a463c0999c660a316d8d129a0383772f43e55525ce11",
        "operator03_glb": "02613842c94f8a2899d185eb946b2d5f04822c7f2e63175af708aaf9a6638945",
        "mit_body_color": "8dd7a0a1de383bd295f9f6f42b4ab484b2afa4ab920521a161bd18b18c3aae0f",
        "mit_body_normal": "1d5062e2c5012bca62c2090cf064c8e2d335daafb0ab62b431e47c628ad781a7",
        "mit_body_specular": "f3b693a9e7a6090f01a6e6f199eb9d53ba0b3f236ca596074fcb915d5bcfbc1f",
        "mit_head_color": "e889edd96192a396efec0bf0baed370fdff4a8d3b2efdc3809722eb19cd21941",
        "mit_head_normal": "ca51b8fd271751dd5b58493038c0ac4496c3c51a986d69541723a680ccbcf91b",
        "mit_head_specular": "dd4ca495955bab36c599030b880f78e8bb6f20d4112353298cdd8800d15a50ff",
        "mit_opacity_color": "3c5656dbad4872676c9469f6da09690c0e891148394165dda11b265cb2b014c0",
    }
    unchanged = {k: hashes[k] == expected[k] for k in expected}
    for k, v in hashes.items():
        log(f"HASH {k} {v} expected_match={unchanged.get(k)}")
    data["originals_unchanged"] = all(unchanged.values())
    data["original_hashes"] = hashes

    # 2) open variant blend
    bpy.ops.wm.open_mainfile(filepath=str(V_BLEND))
    arm = bpy.data.objects["Bip01"]
    mesh = bpy.data.objects["m006_hipoly_81_bones_opacity"]
    visor = bpy.data.objects["ECHO_Visor"]
    bpy.context.view_layer.update()
    log(f"VARIANT objects={[(o.name, o.type) for o in bpy.context.scene.objects]}")
    log(f"VARIANT actions={sorted(a.name for a in bpy.data.actions)}")
    data["variant_actions"] = sorted(a.name for a in bpy.data.actions)

    mods = [(m.name, m.type, getattr(m, "object", None).name if getattr(m, "object", None) else None) for m in mesh.modifiers]
    bone_names = {b.name for b in arm.data.bones}
    groups = [g.name for g in mesh.vertex_groups]
    unweighted = sum(1 for v in mesh.data.vertices if sum(ge.weight for ge in v.groups) <= 1e-6)
    max_infl = max(len([ge for ge in v.groups if ge.weight > 1e-4]) for v in mesh.data.vertices)
    rig_ok = any(m[1] == "ARMATURE" and m[2] == arm.name for m in mods) and all(g in bone_names for g in groups) and unweighted == 0
    log(f"VARIANT rig bones={len(arm.data.bones)} verts={len(mesh.data.vertices)} polys={len(mesh.data.polygons)} vgroups={len(groups)} "
        f"unmatched={[g for g in groups if g not in bone_names]} unweighted={unweighted} max_influences={max_infl} uv_layers={len(mesh.data.uv_layers)} mods={mods} RIG_BINDING_OK={rig_ok}")
    data["rig"] = {
        "bones": len(arm.data.bones), "vertices": len(mesh.data.vertices), "polygons": len(mesh.data.polygons),
        "vertex_groups": len(groups), "unweighted": unweighted, "max_influences": max_infl,
        "uv_layers": len(mesh.data.uv_layers), "modifiers": mods, "binding_ok": rig_ok,
    }
    # geometry identical to original approved mesh?
    orig_polys = 8684
    orig_verts = 4752
    log(f"VARIANT mesh_matches_original counts_ok={len(mesh.data.vertices) == orig_verts and len(mesh.data.polygons) == orig_polys}")
    data["mesh_unchanged"] = len(mesh.data.vertices) == orig_verts and len(mesh.data.polygons) == orig_polys

    # materials
    mat_rows = []
    for mat in mesh.data.materials:
        nt = mat.node_tree
        tex = []
        for n in nt.nodes:
            if n.type == "TEX_IMAGE" and n.image:
                ab = Path(bpy.path.abspath(n.image.filepath))
                tex.append({
                    "image": n.image.name,
                    "rel": n.image.filepath,
                    "exists": ab.exists() and ab.stat().st_size > 0,
                    "cs": n.image.colorspace_settings.name,
                    "size": list(n.image.size),
                    "linked": n.outputs["Color"].is_linked,
                })
        bsdf = next((n for n in nt.nodes if n.type == "BSDF_PRINCIPLED"), None)
        outn = next((n for n in nt.nodes if n.type == "OUTPUT_MATERIAL"), None)
        row = {
            "material": mat.name,
            "textures": tex,
            "principled_to_output": bool(bsdf and outn and bsdf.outputs["BSDF"].is_linked),
            "basecolor": bool(bsdf and bsdf.inputs["Base Color"].is_linked),
            "normal": bool(bsdf and bsdf.inputs["Normal"].is_linked),
            "alpha": bool(bsdf and bsdf.inputs["Alpha"].is_linked),
        }
        mat_rows.append(row)
        log(f"MATLINK {mat.name} textures={[(t['image'], t['exists'], t['linked'], t['size']) for t in tex]} "
            f"principled_to_output={row['principled_to_output']} basecolor={row['basecolor']} normal={row['normal']} alpha={row['alpha']}")
    data["materials"] = mat_rows
    data["material_links_ok"] = all(
        all(t["exists"] and t["linked"] for t in r["textures"]) and r["principled_to_output"] and r["basecolor"]
        for r in mat_rows
    )
    log(f"VARIANT material_links_ok={data['material_links_ok']}")

    # visor binding and clearance from face
    vgroups = [(g.name, sum(1 for v in visor.data.vertices if any(ge.group == g.index and ge.weight > 0.99 for ge in v.groups))) for g in visor.vertex_groups]
    vmods = [(m.name, m.type, getattr(m, "object", None).name if getattr(m, "object", None) else None) for m in visor.modifiers]
    vz = [v.co.z for v in visor.data.vertices]
    log(f"VISOR verts={len(visor.data.vertices)} polys={len(visor.data.polygons)} vgroups={vgroups} mods={vmods} z={min(vz):.4f}..{max(vz):.4f}")
    data["visor"] = {
        "vertices": len(visor.data.vertices), "polygons": len(visor.data.polygons),
        "vertex_groups": vgroups, "modifiers": vmods,
        "rest_z_range": [round(min(vz), 4), round(max(vz), 4)],
        "materials": [m.name for m in visor.data.materials],
        "fully_weighted_to_head": bool(vgroups and vgroups[0][0] == "Bip01 Head" and vgroups[0][1] == len(visor.data.vertices)),
        "above_eye_line": min(vz) > 1.78,
    }

    ch, ct = dominant(mesh)
    hand_count = sum(ch)
    log(f"VARIANT hands: hand_dominant_verts={hand_count} torso_dominant_verts={sum(ct)} "
        f"hand_groups={sorted(g for g in groups if any(k in g for k in HAND_KEYS))}")
    data["hands"] = {
        "hand_dominant_verts": hand_count,
        "hand_groups": sorted(g for g in groups if any(k in g for k in HAND_KEYS)),
        "complete": hand_count == 818,
    }

    # 3) per-frame scan: clearance, grounding, bbox, loop continuity, foot travel
    actions = sorted([a for a in bpy.data.actions if a.name in ("ECHO_Idle", "ECHO_Walk")], key=lambda a: a.name)
    scan = {}
    total_bbox = None
    for act in actions:
        set_action(arm, act)
        f0 = int(round(act.frame_range[0]))
        f1 = int(math.floor(act.frame_range[1]))
        frames = list(range(f0, f1 + 1))
        worst_inside = 0
        worst_frame = f0
        min_nearest = 999.0
        min_z = 999.0
        max_z = -999.0
        bbox = None
        snap0 = snap1 = None
        prev = None
        max_joint_step = 0.0
        max_joint_rot_step_deg = 0.0
        foot_z = {"Bip01 L Foot": [], "Bip01 R Foot": []}
        foot_y = {"Bip01 L Foot": [], "Bip01 R Foot": []}
        toe_y = {"Bip01 L Toe0": [], "Bip01 R Toe0": []}
        for frame in frames:
            bpy.context.scene.frame_set(frame)
            bpy.context.view_layer.update()
            inside, nearest, fb = measure_frame(mesh, ch, ct)
            if inside > worst_inside:
                worst_inside = inside
                worst_frame = frame
            min_nearest = min(min_nearest, nearest)
            min_z = min(min_z, fb[4])
            max_z = max(max_z, fb[5])
            bbox = fb if bbox is None else (
                min(bbox[0], fb[0]), max(bbox[1], fb[1]),
                min(bbox[2], fb[2]), max(bbox[3], fb[3]),
                min(bbox[4], fb[4]), max(bbox[5], fb[5]),
            )
            snap = bone_pose_snapshot(arm)
            if frame == f0:
                snap0 = snap
            if frame == f1:
                snap1 = snap
            if prev is not None:
                for name, (loc, quat) in snap.items():
                    ploc, pquat = prev[name]
                    max_joint_step = max(max_joint_step, (loc - ploc).length)
                    ang = pquat.rotation_difference(quat).angle
                    if ang > math.pi:
                        ang = 2 * math.pi - ang
                    max_joint_rot_step_deg = max(max_joint_rot_step_deg, math.degrees(ang))
            prev = snap
            for bn in foot_z:
                p = arm.matrix_world @ arm.pose.bones[bn].head
                foot_z[bn].append(round(p.z, 4))
                foot_y[bn].append(round(p.y, 4))
            for bn in toe_y:
                p = arm.matrix_world @ arm.pose.bones[bn].head
                toe_y[bn].append(round(p.y, 4))
        # loop seam: last frame vs first frame
        max_seam_pos = 0.0
        max_seam_rot = 0.0
        worst_bone = None
        for name in snap0:
            l0, q0 = snap0[name]
            l1, q1 = snap1[name]
            dp = (l1 - l0).length
            dr = math.degrees(q0.rotation_difference(q1).angle)
            if dr > 180:
                dr = 360 - dr
            if dp > max_seam_pos:
                max_seam_pos = dp
                worst_bone = name
            max_seam_rot = max(max_seam_rot, dr)
        log(f"VARIANT {act.name} range={f0}..{f1} frames={len(frames)} hand_verts_inside_torso_worst={worst_inside} "
            f"worst_frame={worst_frame} nearest_torso_hand_mm={min_nearest * 1000:.2f} ground_min_z={min_z:.4f} top_z={max_z:.4f} "
            f"bbox=x[{bbox[0]:.4f},{bbox[1]:.4f}] y[{bbox[2]:.4f},{bbox[3]:.4f}] z[{bbox[4]:.4f},{bbox[5]:.4f}]")
        log(f"VARIANT {act.name} LOOP seam_frame_{f1}_vs_{f0} max_joint_pos_delta_mm={max_seam_pos * 1000:.3f} "
            f"worst_bone={worst_bone} max_joint_rot_delta_deg={max_seam_rot:.3f} "
            f"max_per_frame_joint_step_mm={max_joint_step * 1000:.2f} max_per_frame_joint_rot_deg={max_joint_rot_step_deg:.2f}")
        # foot slide basis: for each frame, the lower foot is planted; its horizontal speed toward +Y
        fps = bpy.context.scene.render.fps
        fz_min = {bn: min(foot_z[bn]) for bn in foot_z}
        stance_speeds = []
        contact_counts = {"Bip01 L Foot": 0, "Bip01 R Foot": 0}
        for i in range(1, len(frames)):
            for bn in ("Bip01 L Foot", "Bip01 R Foot"):
                other = "Bip01 R Foot" if bn.endswith("L Foot") else "Bip01 L Foot"
                if foot_z[bn][i] <= fz_min[bn] + 0.02 and foot_z[bn][i] <= foot_z[other][i] + 0.01:
                    stance_speeds.append((foot_y[bn][i] - foot_y[bn][i - 1]) * fps)
                    contact_counts[bn] += 1
        stance_mean = sum(stance_speeds) / len(stance_speeds) if stance_speeds else 0.0
        stance_min = min(stance_speeds) if stance_speeds else 0.0
        stance_max = max(stance_speeds) if stance_speeds else 0.0
        log(f"VARIANT {act.name} FEET fps={fps} foot_z_min_l={min(foot_z['Bip01 L Foot']):.4f} foot_z_min_r={min(foot_z['Bip01 R Foot']):.4f} "
            f"foot_y_range_l={max(foot_y['Bip01 L Foot']) - min(foot_y['Bip01 L Foot']):.4f} foot_y_range_r={max(foot_y['Bip01 R Foot']) - min(foot_y['Bip01 R Foot']):.4f} "
            f"stance_samples={len(stance_speeds)} contacts_lr={contact_counts['Bip01 L Foot']}/{contact_counts['Bip01 R Foot']} "
            f"stance_speed_y_m_s mean={stance_mean:.3f} min={stance_min:.3f} max={stance_max:.3f} (criterion: foot_z <= own_min + 0.02 m and within 0.01 m of the other foot)")
        scan[act.name] = {
            "range": [f0, f1],
            "frames": len(frames),
            "worst_hand_verts_inside_torso": worst_inside,
            "worst_frame": worst_frame,
            "nearest_torso_hand_mm": round(min_nearest * 1000, 3),
            "ground_min_z": round(min_z, 5),
            "top_z": round(max_z, 5),
            "bbox": [round(v, 4) for v in bbox],
            "loop_seam": {
                "compared_frames": [f1, f0],
                "max_joint_position_delta_mm": round(max_seam_pos * 1000, 3),
                "worst_bone": worst_bone,
                "max_joint_rotation_delta_deg": round(max_seam_rot, 3),
                "max_per_frame_joint_step_mm": round(max_joint_step * 1000, 2),
                "max_per_frame_joint_rotation_deg": round(max_joint_rot_step_deg, 2),
            },
            "feet": {
                "fps": fps,
                "foot_z_min": {"L": min(foot_z["Bip01 L Foot"]), "R": min(foot_z["Bip01 R Foot"])},
                "foot_y_range": {
                    "L": round(max(foot_y["Bip01 L Foot"]) - min(foot_y["Bip01 L Foot"]), 4),
                    "R": round(max(foot_y["Bip01 R Foot"]) - min(foot_y["Bip01 R Foot"]), 4),
                },
                "toe_y_range": {
                    "L": round(max(toe_y["Bip01 L Toe0"]) - min(toe_y["Bip01 L Toe0"]), 4),
                    "R": round(max(toe_y["Bip01 R Toe0"]) - min(toe_y["Bip01 R Toe0"]), 4),
                },
                "stance_samples": len(stance_speeds),
                "contacts_lr": [contact_counts["Bip01 L Foot"], contact_counts["Bip01 R Foot"]],
                "mean_stance_speed_y_m_s": round(stance_mean, 3),
                "min_stance_speed_y_m_s": round(stance_min, 3),
                "max_stance_speed_y_m_s": round(stance_max, 3),
            },
        }
        total_bbox = bbox if total_bbox is None else (
            min(total_bbox[0], bbox[0]), max(total_bbox[1], bbox[1]),
            min(total_bbox[2], bbox[2]), max(total_bbox[3], bbox[3]),
            min(total_bbox[4], bbox[4]), max(total_bbox[5], bbox[5]),
        )
    data["scan"] = scan
    data["inclusive_bbox"] = [round(v, 4) for v in total_bbox]
    log(f"VARIANT INCLUSIVE_BBOX x={total_bbox[0]:.4f}..{total_bbox[1]:.4f} y={total_bbox[2]:.4f}..{total_bbox[3]:.4f} z={total_bbox[4]:.4f}..{total_bbox[5]:.4f}")
    log(f"VARIANT INCLUSIVE_DIMS width={total_bbox[1] - total_bbox[0]:.4f} depth={total_bbox[3] - total_bbox[2]:.4f} height={total_bbox[5] - total_bbox[4]:.4f}")

    # visor follows head in motion
    set_action(arm, bpy.data.actions["ECHO_Walk"])
    vis_pos = []
    for frame in (0, 16, 31):
        bpy.context.scene.frame_set(frame)
        bpy.context.view_layer.update()
        deps = bpy.context.evaluated_depsgraph_get()
        ve = visor.evaluated_get(deps)
        vm = ve.to_mesh()
        mw = ve.matrix_world
        c = sum((mw @ v.co for v in vm.vertices), Vector()) / len(vm.vertices)
        vis_pos.append((frame, [round(x, 4) for x in c]))
        ve.to_mesh_clear()
    log(f"VISOR follows_walk_head={vis_pos}")
    data["visor"]["walk_centroids"] = vis_pos

    # 4) GLB container + reimport
    glb_v = parse_glb(V_GLB)
    glb_o = parse_glb(O_GLB)
    log(f"GLB_VARIANT bytes={glb_v['file_bytes']} meshes={glb_v['mesh_count']} tris={glb_v['total_triangles']} "
        f"skins={glb_v['skins']} materials={glb_v['materials']} images={[(i['name'], i['dims'], i['bytes']) for i in glb_v['images']]} "
        f"animations={glb_v['animations']}")
    log(f"GLB_ORIGINAL bytes={glb_o['file_bytes']} meshes={glb_o['mesh_count']} tris={glb_o['total_triangles']} "
        f"skins={glb_o['skins']} materials={glb_o['materials']} images={[(i['name'], i['dims'], i['bytes']) for i in glb_o['images']]} "
        f"animations={glb_o['animations']}")
    data["glb_variant"] = glb_v
    data["glb_original"] = glb_o

    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(V_GLB))
    bpy.context.view_layer.update()
    imp_objs = [(o.name, o.type) for o in bpy.data.objects]
    imp_meshes = {o.name: (len(o.data.vertices), len(o.data.polygons), len(o.data.materials)) for o in bpy.data.objects if o.type == "MESH"}
    imp_arms = {o.name: len(o.data.bones) for o in bpy.data.objects if o.type == "ARMATURE"}
    imp_acts = {a.name: [round(x, 2) for x in a.frame_range] for a in bpy.data.actions}
    log(f"GLB_REIMPORT objects={imp_objs} meshes={imp_meshes} armatures={imp_arms} actions={imp_acts}")
    data["glb_reimport"] = {"objects": imp_objs, "meshes": imp_meshes, "armatures": imp_arms, "actions": imp_acts}

    # 5) budget summary vs original
    budget = {
        "original_glb_bytes": glb_o["file_bytes"],
        "variant_glb_bytes": glb_v["file_bytes"],
        "delta_bytes": glb_v["file_bytes"] - glb_o["file_bytes"],
        "original_tris": glb_o["total_triangles"],
        "variant_tris": glb_v["total_triangles"],
        "character_tris": glb_o["total_triangles"],
        "visor_tris": glb_v["total_triangles"] - glb_o["total_triangles"],
        "textures_2048": sum(1 for i in glb_v["images"] if i["dims"] == [2048, 2048]),
        "texture_bytes_total": sum(i["bytes"] for i in glb_v["images"]),
        "skin_joints": glb_v["skins"][0]["joints"] if glb_v["skins"] else 0,
        "reference_limits": {
            "roblox_meshpart_triangles_per_mesh": 20000,
            "note": "Variant character mesh tris unchanged from approved baseline; visor is a small second skinned mesh. Textures stay at authored 2048x2048 (no reduction).",
        },
    }
    data["budget"] = budget
    log(f"BUDGET {json.dumps(budget)}")

    METRICS.write_text(json.dumps(data, indent=2) + "\n", encoding="utf-8")
    LOG.write_text("\n".join(lines) + "\n", encoding="utf-8")
    log("VERIFY_DONE")


if __name__ == "__main__":
    main()
