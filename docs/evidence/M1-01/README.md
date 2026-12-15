# M1-01 | 2026-12-15 | Windows PC

IN PROGRESS. Clean main b1973a5. Scope is a Studio training graybox in src/server with R15 spawn, collision, traversal course and target markers. Check in Play, including reset and clean shutdown. Baseline rojo build -o places/b1973a5.rbxl and lune run tests/bootstrap.spec.luau and lune run tests/config.spec.luau passed (22 + 32). M0-02 live plugin sync remains open.

## Result — DONE
Studio 0.750.0.7502041 on Windows, one local player, iPhone 17 Pro landscape simulation, graphics automatic/unmeasured. Git 2.56.0.windows.4, Rokit 1.2.0, Rojo 7.7.1, Lune 0.11.2, Selene 0.33.0, StyLua 2.7.0, luau-lsp 1.71.0, Wally 0.3.2. Blender executable 5.3 present, no new export test.

A01 local build and M0-02 sync PASS. Studio File > Download a Copy before sync to places/Vanta-v3-backup.rbxl (90305 bytes SHA256 FEFC97C8219C347AFFB644AEE7C18829FAF5AC527A520349D654249748E34499). Original place 85291622942077 version 3 had Baseplate, SpawnLocation, no scripts in mapped roots. Local baseline window disappeared during preparation, reopened fresh build. No explicit save to Roblox or publish.

1. Run rojo build -o places/Vanta-Training.rbxl then open and Play. R15 spawned on generated pad. Run tests/Training.studio.luau in Server context. PASS 7 rays, anchored geometry, one spawn, course counts. LoadCharacterAsync returned R15 on pad, same 127 map children. Stop returned clean Edit.
2. Run rojo serve default.project.json outside sandbox (sandbox connection timed out). Studio Rojo 7.7.1 Connect localhost:34872, inspect additions, Accept. Verified Training, Boot and Kernel in owner place plus original Baseplate and SpawnLocation.
3. Play in owner Studio, repeat server test PASS, 126 map children, R15 at (0.71,4.59,1.02). W 1200 ms to (0.71,3.79,-18.26), A 1550 ms then W 1420 ms up steps to (-23.82,8.29,-41.26). Server LoadCharacterAsync reset to (1.07,4.59,-3.34), still 126 children. A07/A08 partial. Server running DevDiagnostics and Training, client boot combat=false, no errors in LogService samples. Stop to Edit. See spawn.jpg.
4. stylua --check src tests and selene src tests (outside sandbox for API cache) passed on gameplay source. No physical device, multiplayer, latency, performance or full movement gate tested. Markers static until M2. Native R15 observed, no override of owner avatar settings.
