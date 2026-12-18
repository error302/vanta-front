"""Validate the existing ZERO study. --init creates a missing manifest once."""
import argparse
import csv
import hashlib
import json
import struct
from pathlib import Path

root = Path(__file__).resolve().parents[1]
folder = root / "assets/art/operators/op_zero"
manifest = folder / "manifest.json"


def sha(path):
    return hashlib.sha256((root / path).read_bytes()).hexdigest()


def read(path):
    return json.loads((root / path).read_text(encoding="utf-8"))


def inventory():
    spec = read(folder / "spec.json")
    assert spec["assetId"] == "op_zero" and spec["sharedHitVolumes"]
    assert not spec["cosmeticCollision"] and spec["gameplayRig"] == "R15"
    source = "assets/blender/CyberDistrict.blend"
    export = "assets/exports/CyberZero.glb"
    blender = read("docs/evidence/A-00-B/blender.json")
    assert blender["source_sha256"] == sha(source), "Refresh the read-only Blender inventory"
    with (root / "docs/ASSET_REGISTER.csv").open(encoding="utf-8-sig") as f:
        row, = [r for r in csv.DictReader(f) if r["asset_id"] == "op_zero_cyber"]
    assert row["source_hash"].lower() == sha(source)
    assert row["export_path"] == export and row["source_path"] == source
    assert row["roblox_asset_id"].isdigit()
    data = (root / export).read_bytes()
    length, = struct.unpack_from("<I", data, 12)
    glb = json.loads(data[20:20+length])
    assert not glb.get("skins") and not glb.get("animations"), "Review new rig contract"
    names = {n["name"] for n in glb["nodes"]}
    assert names == {b["name"] for b in blender["armatures"]["ZERO"]}
    assert len(names) == len(glb["nodes"]) == 15
    triangles = sum(blender["meshes"][name]["triangles"] for name in names)
    texture_bytes = sum(glb["bufferViews"][i["bufferView"]]["byteLength"] for i in glb["images"])
    return {
        "schemaVersion": 1, "assetId": spec["assetId"], "revision": 1, "status": "PROPOSED",
        "sourcePath": source, "sourceSha256": sha(source),
        "specSha256": sha(folder / "spec.json"),
        "approvedReference": {"path": None, "sha256": None, "approvalDate": None},
        "directionReferenceSha256": sha(spec["directionReference"]),
        "blenderVersion": blender["blender"], "studioBuild": None,
        "templateRevision": None, "rigContractRevision": None,
        "unitsPreset": "Study in studs, 0.28 export scale, Y up, -Z forward",
        "proceduralSeed": None,
        "exportPreset": "assets/blender/cyber.py",
        "exportFiles": [{"path": export, "sha256": sha(export)}],
        "materialIds": [row[0] for row in read("assets/exports/Cyber.json")["palette"]],
        "animationIds": [], "robloxAssetIds": [row["roblox_asset_id"]],
        "creator": row["creator"], "license": row["license"], "permissionsVerified": False,
        "budgetsMeasured": {"triangles": triangles, "uniqueMaterials": len(glb["materials"]),
                            "textureBytes": texture_bytes},
        "reviewEvidence": ["docs/evidence/A-00-B", "docs/evidence/M1-04-E/Live.jpg"],
        "knownIssues": ["Final identity unresolved", "Rigid preview, no exported skin or Actions",
                        "Above proposed body budget", "Fitting and runtime pivots differ"],
        "lastVerifiedCommit": "cd121e7a97eae0d1c5f73ff776d9b264e264cc8e",
    }


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--init", action="store_true")
    expected = inventory()
    if parser.parse_args().init:
        with manifest.open("x", encoding="utf-8", newline="\n") as f:
            json.dump(expected, f, indent=2)
            f.write("\n")
    assert read(manifest) == expected, "ZERO study changed. Review before revising manifest."
    print("ZERO manifest verified", expected["budgetsMeasured"])
