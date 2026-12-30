# HARBOR-50 | Crosswind at the service wharf

READY FOR REVIEW on 677c2f5 plus local changes. Canonical 85291622942077 in Windows Studio, solo Dead Harbor Relay, ZERO, Medium. [Reference register](../../ENVIRONMENT_REFERENCES.md). Reused Roblox's built-in smoke_main.dds, already used by FieldBurst. No downloads or new lights, geometry, render loops or server work. The only new motion comes from native emitters fixed to existing stacks and funnel, drifting with the rain. Four emitters at four particles per second, two on touch, with a maximum four-second lifetime.

## Matched Studio client comparison

In solo test only, place the root at (-25, 3.65, -77) and face north. Compare the same deployed client with WharfSteam disabled and cleared, then enabled and warmed for 3.8 s. Use V and reverse the order for TPS. Collect RenderStepped deltas over four seconds per condition. Local native captures are fpsBefore.jpg, fpsAfter.jpg, tpsBefore.jpg and tpsAfter.jpg. The camera, preset and clock matched within each pair. Clouds, rain and match HUD continued to animate.

| Condition | Frames | FPS | p95 ms | Worst ms |
|---|---:|---:|---:|---:|
| fpsBefore | 240 | 59.76 | 19.00 | 32.65 |
| fpsAfter | 241 | 60.00 | 18.59 | 19.80 |
| tpsAfter | 235 | 58.73 | 20.21 | 26.60 |
| tpsBefore | 220 | 54.98 | 20.96 | 64.54 |

The warm outlets separate the three roof stacks from the sky, above the reticle and operator. The effect is subtle behind the crane. Short stationary windows do not prove an FPS gain or stable performance in combat. One frame exceeded 50 ms with the effect off. S22 unavailable, no attached ADB device. Repeat both perspectives on S22 with the same Medium preset and a sustained traversal before acceptance.

## Lifecycle and regression

- Observed 0 emitters and outlets in lobby, 4/4 in deployed Medium. Temporary client changes to Low, reduced motion and menu open each removed all emitters and attachments. Restoring each returned 4/4. Removing one stack returned 3/3 then 4/4 on insertion. Four more reduced-motion cycles ended at 4/4. Full scene removal and physical touch are unverified.
- Ran `python scripts/studio/sync_studio_mcp.py --identity-only`, `.\Start-VantaRojo.ps1 -Check` and `python scripts/studio/sync_studio_mcp.py --only src/client/HarborStorm.luau --only src/client/HarborQuality.luau`. 3/3 including HarborHorizon before, 2/2 edited files after, in Edit. No publication.
- `lune run tests/HarborQuality.spec.luau` passed 172 before and 194 after. `selene src/client/HarborStorm.luau src/client/HarborQuality.luau tests/HarborQuality.spec.luau` clean. `python tests/test_canonical_workspace.py -q` passed 8. All 69 Lune specs passed as in [the movement pass](../MOTION-49/README.md). [Measurements](metrics.json).
