import bpy, pathlib, json, hashlib
from mathutils import Vector
root=pathlib.Path.cwd()
source=root/'local-work/ASSET-INTAKE-41/owner-moved-models/sights_free_kit_v2.0.glb'
out=root/'docs/evidence/OPTIC-58'
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(source))
objects=[o for o in bpy.context.scene.objects if o.type=='MESH']
chosen=[o for o in objects if o.name in ('Sight 1_Sight1_0','Sight 1 Lens_Lens_0')]
if len(chosen)!=2:
    print('mesh names', [o.name for o in objects])
    raise RuntimeError('Expected two source visual meshes')
# Keep only this nonfunctional in-game prop and its original PBR channels.
# Convert the scene transforms to a common origin for isolated game-art import.
bounds=[o.matrix_world @ Vector(corner) for o in chosen for corner in o.bound_box]
center=sum(bounds,Vector()) / len(bounds)
for o in chosen:
    mat=o.matrix_world.copy()
    o.parent=None
    mat.translation-=center
    o.matrix_world=mat
    o.select_set(True)
for o in objects:
    if o not in chosen: o.select_set(False)
bpy.context.view_layer.objects.active=chosen[0]
report=[]
for o in chosen:
    o.data.calc_loop_triangles()
    report.append({'name':o.name,'triangles':len(o.data.loop_triangles),'material_slots':len(o.material_slots),'uv_layers':len(o.data.uv_layers)})
assert sum(x['triangles'] for x in report)<2000 and all(x['uv_layers']>0 for x in report)
bpy.ops.export_scene.gltf(filepath=str(out/'VF_Optic_Art_01.glb'),export_format='GLB',use_selection=True,export_apply=True)
receipt={'source':str(source.relative_to(root)),'source_sha256':hashlib.sha256(source.read_bytes()).hexdigest(),'source_author':'Rotten Design (embedded legacy attribution LQC / LowestQualityContent)','license':'CC-BY-4.0','source_url':'https://sketchfab.com/3d-models/sights-free-kit-v20-0326088dab924f92b85f7a193c53d497','modifications':'isolated one visual prop, centered for game art import; no real-world specifications or functional changes','materials_geometry':report,'export_sha256':hashlib.sha256((out/'VF_Optic_Art_01.glb').read_bytes()).hexdigest()}
(out/'asset-receipt.json').write_text(json.dumps(receipt,indent=2))
print(json.dumps(receipt))
