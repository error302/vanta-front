"""Offline lighting study. Run after ArenaArt.spec <tag> export. Dimensions in studs."""
import json, math, sys
from pathlib import Path
import bpy
from mathutils import Matrix, Vector

root = Path(__file__).resolve().parents[2]
args = sys.argv[sys.argv.index("--")+1:]
width, samples = map(int,args[:2])
views = {
    "DeadHarbor": ((60,8,63),(53,15,-26),22),
    "Gridshift": ((-6,4.5,48),(2,6,-15),19),
    "SectorZero": ((1,6,44),(-6,15,-50),22),
    "TheGrid": ((-11,6,48),(3,18,-36),18),
    "BlackoutPier": ((-4,5,40),(0,16,-5),18),
}
def linear(hexcode):
    return tuple((b/255)**2.2 for b in bytes.fromhex(hexcode))
def xyz(v):
    return Vector((v[0],-v[2],v[1]))

def render(name):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.engine="CYCLES"
    scene.cycles.samples=samples
    scene.cycles.use_denoising=True
    scene.cycles.max_bounces=4
    scene.cycles.diffuse_bounces=2
    scene.cycles.glossy_bounces=2
    scene.render.resolution_x=width
    scene.render.resolution_y=round(width*9/16)
    scene.render.resolution_percentage=100
    scene.view_settings.view_transform="AgX"
    scene.view_settings.look="AgX - Medium High Contrast"
    scene.view_settings.exposure=0.32
    scene.world=bpy.data.worlds.new("Coastal sky")
    scene.world.use_nodes=True
    nt=scene.world.node_tree
    bg=nt.nodes.get("Background")
    tex=nt.nodes.new("ShaderNodeTexCoord")
    sep=nt.nodes.new("ShaderNodeSeparateXYZ")
    grad=nt.nodes.new("ShaderNodeValToRGB")
    grad.color_ramp.elements[0].color=(.29,.38,.48,1) if name=='SectorZero' else (.115,.16,.23,1)
    grad.color_ramp.elements[1].position=.42
    grad.color_ramp.elements[1].color=(.018,.043,.094,1)
    nt.links.new(tex.outputs["Normal"],sep.inputs[0])
    mult=nt.nodes.new("ShaderNodeMath")
    mult.operation="ABSOLUTE"
    nt.links.new(sep.outputs["Z"],mult.inputs[0])
    sky_noise=nt.nodes.new("ShaderNodeTexNoise")
    sky_noise.inputs["Scale"].default_value=6
    sky_noise.inputs["Detail"].default_value=7
    nt.links.new(tex.outputs["Normal"],sky_noise.inputs[0])
    cloud=nt.nodes.new("ShaderNodeMath")
    cloud.operation="MULTIPLY_ADD"
    cloud.inputs[1].default_value=.52
    cloud.inputs[2].default_value=-.27
    nt.links.new(sky_noise.outputs[0],cloud.inputs[0])
    add_sky=nt.nodes.new("ShaderNodeMath")
    add_sky.operation="ADD"
    nt.links.new(cloud.outputs[0],add_sky.inputs[0])
    nt.links.new(mult.outputs[0],add_sky.inputs[1])
    nt.links.new(add_sky.outputs[0],grad.inputs[0])
    nt.links.new(grad.outputs[0],bg.inputs[0])
    materials={}
    def material(tint,kind,deck=False):
        key=tint,kind,deck
        if key in materials:
            return materials[key]
        mat=bpy.data.materials.new(tint)
        mat.use_nodes=True
        tree=mat.node_tree
        shader=tree.nodes.get("Principled BSDF")
        rgb=linear(tint)
        shader.inputs["Base Color"].default_value=(*rgb,1)
        if kind=="Neon":
            shader.inputs["Emission Color"].default_value=(*rgb,1)
            shader.inputs["Emission Strength"].default_value=4.2
        elif kind in ("Metal","CorrodedMetal","DiamondPlate"):
            shader.inputs["Metallic"].default_value=.36
            shader.inputs["Roughness"].default_value=.38
        if deck or kind in ("Concrete","Asphalt","Rock","CorrodedMetal"):
            noise=tree.nodes.new("ShaderNodeTexNoise")
            noise.inputs["Scale"].default_value=.34 if deck else 1.7
            noise.inputs["Detail"].default_value=6
            noise.inputs["Roughness"].default_value=.72
            tree.links.new(tree.nodes.new("ShaderNodeTexCoord").outputs["Object"],noise.inputs[0])
            ramp=tree.nodes.new("ShaderNodeValToRGB")
            for element,value,pos in zip(ramp.color_ramp.elements, ((.24,.38) if name=="Gridshift" else (.12,.5)) if deck else (.4,.84),(.41,.58)):
                element.position=pos
                element.color=(value,value,value,1)
            tree.links.new(noise.outputs[0],ramp.inputs[0])
            tree.links.new(ramp.outputs[0],shader.inputs["Roughness"])
            bump=tree.nodes.new("ShaderNodeBump")
            bump.inputs["Strength"].default_value=.36
            bump.inputs["Distance"].default_value=.008 if name=="Gridshift" else .037
            tree.links.new(noise.outputs[0],bump.inputs["Height"])
            tree.links.new(bump.outputs[0],shader.inputs["Normal"])
        materials[key]=mat
        return mat
    def add(obj):
        scene.collection.objects.link(obj)
        return obj
    def light(pos,color,strength,size,target=None):
        src=bpy.data.lights.new("Key","AREA" if target else "POINT")
        src.color=linear(color)
        src.energy=strength
        obj=add(bpy.data.objects.new("Key",src))
        obj.location=xyz(pos)
        if target:
            src.size=size
            obj.rotation_euler=(xyz(target)-obj.location).to_track_quat("-Z","Y").to_euler()
        else:
            src.shadow_soft_size=size
    # Merge by material to keep large modular scenes inexpensive.
    batches={}
    axes=Matrix(((1,0,0),(0,0,-1),(0,1,0)))
    parts=json.loads((root/"places/map-art-work"/(name+".json")).read_text())
    for label,dims,frame,tint,kind,shape,caption,ink,alpha in parts:
        if label=="Flood" and name=="DeadHarbor" and frame[1]>14:
            light((frame[0],frame[1]-.65,frame[2]),tint,2800,1.3)
        mat=material(tint,kind,label=="Deck")
        verts,faces=batches.setdefault(mat,([],[]))
        n=len(verts)
        pos=xyz(frame)
        orient=axes@Matrix((frame[3:6],frame[6:9],frame[9:12]))
        x,y,z=[q*.5 for q in dims]
        if shape=="Cylinder":
            count=24
            for s in [-1,1]:
                for k in range(count):
                    a=math.tau*k/count
                    verts.append(pos+orient@Vector((x*s,y*math.cos(a),z*math.sin(a))))
            faces.extend([tuple(range(n+count-1,n-1,-1)),tuple(range(n+count,n+2*count))])
            for k in range(count):
                a,b=n+k,n+(k+1)%count
                faces.append((a,b,b+count,a+count))
        else:
            for k in range(8):
                verts.append(pos+orient@Vector((x if k&1 else -x,y if k&2 else -y,z if k&4 else -z)))
            for f in [(0,2,3,1),(4,5,7,6),(0,1,5,4),(2,6,7,3),(0,4,6,2),(1,3,7,5)]:
                faces.append(tuple(n+j for j in f))
        if caption:
            text=bpy.data.curves.new("Stencil","FONT")
            text.body=caption
            text.align_x=text.align_y="CENTER"
            text.size=min(y*1.72,x*2.5/len(caption))
            text.materials.append(material(ink,"Neon"))
            board=add(bpy.data.objects.new("Stencil",text))
            board.rotation_euler=orient.to_euler()
            board.location=pos+orient@Vector((0,0,z+.02))
    for mat,(verts,faces) in batches.items():
        mesh=bpy.data.meshes.new("Kit")
        mesh.from_pydata(verts,[],faces)
        mesh.materials.append(mat)
        obj=add(bpy.data.objects.new("Kit",mesh))
        if not mat.name.startswith("ff"):
            bevel=obj.modifiers.new("Edge","BEVEL")
            bevel.width=.042
            bevel.segments=2
            bevel.harden_normals=True
    if name=="Gridshift":
        for z in range(-60,61,20):
            for x in (-15,15):
                light((x,15,z),"A3EAFF",3100,9,(x,0,z))
        for z in (-32,32):
            light((0,8,z),"FF7842",1650,3)
    else:
        light((-52,86,-92),"FFD9AB",185000 if name=="SectorZero" else 94000,44,(0,0,0))
        light((57,60,48),"A2CBFF",70000,38,(0,0,0))
        if name=="BlackoutPier":
            for x in (-14,14):
                for z in (-40,-20,0,20,40):
                    light((x,17,z),"9CEDE6" if x<0 else "FF6450",4900,4)
            for x in (-31,31):
                for z in (-18,18):
                    light((x,12,z),"A2E7E1" if x<0 else "FF9476",4400,5)
            light((2,21,23),"B6FCFF",9600,9,(0,21,8))
            light((-6,12,-12),"67FFE7",4200,5)
        elif name!="DeadHarbor":
            for x in (-61,61):
                for z in (-48,0,48):
                    light((x,13,z),"90D6FF",3000,3)
    eye,target,lens=views[name]
    camera=bpy.data.cameras.new("Review")
    scene.camera=add(bpy.data.objects.new("Review",camera))
    scene.camera.location=xyz(eye)
    scene.camera.rotation_euler=(xyz(target)-xyz(eye)).to_track_quat("-Z","Y").to_euler()
    camera.lens=lens
    assert scene.camera
    scene.view_layers[0].use_pass_mist=True
    mist=scene.world.mist_settings
    mist.start=20
    mist.depth=380 if name=="Gridshift" else 270
    mist.falloff="LINEAR"
    tree=bpy.data.node_groups.new("Grade","CompositorNodeTree")
    scene.compositing_node_group=tree
    tree.interface.new_socket(name="Image",in_out="OUTPUT",socket_type="NodeSocketColor")
    output=tree.nodes.new("NodeGroupOutput")
    layers=tree.nodes.new("CompositorNodeRLayers")
    mix=tree.nodes.new("ShaderNodeMix")
    mix.data_type="RGBA"
    # Keep the background sky visible beyond the horizon.
    falloff=tree.nodes.new("ShaderNodeMath")
    falloff.operation="MULTIPLY"
    falloff.inputs[1].default_value=.68
    tree.links.new(layers.outputs["Mist"],falloff.inputs[0])
    tree.links.new(falloff.outputs[0],mix.inputs[0])
    tree.links.new(layers.outputs["Image"],mix.inputs[6])
    mix.inputs[7].default_value=(.085,.135,.19,1) if name!="SectorZero" else (.21,.28,.34,1)
    glow=tree.nodes.new("CompositorNodeGlare")
    glow.inputs["Type"].default_value="Fog Glow"
    glow.inputs["Threshold"].default_value=1.15
    glow.inputs["Strength"].default_value=.58
    glow.inputs["Size"].default_value=.55
    tree.links.new(mix.outputs[2],glow.inputs[0])
    tree.links.new(glow.outputs[0],output.inputs[0])
    scene.render.filepath=str(root/("places/map-art-work" if width<1000 else "docs/evidence/MAP-08" if name=="BlackoutPier" else "docs/evidence/MAP-09")/(name+".png"))
    bpy.ops.render.render(write_still=True)
for arena in args[2:] or views:
    render(arena)
