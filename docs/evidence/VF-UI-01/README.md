# VF-UI-01 visual presentation

Status READY FOR REVIEW. The branch is `main` at `6dd33b9` with pre-existing local changes and this pass. Studio version 0.751.0.7511598. Source is mapped from `default.project.json`. The Studio checks used an isolated local Dead Harbor copy. Production place 85291622942077 was not edited.

## Scope

PLAY lists the existing Harbor Relay, Team Deathmatch and Practice modes with their availability, plus planned Domination and Gridshift. LOADOUT lists the six masterplan families, marks ARC-7 available and Spark preview, and adds no weapons. On narrow screens the loadout preview gives the text more space and Settings stacks steppers below their labels. The controller reference reads the existing action bindings.

The TDM HUD shows team scores against the actual match limit, clock, phase, and personal scorestreak progress. A confirmed elimination contributes 100 points to the visual progress bar. The 300, 550 and 850 milestones are display-only during this pass. The killcam card reconstructs the confirmed final shot as a short annotated trace. It uses a targeted server event for attacker display name and distance, stays clear of device cutouts, and can be dismissed or times out. It does not play recorded camera footage. Touch buttons reserve the left header for the map and the lower corners for Roblox movement and jump. Hybrid devices switch the custom HUD by preferred input.

## Observed checks

| Check | Result |
|---|---|
| Desktop Studio solo Play | PLAY opened with the Harbor and Practice deployment controls. Activated all seven lobby destinations with Studio mouse input and scrolled to the six-family catalog. Deployed via the PLAY button. V entered first person, W moved 2.98 studs and F2 returned to the lobby with the cursor released. |
| Samsung Galaxy S22 Ultra Device Simulator | Landscape viewport 677 × 338 in the client. A fresh Play session under the profile loaded the custom touch controls alongside the Roblox movement stick and jump. Deployed to Harbor through the existing menu request. Screenshot inspection showed clear sightline, minimap, vitals, ammo, aim and fire controls. |
| Simulated match UI on the S22 profile | Client fixture showed 18–13, a running clock, 400 streak points, completed 300 milestone and partial 550 progress. No visible custom touch action intersected the score, streak, vitals or minimap rectangles. |
| Simulated elimination overlay on the S22 profile | Fired the targeted server event in solo Play. The client showed the final-shot diagram, 23 studs, attacker's fixture name and Skip. The overlay closed on timeout. |
| Xbox Device Simulator | 1920 × 1080 profile delivered the vertical lobby and initial PLAY selection with Gamepad preferred input. After the final revision, the PLAY to LOADOUT down link and return up link resolved in the live GUI. Synthetic button injection switched preferred input back to keyboard and mouse, so D-pad and A activation are unverified. |
| Studio two-client attempt | The isolated runner reported one client, Waiting, score 0 and no client result rows. No multiplayer acceptance. |
| Offline | All 24 Lune specs passed. Duel coverage includes victim identity only on confirmed elimination and no duplicate review. Selene reported zero errors, warnings and parse errors. StyLua, Rojo build and the baked Harbor map and relay checks passed. |

The incident overlay checks used Studio fixtures. Studio also logged an existing asset-type warning for asset 203785492. Physical S22 multi-touch, physical controller navigation and aim, and TV overscan remain open.

## Reproduce

```powershell
$vfTag = "VisualUI01-" + (Get-Date -Format "yyyyMMdd-HHmmss")
rojo build default.project.json -o "places/$vfTag.rbxl"
lune run tests/BuildHarbor.luau $vfTag
lune run tests/HarborMap.spec.luau $vfTag
lune run tests/RelayTraversal.spec.luau $vfTag
stylua --check src tests
selene src tests
Get-ChildItem tests -Filter '*.spec.luau' | ForEach-Object { lune run $_.FullName; if ($LASTEXITCODE) { throw $_.Name } }
```

Open `places/DeadHarbor-VisualUI01d.rbxl` in Studio. SHA-256 `CB5C5766A70FAB2DE7DD997B6A63D6881C5A95C9A2CE962A29B7C7361A5F324F`. For touch, select the S22 Ultra landscape profile before Play. Deploy to Harbor and hold movement plus aim and fire with separate fingers. Check release, reload, jump and crouch at low graphics. Repeat with keyboard and mouse and a controller, including F2/Start, FPS/TPS, shoulder swap and reload. In Server & Clients with two players, deploy both to Dead Harbor and confirm a live elimination updates one team point, advances the attacker's streak meter and displays the victim's review. Skip and let it time out on separate eliminations. Confirm scores and local streaks reset on the next round. Keep the first physical acceptance gate open until these checks pass on actual hardware.
