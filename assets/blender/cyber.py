"""Run with Blender 5.3 --background --factory-startup --python assets/blender/cyber.py."""
import bpy, math, os, struct, base64, json, sys
from mathutils import Vector, Matrix
from math import pi, sin, cos, copysign
from pathlib import Path
ROOT=Path(__file__).resolve().parents[2]
out=ROOT/'assets/exports'
out.mkdir(exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene=bpy.context.scene
# x is lateral, +y forward, z up. Authored in Studio studs.
palette=[
 ('Obsidian','0C1016',.08,.55),('Graphite','232832',.04,.63),('Titanium','464B55',.55,.29),
 ('Pearl','D7E2EA',.52,.25),('Vermilion','E42342',.36,.29),('Ruby','98051A',.4,.18),
 ('Visor','081121',.72,.13),('Red light','FB0D28',.25,.2),('Copper','F59832',.75,.26),
 ('Weave','181B22',.03,.81),('Ivory light','FFF3C9',.1,.3),('Skin','663B2D',0,.52),('Hair','100E13',.0,.74),('Mouth','482222',0,.53),('Lip','824839',0,.52),('Temple','22171A',0,.82),('Shell','30353F',.05,.56),('Glass','70021A',.51,.14)]
materials=[]
def linear(hexcode):
 return [((int(hexcode[i:i+2],16)/255+.055)/1.055)**2.4 for i in (0,2,4)]+[1]
for i,(name,color,metal,rough) in enumerate(palette):
 m=bpy.data.materials.new(name);m.use_nodes=True;m.diffuse_color=linear(color)
 bs=m.node_tree.nodes.get("Principled BSDF")
 for k,value in [('Base Color',linear(color)),('Metallic',metal),('Roughness',rough)]:bs.inputs[k].default_value=value
 if i in (7,10):
  bs.inputs['Emission Color'].default_value=linear(color);bs.inputs['Emission Strength'].default_value=1.15
 if i in (1,9,12,16,11):
  nodes=m.node_tree.nodes
  noise=nodes.new("ShaderNodeTexNoise")
  noise.inputs["Scale"].default_value=225 if i!=12 else 98
  bump=nodes.new("ShaderNodeBump")
  bump.inputs["Strength"].default_value=.35 if i!=11 else .08
  bump.inputs["Distance"].default_value=.009
  m.node_tree.links.new(noise.outputs["Fac"],bump.inputs["Height"])
  m.node_tree.links.new(bump.outputs["Normal"],bs.inputs["Normal"])
 materials.append(m)
pieces={};origins={};parents={};objects={}
def begin(key,xyz,parent=None):
 global group,vs,faces,ids,uvs
 group=key;origins[key]=Vector(xyz);parents[key]=parent
 vs=[];faces=[];ids=[];uvs=[]
def finish():
 # Continuous rest-pose centerlines across the elbows, hips and knees.
 for suffix,slope in [('UpperArm',-.207),('LowerArm',-.19),('UpperLeg',-.079),('LowerLeg',-.07)]:
  if group.endswith(suffix):
   for k,(x,y,z) in enumerate(vs):
    vs[k]=(x+(-1 if group.startswith('Left') else 1)*slope*z,y,z)
 mesh=bpy.data.meshes.new(group);mesh.from_pydata(vs,[],faces);mesh.update()
 obj=bpy.data.objects.new(group,mesh);scene.collection.objects.link(obj);obj.location=origins[group]
 for m in materials:mesh.materials.append(m)
 uv=mesh.uv_layers.new(name="PanelUV")
 for poly,idx,coords in zip(mesh.polygons,ids,uvs):
  poly.material_index=idx;poly.use_smooth=len(poly.vertices)==4
  for loop,co in zip(poly.loop_indices,coords):uv.data[loop].uv=co
 assert not mesh.validate(),group
 mesh.calc_loop_triangles()
 objects[group]=obj
 print(group,len(vs),len(mesh.loop_triangles))
def loft(rows,mat,n=16,power=.78,pos=(0,0,0),axis='Z',roll=0,warp=None):
 # Each station describes elevation, lateral and longitudinal radii, optional center offsets.
 start=len(vs); rot=Matrix.Rotation(roll,3,'Y')
 fn=lambda x:copysign(abs(x)**power,x)
 for j,r in enumerate(rows):
  h,w,d,x,y=(*r,0,0)[:5]
  for k in range(n):
   a=(k+.5)*2*pi/n
   u=w*fn(cos(a))+x;v=d*fn(sin(a))+y
   z=h+(warp(a,j) if warp else 0)
   point={'Z':(u,v,z),'X':(z,u,v),'Y':(u,z,-v)}[axis]
   vs.append(tuple(rot@Vector(point)+Vector(pos)))
 def face(ix,uv,m):
  faces.append(ix);ids.append(m);uvs.append(uv)
 for j in range(len(rows)-1):
  for k in range(n):
   a=start+n*j+k;b=start+n*j+(k+1)%n
   face((a,b,b+n,a+n),[(k/n,j/(len(rows)-1)),((k+1)/n,j/(len(rows)-1)),((k+1)/n,(j+1)/(len(rows)-1)),(k/n,(j+1)/(len(rows)-1))],mat if type(mat)==int else mat[j])
 for top in (0,len(rows)-1):
  order=list(range(n)) if top else list(reversed(range(n)))
  face([start+top*n+k for k in order],[(.5+.49*cos(k*2*pi/n),.5+.49*sin(k*2*pi/n)) for k in order],mat if type(mat)==int else mat[-1 if top else 0])
def plate(pos,size,m,axis='Z',roll=0,n=6,p=.37):
 a,b,c=[x/2 for x in size];a,b,c={'Z':(a,b,c),'Y':(a,c,b),'X':(b,c,a)}[axis]
 e=min(c*.38,a*.17,b*.17)
 loft([(-c,a-e,b-e),(-c+e,a,b),(c-e,a,b),(c,a-e,b-e)],m,n,p,pos,axis,roll)
def disk(pos,r,t,m,axis='Y',n=20):
 loft([(-t/2,r*.91,r*.91),(-t*.31,r,r),(t*.31,r,r),(t/2,r*.91,r*.91)],m,n,1,pos,axis)
def strip(z,w,d,thick,m,y=0,p=.68):
 loft([(z-thick/2,w,d,0,y),(z+thick/2,w,d,0,y)],m,16,p)

import random
random.seed(32)
def tube(path,radius,mat,n=6):
 start=len(vs);path=list(map(Vector,path))
 for i,point in enumerate(path):
  direction=(path[min(i+1,len(path)-1)]-path[max(i-1,0)]).normalized()
  if not i:side=direction.orthogonal().normalized()
  side=(side-direction*side.dot(direction)).normalized()
  up=direction.cross(side)
  r=radius[i] if isinstance(radius,list) else radius
  for k in range(n):
   a=k*2*pi/n
   vs.append(tuple(point+r*(cos(a)*side+sin(a)*up)))
 for i in range(len(path)-1):
  for k in range(n):
   x=start+i*n+k;y=start+i*n+(k+1)%n
   faces.append((x,y,y+n,x+n));ids.append(mat);uvs.append([(0,0),(1,0),(1,1),(0,1)])
 for end in [0,1]:
  seq=list(range(n)) if end else list(reversed(range(n)))
  faces.append(tuple(start+k+(len(path)-1)*end*n for k in seq));ids.append(mat)
  uvs.append([(.5+.5*cos(k*2*pi/n),.5+.5*sin(k*2*pi/n)) for k in seq])
def ball(pos,size,mat,n=12):
 loft([(size[2]*sin(a),size[0]*cos(a),size[1]*cos(a)) for a in [-1.46,-1.03,-.49,0,.49,1.03,1.46]],mat,n,1,pos)
def vmark(x,y,z,size,mat):
 for s in [-1,1]:
  plate((x+s*size*.23,y,z),(size*.174,.017,size*.73),mat,'Y',s*.68,n=6)
def folds(rows,mat,level=.035,n=14):
 start=len(vs)
 loft(rows,mat,n,.84,warp=lambda a,j:level*(.72*sin(a*2+j*1.72)+cos(a+j*2.12))*(0<j<len(rows)-1))
 for k in range(start,len(vs)):
  x,y,z=vs[k]
  vs[k]=(x*(1+.023*cos(k*2*pi/n*5+z*3)),y*(1+.03*sin(k*2*pi/n*4+z*5)),z)
begin('Head',(0,0,5.25),'UpperTorso')
# Continuous jaw, cheekbones, forehead and scalp
loft([(-.433,.09,.09,0,.195),(-.414,.144,.148,0,.166),(-.369,.194,.211,0,.11),(-.287,.248,.256,0,.068),(-.208,.267,.285,0,.048),(-.10,.29,.332,0,.012),(-.036,.304,.35),(.092,.307,.356),(.222,.299,.341),(.317,.279,.302),(.397,.208,.249),(.425,.122,.132)],11,24,.89)
for s in [-1,1]:
 ball((s*.30,-.011,-.069),(.055,.071,.118),11)
 ball((s*.337,-.002,-.067),(.021,.047,.081),13,8)
 ball((s*.33,.003,-.146),(.021,.024,.023),3,8)
loft([(-.166,.029,.025,0,.35),(-.145,.068,.054,0,.36),(-.112,.066,.074,0,.368),(-.075,.052,.062,0,.356),(.059,.033,.036,0,.339)],11,14,.92)
for s in [-1,1]:
 ball((s*.057,.368,-.131),(.043,.04,.031),11,10)
 ball((s*.05,.398,-.15),(.019,.009,.007),13,8)
tube([(-.126,.304,-.241),(-.069,.337,-.231),(-.032,.35,-.226),(0,.352,-.233),(.032,.35,-.226),(.069,.337,-.231),(.126,.304,-.241)],[.005,.015,.02,.016,.02,.015,.005],13,8)
tube([(-.11,.314,-.244),(-.058,.341,-.258),(0,.352,-.263),(.058,.341,-.258),(.11,.314,-.244)],[.003,.018,.021,.018,.003],14,8)
# Single curved wraparound pane with bridge cutout
def goggles():
 path=[-.346,-.323,-.293,-.248,-.15,-.083,-.03,0,.03,.083,.15,.248,.293,.323,.346]
 start=len(vs);low=[];high=[]
 for x in path:
  t=abs(x)/.346
  y=.402-.209*t**2.5
  z=-.108+.061*t+.101*max(0,1-abs(x)/.086)
  h=.132-.028*t**2
  low.append((x,y,z));high.append((x,y-.026,h))
  vs.extend([(x,y-.016,z),(x,y,z),(x,y-.026,h),(x,y-.042,h)])
 for j in range(len(path)-1):
  for k in range(4):
   a=start+j*4+k;b=start+j*4+(k+1)%4
   faces.append((a,b,b+4,a+4));ids.append((0,5 if abs(path[j])>.25 else 17,0,0)[k]);uvs.append([(0,0),(1,0),(1,1),(0,1)])
 for end in [0,1]:
  a=start+end*(len(path)-1)*4
  faces.append(tuple(a+i for i in ([0,1,2,3] if end else [3,2,1,0])));ids.append(0);uvs.append([(0,0),(1,0),(1,1),(0,1)])
 tube(low,.009,4);tube(high,.017,0)
 for s in [-1,1]:
  tube([(s*.334,.2,.062),(s*.337,.111,.067),(s*.319,-.088,.022)],.023,0)
  plate((s*.343,.108,.065),(.023,.106,.03),2)
  tube([(s*.11,.384,.106),(s*.19,.341,-.062)],.009,4,5)
goggles()
# Short textured twists in staggered whorls, faded sides
loft([(.081,.315,.363),(.192,.323,.371),(.299,.307,.356),(.428,.267,.278),(.48,.147,.19)], [15,12,12,12],20,.92,warp=lambda a,j:(.115*sin(a)-.011)*(j==0))
for ring,count in enumerate([19,15,10,5]):
 for i in range(count):
  a=(i+random.random()*.38+ring*.4)*2*pi/count
  r=.23-ring*.069;z=.34+ring*.028
  path=[]
  sweep=random.uniform(-.33,.52);height=random.uniform(-.04,.05)
  for k in range(5):
   t=k/4;theta=a+t*sweep+.067*sin(t*9+i)
   rad=r+.177*t+.031*sin(t*pi)
   path.append((rad*cos(theta),rad*sin(theta)*1.09,z+.119*sin(t*3.08)+(.047*ring-.155+height)*t+random.uniform(-.019,.019)))
  tube(path,[.056,.068,.067,.057,.028],12,5)
finish()
begin('UpperTorso',(0,0,3.89),'LowerTorso')
loft([(.577,.209,.204),(.73,.201,.221),(1.03,.178,.178),(1.19,.184,.189)],11,16,.95)
folds([(-.885,.494,.267),(-.746,.529,.287),(-.61,.574,.323),(-.505,.539,.313),(-.38,.558,.291),(.083,.61,.352),(.295,.639,.367),(.54,.677,.322),(.635,.537,.256),(.752,.295,.233)],1,.024,24)
strip(-.795,.542,.302,.128,9)
# soft hood, back panel, raised neckline
loft([(.18,.127,.084,0,-.376),(.276,.28,.141,0,-.378),(.554,.436,.209,0,-.318),(.782,.502,.24,0,-.222),(.923,.448,.215,0,-.21),(.93,.392,.153,0,-.22),(.731,.308,.116,0,-.228)],[0,1,1,0,4,0],18,.71)
tube([(0,-.46,.194),(0,-.533,.319),(0,-.535,.55),(0,-.468,.76),(0,-.432,.914)],.04,4)
loft([(.523,.399,.355),(.708,.429,.418,0,-.035),(.881,.447,.436,0,-.033),(.904,.449,.437,0,-.033),(.909,.415,.4,0,-.039),(.81,.351,.349,0,-.03),(.61,.279,.276)], [1,0,4,4,5,9],20,.76,warp=lambda a,j:-.242*max(0,sin(a))**6)
loft([(.54,.288,.281),(.899,.257,.253),(.925,.238,.235)],9,18,.79)
loft([(-.89,.198,.093,0,.23),(-.522,.196,.083,0,.247),(-.281,.198,.077,0,.235),(.111,.195,.079,0,.294),(.331,.196,.083,0,.296),(.567,.21,.08,0,.254),(.713,.223,.061,0,.243)],0,12,.34)
for s in [-1,1]:
 path=[(s*x,y,z) for x,y,z in [(.212,.284,-.84),(.194,.319,-.6),(.192,.305,-.35),(.182,.374,.141),(.185,.364,.376),(.204,.336,.559),(.253,.333,.713),(.347,.217,.87)]]
 tube(path,.022,0);tube([(x+s*.015,y+.011,z) for x,y,z in path],.009,4)
 tube([(s*.39,.279,-.62),(s*.481,.252,-.281)],.026,0)
 tube([(s*.39,.298,-.62),(s*.481,.271,-.281)],.007,2)
 plate((s*.477,.275,-.331),(.033,.024,.093),2,'Y',s*.23)
 tube([(s*.19,.358,.068),(s*.39,.325,.122),(s*.561,.211,.196)],.009,0)
 plate((s*.353,-.27,-.576),(.064,.045,.246),4,'Y',s*-.38)
 tube([(0,-.355,-.238),(s*.239,-.341,-.098),(s*.534,-.209,.164)],.013,0,5)
 tube([(s*.44,-.245,.294),(s*.578,-.187,.495),(s*.568,.174,.546),(s*.488,.276,.291)],.025,9,5)
vmark(-.381,.343,.309,.213,3);vmark(-.381,.36,.338,.12,4)
vmark(0,-.363,-.041,.46,4)
finish()
begin('LowerTorso',(0,0,2.963))
loft([(-.268,.409,.221),(-.131,.524,.285),(.071,.526,.282),(.196,.45,.238)],9,16,.64)
strip(.003,.537,.29,.12,0);plate((0,.286,.006),(.203,.039,.112),2)
plate((0,.313,.009),(.15,.014,.069),0)
finish()

for s,prefix in [(-1,'Left'),(1,'Right')]:
 begin(prefix+'UpperArm',(s*.748,0,4.007),'UpperTorso')
 folds([(-.542,.177,.187),(-.421,.211,.231),(-.366,.203,.211),(-.327,.222,.234),(-.272,.213,.23),(-.112,.22,.247),(.19,.218,.26),(.348,.194,.235),(.414,.165,.188),(.453,.095,.116)],[1,1,1,1,9,1,1,1,1],.027)
 loft([(-.332,.239,.249),(-.239,.24,.256)],4,12,.84,warp=lambda a,j:.074*sin(a))
 plate((s*.195,0,.096),(.126,.325,.369),9,'X')
 plate((s*.266,.009,.191),(.033,.307,.111),1,'X')
 plate((s*.287,.033,.068),(.022,.068,.167),0,'X')
 plate((s*.295,.034,-.043),(.019,.047,.109),4,'X')
 finish()
 begin(prefix+'LowerArm',(s*.921,.005,3.159),prefix+'UpperArm')
 folds([(-.503,.122,.122),(-.394,.146,.141),(-.337,.17,.177),(-.277,.21,.221),(-.215,.195,.194),(-.159,.222,.208),(-.084,.188,.2),(-.021,.227,.221),(.116,.201,.227),(.169,.219,.226),(.247,.197,.207),(.283,.209,.227),(.438,.192,.205)],[0,9,1,9,1,1,9,1,1,1,1,1],.031)
 strip(-.378,.167,.172,.034,4)
 loft([(-.222,.229,.226),(-.183,.233,.229)],2,12,.84,warp=lambda a,j:.048*sin(a))
 finish()
 begin(prefix+'Hand',(s*1.009,.045,2.535),prefix+'LowerArm')
 loft([(-.101,.105,.159),(.035,.128,.161),(.187,.113,.137),(.231,.12,.132)],0,12,.66)
 plate((s*.109,0,.049),(.064,.25,.204),1,'X')
 for k in range(4):
  y=.112-k*.074
  end=-.27-.034*sin(k*1.13)
  tube([(s*.047,y,-.056),(s*.076,y,-.153),(s*.058,y,-.20)],.043,0)
  tube([(s*.059,y,-.179),(s*.029,y,end+.022),(-s*.009,y,end)],[.036,.036,.021],11)
 tube([(-s*.051,.114,.079),(-s*.119,.155,-.012),(-s*.133,.15,-.075)],.055,9)
 tube([(-s*.13,.15,-.062),(-s*.133,.151,-.128)],[.048,.033],11)
 for j in [-1,1]:tube([(s*.151,j*.065,.091),(s*.15,0,.019)],.012,4)
 finish()
 begin(prefix+'UpperLeg',(s*.342,0,2.252),'LowerTorso')
 folds([(-.735,.192,.191),(-.648,.217,.236),(-.559,.23,.242),(-.486,.213,.248),(-.357,.256,.281),(.069,.271,.28),(.309,.262,.271),(.523,.272,.261),(.662,.253,.238)],9,.027)
 plate((s*.249,0,-.088),(.162,.441,.592),1,'X')
 plate((s*.331,0,.095),(.046,.427,.147),0,'X')
 plate((s*.36,.115,-.026),(.041,.082,.218),4,'X')
 plate((s*.222,.211,.008),(.077,.065,.204),4,'Y',s*.15)
 tube([(s*.21,.132,-.297),(s*.156,.209,-.348),(s*.028,.278,-.39),(-s*.179,.178,-.465)],.01,0,4)
 tube([(s*.155,-.19,.51),(s*.139,-.223,.332),(-s*.07,-.278,.27),(-s*.159,-.218,.323)],.012,0,4)
 tube([(s*.156,.228,.486),(s*.184,.221,.23),(s*.236,.158,.063)],.019,1)
 if s==-1:plate((.038,.281,.324),(.076,.027,.583),5,'Y',.163)
 finish()
 begin(prefix+'LowerLeg',(s*.429,.019,1.027),prefix+'UpperLeg')
 folds([(-.614,.122,.131),(-.452,.145,.143),(-.328,.166,.174),(-.271,.194,.183),(-.191,.154,.164),(-.14,.198,.194),(.119,.217,.224),(.253,.238,.216),(.371,.201,.199),(.415,.235,.24),(.458,.201,.207),(.56,.201,.218)],[0,9,1,9,9,9,9,9,9,9,9],.022)
 tube([(s*.176,-.018,-.228),(s*.213,-.038,.079),(s*.229,-.055,.334)],.01,1)
 plate((s*.128,-.111,-.215),(.042,.051,.19),4,'Y',s*.46)
 finish()
 begin(prefix+'Foot',(s*.476,.129,.229),prefix+'LowerLeg')
 loft([(-.212,.187,.397),(-.162,.212,.415),(-.103,.212,.411),(-.071,.202,.404),(.037,.198,.388),(.077,.179,.319,0,-.056),(.166,.165,.204,0,-.132),(.267,.16,.17,0,-.131)],[0,3,4,0,1,9,0],14,.63)
 plate((s*.183,-.078,.019),(.048,.265,.083),4,'X')
 plate((0,-.364,.04),(.118,.077,.211),4)
 for k in range(5):
  y=.226-.052*k;z=.096+.028*k
  tube([(-.122,y,z-.033),(0,y+.015,z),(.122,y,z-.033)],.014,2 if k==3 else 0,5)
 for j in [-1,1]:
  tube([(j*.18,.191,-.021),(j*.165,.067,.113),(j*.14,.011,.223)],.025,0)
  tube([(j*.196,.112,-.038),(j*.2,-.047,.059),(j*.169,-.25,.097)],.022,4)
 plate((0,.01,.206),(.173,.066,.147),9)
 vmark(0,.051,.217,.102,4)
 finish()
# ARC-7 is a stylized external game silhouette with sealed shapes only.
begin('ARC7',(0,0,0))
def profile(poly,width,m,x=0):
 start=len(vs);n=len(poly)
 if sum(y*poly[(i+1)%n][1]-z*poly[(i+1)%n][0] for i,(y,z) in enumerate(poly))<0:poly=list(reversed(poly))
 center=Vector((sum(y for y,z in poly)/n,sum(z for y,z in poly)/n))
 for d,scale in [(-1,.956),(-.82,1),(.82,1),(1,.956)]:
  for yz in poly:
   p=center+(Vector(yz)-center)*scale;vs.append((x+d*width/2,p.x,p.y))
 for j in range(3):
  for k in range(n):
   a=start+j*n+k;b=start+j*n+(k+1)%n
   faces.append((a,b,b+n,a+n));ids.append(m);uvs.append([(0,0),(1,0),(1,1),(0,1)])
 for j in [0,3]:
  order=range(n) if j else reversed(range(n))
  order=list(order)
  faces.append(tuple(start+j*n+i for i in order));ids.append(m);uvs.append([(.5+.46*cos(2*pi*i/n),.5+.46*sin(2*pi*i/n)) for i in order])
profile([(-.55,.109),(-.48,.24),(.34,.238),(.459,.151),(.409,-.103),(.292,-.173),(.072,-.09),(-.42,-.077),(-.548,-.013)],.266,1)
profile([(.28,.215),(1.138,.214),(1.245,.166),(1.214,-.059),(.47,-.117),(.294,-.046)],.24,16)
profile([(-.44,.173),(-1.155,.176),(-1.23,.108),(-1.197,-.268),(-1.061,-.255),(-.947,-.012),(-.55,.005)],.228,1)
profile([(-.191,-.028),(-.019,-.07),(-.107,-.407),(-.292,-.391)],.167,0)
profile([(.124,-.077),(.345,-.134),(.378,-.354),(.443,-.507),(.234,-.559),(.173,-.388)],.208,1)
profile([(.239,-.521),(.434,-.464),(.465,-.542),(.247,-.591)],.23,4)
profile([(-1.251,.158),(-1.158,.162),(-1.139,-.265),(-1.231,-.277)],.246,0)
for y,r,t,m in [(1.26,.075,.24,0),(1.399,.093,.16,2),(1.501,.098,.077,0),(1.551,.084,.03,4),(1.568,.061,.017,6)]:disk((0,y,.067),r,t,m)
plate((0,.377,.244),(.192,1.57,.041),0)
for k in range(24):plate((0,-.371+k*.065,.272),(.205,.04,.027),2,n=6)
plate((0,-.12,.311),(.26,.344,.087),0)
plate((0,-.19,.416),(.212,.092,.189),6,'Y')
for s in [-1,1]:
 profile([(-.298,.306),(-.292,.487),(-.237,.551),(-.137,.548),(-.111,.323)],.044,1,s*.122)
 plate((s*.138,-.214,.395),(.019,.084,.022),4)
 profile([(.279,.152),(.455,.209),(.762,.21),(.642,.087),(.366,.084)],.034,4,s*.131)
 profile([(.64,.117),(.773,.201),(1.185,.191),(1.203,.026),(.532,-.055)],.028,2,s*.125)
 for k in range(5):
  y=.655+.103*k
  profile([(y,.039),(y+.046,.119),(y+.111,.119),(y+.067,.039)],.013,0,s*.144)
 for k in range(3):
  y=.353+.066*k
  profile([(y,.122),(y+.035,.169),(y+.07,.169),(y+.033,.122)],.013,0,s*.153)
 profile([(-1.175,.162),(-.635,.16),(-.682,.084),(-1.096,.062),(-1.096,-.122),(-1.155,-.211)],.032,4,s*.123)
 profile([(-.531,.147),(-.402,.205),(.19,.194),(.279,.092),(.21,.029),(-.429,.033)],.031,0,s*.137)
 plate((s*.157,-.267,.088),(.012,.137,.019),7)
 for k in range(3):plate((s*.112,.216+k*.051,-.311),(.017,.024,.277),0,'X')
 for y in [-.461,.216,.572,1.161]:disk((s*.154,y,.015),.022,.015,2,'X',8)
 for j in [-1,1]:tube([(s*.16,.166+j*.042,.153),(s*.16,.166,.091)],.008,4)
 # Small vector wordmark, legible from both sides.
 strokes=[[(0,0),(.45,1),(.9,0)],[(.22,.4),(.68,.4)],[(1.2,0),(1.2,1),(1.9,1),(1.9,.55),(1.2,.55)],[(1.52,.55),(1.95,0)],[(3.04,1),(2.32,1),(2.32,0),(3.04,0)],[(3.3,.46),(3.8,.46)],[(4.07,1),(4.87,1),(4.23,0)]]
 for stroke in strokes:
  tube([(s*.156,.002+s*.046*(u-2.4),.091+.065*v) for u,v in stroke],.0058,3,4)
 profile([(-.51,-.023),(-.32,-.047),(-.1,-.058),(-.15,.004),(-.428,.004)],.021,0,s*.134)
 profile([(.56,-.069),(.633,-.039),(1.161,-.015),(1.111,-.049)],.021,0,s*.122)
 profile([(-1.073,.031),(-.73,.079),(-.71,.025),(-1.073,-.178)],.024,0,s*.108)
 for k in range(3):
  profile([(-.832-.043*k,.104),(-.845-.043*k,.138),(-.873-.043*k,.138),(-.86-.043*k,.104)],.011,5,s*.14)
plate((0,-.207,-.379),(.186,.167,.04),4)
finish()

# Bind each authored clothing island rigidly to a matching R15 joint.
rigdata=bpy.data.armatures.new("ZERO fitting rig")
rig=bpy.data.objects.new("ZERO",rigdata);scene.collection.objects.link(rig)
bpy.context.view_layer.objects.active=rig;rig.select_set(True)
bpy.ops.object.mode_set(mode='EDIT')
for name,center in origins.items():
 if name=='ARC7':continue
 b=rigdata.edit_bones.new(name)
 joint={'Head':-.37,'LowerTorso':-.2,'UpperTorso':-.78,'UpperArm':.328,'LowerArm':.438,'Hand':.197,'UpperLeg':.578,'LowerLeg':.568,'Foot':.21}
 offset=joint[name.removeprefix("Left").removeprefix("Right")]
 b.head=center+Vector((0,0,offset));b.tail=center+Vector((0,0,offset+(.42 if offset<0 else -.35)))
for name,parent in parents.items():
 if parent:rigdata.edit_bones[name].parent=rigdata.edit_bones[parent]
bpy.ops.object.mode_set(mode='OBJECT')
for name,obj in objects.items():
 if name=='ARC7':continue
 obj.parent=rig
 vg=obj.vertex_groups.new(name=name);vg.add(list(range(len(obj.data.vertices))),1.0,'REPLACE')
 obj.modifiers.new('Rigid fitting','ARMATURE').object=rig
# Export evaluated triangle ordering and palette indices for the Studio-only local preview.
chunks=[];stats={}
for name,obj in objects.items():
 mesh=obj.data; mesh.calc_loop_triangles()
 data=struct.pack('<HH',len(mesh.vertices),len(mesh.loop_triangles))
 for vert in mesh.vertices:
  x,y,z=vert.co
  data+=struct.pack('<hhh',round(x*10000),round(z*10000),round(-y*10000))
 for tri in mesh.loop_triangles:
  data+=struct.pack('<HHHB',*tri.vertices,tri.material_index)
 stats[name]=[len(mesh.vertices),len(mesh.loop_triangles)]
 chunks.append(name+'="'+base64.b64encode(data).decode()+'",')
(ROOT/'assets/blender/BlenderData.luau').write_text('--!strict\n-- Generated by assets/blender/cyber.py. Do not edit.\nreturn {\n'+''.join('\t'+c+'\n' for c in chunks)+'}\n')
(out/'Cyber.json').write_text(json.dumps({'vertices_triangles':stats,'palette':palette,'origins':{k:[x,z,-y] for k,(x,y,z) in origins.items()}},indent=2))
# Static segmented exports
import numpy as np
pixels=np.ones((1024,1024,4),dtype=np.float32)
rng=np.random.default_rng(302)
for i,(_,color,_,_) in enumerate(palette):
 x=i%4*256;y=i//4*204
 tile=pixels[y:y+204,x:x+256,:3]
 tile[:]=[int(color[j:j+2],16)/255 for j in (0,2,4)]
 if i in (0,1,9,12,16):
  tile*=rng.uniform(.76,1.24,(204,256,1))
atlas=bpy.data.images.new('District',1024,1024)
atlas.pixels.foreach_set(pixels.ravel());atlas.pack()
mat=bpy.data.materials.new("District");mat.use_nodes=True
node=mat.node_tree.nodes.new("ShaderNodeTexImage");node.image=atlas
mat.node_tree.links.new(node.outputs[0],mat.node_tree.nodes["Principled BSDF"].inputs["Base Color"])
for asset in ['CyberZero','ARC7']:
 bpy.ops.object.select_all(action='DESELECT')
 copies=[]
 for name,obj in objects.items():
  if (name=='ARC7')!=(asset=='ARC7'):continue
  obj.name=name+'_source'
  mesh=obj.data.copy();mesh.transform(Matrix.Scale(.28,4))
  part=bpy.data.objects.new(name,mesh);scene.collection.objects.link(part)
  part.location=origins[name]*.28
  uv=mesh.uv_layers.active.data
  for poly in mesh.polygons:
   idx=poly.material_index
   for loop in poly.loop_indices:
    a,b=uv[loop].uv
    uv[loop].uv=((idx%4+.06+.88*a)/4,(idx//4+.06+.88*b)/5)
   poly.material_index=0
  mesh.materials.clear();mesh.materials.append(mat)
  part.select_set(True);copies.append(part)
 bpy.ops.export_scene.gltf(filepath=str(out/(asset+'.glb')),export_format='GLB',use_selection=True,export_animations=False,export_yup=True)
 for part in copies:
  name=part.name;bpy.data.objects.remove(part,do_unlink=True);objects[name].name=name
bpy.context.preferences.filepaths.save_version=0
# Studio product portrait
def look(obj,target):obj.rotation_euler=(Vector(target)-obj.location).to_track_quat('-Z','Y').to_euler()
def area(xyz,power,size,color):
 bpy.ops.object.light_add(type='AREA',location=xyz)
 l=bpy.context.object;l.data.energy=power;l.data.shape='DISK';l.data.size=size;l.data.color=color;look(l,(0,0,3.7))
area((4,5,8),460,4,(.87,.94,1))
area((-4,-3,6),810,3,(.68,.79,1))
area((3,-3,4),240,3,(1,.43,.36))
area((-3,3,4),260,4,(.74,.68,.59))
area((0,0,10),420,3,(1,.97,.91))
world=bpy.data.worlds.new('Backdrop');scene.world=world;world.color=(.061,.066,.085)
bpy.ops.object.camera_add(location=(3.35,10.9,4.27))
cam=bpy.context.object;scene.camera=cam;cam.data.lens=62;look(cam,(0,0,2.92))
scene.render.engine='CYCLES';scene.cycles.samples=6;scene.cycles.use_denoising=True
scene.render.resolution_percentage=100;scene.render.resolution_x=800;scene.render.resolution_y=900
scene.render.image_settings.file_format='PNG'
scene.view_settings.view_transform='AgX'
scene.view_settings.look='AgX - Medium High Contrast'
objects['ARC7'].location=(2.5,0,3.6)
bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'assets/blender/CyberDistrict.blend'),compress=True)
def render(name):
 scene.render.filepath=str(out/(name+'.png'));bpy.ops.render.render(write_still=True)
if "--export-only" in sys.argv: sys.exit(0)
objects["ARC7"].hide_render=True
render('CyberZero')
cam.location=(-3.6,-10.7,4.5);look(cam,(0,0,2.92))
render('Back')
cam.location=(1.9,2.84,5.28);look(cam,(0,0,5.05))
render('Detail')
for name,obj in objects.items():obj.hide_render=name!='ARC7'
prop=objects['ARC7'];prop.location=(0,0,3.7)
cam.location=(-4.4,1.48,4.52);cam.data.lens=53;look(cam,(0,.12,3.61))
scene.render.resolution_x=1060;scene.render.resolution_y=660
render('ARC7')
