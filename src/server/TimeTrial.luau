--!strict
-- DEV_ONLY. Session records are per player. No remotes or progression.
local players = game:GetService("Players")
local run = game:GetService("RunService")
local v = Vector3.new
local pads = { v(-25, 0.2, -14), v(-25, 4.7, -40), v(-23, 4.7, -53), v(-28, 4.7, -65), v(-23, 4.7, -77) }
local function start(origin: Vector3?)
	local offset = origin or Vector3.zero
	local elapsed = 0
	return run.Heartbeat:Connect(function(dt)
		elapsed += dt
		if elapsed < 0.033 then
			return
		end
		elapsed = 0
		local now = workspace:GetServerTimeNow()
		for _, p in players:GetPlayers() do
			local char = p.Character
			local h = char and char:FindFirstChildOfClass("Humanoid")
			local root = h and h.RootPart
			if not h or not root or h.Health <= 0 then
				continue
			end
			if p:GetAttribute("VFDeployReady") ~= "TrainingFacility" then
				if h:GetAttribute("TrialPad") then
					h:SetAttribute("TrialPad", nil)
					h:SetAttribute("TrialStart", nil)
				end
				continue
			end
			local pos = root.Position - offset
			local stage = h:GetAttribute("TrialPad") or 0
			local floor = pos.Y - h.HipHeight - root.Size.Y / 2
			local function on(index: number)
				local pad = pads[index]
				local width = if index == 1 then 16 elseif index == 2 then 7 else 5
				return math.abs(pos.X - pad.X) <= width
					and math.abs(pos.Z - pad.Z) <= (if index == 1 then 2 else 4)
					and math.abs(floor - pad.Y) < 0.85
					and h.FloorMaterial ~= Enum.Material.Air
			end
			if on(1) and stage ~= 1 then
				h:SetAttribute("TrialStart", now)
				h:SetAttribute("TrialSplit", 0)
				h:SetAttribute("TrialPad", 1)
			elseif stage > 0 and stage < #pads then
				local t = now - h:GetAttribute("TrialStart")
				if
					pos.Z > -10
					or pos.X > -7
					or pos.X < -44
					or t > 60
					or (pos.Z < -45 and floor < 1.4)
					or pos.Z < pads[stage + 1].Z - 5
				then
					h:SetAttribute("TrialPad", -1)
				elseif on(stage + 1) then
					h:SetAttribute("TrialSplit", t)
					if stage + 1 == #pads then
						local record = p:GetAttribute("TrialBest")
						local best = not record or t < record
						h:SetAttribute("TrialRecord", best)
						if best then
							p:SetAttribute("TrialBest", t)
						end
					end
					h:SetAttribute("TrialPad", stage + 1)
				end
			elseif (stage == -1 or stage == #pads) and pos.Z > -10 then
				h:SetAttribute("TrialPad", 0)
			end
		end
	end)
end
return start
