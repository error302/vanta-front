import bpy,pathlib,json
from mathutils import Vector
root=pathlib.Path.cwd()
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(root/'assets/exports/ARC7.glb'))
obj=next(o for o in bpy.context.scene.objects if o.type=='MESH')
verts=obj.data.vertices
# Disconnected islands are identified by coincident source-art vertices; seams stay grouped.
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
print('overall',bounds(range(len(verts))))
print('islands',len(islands))
for i,vs in islands.items():
 b=bounds(vs)
 if b[0][2]>.07: print('upper decorative island', i,len(vs),b)
