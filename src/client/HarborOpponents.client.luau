--!strict
-- DEV_ONLY. Original roster studies on the shared field skeleton and ARC-7.
local storage = game:GetService("ReplicatedStorage")
local run = game:GetService("RunService")
require(script.Parent:WaitForChild("MainMapReady"))
if storage:GetAttribute("VFMap") ~= "DeadHarbor" then
	return
end
local root = workspace:WaitForChild("VF_Opponents")
local rig = require(script.Parent.CyberRig)
local cyber = require(script.Parent.CyberView)
local geometry = require(script.Parent.HarborMath)
local beginFall = require(script.Parent.HarborFall)
local quality = require(script.Parent.HarborQuality)
local fieldKit = require(storage.shared.FieldKit)
local nameplateStyle = require(storage.shared.NameplateStyle)
local roster = require(storage.shared.MenuData)
local body = storage:WaitForChild("VF_Cyber"):WaitForChild("CyberZero")
local pelvis = assert(body:FindFirstChild("LowerTorso", true), "CyberZero is missing LowerTorso") :: BasePart
local cf, rot = CFrame.new, CFrame.Angles
-- ChildAdded and the initial scan can race on the same proxy: attach exactly once.
local attached: { [Instance]: boolean } = {}
-- Hoisted so the per-frame solve allocates no tables, closures or key strings.
local UPPER = cf(0, 3.09, 0)
local UPPER_BACK = cf(0, -3.09, 0)
local HEAD = cf(0, 4.81, 0)
local HEAD_BACK = cf(0, -4.81, 0)
type Side = {
	sign: number,
	upperLeg: string,
	lowerLeg: string,
	foot: string,
	upperArm: string,
	lowerArm: string,
	hand: string,
}
local SIDES: { Side } = {
	{
		sign = -1,
		upperLeg = "LeftUpperLeg",
		lowerLeg = "LeftLowerLeg",
		foot = "LeftFoot",
		upperArm = "LeftUpperArm",
		lowerArm = "LeftLowerArm",
		hand = "LeftHand",
	},
	{
		sign = 1,
		upperLeg = "RightUpperLeg",
		lowerLeg = "RightLowerLeg",
		foot = "RightFoot",
		upperArm = "RightUpperArm",
		lowerArm = "RightLowerArm",
		hand = "RightHand",
	},
}
type Solver = {
	park: () -> (),
	step: (dt: number, cam: Camera, now: number) -> (),
	interval: number,
	elapsed: number,
	phase: number,
}
-- One render pass for every opponent instead of one connection each.
local solvers: { [Solver]: boolean } = {}
local sequence = 0
local batch: { BasePart } = {}
local poses: { CFrame } = {}
local walls = RaycastParams.new()
walls.RespectCanCollide = true
local function behindWall(eye: Vector3, point: Vector3): boolean
	local line = point - eye
	local hit = workspace:Raycast(eye, line, walls)
	return hit ~= nil and hit.Distance + 5 < line.Magnitude
		and hit.Instance.Anchored and hit.Instance.Transparency == 0
end
local player = game.Players.LocalPlayer
local drawing = false
run.RenderStepped:Connect(function(dt)
	local active = quality.showGuards(player:GetAttribute("VFDeployReady"), player:GetAttribute("VFMenuOpen"), storage:GetAttribute("VFPvP"))
	if not active then
		if drawing then
			for solver in solvers do
				solver.park()
			end
			drawing = false
		end
		return
	end
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	drawing = true
	debug.profilebegin("VF_SoloGuards")
	local now = workspace:GetServerTimeNow()
	for solver in solvers do
		solver.step(dt, cam, now)
	end
	if #batch > 0 then
		workspace:BulkMoveTo(batch, poses, Enum.BulkMoveMode.FireCFrameChanged)
		table.clear(batch)
		table.clear(poses)
	end
	debug.profileend()
end)
local function attach(proxy: Instance)
	if not proxy:IsA("Model") or attached[proxy] then
		return
	end
	attached[proxy] = true
	local torso = proxy:WaitForChild("Torso") :: BasePart
	local data = assert(roster.Operator(proxy:GetAttribute("VFOperator")))
	local viewer = game.Players.LocalPlayer
	local model = Instance.new("Model")
	model.Name = data.name .. "_Rig"
	local parts: { BasePart } = {}
	local offsets: { CFrame } = {}
	local bones: { string } = {}
	local frames: { [string]: CFrame } = {}
	local function piece(source: MeshPart, bone: string, offset: CFrame)
		local p = source:Clone()
		cyber.tone(p)
		p.Anchored = true
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.CastShadow = false
		p.Parent = model
		table.insert(parts, p)
		table.insert(offsets, offset)
		table.insert(bones, bone)
	end
	for _, link in rig.links do
		if link.name == "Head" then
			continue
		end
		local mesh = body:FindFirstChild(link.name, true)
		if mesh and mesh:IsA("MeshPart") then
			local delta = cyber.flip:VectorToWorldSpace(mesh.Position - pelvis.Position)
			piece(mesh, mesh.Name, cf(Vector3.new(0, 2.927, -0.0169) + delta) * cyber.flip)
		end
	end
	if cyber.arc then
		piece(cyber.arc, "ARC7", cf(0, -0.02, -0.1627) * cyber.flip)
	end
	local head = require(script.Parent.HarborKit)(data.id, model, parts, offsets, bones)
	local plate = Instance.new("BillboardGui")
	plate.Name = "OpponentNameplate"
	plate.Size = UDim2.fromOffset(126, nameplateStyle.HeightPixels)
	plate.AlwaysOnTop = false
	plate.StudsOffsetWorldSpace = Vector3.new(0, 1.05, 0)
	plate.MaxDistance = 76
	plate.Parent = head
	local name = Instance.new("TextLabel")
	name.FontFace = Font.new(nameplateStyle.FontFamily, Enum.FontWeight.Bold)
	name.TextStrokeTransparency = nameplateStyle.StrokeAlpha
	name.TextStrokeColor3 = Color3.fromHex(nameplateStyle.StrokeHex)
	name.BackgroundTransparency = 1
	name.Size = UDim2.fromScale(1, 1)
	name.TextSize = nameplateStyle.TextPixels
	name.TextTruncate = Enum.TextTruncate.AtEnd
	name.Parent = plate
	-- Text-only opponent identity: health is handled by confirmed feedback, not overhead bars.
		local function showIntent()
		local incoming = proxy:GetAttribute("VFThreat") == true
		local text, tone = nameplateStyle.describe(data.name, "enemy", viewer:GetAttribute("VFColorblind") == true, incoming)
		name.Text = text
		name.TextColor3 = Color3.fromHex(tone)
	end
	local intentChanged = proxy:GetAttributeChangedSignal("VFThreat"):Connect(showIntent)
	local paletteChanged = viewer:GetAttributeChangedSignal("VFColorblind"):Connect(showIntent)
	showIntent()
	-- Health and fire time only change on the server's word: cache them.
	local hp = proxy:GetAttribute("VFBotHealth") or 0
	local fired = proxy:GetAttribute("VFFired") or 0
	local healthChanged = proxy:GetAttributeChangedSignal("VFBotHealth"):Connect(function()
		hp = proxy:GetAttribute("VFBotHealth") or 0
	end)
	local firedChanged = proxy:GetAttributeChangedSignal("VFFired"):Connect(function()
		fired = proxy:GetAttribute("VFFired") or 0
	end)
	local stride, speed, priorHP, flinch = 0, 0, -1, 0
	local hitFlash = 0
	local baseColors: { [BasePart]: Color3 } = {}
	for _, p in parts do
		baseColors[p] = p.Color
	end
	local flashColor = Color3.fromHex("FFF0CC")
	local floor = torso.CFrame * torso.PivotOffset
	local travel = Vector3.xAxis
	local shown = false
	local collapse: ((number)->())? = nil
	local fallAt, lastFall = 0, 0
	local function submit()
		local base = #batch
		table.move(parts, 1, #parts, base + 1, batch)
		for i, bone in bones do
			poses[base + i] = frames[bone] * offsets[i]
		end
	end
	local credit = 0
	sequence += 1
	local solver: Solver
	local parked = true
	solver = {
		park = function()
			if shown then
				model.Parent = nil
			end
			shown, parked, collapse = false, true, nil
			credit, speed, solver.elapsed = 0, 0, 0
		end,
		interval = 0,
		elapsed = 0,
		phase = (sequence * 0.61803398875) % 1,
		step = function(dt: number, cam: Camera, now: number)
			local target = torso.CFrame * torso.PivotOffset
			if parked then
				parked, floor, priorHP = false, target, hp
				flinch, hitFlash = 0, 0
				for _, part in parts do
					part.Color = baseColors[part]
				end
			end
			local _, active = cam:WorldToViewportPoint(torso.Position)
			if hp <= 0 and shown and active and not quality.low() and not quality.constrained()
				and not quality.reduced() and not game:GetService("GuiService").ReducedMotionEnabled then
				if priorHP > 0 and (cam.CFrame.Position - floor.Position).Magnitude < 65 then
					priorHP = hp
					plate.Enabled = false
					fallAt, lastFall = now, now
					for _, part in parts do
						part.Color = baseColors[part]
					end
					collapse = beginFall(frames, floor, rig.links, geometry.swing, walls)
				end
				if collapse and now - fallAt < 1.12 then
					if now - lastFall >= 1/30 and now - fallAt < .90 then
						collapse(now - lastFall)
						lastFall = now
						submit()
					end
					return
				end
			end
			collapse = nil
			if not active or hp <= 0 then
				if shown then
					model.Parent = nil
					shown = false
				end
				floor = target
				speed = 0
				if hp ~= priorHP then
					priorHP = hp
				end
				solver.elapsed = 0
				return
			end
			-- Defer far solves and spread opponents across frames. The solve uses the
			-- accumulated time so stride, lerp and flinch stay time-correct.
			-- Keep distant rigs present behind solid cover but defer the expensive
			-- pose solve. Recheck visibility each draw so emerging actors resume
			-- immediately. Health and close actors always get the normal cadence.
			local eye = cam.CFrame.Position
			local range = (target.Position - eye).Magnitude
			local covered = range > 70 and behindWall(eye, torso.Position)
				and behindWall(eye, torso.Position + Vector3.yAxis * 2.5)
			local period = quality.solveInterval(range, covered)
			if period ~= solver.interval then
				credit = solver.phase * period
				solver.interval = period
			end
			solver.elapsed += dt
			local due, remaining = quality.solveDue(credit, dt, period)
			credit = remaining
			if shown and not due and hp == priorHP then
				return
			end
			local visible = range < 82 and not fieldKit.blocked(eye, torso.Position)
			if plate.Enabled ~= visible then
				plate.Enabled = visible
			end
			dt = math.min(solver.elapsed, 0.1)
			solver.elapsed = 0
			local previous = floor.Position
			floor = floor:Lerp(target, 1 - math.exp(-26 * dt))
			local step = floor.Position - previous
			local distance = math.min(step.Magnitude, 0.5)
			if distance > 0.001 then
				travel = step.Unit
			end
			speed += (math.clamp(distance / math.max(0.001, dt * 3), 0, 1) - speed) * (1 - math.exp(-15 * dt))
			local heading = floor:VectorToObjectSpace(travel)
			-- A shorter side step keeps both feet on their own side of the pelvis.
			local cycle = 3.44 / (1 + 1.75 * math.abs(heading.X))
			stride = (stride + distance / cycle) % 1
			if hp < priorHP then
				flinch = 1.35
				hitFlash = 1
			end
			priorHP = hp
			flinch *= math.exp(-12 * dt)
			if hitFlash > 0 then
				hitFlash = math.max(0, hitFlash - dt * 11)
				local tint = hitFlash * 0.72
				for _, p in parts do
					local base = baseColors[p]
					if base then
						p.Color = if tint > 0.02 then base:Lerp(flashColor, tint) else base
					end
				end
			end
			local recoil = math.clamp(1 - (now - fired) * 6, 0, 1) ^ 2
			local sway = math.sin(stride * 2 * math.pi) * speed
			local bodyFrame = floor * cf(0.046 * sway, -0.14 - 0.054 * math.cos(4 * math.pi * stride) * speed, 0)
			local torsoFrame = bodyFrame
				* UPPER
				* rot(-0.108 + 0.1 * flinch + 0.04 * recoil, -0.22 + 0.057 * sway, 0.028 + 0.04 * flinch)
				* UPPER_BACK
			frames.LowerTorso = bodyFrame
			frames.UpperTorso = torsoFrame
			frames.Head = torsoFrame * HEAD * rot(0.085 - 0.06 * flinch, 0.22 - 0.057 * sway, -0.028) * HEAD_BACK
			for _, side in SIDES do
				local sign = side.sign
				local phase = (stride + (if sign < 0 then 0 else 0.5)) % 1
				local u = math.max(0, 2 * phase - 1)
				local reach = cycle * (if phase < 0.5 then 0.25 - phase else -0.25 + 0.5 * u * u * (3 - 2 * u))
				local a, b, c =
					Vector3.new(0.293 * sign, 2.764, 0),
					Vector3.new(0.392 * sign, 1.56, -0.01),
					Vector3.new(0.47 * sign, 0.448, 0)
				local aim = heading * reach * speed
				local ankle = c + aim + Vector3.new(0, 0.27 * math.sin(math.pi * u) * speed, 0.09 * sign)
				local hip = floor:PointToObjectSpace(bodyFrame * a)
				local upper, lower, foot = geometry.leg(
					floor,
					hip,
					ankle,
					Vector3.new(0.12 * sign, 0, -1),
					a,
					b,
					c,
					rot(-0.19 * math.sin(math.pi * u) * speed, -0.08 * sign, 0)
				)
				frames[side.upperLeg] = upper
				frames[side.lowerLeg] = lower
				frames[side.foot] = foot
				frames[side.upperArm] = torsoFrame
				frames[side.lowerArm] = torsoFrame
				frames[side.hand] = torsoFrame
			end
			frames.ARC7 = rig.carry(
				frames,
				1,
				0,
				true,
				cf(0.32, 4.275 + 0.014 * math.sin(now * 2.1) - 0.052 * speed, -1.04 + 0.144 * recoil)
					* rot(0.075 + 0.096 * recoil - 0.119 * flinch, 0.22 - 0.057 * sway, -0.045 * sway)
			)
			if not shown then
				model.Parent = workspace
				shown = true
			end
			submit()
		end,
	}
	solvers[solver] = true
	proxy.Destroying:Connect(function()
		attached[proxy] = nil
		solvers[solver] = nil
		intentChanged:Disconnect()
		paletteChanged:Disconnect()
		healthChanged:Disconnect()
		firedChanged:Disconnect()
		model:Destroy()
	end)
end
root.ChildAdded:Connect(attach)
for _, proxy in root:GetChildren() do
	task.spawn(attach, proxy)
end
