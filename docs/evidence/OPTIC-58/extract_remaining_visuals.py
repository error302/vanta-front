import bpy,pathlib,json,hashlib
from mathutils import Vector
root=pathlib.Path.cwd()
out=root/'docs/evidence/OPTIC-58'
source=root/'local-work/ASSET-INTAKE-41/owner-moved-models/sights_free_kit_v2.0.glb'
groups={
 2:('Sight 2_Sight2_0','Sight 2 Lens_Lens_0'),
 3:('Sight 3_Sight3_0','Sight 3.001_Lens_0'),
 4:('Sight 4_Sight4_0','Sight 3 Lens_Lens_0'),
 5:('Sight 5_Sight5_0','Scope 5 Lens_Lens_0'),
 6:('Sight 6_Sight6_0','Sight 2 Lens.001_Lens_0'),
}
bpy.ops.import_scene.gltf(filepath=str(source))
objects={o.name:o for o in bpy.context.scene.objects if o.type=='MESH'}
receipts=[]
for i,names in groups.items():
 chosen=[objects[n] for n in names]
 bounds=[o.matrix_world @ Vector(c) for o in chosen for c in o.bound_box]
 center=sum(bounds,Vector())/len(bounds)
 bpy.ops.object.select_all(action='DESELECT')
 record=[]
 for obj in chosen:
  mat=obj.matrix_world.copy();obj.parent=None;mat.translation-=center;obj.matrix_world=mat
  obj.select_set(True);obj.data.calc_loop_triangles()
  record.append({'name':obj.name,'triangles':len(obj.data.loop_triangles),'uv_layers':len(obj.data.uv_layers),'materials':len(obj.material_slots)})
 assert all(x['uv_layers']>0 for x in record)
 bpy.context.view_layer.objects.active=chosen[0]
 file=out/f'VF_Optic_Art_{i:02}.glb'
 bpy.ops.export_scene.gltf(filepath=str(file),export_format='GLB',use_selection=True,export_apply=True)
 receipts.append({'file':file.name,'sha256':hashlib.sha256(file.read_bytes()).hexdigest(),'meshes':record,'status':'LOCAL_AUDITION_ONLY'})
(out/'remaining-optics-receipt.json').write_text(json.dumps({'source_sha256':hashlib.sha256(source.read_bytes()).hexdigest(),'source':'https://sketchfab.com/3d-models/sights-free-kit-v20-0326088dab924f92b85f7a193c53d497','creator':'Rotten Design (LQC / LowestQualityContent)','license':'CC-BY-4.0','candidates':receipts},indent=2))
print('PREPARED',len(receipts))
