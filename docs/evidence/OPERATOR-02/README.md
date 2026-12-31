# OPERATOR-02 — simian explorer / android fallback

Status: **REJECTED** (2026-12-24). Director rejected the NACRE three-quarter render. Sketchfab download stayed blocked. Rocketbox, KINETIC and NACRE sources are preserved. No upload, publish, or commit. Lobby ZERO unchanged.

## Simian source check

Publisher: [ape monkey character by edu](https://sketchfab.com/3d-models/ape-monkey-character-98dc70b13e1546b392e17aebdca9a169) (`@edovvsky`), published 2022-12-25.

| Check | Result |
| --- | --- |
| License | CC Attribution 4.0 on the publisher page and Sketchfab API |
| Downloadable flag | API `isDownloadable=true`; 23,912 faces; 11,958 verts; tagged rigged-character |
| Animation | API `animationCount=0` |
| Actual download | **BLOCKED** — download API returned HTTP 401 without credentials; browser Download opened a Sketchfab login wall |
| Mesh/rig in Blender | NOT RUN — file never obtained |
| Credentials | Not used |

Attribution if the file is later obtained: edu (@edovvsky), *ape monkey character*, CC BY 4.0, Sketchfab. Full note: `SIMIAN_SOURCE_VERIFICATION.txt`.

## Fallback: NACRE android

Original ceramic-and-carbon android explorer built in local Blender 5.3 after the download block. Outputs: `local-work/art-sources/VANTA_FRONT_OPERATOR_NACRE/`.

| Check | Result |
| --- | --- |
| Front / three-quarter / rear stills | Present; real Cycles renders |
| Grounded pose | Pass — planted lowest Z = 0.0000 |
| Connected limbs | Pass on the latest rebuild |
| Clean proportions / premium materials / expressive face | **Fail** — primitive block assembly, toy face, crude hands and boots |
| Clipping | No major limb/torso intersection visible; face visor intersects the head poorly |
| Neutral idle | **NOT RUN** — art is not clean enough |
| Rig | `NACRE_RIG` named bones exist; meshes are not skinned yet |

### Evidence

- `NACRE_rest_front.png`
- `NACRE_rest_threequarter.png`
- `NACRE_rest_rear.png`
- `NACRE_rest_face.png`
- `build_log.txt`

Command:

```
& "C:\Program Files\Blender Foundation\Blender 5.3\blender.exe" --background --factory-startup --python "C:\Users\user\Desktop\VANTA_FRONT_AGENT_PACK\local-work\art-sources\VANTA_FRONT_OPERATOR_NACRE\build_nacre.py"
```

## Next

Do not start idle until the rest turnarounds read as a premium explorer, not a block mannequin. Do not replace lobby ZERO. If the owner later provides Sketchfab download access, the ape file can be reviewed separately without overwriting NACRE.
