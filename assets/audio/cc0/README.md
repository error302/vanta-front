# Dark Sci-Fi CC0 audio sources

Eight tracks from the OpenGameArt "Dark Sci-Fi Audio Pack" by SRG774 (Ball Logic),
released under CC0 1.0 Universal (public domain dedication). The pack page is
https://opengameart.org/content/dark-sci-fi-audio-pack. CC0 requires no
attribution and permits commercial use.

## Status: source-only, no Roblox asset IDs

No Roblox asset IDs exist for these files yet. `docs/ASSET_REGISTER.csv` lists
each file with its SHA-256. The runtime stays honestly silent for these files
until the owner uploads them and registers the IDs.

| File | Duration | Use |
|---|---|---|
| vf_cc0_title.mp3 | 425.6 s | Main screen menu loop (menu music) |
| vf_cc0_airy.mp3 | 64.0 s | Open atmosphere (menu ambience) |
| vf_cc0_hover.mp3 | 1.57 s | UI selection tick |
| vf_cc0_victory.mp3 | 5.88 s | Win jingle |
| vf_cc0_sector.mp3 | 56.9 s | Ambient alien theme (gameplay bed) |
| vf_cc0_pulse.mp3 | 71.1 s | Rhythmic heartbeat (gameplay bed) |
| vf_cc0_urgent.mp3 | 56.9 s | Driving pulse (gameplay bed) |
| vf_cc0_transmission.mp3 | 94.0 s | Cinematic (gameplay bed) |

All files are MP3, 44.1 kHz, stereo. None of the long tracks loop seamlessly
(first and last samples do not match), so looping them requires a crossfade
or a separate seamless loop; treat them as one-shot beds unless a crossfade
is authored.

`manifest.json` holds the path, duration and SHA-256 for every file.
Re-check the hashes after any download or edit.
