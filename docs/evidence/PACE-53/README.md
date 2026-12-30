# PACE-53 | READY FOR REVIEW

Desktop solo, one canonical Studio instance, Ryzen 7 5800U with Radeon Graphics. Base 9784e05 plus the existing shared changes, including HUD, map, profile and server work. All runtime tests exercised that integrated tree. No server, account or saved preference changes. No added art, music or external dependencies. Local captures stay out of Git.

## Verification

- `python scripts/studio/sync_studio_mcp.py --identity-only`, `.\Start-VantaRojo.ps1 -Check`, `python tests/test_canonical_workspace.py -q`. Edit universe 10787650062 / place 85291622942077. Rojo 7.7.1, 8 checks pass.
- `python scripts/studio/sync_studio_mcp.py --only src/client/Footwork.luau --only src/client/MovementFX.luau --only src/client/TrainingView.luau --only src/client/CyberView.luau --only src/client/HarborStorm.luau --only src/client/HarborQuality.luau --only src/client/Pulse.luau --only src/client/FinalShot.luau --only src/client/ResultReceipt.luau --only src/client/DeathReview.luau --only src/client/TrainingTouch.luau --only src/client/RangeMap.luau --only src/client/HarborOpponents.client.luau --only src/shared/ResultProgress.luau --only src/server/TrainingSession.luau --only src/server/MatchService.luau --only src/shared/ArenaLayout.luau --only src/shared/ArenaScenery.luau --only src/shared/WeaponFeel.luau --only src/shared/ZeroMotion.luau --only src/shared/ArenaLandmarks.luau --only src/client/ArenaPresentation.luau` named read-only source check. Initial 21 plus ArenaPresentation. Final 22/22.
- `selene src/client/ArenaPresentation.luau src/client/HarborStorm.luau src/client/HarborQuality.luau src/client/Footwork.luau src/client/CyberView.luau src/shared/ZeroMotion.luau src/shared/WeaponFeel.luau tests/HarborQuality.spec.luau tests/stride.spec.luau tests/weapon.spec.luau src/client/Pulse.luau` Selene 0.33.0 clean. Lune 0.11.2, serial `lune run <file>` for all tests/*.spec.luau, 69 passed. Quality 209 checks, stride 6167, weapon 1168.
- Deploy Solo Relay in Dead Harbor, ZERO, north-facing Quay spawn, clock 17.1397, 1251x484 viewport. Use the two input sequences in metrics.json. Numbers are waits in milliseconds, + and - denote down and up. Low uses the existing 16.92 clock. The route starts sampling on actual horizontal motion. A separate minute loops the second sequence and reacquires the character across respawn. Count rendered time alive, deployed and outside the menu. RenderStep Last+5, frame rate from count over sum of dt, percentiles nearest rank in ms. Engine Stats mean times are seconds. See the repeatable Studio sampler in this directory.
- One pass each, no thermal control. Start positions differed in height by 0.40 studs in the short runs. Minute spawns and camera paths varied. The FEEL-52 minute is a historical reference. CPU and GPU times overlap. The performance goal remains open.

## Changes and boundaries

1. Refined sign visibility against the current lens, with margins for a strafe and camera pan. Existing label instances carry the route number and full name. At the end of the final short route 14/48 static surface GUIs in VF_Environment were enabled. Quay, Exchange and North Shed identifiers appeared on 8, 11 and 13 labels respectively. Unchanged map collisions and server paths.
2. Under sustained Medium load, two consecutive 1.25 s windows below 58 FPS reduce cloud, water and optional bloom/sun rays. Three more slow windows drop harbor shadows. This lowers contrast and ground shading when active. Restore on preset change or leaving the deployment. High retains its shadow setting. Low drops harbor shadows from the start. No FPS cap or user preference modification. Short in-game rendering trials favored optional post effects over removing material variety. A shadow-off comparison is in local check.jpg. Lobby-only and interrupted sweeps were discarded. Timing trials are directional, no isolated causal claim.
3. ZERO uses the free leg at takeoff, ankle articulation at the rig pivots and faster jump/landing transitions. Torso, foot locks, camera controls and server physics retained. Reuse transition history, idle reload pose and reload markers. Update crosshair strokes only on state changes.
4. Surface-oriented impact streaks use the existing pool, slow across the plane and clear on expiry. Late replies only refine a nearby live effect. No outcome or cadence changes. The server reply lacks a shot identifier, so the distance check cannot disambiguate two rapid shots to the same spot. In a native left mouse burst at the spawn wall the Studio client observed up to two trails, six sparks, one muzzle flash, zero markers and zero remaining visible sampled effects (451 frames). This was the first build before the idle HUD optimization. No live peer hit or headshot test.

## Measured play

The short route changes camera with V and exercises forward/reverse and lateral movement, jump, prone, tactical sprint and slide. The longer input loop alternates walking, strafing, prone and view changes. "Prior minute" is from FEEL-52, before this pass. Short routes and the interim minute precede the final local edge visibility fix. The last two minutes include that fix.

| Trial | Frames | FPS | First | Third | p95 ms | p99 ms | Max ms | >50 ms |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Short before | 666 | 53.71 | 54.76 | 53.35 | 21.47 | 22.74 | 33.15 | 0 |
| Short Medium | 709 | 57.16 | 57.32 | 57.11 | 20.20 | 22.76 | 25.82 | 0 |
| Short Low | 732 | 58.99 | 58.96 | 59.00 | 19.49 | 21.83 | 25.51 | 0 |
| Prior minute | 3256 | 54.26 | 53.67 | 54.86 | 22.13 | 24.70 | 61.69 | 1 |
| Minute with shadows fallback | 3448 | 57.45 | 57.51 | 57.39 | 20.52 | 25.48 | 48.25 | 0 |
| Minute with effects fallback | 3477 | 57.95 | 58.22 | 57.65 | 20.28 | 22.66 | 50.13 | 1 |
| Final minute Medium | 3529 | 58.80 | 59.18 | 58.35 | 19.39 | 21.58 | 29.99 | 0 |
| Final minute Low | 3544 | 59.05 | 58.91 | 59.23 | 19.21 | 21.70 | 46.46 | 0 |

## Camera regression and evidence

- Local files before.mp4 (14.69s), after.mp4 (14.47s), traversal.mp4 (17.04s) are Studio captures at 2224x864. Matching short route inputs. The baseline recording included a respawn, the after run did not during its sampling period. Do not interpret the recorded rates as a controlled benchmark. Traversal includes the original problem at the quay then jumps, camera change and a mouse burst. The later edge comparison supersedes the occluded view in that video.
- Investigated occlusion visible at 3.4s. In a fresh solo run, press V, wait 580 ms, hold S for 1530 ms and release, wait 500 ms. Actual camera Z 91.6740 before and 91.6745 after. Character Z 84.0240 and 84.0245. The near rail and solid base covered the operator. The client now hides only the near perimeter behind the operator on inward facing third-person views. No physics changes, camera snapping or per-frame geometry scans. See local edgeBefore.jpg, edgeAfter.jpg and edge-comparison.jpg. Hold W 1150 ms then wait 440 ms. Readback confirmed 8 rails, 56 stanchions and 4 quay walls back at zero local transparency. Only this south edge reproduced visually. Parallel and west directions covered by pure tests.
- Final HUD/hit FX before the edge fix also tested in the second capture. 430 frames, peak 2 overlapping trails, 6 sparks, 1 muzzle flash, 0 markers on wall, 0 visible at end. Verified short Low via temporary client attribute, then High restored shadows and clouds. Restored Medium. No changes to saved profile.
- Evidence gaps include corner traversal, mantle and dive continuity, full match results with controller, two-player feedback, physical touch and sustained 60. ADB found no device. No upload, publication or push. Timing under load and visibility on a phone remain open. Next measure the same sequence on a physical Galaxy S22 and standalone desktop client when available, then profile the slow frames. Revert only PACE-53 hunks if needed. Existing Pulse and BACKLOG edits must stay separate.

## Studio client sampler

Run in the Studio client after Deploy. For the minute replace duration>=12.4 with duration>=60. Start the corresponding input sequence. Read workspace.CurrentCamera:GetAttribute("VFRoute52") after the interval. The binding removes itself on completion. Stop solo play to clear the temporary camera attribute.

```luau
local p=game.Players.LocalPlayer
local run=game:GetService("RunService")
local cam=workspace.CurrentCamera
local root=p.Character.HumanoidRootPart
local h=p.Character.Humanoid
local clouds=workspace.Terrain:FindFirstChildOfClass("Clouds")
local slow19=0 local slow25=0 local shadowSeconds=0 local duration=0 local stats=game:GetService("Stats") local totals={RenderGPUFrameTime=0,RenderCPUFrameTime=0,SceneDrawcallCount=0,SceneTriangleCount=0,ShadowsDrawcallCount=0,UI2DDrawcallCount=0,PhysicsStepTime=0}
local frames,first,third={}, {}, {}
local m={clock=game.Lighting.ClockTime,start=tostring(root.Position),size=tostring(cam.ViewportSize),preset=p:GetAttribute("VFGraphicsPreset"),modes={},cloud=0,moving=0,deployed=0}
local function report(t)
 local n=#t if n==0 then return {} end
 table.sort(t)
 local total,slow=0,0
 for _,dt in t do total+=dt if dt>50 then slow+=1 end end
 return {n=n,fps=1000*n/total,p50=t[math.ceil(n*.5)],p95=t[math.ceil(n*.95)],p99=t[math.ceil(n*.99)],max=t[n],over50=slow}
end
local name="VFRoute52"
run:UnbindFromRenderStep(name)
cam:SetAttribute(name,nil)
run:BindToRenderStep(name,Enum.RenderPriority.Last.Value+5,function(dt)
 if not p.Character or not p.Character:FindFirstChild("HumanoidRootPart") or not p.Character:FindFirstChild("Humanoid") then return end
 if root~=p.Character.HumanoidRootPart then root=p.Character.HumanoidRootPart h=p.Character.Humanoid m.respawns=(m.respawns or 0)+1 end
 if h.Health<=0 or p:GetAttribute("VFDeployReady")~="DeadHarbor" or p:GetAttribute("VFMenuOpen") then return end
 local speed=(root.AssemblyLinearVelocity*Vector3.new(1,0,1)).Magnitude
 if duration==0 and speed<1 then return end
 if game.Lighting.GlobalShadows then shadowSeconds+=dt end if dt>0.019 then slow19+=1 end if dt>0.025 then slow25+=1 end duration+=dt for k in totals do totals[k]+=stats[k] end
 table.insert(frames,dt*1000)
 local fps=p.CameraMode==Enum.CameraMode.LockFirstPerson
 table.insert(if fps then first else third,dt*1000)
 if clouds and clouds.Enabled then m.cloud+=dt end
 if p:GetAttribute("VFDeployReady")=="DeadHarbor" and not p:GetAttribute("VFMenuOpen") then m.deployed+=dt end
 if speed>1 then m.moving+=dt end
 local key=h:GetAttribute("VFMode") or "unset"
 m.modes[key]=(m.modes[key] or 0)+1
 if duration>=12.4 then
  run:UnbindFromRenderStep(name)
  for k in totals do totals[k]/=#frames end m.means=totals m.over19=slow19 m.over25=slow25 m.shadowSeconds=shadowSeconds m.duration=duration m.finish=tostring(root.Position) m.overall=report(frames) m.first=report(first) m.third=report(third)
  cam:SetAttribute(name,game.HttpService:JSONEncode(m))
 end
end)
return m.start
```
