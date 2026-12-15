# M0-04 evidence — shared config, remote registry, feature flags, lint/CI

Date: 2026-12-15
Ticket: M0-04 Shared config, stable ID/remote registry, feature flags, basic CI/lint if supported
Status: DONE for this slice (remote CI execution NOT RUN because nothing is pushed; M0-02 live plugin sync remains separate)

Note on MCP: the owner confirmed Roblox MCP was already configured. No MCP reconfiguration was performed. At one check no Studio process was running; a disposable Studio instance was later launched only for verification and closed afterward.

## Files created / changed

- `src/shared/Config/FeatureFlags.luau` — six launch flags, all default `false`: `CombatEnabled`, `MatchmakingEnabled`, `GridshiftEnabled`, `StoreEnabled`, `RankedEnabled`, `ExtractionEnabled`. Validated `new(overrides)`, immutable `With`, `IsEnabled`, `IsFeatureName`, deterministic `Names`.
- `src/shared/Config/Ids.luau` — stable IDs: project key `vf`, config version `1`, remote registry version `1`, DevDiagnostics service name.
- `src/shared/Net/RemoteRegistry.luau` — pure versioned remote-contract registry (describes remotes only; creates no RemoteInstances):
  - definition fields `Id`, `Name`, `Direction`, `ClassName`, `SchemaVersion`, optional `Feature`
  - validation for ID/name patterns, direction/class enums, positive integer schema version, known feature
  - duplicate ID/name rejection
  - clone-returning `GetById` / `GetByName` / sorted `List`, `Count`, `Version`
  - default registry is empty (no fake remotes)
- `tests/config.spec.luau` — Lune tests for the above.
- `src/server/Main.server.luau` — now loads FeatureFlags/Ids/RemoteRegistry, registers DevDiagnostics by stable ID, prints a DEV_ONLY features/remotes line.
- `src/client/Boot.client.luau` — loads shared FeatureFlags and prints `combat=false` (diagnostic only; clients never decide flags).
- `selene.toml` — `std = "roblox"`, `[lints]` undefined_variable deny; unused/shadowing/incorrect-std/deprecated warn; global_usage allow.
- `stylua.toml` — column width 120, Unix line endings, tabs/width 4, `AutoPreferDouble` quotes, always call parentheses, never collapse statements.
- `.github/workflows/ci.yml` — pinned setup-rokit (`CompeyDev/setup-rokit@v0.2.1`, Rokit `v1.2.0`) running version prints, Lune tests, StyLua check, Selene, pure luau-lsp analyze, and Rojo build. Remote execution NOT RUN (repository not pushed).

## Actual checks (final results)

| Check | Result |
|---|---|
| `lune run tests/bootstrap.spec.luau` | PASS — 22 checks |
| `lune run tests/config.spec.luau` | PASS — 32 checks |
| `stylua src tests` then `stylua --check src tests` | PASS (exit 0) |
| `selene validate-config` | PASS |
| `selene src tests` | PASS — 0 errors, 0 warnings, 0 parse errors |
| `luau-lsp analyze --platform=standard` (Kernel, FeatureFlags, Ids, RemoteRegistry, both specs) | PASS (exit 0) |
| `rojo build default.project.json --output %TEMP%\vanta-m004-verify.rbxl` | PASS (exit 0) |

Failures found and fixed during the run (evidence of real execution):

- StyLua rejected `quote_style = "Auto"`; corrected to `AutoPreferDouble`.
- Selene warned on unused `self` in `RemoteRegistry.Version`; renamed to `_self`.
- luau-lsp strict mode rejected closed-table indexing in FeatureFlags; restructured through typed map locals.
- Luau ambiguous-syntax error on a statement beginning `(copy :: any)[name]`; restructured through a local.

## Studio runtime verification (disposable instance, existing MCP)

Rojo-built place opened in a disposable Studio `0.750.0.7502041` instance. Hierarchy verified:

- `ReplicatedStorage.shared.Config.FeatureFlags` — ModuleScript
- `ReplicatedStorage.shared.Config.Ids` — ModuleScript
- `ReplicatedStorage.shared.Net.RemoteRegistry` — ModuleScript

Play test (server log history filtered to VANTA/DEV_ONLY lines, plus live probes):

```text
[DEV_ONLY] VANTA_FRONT server bootstrap started
[DEV_ONLY] features combat=false matchmaking=false gridshift=false store=false ranked=false extraction=false remotes=0 registryVersion=1
[VANTA_FRONT] server running (services: DevDiagnostics)
PROBE combat=false remotes=0 version=1
CLIENT_PROBE combat=false
```

Play stopped cleanly back to Edit. The disposable place was saved back only to its temp validation file, closed, and that Studio process exited.

## Acceptance result

| Criterion | Result |
|---|---|
| Shared config exists and is typed/pure | PASS |
| Stable ID / remote registry exists | PASS (empty default registry, versioned contracts, validated) |
| Feature flags present and default off | PASS (all six false in code and Studio runtime) |
| Basic lint configured and passing | PASS (Selene + StyLua + pure luau-lsp analyze) |
| Basic CI file present | PASS as file; remote run NOT RUN (not pushed) |
| No remotes/gameplay faked | PASS (registry describes contracts only; no RemoteInstances created) |

## Limitations / next

- Full Roblox-global `luau-lsp analyze` over server/client bootstraps still needs Roblox API definition files for the CLI; pure shared modules analyze cleanly and Studio runtime passes.
- RemoteRegistry feature list mirrors FeatureFlags.Names with a Lune test guard against drift; consolidate only if a dual Lune/Roblox require strategy is adopted.
- Next ticket: M1-01 (graybox training scene + R15 rig + spawn). M0-02 live Rojo plugin sync in the owner's main Studio remains the open verification item.
