# MENU-AUDIO-51 | Undertow

READY FOR REVIEW. Mohammed rejected the commercial feel of Breakwater. The new 72-second instrumental is a local listening candidate. No upload, credit use, publication, runtime replacement or permission change. The original game still uses the restricted Breakwater master, ID 106387592230229. See [provenance and previous checks](../MENU-AUDIO-48/README.md).

## Listen and reproduce

Local listening file `Undertow.mp3`, stereo 256 kbps. The PCM master is `Undertow.wav`. The render source is [undertow.py](../../../scripts/art/undertow.py). From the canonical root, using the existing Python, NumPy, SciPy and FFmpeg installations, run

```powershell
python scripts/art/undertow.py
ffmpeg -i docs/evidence/MENU-AUDIO-51/Undertow.wav -codec:a libmp3lame -b:a 256k -metadata title=Undertow -metadata artist="VANTA FRONT" docs/evidence/MENU-AUDIO-51/Undertow.mp3
ffmpeg -i docs/evidence/MENU-AUDIO-51/Undertow.wav -af ebur128=peak=true -f null -
```

Original synthesis, 24 bars at 80 BPM, seeded noise, no external samples. A descending C sharp, G, F sharp phrase sits over a pulsing bass, detuned sustained notes, low drums and a filtered wash. The pulse thins out around 36 seconds, returns at 48 seconds and leaves room for the downbeat. The delay and room tails wrap across the seam. Existing local CC0 tracks were catalogued, but this direction uses a custom motif and mix.

Measured 3,175,200 stereo frames at 44.1 kHz, 16-bit. Integrated −16.2 LUFS, range 2.6 LU, true peak −3.2 dBTP. [PCM checks](master.json) found zero clipped samples. The end-to-start differences of 205/284 counts are under the left/right 95th percentile adjacent-sample changes of 318/328. Mono fold-down lost 0.56 dB RMS. Auditioned a mono extract spanning the final two seconds and first six seconds plus 47–54 s. Full stereo listening, engine transcoding and physical hardware remain open.

## Existing playback

Verified canonical desktop Studio in Edit on baa0454 with concurrent changes. Identity, Rojo check and a dry comparison of AudioBus, BrandAssets, Breakwater and MenuApp all passed, same=4. In solo, [the existing track](current-playback.json) played once at a group gain of 0.385. Temporarily setting either VFVolumeMusic or VFVolumeMaster to zero muted the bus. Restored both. Deploy produced zero lobby voices. F2, Leave Match and Return to Lobby restored one playing voice with signal and no WharfSteam outlets. Returned to Edit. MenuApp currently destroys the music handle on exit. A gradual fade has not been implemented or verified. No changes to the shared mixer, effects, gameplay or UI code.

`lune run tests/menuScore.spec.luau` reported 512 steps and 862 events for Breakwater. `lune run tests/audio.spec.luau` passed 285 checks and `lune run tests/matchAudio.spec.luau` passed 28. These cover existing audio. The 69-suite run for HARBOR-50 preceded the offline score.

Next obtain owner listening feedback and separate upload approval. If selected, confirm the master digest and permission, then test the approved asset in Studio, including an uninterrupted loop, fade, mute, rapid deploy/return and phone speakers. Keep the restricted Breakwater asset intact. Discarding the audition requires no runtime rollback.
## Dec 30 owner-approved integration, 19:38 EAT
Owner approved audition and exact private upload/test. WAV digest matched master.json. Creator Dashboard confirmed successful upload 95697479932853 under the existing creator account; restricted with public surfacing off; granted only canonical Vanta Front universe 10787650062. Old Breakwater still preserved on Roblox as rollback. No public publish or spend.
Canonical Studio initially in Play, stopped to Edit and verified exact place 85291622942077 and old source matched the expected baseline. Rojo was offline so only BrandAssets was synced through scoped Studio MCP; no unrelated source synced. Local change: menuMusic ID in src/shared/Config/BrandAssets.luau and expected ID in tests/menuBus.spec.luau. Readback same=1. MenuBus, audio (285 checks), matchAudio (35 checks) passed. Studio actual lobby sound loaded, 72 seconds, one looped playing voice, position advanced 13.141→14.656s with positive PlaybackLoudness. Client mute gain 0 and restored 0.385; near-end seek looped to 0.976s; settings restored. Studio left in Play lobby for owner audition. Device listening, actual deploy/return retest and fade remain unverified; no publish. Evidence: undertow-studio-playback.json, undertow-loop-mute.json, studio-rollback/.
