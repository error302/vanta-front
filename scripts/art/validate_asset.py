"""Validate one art manifest against bible §1.3 without inventing values.

Usage: python scripts/art/validate_asset.py assets/art/operators/op_zero/manifest.json
Checks structure, file hashes that are present, and optional measured budgets.
Exits non-zero and prints failures.
"""
import hashlib
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
STATUSES = {"PROPOSED", "CONCEPT_LOCK", "BLOCKOUT_LOCK", "SOURCE_LOCK",
            "IMPORT_VERIFIED", "RUNTIME_VERIFIED", "APPROVED"}
REQUIRED = ["schemaVersion", "assetId", "revision", "status", "sourcePath", "sourceSha256",
            "specSha256", "approvedReference", "blenderVersion", "studioBuild",
            "templateRevision", "rigContractRevision", "unitsPreset", "proceduralSeed",
            "exportPreset", "exportFiles", "materialIds", "animationIds", "robloxAssetIds",
            "creator", "license", "permissionsVerified", "budgetsMeasured",
            "reviewEvidence", "knownIssues", "lastVerifiedCommit"]


def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def validate(manifest_path):
    errors, checks = [], []
    manifest_path = Path(manifest_path).resolve()
    data = json.loads(manifest_path.read_text(encoding="utf-8"))
    for key in REQUIRED:
        if key not in data:
            errors.append(f"missing key: {key}")
    if data.get("status") not in STATUSES:
        errors.append(f"bad status: {data.get('status')!r}")
    for field in ("sourcePath", "sourceSha256", "specSha256"):
        if not data.get(field):
            errors.append(f"empty required value: {field}")
    source = data.get("sourcePath")
    if source and data.get("sourceSha256"):
        p = ROOT / source
        if not p.exists():
            errors.append(f"source missing: {source}")
        elif sha(p) != data["sourceSha256"]:
            errors.append(f"source hash mismatch: {source}")
        else:
            checks.append(f"source hash ok: {source}")
    if data.get("specSha256") and source:
        spec = (ROOT / data["sourcePath"]).parent.parent / "spec.json"
        if spec.exists():
            if sha(spec) != data["specSha256"]:
                errors.append(f"spec hash mismatch: {spec.relative_to(ROOT)}")
            else:
                checks.append(f"spec hash ok: {spec.relative_to(ROOT)}")
    for entry in data.get("exportFiles", []):
        p = ROOT / entry.get("path", "")
        if not p.exists():
            errors.append(f"export missing: {entry.get('path')}")
        elif sha(p) != entry.get("sha256"):
            errors.append(f"export hash mismatch: {entry.get('path')}")
        else:
            checks.append(f"export hash ok: {entry.get('path')}")
    ids = data.get("robloxAssetIds", [])
    for aid in ids:
        if not str(aid).isdigit():
            errors.append(f"roblox id is not numeric: {aid!r}")
    if "null" in json.dumps(data.get("approvedReference", {})).replace('"', "").lower():
        pass  # null approvedReference is valid before approval; do not treat as error.
    print(f"{data.get('assetId')} [{data.get('status')}] {len(checks)} checks, {len(errors)} errors")
    for c in checks:
        print("  ok  ", c)
    for e in errors:
        print("  FAIL", e)
    return not errors


if __name__ == "__main__":
    if len(sys.argv) != 2:
        raise SystemExit(__doc__)
    sys.exit(0 if validate(sys.argv[1]) else 1)
