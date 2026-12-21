# PLAY-06 | Local combat and playlists

READY FOR REVIEW on codex/harbor-gameplay from 000f7d8 plus inherited Gemini work. No publishing or new external assets. Preserve the prior Response18 in places/Response18-before-play06.rbxl. The raw Rojo file needs the existing local Harbor bake for map geometry and operator assets.

## Reproduction

    rojo build default.project.json -o "places/Response18.rbxl"
    Copy-Item places/Response18.rbxl places/Response23.rbxl
    lune run tests/BuildHarbor.luau Response23
    Get-ChildItem tests/*.spec.luau | ForEach-Object { lune run $_.FullName Response23 }
    selene src
    stylua --check src
    git diff --check

Use a fresh numeric suffix when rebuilding, as BuildHarbor rejects existing targets. Windows desktop. Raw SHA256 DFA821F77D429563BEFC100EA41BD2CD78084AABED79E977E10813F1182679F4. Harbor Response23 SHA256 3720998E8366B83ACE3C17C8431E32D204915C4AAE2212C6C2BFD8AEAA32B799. Response22 had identical scripts and the older Compatibility lighting default. Local bake now sets Voxel explicitly to avoid the Studio migration dialog.

## Evidence and open checks

- Initial 29 suites passed. Response20 caught an outdated Humanoid mock in duel.spec. After fixing that, the mode tests exercise every score limit, Relay contest and rotation, exact halftime and end score, interrupted plant, defuse, detonation, elimination, return and timer. Duel tests simulate tag claims, denial, stale claims and one-life lockout. No-shot completion is blocked by HarborRelay.spec. Response22 passed 30/30, zero Selene errors or warnings and clean StyLua.
- Response20 in Studio with simulated mouse and keyboard at 873×484. Deploy from Play, hold fire on NOVA, sprint forward to Quay, strafe left, advance and strafe through cover, back onto Exchange, then sprint north. Short holds missed Exchange and one attempt died. With a 1.26 s opening burst and ~4.2 s exposed holds the local event log showed VFRelayGunKill true, RelayIndex 2 then 3, ALL RELAYS ONLINE, 24.1044769 s, index 0, then cleared result and gun flag, index 1. Health 24.15 and ammo 15 at the finish. This checks the solo automatic replay loop. One opening kill still permits bypassing subsequent defenders. Response21 added a 25 health reward capped at max health and accelerated secured links from 2× to 3×. Studio logged asset type mismatch 203785492 during play. The ID was absent from src.
- Response20 showed duplicate deployment UI, overlapping cards and clipped Settings. Removed duplicate card and dock and moved the underline outside UIListLayout. Response21 Studio started with a 1×1 viewport. Client object checks found one Deploy and the Settings button. An isolated client HUD with simulated attributes generated five score tickets. Studio Edit built all five arenas, verified contested zone occupancy with simulated peers, opposite spawns and a ground ray under 12 spawn selections per map. No live 6v6 or device result is implied.
- First deploy selects the mode for two or more players. Solo remains Harbor Relay. The four new layouts are DEV_ONLY cover studies with schematic previews. Environmental art and weather are unfinished. S&D uses uninterrupted uncontested occupancy to plant or defuse. Results rotate to another map and clear PvP deployments. No persistent progression.
- Next validate two clients on a graphics-capable host. Prior local multiplayer attempt hit graphics memory limits. In Studio open only the latest Harbor build, choose KC before deploying client one, deploy client two, confirm 15 s lock, collect both tag colors, verify one award per tag, reach 65, time results to 10 s and check new map in both menus. Then verify spawn safety, cover, halftime, S&D spectate and one-life resets live. Repeat smoke, loss, touch and controller routes and obtain a fresh tester replay decision. No competitive or release gate closed.

- Response23 passed the same 30 suites. In Studio Play the VF_Menu Playlist remote accepted TDM, RELAY, DOMINATION, KILL CONFIRMED and SEARCH & DESTROY in order. An unknown ID left the last choice intact. Found exactly one Btn_DEPLOY, Nav_settings and five named map preview ViewportFrames. The viewport remained 1 by 1 even after setting Voxel explicitly. Screen and mouse validation of this revision remains open. Play was stopped. Studio-only changes in other places were left alone.
