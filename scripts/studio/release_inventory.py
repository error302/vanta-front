"""Fingerprint canonical runtime sources without writing to Studio or Git.

Run with --write docs/evidence/LAUNCH-54/runtime.json once per reviewed build.
Use --verify on subsequent runs. Never overwrite a prior evidence file.
"""
import argparse
from collections import Counter
import hashlib
import json
from pathlib import Path
import subprocess
import sys

import sync_studio_mcp as mapping


def git(*args):
    return subprocess.check_output(["git", *args], cwd=mapping.ROOT).decode()


def snapshot():
    root = mapping.ROOT
    tracked = set(git("ls-files", "-z", "--", "src").split("\0"))
    ignored = set(git("ls-files", "-z", "--ignored", "--others", "--exclude-standard", "--", "src").split("\0"))
    changed = set(git("diff", "--name-only", "-z", "HEAD", "--", "src").split("\0"))
    modules = mapping.collect_local(mapping.load_mappings())
    records = {}
    for target, module in sorted(modules.items()):
        name = module["file"].relative_to(root).as_posix()
        state = ("ignored" if name in ignored else "untracked" if name not in tracked
                 else "modified" if name in changed else "tracked")
        records[name] = {
            "studio": target,
            "class": module["class"],
            "sha256": hashlib.sha256(module["text"].encode()).hexdigest(),
            "git": state,
        }
    expected = {p.relative_to(root).as_posix() for p in (root / "src").rglob("*.luau")}
    if expected != set(records) or not records:
        raise ValueError("Missing or duplicate mapping: " + ", ".join(sorted(expected ^ set(records))))
    missing = sorted(name for name in tracked if name.endswith(".luau") and name not in expected)
    if missing:
        raise ValueError("Tracked source missing from disk: " + ", ".join(missing))
    project = json.loads((root / "default.project.json").read_text(encoding="utf-8"))
    # Deliberately exclude Git state. A reviewed staging/commit alone should
    # not invalidate the same source and mapping under another commit.
    identity = {key: [row["studio"], row["class"], row["sha256"]] for key, row in records.items()}
    raw = json.dumps([project, identity], sort_keys=True, separators=(",", ":")).encode()
    return {"runtime": hashlib.sha256(raw).hexdigest(), "scripts": records}


def verify(previous, current):
    before, after = previous["scripts"], current["scripts"]
    for name in sorted(before.keys() | after.keys()):
        if name not in before:
            print("ADDED", name)
        elif name not in after:
            print("REMOVED", name)
        elif any(before[name][key] != after[name][key] for key in ("studio", "class", "sha256")):
            print("CHANGED", name)
    if previous["runtime"] != current["runtime"]:
        print("Runtime or project mapping changed. Recheck the candidate.")
        return 1
    print("Runtime sources and project mapping match the local snapshot.")
    return 0


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    actions = parser.add_mutually_exclusive_group()
    actions.add_argument("--write", type=Path)
    actions.add_argument("--verify", type=Path)
    options = parser.parse_args()
    current = snapshot()
    scripts = current["scripts"]
    print(current["runtime"], len(scripts), dict(Counter(r["git"] for r in scripts.values())))
    if options.write:
        with options.write.open("x", encoding="utf-8", newline="\n") as out:
            json.dump(current, out, indent=2, sort_keys=True)
            out.write("\n")
    elif options.verify:
        return verify(json.loads(options.verify.read_text(encoding="utf-8")), current)
    return 0


if __name__ == "__main__":
    sys.exit(main())
