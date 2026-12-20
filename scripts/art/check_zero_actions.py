"""Run with Blender -b on the v004 hero file, without modifying the source."""
from pathlib import Path
import bpy
import math

scene = bpy.context.scene
assert Path(bpy.data.filepath).name == "vf_op_zero_hero_v004.blend"
rig = bpy.data.objects["RIG_ZeroA02"]
root = bpy.data.objects["ARC7_GripProxyRoot"]
assert len(rig.pose.bones)==16
for name, n in (("Walk",22),("Tactical",14),("Crouch",26),("Dive",24)):
    for obj,suffix in ((rig,""),(root,"_Grip")):
        action=bpy.data.actions["ZERO_"+name+suffix]
        obj.animation_data.action=action
        obj.animation_data.action_slot=action.slots[0]
        assert tuple(action.frame_range)==(1,n+1)
    last={}
    worst=0
    grip=0
    for i in range(n+1):
        scene.frame_set(i+1)
        matrices={p.name:p.matrix.copy() for p in rig.pose.bones}
        if i==0:
            initial=matrices
        for bone,matrix in matrices.items():
            assert abs(matrix.determinant()-1)<.001
            if last:
                diff=last[bone].to_quaternion().rotation_difference(matrix.to_quaternion()).angle
                worst=max(worst,math.degrees(min(diff,2*math.pi-diff)))
        for side,tag in (("Left","Front"),("Right","Rear")):
            p=rig.pose.bones[side+"Hand"]
            point=p.head+(p.tail-p.head).normalized()*.082
            target=bpy.data.objects["ARC7_Grip"+tag].matrix_world.translation
            grip=max(grip,(point-target).length)
        last=matrices
    if name!="Dive":
        assert all(abs(a-b)<1e-4 for bone,m in last.items() for r1,r2 in zip(m,initial[bone]) for a,b in zip(r1,r2))
    assert grip < .0001 and worst < 35
    print(name,n,"frames, max grip error mm",round(grip*1000,2),"max bone step degrees",round(worst,2))
graph=bpy.context.evaluated_depsgraph_get()
tris=0
for obj in scene.objects:
    if obj.type in {"MESH","CURVE"} and not obj.hide_render:
        evaluated=obj.evaluated_get(graph)
        m=evaluated.to_mesh()
        tris+=sum(len(f.vertices)-2 for f in m.polygons)
        evaluated.to_mesh_clear()
print("Presentation scene triangles",tris)
