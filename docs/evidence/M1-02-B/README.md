# M1-02-B controls review

Baseline and rollback 3fb6699 on main. Studio Edit place 85291622942077, universe 10787650062. Rojo 7.7.1 on 34872. Compared normalized rolling checksums of all 34 mapped scripts before and after sync, no differences. Historical top handoff describes B, latest previous record is F (c985b62). No new art. Reviewed M1-05-F PhoneThird and current Studio panel.

- Run lune run tests/controls.spec.luau (46 baseline). After patch run Get-ChildItem tests/*.spec.luau | ForEach-Object { lune run $_.FullName } (Lune 0.11.2, 22+32+46+9+46+10+10 = 175).
- stylua --check src/client/ControlDesk.luau (2.7.0), selene src/client/ControlDesk.luau (0.33.0, 0 errors or warnings), rojo build default.project.json -o places/M1-02-B.rbxl passed.
- Studio Play, touch enabled 750 × 381. F4 then Tab. Keys.jpg, UIScale 0.94615, no text overflow reported. Bot interrupted early attempts. For isolated menu checks set current Play server Humanoid MaxHealth and Health to 10000, discarded on Stop.
- Virtual mouse activated Reload (simulator pointer offset from intended View), Y, Tab to HUD editor then Backspace. Panel closed, training enabled and Reload R restored. Later verified View capture (...) then F4 closed and re-enabled training. Pointer injection is not a physical finger test.
- F4 Tab then B Down F Down G Down J Down K Down Y Down L Down M Down N Down T Down U Return. Read each InputBinding.KeyCode in ReplicatedStorage.VF_Training. For each InputAction attach temporary Pressed and Released listeners incrementing separate counters. Send each new key once through Studio keyboard input.

|Action|Default|New|Press / release|
|---|---|---|---|
|Evade|X|B|1 / 1|
|Prone|P|F|1 / 1|
|Roll|Z|G|1 / 1|
|Reload|R|J|1 / 1|
|Stow|H|K|1 / 1|
|View|V|Y|1 / 1|
|Shoulder|Q|L|1 / 1|
|Sprint|LeftShift|M|1 / 1|
|Crouch|C|N|1 / 1|
|Aim|RMB|T|1 / 1|
|Pulse|LMB|U|1 / 1|

Old X P Z R H V Q LeftShift C left counts unchanged. F4 Tab Delete Return restored all defaults. Counts measure input dispatch only. Old mouse button suppression and RMB reassignment not measured. Stop removed probes. adb devices showed zero devices. Physical phone, controller and desktop pointer checks remain open.

Studio Edit ran tests/ZeroMultiplayer.studio.luau with a nil-result precondition and three temporary client fields before ev:FireServer(result). Count Settings children containing Binding as keys, record Settings["EDIT HUD"].Visible as tab and inverse Overlay.Visible as closed. Both clients returned 11, true, true. No interaction tested in multiplayer. Run ./tests/Check-ZeroMultiplayer.ps1 docs/evidence/M1-02-B/verified.json. Passed two cycles, observer sprint/slide/dive/prone 59/20/27/56 frames, maximum sampled gap across these modes 107.35 ms. Frame pacing remains open.
