import bpy,pathlib
root=pathlib.Path.cwd()
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(root/'docs/evidence/OPTIC-60/VF_ARC7_CleanArt.glb'))
obj=next(o for o in bpy.context.scene.objects if o.type=='MESH')
assert len(obj.data.uv_layers)>0
obj.data.materials.clear()
for f in obj.data.polygons: f.material_index=0
obj.name="VF_ARC7_CleanMesh"
bpy.ops.object.select_all(action="DESELECT");obj.select_set(True);bpy.context.view_layer.objects.active=obj
bpy.ops.export_scene.gltf(filepath=str(root/'docs/evidence/OPTIC-60/VF_ARC7_CleanMesh.glb'),export_format="GLB",use_selection=True,export_materials="NONE")
