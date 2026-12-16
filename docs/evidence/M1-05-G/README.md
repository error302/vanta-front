# M1-05-G frame timing

Baseline c113e08, local main, Studio Edit 85291622942077 / 10787650062. Keep the original place. Use ./Start-VantaRojo.ps1 -Check, compare scripts and execute tests/ZeroMultiplayer.studio.luau in Edit plugin context. The two clients warm for 30 frames. Archive workspace:GetAttribute("VF05DResult") without the true prefix as JSON then clear it after confirming both VF05D scripts are gone. Run ./tests/Check-ZeroMultiplayer.ps1 docs/evidence/M1-05-G/before.json and repeat with after.json. Both passed two movement cycles including remote pose visibility.

RenderStepped ms after warm-up, including waiting for peer. Intervals use os.clock at Camera to Camera+2 and Character to Character+2. Other work at the same priorities can contribute. These are wall times, not isolated CPU, GPU or physical device measurements.

|Build|Client|Frames|Median|p95|Max|Camera interval median|Peer interval median|
|---|---|---:|---:|---:|---:|---:|---:|
|before|actor|172|79.40|102.86|119.18|2.32|1.33|
|before|observer|297|52.63|77.14|83.41|1.68|1.39|
|after performance edits|actor|181|67.91|87.80|100.67|1.18|0.28|
|after performance edits|observer|457|30.74|51.72|59.44|0.89|0.67|

A single pair cannot establish causality. Studio shared host load and window focus were uncontrolled. Studio later returned blank 3D captures in both solo and Edit until the existing window was activated. The after run preceded the controls and top inset changes. Desktop foreground solo 1251 × 484, standing at spawn for 120 RenderStepped events after controls changes, median 25.12 ms, p95 28.57 ms, max 34.28 ms. Separate workloads. No hardware signoff. Repeat foreground with separate machines and profile the slower actor. Check turning around to a previously hidden peer. Range.jpg and Controls.jpg are Studio phone simulation, not device captures.
First combined build repeat final.json had two clients but neither client returned a report. Checker failed because the observer record was missing. This is an incomplete run, not proof that ZERO was absent.
Combined build retry.json passed the same checker, two cycles. Studio logged a slow HumanoidRootPart wait in the fixture during startup. No established cause for the preceding missing records. Actor 387 frames, median 48.67 ms, p95 68.26, max 261.29. Observer 143 frames, median 98.70, p95 125.50, max 181.41. This invalidates any claim of a stable improvement. Timing includes warm peer wait. Four Studio processes on the host. Compare on separate hosts with consistent foreground and quality before acceptance. Temporary scripts and result attribute removed. Final Edit checksum comparison matched all 34 sources.
