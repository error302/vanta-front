# ARC-7 and footstep audio sources

Original procedural audio for VANTA FRONT. Every file here is synthesized by
`scripts/audio/generate_weapon_audio.py` from sine partials, swept oscillators
and deterministic pseudo-noise. No samples, recordings, marketplace packs or
third-party audio are used. License: original work by error302 Studios.

## Status: source only, the game is silent

No Roblox asset IDs exist for these files. `src/client/GameAudio.luau` keeps
every ID at `0`, so each cue is an explicit no-op and the HUD shows
`AUDIO: SOURCE-ONLY - NO UPLOADED ASSET IDS` for a few seconds. Nothing fakes a
sound. The menu audio in `assets/audio/menu/` is in the same state.

| Folder | Contents |
|---|---|
| `arc7/` | fire local (3), fire world (2), reload start/mag out/mag in/seat, equip, aim in/out, inspect |
| `footsteps/` | concrete, metal, grass, wood, water and default step variants |
| `manifest.json` | path, duration, raw peak and SHA-256 for every WAV |

Format: 48 kHz, mono, 16-bit PCM WAV, peak-normalized to about -3 dBFS so
several voices can mix with headroom. Re-run the generator from the repository
root to reproduce the files byte for byte:

```
python scripts/audio/generate_weapon_audio.py
```

## Registering an uploaded asset

1. Owner approves the file and uploads it to Roblox under the production owner.
2. Record the asset ID, permission and moderation status in
   `docs/ASSET_REGISTER.csv`.
3. Call `GameAudio.Register("<cue name>", <variant>, <asset id>)` from a
   trusted client setup, or replace the `0` in the matching `ids` array in
   `src/client/GameAudio.luau`. Never invent an ID.
4. Verify in Studio that the cue plays once per event, respects the bus volume
   and stops on stow, menu and respawn.

The generator is deterministic: the same script and Python version produce the
same files, so the manifest hashes are a useful regression check.
