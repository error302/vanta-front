# STREAK-43 · Integrated art and gallery · READY FOR REVIEW

[Sheet](reward-sheet.png) · [Tests](checks.txt) · [Lint](lint.txt) · [Diff](diffstat.txt)

`codex/harbor-gameplay` moved from 3f92214 to 45718c8. This candidate depends on the existing uncommitted Dot gallery, identical after newline normalization to `local-work/pending-patches/STREAK-40/gallery-polish43/src/client/menu/RewardGallery.luau`. Six base files are fingerprinted in `local-work/pending-patches/STREAK-43/icons/base.json`. Before integration, no Studio write. Owner Play subsequently returned to Edit. Identity-only confirmed 10787650062 / 85291622942077, Rojo 7.7.1 port 34872. Read-only comparison returned six same, applied false. Eight canonical workspace tests passed.

- Offline interactive sheet and reference-order PNG archive at `local-work/STREAK-43/preview.html` and `reward-icons.zip`. The sheet shows artwork and current game costs. It is not a Studio capture. Chrome offline at 320, 390, 1024 and 1500 px passed 88 focus, label and width checks.
- Blender 5.3 source `scripts/art/render_streaks.py` SHA256 d1df53e683e0e24a12a5a134561a948ad0355178c96c1133cbd36e93acb39769. Original 240px transparent cutouts. Poly Haven CC0 plastic_crate_02 and plastic_container geometry for Care Package, metal_plate roughness and aristea_wreck_puresky lighting. Receipts under `local-work/ASSET-INTAKE-41`. No imports from `owner-moved-models/MODEL_INDEX.csv`. No screenshot pixels, uploads or purchases.
- The first three had image assets while the other 19 used primitive viewport geometry. Use two demand-filled sheets with a fallback to previous visuals on allocation/decode failure. The 22 packed modules total 1,555,460 bytes. Allow 4.84 MiB for raw atlas pixels plus engine overhead. Measure actual first-open cost and memory on device.
- Display names and order follow the supplied sheet. Stable IDs, thresholds, times, server effects and three slot bindings are unchanged. Live Care Package bonus checks RELAY. RC-XD moves automatically, Guardian reduces damage, Care Package resupplies allies. This is not a recreation of franchise mechanics.
- Mock Luau UI checks cover 21 sizes from 480×320 and 320×480 through 1920×1080, editable at 100/115/130% and read-only at 130%. Cursor paths reach 22 tiles plus three editable slots and return to the tab. Pixel tests run actual compressed modules with mock image services. The last six suites in checks.txt ran on the working tree. No full release, physical input, performance, multiplayer or new runtime claims.

Run from the canonical folder in PowerShell.

```powershell
$s = 'local-work/pending-patches/STREAK-43/icons'
python "$s/build_patch.py"
git apply --check --whitespace=error "$s/candidate.patch"
python "$s/scripts/art/pack_streaks.py" --target $s --verify
lune run "$s/tests/rewardGallery.spec.luau"
lune run "$s/tests/rewardImages.spec.luau"
lune run "$s/tests/rewardSelection.spec.luau"
selene local-work/pending-patches/STREAK-43/icons/src/client/menu/RewardGallery.luau local-work/pending-patches/STREAK-43/icons/src/client/HudArt.luau local-work/pending-patches/STREAK-43/icons/src/client/HudEvents.luau local-work/pending-patches/STREAK-43/icons/src/client/KitDisplay.luau local-work/pending-patches/STREAK-43/icons/src/shared/RewardSelection.luau local-work/pending-patches/STREAK-43/icons/src/client/RangeMap.luau local-work/pending-patches/STREAK-43/icons/src/client/RewardImages.luau local-work/pending-patches/STREAK-43/icons/tests/rewardGallery.spec.luau local-work/pending-patches/STREAK-43/icons/tests/rewardImages.spec.luau
python scripts/studio/sync_studio_mcp.py --identity-only
.\Start-VantaRojo.ps1 -Check
python scripts/studio/sync_studio_mcp.py --json --only src/client/menu/RewardGallery.luau --only src/client/HudArt.luau --only src/client/HudEvents.luau --only src/client/KitDisplay.luau --only src/shared/RewardSelection.luau --only src/client/RangeMap.luau
```

Patch SHA256 1d2d409b397c2904b1788667d932deab3029c816d6de69daa84e2c7513b01e6a. 30 files +263 −53. Blender source, tests, review files and this note are separate. Integrated locally on 45718c8 plus existing edits. Edit readback matched and 22/22 images decoded in engine. Pending live selection, device and rejoin checks. Rollback with a checked inverse of only the scoped icon patch.
