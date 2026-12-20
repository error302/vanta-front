import bpy
from pathlib import Path
assert Path(bpy.data.filepath).name == "vf_op_zero_hero_v004.blend"
scene=bpy.context.scene
scene.render.resolution_x=scene.render.resolution_y=480
scene.render.resolution_percentage=100
scene.cycles.samples=2
scene.render.use_persistent_data=True
scene.render.image_settings.file_format="PNG"
out=Path("places/zero_motion_review/hero").resolve()
out.mkdir(exist_ok=True)
for action,n in (("Walk",22),("Tactical",14),("Crouch",26),("Dive",24)):
    for name,tail in (("RIG_ZeroA02",""),("ARC7_GripProxyRoot","_Grip")):
        obj=bpy.data.objects[name]
        clip=bpy.data.actions["ZERO_"+action+tail]
        obj.animation_data.action=clip
        obj.animation_data.action_slot=clip.slots[0]
        assert clip.frame_range[1]==n+1
    for frame in range(1,n+1):
        scene.frame_set(frame)
        scene.render.filepath=str(out/(action+"%03d.png"%frame))
        bpy.ops.render.render(write_still=True)
