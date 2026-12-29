# MENU-AUDIO-48 | READY FOR REVIEW, Studio integration pending

Based on 12971a3 after parking MOTION-47. DeepSeek's earlier audio patch touches AudioMixer and GameAudio. This candidate touches neither. No changes to MenuApp, settings, progression or any match files. Studio was occupied in Play with input outside the automated sequence. No interruption, uploads, purchases or publish.

## Listen

- Breakwater-studio-mix.wav is the intended master. Breakwater.mp3 is a 256 kbps listening copy. Original synth, bass, pad, drum and noise parts from master.py, seeded at 302, with the Luau event list. 64 s, 32 bars at 120 BPM, stereo 44.1 kHz, −15.9 LUFS integrated, −6.5 dB true peak. It needs an authorized Roblox audio upload and a verified BrandAssets.Audio.menuMusic ID before the WAV can play in the experience.
- Breakwater-runtime-preview.mp3 approximates the no-upload fallback locally. It uses the same Luau score with the installed Roblox volume slider, jump and landing effects and existing Kenney CC0 click (AUDIO-43). Timing is rendered offline and the EQ is approximate. Do not redistribute or upload the sample preview. No claim of live audio acceptance.
- The menu had no registered music or ambience. The old fallback combined a G minor pulse, ping and slow falling bed. bass.mp3, electronicpingshort.wav and snap.mp3 were absent from the installed content/sounds folder inspected. Missing local files alone do not prove a live fetch failed.

No direct ElevenLabs connector was found. A text-only quote through Higgsfield for elevenlabs_music_v2_5 was 9.31 credits for 64 seconds. No generation requested. The arrangement follows the existing procedural Luau workflow.

## Integration

The four-file candidate and render sources are under local-work/pending-patches/MENU-AUDIO-48. Base AudioBus blob f7684eb08e38ed39224396c196f9377794783d36. See manifest.txt and tests.txt. Only apply to the checked base with a free canonical Edit session and no competing edits.

```powershell
python scripts/studio/sync_studio_mcp.py --identity-only
.\Start-VantaRojo.ps1 -Check
python tests/test_canonical_workspace.py -q
python scripts/studio/sync_studio_mcp.py --json --only src/client/menu/AudioBus.luau
git hash-object src/client/menu/AudioBus.luau
$p = "local-work/pending-patches/MENU-AUDIO-48"
git apply --check --whitespace=error "$p/candidate.patch"
selene local-work/pending-patches/MENU-AUDIO-48/src/client/menu/AudioBus.luau local-work/pending-patches/MENU-AUDIO-48/src/client/menu/Breakwater.luau local-work/pending-patches/MENU-AUDIO-48/tests/menuScore.spec.luau local-work/pending-patches/MENU-AUDIO-48/tests/menuBus.spec.luau
Push-Location $p
lune run tests/menuScore.spec.luau
lune run tests/menuBus.spec.luau
Pop-Location
python "$p/master.py"
```

Only after Edit readback matches the base, run `git apply --whitespace=error "$p/candidate.patch"`. Check both modules by readback, including duplicates. Rerun all specs and Studio Play. Check two complete loops, cue timing and volume against announcer, master/music/interface mute, leaving the lobby, reentering, and low-device cost. Undo only by checked reverse of this patch. Mock tests simulate playback calls and cleanup, not engine decoding or actual loudness.
