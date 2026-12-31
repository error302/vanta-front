"""Render the 22 original inventory cutouts. Run in Blender 5.3 from the project root.
Uses only local Poly Haven CC0 source packages. No Roblox or network operations.
"""
import bpy, math, sys, json, hashlib
from mathutils import Vector as V, Matrix
from math import sin, cos, pi
from pathlib import Path
root = Path.cwd()
assets = root / 'local-work/ASSET-INTAKE-41'
ph = assets / 'polyhaven'
out = root / 'local-work/STREAK-43'
out.mkdir(exist_ok=True)
for receipt in json.loads((assets/'POLYHAVEN_RECEIPTS.json').read_text('utf-8-sig')):
    if receipt['id'] in ['plastic_container','plastic_crate_02','metal_plate']:
        assert receipt['license']=='CC0'
        for file in receipt['files']:
            assert hashlib.sha256((assets/file['file']).read_bytes()).hexdigest()==file['sha256']

bpy.ops.wm.read_factory_settings(use_empty=True)
sc=bpy.context.scene
sc.render.engine='CYCLES'
sc.cycles.samples=18
sc.cycles.max_bounces=4
sc.cycles.use_denoising=True
sc.render.resolution_percentage=100
sc.render.resolution_x=sc.render.resolution_y=240
sc.render.film_transparent=True
sc.render.image_settings.file_format='PNG'
sc.render.image_settings.color_mode='RGBA'
sc.view_settings.view_transform='AgX'
sc.view_settings.exposure=-.4
sc.view_settings.look='AgX - Medium High Contrast'
sc.world=bpy.data.worlds.new('Aristea')
sc.world.use_nodes=True
tree=sc.world.node_tree
tex=tree.nodes.new('ShaderNodeTexEnvironment')
tex.image=bpy.data.images.load(str(next(ph.rglob('*.hdr'))))
tree.links.new(tex.outputs[0],tree.nodes.get('Background').inputs[0])
tree.nodes.get('Background').inputs[1].default_value=.48
def rgb(h):
    return tuple((int(h[n:n+2],16)/255)**2.2 for n in [0,2,4])+(1,)
def mat(name,color,m=.72,r=.34,glow=0):
    material=bpy.data.materials.new(name)
    material.use_nodes=True
    nt=material.node_tree
    bs=nt.nodes.get('Principled BSDF')
    bs.inputs['Metallic'].default_value=m
    bs.inputs['Roughness'].default_value=r
    bs.inputs['Base Color'].default_value=rgb(color)
    if glow:
        bs.inputs['Emission Color'].default_value=rgb(color)
        bs.inputs['Emission Strength'].default_value=glow
    elif m>.5:
        coord=nt.nodes.new('ShaderNodeTexCoord')
        tex=nt.nodes.new('ShaderNodeTexImage')
        tex.image=bpy.data.images.load(str(ph/'metal_plate/metal_plate_rough_1k.jpg'),check_existing=True)
        tex.image.colorspace_settings.name='Non-Color'
        tex.projection='BOX'
        tex.projection_blend=.3
        nt.links.new(coord.outputs['Generated'],tex.inputs[0])
        remap=nt.nodes.new('ShaderNodeMapRange')
        remap.inputs['To Min'].default_value=r-.105
        remap.inputs['To Max'].default_value=r+.17
        nt.links.new(tex.outputs[0],remap.inputs[0])
        nt.links.new(remap.outputs[0],bs.inputs['Roughness'])
        bump=nt.nodes.new('ShaderNodeBump')
        bump.inputs['Strength'].default_value=.14
        bump.inputs['Distance'].default_value=.012
        nt.links.new(tex.outputs[0],bump.inputs['Height'])
        nt.links.new(bump.outputs[0],bs.inputs['Normal'])
    return material
steel=mat('Titanium','808B91')
silver=mat('Machined alloy','D8DBD6',.86,.22)
bronze=mat('Bronze','B57946',.77,.28)
paint=mat('Porcelain','DFE0D9',.38,.29)
gun=mat('Graphite','393F45',.69,.31)
dark=mat('Carbon','181F25',.36,.42)
rubber=mat('Elastomer','141518',.08,.63)
amber=mat('Enamel','EE6724',.42,.28)
olive=mat('Canvas','747358',.3,.57)
glass=mat('Coated lens','164565',.57,.12)
cyan=mat('Indicator','33DEFD',.2,.17,2.6)
red=mat('Beacon','FF4D12',.15,.2,3)
blue=mat('Solar cells','192F50',.48,.21)
gold=mat('Gold foil','E99F30',.81,.3)
items=[]
ident=Matrix.Identity(4)
transform=ident
def orient(p,r=None):
    return Matrix.Translation(p) @ (r if r is not None else ident)
def rot(a,axis='Z'):return Matrix.Rotation(a,4,axis)
def obj(mesh,p,r=None):
    o=bpy.data.objects.new('detail',mesh)
    sc.collection.objects.link(o)
    items.append(o)
    o.matrix_world=transform @ orient(p,r)
    return o
def mesh(verts,faces,material,p,r=None,b=.0,smooth=False):
    me=bpy.data.meshes.new('surface')
    me.from_pydata(verts,[],faces)
    me.materials.append(material)
    if smooth:
        for face in me.polygons:face.use_smooth=True
    o=obj(me,p,r)
    if b:
        mod=o.modifiers.new('rolled edges','BEVEL')
        mod.width=b
        mod.segments=3
        mod.harden_normals=True
        mod.limit_method='ANGLE'
        norm=o.modifiers.new('normals','WEIGHTED_NORMAL')
        norm.keep_sharp=True
    return o
def slab(poly,z,h,c,b=.025):
    n=len(poly)
    verts=[(x,y,k*h/2) for k in (-1,1) for x,y in poly]
    if sum(x*poly[(j+1)%n][1]-y*poly[(j+1)%n][0] for j,(x,y) in enumerate(poly))<0:
        verts=verts[:n][::-1]+verts[n:][::-1]
    faces=[tuple(reversed(range(n))),tuple(range(n,n*2))]
    faces+=[(j,(j+1)%n,(j+1)%n+n,j+n) for j in range(n)]
    return mesh(verts,faces,c,(0,0,z),b=b)
def box(p,size,c=gun,b=.05,r=None):
    x,y,z=[k/2 for k in size]
    pts=[(a*x,d*y,e*z) for e in (-1,1) for a,d in ((-1,-1),(1,-1),(1,1),(-1,1))]
    return mesh(pts,[(3,2,1,0),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)],c,p,r,min(b,x*.9,y*.9,z*.9))
def axis(d):return V(d).to_track_quat('Z','Y').to_matrix().to_4x4()
def tube(p,rad,length,c=steel,d=(1,0,0),end=None,n=32):
    pts=[(a*cos(i*2*pi/n),a*sin(i*2*pi/n),j*length/2) for j,a in [(-1,rad),(1,rad if end is None else end)] for i in range(n)]
    fs=[tuple(reversed(range(n))),tuple(range(n,n*2))]+[(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)]
    return mesh(pts,fs,c,p,axis(d),min(length*.17,rad*.12,.042),True)
def rod(a,b,r,c=steel):
    a,b=V(a),V(b)
    return tube((a+b)*.5,r,(a-b).length,c,b-a,n=16)
def orb(p,size,c=glass,r=None):
    from bmesh import new,ops
    bm=new()
    ops.create_uvsphere(bm,u_segments=32,v_segments=16,radius=1)
    me=bpy.data.meshes.new('shell')
    bm.to_mesh(me)
    bm.free()
    for poly in me.polygons:poly.use_smooth=True
    me.materials.append(c)
    o=obj(me,p,r)
    o.scale=size
    return o
X=(1,0,0); Z=(0,0,1)
def optic(p,a,d=X,lamp=cyan):
    for k,(m,s) in enumerate([(dark,1),(silver,.88),(gun,.77),(glass,.63),(lamp,.32)]):
        tube(V(p)+V(d)*a*k*.108,s*a,a*.15,m,d)
def vents(p,n,w=.6):
    for i in range(n):
        box(V(p)+V((.12*i,0,0)),(.063,w,.05),dark,.02)
def strap(p,s,c=bronze):
    box(p,s,c,.03)
    for k in [-1,1]:
        tube(V(p)+V((0,k*s[1]*.33,s[2]*.5)),.046,.027,silver,Z,n=8)
def stencil(p,size,r=None,invert=False):
    for j in [-1,1]:
        a=rot(j*.76) if r is None else r@rot(j*.76)
        b=V((0,j*size*.198,0))
        if r is not None:b=r@b
        box(V(p)+b,(size*.61,size*.17,.018),dark if invert else paint,.004,a)
def rover(big):
    box((0,0,0),(4.3,2.4,.83),gun,.25)
    box((.14,0,.48),(3.65,2.28,.58),olive if big else steel,.24)
    box((1.62,0,.44),(1.04,2.21,.58),gun,.13,rot(.3,'Y'))
    for s in (-1,1):
        Y=(0,s,0)
        box((0,1.17*s,.37),(3.44,.19,.23),bronze)
        if big:box((0,1.52*s,-.25),(5.16,.97,1.73),rubber,.36)
        for x in ([-1.65,0,1.65] if big else [-1.65,1.65]):
            y=1.65*s
            tube((x,y,-.23),.89,1.0,rubber,Y)
            for j in range(18):
                a=j*pi/9
                box((x+.89*sin(a),y,-.23+.89*cos(a)),(.19,.95,.103),dark,.026,rot(a,'Y')@rot(s*.14))
            for k,(c,r) in enumerate([(gun,.7),(steel,.61),(dark,.51),(bronze,.32),(silver,.16)]):
                tube((x,y+s*(.51+.033*k),-.23),r,.08,c,Y)
            for j in range(6):
                a=pi*j/3
                tube((x+.42*sin(a),y+s*.61,-.23+.42*cos(a)),.053,.088,silver,Y,n=6)
        optic((2.1,s*.72,.24),.206,lamp=red)
        if not big:
            rod((-2.12,s*1.13,.18),(-1.23,s*.95,1.23),.065,silver)
            rod((-1.23,s*.95,1.23),(1.31,s*.95,1.07),.07,silver)
            rod((1.31,s*.95,1.07),(2.07,s*1.1,.13),.06,silver)
    for s in [-1,1]:
        box((.12,s*1.13,.297),(1.41,.19,.43),dark)
        box((.12,s*1.23,.30),(.83,.04,.17),amber)
    if big:
        tube((-.4,0,.84),1,.36,steel,Z)
        box((-.46,0,1.32),(2.4,1.95,.97),gun,.24)
        box((-.43,0,1.82),(2.1,1.79,.2),olive,.08)
        optic((.68,-.44,1.37),.38)
        for j in range(5):box((-1.02+j*.18,-.982,1.37),(.086,.059,.476),dark,.02,rot(.24,'Y'))
        box((.263,-.984,1.38),(.379,.061,.347),amber)
        tube((1.39,.4,1.31),.24,1.73,steel)
        optic((2.25,.4,1.31),.31,lamp=red)
        vents((-1,0,1.922),7,1.05)
    else:
        box((-.2,0,.96),(1.94,1.63,.43),amber,.13)
        strap((-.41,0,1.19),(.31,1.59,.086),gun)
        vents((-.99,0,1.183),4,.9)
        stencil((.235,0,1.193),.688)
        optic((.75,0,.99),.32)
    rod((-1.5,.74,.69),(-1.96,.82,2.42),.032,dark)
    orb((-1.96,.82,2.42),(.053,)*3,red)
def package():
    for source,z,xyz in [('plastic_crate_02',0,(3.9,2.83,2.13)),('plastic_container',1.38,(3.15,2.28,.91))]:
        bpy.ops.import_scene.gltf(filepath=str(next((ph/source).glob('*.gltf'))))
        for o in bpy.context.selected_objects:
            if o.type!='MESH':continue
            items.append(o)
            bpy.context.view_layer.update()
            o.dimensions=xyz
            bpy.context.view_layer.update()
            center=sum([o.matrix_world@V(a) for a in o.bound_box],V())/8
            o.location+=V((0,0,z))-center
    box((0,0,-1.09),(4.07,2.96,.27),dark,.1)
    for s in (-1,1):
        strap((s*1.19,0,1.93),(.33,2.97,.18),olive)
        for k in (-1,1):
            box((s*1.19,k*1.46,.38),(.34,.11,3.08),olive)
            box((s*1.19,k*1.53,.43),(.46,.13,.53),gun)
            box((s*1.19,k*1.61,.43),(.3,.06,.25),amber)
        box((s*1.94,0,.1),(.14,2.64,2.26),gun,.05)
        box((s*2.02,0,.1),(.05,1.74,1.09),olive)
    box((0,0,1.92),(1.84,2.06,.38),gun,.16)
    box((0,0,2.13),(1.37,.29,.07),paint)
    box((0,0,2.13),(.29,1.37,.081),paint)
    box((0,-1.49,.08),(1.93,.28,1.58),olive,.07)
    box((0,-1.68,.15),(1,.14,.74),gun)
    box((0,-1.76,.17),(.72,.05,.21),cyan)
    stencil((2.062,0,.124),.76,rot(pi/2,'Y')@rot(pi/2))
    for s in [-1,1]:
        for k in [-1,1]:
            tube((s*2.03,k*1.02,.921),.084,.089,silver,X,n=6)
            box((s*2.022,k*1.04,-.15),(.067,.118,1.491),dark)
def rotor(p,r,shroud=True):
    x,y,z=p
    if shroud:
        bpy.ops.mesh.primitive_torus_add(major_radius=r,minor_radius=.083*r,major_segments=48,minor_segments=10,location=p)
        ring=bpy.context.object
        ring.data.materials.append(silver)
        ring.scale.z=1.8
        ring.matrix_world=transform@ring.matrix_world
        items.append(ring)
    for j in range(4):
        a=j*pi/2+.32
        box((x+r*.48*cos(a),y+r*.48*sin(a),z),(.91*r,.119*r,.037*r),dark,.03,rot(a)@rot(.23,'X'))
        box((x+r*.856*cos(a),y+r*.856*sin(a),z+.025*r),(.085*r,.117*r,.027*r),amber,.008,rot(a))
    tube(p,.184*r,.4*r,gun,Z)
    tube((x,y,z+.21*r),.129*r,.11*r,bronze,Z)
    tube((x,y,z+.285*r),.062*r,.067*r,silver,Z,n=8)
def jet(i):
    heavy=i in [17,20]
    stub=i in [5,22]
    body=paint if i in (1,5) else gun if i in (6,14,22) else steel
    trim=amber if i in (1,17,22) else bronze if i in (5,20) else silver
    span={1:5.3,5:1.95,6:4.5,14:4.6,17:4.13,20:3.35,22:2.7}[i]
    sweep={1:.36,5:1.39,6:-1.87,14:2.9,17:.42,20:.81,22:1.9}[i]
    root=1.14 if not stub else 1.42
    for s in [-1,1]:
        def wing(y,d,w,h,c):
            slab([(root-y*sweep/span,y*s),(root-d*sweep/span,d*s),(root-d*sweep/span-w,d*s),(-2.86 if i==14 else -1.17,y*s)],0,h,c,.045)
        wing(.13,span,.82 if heavy else .59,.179,body)
        y=.82*span
        x=root-y*sweep/span
        slab([(x,s*y),(x-sweep*.053,s*(y+.053*span)),(x-sweep*.053-.74,s*(y+.053*span)),(x-.87,s*y)],.094,.019,trim,.006)
        p=.58*span
        mid=root-sweep*.58
        stencil((mid-.447,s*p,.104),.601,rot(.23*s),body==paint)
        rod((root-.38*sweep,.38*span*s,.09),(root-.38*sweep-1.363,.38*span*s,.09),.013,gun if body!=gun else steel)
        rod((root-.3*sweep-.8,.30*span*s,.089),(root-.84*sweep-.5,.84*span*s,.089),.018,steel)
        for k in range(3):
            box((mid-.289-(k*.079),s*.705*span,.104),(.035,.245,.019),dark if body!=gun else bronze,.006,rot(s*sweep/span))
        rod((1.12,s*.18,.064),(root-sweep,s*span,.064),.039,silver)
        if i!=14:
            box((-2.26,s*.5,.42),(1.18,.12,.98),body,.06,rot(-s*.52,'X')@rot(-.47,'Y'))
            slab([(-1.26,.36*s),(-2.35,1.59*s),(-2.83,1.61*s),(-2.71,.38*s)],.01,.125,body)
        if i in (14,17,20):
            tube((-.56,s*.95,.28),.47,3.29,gun)
            optic((1.06,s*.95,.28),.444,lamp=cyan)
            for x in (-1.8,-1.57,.56):tube((x,s*.95,.28),.49,.096,trim)
        if i==17:
            for j in range(3):tube((.15,s*(1.68+j*.53),-.29),.178,1.49,bronze if j==0 else gun)
        if i==20:
            rotor((-.1,s*3.47,.27),1.61)
            tube((-.1,s*3.47,-.21),.44,1.11,gun,Z)
        if i==6:
            tube((.24,s*2.17,.12),.21,2.7,silver)
            tube((1.52,s*2.17,.12),.22,.31,gun)
    orb((0,0,.14),(3.24,.62 if not stub else .48,.54),body)
    tube((-2.42,0,.11),.32,.95,gun)
    tube((-2.94,0,.11),.295,.15,bronze)
    if i==6:
        tube((-.3,0,.61),.43,.53,steel,Z)
        tube((-.3,0,.98),1.37,.28,gun,Z)
        tube((-.3,0,1.12),1.18,.07,steel,Z)
        tube((-.3,0,1.175),.82,.052,dark,Z)
        box((-.3,0,1.224),(1.37,.24,.032),amber)
    else:
        orb((1.22,0,.5),(.99,.45,.35),dark,rot(.08,'Y'))
        orb((1.26,0,.54),(.88,.409,.337),glass,rot(.08,'Y'))
        box((1.02,0,.827),(.096,.41,.057),silver)
        for sign in [-1,1]:
            rod((.53,sign*.147,.672),(1.76,sign*.362,.594),.037,steel)
            rod((1.76,sign*.362,.594),(2.031,sign*.153,.573),.026,silver)
            rod((.956,sign*.41,.49),(1.02,sign*.195,.823),.031,steel)
        vents((-.73,0,.669),6,.36)
    if stub:optic((3.02,0,.14),.315,lamp=red)
    else:orb((2.46,0,-.14),(.41,.4,.359),gun)
    for s in [-1,1]:
        box((.45,s*.55,.17),(1.45,.098,.124),trim)
        tube((root-sweep-.25,s*span,.07),.09,.39,red if s<0 else cyan)
def copter(i):
    large=i==14
    if large:
        orb((1,0,.09),(1.91,.78,.806),gun)
        orb((1.93,0,.37),(.95,.709,.59),glass)
        box((.04,0,.39),(2.49,1.64,1.17),gun,.34)
        tube((-2.26,0,.21),.2,3.82,steel,X,.5)
        box((-3.87,0,.69),(.78,.17,1.66),gun,.084,rot(-.46,'Y'))
        for j in range(3):
            a=pi*j/3
            box((-3.87,-.19,.61),(1.42,.076,.1),steel,.032,rot(a,'Y'))
        rotor((.19,0,1.64),3.73,False)
        for s in [-1,1]:
            rod((1.84,s*.21,.94),(2.632,s*.52,.431),.049,gun)
            rod((2.632,s*.52,.431),(2.701,s*.438,-.027),.051,gun)
            box((-.51,s*.84,.431),(.78,.123,.76),olive)
            box((-.51,s*.91,.526),(.571,.051,.39),glass)
        rod((2.84,0,.214),(2.12,0,.96),.041,steel)
        for s in [-1,1]:
            tube((-.15,s*.65,.96),.33,1.76,steel)
            optic((.74,s*.65,.96),.31,lamp=red)
            slab([(.78,s*.32),(.01,s*2.03),(-.6,s*2.02),(-.71,s*.37)],0,.14,gun)
            tube((.25,s*1.43,-.22),.2,1.41,bronze)
            rod((1.45,s*.74,-.13),(1.69,s*.86,-.86),.068,dark)
            tube((1.69,s*.86,-.91),.27,.19,rubber,(0,s,0))
        optic((2.43,0,-.29),.38)
        return
    six=i==16
    box((0,0,.04),(2.72,1.32,.98),gun,.28)
    box((-.11,0,.54),(2.24,1.23,.37),olive if six else paint,.185)
    strap((.39,0,.742),(.3,1.14,.065),amber)
    vents((-.84,0,.721),5,.72)
    orb((1.27,0,-.16),(.53,.58,.55),dark)
    optic((1.69,0,-.16),.383)
    for s in [-1,1]:
        for x in ([-2.18,0,2.18] if six else [-1.77,1.77]):
            y=s*(1.64 if x else 2.26)
            rod((x*.32,s*.44,.12),(x,y,.32),.149,steel)
            rod((x*.25,s*.58,.013),(x,y,.21),.077,bronze)
            rotor((x,y,.41),1.02 if six else 1.3)
        rod((.8,.54*s,0),(.97,1.05*s,-.93),.069,steel)
        rod((-.83,.52*s,0),(-.93,1.05*s,-.93),.069,steel)
        rod((-1.31,1.05*s,-.93),(1.31,1.05*s,-.93),.088,dark)
        box((-.05,s*.69,.1),(.79,.072,.17),red if six else amber)
def satellite():
    box((0,0,0),(2.36,2.37,1.88),gold,.15)
    tube((1.12,0,0),1.06,1.14,steel)
    optic((1.63,0,0),1.01)
    for s in (-1,1):
        box((s*.81,0,0),(.22,2.53,2.08),silver)
        tube((0,s*1.65,0),.23,1.61,bronze,(0,s,0))
        box((0,s*3.86,0),(2.65,4.12,.17),silver)
        for u in range(4):
            for k in range(6):
                box((-.96+.64*u,s*(2.21+.657*k),.098),(.6,.62,.059),blue if k%3 else glass,.014)
        rod((-1.06,s*1.1,.56),(-2.33,s*1.78,1.43),.073,silver)
    tube((0,0,1.19),.33,.76,gun,Z)
    tube((0,0,1.64),.36,.43,paint,Z,1.23)
    tube((0,0,1.87),1.12,.059,steel,Z)
    tube((0,0,2.11),.076,.55,gold,Z)
def hound():
    fur=mat('Coat','694125',.05,.66)
    black=mat('Mask','251E1A',.08,.68)
    tan=mat('Muzzle','D59C63',.13,.55)
    for skin in (black,fur,tan):
        nodes=skin.node_tree.nodes
        bs=nodes.get('Principled BSDF')
        noise=nodes.new('ShaderNodeTexNoise')
        noise.inputs['Scale'].default_value=62
        ramp=nodes.new('ShaderNodeValToRGB')
        ramp.color_ramp.elements[0].position=.34
        ramp.color_ramp.elements[0].color=rgb('130E0B')
        ramp.color_ramp.elements[1].position=.692
        ramp.color_ramp.elements[1].color=rgb('BF8552' if skin==fur else '433128' if skin==black else 'E3AA7F')
        skin.node_tree.links.new(noise.outputs[0],ramp.inputs[0])
        skin.node_tree.links.new(ramp.outputs[0],bs.inputs['Base Color'])
    orb((0,0,.14),(1.58,.56,.71),fur)
    orb((.76,0,.13),(.89,.67,.93),black,rot(-.38,'Y'))
    orb((1.17,0,.86),(.63,.59,.87),fur,rot(-.48,'Y'))
    orb((1.66,0,1.44),(.67,.594,.65),fur)
    orb((1.89,0,1.38),(.61,.548,.47),black)
    orb((2.34,0,1.22),(.57,.363,.288),black)
    orb((2.71,0,1.31),(.204,.332,.175),dark)
    orb((2.32,0,.95),(.49,.282,.129),tan,rot(.1,'Y'))
    orb((2.33,0,1.034),(.49,.301,.074),rubber)
    tube((1.19,0,.85),.649,.25,gun,(.54,0,.83))
    for s in [-1,1]:
        tube((1.43,s*.391,2.026),.326,.958,black,(-.21,s*.21,.965),.045)
        tube((1.55,s*.50,2.02),.216,.729,fur,(-.23,s*.187,.96),.032)
        orb((2.114,s*.441,1.517),(.071,.064,.067),gold)
        orb((2.156,s*.46,1.515),(.055,.065,.072),rubber)
        orb((2.003,s*.42,1.649),(.204,.109,.06),tan,rot(.12,'Y'))
        orb((1.764,s*.477,1.134),(.34,.126,.143),tan,rot(.26,'Y'))
        for x in (-1,1):
            a=V((x*.979,s*.43,-.079))
            b=V((x*.84+s*.223,s*.445,-.968))
            c=V((x*1.127+s*.39,s*.437,-1.724))
            orb(a,(.453,.316,.71),fur,rot(-.31*x,'Y'))
            rod(a,b,.211,fur)
            orb(b,(.209,.208,.22),fur)
            rod(b,c,.143,tan)
            orb(c+V((.112,0,-.021)),(.306,.187,.134),tan)
        box((.127,s*.551,.383),(1.36,.313,.848),olive,.145,rot(-.09,'Y'))
        box((.139,s*.716,.493),(1.124,.113,.377),dark)
        box((.089,s*.78,.469),(.684,.062,.176),amber)
        for j in range(5):
            box((-.30+.185*j,s*.709,.139),(.145,.114,.308),dark)
        rod((1.638,.51*s,1.21),(.911,.543*s,.32),.103,dark)
        tube((1.33,.592*s,.89),.123,.081,silver,(0,s,0))
    box((.12,0,.716),(1.49,1.19,.43),olive,.148)
    strap((-.422,0,.84),(.17,1.443,.19),gun)
    strap((.661,0,.89),(.17,1.443,.19),gun)
    # Merge the coat volumes and soften seams between the limbs.
    bpy.ops.object.select_all(action='DESELECT')
    coat=[o for o in items if o.data.materials[0] in (fur,tan,black)]
    for o in coat:
        items.remove(o)
        o.select_set(True)
    bpy.context.view_layer.objects.active=coat[0]
    bpy.ops.object.join()
    body=bpy.context.object
    bpy.ops.object.transform_apply(location=False,rotation=True,scale=True)
    body.data.remesh_voxel_size=.038
    body.data.use_remesh_preserve_attributes=True
    bpy.ops.object.voxel_remesh()
    mod=body.modifiers.new('smooth fur','SMOOTH')
    mod.iterations=9
    mod.factor=.9
    for poly in body.data.polygons:poly.use_smooth=True
    items.append(body)
    rod((-1.28,0,.34),(-2.004,0,.04),.188,fur)
    rod((-2.004,0,.04),(-2.713,0,-.58),.172,black)
    orb((-2.753,0,-.581),(.326,.174,.147),black,rot(.459,'Y'))
def ground(i):
    if i==21:hound();return
    if i==3:
        box((0,0,-1.29),(3.05,1.39,.317),dark)
        for s in [-1,1]:
            box((s*1.02,0,-1.19),(.29,2.38,.33),steel)
            rod((s*1.139,-.79,-1.16),(s*.54,.04,-.184),.097,gun)
            box((s*1.09,0,.792),(1.923,.43,2.679),steel,.137,rot(-s*.239))
            for j in range(9):
                box((s*1.094,-.22,-.259+.254*j),(1.717,.109,.18),dark,.029,rot(-s*.239))
            box((s*1.079,-.32,.77),(.176,.162,2.28),bronze)
        box((0,0,.13),(.7,1.18,2.78),gun,.19)
        box((0,-.612,.32),(.224,.073,1.489),cyan)
        optic((0,-.533,1.28),.335,(0,-1,0))
        return
    if i==18:
        orb((0,0,0),(1.565,)*3,glass)
        for j in range(20):
            a=pi*j/10
            box((1.644*cos(a),1.644*sin(a),0),(.215,.417,1.045),bronze,.084,rot(a))
            box((1.756*cos(a),1.756*sin(a),.217),(.063,.196,.378),cyan,.018,rot(a))
        for s in [-1,1]:
            for j in range(3):
                tube((0,0,s*(.627+j*.418)),1.64-j*.245,.261,[gun,steel,bronze][j],Z)
            optic((0,0,s*1.543),1,(0,0,s),red)
        for j in range(3):
            bpy.ops.mesh.primitive_torus_add(major_radius=2.32+j*.138,minor_radius=.051,major_segments=64,minor_segments=8,rotation=(j*.74,.384,j*.51))
            ring=bpy.context.object
            ring.data.materials.append([cyan,silver,bronze][j])
            items.append(ring)
        return
    if i in (7,8,19):
        if i==19:
            slab([(3.74,0),(-2.29,3.38),(-1.38,0),(-2.29,-3.38)],0,.278,gun,.071)
            box((-.13,0,.213),(3.45,1.2,.49),steel,.201)
            vents((-.64,0,.46),7,.731)
            for s in (-1,1):
                rod((-2.2,s*3.26,.133),(3.48,0,.123),.059,silver)
                tube((-.14,s*1.097,.139),.289,2.58,gun)
                optic((1.158,s*1.097,.139),.263)
            return
        for k in ([-1,0,1] if i==8 else [0]):
            x,y=k*.91,k*1.45
            tube((x,y,0),.486,4.24,steel if i==7 else paint)
            tube((x+2.446,y,0),.482,.774,gun,X,.236)
            orb((x+2.835,y,0),(.261,.236,.236),glass)
            for dx,m in [(-1.72,bronze),(-.68,gun),(1.22,amber),(1.547,dark)]:
                tube((x+dx,y,0),.501,.153,m)
            for s in [-1,1]:
                slab([(x-2.04,y+s*.27),(x-2.38,y+s*1.189),(x-1.713,y+s*1.189),(x-.55,y+s*.31)],0,.137,gun)
                box((x-1.695,y,s*.684),(1.021,.139,.979),gun,.063,rot(-s*.37,'Y'))
            tube((x-2.19,y,0),.385,.34,dark)
            for j in range(5):
                box((x+.21+.097*j,y-.482,.07),(.052,.035,.218),gun)
            rod((x-1.26,y-.417,.197),(x+1.143,y-.417,.197),.057,bronze)
            vents((x-.422,y,.476),8,.209)
        return
    turret=i==10
    box((-.71,0,.084),(2.86,1.407,1.498),gun,.222)
    box((-1.43,0,.176),(1.824,1.544,1.384),olive if turret else steel,.135)
    strap((-1.95,0,.88),(.258,1.544,.231),bronze)
    vents((-1.63,0,.884),7,.871)
    for s in (-1,1):
        box((-.384,.704*s,.148),(1.913,.211,.774),dark)
        box((-.381,.813*s,.228),(.788,.09,.164),amber)
        tube((.475,.677*s,.729),.256,.937,steel)
        optic((.925,.677*s,.729),.251,lamp=red if turret else cyan)
    for k in range(5):
        box((-1.85+.182*k,-.787,.526),(.092,.046,.37),dark,.023,rot(.209,'Y'))
    if turret:
        tube((-.64,0,-.861),.884,.59,steel,Z)
        tube((-.64,0,-1.28),.691,.57,dark,Z)
        for j in range(3):
            a=j*pi*2/3+.38
            foot=V((-.64+2.111*cos(a),2.111*sin(a),-2.78))
            top=V((-.64+.55*cos(a),.55*sin(a),-1.179))
            rod(top,foot,.162,silver)
            rod(top,(top+foot)*.5,.26,gun)
            box(foot,(.76,.464,.269),dark,.073,rot(a))
        box((-1.254,0,1.204),(1.062,1.25,.69),gun,.105)
        optic((-.716,0,1.24),.329)
    else:
        box((-1.741,0,-.924),(.538,.635,1.251),dark,.11,rot(.35,'Y'))
        box((-.38,0,1.118),(1.598,.395,.271),dark)
        for s in (-1,1):box((-.38+s*.68,0,.869),(.196,.371,.482),silver)
    if i==11:
        tube((.44,0,-.266),1.144,1.74,gun)
        for j in range(8):
            a=j*pi/4
            tube((.44,sin(a)*.856,-.266+cos(a)*.856),.339,1.69,steel)
        for x in [-.36,1.19]:tube((x,0,-.266),1.223,.215,bronze)
        tube((2.078,0,.391),.545,1.837,gun)
        optic((3.014,0,.391),.56,lamp=red)
    else:
        for j in range(6):
            a=j*pi/3
            tube((1.988,.42*sin(a),.42*cos(a)),.184,3.264,steel)
            tube((3.633,.42*sin(a),.42*cos(a)),.137,.042,dark)
        for x,c in [(.628,bronze),(1.36,gun),(2.559,bronze),(3.289,gun)]:tube((x,0,0),.689,.242,c)
        if not turret:
            for j in range(12):
                a=j*.163
                tube((-1.369,-.838-.788*sin(a),-.692+.679*cos(a)),.126,.82,bronze)
def other(i):
    global transform
    if i in [1,5,6,17,20]:jet(i)
    elif i in [12,14,16]:copter(i)
    elif i==15:satellite()
    elif i==22:
        for j,p in enumerate([(0,0,0),(-2,5,1),(-4,-4,1),(-7,1,0),(-7,6,-2)]):
            transform=orient(p,rot((j-2)*.09))
            jet(22)
    else:ground(i)
def render(i):
    global transform
    for ob in list(sc.objects):bpy.data.objects.remove(ob,do_unlink=True)
    items.clear()
    transform=ident
    if i==2:package()
    elif i in (4,13):rover(i==13)
    else:other(i)
    bpy.context.view_layer.update()
    cam=bpy.data.cameras.new('Catalog')
    cam.type='ORTHO'
    camera=bpy.data.objects.new('Camera',cam)
    sc.collection.objects.link(camera)
    sc.camera=camera
    view=V((.68,-1,.63))
    if i in (1,5,6,8,14,15,17,20,22):view=V((.78,-1,1.22))
    if i==21:view=V((.55,-1,.28))
    if i in (3,18):view=V((.85,-1,.4))
    if i==19:view=V((.52,-1,1.21))
    if i in (7,8,9,11): view=V((.72,-1,.46))
    r=(-view).to_track_quat('-Z','Y')
    if i in (7,8,9,11):r=r@rot(-.55).to_quaternion()
    camera.rotation_euler=r.to_euler()
    coords=[r.inverted()@(o.matrix_world@p.co) for o in items for p in o.data.vertices]
    lim=[(min(a),max(a)) for a in zip(*coords)]
    center=r@V([(a+b)*.5 for a,b in lim])
    scale=1.065*max(b-a for a,b in lim[:2])
    cam.ortho_scale=scale
    camera.location=center+view.normalized()*25
    for point,power,col,span in [((.2,-.65,1),9,(1,.92,.84),.8),((-.65,.5,.6),15,(.71,.83,1),.52),((1,.51,.12),9,(1,.75,.45),.48),((.5,-1,.05),2.8,(.65,.81,1),.44)]:
        light=bpy.data.lights.new('softbox','AREA')
        light.energy=power*scale**2
        light.shape='RECTANGLE'
        light.size=scale*span
        light.size_y=scale*.26
        light.color=col
        l=bpy.data.objects.new('softbox',light)
        sc.collection.objects.link(l)
        l.location=center+V(point)*scale
        l.rotation_euler=(-V(point)).to_track_quat('-Z','Y').to_euler()
    sc.render.filepath=str(out/f'{i:02}.png')
    bpy.ops.render.render(write_still=True)
    print("DONE",i,flush=True)
for arg in sys.argv[sys.argv.index('--')+1:]:
    render(int(arg))