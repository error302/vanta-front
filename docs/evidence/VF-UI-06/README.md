# VF-UI-06 and PLAY-01 review

Local main from 18c298c. Rollback to that source in a separate worktree. Final local place SHA256 52212F3D553D27DA78EE764A3E5EAAFBC7BFE2A43E9227B03A40B944C0C429AE. No publish.

## Reproduction

Use a new tag for every rebuild. The baker refuses an existing output.

    rojo build default.project.json -o places/Tempo07d.rbxl
    lune run tests/BuildHarbor.luau Tempo07d
    foreach ($file in Get-ChildItem tests -Filter '*.spec.luau') { lune run $file.FullName Tempo07d }
    selene src tests/ArcBuild.spec.luau tests/motion.spec.luau
    git diff --check

Rojo 7.7.1 and Lune 0.11.2. All 26 specs passed individually via Python subprocess after PowerShell ran out of memory. Selene 0 errors, warnings or parse errors. StyLua checked changed Luau paths. ArcBuild spec exercises 243 codes, 3645 swaps and invalid values.

## Comparison and Studio observations

* Initial Armory06 started behind the avatar. Armory06b drove the current camera from a tweened pose every render. At 873 × 484 the three settled camera positions matched the anchors. Class 03, Customize, Magazine, Flux II replicated code 165. Bad codes and locked ECHO did not change state. Practice deployment rejected changing the code to zero, removed stage and depth effect. NOVA equipped and a mouse drag changed torso direction. S22 Ultra simulation at 677 × 338 checked both layouts separately. Jump control bleed led to saving and restoring touch controls. Physical touch and controller remain unverified.
* PLAY now has a season subtitle, shared horizontal navigation, amber map controls, procedural harbor banner and horizontal mode cards. The reference uses richer environment art and thumbnails. This build keeps the existing rig, actual session data, solo Relay, two-player minimum TDM and planned modes. It does not simulate matchmaking, reserves, perks or additional skins. Spark remains preview only. Gear classes last for the local session. Mobility is a static comparison rating. Attachment marks on the stand are visual indicators, not finished field attachments.
* Armory06b solo started in TPS with weapon icon and name overlapping. Tempo07b tested held fire, 24 to 10 rounds and R back to 24, tactical speed 26, FOV 80 to 88 and right-button Focus 59. Death returned to lobby. Tempo07c removed that solo-only interruption. Desktop ADS showed centered sight, but the name overlapped again after layout refresh. Tempo07d gives FieldHUD sole ownership of the title rectangle.
* Tempo07d, Studio solo 873 × 484. Click Deploy. V twice and hold right mouse. Measured horizontal gap 3.4 GUI pixels in TPS, FPS and Focus. TouchControlsEnabled restored on deployment. In the isolated local server, set the single test humanoid's Health to zero, time until the replacement humanoid has VFCharge. 2.826 s with 24 rounds and identical RelayDeadline. Earlier 07c measured 2.754 s and accepted seven shots after respawn. 07d first short burst did not register, retry reduced 24 to 16 with input enabled. One run had a disabled input context until restarting Play. Studio logged asset type mismatch 203785492. Source unresolved. Captures were inspected in-session only.

## Remaining checks

Reproduce focus loss during respawn, monitor ReplicatedStorage.VF_Training.Enabled and first accepted shot. Verify physical phone, controller, two-client streak readiness/activation and latency under load. Desktop TDM rows are unverified. Do not infer release, performance or tuning acceptance from solo results. Use git show --stat on the implementation commit recorded in HANDOFF for changed files.
