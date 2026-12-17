-- DEV_ONLY. Run in Studio Play Client via execute_luau. No additional processes.
local run = game:GetService("RunService")
assert(run:IsStudio() and run:IsClient() and game.PlaceId == 85291622942077, "Use VANTA FRONT Play Client")
local player = game.Players.LocalPlayer
local character = assert(player.Character, "No character")
local camera = workspace.CurrentCamera
local modules = player.PlayerScripts.client
local fixture = Instance.new("Folder")
fixture.Name = "VF_PoseBench"
assert(not workspace:FindFirstChild(fixture.Name), "Existing benchmark")
fixture.Parent = workspace
local observers = {}
local function sample()
	-- Clone the actual observer factory without starting another live player loop.
	local module = modules.ZeroObservers:Clone()
	local cut = assert(module.Source:find("type ReturnPeer", 1, true))
	module.Source = module.Source:sub(1, cut - 1) .. "return create"
	module.Name = "PoseFactory"
	module.Parent = modules
	local ok, create = pcall(require, module)
	module:Destroy()
	assert(ok, create)
	local function percentile(t)
		table.sort(t)
		return { median = t[math.ceil(#t * 0.5)], p95 = t[math.ceil(#t * 0.95)], max = t[#t] }
	end
	local report = { viewport = tostring(camera.ViewportSize) }
	local function measure(label)
		local ms, frame = {}, {}
		for i = 1, 150 do
			local dt = run.RenderStepped:Wait()
			local t = os.clock()
			for _, entry in observers do
				local root = entry.body.RootPart
				local dist = (camera.CFrame.Position - root.Position).Magnitude
				entry.step(dt, root, dist, camera)
			end
			if i > 30 then
				table.insert(ms, (os.clock() - t) * 1000)
				table.insert(frame, dt * 1000)
			end
		end
		assert(player.Character == character and character.Humanoid.Health > 0, "Respawn during sample")
		report[label] = { pose = percentile(ms), frame = percentile(frame) }
	end
	measure("baseline")
	local pos = character.HumanoidRootPart.Position
	local dir = (camera.CFrame.LookVector * Vector3.new(1, 0, 1)).Unit
	local right = dir:Cross(Vector3.yAxis)
	for i = 1, 11 do
		local old = character.Archivable
		character.Archivable = true
		local c = character:Clone()
		character.Archivable = old
		c.Name = "Dummy" .. i
		for _, x in c:GetDescendants() do
			if x:IsA("LuaSourceContainer") then
				x:Destroy()
			elseif x:IsA("BasePart") then
				x.CanCollide = false
				x.CanTouch = false
				x.CanQuery = false
				x.LocalTransparencyModifier = 0
			end
		end
		local h = c.Humanoid
		h.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		c.HumanoidRootPart.Anchored = true
		c:PivotTo(CFrame.lookAt(pos + dir * 20 + right * (i - 6) * 3, pos))
		c.Parent = fixture
		table.insert(observers, create({ UserId = -i }, h))
	end
	measure("visible")
	for i, entry in observers do
		local suit = assert(workspace:FindFirstChild("VF_Observer_" .. -i), "Missing suit")
		assert(suit.Head:IsA("UnionOperation") and #suit.Head:GetChildren() == 6, "Missing synthetic parts")
		if i > 3 then
			local target = pos + right * (if i % 2 == 0 then -48 else 48) + dir * (i - 7) * 2
			entry.body.Parent:PivotTo(CFrame.lookAt(target, pos))
		end
	end
	measure("mixed")
	-- Move a previously offscreen actor into view in a single 120 Hz step.
	local actor = observers[11]
	local root = actor.body.RootPart
	local head = workspace["VF_Observer_-11"].Head
	local original = head.Position
	local delta = pos + dir * 14 - root.Position
	actor.body.Parent:PivotTo(actor.body.Parent:GetPivot() + delta)
	actor.step(1 / 120, root, 14, camera)
	report.reentryError = (head.Position - original - delta).Magnitude
	assert(report.reentryError < 1, "First visible pose used a stale transform")
	return game:GetService("HttpService"):JSONEncode(report)
end
local ok, result = pcall(sample)
for _, entry in observers do
	entry.destroy()
end
fixture:Destroy()
assert(ok, result)
return result
