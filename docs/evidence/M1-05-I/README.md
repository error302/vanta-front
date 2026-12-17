# M1-05-I • 2026-12-17 EAT

Baseline f730282. Original place 85291622942077, universe 10787650062 opened in Edit, Rojo off. Both H snapshot hashes matched. Compared normalized rolling hashes (31 modulo 2147483647) for 42 script sources including the 35 mapped files and 16 MeshId/TextureID pairs against H candidate using Lune and Edit inspection. Only extras were two VF05D probes (4920 and 1412 bytes). Checked exact normalized source against fixture plus no children, removed those two from Edit. No other removal. Updated ZeroMotion and ZeroObservers by matching old source first. Final audit 42 matches and 16 art pairs, no extras. This does not establish equality of other properties or terrain. No save to cloud or publish.

## Timing

Windows preflight ./tests/Prepare-ZeroMultiplayer.ps1 with one editor returned 3.44 GiB RAM available and 10.65 GiB commit headroom. No extra clients launched. Use Studio solo Play Client in the original place. For isolation set current Play server Humanoid.MaxHealth and Health to 10000. Run tests/ZeroPoseBench.studio.luau via execute_luau in Client, record returned JSON. Stop after test. No persistent health or game changes. 750 × 381 Studio simulation on PC. Per stage discard 30 warm frames then sample 120 frames. One local player, 11 anchored character copies using the actual observer factory and shell. Mixed moves eight to the sides. Not networking or match FPS.

before.json and after.json came from separate sessions. For paired-old.json substitute git show f730282:src/client/ZeroObservers.luau as the temporary module source before extracting the factory. For paired-new.json use current factory in the same Play session. Both passed one-step return from offscreen and shell assertions. First baseline predated the return assertion.

|Same Play session|Old median / p95 ms|New median / p95 ms|
|---|---|---|
|Mixed pose work|1.454 / 1.840|0.696 / 1.048|
|Visible pose work|1.413 / 1.796|1.572 / 2.144|
|Mixed frame|16.46 / 17.44|16.69 / 23.06|
|No extra rigs frame|16.64 / 20.95|16.72 / 28.53|

Visible overhead and overall frame variation remain. No stable frame time or multiplayer claim. New return error under 0.000004 studs. Repeat on separate hosts before signoff.

## Phone

ADB identified SM-S901U Android 15, 1080 × 2340 density 480, multitouch. adb shell pm list packages com.roblox.client returned no package. Android thermal status 3 and battery 40.6 then 43.1 degrees Celsius. No install or gameplay, stop phone load. No connected gamepad in Studio. See M1-06-B for matrix.

Run rojo build default.project.json -o places/M1-05-I.rbxl then lune run tests/BuildDeviceCandidate.luau M1-05-I (choose a unique tag on rebuild). Requires the local H recovery candidate for art, preview and lighting effects. Output places/Vanta-S22-private-M1-05-I.rbxl SHA256 0FE8EE944B809105EEF8C3A531709690384B9B923D0678871F980AEC1946D699. No temporary scripts or inspection assets. Compiled 35 scripts, checked 16 mesh/texture references and 5 simulated server access cases. Offline candidate only. Does not establish permission to use referenced assets in another experience. Only for separate restricted user-owned experience, owner only. Requires private access configuration and explicit upload authorization. Standard source still Studio-only. No phone run, no cloud changes.

Get-ChildItem tests/*.spec.luau | ForEach-Object { lune run $_.FullName } passed 196 checks on Lune 0.11.2. Selene 0.33.0 and stylua --check 2.7.0 on src/client/ZeroObservers.luau src/shared/ZeroMotion.luau tests/zero.spec.luau tests/ZeroPoseBench.studio.luau tests/BuildDeviceCandidate.luau. Rojo 7.7.1 build passed.
M1-05-I private S22 test authorized by owner after initial checkpoint. Roblox Studio Open Cloud create returned HTTP 403, MCP token unsupported. No experience created or uploaded. No audience changes. Studio original remains in Edit. No desktop UI controller available for File > Publish to Roblox. Use places/Vanta-S22-private-M1-05-I.rbxl as a NEW personal private experience with phone support. Never overwrite original. Recheck phone thermals before testing. Latest USB read status 3, battery 43.1 C. Roblox app missing.
M1-05-I timing build supersedes earlier candidate. Run lune run tests/BuildDeviceCandidate.luau timing (new tag for repeats). Local places/Vanta-S22-private-timing.rbxl SHA256 1CA0C1BB538426CA43365CBD6B957A5AE8452842B97C4BE6883355566829EF1E. 36 scripts including DeviceTiming, 16 mesh references. Two Studio Play runs 750x381, ZERO solid, touch controls, no client errors, 5 s samples after 3 s warmup. First 291 frames, 58 fps, p50 16.9 p95 21.0 ms. Second 297 frames, 59 fps p50 17.4 p95 19.2 ms with temporary Play health increase. Studio only. Stopped to local Edit. Physical phone disconnected. Next use File > Publish on this candidate only as new personal private game, keep original unchanged. Verify owner-only admission and asset loading after upload.

M1-05-I | 2026-12-17 | Private upload verified, S22 run BLOCKED. Build e041d9a at 8afb3ec. Studio File > Publish > Me, Team Create off, Next. Open Cloud GET /cloud/v2/universes/10789359474 returned 200 PRIVATE, mobileEnabled true, root place 125122094923832 (VANTA FRONT - S22 Test). Original 85291622942077 untouched. adb get-state, shell getprop ro.product.model, shell pm list packages com.roblox.client, shell dumpsys thermalservice and shell dumpsys battery confirmed SM-S901U, Roblox installed, thermal status 4 and battery 49.4 C. No phone launch. After cooling run adb shell dumpsys thermalservice and adb shell dumpsys battery before testing. Wait for normal thermals. Verify owner join, meshes, timing and A02-A08 in the new place only. M1-02 first unfinished. Local rollback 84a4fe1 does not undo upload.
