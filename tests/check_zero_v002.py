"""Check the PROPOSED A-02 revision. --init writes a new manifest only if absent."""
import argparse
import hashlib
import json
import struct
import zlib
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
OP = ROOT / "assets/art/operators/op_zero"
EV = ROOT / "docs/evidence/A-02/v002"
MANIFEST = OP / "manifest_v002.json"


def read(p):
    return json.loads((ROOT / p).read_text(encoding="utf-8"))


def sha(p):
    return hashlib.sha256((ROOT / p).read_bytes()).hexdigest()


# Minimal read-only FBX 7.x binary reader so the checks below assert what the
# exported files actually contain, not only the hashes and JSON claims.
_SCALARS = {b"Y": "<h", b"C": "<?", b"I": "<i", b"F": "<f", b"D": "<d", b"L": "<q"}
_ARRAYS = {b"f": "f", b"d": "d", b"l": "q", b"i": "i", b"b": "?"}


def fbx_nodes(data):
    assert data[:23] == b"Kaydara FBX Binary  \x00\x1a\x00", "not an FBX binary"
    version, = struct.unpack_from("<I", data, 23)
    assert version < 7500, "only 32-bit FBX offsets supported"

    def read_props(p, count):
        out = []
        for _ in range(count):
            t = data[p:p+1]
            p += 1
            if t in _SCALARS:
                size = struct.calcsize(_SCALARS[t])
                out.append(struct.unpack_from(_SCALARS[t], data, p)[0])
                p += size
            elif t == b"S" or t == b"R":
                n, = struct.unpack_from("<I", data, p)
                out.append(data[p+4:p+4+n])
                p += 4 + n
            elif t in _ARRAYS:
                n, enc, clen = struct.unpack_from("<III", data, p)
                raw = data[p+12:p+12+clen]
                p += 12 + clen
                if enc == 1:
                    raw = zlib.decompress(raw)
                out.append(list(struct.unpack("<%d%s" % (n, _ARRAYS[t]), raw)))
            else:
                raise AssertionError(("unknown FBX property type", t))
        return out, p

    def read_nodes(p, end):
        out = []
        while p < end:
            end_off, nprops, plen, nlen = struct.unpack_from("<IIIB", data, p)
            if end_off == 0:
                p += 13
                break
            name = data[p+13:p+13+nlen].decode("ascii")
            q = p + 13 + nlen
            props, q = read_props(q, nprops)
            assert q == p + 13 + nlen + plen, name
            kids, _ = read_nodes(q, end_off) if q < end_off else ([], q)
            out.append((name, props, kids))
            p = end_off
        return out, p

    nodes, _ = read_nodes(27, len(data))
    return version, nodes


def fbx_content(raw, atlas):
    """Return object/UV/texture facts from FBX bytes; assert the export contract."""
    version, nodes = fbx_nodes(raw)
    assert version == 7400, version
    top = {name: kids for name, _, kids in nodes}
    ids, objects, counts = {}, [], {}
    for kind, props, kids in top["Objects"]:
        name = props[1].split(b"\x00")[0].decode()
        subtype = props[2].decode() if len(props) > 2 else ""
        ids[props[0]] = (kind, name)
        objects.append((kind, name, subtype, kids))
        counts[kind] = counts.get(kind, 0) + 1
    assert not counts.get("AnimationStack") and not counts.get("AnimationCurve"), "unexpected animation"
    assert counts.get("Geometry") == 1 and counts.get("Material") == 1
    assert counts.get("Texture") == 1 and counts.get("Video") == 1
    mesh = [o for o in objects if o[0] == "Model" and o[2] == "Mesh"]
    assert len(mesh) == 1
    mesh_name = mesh[0][1]
    # The embedded media must be the shipped v002 atlas byte for byte.
    video = [o for o in objects if o[0] == "Video"]
    content = [props[0] for name, props, _ in video[0][3] if name == "Content"]
    assert raw.count(atlas) == 1, "embedded texture differs from v002 atlas PNG"
    assert content == [atlas], "embedded texture differs from v002 atlas PNG"
    material = [o[1] for o in objects if o[0] == "Material"][0]
    tex = {name: props[0] for name, props, _ in [o for o in objects if o[0] == "Texture"][0][3]
           if name in ("TextureName", "Media", "Type")}
    assert tex["Type"] == b"TextureVideoClip" and tex["Media"].startswith(video[0][1].encode())
    links = {(ids.get(p[1]), ids.get(p[2])) for _, p, _ in top["Connections"] if len(p) >= 3}
    assert (("Texture", "base_color_texture"), ("Material", material)) in links
    assert (("Video", video[0][1]), ("Texture", "base_color_texture")) in links
    assert (("Material", material), ("Model", mesh_name)) in links
    # One UV layer sampled per polygon vertex across the 4x2 atlas tile interiors.
    geo = [o for o in objects if o[0] == "Geometry"][0][3]
    children = {name: props for name, props, _ in geo}
    layers = {}
    for name, props, kids in geo:
        if name.startswith("LayerElement"):
            layers[name] = {n: p[0] if p else None for n, p, _ in kids}
    uv = layers["LayerElementUV"]
    assert uv["MappingInformationType"] == b"ByPolygonVertex"
    assert uv["ReferenceInformationType"] == b"IndexToDirect"
    coords = uv["UV"]
    assert len(coords) % 2 == 0 and len(coords) > 0
    assert len(uv["UVIndex"]) == len(children["PolygonVertexIndex"][0])
    tiles = set()
    for u, v in zip(coords[0::2], coords[1::2]):
        c, r = int(u * 4), int(v * 2)
        assert 0 <= c < 4 and 0 <= r < 2, (u, v)
        lu, lv = u * 4 - c, v * 2 - r
        assert 0.099 <= lu <= 0.901 and 0.099 <= lv <= 0.901, ("UV outside tile inset", u, v)
        tiles.add(r * 4 + c)
    return {
        "mesh": mesh_name,
        "material": material,
        "texture": tex["TextureName"].split(b"\x00")[0].decode(),
        "atlasEmbedded": True,
        "uvCoords": len(coords) // 2,
        "tilesUsed": sorted(tiles),
        "bones": sorted(o[1] for o in objects if o[0] == "Model" and o[2] == "LimbNode"),
        "nulls": sorted(o[1] for o in objects if o[0] == "Model" and o[2] == "Null"),
    }


def validate():
    a = read(EV / "a02_blender.json")
    b = read(EV / "verified.json")
    poses = read(EV / "poses.json")
    files = a["files"]
    measured = read("docs/evidence/A-01/studio_measurements.json")
    assert a["calibration"]["studsPerBlenderUnit"] == measured["scale"]["studsPerBlenderUnit"] == 1
    for key in ("blenderPosX", "blenderPosY", "blenderPosZ", "characterFront"):
        assert a["calibration"]["axisMapping"][key] == measured["axisMapping"][key]
    assert b["status"] == "PROPOSED" and not b["studioImported"]
    for key in ("bodyFbx","fpsFbx","arcFbx","sourceBlend","atlasPng"):
        assert sha(files[key]) == files[key+"Sha256"], key
    atlas = (ROOT / files["atlasPng"]).read_bytes()
    expect = {
        "bodyFbx": (a["body"], set()),
        "fpsFbx": (a["fpsArms"], set(a["fpsArms"]["anchors"])),
        "arcFbx": (a["arc7GripProxy"], {a["arc7GripProxy"]["root"]} | set(a["arc7GripProxy"]["anchors"])),
    }
    for key, (part, anchors) in expect.items():
        got = fbx_content((ROOT / files[key]).read_bytes(), atlas)
        assert got["mesh"] == part["mesh"], key
        assert got["bones"] == sorted(part.get("bones", [])), key
        assert got["nulls"] == sorted(anchors | ({part["rig"]} if "rig" in part else set())), key
        assert got["uvCoords"] > 0 and 0 < len(got["tilesUsed"]) <= 8, key
    for key in ("body","fpsArms"):
        item = a[key]
        low, high = item["proposedTriangleTarget"]
        assert low <= item["triangles"] == b["artifacts"][key]["triangles"] <= high
        assert item["weights"]["maxInfluences"] <= 4
        assert item["vertices"] == b["artifacts"][key]["weightedVertices"]
        assert len(item["bones"]) == len(b["rest"][item["rig"]])
        for side in ("Left","Right"):
            w = b["artifacts"][key]["wristFlex"][side]
            assert w["verticesMoved"] and w["returnError"] < .0001
    assert abs(a["body"]["bounds"]["size"][2] - 1.8) < .0001
    assert set(poses) == {"ready","walk","crouch","sprint"}
    for pose in poses.values():
        assert abs(pose["lowestVertexZ"]) < .005
        assert max(pose["gripLandmarkError"].values()) < .0001
    for name in a["renders"] + ["pose_"+p+".png" for p in poses]:
        with Image.open(EV / name) as img:
            img.verify()
    palette = {m["key"]:m for m in read("assets/art/_shared/palette.json")["materials"]}
    with Image.open(ROOT / files["atlasPng"]) as img:
        assert img.size == (512,512)
        for i,key in enumerate(a["body"]["paletteKeys"]):
            expected = bytes.fromhex(palette[key]["baseSrgb"].lstrip("#"))
            for y in (32,128,224):
                actual = img.getpixel((128*(i%4)+64,511-256*(i//4)-y))
                assert max(abs(x-y) for x,y in zip(expected,actual)) <= 10, (key,expected,actual)
    return {
        "schemaVersion":1, "assetId":"op_zero", "revision":2, "status":"PROPOSED",
        "sourcePath":files["sourceBlend"], "sourceSha256":sha(files["sourceBlend"]),
        "specSha256":sha(OP / "spec.json"), "approvedReference":None,
        "blenderVersion":a["blenderVersion"], "studioBuild":None,
        "templateRevision":None, "rigContractRevision":None, "proceduralSeed":30201,
        "unitsPreset":a["calibration"], "exportPreset":"scripts/art/build_zero_v002.py",
        "exportFiles":[{"path":files[k],"sha256":sha(files[k])}
                       for k in ("bodyFbx","fpsFbx","arcFbx","atlasPng")],
        "materialIds":[palette[k]["id"] for k in a["body"]["paletteKeys"]],
        "animationIds":[], "robloxAssetIds":[], "creator":"error302 Studios project study",
        "license":"Review pending", "permissionsVerified":False,
        "budgetsMeasured":{"triangles":{k:a[k]["triangles"] for k in ("body","fpsArms","arc7GripProxy")},
                           "uniqueMaterials":1, "textureBytes":(ROOT/files["atlasPng"]).stat().st_size},
        "reviewEvidence":["docs/evidence/A-02/v002/"+p for p in ("a02_blender.json","verified.json","poses.json")],
        "knownIssues":["Grip proxy only. Hand landmarks do not prove finger clearance.",
                       "Pose studies only. No exported Actions or Studio verification.",
                       "Check stock R15 envelope before considering integration.",
                       "Identity and material approval pending."],
        "lastVerifiedCommit":None
    }


if __name__ == "__main__":
    cli = argparse.ArgumentParser()
    cli.add_argument("--init",action="store_true")
    result = validate()
    if cli.parse_args().init:
        with MANIFEST.open("x",encoding="utf-8",newline="\n") as f:
            json.dump(result,f,indent=2)
            f.write("\n")
    assert read(MANIFEST) == result, "Proposal changed. Compare evidence before revising."
    print("A-02 PROPOSED checks passed",result["budgetsMeasured"])
