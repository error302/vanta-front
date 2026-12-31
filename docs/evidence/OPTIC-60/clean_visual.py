import bpy,pathlib,json,hashlib,bmesh
from mathutils import Vector
root=pathlib.Path.cwd()
source=root/'assets/exports/ARC7.glb'
out=root/'docs/evidence/OPTIC-60'
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(source))
obj=next(o for o in bpy.context.scene.objects if o.type=='MESH')
verts=obj.data.vertices
parent=list(range(len(verts)))
def find(x):
 while parent[x]!=x:
  parent[x]=parent[parent[x]];x=parent[x]
 return x
def union(a,b):
 a,b=find(a),find(b)
 if a!=b: parent[b]=a
seen={}
for v in verts:
 key=tuple(round(c,6) for c in v.co)
 if key in seen: union(v.index,seen[key])
 else: seen[key]=v.index
for e in obj.data.edges: union(*e.vertices)
islands={}
for v in verts: islands.setdefault(find(v.index),[]).append(v.index)
def bounds(indices):
 co=[obj.matrix_world@verts[i].co for i in indices]
 return [[min(v[k] for v in co) for k in range(3)],[max(v[k] for v in co) for k in range(3)]]
before=bounds(range(len(verts)))
# Only six disconnected decorative islands from the existing stylized display mesh.
# No real-world design, new geometry, mechanical changes, or gameplay tuning.
remove=[i for i,ix in islands.items() if bounds(ix)[0][2]>.07 and bounds(ix)[1][2]>.09]
assert len(remove)==6
deleted={v for i in remove for v in islands[i]}
after=bounds([v.index for v in verts if v.index not in deleted])
bm=bmesh.new(); bm.from_mesh(obj.data); bm.verts.ensure_lookup_table()
bmesh.ops.delete(bm,geom=[bm.verts[i] for i in deleted],context='VERTS')
bm.to_mesh(obj.data);bm.free();obj.data.update()
obj.name='VF_ARC7_CleanArt'
bpy.ops.object.select_all(action='DESELECT');obj.select_set(True);bpy.context.view_layer.objects.active=obj
bpy.ops.export_scene.gltf(filepath=str(out/'VF_ARC7_CleanArt.glb'),export_format='GLB',use_selection=True,export_apply=True)
report={'source_sha256':hashlib.sha256(source.read_bytes()).hexdigest(),'removed_decorative_islands':len(remove),'original_art_bounds':before,'clean_art_bounds':after,'uv_layers':len(obj.data.uv_layers),'output_sha256':hashlib.sha256((out/'VF_ARC7_CleanArt.glb').read_bytes()).hexdigest()}
(out/'clean-art-receipt.json').write_text(json.dumps(report,indent=2))
print(report)
