# OPERATOR-01 — operator art review

Status: **IN PROGRESS** (2026-12-24). Original KINETIC candidate **failed** the visual quality gate. Licensed Rocketbox `Male_Adult_04` was validated as a local fallback only. Lobby ZERO and `places/RECOVERY-02-review.rbxl` are unchanged. No upload, publish, or commit.

## KINETIC — REJECTED

Procedural reconstruction of call-sign KINETIC is preserved under `local-work/art-sources/VANTA_FRONT_OPERATOR_KINETIC/`. Actual Blender renders fail the operator gate:

| Check | Result |
| --- | --- |
| Recognizably human adult proportions | Fail — balloon limbs, pinched waist, toy-like body |
| Eyes / face | Fail — toy eyes; crude gaiter block |
| Distorted limbs / clipping | Fail — tiptoe stance, intersecting forms, weak gait |
| Grounded feet | Technical plant only; visual contact still reads as tiptoe |
| Real renders | Present in this folder; they document the failure |

Do not treat earlier READY FOR REVIEW notes as a pass. Do not rebuild KINETIC procedurally in this ticket.

Evidence of the failed candidate remains:

- `KINETIC_front.png`, `KINETIC_threequarter.png`, `KINETIC_rear.png`, `KINETIC_face.png`
- `KINETIC_motion_contact.png`, `KINETIC_tpose_front.png`

## Rocketbox Male_Adult_04 — local fallback review

Director-staged MIT source: `local-work/art-sources/ROCKETBOX_MIT_REVIEW/`. Original FBX/TGA files were not overwritten. Review writes only under `local_review/`.

Blender 5.3 factory-startup import: 4,752 vertices, 8,684 faces, 80 bones, 80 vertex groups, live armature modifier. Native FBX transforms kept (scale 0.01). TGA maps relinked by basename; color sRGB, normal/spec Non-Color, opacity hashed.

| Check | Result |
| --- | --- |
| Native rest pose | Pass — authored civilian: hair, eyes, layered jacket, trousers, shoes; height 1.8686 m; planted Z=0.0000 |
| Face | Pass — rest and idle face close-ups show real eyes, not toy geometry |
| Idle deformation | Pass with limitation — arms leave A-pose; stance widens; idle A/B motion is small |
| Walk deformation | Pass with limitation — stride, lifted foot, opposite steps, arm swing visible on contact sheet |
| Clipping | Open — retargeted idle/walk hands intersect the layered jacket hem/pockets |
| Combat / run / crouch | NOT RUN — director limited this pass to neutral idle/walk |
| Studio integration | BLOCKED — do not replace olive ZERO |

### Review commands

```
& "C:\Program Files\Blender Foundation\Blender 5.3\blender.exe" --background --factory-startup --python "C:\Users\user\Desktop\VANTA_FRONT_AGENT_PACK\local-work\art-sources\ROCKETBOX_MIT_REVIEW\local_review\review_rocketbox.py"
python "C:\Users\user\Desktop\VANTA_FRONT_AGENT_PACK\local-work\art-sources\ROCKETBOX_MIT_REVIEW\local_review\label_contact.py"
```

Log: `rocketbox/review_log.txt`. Idle playback left rest (`IDLE_EVAL hand=(-0.053, -0.006, 0.917)`). Walk mid-frame showed stride (`WALK_EVAL frame=13 foot=(0.086, 0.101, 0.141)`). Planted Z stayed 0.0000 on baked clips.

### Evidence copies

| File | Description |
| --- | --- |
| `rocketbox/Male_Adult_04_rest_front.png` | Native rest front |
| `rocketbox/Male_Adult_04_rest_threequarter.png` | Native rest three-quarter |
| `rocketbox/Male_Adult_04_rest_rear.png` | Native rest rear |
| `rocketbox/Male_Adult_04_rest_face.png` | Native rest face |
| `rocketbox/Male_Adult_04_idle_threequarter.png` | Idle three-quarter |
| `rocketbox/Male_Adult_04_idle_front.png` | Idle front; hands clip jacket |
| `rocketbox/Male_Adult_04_idle_face.png` | Idle face |
| `rocketbox/Male_Adult_04_walk_threequarter.png` | Walk three-quarter |
| `rocketbox/Male_Adult_04_deform_contact.png` | Rest / idle / walk contact sheet |

Local blend/GLB stay in `local-work/.../local_review/` and are gitignored.

## Integration stance

Private Blender review only. Replacing lobby ZERO requires owner approval, a later local rbxl ticket, and a fix or acceptance of the jacket-hand clipping. RECOVERY-02 grounding remains the lobby contract.

## Next steps

1. Director review of Rocketbox rest turnarounds and the idle/walk contact sheet.
2. If accepted as fallback: separate local integration ticket; no publish.
3. If rejected: keep KINETIC prototypes archived and wait for a new original-art brief. Do not resume procedural KINETIC reconstruction unless directed.
