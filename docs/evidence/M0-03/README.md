# M0-03 evidence — typed bootstrap, module hierarchy, dev test harness

Date: 2026-12-14
Ticket: M0-03 Typed bootstrap, module hierarchy, dev test harness; clean startup/shutdown
Status: DONE for this slice (M0-02 live plugin-sync verification remains READY FOR REVIEW separately)

## Files created

- `src/shared/Kernel.luau` — pure typed lifecycle kernel (no Roblox API dependencies):
  - ordered `Register` / `Get` / `Has` / `Names`
  - `Init` in registration order, `Start` in registration order, `Stop` in reverse order
  - Start-failure rollback of already-started services
  - Stop continues cleanup even if a Stop callback errors
  - explicit states: `new`, `initialized`, `running`, `stopped`, `failed`
- `src/server/Main.server.luau` — server bootstrap; registers one explicitly marked `DEV_ONLY` diagnostics service, runs Init/Start, wires `game:BindToClose` to `Stop`, prints a server-running line.
- `src/client/Boot.client.luau` — DEV_ONLY client boot marker proving the StarterPlayerScripts script root runs once per client session.
- `tests/bootstrap.spec.luau` — Lune-runnable assertions for the kernel.

Removed the now-unneeded `.gitkeep` files from `src/shared`, `src/server`, and `src/client`. `src/ui/.gitkeep` remains (no UI in this ticket).

## Automated checks (actual results)

| Check | Command | Result |
|---|---|---|
| Lune unit tests | `lune run tests/bootstrap.spec.luau` | PASS — `bootstrap.spec.luau: 22 checks passed` |
| Formatter | `stylua --check src tests` | PASS (exit 0) |
| Pure type/lint analysis | `luau-lsp analyze --platform=standard src/shared/Kernel.luau tests/bootstrap.spec.luau` | PASS (exit 0) after fixing strict-typing issues found by the tool |
| Rojo build | `rojo build default.project.json --output %TEMP%\...\VANTA_FRONT_M003.rbxl` | PASS (exit 0) |
| Rojo XML build | `rojo build ... .rbxlx` | PASS; contains `Kernel` ModuleScript, `Main` Script, `Boot` LocalScript |

Full `luau-lsp analyze` over `src` with a Rojo sourcemap currently reports unknown Roblox globals (`game`, `warn`) because the CLI was not provided Roblox API definition files. That is a lint-configuration gap for M0-04, not a runtime failure: the same bootstrap code ran correctly in Studio below. The pure Kernel/test analysis passes.

## Studio runtime verification (disposable instance)

A separate disposable Roblox Studio instance (`0.750.0.7502041`) was launched and the Rojo-built validation place opened there. The owner's main cloud Studio instance was not modified.

Hierarchy verified through MCP:

- `ReplicatedStorage.shared.Kernel` — `ModuleScript`
- `ServerScriptService.server.Main` — `Script`
- `StarterPlayer.StarterPlayerScripts.client.Boot` — `LocalScript`

Play test via MCP:

- `start_stop_play(true)` → `Game Started`; state Play with Client + Server DataModels.
- Console output included:

```text
[DEV_ONLY] VANTA_FRONT server bootstrap started
[VANTA_FRONT] server running (services: DevDiagnostics)
[DEV_ONLY] VANTA_FRONT client bootstrap loaded
```

- `start_stop_play(false)` → clean return to Edit mode.
- Console also emitted three `ContentId: rbxassetid://203785492 failed due to: Asset type does not match requested type` lines. These are default-place content warnings unrelated to the bootstrap scripts (no script errors).
- The disposable place was saved back only to its temporary validation `.rbxl`, closed, and that Studio process was exited. Main Studio remained running.

Shutdown coverage: `Kernel.Stop` ordering/error behavior is unit-tested in Lune (including rollback and continue-on-error), and the server bootstrap wires `BindToClose -> Stop`. Studio Play-stop returned cleanly to Edit. A dedicated BindToClose firing test in a published/private server was not run.

## Acceptance result

| Criterion | Result |
|---|---|
| Typed bootstrap exists and is versioned | PASS (`--!strict` Kernel + bootstraps) |
| Module hierarchy separates shared/server/client | PASS (Rojo mapping + hierarchy inspection) |
| Dev test harness runs | PASS (Lune, 22 checks) |
| Clean startup | PASS (Studio Play console) |
| Clean shutdown | PASS for lifecycle logic (Lune Stop/rollback tests; Play stop clean). BindToClose path wired, not separately fired in a live server |
| No gameplay/remotes/UI faked | PASS (DEV_ONLY diagnostics/prints only) |

## Limitations / next

- Live `rojo serve` plugin sync in the owner's main Studio instance is still NOT RUN (M0-02 READY FOR REVIEW).
- Full Roblox-global `luau-lsp analyze` needs API definitions/lint config — planned in M0-04 (`selene.toml`/`stylua.toml`, shared config, remote registry, feature flags, CI/lint).
- Next ticket: M0-04.
