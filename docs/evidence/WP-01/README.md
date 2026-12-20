# WP-01 audio sources: CC0 track selection | IN PROGRESS

Offline source acquisition for the audio ticket WP-01 (original audio sources, variations, tails and rights). Date 2026-12-20. No Roblox upload, registration or publish has been done.

## Source and license

Pack: "Dark Sci-Fi Audio Pack" by SRG774 (Ball Logic), published on OpenGameArt. License: CC0 1.0 Universal (public domain dedication). No attribution required, commercial use permitted.

Source page: https://opengameart.org/content/dark-sci-fi-audio-pack
Files: https://opengameart.org/sites/default/files/

## Selected files

All eight files are stored under `assets/audio/cc0/` and listed in
`assets/audio/cc0/manifest.json` and `docs/ASSET_REGISTER.csv` with SHA-256.

| File | Duration | Intended use |
|---|---|---|
| vf_cc0_title.mp3 | 425.6 s | Main screen menu loop (menu music) |
| vf_cc0_airy.mp3 | 64.0 s | Open atmosphere (menu ambience) |
| vf_cc0_hover.mp3 | 1.57 s | UI selection tick |
| vf_cc0_victory.mp3 | 5.88 s | Win jingle / match result stinger |
| vf_cc0_sector.mp3 | 56.9 s | Ambient alien theme (gameplay bed) |
| vf_cc0_pulse.mp3 | 71.1 s | Rhythmic heartbeat (gameplay bed) |
| vf_cc0_urgent.mp3 | 56.9 s | Driving pulse (gameplay bed) |
| vf_cc0_transmission.mp3 | 94.0 s | Cinematic (gameplay bed) |

## Loop analysis (measured)

First-sample and last-sample correlation was measured for each track. None of
the long tracks loop seamlessly (correlation near zero), so Roblox
`Looped = true` would click at the seam. The OpenGameArt page recommends a
slight crossfade for looping. Treat these files as one-shot beds and UI/victory
stingers unless a crossfade is authored or a seamless loop is selected.

## Alternatives considered

- Kenney "Sci-fi Sounds" (CC0, https://kenney.nl/assets/sci-fi-sounds)
- SFXMint Sci-Fi & Cyberpunk collection (CC0 1.0, https://sfxmint.com/free-music/scifi-cyberpunk)
- Soundza "Sci-Fi & Cyberpunk Music" pack (CC0 origin, https://soundza.com/packs/sci-fi-and-cyberpunk-music)
- Incompetech tracks (CC BY 4.0, attribution required)
- Pixabay music (Pixabay Content License, attribution not required but Content ID claims possible)

The Dark Sci-Fi pack was chosen because it is a single coherent CC0 bundle that
also covers UI and victory SFX, which matches the current menu and match
feedback needs.

## Next steps

1. Owner uploads the files under the production owner.
2. Register the Roblox asset IDs: `GameAudio.Register` for gameplay cues, and
   the `BrandAssets.Audio` ids for `menuMusic`, `ambience` and `hover`.
3. Map the files to their intended uses: title -> menu music, airy -> menu
   ambience, hover -> UI hover cue, victory -> victory stinger, sector/pulse/
   urgent/transmission -> gameplay beds on the MUSIC/ENVIRONMENT buses.
4. Loop the menu music with a crossfade or select a seamless loop.

A pure source mapping module src/shared/Cc0Audio.luau records the cue to file paths (menuMusic, ambience, hover, victory, gameplayBed) and `tests/audio.spec.luau` verifies the mapping and that each file exists on disk.

Runtime for these files is honestly silent until the IDs are registered, per
the existing source-only workflow.



