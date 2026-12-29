# STREAK-42 · 22 scorestreaks · READY FOR REVIEW

Base and rollback point `0de9508` on `codex/harbor-gameplay`. Windows, Rojo 7.7.1, canonical universe 10787650062 and place 85291622942077. [Tablet gallery](tabletFinal42.jpg) · [phone gallery](phoneFinal42.jpg) · [checks](regression.txt) · [readback](studio.json)

Open **Loadout → Rewards**, choose a miniature, then a destination slot. Choosing an already equipped reward swaps the two bindings. You keep three unique selections across classes. The server locks edits during queue and deployment. It snapshots the order on spawn. Each threshold can be spent once per life. Use **4 / 5 / 6**, tap a ready card, or hold aim and press **D-pad right** for the first ready slot. The next progress target is the lowest outstanding cost in your loadout.

The supplied 22-item sheet informs the order and role of each reward. Names, models and behavior are original arena interpretations. The three existing choices stay equipped by default. Volt Bug travels forward automatically. Offensive abilities use visible field pulses instead of player-controlled remote vehicles, aircraft or additional weapon slots. They can miss. Cover, smoke, protection, team eligibility, round and life checks apply to damage. Overlapping hits have a 0.32-second lock per victim. Streak eliminations count toward the round without directly granting personal streak points. Balance values for new items are provisional.

| Reference role | VANTA | Points | Seconds | Effect |
| --- | --- | ---: | ---: | --- |
| RC-XD | Volt Bug | 250 | 3 | Roll a charged rover forward. It bursts at cover or at range. |
| UAV | Signal Sweep | 300 | 9 | Reveal contacts on squad radar. |
| Hunter Killer | Dart Ray | 400 | 3 | Send a dart after the nearest visible rival. Break sight to evade. |
| Care Package | Relay Drone | 550 | 12 + 2 with Relay | Resupply the squad and mark the drop. |
| Counter-UAV | Static Fin | 600 | 7 | Scramble rival radar and interrupt guard attacks. |
| Guardian | Shield Relay | 850 | 8 | Reduce incoming damage by 25% for nearby allies. |
| Hellstorm Missile | Rift Seed | 650 | 4 | Plant a delayed pulse ahead. A second wave hits a wider area. |
| Lightning Strike | Arc Trio | 700 | 4 | Cast three staggered bursts in a fan ahead of you. |
| Death Machine | Flux Drive | 750 | 7 | Emit rapid forward pulses as you move and turn. |
| Sentry Gun | Watch Spire | 800 | 12 | Leave a sentry that pulses at one visible rival at a time. |
| War Machine | Quake Core | 900 | 6 | Release three close-range shockwaves as you move. |
| Dragonfire | Halo Wisp | 950 | 10 | Orbit with a wisp that reveals and tags nearby threats. |
| A.G.R. | Forge Tread | 1000 | 10 | Send an armored rover forward to hold a lane with pulses. |
| Stealth Chopper | Veil Kite | 1050 | 12 | Hide your squad from scans while a kite guards your position. |
| Orbital VSAT | Sky Lens | 1100 | 18 | Clear interference and keep squad radar scanning through jams. |
| Escort Drone | Aegis Wing | 1150 | 12 | Shield and repair allies traveling beside you. |
| Warthog | Surge Rail | 1200 | 5 | Sweep a line of six bursts forward until it meets cover. |
| EMP Systems | Null Star | 1250 | 10 | Disrupt rival radar, shields and scans. Silence arena guards. |
| Lodestar | Nova Prism | 1300 | 9 | Guide three delayed bursts by turning to face a new lane. |
| VTOL Warship | Tide Bastion | 1350 | 14 | Deploy a squad repair and resupply zone with defensive pulses. |
| K9 Unit | Echo Pack | 1400 | 12 | Release a pair of trackers that chase visible rivals. |
| Swarm | Glint Cloud | 1500 | 14 | Launch waves of sparks at up to four visible rivals per wave. |

## Verification

- Ran each `tests/*.spec.luau` with `lune run` and `python -m unittest discover -s tests -p test_canonical_workspace.py`. All 63 Lune suites and eight workspace checks passed. 9,240 ordered loadouts, 66 assignments, all thresholds, migration and malformed profiles covered. The releaseKit harness uses real dispatch and delayed effects with simulated services, opponents, contact and clock. It checks the 22 results once in each of solo and PvP, replay denial, friendly protection, no point chaining and nine cancellation or protection paths. Separate guard adapter tests passed.
- Selene passed on all 12 changed runtime files and rewardSelection.spec.luau. Two older harness files report 42 warnings and zero errors. No live multiplayer or physical hardware was used.
- Studio tests used the owner-approved single place only. Desktop virtual mouse equipped Volt Bug, Watch Spire and Glint Cloud. Deployment matched. Simulated keys 4, 5 and 6 spent all three after temporary server points. Simulated phone taps changed Sky Lens, Aegis Wing and Glint Cloud from READY to ACTIVE. These input checks preceded final model detail and gallery optimizations.
- Final 1375×1032 tablet and 830×439 phone simulators selected every tile via virtual touch with scrolling set to reveal each row. All 22 previews and their descriptions fit on both devices, and the grid instance stayed mounted. The tablet showed 19 original ViewportFrame models and three loaded image assets. Studio stopped drawing the scene and all viewports when minimized during one test. Restoring the window confirmed the rendered gallery in the capture.

- [Desktop gallery](desktopFinal42.jpg) shows a mouse selection of Watch Spire in slot 2. In a separate desktop activation test, a temporary Studio server fixture assigned the new IDs to the humanoid in groups of three, reset the activation tokens between groups, increased health and supplied 1,600 points. Simulated keyboard inputs 4, 5 and 6 produced ACTIVE on the actual cards for every new ID. This verifies activation, not natural earning or complete durations. The temporary fixture deliberately cancels prior group effects on rotation. No debug controls were added to source.
- The same mid-life rotation on simulated phone activated the three defaults. The fourth tap left Volt Bug READY. Mid-life slot mutation is test-only. A fresh phone run equipped Volt Bug, Dart Ray and Static Fin in the gallery before deploying. All three came up READY with test points and all three were spent from touch cards. Server VFUsed reached 3.
- Studio API access was disabled. Storage migration and round trip were tested locally. No rejoin persistence claim. No publication, asset uploads, paid actions or permissions changes. No controller hardware, physical phones/tablets, portrait, 130% text, frame-time benchmarks, naturally earned high tiers or live opponent replication verified.
- Owner models remain under `local-work/ASSET-INTAKE-41/owner-moved-models/` with `MODEL_INDEX.csv`. Keep the raw archive out of Studio. Check the intake README and license receipts before further art work. No source models or reference art were imported here.

- Restored default device and automatic graphics, then verified Edit, Rojo and 157/157 matching scripts with `python scripts/studio/sync_studio_mcp.py` in dry-run mode.

## Next check

Run `python scripts/studio/sync_studio_mcp.py --identity-only` and `.\Start-VantaRojo.ps1 -Check`. Confirm canonical Edit, then use two clients in Domination to earn a streak, verify opposing side warnings, dodge a pulse behind cover, test shield and radar counters and confirm a respawn clears the spent tokens. Test the same order after rejoining with an approved storage environment. Retain the existing experience and branch.
