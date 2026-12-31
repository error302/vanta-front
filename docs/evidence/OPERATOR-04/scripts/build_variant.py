"""OPERATOR-04 ECHO variant builder.

Opens the approved OPERATOR-03 ECHO_candidate.blend READ-ONLY, keeps rig, weights,
animations, geometry and non-body materials untouched, and creates a local variant:
- m006_body base colour linked to the new cream/black atlas in OPERATOR-04_ECHO_VARIANT/textures/
  (original normal + specular maps still point to the preserved MIT originals).
- m006_head and m006_opacity keep the original MIT maps unchanged (face detail preserved).
- Adds ECHO_Visor: a decorative geometric brow visor (2 flat materials), skinned rigidly
  to Bip01 Head, placed above the eyes so the face stays visible.
Saves only under OPERATOR-04_ECHO_VARIANT/.
"""
from __future__ import annotations

import hashlib
import json
import math
from pathlib import Path

import bpy
from mathutils import Vector

SRC_ROOT = Path(r"C:\Users\user\Desktop\VANTA_FRONT_AGENT_PACK\local-work\art-sources")
ORIG_DIR = SRC_ROOT / "OPERATOR-03_ECHO_CANDIDATE"
ORIG_BLEND = ORIG_DIR / "candidate" / "ECHO_candidate.blend"
OUT = SRC_ROOT / "OPERATOR-04_ECHO_VARIANT"
TEX = OUT / "textures"
CAND = OUT / "candidate"
EVID = OUT / "evidence"
BLEND = CAND / "ECHO_variant_cream_black.blend"
GLB = CAND / "ECHO_variant_cream_black.glb"
NEW_BODY_PNG = TEX / "ECHO_body_color.png"
LOG = EVID / "build_log.txt"
METRICS = EVID / "build_metrics.json"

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


def make_visor_materials() -> tuple:
    black = bpy.data.materials.new("ECHO_Visor_Black")
    black.use_nodes = True
    bsdf = black.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = (0.030, 0.032, 0.040, 1.0)
    bsdf.inputs["Metallic"].default_value = 0.45
    bsdf.inputs["Roughness"].default_value = 0.24
    if "Specular IOR Level" in bsdf.inputs:
        bsdf.inputs["Specular IOR Level"].default_value = 0.5

    cream = bpy.data.materials.new("ECHO_Visor_Cream")
    cream.use_nodes = True
    bsdf = cream.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = (0.846, 0.776, 0.631, 1.0)  # sRGB 237,228,208 -> linear
    bsdf.inputs["Metallic"].default_value = 0.05
    bsdf.inputs["Roughness"].default_value = 0.32
    if "Emission Color" in bsdf.inputs:
        bsdf.inputs["Emission Color"].default_value = (0.846, 0.776, 0.631, 1.0)
    if "Emission Strength" in bsdf.inputs:
        bsdf.inputs["Emission Strength"].default_value = 0.12
    return black, cream


def build_visor(arm) -> bpy.types.Object:
    """Decorative geometric brow visor: wrapped chevron band + thin cream inlay."""
    verts: list[tuple[float, float, float]] = []
    faces: list[tuple[int, ...]] = []
    face_mats: list[int] = []

    # band parameters (rest/world coordinates; character faces -Y)
    HALF_W = 0.142
    SEG = 14
    THICK = 0.016

    def curve(t: float):
        # t in [-1, 1]; chevron plan (center forward), slight arch in Z
        x = HALF_W * t
        y_out = -0.196 + 0.112 * (t * t)
        z_c = 1.812 - 0.010 * (t * t)
        h = 0.027 - 0.008 * (t * t)
        return x, y_out, z_c - h, z_c + h

    # main band: 4 corners per station -> outer top/bottom, inner top/bottom
    for i in range(SEG + 1):
        t = -1.0 + 2.0 * i / SEG
        x, y_out, z_bot, z_top = curve(t)
        y_in = y_out + THICK
        verts.extend([
            (x, y_out, z_top),   # outer top
            (x, y_out, z_bot),   # outer bottom
            (x, y_in, z_bot),    # inner bottom
            (x, y_in, z_top),    # inner top
        ])
    for i in range(SEG):
        a = i * 4
        b = (i + 1) * 4
        # front (outer) face
        faces.append((a + 0, b + 0, b + 1, a + 1))
        face_mats.append(0)
        # bottom
        faces.append((a + 1, b + 1, b + 2, a + 2))
        face_mats.append(0)
        # top
        faces.append((a + 3, b + 3, b + 0, a + 0))
        face_mats.append(0)
        # back (inner) face
        faces.append((a + 2, b + 2, b + 3, a + 3))
        face_mats.append(0)
    # end caps
    faces.append((0, 1, 2, 3))
    face_mats.append(0)
    last = SEG * 4
    faces.append((last + 3, last + 2, last + 1, last + 0))
    face_mats.append(0)

    # cream inlay: thin strip on the outer face, slightly proud, |t| <= 0.84
    IN_SEG = 12
    INLAY_OFF = 0.0025
    base_index = len(verts)
    for i in range(IN_SEG + 1):
        t = -0.84 + 1.68 * i / IN_SEG
        x, y_out, z_bot, z_top = curve(t)
        h = z_top - z_bot
        z0 = z_bot + 0.42 * h
        z1 = z_bot + 0.56 * h
        y_face = y_out - INLAY_OFF
        verts.extend([
            (x, y_face, z1),
            (x, y_face, z0),
        ])
    for i in range(IN_SEG):
        a = base_index + i * 2
        b = base_index + (i + 1) * 2
        faces.append((a + 0, b + 0, b + 1, a + 1))
        face_mats.append(1)

    me = bpy.data.meshes.new("ECHO_Visor_Mesh")
    me.from_pydata(verts, [], faces)
    me.update()
    # simple bevel for a clean geometric edge
    obj = bpy.data.objects.new("ECHO_Visor", me)
    bpy.context.scene.collection.objects.link(obj)
    black, cream = make_visor_materials()
    me.materials.append(black)
    me.materials.append(cream)
    for poly, mi in zip(me.polygons, face_mats):
        poly.material_index = mi
    mod = obj.modifiers.new("Bevel", "BEVEL")
    mod.width = 0.0022
    mod.segments = 1
    mod.limit_method = "ANGLE"
    mod.angle_limit = math.radians(40)
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.modifier_apply(modifier=mod.name)
    obj.select_set(False)
    # skin rigidly to the head bone
    vg = obj.vertex_groups.new(name="Bip01 Head")
    vg.add(list(range(len(obj.data.vertices))), 1.0, "REPLACE")
    amod = obj.modifiers.new("Armature", "ARMATURE")
    amod.object = arm
    obj.parent = arm
    obj.matrix_parent_inverse = arm.matrix_world.inverted()
    bpy.context.view_layer.update()
    return obj


def main() -> None:
    CAND.mkdir(parents=True, exist_ok=True)
    EVID.mkdir(parents=True, exist_ok=True)
    orig_hashes = {
        "ECHO_candidate.blend": sha256(ORIG_BLEND),
        "ECHO_candidate.glb": sha256(ORIG_DIR / "candidate" / "ECHO_candidate.glb"),
    }
    log(f"ORIGINAL input sha256={orig_hashes}")
    data["original_hashes_before"] = orig_hashes

    bpy.ops.wm.open_mainfile(filepath=str(ORIG_BLEND))
    arm = bpy.data.objects["Bip01"]
    mesh = bpy.data.objects["m006_hipoly_81_bones_opacity"]
    bpy.context.view_layer.update()
    log(f"OPENED {ORIG_BLEND} objects={[(o.name, o.type) for o in bpy.context.scene.objects]}")
    data["mesh_before"] = {
        "vertices": len(mesh.data.vertices),
        "polygons": len(mesh.data.polygons),
        "vertex_groups": len(mesh.vertex_groups),
        "materials": [m.name for m in mesh.data.materials],
    }

    # 1) relink only the body base colour to the new atlas
    body = bpy.data.materials["m006_body"]
    replaced = False
    old_img = None
    for n in body.node_tree.nodes:
        if n.type == "TEX_IMAGE" and n.image and n.image.name.startswith("m006_body_color"):
            old_img = n.image
            new_img = bpy.data.images.load(str(NEW_BODY_PNG))
            new_img.colorspace_settings.name = "sRGB"
            n.image = new_img
            replaced = True
            log(f"RELINE m006_body colour: {old_img.name} -> {new_img.name} size={tuple(new_img.size)}")
    if not replaced:
        raise RuntimeError("m006_body colour node not found")
    if old_img and old_img.users == 0:
        bpy.data.images.remove(old_img)

    # 2) visor accessory
    visor = build_visor(arm)
    log(f"VISOR verts={len(visor.data.vertices)} polys={len(visor.data.polygons)} "
        f"materials={[m.name for m in visor.data.materials]} mods={[(m.name, m.type) for m in visor.modifiers]}")
    vz = [v.co.z for v in visor.data.vertices]
    vy = [v.co.y for v in visor.data.vertices]
    vx = [v.co.x for v in visor.data.vertices]
    log(f"VISOR rest bbox x={min(vx):.4f}..{max(vx):.4f} y={min(vy):.4f}..{max(vy):.4f} z={min(vz):.4f}..{max(vz):.4f}")
    data["visor"] = {
        "vertices": len(visor.data.vertices),
        "polygons": len(visor.data.polygons),
        "materials": [m.name for m in visor.data.materials],
        "vertex_group": "Bip01 Head",
        "rest_bbox": [round(min(vx), 4), round(max(vx), 4), round(min(vy), 4), round(max(vy), 4), round(min(vz), 4), round(max(vz), 4)],
        "note": "decorative brow visor above the eyes; does not cover the face",
    }

    # 3) material link audit
    links = []
    for mat in bpy.data.materials:
        if mat.name not in ("m006_body", "m006_head", "m006_opacity"):
            continue
        nt = mat.node_tree
        tex_nodes = [n for n in nt.nodes if n.type == "TEX_IMAGE"]
        for n in tex_nodes:
            img = n.image
            ok = bool(img and n.outputs["Color"].is_linked)
            log(f"MATLINK {mat.name} image={img.name if img else None} cs={img.colorspace_settings.name if img else None} "
                f"size={tuple(img.size) if img else None} linked={n.outputs['Color'].is_linked}")
            links.append(ok)
        bsdf = next((n for n in nt.nodes if n.type == "BSDF_PRINCIPLED"), None)
        outn = next((n for n in nt.nodes if n.type == "OUTPUT_MATERIAL"), None)
        log(f"MATNODE {mat.name} principled_to_output={bool(bsdf and outn and bsdf.outputs['BSDF'].is_linked)} "
            f"basecolor={bool(bsdf and bsdf.inputs['Base Color'].is_linked)} normal={bool(bsdf and bsdf.inputs['Normal'].is_linked)} "
            f"alpha={bool(bsdf and bsdf.inputs['Alpha'].is_linked)}")
    data["material_links_ok"] = all(links)
    data["material_link_count"] = len(links)

    # 4) save variant blend with relative paths
    bpy.context.scene.frame_set(0)
    bpy.context.view_layer.update()
    bpy.ops.wm.save_as_mainfile(filepath=str(BLEND))
    try:
        bpy.ops.file.make_paths_relative()
        bpy.ops.wm.save_mainfile()
    except Exception as exc:
        log(f"RELATIVE_PATH_WARN {exc}")
    log(f"SAVED {BLEND}")
    for img in bpy.data.images:
        if img.filepath:
            log(f"IMG {img.name} filepath={img.filepath} exists={Path(bpy.path.abspath(img.filepath)).exists()}")

    # 5) export GLB (armature + body mesh + visor)
    for obj in bpy.context.scene.objects:
        obj.select_set(obj.name in (arm.name, mesh.name, visor.name))
    bpy.ops.export_scene.gltf(
        filepath=str(GLB),
        export_format="GLB",
        export_animations=True,
        export_animation_mode="ACTIONS",
        export_skins=True,
        export_apply=False,
        use_selection=True,
    )
    log(f"EXPORTED {GLB} bytes={GLB.stat().st_size} sha256={sha256(GLB)}")

    # 6) confirm the original files were not modified
    orig_after = {
        "ECHO_candidate.blend": sha256(ORIG_BLEND),
        "ECHO_candidate.glb": sha256(ORIG_DIR / "candidate" / "ECHO_candidate.glb"),
    }
    log(f"ORIGINAL after sha256={orig_after} unchanged={orig_after == orig_hashes}")
    data["original_unchanged"] = orig_after == orig_hashes
    data["outputs"] = {
        "blend": {"path": str(BLEND), "bytes": BLEND.stat().st_size, "sha256": sha256(BLEND)},
        "glb": {"path": str(GLB), "bytes": GLB.stat().st_size, "sha256": sha256(GLB)},
        "body_atlas": {"path": str(NEW_BODY_PNG), "bytes": NEW_BODY_PNG.stat().st_size, "sha256": sha256(NEW_BODY_PNG)},
    }
    METRICS.write_text(json.dumps(data, indent=2) + "\n", encoding="utf-8")
    LOG.write_text("\n".join(lines) + "\n", encoding="utf-8")
    log("BUILD_DONE")


if __name__ == "__main__":
    main()
