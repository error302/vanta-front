"""Check the PROPOSED A-02 revision. --init writes a new manifest only if absent."""
import argparse
import hashlib
import json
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
