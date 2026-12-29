--!strict
-- DEV_ONLY additive pose layer over the standard R15 locomotion animator.
local cfg = require(game:GetService("ReplicatedStorage"):WaitForChild("shared"):WaitForChild("MovementConfig"))
local motion = require(game.ReplicatedStorage.shared.OperatorMotion)
local run = game:GetService("RunService")
local player = game:GetService("Players").LocalPlayer
local joints: { [string]: AnimationConstraint } = {}
local last: { [AnimationConstraint]: CFrame } = {}
local rig: Model? = nil
local low, slide, lean = 0, 0, 0
local bank = 0
local arm = 0
local function clear()
	for j, base in last do
		if j.Parent then
			j.Transform = base
		end
	end
	table.clear(last)
end
run.PreAnimation:Connect(clear)
local function pose(name: string, x: number, y: number, z: number, drop: number?)
	local j = joints[name]
	if j and j.Parent then
		last[j] = j.Transform
		j.Transform = CFrame.new(0, drop or 0, 0) * CFrame.Angles(x, y, z) * j.Transform
	end
end
run.PreSimulation:Connect(function(dt)
	local character = player.Character
	if not character then
		return
	end
	local h = character:FindFirstChildOfClass("Humanoid")
	if not h or h.Health <= 0 then
		return
	end
	if rig ~= character or not joints.Root then
		rig = character
		table.clear(joints)
		for _, j in character:GetDescendants() do
			if j:IsA("AnimationConstraint") then
				joints[j.Name] = j
			end
		end
		low, slide, lean = 0, 0, 0
	end
	local mode = h:GetAttribute("VFMode")
	local a = 1 - math.exp(-16 * dt)
	local root = h.RootPart
	local lateral = if root and not player:GetAttribute("VFReducedMotion")
		then root.CFrame.RightVector:Dot(h.MoveDirection)
		else 0
	bank += (lateral - bank) * a
	low += ((if mode == "Crouch" or mode == "Slide" then 1 else 0) - low) * a
	slide += ((if mode == "Slide" then 1 else 0) - slide) * a
	lean += ((if mode == "Tactical" then 1.35 elseif mode == "Sprint" then 1 else 0) - lean) * a
	arm += ((if h:GetAttribute("VFStowed") then 0 else 1) - arm) * a
	for name, angle in { RightShoulder = 0.82, RightElbow = 0.68, RightWrist = 0.07 } do
		local j = joints[name]
		if j and arm > 0.001 then
			last[j] = j.Transform
			j.Transform = j.Transform:Lerp(CFrame.Angles(angle, 0, 0), arm)
		end
	end
	local start = h:GetAttribute("VFMantle")
	if start then
		local t = math.clamp((workspace:GetServerTimeNow() - start) / cfg.MantleTime, 0, 1)
		local w = math.sin(t * math.pi)
		local pull, knee = motion.climb(t)
		pose("Waist", -0.61 * pull, 0, 0)
		pose("LeftHip", 1.56 * knee, 0, 0)
		pose("LeftKnee", -1.45 * knee, 0, 0)
		pose("RightHip", 0.42 * w, 0, 0)
		for _, side in { "Left", "Right" } do
			pose(side .. "Shoulder", (2.64 - 1.85 * t) * w, 0, 0)
			pose(side .. "Elbow", 0.61 * pull, 0, 0)
		end
		return
	end
	if low + slide + lean < 0.003 then
		return
	end
	pose("Root", 0, 0, 0, -0.66 * low - 0.21 * slide)
	pose("Waist", -0.3 * low + 0.52 * slide - 0.17 * lean, 0.13 * slide, -bank * (lean * 0.14 + slide * 0.22))
	pose("Neck", 0.2 * low - 0.28 * slide + 0.12 * lean, 0, 0)
	for _, side in { "Left", "Right" } do
		local front = if side == "Left" then slide else 0
		pose(side .. "Hip", 0.75 * low + 0.57 * front, 0, 0)
		pose(side .. "Knee", -1.5 * low + 1.21 * front, 0, 0)
		pose(side .. "Ankle", 0.75 * low - 0.83 * front, 0, 0)
	end
end)
return true
