"""High detail, local presentation version of ZERO. Preserve the bound game source."""
from pathlib import Path
from math import cos, sin, pi
import sys
import bpy
from mathutils import Matrix, Vector

source = Path(bpy.data.filepath)
assert source.name == "vf_op_zero_motion_v003.blend"
out = Path(__file__).resolve().parents[2] / "docs/evidence/PLAY-04"
scene = bpy.context.scene
rig = bpy.data.objects["RIG_ZeroA02"]
rig.data.pose_position = 'REST'
bpy.context.view_layer.update()
group = bpy.data.collections.new("ZERO  |  Hero detail")
scene.collection.children.link(group)


def grain(mat, scale, strength):
    tree = mat.node_tree
    shader = tree.nodes.get("Principled BSDF")
    noise = tree.nodes.new("ShaderNodeTexNoise")
    noise.inputs["Scale"].default_value = scale
    noise.inputs["Detail"].default_value = 3
    coord = tree.nodes.new("ShaderNodeTexCoord")
    bump = tree.nodes.new("ShaderNodeBump")
    bump.inputs["Strength"].default_value = strength
    bump.inputs["Distance"].default_value = .00098
    tree.links.new(coord.outputs["Object"], noise.inputs["Vector"])
    tree.links.new(noise.outputs["Fac"], bump.inputs["Height"])
    tree.links.new(bump.outputs["Normal"], shader.inputs["Normal"])
    # Break the uniform specular response with worn and polished patches.
    variation = tree.nodes.new("ShaderNodeTexNoise")
    variation.inputs["Scale"].default_value=68
    variation.inputs["Detail"].default_value=5
    tree.links.new(coord.outputs["Object"],variation.inputs["Vector"])
    ramp=tree.nodes.new("ShaderNodeMapRange")
    base=shader.inputs["Roughness"].default_value
    ramp.inputs["To Min"].default_value=base*.32
    ramp.inputs["To Max"].default_value=min(1,base*1.65)
    tree.links.new(variation.outputs["Fac"],ramp.inputs["Value"])
    tree.links.new(ramp.outputs["Result"],shader.inputs["Roughness"])


def finish(name, color, metal, rough, texture=0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    p = m.node_tree.nodes.get("Principled BSDF")
    p.inputs["Base Color"].default_value = (*color,1)
    p.inputs["Metallic"].default_value = metal
    p.inputs["Roughness"].default_value = rough
    if texture:
        grain(m,texture,.46)
    return m


ceramic = finish("Basalt",(.049,.063,.077),.39,.32,280)
web = finish("Olive graphite",(.070,.082,.072),.03,.65,425)
nylon = finish("Weave",(.026,.033,.039),.06,.71,580)
steel = finish("Titanium",(.19,.214,.221),.86,.29,270)
black = finish("Seals",(.006,.009,.012),.06,.54,390)
red = finish("Enamel",(.40,.011,.016),.46,.28)
silver = finish("Unit marks",(.63,.57,.44),.28,.42)
lens = finish("Oxide lens",(.32,.003,.005),.74,.155)
p = lens.node_tree.nodes.get("Principled BSDF")
p.inputs["Coat Weight"].default_value = .88
p.inputs["Emission Color"].default_value = (.46,.002,.001,1)
p.inputs["Emission Strength"].default_value = .12
# Darken the lens edges and let the rim light trace the curved shield.
nodes=lens.node_tree.nodes
links=lens.node_tree.links
angle=nodes.new("ShaderNodeLayerWeight")
palette=nodes.new("ShaderNodeValToRGB")
palette.color_ramp.elements[0].color=(.45,.007,.009,1)
palette.color_ramp.elements[1].color=(.021,.0005,.001,1)
palette.color_ramp.elements.new(.52).color=(.15,.002,.003,1)
links.new(angle.outputs["Facing"],palette.inputs["Fac"])
links.new(palette.outputs[0],p.inputs["Base Color"])
grain(bpy.data.materials["mat_zero_atlas_a02"],430,.44)
body = bpy.data.objects["vf_op_zero_bound"]
sub = body.modifiers.new("Tailoring", "SUBSURF")
sub.levels = sub.render_levels = 1
for obj in list(scene.objects):
    if obj.parent == rig and obj.parent_type == "BONE":
        for f in obj.data.polygons:
            f.use_smooth = True
        obj.modifiers.new("Refined edge normals","WEIGHTED_NORMAL")
        if "Heel" in obj.name:
            obj.hide_render=True
        if "Epaulette" in obj.name:
            obj.data.materials[0]=web


def attach(obj,bone,mat):
    group.objects.link(obj)
    obj.data.materials.append(mat)
    if bone=="Prop":
        obj.parent=bpy.data.objects["ARC7_GripProxyRoot"]
        return obj
    obj.parent = rig
    obj.parent_type = "BONE"
    obj.parent_bone = bone
    b=rig.data.bones[bone]
    obj.matrix_parent_inverse = (b.matrix_local @ Matrix.Translation((0,b.length,0))).inverted()
    return obj


def mesh(name,bone,verts,faces,mat,r=0):
    data=bpy.data.meshes.new(name)
    data.from_pydata(verts,[],faces)
    data.update()
    obj=attach(bpy.data.objects.new(name,data),bone,mat)
    for face in data.polygons:
        face.use_smooth=True
    if r:
        b=obj.modifiers.new("Milled edge","BEVEL")
        b.width=r
        b.segments=4
        b.harden_normals=True
        obj.modifiers.new("Surface normals","WEIGHTED_NORMAL")
    return obj


def pad(bone,name,pos,size,mat,r=.004,rot=(0,0,0)):
    from mathutils import Euler
    R=Euler(rot).to_matrix()
    pts=[Vector(pos)+R @ Vector((i*size[0]/2,j*size[1]/2,k*size[2]/2))
         for k in (-1,1) for i,j in ((-1,-1),(1,-1),(1,1),(-1,1))]
    mesh(name,bone,pts,[(3,2,1,0),(4,5,6,7)]+[(i,(i+1)%4,4+(i+1)%4,4+i) for i in range(4)],mat,r)


def ring(bone,name,levels,mat,segments=64):
    pts=[]
    for x,y,z,w,d in levels:
        pts.extend((x+w*cos(2*pi*i/segments), y+d*sin(2*pi*i/segments),z) for i in range(segments))
    faces=[(a+i,a+(i+1)%segments,a+segments+(i+1)%segments,a+segments+i)
           for a in range(0,len(pts)-segments,segments) for i in range(segments)]
    faces.extend([tuple(reversed(range(segments))),tuple(range(len(pts)-segments,len(pts)))])
    return mesh(name,bone,pts,faces,mat,.0015)


def pipe(bone,name,pts,mat,width):
    data=bpy.data.curves.new(name,'CURVE')
    data.dimensions='3D'
    data.bevel_depth=width
    data.bevel_resolution=3
    data.use_fill_caps=True
    path=data.splines.new('BEZIER')
    path.bezier_points.add(len(pts)-1)
    for pt,co in zip(path.bezier_points,pts):
        pt.co=co
        pt.handle_left_type=pt.handle_right_type='AUTO'
    attach(bpy.data.objects.new(name,data),bone,mat)


H,T="Head","UpperTorso"
ring(H,"Helmet",[(0,.003,z,w,d) for z,w,d in [
    (1.713,.124,.148),(1.73,.134,.151),(1.76,.13,.146),(1.79,.119,.135),
    (1.812,.1,.115),(1.83,.073,.091),(1.84,.045,.055),(1.843,.018,.024)]],web)
ring(H,"Brow seal",[(0,0,z,w,d) for z,w,d in [
    (1.712,.13,.158),(1.721,.138,.16),(1.731,.135,.158)]],black)
for name,y,w,m in [("Visor frame",-.006,.044,black),("Polarizer",-.013,.036,lens)]:
    pts=[]
    for j in range(7):
        u=j/6
        for i in range(65):
            a=(i/32-1)*1.27
            pts.append((.127*sin(a),y-(.15+.007*sin(pi*u))*cos(a),
                        1.686+(u-.5)*2*w+.014*abs(sin(a))+.012*(1-u)*max(0,1-abs(a)*4)))
    obj=mesh(name,H,pts,[(j*65+i,j*65+i+1,j*65+i+66,j*65+i+65) for j in range(6) for i in range(64)],m)
    obj.modifiers.new("Lens thickness","SOLIDIFY").thickness=.004
pad(H,"Chin", (0,-.093,1.604),(.147,.086,.10),ceramic,.029)
for i in range(6):
    pad(H,"Breather",(0,-.137,1.58+.009*i),(.056+.006*i,.009,.005),black,.002)
pad(H,"Bridge",(0,-.152,1.764),(.069,.026,.072),ceramic,.009,(-.3,0,0))
pad(H,"Socket",(0,-.168,1.765),(.045,.018,.035),black,.005,(-.3,0,0))
pad(H,"Rail",(0,-.18,1.766),(.031,.009,.013),steel,.003)
for s in (-1,1):
    pipe(H,"Crown rib",[(s*.07,-.116,1.764),(s*.068,-.102,1.791),(s*.067,-.059,1.822),(s*.059,.016,1.836),(s*.066,.1,1.795)],ceramic,.006)
    for j in range(3):
        pad(H,"Temple vent",(s*.126,-.045+.024*j,1.754),(.017,.014,.032),black,.005,(.38,-s*.25,0))
    pad(H,"Seal",(s*.115,.002,1.662),(.056,.112,.137),black,.027)
    pad(H,"Comms",(s*.142,.003,1.666),(.042,.097,.117),web,.02)
    pad(H,"Audio plate",(s*.163,.003,1.666),(.016,.062,.083),ceramic,.008)
    for j in range(4):
        pad(H,"Port",(s*.172,-.013+.009*j,1.664),(.003,.004,.036),black,.001,(.35,0,0))
    pipe(H,"Jaw gasket",[(s*.109,-.038,1.644),(s*.082,-.091,1.606),(s*.047,-.12,1.564)],black,.011)
    pipe(H,"Brow piping",[(s*.012,-.161,1.72),(s*.075,-.135,1.728),(s*.12,-.059,1.731)],steel,.0025)
    pipe(H,"Comms lead",[(s*.142,.026,1.72),(s*.141,.065,1.753),(s*.108,.1,1.73),(s*.082,.113,1.701)],black,.004)
pipe(H,"Boom",[(-.157,-.03,1.652),(-.135,-.111,1.6),(-.063,-.156,1.596)],black,.004)
pad(H,"Mic",(-.051,-.157,1.595),(.046,.025,.022),nylon,.009)
# Articulated vest and back panel.
for s in (-1,1):
    pad(T,"Vest",(0,s*.119,1.26),(.348,.104,.315),nylon,.046)
    pad(T,"Carrier",(0,s*.172,1.26),(.275,.036,.27),web,.017)
    for j in range(5):
        pad(T,"Web row",(0,s*.193,1.157+.04*j),(.26,.012,.027),nylon,.004)
        for k in range(-2,3):
            pad(T,"Stitch",(k*.047,s*.2,1.157+.04*j),(.003,.003,.023),web,.001)
    for x in (-1,1):
        pad(T,"Web strap",(x*.148,s*.114,1.347),(.063,.06,.244),web,.016,(s*.18,x*.12,0))
        pad(T,"Buckle",(x*.148,s*.146,1.351),(.078,.029,.055),black,.009)
        pad(T,"Clasp",(x*.148,s*.162,1.351),(.042,.011,.026),steel,.005)
for x in (-1,0,1):
    pad(T,"Pouch",(x*.092,-.195,1.173),(.086,.064,.129),web,.012)
    pad(T,"Flap",(x*.092,-.225,1.206),(.084,.021,.046),nylon,.009)
    pad(T,"Pull",(x*.092,-.235,1.184),(.021,.009,.05),black,.003)
pad(T,"Insignia panel",(0,-.203,1.344),(.116,.019,.072),black,.007)
for s in (-1,1):
    pad(T,"VF",(s*.019,-.215,1.346),(.014,.006,.058),silver,.002,(0,s*.69,0))
    pad(T,"VF",(s*.036,-.215,1.352),(.006,.006,.04),red,.002,(0,s*.69,0))
    side = "Left" if s==1 else "Right"
    a,b,f = side+"UpperLeg",side+"LowerLeg",side+"Foot"
    pad(a,"Thigh pocket",(s*.185,-.021,.711),(.056,.146,.162),web,.016)
    pad(a,"Top flap",(s*.214,-.022,.759),(.019,.143,.048),nylon,.008)
    pad(a,"Clip",(s*.226,-.026,.729),(.012,.034,.066),black,.005)
    for k,z in enumerate((.815,.637,.575)):
        w=.099-.009*k
        ring(a,"Thigh webbing",[(s*.103,0,z+t,w,w+.012) for t in (0,.025)],nylon)
    for k,z in enumerate((.419,.364,.19,.148)):
        w=.073-.002*k
        ring(b,"Calf cuff",[(s*.105,0,z+t,w,w+.011) for t in (0,.028)],black if k%2 else web)
    pad(b,"Shin",(s*.105,-.065,.318),(.106,.036,.187),ceramic,.016)
    for j in range(4):
        pad(b,"Shin articulation",(s*.105,-.083,.269+j*.029),(.076,.014,.014),nylon,.006)
    pad(f,"Boot",(s*.105,-.048,.066),(.142,.289,.102),nylon,.044)
    pad(f,"Tread",(s*.105,-.05,.025),(.147,.3,.045),black,.021)
    pad(f,"Toe",(s*.105,-.148,.068),(.135,.106,.078),ceramic,.031)
    for j in range(8):
        pad(f,"Lug",(s*.105,-.166+.034*j,.017),(.149,.024,.029),black,.007)
    for j in range(4):
        for k in (-1,1):
            pipe(f,"Lace",[(s*.105+k*.04,-.122+j*.02,.105),(s*.105,-.112+j*.02,.119),(s*.105-k*.04,-.102+j*.02,.107)],web,.003)
    upper=side+"UpperArm"
    pad(upper,"Patch",(s*.335,0,1.361),(.025,.12,.108),nylon,.011,(0,-.35*s,0))
    for j in range(3):
        pad(upper,"Identification",(s*(.351-.006*j),-.006,1.34+j*.018),(.006,.074-.011*j,.008),red if j==2 else silver,.002,(.18,-.35*s,0))
    for j in range(3):
        pad(side+"LowerArm","Bracer rib",(s*(.461-.011*j),-.017,.966+j*.032),(.01,.094,.014),black,.004,(0,-.33*s,0))
pad("LowerTorso","Belt clasp",(0,-.136,.934),(.109,.034,.069),steel,.008)
pad("LowerTorso","Belt inset",(0,-.157,.934),(.077,.013,.045),black,.004)
# Surface detail follows the existing fictional grip proxy.
proxy=bpy.data.objects["vf_arc7_grip_proxy"]
bevel=proxy.modifiers.new("Edge glints","BEVEL")
bevel.width=.0024
bevel.segments=3
proxy.modifiers.new("Normals","WEIGHTED_NORMAL")
pad("Prop","Shroud",(-.02,-.64,-.034),(.086,.232,.09),ceramic,.016)
for s in (-1,1):
    for j in range(7):
        pad("Prop","Recess",(-.02+s*.042,-.573-.025*j,-.025),(.008,.015,.028),black,.003,(.27,0,0))
    for j in range(3):
        pad("Prop","Cell",(-.02+s*.024,-.444-.017*j,-.166),(.008,.01,.127),ceramic,.003,(.17,0,0))
    pad("Prop","Status",(-.02+s*.046,-.651,-.056),(.004,.124,.004),steel,.001)
    pad("Prop","Marker",(-.02+s*.044,-.742,-.04),(.004,.006,.049),red,.001)
    # Collar folds and stippled shoulder patch.
    for j in range(6):
        pipe(T,"Shoulder seam",[(s*.125,-.114,1.414+j*.004),(s*.17,-.085,1.433+j*.004),(s*.209,-.034,1.441+j*.004)],nylon,.002)
    side="Left" if s==1 else "Right"
    for j in range(3):
        pad(side+"UpperArm","Rank",(s*(.362-.006*j),0,1.34+j*.018),(.005,.08-.009*j,.009),red if j==2 else silver,.002,(.23,-s*.35,0))
    for j in range(3):
        pipe(side+"UpperLeg","Pocket piping",[(s*.208,-.089,.681+.012*j),(s*.217,-.053,.683+.012*j),(s*.217,.038,.683+.012*j)],nylon,.0024)
    for j in range(2):
        pad(side+"LowerLeg","Patella bolt",(s*.105+.052*(2*j-1),-.112,.49),(.012,.008,.012),steel,.003)
    for j in range(3):
        pad(side+"LowerLeg","Knee chevron",(s*.105,-.113,.468+.013*j),(.069+.011*j,.006,.006),black,.002)
    for j in range(2):
        pipe(H,"Helmet seam",[(s*(.033+.005*j),-.126,1.775),(s*(.04+.005*j),-.082,1.812),(s*(.034+.005*j),.015,1.843)],black,.0016)
    pad(H,"Side retention",(s*.127,-.075,1.732),(.016,.066,.026),ceramic,.005,(.1,0,-s*.46))
    for j in range(3):
        pad(H,"Retention pin",(s*(.123+.007*j),-.09+.016*j,1.733),(.006,.008,.009),steel,.002)
for j in range(20):
    pad("Prop","Spine",(-.02,-.346-j*.02,.018),(.047,.012,.009),steel,.002)
for j in range(3):
    pad("Prop","Collar",(-.02,-.776-.018*j,-.035),(.056,.013,.057),ceramic,.006)
pad("Prop","Endcap",(-.02,-.884,-.035),(.036,.005,.037),black,.002)
ring(T,"Neck gaiter",[(0,0,z,r,r*.91) for z,r in ((1.479,.134),(1.511,.124),(1.529,.113),(1.535,.083),(1.542,.070))],nylon)
ring(T,"Upper seam",[(0,0,z,r,r*.91) for z,r in ((1.506,.127),(1.51,.127),(1.514,.125))],web)
ring(T,"Collar band",[(0,0,z,r,r*.91) for z,r in ((1.468,.13),(1.48,.132),(1.492,.129))],nylon)
for j in range(3):
    ring("LowerTorso","Ribbed waist",[(0,0,z,.2,.14) for z in (.963+.019*j,.976+.019*j)],nylon)
rig.data.pose_position = 'POSE'
scene.frame_set(3)
bpy.context.view_layer.update()
for obj in scene.objects:
    if obj.type=="LIGHT":
        obj.hide_render=True
def light(name,pos,rgb,power,size):
    data=bpy.data.lights.new(name,"AREA")
    data.energy=power
    data.color=rgb
    data.shape="DISK"
    data.size=size
    o=bpy.data.objects.new(name,data)
    group.objects.link(o)
    o.location=pos
    o.rotation_euler=(Vector((0,0,1.2))-o.location).to_track_quat("-Z","Y").to_euler()
light("Key",(-1.7,-2.5,3.5),(1,.89,.76),175,1.65)
light("Fill",(2,-1.55,1.86),(.59,.76,1),86,1.35)
light("Rim",(-.45,1.5,2.3),(.48,.74,1),240,1.2)
light("Rim card",(.56,-1.8,1.84),(.74,.87,1),17,.27)
light("Top",(1,.4,3),(1,.94,.75),112,.82)
cam=bpy.data.objects["CAM_ThreeQuarter"]
scene.camera=cam
scene.cycles.samples=20
scene.cycles.use_denoising=True
scene.cycles.max_bounces=4
scene.render.resolution_percentage=100
scene.render.resolution_x=960
scene.render.resolution_y=1152
scene.render.filepath="//ZERO_Hero.png"
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(source.with_name("vf_op_zero_hero_v004.blend")),compress=True)
print("Detail objects",len(group.objects))
scene.render.filepath=str(out/"Hero.png")
bpy.ops.render.render(write_still=True)

cam.location=Vector((-.93,-1.62,1.75))
cam.rotation_euler=(Vector((0,-.055,1.392))-cam.location).to_track_quat("-Z","Y").to_euler()
cam.data.type='ORTHO'
cam.data.ortho_scale=.885
scene.render.resolution_x=scene.render.resolution_y=900
scene.render.filepath=str(out/"Portrait.png")
bpy.ops.render.render(write_still=True)
