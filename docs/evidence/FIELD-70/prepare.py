"""Blender background, offline. Keep originals immutable. Reimport each static art study."""
import bpy, json, hashlib, pathlib, math
from mathutils import Vector
root = pathlib.Path.cwd()
src = root/"local-work/ASSET-INTAKE-41/owner-downloads"
out = root/"local-work/pending-patches/FIELD-70"
receipts = json.loads((src/"RECEIPTS.json").read_text(encoding="utf-8-sig"))
results = []
def clean():
    bpy.ops.wm.read_factory_settings(use_empty=True)
def load(path):
    clean()
    bpy.ops.import_scene.gltf(filepath=str(path))
    meshes = [o for o in bpy.context.scene.objects if o.type == 'MESH']
    assert len(meshes) == 1 and not any(o.type=='ARMATURE' for o in bpy.context.scene.objects)
    ob = meshes[0]
    bpy.ops.object.select_all(action='DESELECT')
    ob.select_set(True)
    bpy.context.view_layer.objects.active = ob
    bpy.ops.object.parent_clear(type='CLEAR_KEEP_TRANSFORM')
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    bpy.ops.object.origin_set(type='ORIGIN_GEOMETRY',center='BOUNDS')
    ob.location = (0,0,0)
    bpy.context.view_layer.update()
    return ob
def facts(o):
    mesh = o.data
    return dict(triangles=len(mesh.loop_triangles),materials=len(mesh.materials),uv=len(mesh.uv_layers),
        dimensions=[round(x,5) for x in o.dimensions],bytes_images=[list(i.size) for i in bpy.data.images if i.type=='IMAGE'])
for receipt in receipts:
    name=receipt["file"]
    label = next((k for k in ["first-person","tactical_combat","modern_tactical"] if name.startswith(k)),None)
    if not label: continue
    path=src/name
    assert hashlib.sha256(path.read_bytes()).hexdigest()==receipt["sha256"].lower()
    raw=facts(load(path))
    for lod,limit,atlas in [(0,7500,1024),(1,3400,512)]:
        o=load(path)
        o.name='VF_'+label+'_LOD'+str(lod)
        assert o.data.uv_layers and len(o.data.materials)==1
        mod=o.modifiers.new('Budget','DECIMATE')
        mod.ratio=min(1,limit/raw["triangles"])
        bpy.ops.object.modifier_apply(modifier=mod.name)
        for img in bpy.data.images:
            if img.type=='IMAGE' and max(img.size)>atlas:
                ratio=atlas/max(img.size)
                img.scale(*(round(n*ratio) for n in img.size))
                img.pack()
        filename=o.name+'.glb'
        dest=out/filename
        bpy.ops.export_scene.gltf(filepath=str(dest),export_format='GLB',use_selection=True,export_animations=False,export_skins=False,export_cameras=False,export_lights=False,export_image_format='AUTO')
        after=facts(load(dest))
        assert after['triangles']<=limit+50 and after['uv'] and after["materials"]==1
        assert all(abs(a-b)<max(.0001,.05*a) for a,b in zip(raw['dimensions'],after['dimensions']))
        results.append(dict(original=name,author=receipt['creator'],license=receipt['license'],source=receipt['source'],sha256=receipt["sha256"],raw=raw,change="Centered static study, decimated and downscaled. No skeleton or upload.",output=filename,bytes=dest.stat().st_size,checksum=hashlib.sha256(dest.read_bytes()).hexdigest(),reimport=after))
        (out/"mesh-review.json").write_text(json.dumps(results,indent=2))
