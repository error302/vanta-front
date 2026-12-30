# MENU-AUDIO-48 | Breakwater

## Integration

Base 4e82931 on codex/harbor-gameplay. The owner approved the full master upload. Creator Dashboard confirmed one Audio upload, Breakwater-studio-mix v1, ID 106387592230229. The asset is Restricted. The only experience submitted in the permissions dialog was vanta front 10787650062. Roblox hides saved entries. No public distribution, paid generation, place publication or second upload.

The lobby uses one looped Sound in VF_Music at normal speed. MenuApp owns teardown. Repeated calls return the same living handle. The local score and its scheduler run only for an unconfigured ID. An unavailable registered asset does not start a competing fallback. Removed the slowed wind bed. Menu cues use the existing AUDIO-43 Kenney click and built-in sounds. Kept DeepSeek's GameAudio and AudioMixer, settings, match and progression files untouched.

## Source and provenance

- Breakwater-studio-mix.wav is the intended master. Breakwater.mp3 is a 256 kbps listening copy. Original synth, bass, pad, drum and noise parts from master.py, seeded at 302, with the Luau event list. 64 s, 32 bars at 120 BPM, stereo 44.1 kHz, −15.9 LUFS integrated, −6.5 dB true peak. The uploaded WAV matches SHA-256 e677f7bc0938adb7b0e115cb0d98364220d14c6dba849b5ef5abe15031da5b90.
- Breakwater-runtime-preview.mp3 approximates the no-upload fallback locally. It uses the same Luau score with the installed Roblox volume slider, jump and landing effects and existing Kenney CC0 click (AUDIO-43). Timing is rendered offline and the EQ is approximate. Do not redistribute or upload the sample preview. See below for engine checks.
- The menu had no registered music or ambience. The old fallback combined a G minor pulse, ping and slow falling bed. bass.mp3, electronicpingshort.wav and snap.mp3 were absent from the installed content/sounds folder inspected. Missing local files alone do not prove a live fetch failed.

No direct ElevenLabs connector was found. A text-only quote through Higgsfield for elevenlabs_music_v2_5 was 9.31 credits for 64 seconds. No generation requested. The arrangement follows the existing procedural Luau workflow.

The local render sources are in local-work/pending-patches/MENU-AUDIO-48. The original candidate.patch, manifest.txt and tests.txt describe the offline audition. Do not reapply the patch. The integration adds the registered ID, lazy loading, single-loop guard and master-specific tests.

## Regression evidence

- python tests/test_canonical_workspace.py -q passed 8 tests. Pre-interruption Edit readback matched AudioBus and BrandAssets. The original AudioBus blob was f7684eb08e38ed39224396c196f9377794783d36.
- Ran lune run on every tests/*.spec.luau in the shared working tree. All 68 passed with Lune 0.11.2. See integration-lune.txt. The bus fixture checks configured ID, group, loop, repeated open, mute, combined gain, restart, no scheduler on master, unconfigured fallback and cue cleanup. These are simulated Sound instances.
- Selene 0.33.0 reported zero errors, warnings or parse errors. StyLua check passed on the five files below.

```powershell
python scripts/studio/sync_studio_mcp.py --identity-only
.\Start-VantaRojo.ps1 -Check
python scripts/studio/sync_studio_mcp.py --json --only src/client/menu/AudioBus.luau --only src/shared/Config/BrandAssets.luau --only src/client/menu/Breakwater.luau
selene src/client/menu/AudioBus.luau src/client/menu/Breakwater.luau src/shared/Config/BrandAssets.luau tests/menuBus.spec.luau tests/menuScore.spec.luau
stylua --check src/client/menu/AudioBus.luau src/client/menu/Breakwater.luau src/shared/Config/BrandAssets.luau tests/menuBus.spec.luau tests/menuScore.spec.luau
Get-ChildItem tests -Filter '*.spec.luau' -File | ForEach-Object { lune run $_.FullName; if ($LASTEXITCODE) { throw $_.Name } }
```

## Studio verification

Desktop solo, Studio 0.751.0.7511608, 2026-12-30 EAT. Audio revision d86b50f, in the shared tree with unrelated edits. Canonical Edit preflight matched universe 10787650062 and place 85291622942077. Rojo 7.7.1. After the Studio update the reopened place had both exact baseline modules and no Breakwater. Used the scoped sync command above with --apply, backed up both modules and created Breakwater. Verified three matching sources and one of each module before and after Play. Only those modules were synced. No claim that unrelated Studio scripts match the entire local tree.

Client observations are in studio-play.json. The version value 0 is the solo client's game.PlaceVersion, not a release version.

1. In Play, one VF_MenuMusic, no VF_MenuAmbience. The configured asset loaded and played at 64.000 s duration. ContentProvider reported Success for the master, click, volume slider and landing sample.
2. From the client, temporarily zeroed VFVolumeMusic and VFVolumeMaster separately and restored their previous values. Both muted the group. VFVolumeInterface zero muted only UI, leaving VF_Music near 0.385. No profile writes.
3. Observed Sound.DidLoop twice without seeking, 64.005 s apart. Sampled PlaybackLoudness peaked at 271.8 engine units. This verifies a signal and loop continuity at the event level. Listening for a click at the seam and balancing against voice still need a listening pass.
4. Clicked Deploy, confirmed DeadHarbor with VFMenuOpen false and zero music voices. F2, Leave Match, Return to Lobby produced a single playing copy at 2.987 s with nonzero signal. Stopped the test and confirmed Edit. No place save, publish or Git push initiated.

Open checks include speaker and headphone balance, S22, tablet and physical controller. Test a cold start and a lobby return on each. No performance or multiplayer claim.

Rollback only the scoped integration after checking for intervening changes. Restore AudioBus and BrandAssets to the reviewed baseline and remove only the added module and two tests. Leave the restricted upload intact.
