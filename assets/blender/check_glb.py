"""Verify the two exported Studio inputs. Run from repository root."""
import json, struct, hashlib
from pathlib import Path
out=Path("assets/exports")
expected=json.loads((out/"Cyber.json").read_text())["vertices_triangles"]
for name in ("CyberZero","ARC7"):
    raw=(out/(name+".glb")).read_bytes()
    magic,version,size,n=struct.unpack_from("<4sIII",raw)
    assert magic==b"glTF" and version==2 and size==len(raw)
    g=json.loads(raw[20:20+n])
    assert len(g["images"])==1 and len(g["materials"])==1
    image=g["bufferViews"][g["images"][0]["bufferView"]]
    assert image["byteLength"]>10000
    assert "baseColorTexture" in g["materials"][0]["pbrMetallicRoughness"]
    bounds=[]
    counts={}
    for node in g["nodes"]:
        assert "rotation" not in node and "scale" not in node
        p,=g["meshes"][node["mesh"]]["primitives"]
        a=g["accessors"][p["attributes"]["POSITION"]]
        assert "TEXCOORD_0" in p["attributes"]
        t=node.get("translation",[0]*3)
        for k in ("min","max"):
            bounds.append([u+v for u,v in zip(a[k],t)])
        count=g["accessors"][p["indices"]]["count"]//3
        assert count==expected[node["name"]][1] and count<=20000
        counts[node["name"]]=count
    assert set(counts)=={k for k in expected if (k=="ARC7")== (name=="ARC7")}
    print(name,len(raw),hashlib.sha256(raw).hexdigest(),counts,sum(counts.values()))
    print("studs", [round((max(c)-min(c))/.28,4) for c in zip(*bounds)])
    from PIL import Image
    from io import BytesIO
    atlas=Image.open(BytesIO(raw[28+n+image.get("byteOffset",0):]))
    assert atlas.size==(1024,1024)
    for i,(_,rgb,_,_) in enumerate(json.loads((out/"Cyber.json").read_text())["palette"]):
        color=atlas.getpixel((i%4*256+120,1023-i//4*204-100))
        assert all(abs(a-b)<=max(1,b*.25) for a,b in zip(color,bytes.fromhex(rgb))), (rgb,color)
    print("18 palette samples PASS")
