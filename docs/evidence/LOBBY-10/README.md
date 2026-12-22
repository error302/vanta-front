# LOBBY-10 • Dead Harbor lobby review

READY FOR REVIEW. Local work on codex/harbor-gameplay from clean 301ea9f. Windows Studio desktop, single client, 873 × 484 logical viewport in baseline. The supplied text relocates Deploy to the lower right and centers the operator. Logo remains provisional. No spending, publishing or new asset imports.

[Original](Studio-Before.jpg) · [Layout](Studio-Layout.jpg) · [Open berth](Studio-Berth.jpg) · [Nova](Studio-Nova.jpg) · [Final composition](Studio-Final.jpg) · [Studio video](Deploy.mp4)

## Verification by stage

- MENU-01 and MENU-02. Map07 baseline and Lobby10 layout. Map07 was the available earlier local editor. The menu suite on Map08 passed 171 checks. Lobby10 revealed a clipped thumbnail row and interference between Deploy and the old off-center camera. Armory, Screens, MenuApp and MenuTheme now share a compact header and smaller Play presentation.
- MENU-03. LobbyStage builds the berth above play, with no collidable scenery. ZeroPreview and CyberRig reuse the game rig with procedural breath and a periodic inspection. Lobby13 capture shows the final camera framing. The two owned operator previews still use CyberArc. Other guns and skins have no approved matching preview here.
- MENU-04. Lobby11 keys 1–7 opened Play, Loadout, Operators, Career, Challenges, Store and Settings. Faction 2 → Equip → Play set VFOperator to op_nova. Session only. No purchases tested.
- MENU-05. MenuService limits pairing to the same Studio server. Wait for Player → [queued](Studio-Queue.jpg) → Cancel returned VFQueue to idle and kept VFDeployReady nil. Deploy retains immediate solo entry. First deployed player determines the PvP playlist.
- MENU-06. F2 → Leave Match → [confirm](Studio-Confirm.jpg) → Stay retained DeadHarbor. Three solo leave and redeploy loops on Lobby11 returned nil deployment and Scriptable camera in [Play](Studio-Return1.jpg), then DeadHarbor and Custom camera in [gameplay](Studio-Deploy1.jpg). One VF_Menu remained. [Initial field](Studio-Field.jpg). LeaveMatch uses the same server membership removal as results.
- MENU-07. Lobby13 video covers Deploy, pause, confirmation, lobby and redeploy. Studio reported no capture warnings. ffprobe duration 10.154 s. DeployScreen uses indeterminate readiness until server admission. Existing AudioBus lifecycle remains in use. The built-in chat hint can appear briefly in the recording. No separate audio verification.
- MENU-08. Lobby13 accepted F2 on death. Pause stayed visible across respawn but an input query reported enabled. Lobby14 guards the input context and queued triggers with VFMenuOpen and adds three checks to inputs.spec.

## Rebuild and checks

Use a fresh tag in both commands because BuildHarbor protects previous bakes. Lobby14 was built with Rojo 7.7.1 and Lune 0.11.2.

~~~powershell
rojo build default.project.json -o places/Lobby14.rbxl
lune run tests/BuildHarbor.luau Lobby14
Get-ChildItem tests/*.spec.luau | ForEach-Object { lune run $_.FullName Lobby14 }
selene src
stylua --check src
git diff --check
~~~

31/31 Lune suites passed via a Python subprocess loop equivalent to the PowerShell suite command. Inputs passed 69 checks. Selene 0.33.0 clean, StyLua 2.7.0 clean. Git emitted Windows line ending warnings.

## Remaining acceptance

Open places/DeadHarbor-Lobby14.rbxl in Studio. Start Server & Clients with two players. Queue one, cancel, then queue both. Verify the assigned rotation and mode in both clients. Add a third player before testing departure so two remain in PvP. With just one left the existing MatchService returns to solo. Finish a match, check the results and Play Again, then repeat through the rotation. Test timeouts, disconnect, mobile landscape and controller focus, performance and repeated camera/audio cleanup. Cross-server matching is disabled. No multiplayer, device, public release or final art approval implied.
