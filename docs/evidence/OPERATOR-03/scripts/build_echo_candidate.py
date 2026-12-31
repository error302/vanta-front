"""OPERATOR-03 ECHO candidate builder — repair Rocketbox Male_Adult_04 idle/walk.

Reads the preserved MIT Rocketbox FBX/textures and CC0 KinemIQ clips.
Writes only under local-work/art-sources/OPERATOR-03_ECHO_CANDIDATE/.

Retarget method:
- Source clip GLBs are animated EMPTY skeletons (no armature).
- Each frame reads source joint world positions directly.
- Target Rocketbox pose bones are aimed along the source joint directions,
  preserving the target rest roll; no intermediate driver armature.
- A small world-space arm clearance correction (abduction + elbow flexion) is
  applied to both arms, then the lowest mesh point is planted to Z=0.
- Measurements: rig binding, material image links, hand-vs-torso clearance,
  inclusive evaluated bounding box over all baked frames.
"""
from __future__ import annotations

import json
import math
from pathlib import Path

import bpy
from mathutils import Matrix, Quaternion, Vector
from mathutils.bvhtree import BVHTree

ROOT = Path(r"C:\Users\user\Desktop\VANTA_FRONT_AGENT_PACK\local-work\art-sources")
SRC = ROOT / "ROCKETBOX_MIT_REVIEW"
TEX = SRC / "Textures"
FBX = SRC / "Export" / "Male_Adult_04.fbx"
KINEMIQ = ROOT / "KINEMIQ_CC0_NEUTRAL_LOCmotion"
OUT = ROOT / "OPERATOR-03_ECHO_CANDIDATE"
CAND = OUT / "candidate"
EVID = OUT / "evidence"
BLEND = CAND / "ECHO_candidate.blend"
GLB = CAND / "ECHO_candidate.glb"
LOG = EVID / "build_log.txt"
METRICS = EVID / "build_metrics.json"

ABDUCTION = math.radians(4.0)
ELBOW_FLEX = math.radians(6.0)
PEN_THRESHOLD_M = 0.004
NEAR_CONTACT_CAP_M = 0.15

# source aim joint -> (target bone, target child bone used for aim direction)
AIM = [
    ("pelvis", "Bip01 Pelvis", "Bip01 Spine"),
    ("spine_01", "Bip01 Spine", "Bip01 Spine1"),
    ("spine_02", "Bip01 Spine1", "Bip01 Spine2"),
    ("spine_03", "Bip01 Spine2", "Bip01 Neck"),
    ("neck_01", "Bip01 Neck", "Bip01 Head"),
    ("clavicle_l", "Bip01 L Clavicle", "Bip01 L UpperArm"),
    ("upperarm_l", "Bip01 L UpperArm", "Bip01 L Forearm"),
    ("lowerarm_l", "Bip01 L Forearm", "Bip01 L Hand"),
    ("hand_l", "Bip01 L Hand", "Bip01 L Finger2"),
    ("clavicle_r", "Bip01 R Clavicle", "Bip01 R UpperArm"),
    ("upperarm_r", "Bip01 R UpperArm", "Bip01 R Forearm"),
    ("lowerarm_r", "Bip01 R Forearm", "Bip01 R Hand"),
    ("hand_r", "Bip01 R Hand", "Bip01 R Finger2"),
    ("thigh_l", "Bip01 L Thigh", "Bip01 L Calf"),
    ("calf_l", "Bip01 L Calf", "Bip01 L Foot"),
    ("foot_l", "Bip01 L Foot", "Bip01 L Toe0"),
    ("thigh_r", "Bip01 R Thigh", "Bip01 R Calf"),
    ("calf_r", "Bip01 R Calf", "Bip01 R Foot"),
    ("foot_r", "Bip01 R Foot", "Bip01 R Toe0"),
]

CLIPS = {
    "ECHO_Idle": ("Idle_relaxed", "Idle_relaxed.glb"),
    "ECHO_Walk": ("Walk_forwards", "Walk_forwards.glb"),
}

LOG_LINES: list[str] = []
METRICS_DATA: dict = {}


def log(msg: str) -> None:
    print(msg, flush=True)
    LOG_LINES.append(msg)


def reset_scene() -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)


def reset_pose(arm) -> None:
    for bone in arm.pose.bones:
        bone.rotation_mode = "QUATERNION"
        bone.matrix_basis = Matrix.Identity(4)
        bone.location = (0.0, 0.0, 0.0)
        bone.scale = (1.0, 1.0, 1.0)
        bone.rotation_quaternion = (1.0, 0.0, 0.0, 0.0)
    bpy.context.view_layer.update()


def load_image(filename: str, colorspace: str):
    path = TEX / filename
    if not path.exists():
        raise FileNotFoundError(path)
    img = bpy.data.images.load(str(path), check_existing=True)
    img.colorspace_settings.name = colorspace
    img.reload()
    log(f"TEX {filename} size={tuple(img.size)} cs={img.colorspace_settings.name} file={path.name}")
    return img


def rebuild_material(mat, color_name: str, normal_name: str | None, spec_name: str | None, opacity: bool) -> None:
    mat.use_nodes = True
    mat.blend_method = "HASHED" if opacity else "OPAQUE"
    if hasattr(mat, "shadow_method"):
        mat.shadow_method = "HASHED" if opacity else "OPAQUE"
    nt = mat.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    out.location = (400, 0)
    bsdf.location = (80, 0)
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])
    color = nt.nodes.new("ShaderNodeTexImage")
    color.image = load_image(color_name, "sRGB")
    color.location = (-420, 160)
    nt.links.new(color.outputs["Color"], bsdf.inputs["Base Color"])
    if opacity:
        nt.links.new(color.outputs["Alpha"], bsdf.inputs["Alpha"])
        bsdf.inputs["Roughness"].default_value = 0.55
    else:
        bsdf.inputs["Roughness"].default_value = 0.62
    if normal_name:
        ntex = nt.nodes.new("ShaderNodeTexImage")
        ntex.image = load_image(normal_name, "Non-Color")
        ntex.location = (-420, -80)
        nmap = nt.nodes.new("ShaderNodeNormalMap")
        nmap.location = (-160, -80)
        nt.links.new(ntex.outputs["Color"], nmap.inputs["Color"])
        nt.links.new(nmap.outputs["Normal"], bsdf.inputs["Normal"])
    if spec_name:
        stex = nt.nodes.new("ShaderNodeTexImage")
        stex.image = load_image(spec_name, "Non-Color")
        stex.location = (-420, -280)
        inv = nt.nodes.new("ShaderNodeInvert")
        inv.location = (-160, -280)
        nt.links.new(stex.outputs["Color"], inv.inputs["Color"])
        nt.links.new(inv.outputs["Color"], bsdf.inputs["Roughness"])
    if "Specular IOR Level" in bsdf.inputs:
        bsdf.inputs["Specular IOR Level"].default_value = 0.35


def relink_and_verify_materials() -> None:
    mapping = {
        "m006_body": ("m006_body_color.tga", "m006_body_normal.tga", "m006_body_specular.tga", False),
        "m006_head": ("m006_head_color.tga", "m006_head_normal.tga", "m006_head_specular.tga", False),
        "m006_opacity": ("m006_opacity_color.tga", None, None, True),
    }
    for mat in bpy.data.materials:
        spec = mapping.get(mat.name)
        if spec is None:
            continue
        rebuild_material(mat, *spec)
        log(f"MAT_REBUILT {mat.name}")
    # verify every image texture node in the three materials points to a real file
    links = []
    for mat in bpy.data.materials:
        if mat.name not in mapping:
            log(f"MAT_UNEXPECTED {mat.name}")
            continue
        nt = mat.node_tree
        tex_nodes = [n for n in nt.nodes if n.type == "TEX_IMAGE"]
        for n in tex_nodes:
            img = n.image
            ok = bool(img and img.filepath and Path(img.filepath).exists() and Path(img.filepath).stat().st_size > 0)
            log(f"MATLINK {mat.name} image={img.name if img else None} exists={ok} cs={img.colorspace_settings.name if img else None}"
                f" size={tuple(img.size) if img else None} link={'LINKED' if n.outputs['Color'].is_linked else 'UNLINKED'}")
            links.append(ok and n.outputs["Color"].is_linked)
        # verify base color/normal connected to principled
        bsdf = next((n for n in nt.nodes if n.type == "BSDF_PRINCIPLED"), None)
        out = next((n for n in nt.nodes if n.type == "OUTPUT_MATERIAL"), None)
        connected = bool(bsdf and out and bsdf.outputs["BSDF"].is_linked and bsdf.inputs["Base Color"].is_linked)
        log(f"MATNODE {mat.name} principled_to_output={connected} basecolor_linked={bsdf.inputs['Base Color'].is_linked if bsdf else None} "
            f"normal_linked={bsdf.inputs['Normal'].is_linked if bsdf else None} alpha_linked={bsdf.inputs['Alpha'].is_linked if bsdf else None}")
    METRICS_DATA["materials"] = {
        "image_links_ok": all(links),
        "image_link_count": len(links),
        "materials": sorted(m.name for m in bpy.data.materials if m.name in mapping),
    }


def verify_rig(mesh, arm) -> dict:
    mods = [(m.name, m.type, getattr(m, "object", None).name if getattr(m, "object", None) else None) for m in mesh.modifiers]
    bone_names = {b.name for b in arm.data.bones}
    group_names = [g.name for g in mesh.vertex_groups]
    matched = [g for g in group_names if g in bone_names]
    unmatched = [g for g in group_names if g not in bone_names]
    unweighted = 0
    max_influences = 0
    for v in mesh.data.vertices:
        total = sum(ge.weight for ge in v.groups)
        if total <= 1e-6:
            unweighted += 1
        max_influences = max(max_influences, len([ge for ge in v.groups if ge.weight > 1e-4]))
    log(f"RIG arm={arm.name} bones={len(arm.data.bones)} mesh={mesh.name} verts={len(mesh.data.vertices)} polys={len(mesh.data.polygons)}")
    log(f"RIG modifiers={mods}")
    log(f"RIG vgroups={len(group_names)} matched_bones={len(matched)} unmatched={unmatched}")
    log(f"RIG unweighted_verts={unweighted} max_influences={max_influences} uv_layers={len(mesh.data.uv_layers)}")
    bind_ok = any(m[1] == "ARMATURE" and m[2] == arm.name for m in mods) and len(matched) == len(group_names) and unweighted == 0
    log(f"RIG_BINDING_OK {bind_ok}")
    return {
        "mesh": mesh.name,
        "armature": arm.name,
        "bones": len(arm.data.bones),
        "vertices": len(mesh.data.vertices),
        "polygons": len(mesh.data.polygons),
        "vertex_groups": len(group_names),
        "unmatched_groups": unmatched,
        "unweighted_vertices": unweighted,
        "max_influences": max_influences,
        "uv_layers": len(mesh.data.uv_layers),
        "modifiers": mods,
        "binding_ok": bind_ok,
    }


def dominant_groups(mesh) -> list[str]:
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
    return dom


HAND_KEYS = ("Hand", "Finger")
TORSO_KEYS = ("Pelvis", "Spine", "Clavicle", "Thigh", "Calf")
HEAD_FOOT_KEYS = ("Head", "Toe", "Foot", "Eye", "Mouth", "Lip", "Jaw", "Nose", "Brow", "Cheek", "Tongue")


def classify(dom: list[str]):
    is_hand = [any(k in n for k in HAND_KEYS) for n in dom]
    is_torso = [any(k in n for k in TORSO_KEYS) and not any(k in n for k in HAND_KEYS) for n in dom]
    return is_hand, is_torso


def clearance_at_frame(mesh, is_hand, is_torso) -> tuple[float, int]:
    deps = bpy.context.evaluated_depsgraph_get()
    eobj = mesh.evaluated_get(deps)
    em = eobj.to_mesh()
    try:
        mw = eobj.matrix_world
        verts = [mw @ v.co for v in em.vertices]
        polys = []
        poly_ids = []
        for pi, p in enumerate(em.polygons):
            vi = p.vertices
            if any(is_hand[i] for i in vi):
                continue
            if any(is_torso[i] for i in vi):
                polys.append(tuple(vi))
                poly_ids.append(pi)
        if not polys:
            return 999.0, 0
        bvh = BVHTree.FromPolygons(verts, polys, all_triangles=False)
        ray_dirs = [
            Vector((1.0, 0.0, 0.0)), Vector((-1.0, 0.0, 0.0)),
            Vector((0.0, 1.0, 0.0)), Vector((0.0, -1.0, 0.0)),
            Vector((0.8, 0.5, 0.15)).normalized(), Vector((-0.8, -0.5, 0.15)).normalized(),
        ]
        min_dist = NEAR_CONTACT_CAP_M
        inside = 0
        for i, p in enumerate(verts):
            if not is_hand[i]:
                continue
            loc, _normal, _idx, dist = bvh.find_nearest(p)
            if loc is None or dist > NEAR_CONTACT_CAP_M:
                continue
            if dist < min_dist:
                min_dist = dist
            odd_votes = 0
            for d in ray_dirs:
                origin = p + d * 1e-4
                hits = 0
                for _ in range(32):
                    hit, _n, _f, _d = bvh.ray_cast(origin, d)
                    if hit is None:
                        break
                    hits += 1
                    origin = hit + d * 1e-4
                if hits % 2 == 1:
                    odd_votes += 1
            if odd_votes >= 4:
                inside += 1
        return min_dist, inside
    finally:
        eobj.to_mesh_clear()


def import_clip(clip_file: str):
    before_obj = set(bpy.data.objects)
    before_act = set(bpy.data.actions)
    bpy.ops.import_scene.gltf(filepath=str(KINEMIQ / clip_file))
    bpy.context.view_layer.update()
    new_objs = [o for o in bpy.data.objects if o not in before_obj]
    new_acts = [a for a in bpy.data.actions if a not in before_act]
    empties = {}
    for o in new_objs:
        if o.type == "EMPTY":
            empties.setdefault(o.name.split(".")[0], o)
    act = new_acts[0] if new_acts else None
    f0, f1 = 0, 60
    if act:
        f0 = int(round(act.frame_range[0]))
        f1 = int(math.floor(act.frame_range[1]))
    else:
        for o in new_objs:
            if o.animation_data and o.animation_data.action:
                fr = o.animation_data.action.frame_range
                f0 = int(round(fr[0]))
                f1 = int(math.floor(fr[1]))
    return new_objs, new_acts, empties, f0, f1


def aim_bone(arm, dst: str, child_dst: str, desired: Vector) -> None:
    pb = arm.pose.bones[dst]
    head = arm.matrix_world @ pb.head
    child = arm.pose.bones.get(child_dst)
    tail = arm.matrix_world @ child.head if child else arm.matrix_world @ pb.tail
    cur = tail - head
    if cur.length < 1e-6 or desired.length < 1e-6:
        return
    swing = cur.normalized().rotation_difference(desired.normalized())
    current = arm.matrix_world @ pb.matrix
    new_rot = swing @ current.to_quaternion()
    scale = current.to_scale()
    desired_mat = Matrix.LocRotScale(current.translation, new_rot, scale)
    pb.matrix = arm.matrix_world.inverted() @ desired_mat
    bpy.context.view_layer.update()


def apply_world_delta(arm, bone: str, q_delta: Quaternion) -> None:
    pb = arm.pose.bones[bone]
    current = arm.matrix_world @ pb.matrix
    new_rot = q_delta @ current.to_quaternion()
    scale = current.to_scale()
    desired_mat = Matrix.LocRotScale(current.translation, new_rot, scale)
    pb.matrix = arm.matrix_world.inverted() @ desired_mat
    bpy.context.view_layer.update()


def pose_target(arm, empties, is_hand, is_torso, mesh) -> tuple[float, int]:
    reset_pose(arm)
    pos = {}
    for src_name, _dst, _child in AIM:
        e = empties.get(src_name)
        if e is not None:
            pos[src_name] = e.matrix_world.translation.copy()
    for src_name, dst, child_dst in AIM:
        if src_name not in pos or dst not in arm.pose.bones:
            continue
        sc = SRC_CHILD.get(src_name)
        if sc is None or sc not in pos:
            continue
        desired = pos[sc] - pos[src_name]
        if desired.length < 1e-5:
            continue
        aim_bone(arm, dst, child_dst, desired)
    # arm clearance: gentle abduction away from jacket plus slight elbow flexion
    left_y = Quaternion((0.0, 1.0, 0.0), -ABDUCTION)
    right_y = Quaternion((0.0, 1.0, 0.0), ABDUCTION)
    elbow_x = Quaternion((1.0, 0.0, 0.0), -ELBOW_FLEX)
    apply_world_delta(arm, "Bip01 L UpperArm", left_y)
    apply_world_delta(arm, "Bip01 R UpperArm", right_y)
    apply_world_delta(arm, "Bip01 L Forearm", elbow_x)
    apply_world_delta(arm, "Bip01 R Forearm", elbow_x)
    bpy.context.view_layer.update()
    # plant lowest evaluated vertex to Z=0
    deps = bpy.context.evaluated_depsgraph_get()
    eobj = mesh.evaluated_get(deps)
    em = eobj.to_mesh()
    try:
        mw = eobj.matrix_world
        lowest = min((mw @ v.co).z for v in em.vertices)
    finally:
        eobj.to_mesh_clear()
    arm.location.z -= lowest
    bpy.context.view_layer.update()
    return clearance_at_frame(mesh, is_hand, is_torso)


SRC_CHILD = {src: child for src, _dst, child in [
    ("pelvis", "", "spine_01"),
    ("spine_01", "", "spine_02"),
    ("spine_02", "", "spine_03"),
    ("spine_03", "", "neck_01"),
    ("neck_01", "", "Head"),
    ("clavicle_l", "", "upperarm_l"),
    ("upperarm_l", "", "lowerarm_l"),
    ("lowerarm_l", "", "hand_l"),
    ("hand_l", "", "middle_01_l"),
    ("clavicle_r", "", "upperarm_r"),
    ("upperarm_r", "", "lowerarm_r"),
    ("lowerarm_r", "", "hand_r"),
    ("hand_r", "", "middle_01_r"),
    ("thigh_l", "", "calf_l"),
    ("calf_l", "", "foot_l"),
    ("foot_l", "", "ball_l"),
    ("thigh_r", "", "calf_r"),
    ("calf_r", "", "foot_r"),
    ("foot_r", "", "ball_r"),
]}


def bbox_union(a, b):
    return (
        min(a[0], b[0]), max(a[1], b[1]),
        min(a[2], b[2]), max(a[3], b[3]),
        min(a[4], b[4]), max(a[5], b[5]),
    )


def eval_bbox(mesh) -> tuple[float, ...]:
    deps = bpy.context.evaluated_depsgraph_get()
    eobj = mesh.evaluated_get(deps)
    em = eobj.to_mesh()
    try:
        mw = eobj.matrix_world
        xs = ys = zs = None
        pts = [mw @ v.co for v in em.vertices]
        return (
            min(p.x for p in pts), max(p.x for p in pts),
            min(p.y for p in pts), max(p.y for p in pts),
            min(p.z for p in pts), max(p.z for p in pts),
        )
    finally:
        eobj.to_mesh_clear()


def bake_clip(arm, mesh, clip_name: str, clip_file: str, is_hand, is_torso) -> dict:
    new_objs, new_acts, empties, f0, f1 = import_clip(clip_file)
    log(f"CLIP {clip_name} source={clip_file} empties={len(empties)} frames={f0}..{f1} new_actions={[a.name for a in new_acts]}")
    missing = [s for s, _d, _c in AIM if s not in empties or SRC_CHILD.get(s) not in empties]
    if missing:
        raise RuntimeError(f"CLIP {clip_name} missing source joints: {missing}")
    action = bpy.data.actions.new(clip_name)
    action.use_fake_user = True
    if arm.animation_data is None:
        arm.animation_data_create()
    arm.animation_data.action = action
    if hasattr(arm.animation_data, "action_slot") and getattr(action, "slots", None):
        try:
            arm.animation_data.action_slot = action.slots[0]
        except Exception as exc:
            log(f"CLIP {clip_name} slot {exc}")
    for bone in arm.pose.bones:
        bone.rotation_mode = "QUATERNION"
    arm.location.x = 0.0
    arm.location.y = 0.0
    arm.location.z = 0.8952

    world_min = 999.0
    worst_pen = 0
    worst_frame = f0
    plant_min = 999.0
    plant_max = -999.0
    bbox = None
    for frame in range(f0, f1 + 1):
        bpy.context.scene.frame_set(frame)
        bpy.context.view_layer.update()
        min_signed, pen = pose_target(arm, empties, is_hand, is_torso, mesh)
        if min_signed < world_min:
            world_min = min_signed
            worst_frame = frame
        worst_pen = max(worst_pen, pen)
        plant_min = min(plant_min, 0.0)
        plant_max = max(plant_max, 0.0)
        for pb in arm.pose.bones:
            pb.keyframe_insert(data_path="rotation_quaternion", frame=frame)
        arm.keyframe_insert(data_path="location", frame=frame)
        fb = eval_bbox(mesh)
        bbox = fb if bbox is None else bbox_union(bbox, fb)
    hand_world = arm.matrix_world @ arm.pose.bones["Bip01 L Hand"].head
    hand_world_r = arm.matrix_world @ arm.pose.bones["Bip01 R Hand"].head
    log(f"CLIP {clip_name} BAKED frames={f0}..{f1} fcurves={len(action.fcurves) if hasattr(action, 'fcurves') else 'slotted'}")
    log(f"CLIP {clip_name} CLEARANCE nearest_torso_hand_mm={world_min * 1000:.2f} worst_hand_verts_inside_torso={worst_pen} worst_frame={worst_frame} cap_mm={NEAR_CONTACT_CAP_M * 1000:.0f} inside_test=ray_parity_6dirs_majority")
    log(f"CLIP {clip_name} LAST_HAND_POS l=({hand_world.x:+.3f},{hand_world.y:+.3f},{hand_world.z:+.3f}) r=({hand_world_r.x:+.3f},{hand_world_r.y:+.3f},{hand_world_r.z:+.3f})")
    log(f"CLIP {clip_name} BBOX x={bbox[0]:.4f}..{bbox[1]:.4f} y={bbox[2]:.4f}..{bbox[3]:.4f} z={bbox[4]:.4f}..{bbox[5]:.4f}")

    # remove source clip objects
    arm.animation_data.action = None
    for o in new_objs:
        bpy.data.objects.remove(o, do_unlink=True)
    for a in new_acts:
        if a.name in bpy.data.actions:
            bpy.data.actions.remove(a)
    reset_pose(arm)
    return {
        "source": clip_file,
        "frames": [f0, f1],
        "nearest_torso_hand_mm": round(world_min * 1000, 3),
        "worst_hand_verts_inside_torso": worst_pen,
        "worst_frame": worst_frame,
        "inside_test": "ray_parity_6dirs_majority",
        "bbox": [round(v, 4) for v in bbox],
    }


def main() -> None:
    CAND.mkdir(parents=True, exist_ok=True)
    EVID.mkdir(parents=True, exist_ok=True)
    reset_scene()
    bpy.ops.import_scene.fbx(filepath=str(FBX), automatic_bone_orientation=False)
    arm = bpy.data.objects["Bip01"]
    mesh = bpy.data.objects["m006_hipoly_81_bones_opacity"]
    bpy.context.view_layer.update()
    log(f"IMPORT FBX={FBX.name} arm_scale={tuple(round(v, 4) for v in arm.scale)} arm_loc={tuple(round(v, 4) for v in arm.location)}")
    log(f"IMPORT actions={[a.name for a in bpy.data.actions]}")
    relink_and_verify_materials()
    rig = verify_rig(mesh, arm)
    METRICS_DATA["rig"] = rig
    METRICS_DATA["corrections"] = {
        "abduction_deg": round(math.degrees(ABDUCTION), 2),
        "elbow_flex_deg": round(math.degrees(ELBOW_FLEX), 2),
    }
    dom = dominant_groups(mesh)
    is_hand, is_torso = classify(dom)
    log(f"CLASSIFY hand_verts={sum(is_hand)} torso_verts={sum(is_torso)}")
    METRICS_DATA["hand_verts"] = sum(is_hand)
    METRICS_DATA["torso_verts"] = sum(is_torso)

    reset_pose(arm)
    arm.location.z = 0.8952
    rest_bbox = eval_bbox(mesh)
    rest_min, rest_pen = clearance_at_frame(mesh, is_hand, is_torso)
    log(f"REST BBOX x={rest_bbox[0]:.4f}..{rest_bbox[1]:.4f} y={rest_bbox[2]:.4f}..{rest_bbox[3]:.4f} z={rest_bbox[4]:.4f}..{rest_bbox[5]:.4f}")
    log(f"REST CLEARANCE nearest_torso_hand_mm={rest_min * 1000:.2f} hand_verts_inside_torso={rest_pen}")
    METRICS_DATA["rest"] = {
        "bbox": [round(v, 4) for v in rest_bbox],
        "nearest_torso_hand_mm": round(rest_min * 1000, 3),
        "hand_verts_inside_torso": rest_pen,
    }

    METRICS_DATA["clips"] = {}
    total_bbox = None
    for clip_name, (src_clip, clip_file) in CLIPS.items():
        METRICS_DATA["clips"][clip_name] = bake_clip(arm, mesh, clip_name, clip_file, is_hand, is_torso)
        b = METRICS_DATA["clips"][clip_name]["bbox"]
        total_bbox = b if total_bbox is None else bbox_union(total_bbox, b)
    # detailed binding check after delete armature
    if total_bbox:
        log(f"INCLUSIVE_BBOX x={total_bbox[0]:.4f}..{total_bbox[1]:.4f} y={total_bbox[2]:.4f}..{total_bbox[3]:.4f} z={total_bbox[4]:.4f}..{total_bbox[5]:.4f}")
        log(f"INCLUSIVE_DIMS width={total_bbox[1]-total_bbox[0]:.4f} depth={total_bbox[3]-total_bbox[2]:.4f} height={total_bbox[5]-total_bbox[4]:.4f}")
        METRICS_DATA["inclusive_bbox"] = [round(v, 4) for v in total_bbox]

    # drop unused original FBX stub actions so the candidate has only its two clips
    for extra in list(bpy.data.actions):
        if extra.name not in CLIPS:
            bpy.data.actions.remove(extra)
    # assign idle for the saved file
    idle_action = bpy.data.actions["ECHO_Idle"]
    if arm.animation_data is None:
        arm.animation_data_create()
    arm.animation_data.action = idle_action
    if hasattr(arm.animation_data, "action_slot") and getattr(idle_action, "slots", None):
        try:
            arm.animation_data.action_slot = idle_action.slots[0]
        except Exception as exc:
            log(f"SAVE slot {exc}")
    bpy.context.scene.frame_set(0)
    bpy.context.view_layer.update()
    # ensure armature + mesh only in scene for export
    for obj in list(bpy.context.scene.objects):
        if obj not in (arm, mesh):
            bpy.data.objects.remove(obj, do_unlink=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(BLEND))
    log(f"SAVED {BLEND}")
    for obj in bpy.context.scene.objects:
        obj.select_set(obj.name in (arm.name, mesh.name))
    bpy.ops.export_scene.gltf(
        filepath=str(GLB),
        export_format="GLB",
        export_animations=True,
        export_animation_mode="ACTIONS",
        export_skins=True,
        export_apply=False,
        use_selection=True,
    )
    log(f"EXPORTED {GLB}")

    METRICS.write_text(json.dumps(METRICS_DATA, indent=2) + "\n", encoding="utf-8")
    LOG.write_text("\n".join(LOG_LINES) + "\n", encoding="utf-8")
    log("DONE")


if __name__ == "__main__":
    main()
