#!/usr/bin/env python3
"""Sync VANTA FRONT sources between this repo and Roblox Studio over the Studio MCP stdio server.

The Studio MCP server is launched from %LOCALAPPDATA%\\Roblox\\mcp.bat (stdio JSON-RPC).
This tool maps `default.project.json` to Studio dot paths, reads every mapped script,
and reports (or, with --apply, writes) the differences.

Safety:
- Dry run by default; nothing is written without --apply.
- Existing Studio source is backed up before it is overwritten.
- It never saves or publishes the place. Saving stays an explicit Studio/owner action.
- Studio-only scripts are never deleted.

Usage:
  python scripts/studio/sync_studio_mcp.py                 # report drift
  python scripts/studio/sync_studio_mcp.py --apply         # write repo -> Studio
  python scripts/studio/sync_studio_mcp.py --only src/client/menu --apply
  python scripts/studio/sync_studio_mcp.py --json
"""

from __future__ import annotations

import argparse
import json
import os
import re
import subprocess
import sys
import tempfile
import threading
import time
from datetime import datetime
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
MCP_BAT = Path(os.environ.get("LOCALAPPDATA", "")) / "Roblox" / "mcp.bat"
LINE_PREFIX = re.compile(r"^\s*\d+\u2192", re.MULTILINE)
MCP_TIMEOUT = 120.0


def normalize(text: str) -> str:
    return text.replace("\r\n", "\n").replace("\r", "\n")


def strip_read_prefix(text: str) -> str:
    return normalize(LINE_PREFIX.sub("", text))


class McpError(RuntimeError):
    pass


class StudioMcp:
    """Minimal MCP stdio client for the Roblox Studio server."""

    def __init__(self, command: Path) -> None:
        if not command.exists():
            raise McpError(f"MCP launcher not found: {command}")
        self.proc = subprocess.Popen(
            ["cmd.exe", "/c", str(command)],
            stdin=subprocess.PIPE,
            stdout=subprocess.PIPE,
            stderr=subprocess.DEVNULL,
            text=True,
            encoding="utf-8",
            bufsize=1,
        )
        self._next_id = 0
        self._pending: dict[int, dict] = {}
        self._lock = threading.Lock()
        self._reader = threading.Thread(target=self._read_loop, daemon=True)
        self._reader.start()
        self.request(
            "initialize",
            {
                "protocolVersion": "2025-06-18",
                "capabilities": {},
                "clientInfo": {"name": "vanta-studio-sync", "version": "1.0"},
            },
        )
        self._notify("notifications/initialized", {})

    def _read_loop(self) -> None:
        assert self.proc.stdout is not None
        for line in iter(self.proc.stdout.readline, ""):
            line = line.strip()
            if not line:
                continue
            try:
                message = json.loads(line)
            except json.JSONDecodeError:
                continue
            message_id = message.get("id")
            if message_id is None:
                continue
            with self._lock:
                self._pending[message_id] = message

    def _send(self, payload: dict) -> None:
        assert self.proc.stdin is not None
        self.proc.stdin.write(json.dumps(payload) + "\n")
        self.proc.stdin.flush()

    def _notify(self, method: str, params: dict) -> None:
        self._send({"jsonrpc": "2.0", "method": method, "params": params})

    def request(self, method: str, params: dict, timeout: float = MCP_TIMEOUT) -> dict:
        with self._lock:
            self._next_id += 1
            request_id = self._next_id
        self._send({"jsonrpc": "2.0", "id": request_id, "method": method, "params": params})
        deadline = time.time() + timeout
        while time.time() < deadline:
            with self._lock:
                message = self._pending.pop(request_id, None)
            if message is not None:
                if "error" in message:
                    raise McpError(str(message["error"]))
                return message.get("result", {})
            time.sleep(0.05)
        raise McpError(f"Timed out waiting for {method}")

    def call(self, name: str, arguments: dict, timeout: float = MCP_TIMEOUT):
        result = self.request(
            "tools/call", {"name": name, "arguments": arguments}, timeout=timeout
        )
        if result.get("isError"):
            content = result.get("content") or []
            text = " ".join(c.get("text", "") for c in content if isinstance(c, dict))
            raise McpError(f"{name} failed: {text[:800]}")
        content = result.get("content") or []
        texts = [c.get("text", "") for c in content if isinstance(c, dict) and c.get("type") == "text"]
        return "\n".join(texts)

    def close(self) -> None:
        try:
            subprocess.run(
                ["taskkill", "/F", "/T", "/PID", str(self.proc.pid)],
                capture_output=True,
                timeout=10,
            )
        except Exception:
            self.proc.kill()


def load_mappings() -> list[tuple[Path, str]]:
    project = json.loads((ROOT / "default.project.json").read_text(encoding="utf-8"))
    mappings: list[tuple[Path, str]] = []

    def walk(node: dict, studio_parts: list[str]) -> None:
        path = node.get("$path")
        if path:
            mappings.append((ROOT / path, "game." + ".".join(studio_parts)))
        for key, child in node.items():
            if key.startswith("$") or not isinstance(child, dict):
                continue
            walk(child, studio_parts + [key])

    walk(project["tree"], [])
    return mappings


def script_identity(file: Path) -> tuple[str, str] | None:
    name = file.name
    if name.endswith(".client.luau"):
        return name[: -len(".client.luau")], "LocalScript"
    if name.endswith(".server.luau"):
        return name[: -len(".server.luau")], "Script"
    if name.endswith(".luau"):
        return name[: -len(".luau")], "ModuleScript"
    return None


def collect_local(mappings: list[tuple[Path, str]]) -> dict[str, dict]:
    found: dict[str, dict] = {}
    for base, studio_base in mappings:
        if not base.exists():
            continue
        for file in sorted(base.rglob("*.luau")):
            identity = script_identity(file)
            if identity is None:
                continue
            name, class_name = identity
            relative = file.relative_to(base)
            folders = list(relative.parts[:-1])
            studio_path = ".".join([studio_base, *folders, name])
            found[studio_path] = {
                "file": file,
                "class": class_name,
                "text": normalize(file.read_text(encoding="utf-8")),
            }
    return found


def pick_studio(mcp: StudioMcp, place_id: int | None) -> str:
    studios = json.loads(mcp.call("list_roblox_studios", {}))
    entries = studios.get("studios", studios if isinstance(studios, list) else [])
    if place_id is not None:
        entries = [s for s in entries if s.get("placeId") == place_id]
    if not entries:
        raise McpError("No connected Studio instance found (is the Roblox Studio MCP server connected?)")
    if len(entries) > 1:
        names = ", ".join(f"{s.get('name')} ({s.get('id')})" for s in entries)
        raise McpError(f"Multiple Studio instances connected; pass --studio-id. {names}")
    return entries[0]["id"]


def try_edit(mcp: StudioMcp, studio_id: str, path: str, class_name: str | None, old: str, new: str) -> None:
    variants = [old]
    if old.endswith("\n"):
        variants.append(old.rstrip("\n"))
    else:
        variants.append(old + "\n")
    last_error: Exception | None = None
    for variant in variants:
        arguments = {
            "studio_id": studio_id,
            "file_path": path,
            "datamodel_type": "Edit",
            "edits": [{"old_string": variant, "new_string": new}],
        }
        if class_name:
            arguments["className"] = class_name
        try:
            mcp.call("multi_edit", arguments)
            return
        except McpError as error:
            last_error = error
            if "old_string" not in str(error) and "match" not in str(error).lower():
                raise
    assert last_error is not None
    raise last_error


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--apply", action="store_true", help="write differences into Studio")
    parser.add_argument("--only", action="append", default=[], help="limit to a local path prefix")
    parser.add_argument("--studio-id", default=None)
    parser.add_argument("--place-id", type=int, default=None)
    parser.add_argument("--backup-dir", default=None)
    parser.add_argument("--json", action="store_true")
    args = parser.parse_args()

    mappings = load_mappings()
    local = collect_local(mappings)
    if args.only:
        prefixes = [str((ROOT / p).resolve()) for p in args.only]
        local = {
            k: v for k, v in local.items() if any(str(v["file"].resolve()).startswith(p) for p in prefixes)
        }

    mcp = StudioMcp(MCP_BAT)
    try:
        studio_id = args.studio_id or pick_studio(mcp, args.place_id)
        timestamp = datetime.now().strftime("%Y%m%d-%H%M%S")
        backup_root = (
            Path(args.backup_dir)
            if args.backup_dir
            else Path(tempfile.gettempdir()) / "opencode" / "studio-sync-backup" / timestamp
        )
        report = []
        for path, entry in sorted(local.items()):
            status = "same"
            detail = ""
            try:
                current = strip_read_prefix(mcp.call("script_read", {
                    "studio_id": studio_id,
                    "target_file": path,
                    "datamodel_type": "Edit",
                }))
            except McpError as error:
                if "not found" in str(error).lower():
                    current = None
                else:
                    report.append({"path": path, "status": "error", "detail": str(error)[:400]})
                    continue
            if current is None:
                status = "missing-in-studio"
                if args.apply:
                    try_edit(mcp, studio_id, path, entry["class"], "", entry["text"])
                    status = "created"
            elif current == entry["text"]:
                status = "same"
            else:
                status = "differs"
                if args.apply:
                    backup = backup_root / (path.replace(".", "/") + ".luau")
                    backup.parent.mkdir(parents=True, exist_ok=True)
                    backup.write_text(current, encoding="utf-8")
                    try_edit(mcp, studio_id, path, None, current, entry["text"])
                    status = "updated"
                    detail = f"backup={backup}"
            report.append({"path": path, "status": status, "detail": detail})

        counts: dict[str, int] = {}
        for row in report:
            counts[row["status"]] = counts.get(row["status"], 0) + 1
        if args.json:
            print(json.dumps({"studioId": studio_id, "applied": args.apply, "counts": counts, "scripts": report}, indent=1))
        else:
            print(f"Studio {studio_id} - {'APPLIED' if args.apply else 'DRY RUN'} - {len(report)} mapped scripts")
            for row in report:
                if row["status"] != "same":
                    print(f"  {row['status']:<16} {row['path']} {row['detail']}")
            print("  " + ", ".join(f"{k}={v}" for k, v in sorted(counts.items())))
            if not args.apply and counts.get("differs"):
                print("Re-run with --apply to write the repo versions into Studio (the place is not saved).")
        return 0 if not counts.get("error") else 1
    finally:
        mcp.close()


if __name__ == "__main__":
    sys.exit(main())
