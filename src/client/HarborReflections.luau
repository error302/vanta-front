--!strict
-- Pool a few broken highlights. Mirror each visible lamp below the deck and
-- intersect its sightline with the wet surface. No extra camera or render pass.
local player = game.Players.LocalPlayer
local run = game:GetService("RunService")
local v = Vector3.new
local flat = v(1, 0, 1)
return function(scene: Folder, lights: { BasePart })
	local strips: { Part } = {}
	local count = 12
	local limit = if game:GetService("UserInputService").TouchEnabled then 2 else 4
	for i = 1, limit * count do
		local strip = Instance.new("Part")
		strip.Name = "RainGlint"
		strip.Size = v(0.35 + 1.24 * math.abs(math.sin(i * 3.73)), 0.05, 0.06 + 0.03 * (i % 4))
		strip.Anchored = true
		strip.CanCollide = false
		strip.CanQuery = false
		strip.CanTouch = false
		strip.CastShadow = false
		strip.Material = Enum.Material.Neon
		strip.Transparency = 1
		strip.Parent = scene
		table.insert(strips, strip)
	end
	local check = RaycastParams.new()
	check.FilterDescendantsInstances = { scene }
	local selected: { BasePart } = {}
	local elapsed = 0
	local connection: RBXScriptConnection
	connection = run.Heartbeat:Connect(function(dt)
		if not scene.Parent then
			connection:Disconnect()
			return
		end
		local cam = workspace.CurrentCamera
		if not cam then
			return
		end
		local eye = cam.CFrame.Position
		elapsed += dt
		-- Check visibility at a lower rate than the camera motion.
		if elapsed >= 0.16 then
			elapsed = 0
			table.clear(selected)
			if not player:GetAttribute("VFMenuOpen") and player:GetAttribute("VFGraphicsPreset") ~= "Low" then
				for _, lamp in lights do
					local delta = lamp.Position - eye
					if
						delta.Magnitude < 82
						and delta:Dot(cam.CFrame.LookVector) > 0
						and not workspace:Raycast(eye, delta, check)
					then
						table.insert(selected, lamp)
						if #selected == limit then
							break
						end
					end
				end
			end
			for i, p in strips do
				local light = selected[math.ceil(i / count)]
				if light then
					p.Color = light.Color
				else
					p.Transparency = 1
				end
			end
		end
		for slot, light in selected do
			local delta = (light.Position - eye) * flat
			local length = delta.Magnitude
			local axis = delta / math.max(length, 0.001)
			local center = eye * flat + delta * (eye.Y / math.max(eye.Y + light.Position.Y, 1))
			local sideways = v(axis.Z, 0, -axis.X)
			for j = 1, count do
				local i = (slot - 1) * count + j
				local p = strips[i]
				local spread = (j - 5) / 6
				local pos = center
					+ axis * (spread * math.min(10, length * 0.24))
					+ sideways * (math.sin(i * 8.7) * 0.63)
				if math.abs(pos.X) < 98 and math.abs(pos.Z) < 84 and (pos - eye * flat):Dot(axis) > 1 then
					local point = pos + v(0, 0.016, 0)
					p.CFrame = CFrame.lookAt(point, point + axis)
					p.Transparency = math.clamp(0.4 + math.abs(spread) * 0.37 + 0.14 * math.sin(i * 3.4), 0.28, 0.95)
				else
					p.Transparency = 1
				end
			end
		end
	end)
end
