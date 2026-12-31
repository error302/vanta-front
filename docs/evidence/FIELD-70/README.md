# FIELD-70 • READY FOR REVIEW

Canonical solo Studio 85291622942077 / 10787650062, branch codex/harbor-gameplay, base 747b3e3 plus the shared working tree. PLAYLIST-69 and FIELD-70 were tested together. The snapshot is [final.json](final.json), runtime 78f15a8fdeb06e760fb2751771466cb83111e9c4572549d224c7800fe2d6585e. All 23 inspected scripts matched Edit after normalizing line endings and trailing whitespace, including three reverted trials. Studio returned to Edit after the solo test. No new upload or publication.

## What changed

- [Menus, ranks and vote](../PLAYLIST-69/README.md) include the integrated Settings pass. This is career rank art. No weapon mastery progression was added.
- Client FieldMedals and shared MedalRun in HudEvents display one compact winged emblem with a bounded queue, reduced motion and deference to the streak banner. Headshot, Double Kill, Triple Kill, Crossflow (4+), Breakwater (low health) and Takeover (capture) use replicated counter changes and a four-second chain. Visual recognition only. No award storage, XP or combat changes. [Reference for medal categories](https://www.callofduty.com/blog/2024/10/call-of-duty-black-ops-6-launch-progression-leveling-prestiging-challenges-intel). Vanta draws its own artwork.
- ZeroShell, ZeroGear, CyberView and menu/ZeroPreview restore the existing CyberZero textured face, curls and visor where available, with a fallback helmet. The previously hidden face replaces 26 helmet details. The heavier full HumanZero audition was reverted in LobbyStage, Armory and HumanZeroPreview after inspecting the silhouette. FieldGloves changes the sleeve contour around the existing wrist transforms. This pass covers ZERO, not an entire roster replacement.
- Footwork and shared PresentationMotion use travel-driven weight transfer, stride warping for lateral and bent movement and support limits for two-bone foot IK. The existing jump now anticipates ground contact between takeoff/tuck and landing compression. Root offsets are visual. No animation clip drives the collision root. ArenaPresentation limits exposure compensation to 0.16 stop, samples overhead cover at 0.30 s intervals and respects quality and motion controls. FinalShot retimes only recorded playback over 1.36 s.
- HarborOpponents and HarborFall use a short constrained local ragdoll on a clear flat deck for nearby solo guards. Limited to 30 updates/s, no physical contacts added. Reduced motion, low quality and multiplayer paths retain the existing behavior. No general player ragdoll or map-wide collision fix.

## Evidence and limitations

- Local Studio JPEGs in docs/evidence/PLAYLIST-69 remain out of Git because the owner identity can appear. Inspect operatorCompare.jpg, heroFinal.jpg, rosterFinal.jpg and finalTps.jpg. The final TPS client had VF_CyberZero.Head with VFCyberFace true and 140 descendants in the rig. Earlier movement views include jump70.jpg and tpsAction.jpg. No matched final FPS/TPS movement video or foot-slip signoff.
- headshotPreview.jpg and doubleS22Preview.jpg are **isolated UI previews in Studio Play** using a temporary second renderer and sample counters. They are not earned medals. The preview was removed. Actual firing reduced ammo from 30 to 17. No real down, fall or multiplayer replay was confirmed.
- See [timing.json](timing.json). Studio desktop, Medium, 1251 × 484 viewport, 600 consecutive RenderStepped samples per row, FPS calculated as frames / elapsed, p95 sorted sample 570 in ms, Stats total memory at end. No frame cap inferred.

| Run | FPS | p95 ms | MB |
| --- | ---: | ---: | ---: |
| Lobby | 31.85 | 41.62 | 3072 |
| Dead Harbor TPS | 39.43 | 32.68 | 3115 |
| Lobby, test tools idle | 32.83 | 44.39 | 3180 |
| Dead Harbor, test tools idle | 33.53 | 36.14 | 3202 |

The earlier 120-frame zeroTime and harborTime samples used a different rig trial and cannot establish a speedup or cause. Exclude harborQuiet, which crossed the lobby transition. A 60 FPS target is missed. First unfinished gate is a controlled desktop MicroProfiler comparison with the same camera, quality, warm-up and route, then physical Galaxy S22 landscape. Capture CPU and GPU separately before optimizing. Still open are High, 120 Hz, real touch, controller-only results, live two-client medals, replay, animation contacts and collisions. ProfileStore reported a Studio 502 and device transitions produced CoreGui errors. No persistent write or error-free signoff claimed.

## Source art

Reviewed the 32 entries in local-work/ASSET-INTAKE-41/owner-moved-models/MODEL_INDEX.csv, six hash matches and both owner ZERO sheets. [Mesh receipts](mesh-review.json) include originals, artist txyrm70, source links, CC BY 4.0 and changed outputs. In Blender 5.3 from project root run `blender --background --factory-startup --disable-autoexec --threads 2 --python-exit-code 1 --python docs/evidence/FIELD-70/prepare.py` with the existing local originals. Static vest, glove and hand studies under local-work/pending-patches/FIELD-70 were reimported with one material and UVs at 7,500 triangles / 1024 and 3,399–3,400 / 512. Preserve attribution. Verify wrist and grip fit, weights, motion, seams, vest contacts and private import approval before use. No new downloads equipped. Prior Danly split pieces and existing curated warehouse and container assets are candidates for reuse. The two private display props in VF_ArtIntake are not equipped. Failed imports and unresolved rights remain held.

## Reproduce and restore

Run `python scripts/studio/release_inventory.py --verify docs/evidence/FIELD-70/final.json` first. Confirm identity and Edit before Studio work. The tested runtime includes shared MenuApp, Screens, HudEvents, HarborOpponents.client, FinalShot and tests/finalShot.spec integrations outside the scoped commit. Do not reset the shared tree. Local rollback patches under local-work/pending-patches/{FIELD-70,PLAYLIST-69}/visual.patch each passed `git apply --reverse --check`. Recheck before any rollback, FIELD first. Three reverted trial files have no patch hunks.

[73 successful Lune runs](lune.txt), 1,843 landscape mobile checks, 5,784 rectangle pairs with zero overlaps, 128 input checks, 21 settings cases, seven lobby sizes, three simulated rounds, simulated disconnect and replacement. Flat-deck solver checked across 7,050 samples from 20 to 144 Hz. Rojo model build passed. Selene zero errors and warnings. StyLua reported deviations in ArenaPresentation, Footwork, HudEvents, HarborOpponents.client, Screens, MenuApp and the three reverted trial files. Avoid unrelated mass formatting. Test files include quickPlay, medalRun, presentationMotion, finalShot and Breakwater.

```powershell
@'
from pathlib import Path
import subprocess
e=Path('docs/evidence/FIELD-70')
tests=sorted(x for x in Path('tests').glob('*.spec.luau') if 'portrait' not in x.name.lower())+[Path('docs/evidence/SETTINGS-67/clearance.luau')]
lines=[]
for t in tests:
    result=subprocess.run(['lune','run',str(t)] + (['landscape'] if t.name=='mobileLayout.spec.luau' else []),capture_output=True)
    if result.returncode:
        print(t,result.stderr.decode(errors='replace')[:420],result.stdout.decode(errors='replace')[-170:])
        lines.append('FAIL '+t.name)
    else:
        lines.append("PASS "+t.name)
        if t.stem in ['releaseMatch.spec','practiceArena.spec','mobileLayout.spec','quickPlay.spec','clearance','inputs.spec']: print(result.stdout.decode(errors='replace')[:400])
print(len(lines),"runs",sum(x.startswith('FAIL') for x in lines),'failed')
(e/'lune.txt').write_bytes(('\n'.join(lines)+'\n').encode())
'@ | python -
rojo build default.project.json --output local-work/pending-patches/FIELD-70/validation.rbxm
selene --display-style quiet src/client/menu/QuickPlay.luau src/client/menu/Screens.luau src/client/menu/MenuApp.luau src/client/menu/RankBadge.luau src/client/menu/PlaylistScene.luau src/client/menu/RankInsignia.luau src/client/menu/SettingsPresentation.luau src/client/HudEvents.luau src/client/FieldMedals.luau src/shared/MedalRun.luau src/client/FieldGloves.luau src/client/menu/LobbyStage.luau src/client/menu/Armory.luau tests/quickPlay.spec.luau tests/medalRun.spec.luau src/client/Footwork.luau src/client/ArenaPresentation.luau src/client/FinalShot.luau src/client/HarborOpponents.client.luau src/client/menu/HumanZeroPreview.luau src/shared/PresentationMotion.luau src/client/HarborFall.luau tests/presentationMotion.spec.luau tests/finalShot.spec.luau src/client/ZeroShell.luau src/client/ZeroGear.luau src/client/CyberView.luau src/client/menu/ZeroPreview.luau tests/Breakwater.spec.luau
stylua --check --output-format Summary src/client/menu/QuickPlay.luau src/client/menu/Screens.luau src/client/menu/MenuApp.luau src/client/menu/RankBadge.luau src/client/menu/PlaylistScene.luau src/client/menu/RankInsignia.luau src/client/menu/SettingsPresentation.luau src/client/HudEvents.luau src/client/FieldMedals.luau src/shared/MedalRun.luau src/client/FieldGloves.luau src/client/menu/LobbyStage.luau src/client/menu/Armory.luau tests/quickPlay.spec.luau tests/medalRun.spec.luau src/client/Footwork.luau src/client/ArenaPresentation.luau src/client/FinalShot.luau src/client/HarborOpponents.client.luau src/client/menu/HumanZeroPreview.luau src/shared/PresentationMotion.luau src/client/HarborFall.luau tests/presentationMotion.spec.luau tests/finalShot.spec.luau src/client/ZeroShell.luau src/client/ZeroGear.luau src/client/CyberView.luau src/client/menu/ZeroPreview.luau tests/Breakwater.spec.luau
lune run docs/evidence/SETTINGS-67/settings.luau | Select-Object -Last 1
lune run docs/evidence/SETTINGS-67/lobby.luau | Select-Object -Last 1
```
