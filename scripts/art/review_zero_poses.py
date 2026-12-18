"""PROPOSED still-pose checks, independent of runtime motion and collision."""
import json
import math
import sys
from pathlib import Path
import bpy
from mathutils import Matrix, Vector

ROOT = Path(__file__).resolve().parents[2]
out = ROOT / "docs/evidence/A-02/v002"
scene = bpy.context.scene
rig = bpy.data.objects["RIG_ZeroA02"]
prop = bpy.data.objects["ARC7_GripProxyRoot"]
actor = bpy.data.objects["vf_op_zero_bound"]
pose = rig.pose.bones
update = bpy.context.view_layer.update
assert Path(bpy.data.filepath).name == "vf_op_zero_bound_v002.blend"
assert len(pose) == 16 and not rig.animation_data
for obj in scene.objects:
    if obj.type == 'MESH':
        obj.hide_render = obj.name not in {actor.name, "vf_arc7_grip_proxy"}
scene.camera = bpy.data.objects["CAM_ThreeQuarter"]
scene.render.resolution_x = scene.render.resolution_y = 720
scene.cycles.samples = 8


def orient(name, target):
    bone = pose[name]
    axis = (bone.tail - bone.head).normalized()
    rotation = axis.rotation_difference((target - bone.head).normalized())
    bone.matrix = Matrix.Translation(bone.head) @ rotation.to_matrix().to_4x4() @ bone.matrix.to_3x3().to_4x4()
    update()


def bend(first, second, goal, pole):
    a, b = pose[first], pose[second]
    v = goal - a.head
    d, r, t = v.length, a.length, b.length
    assert abs(r-t) < d <= r+t+1e-5, (first, d, r+t)
    n = v.normalized()
    along = (r*r + d*d - t*t)/(2*d)
    across = math.sqrt(max(0, r*r - along*along))
    side = (pole - n * pole.dot(n)).normalized()
    orient(first, a.head + n*along + side*across)
    orient(second, goal)
    assert (pose[second].tail - goal).length < 0.0001


def capture(name):
    if "--check-only" in sys.argv:
        return
    scene.render.filepath = str(out / (name + ".png"))
    bpy.ops.render.render(write_still=True)


# Drop, forward lean, left/right ankle Y and Z, prop center height, prop pitch.
samples = {
    "ready": (.032, 4, (-.07,.081), (.08,.081), 1.39, 0),
    "walk": (.074, 8, (-.255,.081), (.198,.133), 1.37, 6),
    "crouch": (.272, 19, (-.16,.081), (.085,.081), 1.285, -2),
    "sprint": (.137, 24, (.31,.34), (-.28,.081), 1.312, 22),
}
results = {}
for name, (drop, lean, left, right, height, pitch) in samples.items():
    for p in pose:
        p.matrix_basis = Matrix.Identity(4)
    update()
    root = pose["Root"]
    root.matrix = Matrix.Translation((0,0,-drop)) @ root.matrix
    update()
    torso = pose["UpperTorso"]
    orient("UpperTorso", torso.head + Vector((0,-math.sin(math.radians(lean)),math.cos(math.radians(lean)))))
    orient("Head", pose["Head"].head + Vector((0,-.055,1)))
    prop.matrix_world = Matrix.Translation((-.045, -.025, height)) @ Matrix.Rotation(math.radians(pitch),4,"X")
    update()
    contacts = {}
    for side, sign, ankle in [("Left",1,left),("Right",-1,right)]:
        foot = Vector((sign*.125, *ankle))
        bend(side+"UpperLeg",side+"LowerLeg",foot,Vector((sign*.28,-1,0)))
        sole = pose[side+"Foot"]
        sole.matrix = Matrix.Translation(foot) @ sole.bone.matrix_local.to_3x3().to_4x4()
        update()
        anchor = "ARC7_GripFront" if sign == 1 else "ARC7_GripRear"
        grip = bpy.data.objects[anchor].matrix_world.translation
        palm_dir = Vector((-sign*.37,-.90,.08 if sign==1 else -.28)).normalized()
        wrist = grip - palm_dir*.082
        bend(side+"UpperArm",side+"LowerArm",wrist,Vector((sign*.7,.20,-1)))
        orient(side+"Hand",grip)
        hand = pose[side+"Hand"]
        error = (hand.head+(hand.tail-hand.head).normalized()*.082-grip).length
        assert error < 1e-4
        contacts[side] = error
    evaluated = actor.evaluated_get(bpy.context.evaluated_depsgraph_get())
    minimum = min(v.co.z for v in evaluated.data.vertices)
    assert abs(minimum) < .005, (name,minimum)
    results[name] = {"gripLandmarkError":contacts, "lowestVertexZ":minimum,
                     "poseBasis":{p.name:[list(r) for r in p.matrix_basis] for p in pose}}
    capture("pose_" + name)
if "--check-only" not in sys.argv:
    (out / "poses.json").write_text(json.dumps(results,indent=2)+"\n")
print("POSES PASS", list(results))
