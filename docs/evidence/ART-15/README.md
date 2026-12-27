# ART-15 • Dead Harbor materials and silhouette review

READY FOR REVIEW, 2026-12-27. Base 242b0e4 on codex/harbor-gameplay. The working tree already had 86 entries including independent controls, gameplay, loadout and roster work. Only the art deltas are part of this change. No place edit, asset upload, save or publication was requested through Studio.

## What changed

* The legacy ARC-7, torso, hand and lower leg samples in the canonical place all used the same TextureID with no SurfaceAppearance. SurfaceFinish now keeps this texture while selecting metal, fabric and leather separately. The workbench uses the equipped class code and the field and preview share ArcSockets. Removed ten duplicate field trim parts. The primary preview scale and pivot now match the hand solver. Spark no longer receives a floating rifle sight.
* ZERO uses a continuous wrap lens, cheek vents, layered neck and harness, with no runtime Boolean subtraction. NOVA has rounded armor and material-specific clothing. First-person hands keep their existing pivot and use curved finger joints. The freight finish reuses corrugation gradients and tapers staining below hardware.
* Generated separate ARC7 and CyberZero color, OpenGL tangent normal, linear roughness and linear metalness textures on the original 4 by 5 UV grids. The eight 1024 by 1024 maps occupy 5,036,957 bytes as PNGs. The two original GLBs are untouched.

## Reproduction

Run from the canonical root in PowerShell.

```powershell
python scripts/art/breakwater.py
lune run tests/Breakwater.spec.luau export
& 'C:\Program Files\Blender Foundation\Blender 5.3\blender.exe' --background --factory-startup -t 3 --python-exit-code 1 --python scripts/art/review_breakwater.py
lune run tests/fieldFinish.spec.luau
lune run tests/harborKit.spec.luau
Get-ChildItem tests -Filter '*.spec.luau' | ForEach-Object { lune run $_.FullName }
selene src/client/ArcSockets.luau src/client/SparkShell.luau src/client/FieldGloves.luau src/client/SurfaceFinish.luau src/client/CyberView.luau src/client/Pulse.luau src/client/ZeroGear.luau src/client/ZeroShell.luau src/client/ArcFinish.luau src/client/TrialView.luau src/client/menu/WeaponPreview.luau src/client/menu/ZeroPreview.luau src/client/menu/Armory.luau src/client/HarborKit.luau tests/Breakwater.spec.luau src/client/HarborFreight.luau
```

The Lune export records the actual constructors' transforms, colors, materials and shape types. Blender 5.3.0 renders those primitives with the source GLBs and the new maps under a neutral review light. See [ZERO](CyberZero-offline.png), [ARC-7](ARC7-offline.png) and [Spark](Spark-offline.png). These are offline bind-pose reviews. Roblox materials, device lighting, streaming and motion have not been validated by these images. The first review exposed a protruding split visor and stiff collar. The final review follows two fitting adjustments.

The final ZERO set has 129 cosmetic pieces excluding the underlying character. The original ARC-7 budget test passed with 39 trim parts. Socket tests cover all 6 positions, both variants individually and all-light and all-heavy combinations with pivot and sight checks. Seven roster variants passed the existing tests. The combined run passed 45 suites. Lint returned zero errors or warnings. The isolated run uses HEAD plus only scoped changes to src and tests, with existing audio fixtures. No RBXL was made.

## Private Studio acceptance still open

The owner requested that the active playtest remain running. Read-only inspection identified the canonical universe 10787650062 and place 85291622942077 in Play. A passive viewport read showed the Operators page in the existing session. There is no final-build gameplay capture or hardware measurement in this review.

1. Once the owner has ended Play, run `python scripts/studio/sync_studio_mcp.py --identity-only` and `.\Start-VantaRojo.ps1 -Check`. Review the source diff in the same place before sync. Test the existing texture path first.
2. Subject to owner approval and asset moderation, import the four files for each asset from `assets/exports/Breakwater` into the corresponding SurfaceAppearance map slots. Place the two SurfaceAppearance templates named `ARC7` and `CyberZero` directly in `ReplicatedStorage.VF_Cyber.Finishes`. Set the boolean attribute `VFApproved` on each only after checking all four maps. Existing artist-assigned surfaces take priority. Remove the flag and start a fresh session to return to the legacy texture. [Roblox surface appearance documentation](https://create.roblox.com/docs/art/modeling/surface-appearance).
3. Compare ZERO and NOVA in the gallery and at field scale, then test ADS, optic widths, Spark, a six-socket build, reload and shoulder switches at low and high settings. Record contiguous desktop and phone gameplay. Human multiplayer, voice, persistence and A47 remain open. Roll back using only the ART-15 patch and keep all other work.
