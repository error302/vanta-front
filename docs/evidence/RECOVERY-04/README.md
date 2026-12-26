# RECOVERY-04 | READY FOR REVIEW

Base b51e496, existing dirty harbor and movement changes preserved. Canonical Studio solo Play with the average_windows device at 1366 × 768. Private captures in local-work/RECOVERY-03. RestBefore and PickBefore show the unarmed ZERO and unavailable trial picker. MotionBase follows W, Shift and C, with Humanoid.VFMode reporting Walk, Tactical and Slide.

Scope is the existing Studio trial inventory, loadout UI and local lobby presentation. No live entitlement changes.

## Reproduce

1. Run `python scripts/studio/sync_studio_mcp.py --identity-only` and `.\Start-VantaRojo.ps1 -Check`. Tested in the canonical Edit session, 10787650062 / 85291622942077 with Rojo 7.7.1 on 34872. Check Studio sources against the working tree before applying any change. This test used the existing sync script with individual `--only` paths, backup directories under local-work/RECOVERY-03 and a second dry comparison.
2. In solo Play choose Loadout, Change Weapon, Zenith and return to Play. Check the bench, carried primary and kit name. Deploy to Dead Harbor. Observed sr_01 on the player and Humanoid with five rounds. The shared trial gameplay shell still differs from the menu marksman model. Fourteen existing entries are available in canonical Studio only or offline Studio. Trial selections stay in session. No additional arsenal or live unlock.
3. Select ARC-7, Gunsmith, Prism Reflex and Compensator. VFArcBuild reached 10 and the active socket stayed open. Restore factory after tests. Only ARC-7 has six editable sockets. Other primary types reuse the authored shells and variants, with shared models within a class. The gallery and ZERO show the primary even when the starting slot is secondary. NOVA and the mesh fallback keep their prior props.
4. In Play use W, Shift then C. Sampled Humanoid VFMode and WalkSpeed reached Tactical 31 and Slide 33. A, Shift then X reached Tactical 31 and Dive 29. Right mouse reached Focus / 13 with FOV 59. Inspect the three different housings in FocusOpen, FocusPrism and FocusWide. The existing HUD dot stays centered. F2, Leave Match, Return to Lobby cleared VFDeployReady, restored lobby FOV 34 and allowed another deployment. Restored build 0. WalkSpeed is a property, not measured travel speed. This does not certify frame pacing or input latency.
5. Galaxy S22 Ultra landscape simulator 772 × 360. Compare S22Kit and S22Optics with S22KitAfter and S22OpticsAfter. S22LobbyAfter shows separate squad and deploy targets. Selected Flicker and observed smg_01. Selected Prism, observed 1, returned to 0, Done and Back reached Play. The compact layout scrolls classes and puts the six sockets on the right.

## Evidence and boundaries

Final canonical comparison matched all 11 runtime scripts. In a fresh solo Play run, the human ZERO had a single primary view model and no VF_Startup overlay. Sampling its pivot 24 times at 0.1 second intervals measured a 0.0661 stud vertical range. ArmedFinal and PrismAfter capture that revision.

All named images are private Studio JPEG captures in local-work/RECOVERY-03. Compare RestBefore and HarborAfter, PickBefore and LoadoutAfter. PickerAfter, SocketAfter, ZenithAfter, ZenithDeploy and ReturnLobby cover the session flow. OwnerClipReview.jpg samples the supplied 47-second recording separately. No generated art was substituted for Studio.

Ran Lune on inputs, HarborQuality, TrialArsenal, ArcBuild, menu, motion, momentum, controls, MapBallot, recoveryPicker and ProfileSchema via `lune run tests/<name>.spec.luau`. Passed including 729 builds and 13,122 swaps. Selene on changed scripts and git diff --check passed. Working tree includes pre-existing harbor, controls, HUD, server, tests and documentation changes. Preserve those on rollback. PulsePreOptics.luau holds the pre-edit working source. The index patch isolates the sight changes from the other Pulse work.

Private art register supplement. Existing human ZERO 117912996699104, VF_Cyber.CyberArc, the existing marksman preview, CuratedHarbor and HarborFreight reused locally. ForgeGUI free plan with auto-publish off produced kit.png under local-work/art-sources/ModeIcons and PNG exports for loadout, operators, squad and settings. Review green edges before integration. No new Roblox asset, permission change, publication or payment.

ECHO-05 BLOCKED. Even after restarting Studio, get_permissions reported an empty upload directory list. Recheck in the canonical session before considering only the two approved private images. Previously reported 203785492 asset type mismatch still appeared. Check real-device touch, multiplayer and reconnect separately. Review the gameplay shell, hand contact, reload, bot presentation, lane signage, damage feedback and movement timing before release. The proposed Roblox-themed special remains a design idea.
