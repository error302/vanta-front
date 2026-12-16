# ZERO locomotion review

Baseline and rollback 26c0752. Studio solo on place 85291622942077, universe 10787650062, simulated 750 × 381 landscape, keyboard input. Rojo 7.7.1 at 127.0.0.1 port 34872. After Play all 32 mapped sources matched Edit. No push or publish.

Run lune run on each tests/*.spec.luau. Bootstrap 22, config 32, controls 20, momentum 9, motion 46, practice 10, ZERO 10. Total 149. Selene and stylua --check on changed scripts passed. rojo build default.project.json -o places/M1-05-C.rbxl passed for the local script build.

Start at (-47,3.8,-23), face -Z in the motion lab. Log VFMode and rounded WalkSpeed on changes. Wall contact can produce Crouch instead of Slide, as seen twice. Recenter before each trial.

- W 730 ms, X 100 ms, release X 140 ms, P 95 ms, release P 710 ms, release W. Tactical 19 → Dive 23 → Prone 5. ZeroLow.jpg shows the resulting gameplay view. ZeroProfiles.jpg groups captured third-person suit poses on a temporary client platform with HUD hidden and separate props excluded. These captures precede the final slide hip correction.
- Final build. W 760 ms, C 365 ms, P 95 ms, release P 70 ms, release C 540 ms, release W. Walk 14 → Tactical 20 → Slide 25 → Prone 11. Sampled LowerTorso.Y minus root.Y each RenderStepped. Maximum positive delta during prone after slide 0.00000746 studs. Slide sample -2.638, prone -2.987. This measures pelvis continuity in one run only.
- Rise with P and switch to first person with V. W 690 ms, X 100 ms, release 90 ms, P 85 ms, release 100 ms, P 80 ms, release 560 ms, release W. Walk 14 → Tactical 19 → Dive 23 → Tactical 24 → Walk 17 → Idle 14. FOV settled at 80.
- Returned to Edit. Remote avatar presentation, latency, controller and real phone input remain unverified.
