"""Build ZERO action library and export pose channels for the live terrain IK solver.
Run in Blender 5.3 background mode on the existing v002 source.
"""
import math
import sys
from pathlib import Path
import bpy
from mathutils import Matrix, Vector

ROOT = Path(__file__).resolve().parents[2]
source = Path(bpy.data.filepath)
assert source.name == "vf_op_zero_bound_v002.blend"
out = ROOT / "docs/evidence/PLAY-04"
out.mkdir(parents=True, exist_ok=True)
scene = bpy.context.scene
scene.render.fps = 30
rig = bpy.data.objects["RIG_ZeroA02"]
prop = bpy.data.objects["ARC7_GripProxyRoot"]
pose = rig.pose.bones
update = bpy.context.view_layer.update
for obj in scene.objects:
    if obj.type == 'MESH':
        obj.hide_render = obj.name not in {"vf_op_zero_bound", "vf_arc7_grip_proxy"}

# Separate bone-parented pieces keep the atlas and existing skin weights intact.
def material(name, color, metal):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs['Base Color'].default_value = (*color,1)
    bsdf.inputs['Metallic'].default_value = metal
    bsdf.inputs['Roughness'].default_value = .38
    mat.diffuse_color = (*color, 1)
    mat.metallic = metal
    mat.roughness = .38
    return mat


shell = material("Graphite ceramic", (.058, .085, .116), .52)
rubber = material("Carbon welt", (.011, .016, .025), .04)
trim = material("Crimson inlay", (.58, .018, .036), .33)
added = []


def plate(bone, name, pos, size, radius, mat, angle=0):
    bpy.ops.mesh.primitive_cube_add(size=1, location=pos)
    obj = bpy.context.object
    obj.name = bone + "_" + name
    obj.dimensions = size
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    bevel = obj.modifiers.new("Edge", "BEVEL")
    bevel.width = radius
    bevel.segments = 2
    bpy.ops.object.modifier_apply(modifier=bevel.name)
    obj.rotation_euler.y = angle
    obj.data.materials.append(mat)
    update()
    world = obj.matrix_world.copy()
    obj.parent = rig
    obj.parent_type = 'BONE'
    obj.parent_bone = bone
    obj.matrix_world = world
    added.append(obj)


for side, sign in (("Left", 1), ("Right", -1)):
    shin = side+"LowerLeg"
    plate(shin, "FloatingKnee", (.105*sign,-.071,.502), (.149,.082,.156), .031, shell)
    plate(shin, "KneeInset", (.105*sign,-.112,.515), (.093,.009,.026), .004, rubber)
    plate(side+"Foot", "HeelCup", (.105*sign,.028,.054), (.139,.068,.073), .021, rubber)
    plate(side+"Foot", "HeelTab", (.105*sign,.063,.057), (.076,.008,.014), .003, trim)
    plate(side+"UpperArm", "Epaulette", (.273*sign,0,1.356), (.124,.195,.166), .037, shell, -.35*sign)
    plate(side+"LowerArm", "Bracer", (.414*sign,-.012,1.004), (.065,.123,.143), .022, shell, -.33*sign)
print("Detail triangles", sum(len(face.vertices)-2 for obj in added for face in obj.data.polygons))


def orient(name, target):
    p = pose[name]
    rot = (p.tail-p.head).rotation_difference(target-p.head)
    p.matrix = Matrix.Translation(p.head) @ rot.to_matrix().to_4x4() @ p.matrix.to_3x3().to_4x4()
    update()


def solve(a, b, goal, pole):
    start = pose[a].head.copy()
    n = (goal-start).normalized()
    r, t = pose[a].length, pose[b].length
    d = min((goal-start).length, r+t-.0005)
    along = (r*r+d*d-t*t)/(2*d)
    across = math.sqrt(max(0, r*r-along*along))
    orient(a, start+n*along+(pole-n*pole.dot(n)).normalized()*across)
    orient(b, start+n*d)


def ramp(x, a, b):
    f = min(1, max(0, (x-a)/(b-a)))
    return f*f*(3-2*f)


def animate(name, frames, span, stance, lift, sink, lean, bounce):
    for obj in (rig, prop):
        obj.animation_data_create()
        act = bpy.data.actions.new("ZERO_"+name+("_Grip" if obj==prop else ""))
        act.use_fake_user = True
        obj.animation_data.action = act
    rows = []
    diving = name == "Dive"
    for i in range(frames+1):
        t = i/frames
        beat = 2*math.pi*t
        for p in pose:
            p.matrix_basis = Matrix.Identity(4)
        update()
        phase = math.sin(beat)
        drop = sink + bounce*math.cos(beat*2-.6)
        pitch = math.radians(lean + 2*math.cos(beat*2))
        yaw = phase*.075
        stretch = flight = contact = 0
        if diving:
            stretch = ramp(t,.04,.47)
            contact = ramp(t,.29,.72)
            flight = ramp(t,0,.24)*(1-ramp(t,.28,.62))
            drop = .075 + .625*contact - .09*flight + .065*ramp(t,0,.07)*(1-ramp(t,.07,.17))
            pitch = math.radians(8+76*stretch)
            yaw = 0
        root = pose["Root"]
        root.matrix = Matrix.Translation((.018*phase,0,-drop)) @ root.matrix
        update()
        pelvis = pose["LowerTorso"]
        leanBase = pitch*(.9 if diving else .29)
        pelvis.matrix = Matrix.Translation(pelvis.head) @ Matrix.Rotation(leanBase,4,"X") @ pelvis.bone.matrix_local.to_3x3().to_4x4()
        update()
        torso = pose["UpperTorso"]
        torso.matrix = Matrix.Translation(torso.head) @ Matrix.Rotation(yaw,4,"Z") @ Matrix.Rotation(pitch,4,"X") @ torso.bone.matrix_local.to_3x3().to_4x4()
        update()
        orient("Head",pose["Head"].head+Vector((0,-.06-.68*stretch,1)))
        center = torso.tail + Vector((-.045,.035-.08*stretch,-.037+.095*stretch))
        prop.matrix_world = Matrix.Translation(center) @ Matrix.Rotation(yaw,4,"Z") @ Matrix.Rotation(math.radians(-22 if name=="Tactical" else -4),4,"X")
        update()
        for side, sign in (("Left",1),("Right",-1)):
            x = (t+(0 if sign==1 else .5))%1
            u = max(0,(x-stance)/(1-stance))
            y = span*(2*x/stance-1 if x<stance else 1-2*ramp(u,0,1))
            z = lift*math.sin(math.pi*u)**1.35*(1+.23*math.cos(math.pi*u))
            if diving:
                y = -.095*sign*(1-stretch) + (.63+.045*sign)*stretch
                z = (.47+sign*.053)*flight+.048*stretch
            foot = Vector((sign*(.125+.055*stretch),y,.081+z))
            solve(side+"UpperLeg",side+"LowerLeg",foot,Vector((sign*(.18+.8*stretch),-1,0)))
            sole = pose[side+"Foot"]
            ankle = sole.head.copy()
            tilt = -.52*z/max(.18,lift)-.8*stretch
            sole.matrix = Matrix.Translation(ankle) @ Matrix.Rotation(tilt,4,"X") @ sole.bone.matrix_local.to_3x3().to_4x4()
            update()
            if sign==1:
                channels = [ankle.z-.081,pose["LowerTorso"].head.z-.88,pitch,tilt]
            grip = bpy.data.objects["ARC7_GripFront" if sign==1 else "ARC7_GripRear"].matrix_world.translation
            wrist = grip-Vector((-sign*.37,-.9,.08 if sign==1 else -.28)).normalized()*.082
            solve(side+"UpperArm",side+"LowerArm",wrist,Vector((sign*.7,.2,-1)))
            orient(side+"Hand",grip)
        for p in pose:
            p.rotation_mode = "QUATERNION"
            p.keyframe_insert("location",frame=i+1)
            p.keyframe_insert("rotation_quaternion",frame=i+1)
        prop.rotation_mode = "QUATERNION"
        prop.keyframe_insert("location",frame=i+1)
        prop.keyframe_insert("rotation_quaternion",frame=i+1)
        rows.append([round(x,5) for x in ([stretch,contact,flight] if diving else channels)])
    if not diving:
        assert rows[0]==rows[-1], (name, rows[0],rows[-1])
    print(name,frames,rows[0],rows[frames//2])
    return rows


clips = {}
for args in [("Walk",22,.255,.52,.13,.066,8,.013),
             ("Crouch",26,.193,.56,.073,.268,21,.009),
             ("Dive",24,0,.5,0,0,0,0),
             ("Tactical",14,.305,.32,.32,.119,24,.027)]:
    clips[args[0]]=animate(*args)
    scene.frame_end = args[1]+1
    scene.frame_set(1+round(args[1]*(.55 if args[0]=="Dive" else .12)))
    if "--preview" in sys.argv:
        scene.camera = bpy.data.objects["CAM_ThreeQuarter"]
        scene.render.resolution_percentage = 100
        scene.render.resolution_x = scene.render.resolution_y = 480
        scene.cycles.samples = 4
        scene.render.filepath = str(out/(args[0]+".png"))
        bpy.ops.render.render(write_still=True)
scene.frame_end = 14
scene.frame_set(1)
scene.camera = bpy.data.objects["CAM_ThreeQuarter"]
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(source.with_name("vf_op_zero_motion_v003.blend")),compress=True)
with (ROOT/"src/shared/ZeroCurves.luau").open("w",newline="\n") as f:
    f.write("--!strict\n-- Generated from ZERO by scripts/art/animate_zero.py. Ankle lift, pelvis, pitch, shoe angle. Dive uses reach, landing, lift.\nreturn {\n")
    for name,rows in clips.items():
        f.write(name+" = {\n")
        for row in rows:
            f.write("{"+", ".join(map(str,row))+"},\n")
        f.write("},\n")
    f.write("}\n")
