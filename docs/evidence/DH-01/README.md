# Dead Harbor | READY FOR REVIEW

Windows, Roblox Studio local Play, 2026-12-19. Base d967e14 with the existing menu fixes in the working tree. PROPOSED. No publish, shared save or upload. This is a separate local map. Practice stays in its own build.

## Reproduce

Use a new tag each time. Run from the repository root. The packager reads the existing local M1-05-H recovery candidate for CyberZero and ARC-7.

```powershell
rojo build default.project.json -o places/DH01next.rbxl
lune run tests/BuildHarbor.luau DH01next
lune run tests/HarborMap.spec.luau DH01next
Get-ChildItem tests/*.spec.luau | ForEach-Object { lune run $_.FullName }
stylua --check src tests
selene src tests
```

Open places/DeadHarbor-DH01next.rbxl in Studio and press Play. Deploy. Cross the quay and hold each terminal for two seconds. The relay runs for 90 seconds. F2 opens the lobby. The shared server session ends when the last deployed player leaves. Check that a spectator cannot advance the relay.

## Observed

- DH01d exposed an opaque lobby and a downward view. DH01e showed the lane after binding the live Humanoid. The first panel still obscured the operator in low light.
- DH01f introduced NOVA, KIFARU and ECHO, each using the project rig and distinct colors. See [lobby](lobby_f.jpg) and [NOVA after respawn](revive_f.jpg). The existing concept 02 shield appeared in the menu. The compact tab row crossed the helmet.
- For the isolated combat check run `lune run tests/ProbeHarbor.luau DH01next`. Open the separate Probe-DH01next.rbxl and deploy manually. The Studio-only probe targets NOVA via the gameplay request. It never runs in the ordinary build. DH01f Studio output follows.

```text
[DEV_ONLY] NOVA observed shots=1 healthLost=7.0 elapsed=3.1
[DEV_ONLY] NOVA sent=9 replies=9 hits=5 hp=0 down=true credited=1
[DEV_ONLY] NOVA respawn=true shots=2 healthLost=14.0 result=PASS
```

After the probe, a manual click changed ammo from 15 to 14. The probe measures server combat and excludes manual aim accuracy.

- DH01g adjusts compact framing, instructions, lamp intensity and indoor rain. Package SHA256 0BB62442AC1978AD21B7B353183589C935FCF39E498225F1D7AED595BDD88736. Baked 1,041 inert details. Route legs 54, 82 and 55 studs. All 13 offline specs passed including 2,703 patrol samples. StyLua passed. Selene on the DH01f tree reported 0 errors and 31 warnings, exit 1.
- Open checks include separate operator art, full relay traversal, live encounters with KIFARU and ECHO, multiplayer, S22, controller, FPS and low graphics. No performance claim. The A-02 FBX imports and the A-01 rendered color check require independent verification in the private place.

## Ordinary build verification

In DH01g, [the compact lobby](lobby_g.jpg) showed the full helmet and boots below the tabs. The shield rendered beside VANTA FRONT. After manual deployment [NOVA fired down the quay](battle_g.jpg). Ammo changed from 24 to 23 on one manual shot. The shot missed. Health fell from 100 to 37. The standard chat hint temporarily overlapped the minimap and local light pools appeared late. Lighting and the wet deck need further art review.
