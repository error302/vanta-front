--!strict
-- Pool a few broken highlights. Mirror each visible lamp below the deck and
-- intersect its sightline with the wet surface. No extra camera or render pass.
local run = game:GetService("RunService")
local v = Vector3.new
local flat = v(1, 0, 1)
local flatDisc = CFrame.Angles(0, 0, math.pi / 2)
local mirror = require(script.Parent.HarborMath).mirror
local quality = require(script.Parent.HarborQuality)
return function(scene: Folder, lights: { BasePart }, origin: Vector3?, half: number?, depth: number?)
	-- Mobile GPUs pay heavily for per-frame raycasts + 24 Neon cylinders with
	-- minimal visual payoff on small displays; skip cleanly on touch devices.
	if game:GetService("UserInputService").TouchEnabled then
		return
	end
	local centerPoint = origin or Vector3.zero
	local boundX, boundZ = (half or 100) - 2, (depth or 86) - 2
	local strips: { Part } = {}
	local count = 12
	local phase = 0
	-- Three diffuse lobes carry the lamp color under nine short ripples.
	local widths = { 1.85, 1.44, 1.12, 0.53, 1.15, 0.24, 0.7, 0.86, 0.29, 0.54, 0.16, 0.38 }
	local depths = { 3.8, 4.6, 3.2, 0.12, 0.18, 0.11, 0.21, 0.12, 0.08, 0.16, 0.09, 0.1 }
	local offsets = { -0.19, 0, 0.23, -0.46, -0.33, -0.27, -0.12, -0.04, 0.04, 0.18, 0.31, 0.47 }
	local limit = if game:GetService("UserInputService").TouchEnabled then 2 else 4
	for i = 1, limit * count do
		local strip = Instance.new("Part")
		strip.Name = "RainGlint"
		local j = (i - 1) % count + 1
		strip.Shape = Enum.PartType.Cylinder
		strip.Size = v(0.05, widths[j], depths[j])
		strip.Anchored = true
		strip.CanCollide = false
		strip.CanQuery = false
		strip.CanTouch = false
		strip.CastShadow = false
		strip.Material = if j <= 3 then Enum.Material.SmoothPlastic else Enum.Material.Neon
		strip.Transparency = 1
		strip.Parent = scene
		table.insert(strips, strip)
	end
	local check = RaycastParams.new()
	check.FilterDescendantsInstances = { scene }
	local selected: { BasePart } = {}
	local elapsed, scanned = 0, 0
	local hidden = false
	local harbor = scene.Name == "VF_Port"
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
		-- Hide once rather than writing every strip every frame while covered.
		if
			quality.menuOpen()
			or quality.low()
			or quality.constrained()
			or quality.reduced()
			or (harbor and math.abs(cam.CFrame.Position.X) > boundX + 20)
		then
			if not hidden then
				hidden = true
				table.clear(selected)
				for _, p in strips do
					if p.Transparency ~= 1 then
						p.Transparency = 1
					end
				end
			end
			return
		end
		hidden = false
		local eye = cam.CFrame.Position
		scanned += dt
		-- Check visibility at a lower rate than the camera motion.
		if scanned >= 0.16 then
			scanned = 0
			table.clear(selected)
			for _, lamp in lights do
				local delta = lamp.Position - eye
				-- A nearby overhead light can reflect below the bottom of the
				-- screen. Reserve strips for highlights actually in the frame.
				if delta.Magnitude > 96 or delta:Dot(cam.CFrame.LookVector) <= 0 then
					continue
				end
				local hit = mirror(eye, lamp.Position)
				local _, onScreen = cam:WorldToViewportPoint(hit)
				if onScreen and not workspace:Raycast(eye, delta, check) then
					table.insert(selected, lamp)
					if #selected == limit then
						break
					end
				end
			end
			for i, p in strips do
				local light = selected[math.ceil(i / count)]
				if light then
					if p.Color ~= light.Color then
						p.Color = light.Color
					end
				elseif p.Transparency ~= 1 then
					p.Transparency = 1
				end
			end
		end
		-- The glints only need to keep up with the camera, not the frame rate.
		elapsed += dt
		if elapsed < 1 / 24 then
			return
		end
		phase += elapsed
		elapsed = 0
		for slot, light in selected do
			local center, axis, length = mirror(eye, light.Position)
			local sideways = v(axis.Z, 0, -axis.X)
			for j = 1, count do
				local i = (slot - 1) * count + j
				local p = strips[i]
				local spread = offsets[j]
				local wash = j <= 3
				local pos = center
					+ axis * (spread * math.min(15, length * 0.33))
					+ sideways * (math.sin(i * 8.7) * (if wash then 0.13 else 0.42))
				if
					math.abs(pos.X - centerPoint.X) < boundX
					and math.abs(pos.Z - centerPoint.Z) < boundZ
					and (pos - eye * flat):Dot(axis) > 1
				then
					local point = pos + v(0, 0.013 + j * 0.001, 0)
					p.CFrame = CFrame.lookAt(point, point + axis) * flatDisc
					local transparency = if wash
						then 0.81 + math.abs(spread) * 0.24
						else 0.39 + math.abs(spread) * 0.77 + 0.09 * math.sin(phase * 5.3 + i * 3.4)
					if p.Transparency ~= transparency then
						p.Transparency = transparency
					end
				elseif p.Transparency ~= 1 then
					p.Transparency = 1
				end
			end
		end
	end)
end
