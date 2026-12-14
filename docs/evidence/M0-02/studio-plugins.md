# M0-02 — Studio plugins & clean-place readiness (evidence)

- Track: Roblox Studio plugins / clean-place readiness (subagent, read-only Studio)
- Date: Mon Dec 14, 2026 (local install timestamps 11:45 PM)
- Repo baseline: branch `main` @ `2b3c406` (`docs: M0-01 record environment and MCP baseline`)
- Studio was **not** restarted, **not** saved, **not** published, and **no** Play was started. No instances were edited. The open place was left exactly as found.

## 1. Downloads verified before install

Temp folder: `C:\Users\user\AppData\Local\Temp\opencode\M0-02-plugins`

| File | Source URL | Size (bytes) | SHA-256 (downloaded) | Expected | Verdict |
|---|---|---:|---|---|---|
| `Rojo.rbxm` | `https://github.com/rojo-rbx/rojo/releases/download/v7.7.1/Rojo.rbxm` | 577591 | `50a8d83db87deab4d65fd6100eb74396de232355b1ae89c641035d02c49db6f4` | `50a8d83db87deab4d65fd6100eb74396de232355b1ae89c641035d02c49db6f4` | MATCH |
| `Luau.rbxm` | `https://github.com/JohnnyMorganz/luau-lsp/releases/download/1.71.0/Luau.rbxm` | 19101 | `3b8d57213ff9eb5e9c9332a237c7156bec76873eeccf645b812798a10ce480e8` | `3b8d57213ff9eb5e9c9332a237c7156bec76873eeccf645b812798a10ce480e8` | MATCH |

Hashes computed with PowerShell `Get-FileHash -Algorithm SHA256` on the temp downloads **before** any copy. No mismatch; install proceeded.

## 2. Install into Roblox Plugins folder

Plugins folder: `%LOCALAPPDATA%\Roblox\Plugins` = `C:\Users\user\AppData\Local\Roblox\Plugins`

Before install the folder contained only `MCPPlugin.rbxmx` (5418044 bytes,
SHA-256 `c2c184da5386e4432b4567c2c8eff404276f670aaeca8d3c2af3dd7d190e7c83` — see note below).

Both plugins were absent, so they were copied (temp → Plugins). `MCPPlugin.rbxmx` was **not** overwritten.

| Installed file | Path | Size (bytes) | SHA-256 (installed) | Matches temp download & expected? |
|---|---|---:|---|---|
| `Rojo.rbxm` | `C:\Users\user\AppData\Local\Roblox\Plugins\Rojo.rbxm` | 577591 | `50a8d83db87deab4d65fd6100eb74396de232355b1ae89c641035d02c49db6f4` | YES |
| `Luau.rbxm` | `C:\Users\user\AppData\Local\Roblox\Plugins\Luau.rbxm` | 19101 | `3b8d57213ff9eb5e9c9332a237c7156bec76873eeccf645b812798a10ce480e8` | YES |
| `MCPPlugin.rbxmx` (pre-existing, untouched) | `C:\Users\user\AppData\Local\Roblox\Plugins\MCPPlugin.rbxmx` | 5418044 | `c2c184da5386e4432b4567c2c8eff404276f670aaeca8d3c2af3dd7d190e7c83`* | unchanged (same hash before/after; LastWriteTime still 9/16/2026 12:30:32 PM) |

\* Full MCPPlugin hash as printed by `Get-FileHash`:
`C2C184DA5386E4432B4567C2C8EFF404276F670AAECA8D3C2AF3DD7D190E7C83`
(identical before and after the copy — recorded to prove it was not modified).

> **Restart required:** Studio loads `.rbxm` plugins at startup. The running Studio instance will **not** see Rojo/Luau until it is restarted. Restart was deliberately **not** performed here (would risk the unsaved-state prompt on the open place). Plugin-list verification inside Studio is therefore **pending restart** — see §4.

## 3. Studio MCP state (read-only checks only)

Called in order: `list_roblox_studios` → `get_studio_state` → `list_plugin_actions` → `list_plugin_guis` → one read-only `execute_luau` (Edit DataModel, string return only, no mutation).

- **`list_roblox_studios`:** one instance —
  - `id`: `a7a004a8-bd32-49cf-a3da-56498ad000f4`
  - `name`: `vanta front (placeId: 85291622942077)`
- **`get_studio_state`:** `Current Studio Mode: Edit`; `Available DataModels: Edit`; `Focused DataModel: Edit`; `Server memory usage: 413MB`. (No Play session; nothing was started/stopped.)
- **Read-only Luau identity check:** `game.Name = Place1`, `game.PlaceId = 85291622942077`, `game.GameId (universeId) = 10787650062`.
  - Reconciliation: the MCP display name `vanta front` is the cloud experience name; the open place's internal name is `Place1` with a real PlaceId, i.e. a cloud-associated place, not a purely local unsaved file. It was treated as untouchable regardless: no save/edit/publish/close was attempted.
- **`list_plugin_actions` (baseline, pre-restart):** built-in Feature/Asset toggles only (e.g. Explorer, Output, Command Bar). **No Rojo or Luau rows** — expected, since the files were just copied and Studio has not restarted.
- **`list_plugin_guis` (baseline, pre-restart):** only built-ins — `DeviceSimulatorToolbar`, `ExplorerPlugin`, `Footer`, `Ribbon` (x2). **No Rojo/Luau GUI** — same expected pre-restart result.

## 4. Plugin-list verification result

- **File-level verification: PASS** — both `.rbxm` files present in `%LOCALAPPDATA%\Roblox\Plugins` with byte sizes and SHA-256 hashes identical to the verified GitHub release assets.
- **In-Studio verification: NOT YET POSSIBLE** — requires a Studio restart (owner-initiated, after the open place's save state is dealt with). After restart, re-run `list_plugin_actions` / `list_plugin_guis` and look for the Rojo toolbar button and Luau plugin entry; also confirm the Rojo plugin shows `Not connected` in a place with no `.project.json` sync (expected until Rojo project track lands).

## 5. Clean private VANTA dev place — safest next step (investigated, not executed)

Current repo facts (read-only check): **no** `*.rbxl` / `*.rbxlx` / `*.project.json` exists in the repo yet, and `.gitignore` does not yet mention place files. No empty local place file was created here — hand-authoring a binary `.rbxl` is not safe/recommended; let Studio (template) or Rojo (build) produce it.

MCP tool constraints that shape the safe path (from tool descriptions):
- `list_place` only works from the Studio **start page**; a place must be closed first.
- `close_place` on a place with unsaved changes raises Studio's save prompt (waits up to 60 s). Team Create places keep changes; others prompt. **Never close unattended.**
- `open_place` with a **template** `place_id` (from `list_place` source `templates`) opens a **new unpublished** place — it does not touch the existing cloud place.
- `open_place` with a local `file_path` opens that `.rbxl`/`.rbxlx`; a file already open in another Studio opens read-only.

**Recommended owner-present sequence (later, not now):**
1. Owner decides the fate of the open `Place1` (save a copy / publish intentionally / explicitly discard). Do not let an agent dismiss the save prompt.
2. Restart Studio → Rojo + Luau plugins load. Verify via `list_plugin_actions`/`list_plugin_guis`.
3. From the start page, open the **Blank/Baseplate template** as a new unpublished place, then **Save As** to a NEW local path (suggested: `places\VANTA-DEV.rbxl` in the repo — never overwrite an existing file). Keep it private/unpublished until Rojo sync is configured.
4. Alternative once the Rojo track lands: drive the place from `.project.json` (`rojo build` / `rojo serve`) with the built `.rbxl` as a disposable artifact; decide with the owner whether `.rbxl` output is committed or gitignored.
5. Only then connect the Rojo plugin in Studio and confirm sync on a trivial test change before adding game systems.

## 6. Exact next Studio operation

> With the owner present: resolve the open `Place1` save prompt (save/copy or discard, owner's choice), **restart Roblox Studio**, reopen (or newly create via template → Save As `places\VANTA-DEV.rbxl`), then re-run MCP `list_roblox_studios` + `list_plugin_actions` + `list_plugin_guis` to confirm Rojo and Luau appear. Do not restart unattended while unsaved work is open.

## 7. Blockers

- **Restart blocked (by design):** new plugins cannot load until Studio restarts; restart risks losing/prompting on the open place, so it needs the owner.
- **Place1 disposition needs owner decision** before any close/start-page operation.
- **No Rojo project / local place file yet** — owned by the Rojo track; clean-place creation waits on that (or on the template Save-As path above).

## 8. Actions NOT taken

No Studio restart, no save, no publish, no Play/Stop, no instance edits, no `close_place`/`open_place`, no overwrite of `MCPPlugin.rbxmx`, no edits to shared living docs or Rojo/Blender files. Only this evidence file was written by this track.
