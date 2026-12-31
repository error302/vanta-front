"""Run from the repository root with Blender --background --factory-startup.
Static derivatives are from FIELD-70. Artist txyrm70, CC BY 4.0, see mesh-review.json.
Coordinates follow CyberRig, converted to Blender (X, -Z, Y), in studs.
"""
import bpy, hashlib, json
from pathlib import Path
from mathutils import Vector, Matrix
from math import radians
src=Path('local-work/pending-patches/FIELD-70')
out=Path('local-work/pending-patches/FRAME-71')
manifest=json.loads(Path('docs/evidence/FIELD-70/mesh-review.json').read_text())
out.mkdir(exist_ok=True,parents=True)
def digest(p):
    return hashlib.sha256(p.read_bytes()).hexdigest()
def load(p):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(p))
    return next(o for o in bpy.context.scene.objects if o.type=='MESH')
def smooth(x):
    x=max(0,min(1,x))
    return x*x*(3-2*x)
def lerp(a,b,t): return a+(b-a)*t
def arm(s,z):
    return s*(1-.16*(z-2.72)/.82)
def convert(v,kind):
    x,y,z=v
    if kind=='vest':
        # Seat shoulder straps across the CyberZero shoulder line.
        return Vector((x*1.92,y*1.51-.04,3.79+z*1.67))
    if kind=='hand':
        s=-1 if y>0 else 1
        h=2.72+(.099-z)*1.32
        return Vector((arm(s,max(2.72,h))+s*(x-.026)*1.26,(abs(y)-.33)*1.31+.035,h))
    s=1 if y<0 else -1
    h=2.72+(z-.245)*.715
    return Vector((arm(s,max(2.72,h))+(x-.025*s)*.84,(-y-.44*s)*.716+.035,h))
def finger_specs(kind,s):
    if kind=='hand':
        return [((.272,.238),(.477,.238)),((.284,.314),(.5,.313)),((.275,.378),(.473,.39)),((.259,.425),(.399,.448)),((.165,.244),(.292,.128))]
    return [((-.061,.303),(-.421,.292)),((-.082,.417),(-.498,.426)),((-.071,.526),(-.468,.529)),((-.052,.638),(-.371,.644)),((.042,.302),(-.248,.149))]
digits=['Index','Middle','Ring','Little','Thumb']
def endpoints(kind,s,idx):
    (z0,y0),(z1,y1)=finger_specs(kind,s)[idx]
    def pt(z,y,t):
        if kind=='hand':
            x=lerp(-.039,-.143,t) if idx==4 else lerp(.017,.021,t)
            return convert((x,-s*y,z),kind)
        x=lerp(-.025,-.052,t) if idx==4 else lerp(.023,.018,t)
        return convert((s*x,-(y if s==1 else y-.825),z),kind)
    return pt(z0,y0,0),pt(z1,y1,1)
def weights(raw,pt,kind):
    if kind=='vest':
        a=smooth((pt.z-3.01)/.4)
        return {'LowerTorso':1-a,'UpperTorso':a}
    x,y,z=raw
    s=1 if pt.x>0 else -1
    side='Right' if s==1 else 'Left'
    palm=side+'Hand'
    armW=smooth((pt.z-2.645)/.15)
    if armW>0: return {palm:1-armW,side+'LowerArm':armW}
    if kind=='hand':
        spread=abs(y)
        thumb=spread<.212 and z<.313 and x<-.024
        edges=(.273,.35,.412)
    else:
        spread=-y if s==1 else .825-y
        thumb=spread<.243 and z>-.275 and s*x<.046
        edges=(.356,.472,.579)
    idx=4 if thumb else sum(spread>e for e in edges)
    start,end=endpoints(kind,s,idx)
    axis=end-start
    t=(pt-start).dot(axis)/axis.length_squared
    keys=[palm]+[side+digits[idx]+str(i) for i in [1,2,3]]
    for i,(pivot,width) in enumerate([(0,.155),(.45,.115),(.75,.1)]):
        if t<pivot+width:
            w=smooth((t-pivot+width)/(2*width))
            return {keys[i]:1-w,keys[i+1]:w}
    return {keys[-1]:1}
def create(kind):
    bpy.ops.object.armature_add(enter_editmode=True)
    rig=bpy.context.object
    rig.name='VF_'+kind.title()+'Rig'
    bones=rig.data.edit_bones
    bones.remove(bones[0])
    def bone(name,start,end,parent=None):
        b=bones.new(name);b.head=start;b.tail=end
        if parent: b.parent=bones[parent]
    bone('LowerTorso',(0,0,2.93),(0,0,3.09))
    bone('UpperTorso',(0,0,3.09),(0,0,4.81),'LowerTorso')
    if kind!='vest':
        for s,side in [(-1,'Left'),(1,'Right')]:
            a,b,c=(s*.687,0,4.31),(s*.84,0,3.54),(s,.035,2.72)
            bone(side+'UpperArm',a,b,'UpperTorso')
            bone(side+'LowerArm',b,c,side+'UpperArm')
            bone(side+'Hand',c,(s,.035,2.52),side+'LowerArm')
            for i,name in enumerate(digits):
                start,end=endpoints(kind,s,i)
                parent=side+'Hand'
                for j,(u,v) in enumerate([(0,.45),(.45,.75),(.75,1)]):
                    key=side+name+str(j+1)
                    bone(key,start.lerp(end,u),start.lerp(end,v),parent)
                    parent=key
    bpy.ops.object.mode_set(mode='OBJECT')
    return rig
def test(mesh,rig,kind):
    assert mesh.find_armature()==rig and len(mesh.data.uv_layers)==1 and len(mesh.data.materials)==1
    assert len(rig.data.bones)==(2 if kind=='vest' else 38)
    used=set()
    for v in mesh.data.vertices:
        gs=[g for g in v.groups if g.weight>0]
        assert 1<=len(gs)<=2 and abs(sum(g.weight for g in gs)-1)<.001
        for g in gs: used.add(mesh.vertex_groups[g.group].name)
    def sample():
        dg=bpy.context.evaluated_depsgraph_get()
        m=mesh.evaluated_get(dg)
        return [m.matrix_world @ v.co for v in m.data.vertices]
    rest=sample()
    mesh.data.calc_loop_triangles()
    # Open cuffs make the sign origin-dependent. Integrate around each
    # component's own centroid rather than the world origin below the feet.
    groups=[0] if kind=='vest' else [-1,1]
    centers={}
    for side in groups:
        points=[p for p in rest if side==0 or p.x*side>0]
        centers[side]=sum(points,Vector())/len(points)
    volumes={k:0.0 for k in groups}
    for tri in mesh.data.loop_triangles:
        a,b,c=(rest[i] for i in tri.vertices)
        side=0 if kind=='vest' else (1 if a.x>0 else -1)
        q=centers[side]
        volumes[side]+=(a-q).dot((b-q).cross(c-q))/6
        if kind!='vest':
            assert min(a.x,b.x,c.x)*max(a.x,b.x,c.x)>0, 'Cross-wrist triangle'
    assert min(volumes.values())>0, 'Inverted winding'
    checks={}
    for name in sorted(used):
        b=rig.pose.bones[name]
        old=b.matrix_basis.copy()
        b.matrix_basis=Matrix.Rotation(radians(22),4,'X')
        pos=sample()
        delta=[(q-p).length for p,q in zip(rest,pos)]
        assert max(delta)>.001,(name,max(delta))
        if name.startswith(('Left','Right')):
            s=1 if name.startswith('Right') else -1
            assert max(d for d,p in zip(delta,rest) if p.x*s<0)<.0001
        checks[name]=round(max(delta),5)
        b.matrix_basis=old
    assert len(used)==(2 if kind=='vest' else 34),sorted(used)
    assert max((q-p).length for p,q in zip(rest,sample()))<.0001
    return dict(tris=len(mesh.data.loop_triangles),bones=len(rig.data.bones),windingCheck=volumes,maxDisplacement=checks,
        extent=[(round(min(p[i] for p in rest),4),round(max(p[i] for p in rest),4)) for i in range(3)])
report=[]
for r in manifest:
    f=src/r['output']
    assert digest(f)==r['checksum']
    kind='vest' if 'modern' in f.stem else 'glove' if 'combat' in f.stem else 'hand'
    mesh=load(f)
    assert not mesh.vertex_groups
    rig=create(kind)
    mesh.parent=rig
    mesh.modifiers.new('CyberZero','ARMATURE').object=rig
    groups={b.name:mesh.vertex_groups.new(name=b.name) for b in rig.data.bones}
    for v in mesh.data.vertices:
        raw=v.co.copy()
        p=convert(raw,kind)
        ws=weights(raw,p,kind)
        v.co=p
        for key,w in ws.items():
            if w>0: groups[key].add([v.index],w,'REPLACE')
    if mesh.data.has_custom_normals:
        bpy.context.view_layer.objects.active=mesh
        bpy.ops.mesh.customdata_custom_splitnormals_clear()
    if kind=='glove':
        # The glove's mirrored Y axis reverses triangle winding.
        mesh.data.flip_normals()
    mesh.data.update()
    bpy.ops.object.select_all(action='DESELECT')
    mesh.select_set(True);rig.select_set(True)
    bpy.context.view_layer.objects.active=rig
    file=out/(f.stem+'_skinned.glb')
    bpy.ops.export_scene.gltf(filepath=str(file),use_selection=True,export_format='GLB',export_animations=False,
        export_skins=True,export_cameras=False,export_lights=False,export_image_format='AUTO')
    mesh=load(file)
    result=test(mesh,mesh.find_armature(),kind)
    assert result['tris']==r['reimport']['triangles']
    report.append(dict(source=r['output'],checksum=r['checksum'],file=file.name,sha256=digest(file),
        author=r['author'],url=r['source'],license=r['license'],changes='Retarget, weight and skin for CyberZero',**result))
    print("VERIFIED",file.name,result['tris'],result['bones'],len(result['maxDisplacement']),flush=True)
    (out/'rig-test.json').write_text(json.dumps(report,indent=2))
