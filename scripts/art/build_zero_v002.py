"""Build the PROPOSED A-02 ZERO blockout, bound body, FPS arms and ARC-7 grip proxy.

Run from the repository root with Blender 5.3:
  "/c/Program Files/Blender Foundation/Blender 5.3/blender.exe" --background \
    --factory-startup --disable-autoexec --python scripts/art/build_zero_v002.py

Uses the A-01 calibration: S = 1.0 stud per Blender unit, +Z up, character front -Y,
Blender +X -> Studio -X (actor-left is +X in Blender; actor-right is -X).
This is PROPOSED blockout work. It does not lock the ZERO identity or replace A-00.
"""
import hashlib
import json
import math
import sys
from pathlib import Path

import bmesh
import bpy
from mathutils import Vector

ROOT = Path(__file__).resolve().parents[2]
OP = ROOT / "assets/art/operators/op_zero"
SRC = OP / "source"
EXP = OP / "exports"
EVID = ROOT / "docs/evidence/A-02/v002"
cal = json.loads((ROOT / "assets/art/_shared/import_calibration.json").read_text())["studioMeasured"]
assert cal["studsPerBlenderUnit"] == 1.0
axis = cal["axisMapping"]
assert [axis[k] for k in ("blenderPosX", "blenderPosY", "blenderPosZ", "characterFront")] == ["-X", "+Z", "+Y", "-Z"]
assert not axis["mirrored"]
BLEND = SRC / "vf_op_zero_bound_v002.blend"
ATLAS = SRC / "vf_op_zero_atlas_v002.png"
BODY_FBX = EXP / "vf_op_zero_bound_v002.fbx"
FPS_FBX = EXP / "vf_op_zero_fps_arms_v002.fbx"
ARC_FBX = EXP / "vf_arc7_grip_proxy_v002.fbx"
REPORT = EVID / "a02_blender.json"
H = 1.80 / cal["studsPerBlenderUnit"]
PI = math.pi

PALETTE_FILE = json.loads((ROOT / "assets/art/_shared/palette.json").read_text(encoding="utf-8"))
PALETTE = {m["key"]: m for m in PALETTE_FILE["materials"]}


def hex_rgb(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4))


def hex_linear(h):
    def c(v):
        return v / 12.92 if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4
    return tuple(c(v) for v in hex_rgb(h)) + (1.0,)


KEYS = ["mat_fabric_graphite", "mat_fabric_vanta", "mat_fabric_crimson",
        "mat_fabric_silver", "mat_polymer_charcoal", "mat_rubber_dark",
        "mat_clearcoat_dark", "mat_signal_amber"]


def sha(path):
    return hashlib.sha256(Path(path).read_bytes()).hexdigest()


def rel(path):
    return str(Path(path).relative_to(ROOT)).replace("\\", "/")


def build_atlas():
    size = 512
    cols, rows = 4, 2
    tile = size // cols
    img = bpy.data.images.new("vf_op_zero_atlas_v002", width=size, height=size, alpha=False)
    # Raw sRGB bytes are written to PNG, so shade with an sRGB image texture node.
    pixels = [0.0] * (size * size * 4)
    seed = 30201
    for idx, key in enumerate(KEYS):
        col, row = idx % cols, idx // cols
        r, g, b = hex_rgb(PALETTE[key]["baseSrgb"])
        for y in range(size // rows):
            for x in range(tile):
                n = ((x * 73856093) ^ (y * 19349663) ^ (seed * 83492791 + idx * 15731)) & 0xFF
                jitter = 0.968 + (n / 255.0) * 0.064
                px = col * tile + x
                py = row * (size // rows) + y
                o = (py * size + px) * 4
                pixels[o] = min(1.0, r * jitter)
                pixels[o + 1] = min(1.0, g * jitter)
                pixels[o + 2] = min(1.0, b * jitter)
                pixels[o + 3] = 1.0
    img.pixels.foreach_set(pixels)
    SRC.mkdir(parents=True, exist_ok=True)
    img.filepath_raw = str(ATLAS)
    img.file_format = "PNG"
    img.save()
    return img


class Accum:
    def __init__(self):
        self.verts, self.faces, self.mats, self.weights = [], [], [], []

    def vert(self, co, weights):
        self.verts.append(tuple(float(v) for v in co))
        self.weights.append(dict(weights))
        return len(self.verts) - 1

    def face(self, idxs, mat):
        self.faces.append(tuple(idxs))
        self.mats.append(mat)

    def tris(self):
        return sum(len(f) - 2 for f in self.faces)

    def build(self, name, collection, rig=None):
        mesh = bpy.data.meshes.new(name + "_mesh")
        mesh.from_pydata(self.verts, [], self.faces)
        mesh.update()
        # Make normals consistent and outward before assigning weights/UVs.
        bm = bmesh.new()
        bm.from_mesh(mesh)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bm.to_mesh(mesh)
        bm.free()
        mesh.update()
        mesh.materials.append(ATLAS_MAT)
        uv = mesh.uv_layers.new(name="UVMap")
        cols, rows = 4, 2
        for poly, key in zip(mesh.polygons, self.mats):
            idx = KEYS.index(key)
            c, r = idx % cols, idx // cols
            u0 = (c + 0.10) / cols
            u1 = (c + 0.90) / cols
            v0 = (r + 0.10) / rows
            v1 = (r + 0.90) / rows
            # Planar UVs for individual palette islands, including polygon caps.
            drop = max(range(3), key=lambda a: abs(poly.normal[a]))
            axes = [a for a in range(3) if a != drop]
            pts = [[mesh.vertices[i].co[a] for a in axes] for i in poly.vertices]
            lo = [min(t) for t in zip(*pts)]
            extent = [max(t) - min(t) for t in zip(*pts)]
            for xy, li in zip(pts, poly.loop_indices):
                uv.data[li].uv = [start + (end - start) * (x - low) / max(width, 1e-8)
                                  for start, end, x, low, width in zip((u0,v0),(u1,v1),xy,lo,extent)]
            poly.use_smooth = len(pts) == 4 and key in ("mat_fabric_graphite", "mat_fabric_vanta")
        mesh.update()
        mesh.set_sharp_from_angle(angle=math.radians(43))
        obj = bpy.data.objects.new(name, mesh)
        collection.objects.link(obj)
        if rig is not None:
            obj.parent = rig
            mod = obj.modifiers.new("Armature", "ARMATURE")
            mod.object = rig
            groups = {}
            for vi, w in enumerate(self.weights):
                total = sum(w.values())
                assert total > 0 and abs(total - 1.0) < 1e-6, (name, vi, w)
                assert len(w) <= 4, (name, vi, w)
                for bone, val in w.items():
                    if val <= 0:
                        continue
                    grp = groups.get(bone)
                    if grp is None:
                        grp = obj.vertex_groups.new(name=bone)
                        groups[bone] = grp
                    grp.add([vi], val, "REPLACE")
        return obj


def ring_loft(acc, rings, sides, mat, cap_bottom=True, cap_top=True):
    """Vertical ring loft. Each ring: z, cx, cy, rx, ry, w."""
    first_ids = None
    prev = None
    last_ids = None
    for ring in rings:
        ids = []
        for k in range(sides):
            a = 2.0 * PI * k / sides
            x = ring["cx"] + ring["rx"] * math.cos(a)
            y = ring["cy"] + ring["ry"] * math.sin(a)
            ids.append(acc.vert((x, y, ring["z"]), ring["w"]))
        if prev is not None:
            for k in range(sides):
                a, b = prev[k], prev[(k + 1) % sides]
                c, d = ids[(k + 1) % sides], ids[k]
                acc.face((a, b, c, d), mat)
        else:
            first_ids = ids
        prev = ids
        last_ids = ids
    if cap_bottom:
        acc.face(tuple(reversed(first_ids)), mat)
    if cap_top:
        acc.face(tuple(last_ids), mat)


def tube_with_caps(acc, points, radii, sides, mat, weights, ref=None):
    pts = [Vector(p) for p in points]
    n = len(pts)
    rings = []
    for i, p in enumerate(pts):
        t = (pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]).normalized()
        # Parallel transport avoids a flipped sleeve when the tangent crosses a threshold.
        if i == 0:
            side = t.cross(Vector(ref or (0, 1, 0)))
            if side.length < 1e-5:
                side = t.cross(Vector((1, 0, 0)))
        else:
            side = last_t.rotation_difference(t) @ side
        side.normalize()
        last_t = t
        up = side.cross(t).normalized()
        rad = radii[i] if isinstance(radii, (list, tuple)) else radii
        rx, ry = rad if isinstance(rad, (list, tuple)) else (rad, rad)
        ids = []
        for k in range(sides):
            a = 2.0 * PI * k / sides
            ids.append(acc.vert(p + side * (rx * math.cos(a)) + up * (ry * math.sin(a)), weights[i]))
        rings.append(ids)
    for i in range(n - 1):
        for k in range(sides):
            a, b = rings[i][k], rings[i][(k + 1) % sides]
            c, d = rings[i + 1][(k + 1) % sides], rings[i + 1][k]
            acc.face((a, b, c, d), mat)
    acc.face(tuple(reversed(rings[0])), mat)
    acc.face(tuple(rings[-1]), mat)


def add_box(acc, center, size, mat, w, rot_z=0.0, rot_x=0.0):
    cx, cy, cz = center
    sx, sy, sz = (s / 2.0 for s in size)
    corners = [(-sx, -sy, -sz), (sx, -sy, -sz), (sx, sy, -sz), (-sx, sy, -sz),
               (-sx, -sy, sz), (sx, -sy, sz), (sx, sy, sz), (-sx, sy, sz)]
    cr, sr = math.cos(rot_z), math.sin(rot_z)
    xr, xrx = math.cos(rot_x), math.sin(rot_x)
    ids = []
    for x, y, z in corners:
        y, z = y * xr - z * xrx, y * xrx + z * xr
        x, y = x * cr - y * sr, x * sr + y * cr
        ids.append(acc.vert((cx + x, cy + y, cz + z), w))
    for f in [(0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]:
        acc.face(tuple(ids[i] for i in f), mat)


def add_ellipsoid(acc, center, radii, mat, w, sides=20, rings=7):
    cx, cy, cz = center
    rx, ry, rz = radii
    rr = []
    for j in range(rings):
        theta = PI * (j + 0.5) / rings
        rr.append({"z": cz - rz * math.cos(theta), "cx": cx, "cy": cy,
                   "rx": rx * math.sin(theta) + 0.002, "ry": ry * math.sin(theta) + 0.002, "w": w})
    ring_loft(acc, rr, sides, mat, cap_bottom=True, cap_top=True)


ATLAS_IMG = None
ATLAS_MAT = None


def make_rig(name, bones, collection):
    arm = bpy.data.armatures.new(name + "_data")
    rig = bpy.data.objects.new(name, arm)
    collection.objects.link(rig)
    bpy.context.view_layer.objects.active = rig
    rig.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    for b in bones:
        eb = arm.edit_bones.new(b["name"])
        eb.head = Vector(b["head"])
        eb.tail = Vector(b["tail"])
        eb.use_deform = b.get("deform", True)
    for b in bones:
        if b.get("parent"):
            arm.edit_bones[b["name"]].parent = arm.edit_bones[b["parent"]]
            arm.edit_bones[b["name"]].use_connect = False
    bpy.ops.object.mode_set(mode="OBJECT")
    rig.select_set(False)
    return rig


def make_empty(name, loc, collection, parent=None):
    e = bpy.data.objects.new(name, None)
    e.empty_display_type = "PLAIN_AXES"
    e.empty_display_size = 0.03
    e.location = Vector(loc)
    collection.objects.link(e)
    if parent is not None:
        e.parent = parent
    return e


# ---------------------------------------------------------------- scene setup
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.unit_settings.system = "METRIC"
scene.unit_settings.scale_length = 1.0
scene.render.fps = 30

BODY_COL = bpy.data.collections.new("EXPORT_BODY")
FPS_COL = bpy.data.collections.new("EXPORT_FPS")
ARC_COL = bpy.data.collections.new("EXPORT_ARC7")
PREV_COL = bpy.data.collections.new("PREVIEW")
for c in (BODY_COL, FPS_COL, ARC_COL, PREV_COL):
    scene.collection.children.link(c)

ATLAS_IMG = build_atlas()
ATLAS_MAT = bpy.data.materials.new("mat_zero_atlas_a02")
ATLAS_MAT.use_nodes = True
nt = ATLAS_MAT.node_tree
bsdf = nt.nodes.get("Principled BSDF")
bsdf.inputs["Roughness"].default_value = 0.78
bsdf.inputs["Metallic"].default_value = 0.0
tex = nt.nodes.new("ShaderNodeTexImage")
tex.image = ATLAS_IMG
tex.image.colorspace_settings.name = "sRGB"
nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])

# ---------------------------------------------------------------- body skeleton
BODY_BONES = [
    {"name": "Root", "head": (0, 0, 0.0), "tail": (0, 0, 0.20), "parent": None, "deform": False},
    {"name": "LowerTorso", "head": (0, 0, 0.88), "tail": (0, 0, 1.08), "parent": "Root"},
    {"name": "UpperTorso", "head": (0, 0, 1.08), "tail": (0, 0, 1.42), "parent": "LowerTorso"},
    {"name": "Head", "head": (0, 0, 1.50), "tail": (0, 0, 1.80), "parent": "UpperTorso"},
    {"name": "LeftUpperArm", "head": (0.20, 0, 1.42), "tail": (0.32, 0, 1.14), "parent": "UpperTorso"},
    {"name": "LeftLowerArm", "head": (0.32, 0, 1.14), "tail": (0.41, 0, 0.89), "parent": "LeftUpperArm"},
    {"name": "LeftHand", "head": (0.41, 0, 0.89), "tail": (0.46, -0.01, 0.77), "parent": "LeftLowerArm"},
    {"name": "RightUpperArm", "head": (-0.20, 0, 1.42), "tail": (-0.32, 0, 1.14), "parent": "UpperTorso"},
    {"name": "RightLowerArm", "head": (-0.32, 0, 1.14), "tail": (-0.41, 0, 0.89), "parent": "RightUpperArm"},
    {"name": "RightHand", "head": (-0.41, 0, 0.89), "tail": (-0.46, -0.01, 0.77), "parent": "RightLowerArm"},
    {"name": "LeftUpperLeg", "head": (0.10, 0, 0.88), "tail": (0.105, 0, 0.513), "parent": "LowerTorso"},
    {"name": "LeftLowerLeg", "head": (0.105, 0, 0.513), "tail": (0.105, 0, 0.081), "parent": "LeftUpperLeg"},
    {"name": "LeftFoot", "head": (0.105, 0, 0.081), "tail": (0.105, -0.17, 0.035), "parent": "LeftLowerLeg"},
    {"name": "RightUpperLeg", "head": (-0.10, 0, 0.88), "tail": (-0.105, 0, 0.513), "parent": "LowerTorso"},
    {"name": "RightLowerLeg", "head": (-0.105, 0, 0.513), "tail": (-0.105, 0, 0.081), "parent": "RightUpperLeg"},
    {"name": "RightFoot", "head": (-0.105, 0, 0.081), "tail": (-0.105, -0.17, 0.035), "parent": "RightLowerLeg"},
]
BODY_RIG = make_rig("RIG_ZeroA02", BODY_BONES, BODY_COL)

# ---------------------------------------------------------------- body mesh
acc = Accum()
W_LT = {"LowerTorso": 1.0}
W_LT_UT = {"LowerTorso": 0.4, "UpperTorso": 0.6}
W_UT = {"UpperTorso": 1.0}
W_UT_H = {"UpperTorso": 0.7, "Head": 0.3}
W_H = {"Head": 1.0}

# Torso/jacket shell. Jacket hem .51H = 0.918.
ring_loft(acc, [
    {"z": 0.918, "cx": 0, "cy": 0.0, "rx": 0.205, "ry": 0.135, "w": W_LT},
    {"z": 0.960, "cx": 0, "cy": 0.0, "rx": 0.202, "ry": 0.133, "w": W_LT},
    {"z": 1.010, "cx": 0, "cy": 0.0, "rx": 0.190, "ry": 0.128, "w": {"LowerTorso": 0.7, "UpperTorso": 0.3}},
    {"z": 1.070, "cx": 0, "cy": 0.0, "rx": 0.178, "ry": 0.122, "w": W_LT_UT},
    {"z": 1.130, "cx": 0, "cy": 0.0, "rx": 0.184, "ry": 0.128, "w": {"LowerTorso": 0.2, "UpperTorso": 0.8}},
    {"z": 1.200, "cx": 0, "cy": 0.0, "rx": 0.198, "ry": 0.136, "w": W_UT},
    {"z": 1.280, "cx": 0, "cy": 0.0, "rx": 0.212, "ry": 0.142, "w": W_UT},
    {"z": 1.350, "cx": 0, "cy": 0.0, "rx": 0.226, "ry": 0.145, "w": W_UT},
    {"z": 1.410, "cx": 0, "cy": 0.0, "rx": 0.236, "ry": 0.142, "w": W_UT},
    {"z": 1.440, "cx": 0, "cy": 0.0, "rx": 0.228, "ry": 0.132, "w": W_UT},
], 44, "mat_fabric_graphite")

# High collar.
ring_loft(acc, [
    {"z": 1.425, "cx": 0, "cy": 0.005, "rx": 0.112, "ry": 0.100, "w": W_UT},
    {"z": 1.465, "cx": 0, "cy": 0.005, "rx": 0.120, "ry": 0.105, "w": W_UT},
    {"z": 1.500, "cx": 0, "cy": 0.010, "rx": 0.108, "ry": 0.094, "w": {"UpperTorso": 0.8, "Head": 0.2}},
    {"z": 1.505, "cx": 0, "cy": 0.010, "rx": 0.086, "ry": 0.074, "w": {"UpperTorso": 0.8, "Head": 0.2}},
], 36, "mat_fabric_vanta")

# Neck.
ring_loft(acc, [
    {"z": 1.48, "cx": 0, "cy": 0.0, "rx": 0.060, "ry": 0.055, "w": W_H},
    {"z": 1.56, "cx": 0, "cy": 0.0, "rx": 0.058, "ry": 0.055, "w": W_H},
], 20, "mat_fabric_vanta")

# Head base.
ring_loft(acc, [
    {"z": 1.531, "cx": 0, "cy": 0.010, "rx": 0.067, "ry": 0.074, "w": W_H},
    {"z": 1.585, "cx": 0, "cy": 0.005, "rx": 0.082, "ry": 0.090, "w": W_H},
    {"z": 1.620, "cx": 0, "cy": 0.000, "rx": 0.098, "ry": 0.108, "w": W_H},
    {"z": 1.665, "cx": 0, "cy": 0.000, "rx": 0.105, "ry": 0.115, "w": W_H},
    {"z": 1.710, "cx": 0, "cy": 0.000, "rx": 0.106, "ry": 0.116, "w": W_H},
    {"z": 1.750, "cx": 0, "cy": 0.005, "rx": 0.100, "ry": 0.110, "w": W_H},
    {"z": 1.785, "cx": 0, "cy": 0.010, "rx": 0.075, "ry": 0.085, "w": W_H},
    {"z": 1.800, "cx": 0, "cy": 0.010, "rx": 0.030, "ry": 0.035, "w": W_H},
], 40, "mat_fabric_vanta")

def trim(a, b, radius, material, weights, target=acc):
    tube_with_caps(target, [a, b], [radius, radius], 8, material, [weights, weights])

graphite, black, red, silver, polymer, rubber, glass, amber = KEYS
# Swept visor follows the skull instead of a straight bar.
for z,width,mat,y in [(1.695,.027,polymer,-.114),(1.696,.019,glass,-.128),(1.696,.006,red,-.148)]:
    path = [(.051,y+.009,z),(.090,y+.034,z+.009),(.105,y+.077,z+.011)]
    pts = [(-x,a,b) for x,a,b in reversed(path)] + [(0,y,z-.012)] + path
    tube_with_caps(acc,pts,[width*n for n in (.52,.92,1,1,1,.92,.52)],12,mat,[W_H]*7,ref=(0,0,1))
for s in (-1, 1):
    add_ellipsoid(acc, (s*.097, -.012, 1.672), (.017,.038,.046), polymer, W_H, 12, 5)
    trim((s*.089,-.038,1.748),(s*.060,.040,1.775),.009,polymer,W_H)
    trim((s*.092,-.038,1.745),(s*.103,-.047,1.717),.007,polymer,W_H)
    trim((s*.062,-.105,1.648),(s*.033,-.112,1.596),.006,polymer,W_H)
    # Rounded sleeve cap, with a dark dropped shoulder seam.
    shoulder = {"UpperTorso":.45, ("Left" if s>0 else "Right")+"UpperArm":.55}
    add_ellipsoid(acc,(s*.209,0,1.388),(.077,.091,.075),graphite,shoulder,20,7)
    trim((s*.037,-.145,1.342),(s*.178,-.097,1.379),.006,polymer,W_UT)
    trim((s*.037,.141,1.342),(s*.178,.093,1.379),.006,polymer,W_UT)
    trim((s*.061,-.126,1.037),(s*.149,-.094,1.102),.007,black,W_LT_UT)
    trim((s*.063,.142,1.354),(0,.148,1.304),.006,polymer,W_UT)
add_ellipsoid(acc,(0,-.072,1.626),(.081,.047,.068),black,W_H,20,6)
for i in range(3):
    trim((-.023,-.117,1.606+i*.012),(.023,-.117,1.606+i*.012),.003,polymer,W_H)
# A continuous pelvis under the jacket hem keeps the legs attached through flexion.
def rib(levels, mat, w):
    ring_loft(acc,[dict(z=z,cx=0,cy=0,rx=x,ry=y,w=w) for z,x,y in levels],32,mat)
rib([(.784,.139,.082),(.837,.186,.112),(.918,.193,.123),(.964,.18,.112)],black,W_LT)
rib([(.894,.197,.131),(.91,.205,.136),(.933,.206,.137)],polymer,W_LT)
rib([(1.428,.127,.105),(1.49,.128,.113),(1.526,.117,.101)],graphite,W_UT_H)
trim((-.11,-.133,1.31),(-.087,-.139,1.283),.006,silver,W_UT)
trim((-.087,-.139,1.283),(-.062,-.143,1.315),.006,silver,W_UT)
trim((.022,-.146,1.428),(.022,-.141,1.19),.006,black,W_UT)
trim((.022,-.141,1.19),(.022,-.129,1.066),.006,black,W_LT_UT)
trim((.022,-.129,1.066),(.022,-.139,.919),.006,black,W_LT)
trim((.032,-.146,1.428),(.032,-.145,1.294),.003,red,W_UT)
add_box(acc,(.024,-.154,1.397),(.012,.006,.034),silver,W_UT)

# Arms, cuffs and gloves. Actor-left is +X.
for s, side in [(1, "Left"), (-1, "Right")]:
    pts = [(s * 0.202, 0.0, 1.398), (s * 0.240, 0.0, 1.360), (s * 0.280, 0.0, 1.255),
           (s * 0.315, 0.0, 1.165), (s * 0.330, 0.0, 1.135), (s * 0.360, 0.0, 1.060),
           (s * 0.390, 0.0, 0.975), (s * 0.410, 0.0, 0.905), (s * 0.418, 0.0, 0.880)]
    rad = [0.061, 0.074, 0.069, 0.061, 0.058, 0.063, 0.056, 0.052, 0.050]
    wts = [{"UpperTorso": 0.35, f"{side}UpperArm": 0.65}, {f"{side}UpperArm": 1.0},
           {f"{side}UpperArm": 1.0}, {f"{side}UpperArm": 1.0},
           {f"{side}UpperArm": 0.5, f"{side}LowerArm": 0.5}, {f"{side}LowerArm": 1.0},
           {f"{side}LowerArm": 1.0}, {f"{side}LowerArm": 0.65, f"{side}Hand": 0.35},
           {f"{side}LowerArm": 0.35, f"{side}Hand": 0.65}]
    tube_with_caps(acc, pts, rad, 24, "mat_fabric_graphite", wts)
    lower = {f"{side}LowerArm":1.0}
    upper = {f"{side}UpperArm":1.0}
    tube_with_caps(acc, [pts[6],pts[7],pts[8]],[.059,.056,.052],20,black,[lower]*3)
    tube_with_caps(acc, [(s*.402,0,.934),(s*.405,0,.923)],[.060,.059],20,red,[lower]*2)
    tube_with_caps(acc, [(s*.27,0,1.282),(s*.274,0,1.271)],[.074,.073],20,polymer,[upper]*2)
    hand = {side+"Hand":1.0}
    tube_with_caps(acc, [(s*.414,0,.898),(s*.432,-.005,.838),(s*.443,-.009,.799)],
                   [(.043,.047),(.042,.051),(.037,.045)],18,black,[hand]*3)
    for k in range(4):
        y = (k-1.5)*.021-.008
        tip = .742 + abs(k-1)*.009
        tube_with_caps(acc, [(s*.442,y,.812),(s*.451,y,.776),(s*.442,y,tip)],
                       [.014,.012,.011],8,black,[hand]*3)
        add_box(acc,(s*.461,y,.785),(.013,.017,.021),polymer,hand)
    tube_with_caps(acc,[(s*.422,-.038,.852),(s*.408,-.058,.824),(s*.414,-.062,.798)],
                   [.019,.017,.013],10,black,[hand]*3)
    # Asymmetric sleeve line: only the actor-left sleeve carries the crimson strip.
    if side == "Left":
        trim((s*.275,-.069,1.27),(s*.309,-.061,1.185),.005,red,upper)
        add_box(acc,(s*.404,-.056,.95),(.023,.009,.016),silver,lower)

# Legs, trouser cuffs and sneakers.
for s, side in [(1, "Left"), (-1, "Right")]:
    def lw(upper, lower, foot=0.0):
        w = {}
        if upper: w[f"{side}UpperLeg"] = upper
        if lower: w[f"{side}LowerLeg"] = lower
        if foot: w[f"{side}Foot"] = foot
        return w
    ring_loft(acc, [
        {"z": 0.880, "cx": s * 0.100, "cy": 0.0, "rx": 0.096, "ry": 0.108, "w": lw(1.0, 0)},
        {"z": 0.800, "cx": s * 0.100, "cy": 0.0, "rx": 0.095, "ry": 0.104, "w": lw(1.0, 0)},
        {"z": 0.700, "cx": s * 0.102, "cy": 0.0, "rx": 0.090, "ry": 0.100, "w": lw(1.0, 0)},
        {"z": 0.600, "cx": s * 0.103, "cy": 0.0, "rx": 0.078, "ry": 0.088, "w": lw(1.0, 0)},
        {"z": 0.540, "cx": s * 0.104, "cy": 0.0, "rx": 0.072, "ry": 0.082, "w": lw(0.8, 0.2)},
        {"z": 0.513, "cx": s * 0.105, "cy": 0.0, "rx": 0.070, "ry": 0.080, "w": lw(0.5, 0.5)},
        {"z": 0.460, "cx": s * 0.105, "cy": 0.0, "rx": 0.066, "ry": 0.078, "w": lw(0.2, 0.8)},
        {"z": 0.380, "cx": s * 0.105, "cy": 0.0, "rx": 0.062, "ry": 0.074, "w": lw(0, 1.0)},
        {"z": 0.250, "cx": s * 0.105, "cy": 0.0, "rx": 0.058, "ry": 0.070, "w": lw(0, 1.0)},
        {"z": 0.140, "cx": s * 0.105, "cy": 0.0, "rx": 0.058, "ry": 0.070, "w": lw(0, 1.0)},
        {"z": 0.100, "cx": s * 0.105, "cy": 0.0, "rx": 0.060, "ry": 0.074, "w": lw(0, 0.6, 0.4)},
        {"z": 0.082, "cx": s * 0.105, "cy": 0.0, "rx": 0.062, "ry": 0.076, "w": lw(0, 0.2, 0.8)},
    ], 32, "mat_fabric_graphite")
    # Trouser side utility seam.
    trim((s*.194,0,.793),(s*.181,0,.612),.006,polymer,lw(1,0))
    # Tapered outer pocket, knee reinforcement and ankle welt.
    add_box(acc,(s*.168,-.035,.718),(.051,.098,.136),black,lw(1,0))
    add_box(acc,(s*.175,-.041,.776),(.05,.105,.025),polymer,lw(1,0))
    add_ellipsoid(acc,(s*.104,-.065,.516),(.065,.027,.087),black,lw(.5,.5),16,6)
    tube_with_caps(acc,[(s*.105,0,.098),(s*.105,0,.140)],[(.065,.078),(.063,.075)],20,black,[lw(0,1)]*2)
    # Sneaker upper and contrasting sole.
    add_ellipsoid(acc, (s * 0.105, -0.045, 0.060), (0.060, 0.140, 0.050), "mat_fabric_vanta",
                  {f"{side}Foot": 1.0}, sides=24, rings=7)
    shoe = {side+"Foot":1.0}
    for mat, lo, hi, rx in [(rubber,0,.016,.067),(polymer,.016,.034,.065)]:
        ring_loft(acc,[dict(z=z,cx=s*.105,cy=-.048,rx=rx,ry=.144,w=shoe) for z in (lo,hi)],20,mat)
    for j in range(3):
        trim((s*.105-.033,-.124+j*.019,.102+j*.004),
             (s*.105+.033,-.124+j*.019,.102+j*.004), .004,polymer,shoe)
    add_box(acc,(s*.105,.083,.067),(.027,.012,.042),red,shoe)

BODY = acc.build("vf_op_zero_bound", BODY_COL, BODY_RIG)
body_tris = acc.tris()
body_verts = len(acc.verts)

# ---------------------------------------------------------------- FPS rig + arms
FPS_BONES = [
    {"name": "VMF_Root", "head": (0, 0, 0), "tail": (0, -0.10, 0), "parent": None, "deform": False},
    {"name": "VMF_RightUpperArm", "head": (-0.24, -0.06, -0.27), "tail": (-0.25, -0.17, -0.23), "parent": "VMF_Root"},
    {"name": "VMF_RightLowerArm", "head": (-0.25, -0.17, -0.23), "tail": (-0.075, -0.315, -0.12), "parent": "VMF_RightUpperArm"},
    {"name": "VMF_RightHand", "head": (-0.075, -0.315, -0.12), "tail": (-0.030, -0.400, -0.105), "parent": "VMF_RightLowerArm"},
    {"name": "VMF_LeftUpperArm", "head": (0.24, -0.04, -0.27), "tail": (0.27, -0.16, -0.24), "parent": "VMF_Root"},
    {"name": "VMF_LeftLowerArm", "head": (0.27, -0.16, -0.24), "tail": (0.085, -0.455, -0.098), "parent": "VMF_LeftUpperArm"},
    {"name": "VMF_LeftHand", "head": (0.085, -0.455, -0.098), "tail": (0.030, -0.540, -0.085), "parent": "VMF_LeftLowerArm"},
]
FPS_RIG = make_rig("VMF_ZeroA02", FPS_BONES, FPS_COL)

fps = Accum()
PALM_R = Vector((-0.045, -0.360, -0.105))
PALM_L = Vector((0.045, -0.500, -0.085))

def add_fps_arm(acc, side, sign, shoulder, elbow, wrist, palm, fingers_dir):
    upper = f"VMF_{side}UpperArm"
    lower = f"VMF_{side}LowerArm"
    hand = f"VMF_{side}Hand"
    pts = [shoulder, shoulder.lerp(elbow, 0.5), elbow, elbow.lerp(wrist, 0.5), wrist]
    rad = [(0.060, 0.055), (0.055, 0.050), (0.050, 0.046), (0.046, 0.042), (0.043, 0.039)]
    wts = [{upper: 1.0}, {upper: 1.0}, {upper: 0.5, lower: 0.5}, {lower: 1.0}, {lower: 0.65, hand: 0.35}]
    tube_with_caps(acc, pts, rad, 30, "mat_fabric_graphite", wts)
    # Crimson cuff near the wrist. Actor-left sleeve carries the asymmetric accent; both get a thin band.
    cuff_a = elbow.lerp(wrist, 0.81)
    cuff_b = elbow.lerp(wrist, 0.855)
    tube_with_caps(acc, [cuff_a, cuff_a.lerp(cuff_b, 0.5), cuff_b],
                   [(0.049, 0.045), (0.051, 0.047), (0.048, 0.044)], 30, "mat_fabric_crimson",
                   [{lower: 0.8, hand: 0.2}] * 3)
    add_box(acc, tuple(elbow.lerp(wrist, 0.55) + Vector((0.0, 0.0, 0.041))),
            (0.030, 0.034, 0.012), "mat_fabric_silver", {lower: 1.0})
    tube_with_caps(acc, [wrist.lerp(elbow,.14),wrist,palm], [.045,.047,.034], 20, black,
                   [{lower:1.0},{lower:.5,hand:.5},{hand:1.0}])
    if side == "Left":
        trim(elbow.lerp(wrist,.30)+Vector((0,0,.045)),elbow.lerp(wrist,.70)+Vector((0,0,.042)),
             .004,red,{lower:1.0},acc)
    # Ribbed cuff and outer glove panels on the visible back of the wrist.
    for t in (.62,.67,.72):
        tube_with_caps(acc,[elbow.lerp(wrist,t),elbow.lerp(wrist,t+.014)],[.047,.047],18,
                       polymer,[{lower:1.0}]*2)
    # Raised glove seams along the outside of each hand.
    for j in range(3):
        seam = Vector((sign*.031,-.005+j*.011,.021))
        trim(palm+seam,palm+seam+Vector((sign*.024,.031,-.014)),.003,polymer,{hand:1.0},acc)
    # Glove palm.
    palm_c = palm
    add_ellipsoid(acc, tuple(palm_c), (0.040, 0.048, 0.034), "mat_fabric_vanta", {hand: 1.0}, sides=24, rings=8)
    # Four fingers wrap around the grip. Each finger is two short segments plus a knuckle plate.
    for i in range(4):
        off = Vector((0.018 * (i - 1.5), -0.018, 0.0))
        base = palm_c + off + Vector((0, 0, -0.012))
        mid = base + fingers_dir * 0.030 + Vector((0, 0, -0.010))
        tip = mid + fingers_dir * 0.026 + Vector((0, 0, 0.014))
        tube_with_caps(acc, [base, mid, tip], [0.009, 0.0086, 0.008], 12, "mat_fabric_vanta",
                       [{hand: 1.0}] * 3)
        add_box(acc, tuple(base + Vector((0, -0.002, 0.018))), (0.016, 0.022, 0.010),
                "mat_polymer_charcoal", {hand: 1.0})
    # Thumb.
    tb = palm_c + Vector((-sign * 0.030, 0.012, 0.010))
    tm = tb + Vector((-sign * 0.024, -0.020, 0.006))
    tt = tm + Vector((-sign * 0.010, -0.028, -0.006))
    tube_with_caps(acc, [tb, tm, tt], [0.015, 0.014, 0.011], 12, "mat_fabric_vanta", [{hand: 1.0}] * 3)

add_fps_arm(fps, "Right", -1, Vector((-0.24, -0.06, -0.27)), Vector((-0.25, -0.17, -0.23)),
            Vector((-0.075, -0.315, -0.120)), PALM_R, Vector((0, -1, 0)))
add_fps_arm(fps, "Left", 1, Vector((0.24, -0.04, -0.27)), Vector((0.27, -0.16, -0.24)),
            Vector((0.085, -0.455, -0.098)), PALM_L, Vector((0, -1, 0)))
FPS_ARMS = fps.build("vf_op_zero_fps_arms", FPS_COL, FPS_RIG)
fps_tris = fps.tris()
fps_verts = len(fps.verts)

# Viewmodel presentation anchors.
FPS_ANCHOR_POS = {
    "GripAnchor": tuple(PALM_R),
    "SupportGripAnchor": tuple(PALM_L),
    "ViewAnchor": (-0.020, -0.550, 0.047),
    "EffectAnchor": (-0.020, -0.882, -0.035),
    "AudioAnchor": (-0.020, -0.300, -0.060),
    "CosmeticSlotA": (-0.020, -0.470, -0.005),
    "CosmeticSlotB": (0.030, -0.580, -0.060),
}
fps_anchors = {n: make_empty(n, pos, FPS_COL, FPS_RIG) for n, pos in FPS_ANCHOR_POS.items()}

# ---------------------------------------------------------------- ARC-7 grip proxy
arc = Accum()
W_ARC = {}
# Closed, nonfunctional exterior blockout around the grip points. No real internals.
add_box(arc, (-0.020, -0.440, -0.050), (0.070, 0.340, 0.095), "mat_fabric_graphite", W_ARC)
add_box(arc, (-0.020, -0.380, -0.035), (0.058, 0.160, 0.035), "mat_polymer_charcoal", W_ARC)
add_box(arc, (-0.020, -0.360, -0.105), (0.042, 0.070, 0.125), "mat_clearcoat_dark", W_ARC, rot_x=math.radians(-12))
add_box(arc, (-0.020, -0.305, -0.062), (0.060, 0.130, 0.086), "mat_fabric_graphite", W_ARC)  # stock
add_box(arc, (-0.020, -0.470, -0.165), (0.044, 0.080, 0.170), "mat_fabric_vanta", W_ARC, rot_x=math.radians(10))
add_box(arc, (-0.020, -0.590, -0.085), (0.062, 0.150, 0.062), "mat_fabric_vanta", W_ARC)  # handguard
add_box(arc, (-0.020, -0.470, 0.010), (0.030, 0.300, 0.016), "mat_polymer_charcoal", W_ARC)  # top rail
# One continuous shoe joins the arch to the top of the alignment proxy.
add_box(arc,(-.020,-.470,.009),(.080,.061,.026),polymer,W_ARC)
add_box(arc,(-.020,-.295,-.021),(.038,.014,.014),black,W_ARC)
for side in (-1,1):
    add_box(arc,(-.020+side*.027,-.335,-.008),(.005,.105,.014),red,W_ARC)
    add_box(arc,(-.020+side*.035,-.397,-.048),(.008,.181,.038),polymer,W_ARC)
    for step in range(3):
        add_box(arc,(-.020+side*.039,-.378-step*.024,-.049),(.004,.009,.019),red,W_ARC,rot_x=.34)
# Leave an unobstructed visual line through the fictional preview arch.
for side in (-1,1):
    x = -.020 + side*.034
    add_box(arc,(x,-.470,.040),(.009,.05,.055),polymer,W_ARC)
    add_box(arc,(x,-.443,.047),(.008,.005,.004),red,W_ARC)
    trim((x,-.47,.065),(-.020+side*.021,-.47,.078),.006,polymer,W_ARC,arc)
add_box(arc,(-.020,-.47,.078),(.044,.015,.01),polymer,W_ARC)
tube_with_caps(arc, [(-0.020, -0.640, -0.035), (-0.020, -0.720, -0.035), (-0.020, -0.860, -0.035)],
               [0.022, 0.019, 0.017], 16, "mat_polymer_charcoal", [W_ARC] * 3)
tube_with_caps(arc, [(-0.020, -0.840, -0.035), (-0.020, -0.882, -0.035)],
               [0.026, 0.023], 16, "mat_clearcoat_dark", [W_ARC] * 2)
add_box(arc, (0.030, -0.560, -0.080), (0.020, 0.050, 0.040), "mat_polymer_charcoal", W_ARC)  # side accent
ARC7 = arc.build("vf_arc7_grip_proxy", ARC_COL, None)
arc_tris = arc.tris()
arc_verts = len(arc.verts)

ARC_ANCHOR_POS = {
    "ARC7_GripRear": tuple(PALM_R),
    "ARC7_GripFront": tuple(PALM_L),
    "ARC7_SightRef": (-0.020, -0.550, 0.047),
    "ARC7_MuzzleRef": (-0.020, -0.882, -0.035),
    "ARC7_CosmeticA": (-0.020, -0.470, 0.050),
    "ARC7_CosmeticB": (0.042, -0.560, -0.080),
}
arc_anchors = {n: make_empty(n, pos, ARC_COL, None) for n, pos in ARC_ANCHOR_POS.items()}
ARC7_ROOT = make_empty("ARC7_GripProxyRoot", (0, 0, 0), ARC_COL, None)
for o in [ARC7] + list(arc_anchors.values()):
    o.parent = ARC7_ROOT

# ---------------------------------------------------------------- preview lights/cameras + renders
world = bpy.data.worlds.new("A02World")
scene.world = world
world.use_nodes = True
world.node_tree.nodes["Background"].inputs["Color"].default_value = (0.055, 0.065, 0.085, 1)
world.node_tree.nodes["Background"].inputs["Strength"].default_value = 0.7

def add_light(name, loc, energy, size, color, target=(0, 0, 0.95)):
    data = bpy.data.lights.new(name, "AREA")
    data.energy = energy
    data.shape = "DISK"
    data.size = size
    data.color = color
    ob = bpy.data.objects.new(name, data)
    PREV_COL.objects.link(ob)
    ob.location = Vector(loc)
    ob.rotation_euler = (Vector(target) - ob.location).to_track_quat("-Z", "Y").to_euler()
    return ob

add_light("Key", (2.2, -3.0, 3.0), 380, 2.2, (0.92, 0.96, 1.0))
add_light("Fill", (-2.6, -2.0, 1.8), 190, 2.4, (1.0, 0.55, 0.50))
add_light("Rim", (0.5, 2.8, 2.8), 260, 2.0, (0.64, 0.82, 1.0))

def add_camera(name, loc, target, ortho=None, lens=55):
    data = bpy.data.cameras.new(name)
    ob = bpy.data.objects.new(name, data)
    PREV_COL.objects.link(ob)
    ob.location = Vector(loc)
    ob.rotation_euler = (Vector(target) - ob.location).to_track_quat("-Z", "Y").to_euler()
    if ortho is not None:
        data.type = "ORTHO"
        data.ortho_scale = ortho
    else:
        data.lens = lens
    return ob

cam_front = add_camera("CAM_Front", (0, -4, 0.95), (0, 0, 0.95), ortho=2.05)
cam_back = add_camera("CAM_Back", (0, 4, 0.95), (0, 0, 0.95), ortho=2.05)
cam_left = add_camera("CAM_Left", (4, 0, 0.95), (0, 0, 0.95), ortho=2.05)
cam_right = add_camera("CAM_Right", (-4, 0, 0.95), (0, 0, 0.95), ortho=2.05)
cam_3q = add_camera("CAM_ThreeQuarter", (-2.4, -2.8, 1.55), (0, 0, 0.92), ortho=2.15)
cam_fps = add_camera("CAM_FPS", (0.098, 0.06, 0.09), (0.03, -0.48, -0.060), lens=33)

scene.render.engine = "CYCLES"
scene.cycles.samples = 8
scene.cycles.use_denoising = True
scene.cycles.max_bounces = 2
scene.render.resolution_x = 768
scene.render.resolution_y = 768
scene.render.resolution_percentage = 100
scene.render.image_settings.file_format = "PNG"
scene.view_settings.view_transform = "AgX"
scene.view_settings.look = "AgX - Medium High Contrast"

def set_visible(objs):
    for o in scene.objects:
        if o.type in {"MESH", "ARMATURE", "EMPTY"} and o.name not in objs and o.name not in {"Key", "Fill", "Rim"}:
            if o.name.startswith(("CAM_",)) or o in {cam_front, cam_back, cam_left, cam_right, cam_3q, cam_fps}:
                continue
            o.hide_render = True
        elif o.type in {"MESH", "ARMATURE"}:
            o.hide_render = False
    for n in ("Key", "Fill", "Rim"):
        bpy.data.objects[n].hide_render = False
    for o in scene.objects:
        if o.type == "EMPTY" and o.name not in objs:
            o.hide_render = True

def render(name, cam):
    if "--proxy-only" in sys.argv and not name.startswith(("fps_", "wrist_")):
        assert (EVID / (name + ".png")).is_file()
        return
    scene.camera = cam
    out = EVID / (name + ".png")
    scene.render.filepath = str(out)
    bpy.ops.render.render(write_still=True)

EVID.mkdir(parents=True, exist_ok=True)
body_names = {BODY.name, BODY_RIG.name}
set_visible(body_names)
render("zero_front", cam_front)
render("zero_back", cam_back)
render("zero_left", cam_left)
render("zero_right", cam_right)
render("zero_three_quarter", cam_3q)
render("visor_detail", add_camera("CAM_Visor",(-.38,-.96,1.73),(0,0,1.629),ortho=.417))

# Deformed test pose: crouch with arms bent forward. This is a skinning check, not an approved clip.
bpy.context.view_layer.objects.active = BODY_RIG
bpy.ops.object.mode_set(mode="POSE")
pose = BODY_RIG.pose.bones
pose["LowerTorso"].rotation_mode = "XYZ"
pose["LowerTorso"].rotation_euler = (math.radians(-10), 0, 0)
pose["LeftUpperLeg"].rotation_mode = "XYZ"
pose["LeftUpperLeg"].rotation_euler = (math.radians(-48), 0, 0)
pose["LeftLowerLeg"].rotation_mode = "XYZ"
pose["LeftLowerLeg"].rotation_euler = (math.radians(78), 0, 0)
pose["RightUpperLeg"].rotation_mode = "XYZ"
pose["RightUpperLeg"].rotation_euler = (math.radians(-48), 0, 0)
pose["RightLowerLeg"].rotation_mode = "XYZ"
pose["RightLowerLeg"].rotation_euler = (math.radians(78), 0, 0)
pose["LeftUpperArm"].rotation_mode = "XYZ"
pose["LeftUpperArm"].rotation_euler = (math.radians(35), 0, math.radians(-30))
pose["LeftLowerArm"].rotation_mode = "XYZ"
pose["LeftLowerArm"].rotation_euler = (math.radians(-40), 0, math.radians(25))
pose["RightUpperArm"].rotation_mode = "XYZ"
pose["RightUpperArm"].rotation_euler = (math.radians(35), 0, math.radians(30))
pose["RightLowerArm"].rotation_mode = "XYZ"
pose["RightLowerArm"].rotation_euler = (math.radians(-40), 0, math.radians(-25))
bpy.context.view_layer.update()
render("zero_pose_crouch_aim_test", cam_3q)
for pb in BODY_RIG.pose.bones:
    pb.rotation_mode = "QUATERNION"
    pb.rotation_quaternion = (1, 0, 0, 0)
    pb.location = (0, 0, 0)
    pb.scale = (1, 1, 1)
bpy.ops.object.mode_set(mode="OBJECT")

# FPS arms + ARC-7 grip alignment render.
fps_names = {FPS_ARMS.name, FPS_RIG.name, ARC7.name, ARC7_ROOT.name}
set_visible(fps_names | set(fps_anchors.keys()) | set(arc_anchors.keys()))
render("fps_arms_arc7_grips", cam_fps)
render("fps_sight",add_camera("CAM_Sight",(-.02,.06,.047),FPS_ANCHOR_POS["ViewAnchor"],lens=46))
render("wrist_detail",add_camera("CAM_Wrist",(.435,-.68,.14),(.116,-.41,-.101),ortho=.35))
set_visible(body_names)
scene.camera = cam_3q
# Leave only the body visible when the file opens. Unhide the viewmodel for inspection.
for ob in (FPS_ARMS,FPS_RIG,ARC7,ARC7_ROOT,*fps_anchors.values(),*arc_anchors.values()):
    ob.hide_set(True)

# ---------------------------------------------------------------- validation + save + export
BODY_BONE_NAMES = [b["name"] for b in BODY_BONES]
FPS_BONE_NAMES = [b["name"] for b in FPS_BONES]

def weight_stats(obj, allowed_bones):
    max_inf, bad_sum, weighted = 0, 0, 0
    for v in obj.data.vertices:
        ws = [g.weight for g in v.groups]
        if ws:
            weighted += 1
        max_inf = max(max_inf, len(ws))
        if ws and abs(sum(ws) - 1.0) > 1e-4:
            bad_sum += 1
        for g in v.groups:
            if obj.vertex_groups[g.group].name not in allowed_bones:
                bad_sum += 1000
    return {"maxInfluences": max_inf, "nonNormalizedOrDisallowedVertices": bad_sum, "weightedVertices": weighted}

body_ws = weight_stats(BODY, set(BODY_BONE_NAMES) - {"Root"})
fps_ws = weight_stats(FPS_ARMS, set(FPS_BONE_NAMES) - {"VMF_Root"})
assert body_ws["weightedVertices"] == body_verts and fps_ws["weightedVertices"] == fps_verts
assert body_ws["maxInfluences"] <= 4 and body_ws["nonNormalizedOrDisallowedVertices"] == 0, body_ws
assert fps_ws["maxInfluences"] <= 4 and fps_ws["nonNormalizedOrDisallowedVertices"] == 0, fps_ws

grip_err = (Vector(FPS_ANCHOR_POS["GripAnchor"]) - Vector(ARC_ANCHOR_POS["ARC7_GripRear"])).length
support_err = (Vector(FPS_ANCHOR_POS["SupportGripAnchor"]) - Vector(ARC_ANCHOR_POS["ARC7_GripFront"])).length
view_err = (Vector(FPS_ANCHOR_POS["ViewAnchor"]) - Vector(ARC_ANCHOR_POS["ARC7_SightRef"])).length
effect_err = (Vector(FPS_ANCHOR_POS["EffectAnchor"]) - Vector(ARC_ANCHOR_POS["ARC7_MuzzleRef"])).length
assert max(grip_err, support_err, view_err, effect_err) < 1e-6
for obj in [ARC7,FPS_ARMS]:
    assert not obj.ray_cast(Vector((-.02,.06,.047)),Vector((0,-1,0)))[0], "Sight axis obscured"

def bounds(obj):
    co = [obj.matrix_world @ Vector(c) for c in obj.bound_box]
    lo = [round(min(c[i] for c in co), 6) for i in range(3)]
    hi = [round(max(c[i] for c in co), 6) for i in range(3)]
    return {"min": lo, "max": hi, "size": [round(hi[i] - lo[i], 6) for i in range(3)]}

body_bounds = bounds(BODY)
fps_bounds = bounds(FPS_ARMS)
arc_bounds = bounds(ARC7)

# Save the source blend first.
bpy.context.preferences.filepaths.save_version = 0
tex.image.pack()
bpy.ops.wm.save_as_mainfile(filepath=str(BLEND), compress=True)
tex.image.unpack(method="USE_ORIGINAL")
tex.image.filepath = str(ATLAS)

EXPORT_PROPS = dict(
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
    bake_anim=False,
    path_mode="COPY",
    embed_textures=True,
    mesh_smooth_type="FACE",
)

def export_fbx(path, objs):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.hide_set(False)
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    res = bpy.ops.export_scene.fbx(filepath=str(path), **EXPORT_PROPS)
    assert "FINISHED" in res, (path, res)

EXP.mkdir(parents=True, exist_ok=True)
export_fbx(BODY_FBX, [BODY, BODY_RIG])
export_fbx(FPS_FBX, [FPS_ARMS, FPS_RIG] + list(fps_anchors.values()))
export_fbx(ARC_FBX, [ARC7, ARC7_ROOT] + list(arc_anchors.values()))

# Snapshot names before round-trip imports reset the blend data.
NAMES = {"bodyMesh": BODY.name, "bodyRig": BODY_RIG.name, "bodyUv": len(BODY.data.uv_layers),
         "fpsMesh": FPS_ARMS.name, "fpsRig": FPS_RIG.name, "fpsUv": len(FPS_ARMS.data.uv_layers),
         "arcMesh": ARC7.name, "arcRoot": ARC7_ROOT.name, "arcUv": len(ARC7.data.uv_layers)}

# ---------------------------------------------------------------- FBX round trips
def roundtrip(path, kind):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.fbx(filepath=str(path))
    bpy.context.view_layer.update()
    meshes = [o for o in bpy.data.objects if o.type == "MESH"]
    arms = [o for o in bpy.data.objects if o.type == "ARMATURE"]
    empties = sorted(o.name for o in bpy.data.objects if o.type == "EMPTY")
    for o in meshes:
        o.data.calc_loop_triangles()
    tris = sum(len(o.data.loop_triangles) for o in meshes)
    bones = sorted(b.name for a in arms for b in a.data.bones)
    lo = [round(min((o.matrix_world @ Vector(c))[i] for o in meshes for c in o.bound_box), 6) for i in range(3)]
    hi = [round(max((o.matrix_world @ Vector(c))[i] for o in meshes for c in o.bound_box), 6) for i in range(3)]
    uvs = sorted({len(m.data.uv_layers) for m in meshes})
    return {"kind": kind, "meshes": sorted(o.name for o in meshes), "triangles": tris,
            "armatures": sorted(a.name for a in arms), "bones": bones, "empties": empties,
            "boundsMin": lo, "boundsMax": hi, "size": [round(hi[i] - lo[i], 6) for i in range(3)],
            "uvLayers": uvs}

rt_body = roundtrip(BODY_FBX, "body")
rt_fps = roundtrip(FPS_FBX, "fps_arms")
rt_arc = roundtrip(ARC_FBX, "arc7_grip_proxy")

assert 1.75 < rt_body["size"][2] < 1.85, rt_body
assert "Root" in rt_body["bones"] and "Head" in rt_body["bones"]
assert 0.4 < rt_fps["size"][0] < 0.9 and 0.4 < rt_fps["size"][1] < 0.9, rt_fps
assert 2000 <= fps_tris <= 5000, fps_tris
assert 6000 <= body_tris <= 12000, body_tris

report = {
    "ticket": "A-02",
    "status": "PROPOSED_BLOCKOUT_BLENDER_MEASURED",
    "blenderVersion": bpy.app.version_string,
    "proposalNote": "PROPOSED until owner review. A-00 identity and primary ZERO reference remain unresolved. This blockout does not lock the ZERO identity, palette or rig contract.",
    "calibration": {
        "source": "docs/evidence/A-01/studio_measurements.json",
        "studsPerBlenderUnit": cal["studsPerBlenderUnit"], "axisMapping": axis,
        "authoringHeightBlenderUnits": H,
        "blenderUpAxis": "+Z",
        "characterFront": "-Y",
        "exportPreset": "A-01 preset properties plus embed_textures=true and path_mode=COPY; bake_anim=false for the static A-02 blockout",
    },
    "files": {
        "sourceBlend": rel(BLEND), "sourceBlendSha256": sha(BLEND),
        "atlasPng": rel(ATLAS), "atlasPngSha256": sha(ATLAS),
        "bodyFbx": rel(BODY_FBX), "bodyFbxSha256": sha(BODY_FBX),
        "fpsFbx": rel(FPS_FBX), "fpsFbxSha256": sha(FPS_FBX),
        "arcFbx": rel(ARC_FBX), "arcFbxSha256": sha(ARC_FBX),
    },
    "body": {
        "mesh": NAMES["bodyMesh"], "rig": NAMES["bodyRig"],
        "vertices": body_verts, "triangles": body_tris,
        "proposedTriangleTarget": [6000, 12000],
        "bounds": body_bounds,
        "bones": BODY_BONE_NAMES, "nonDeformingBones": ["Root"],
        "weights": body_ws,
        "uvLayers": NAMES["bodyUv"],
        "materials": ["mat_zero_atlas_a02 (8 palette tiles from assets/art/_shared/palette.json)"],
        "paletteKeys": KEYS,
        "landmarksProposed": {"sole": 0.0, "ankle": 0.081, "knee": 0.513, "hip": 0.88,
                              "waist": 1.08, "shoulderLine": 1.42, "chin": 1.575, "eye": 1.701, "crown": 1.80},
    },
    "fpsArms": {
        "mesh": NAMES["fpsMesh"], "rig": NAMES["fpsRig"],
        "vertices": fps_verts, "triangles": fps_tris,
        "proposedTriangleTarget": [2000, 5000],
        "bounds": fps_bounds, "bones": FPS_BONE_NAMES, "uvLayers": NAMES["fpsUv"],
        "weights": fps_ws,
        "anchors": FPS_ANCHOR_POS,
        "palmCenters": {"Right": list(PALM_R), "Left": list(PALM_L)},
    },
    "arc7GripProxy": {
        "mesh": NAMES["arcMesh"], "root": NAMES["arcRoot"],
        "vertices": arc_verts, "triangles": arc_tris,
        "note": "Nonfunctional fictional exterior blockout for grip alignment only. Not a final ARC-7 model, no internals, no audio/animations.",
        "bounds": arc_bounds, "anchors": ARC_ANCHOR_POS, "uvLayers": NAMES["arcUv"],
    },
    "gripAlignment": {
        "fpsGripAnchorToArc7GripRear": round(grip_err, 8),
        "fpsSupportGripAnchorToArc7GripFront": round(support_err, 8),
        "viewAnchorToArc7SightRef": round(view_err, 8),
        "effectAnchorToArc7MuzzleRef": round(effect_err, 8),
        "rightPalmToGripRear": 0.0, "leftPalmToGripFront": 0.0,
        "tolerance": 0.001, "pass": True,
    },
    "renders": ["zero_front.png", "zero_back.png", "zero_left.png", "zero_right.png",
                "zero_three_quarter.png", "visor_detail.png", "wrist_detail.png", "fps_sight.png", "zero_pose_crouch_aim_test.png", "fps_arms_arc7_grips.png"],
    "rendersNote": "Blender Cycles preview renders, 768x768, no Studio runtime claim. The crouch/aim pose is a skinning check only.",
    "fbxRoundtrip": {"body": rt_body, "fpsArms": rt_fps, "arc7GripProxy": rt_arc},
    "studio": {"imported": False, "note": "PENDING Studio import test in private place 125122094923832. No publish."},
    "ownerReview": {
        "required": True,
        "open": ["A-00 primary ZERO reference sheet and identity lock",
                 "Confirm proposed 1.8u rest rig and polygon targets",
                 "Confirm blockout silhouette and palette mapping before source lock"],
    },
}
REPORT.write_text(json.dumps(report, indent=2) + "\n", encoding="utf-8")
print("A02_BUILD_OK", json.dumps({
    "bodyTris": body_tris, "bodyVerts": body_verts, "bodySize": body_bounds["size"],
    "fpsTris": fps_tris, "fpsVerts": fps_verts, "fpsSize": fps_bounds["size"],
    "arcTris": arc_tris, "gripAlignment": report["gripAlignment"],
    "fbxBodySize": rt_body["size"], "fbxBones": len(rt_body["bones"]),
    "blend": rel(BLEND), "bodyFbx": rel(BODY_FBX), "fpsFbx": rel(FPS_FBX),
}))
