--!strict
local players = game:GetService("Players")
local player = players.LocalPlayer
local controls = require(script.Parent.ControlMath)
local mobile = require(game.ReplicatedStorage.shared.MobileLayout)
local quality = require(script.Parent.HarborQuality)
local harbor = game.ReplicatedStorage:GetAttribute("VFMap") == "DeadHarbor"
local guiService = game:GetService("GuiService")
return function(gui: ScreenGui)
	local map = Instance.new("ViewportFrame")
	map.Name = "RangeMap"
	map.BackgroundColor3 = Color3.fromHex("0D1620")
	map.BackgroundTransparency = 0.16
	map.BorderSizePixel = 0
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(0.5, 0)
	round.Parent = map
	map.Ambient = Color3.new(1, 1, 1)
	map.LightColor = Color3.new()
	map.Parent = gui
	local A = require(script.Parent.HudArt)
	local footer = A.box(gui, 0, 0, 224, 56)
	local scale = Instance.new("UIScale")
	scale.Parent = footer
	local playlist = A.label(footer, 0, 28, 207, 23, 20, "", A.amber, "l")
	local rim = Instance.new("UIStroke")
	rim.Parent = map
	rim.Color = Color3.fromHex("D2E0EC")
	rim.Transparency = 0.24
	rim.Thickness = 1.5
	local lens = Instance.new("Camera")
	lens.Parent = map
	lens.FieldOfView = 12
	map.CurrentCamera = lens
	local blocks: { [BasePart]: Part } = {}
	-- The lens sits far above the deck at a narrow FOV, so clones outside its
	-- footprint can never be seen. Cull them from the viewport's render set.
	local cullRadius = quality.mapViewRadius(550, lens.FieldOfView) + 20
	local cullOrigin: Vector3? = nil
	local function within(position: Vector3): boolean
		return not cullOrigin or (position - cullOrigin).Magnitude <= cullRadius
	end
	local function add(v: Instance)
		if not v:IsA("BasePart") or not v.CanCollide or blocks[v] or v.Size.Y < 0.25 or (v.Size.X * v.Size.Z > 4000 and not (harbor and v.Name == "Deck")) then
			return
		end
		if
			harbor
			and (
				v.Name == "WestCut"
				or v.Name == "Roof"
				or v.Name == "Lintel"
				or v.Name == "Cladding"
				or v.Name == "Fence"
			)
		then
			return
		end
		local b = Instance.new("Part")
		b.Anchored = true
		b.Material = Enum.Material.SmoothPlastic
		b.Color = if v.Size.Y > 4 then Color3.fromHex("AFC2D1") else Color3.fromHex("5E778E")
		b.Size = Vector3.new(math.max(1, v.Size.X), v.Size.Y, math.max(1, v.Size.Z))
		b.CFrame = v.CFrame
		if harbor and v.Name == "Deck" then
			-- The one contiguous walkable apron spans the whole map. Its
			-- centre is often outside the lens even when a corner is visible.
			b.Name = "Apron"
			b.Color = Color3.fromHex("485F73")
			b.Transparency = 0.29
			b.Parent = map
		else
			b.Parent = if within(v.Position) then map else nil
		end
		blocks[v] = b
	end
	local function cull(position: Vector3)
		if cullOrigin and (position - cullOrigin).Magnitude < 6 then
			return
		end
		cullOrigin = position
		for _, b in blocks do
			if b.Name == "Apron" then continue end
			local distance = (b.Position - position).Magnitude
			if b.Parent then
				-- Hysteresis: only leave once clearly outside the lens footprint.
				if distance > cullRadius + 12 then
					b.Parent = nil
				end
			elseif distance <= cullRadius then
				b.Parent = map
			end
		end
	end
	local function watch(folder: Instance)
		if folder.Name == "VF_Practice" then
			folder.ChildAdded:Connect(watch)
			for _, child in folder:GetChildren() do
				watch(child)
			end
			return
		end
		if folder.Name ~= "VF_Training" and folder.Name ~= "VF_MovementLab" and folder.Name ~= "VF_Arena" then
			return
		end
		folder.DescendantAdded:Connect(add)
		folder.DescendantRemoving:Connect(function(v)
			if v:IsA("BasePart") and blocks[v] then
				blocks[v]:Destroy()
				blocks[v] = nil
			end
		end)
		for _, v in folder:GetDescendants() do
			add(v)
		end
	end
	workspace.ChildAdded:Connect(watch)
	for _, v in workspace:GetChildren() do
		watch(v)
	end
	local function marker(symbol: string, color: Color3, size: number)
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency = 1
		t.Text = symbol
		t.FontFace = Font.new("rbxasset://fonts/families/RobotoCondensed.json", Enum.FontWeight.Bold)
		t.TextSize = size
		t.TextColor3 = color
		t.TextStrokeTransparency = 0.15
		t.Size = UDim2.fromOffset(16, 16)
		t.AnchorPoint = Vector2.new(0.5, 0.5)
		t.Position = UDim2.fromScale(0.5, 0.5)
		t.Parent = map
		return t
	end
	local arrow = marker("▲", A.cyan, 19)
	local north = marker("N", Color3.new(1, 1, 1), 10)
	local objective = marker("◇", Color3.fromHex("FFC875"), 19)
	objective.Name = "ActiveRelay"
	objective.Visible = false
	arrow.ZIndex = 2
	local title = marker(
		if harbor
			then if game.ReplicatedStorage:GetAttribute("VFPvP")
				then string.upper(game.ReplicatedStorage:GetAttribute("VFRotationMap") or "Dead Harbor")
				else "DEAD HARBOR"
			else "FOUNDRY",
		Color3.new(1, 1, 1),
		10
	)
	title.Name = "MapTitle"
	title.Size = UDim2.fromOffset(105, 14)
	title.Parent = footer
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.TextSize = 23
	title.Size = UDim2.fromOffset(209, 25)
	local button = Instance.new("TextButton")
	button.Name = "Orientation"
	button.BackgroundTransparency = 1
	button.Text = ""
	button.Size = UDim2.fromScale(1, 1)
	button.Parent = map
	local fixed = false
	button.Activated:Connect(function()
		fixed = not fixed
	end)
	local bots: { [Instance]: TextLabel } = {}
	local dots: { [Player]: TextLabel } = {}
	players.PlayerRemoving:Connect(function(p)
		if dots[p] then
			dots[p]:Destroy()
			dots[p] = nil
		end
	end)
	local mapDiameter = 0
	local function layout()
		local top = controls.mapTop(gui.AbsolutePosition.Y, guiService:GetGuiInset().Y)
		local d = mobile.hud(gui.AbsoluteSize.X, gui.AbsoluteSize.Y).radar
		mapDiameter = d
		map.Size = UDim2.fromOffset(d, d)
		local x = math.floor(math.max(8, d * 0.104))
		map.Position = UDim2.fromOffset(x, top)
		footer.Position = UDim2.fromOffset(x, top + d)
		scale.Scale = math.max(0.44, d / 224)
		title.AnchorPoint = Vector2.zero
		title.Position = UDim2.fromOffset(0, 4)
	end
	guiService:GetPropertyChangedSignal("TopbarInset"):Connect(layout)
	game:GetService("UserInputService"):GetPropertyChangedSignal("PreferredInput"):Connect(layout)
	gui:GetPropertyChangedSignal("AbsolutePosition"):Connect(layout)
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
	layout()
	local flags = {}
	for i = 1, 3 do
		local icon, color = A.diamond(map, "", 0, 0, 28)
		icon.Visible = false
		local scaler = Instance.new("UIScale")
		scaler.Parent = icon
		flags[i] = { icon = icon, color = color, scale = scaler }
	end
	local drone = marker("✚", A.cyan, 19)
	drone.Visible = false
	local nextTime = 0
	local lastPosition: Vector3? = nil
	local lastAngle = 0
	local span = 1100 * math.tan(math.rad(lens.FieldOfView) / 2)
	local visibleBots: { [Instance]: boolean } = {}
	local relayPoint: Vector3? = nil
	local relays = require(game.ReplicatedStorage.shared.DeadHarbor).relays
	local rotation = require(game.ReplicatedStorage.shared.MapRotationConfig)
	local lastTitle = ""
	local lastMode = ""
	local briefingUntil = 0
	footer.Visible = false
	local hidden = false
	local function refreshRelay()
		local stage = game.ReplicatedStorage:GetAttribute("RelayIndex") or 0
		local pad = relays[stage]
		relayPoint = if pad then Vector3.new(pad.x, 0, pad.z) else nil
	end
	if harbor then
		refreshRelay()
		game.ReplicatedStorage:GetAttributeChangedSignal("RelayIndex"):Connect(refreshRelay)
	end
	return function(cam: Camera)
		local now = os.clock()
		-- The lobby is an opaque screen; drop the viewport's render pass behind it.
		local menu = player:GetAttribute("VFMenuOpen") == true
		if menu ~= hidden then
			hidden = menu
			map.Visible = not menu
		end
		if menu or now < nextTime then
			return
		end
		nextTime = now + 1 / 20
		local c = player.Character
		local root = c and c:FindFirstChild("HumanoidRootPart")
		if not root or not root:IsA("BasePart") then
			return
		end
		local pos = root.Position
		local look = cam.CFrame.LookVector
		local heading = math.atan2(look.X, -look.Z)
		local angle = if fixed then 0 else heading
		local center = Vector3.new(pos.X, 0, pos.Z)
		if not lastPosition or quality.mapMoved((center - lastPosition).Magnitude, angle - lastAngle, mapDiameter, span) then
			local up = Vector3.new(math.sin(angle), 0, -math.cos(angle))
			lens.CFrame = CFrame.lookAt(center + Vector3.yAxis * 550, center, up)
			lastPosition, lastAngle = center, angle
		end
		cull(pos)
		local up = lens.CFrame.UpVector
		arrow.Rotation = math.deg(heading - lastAngle)
		local nx, ny = -math.sin(lastAngle), -math.cos(lastAngle)
		local northRadius = 0.39
		local deployment = player:GetAttribute("VFDeployReady")
		local onDock = deployment == "DeadHarbor"
		local duel = game.ReplicatedStorage:GetAttribute("VFPvP") == true
		local explore = player:GetAttribute("VFExploreMap")
		if not onDock or duel or explore then
			objective.Visible = false
		else
			-- Preserve the next bearing when the destination is outside streaming range.
			local pad = relayPoint
			if objective.Visible ~= (pad ~= nil) then
				objective.Visible = pad ~= nil
			end
			if pad then
				local delta = pad - pos
				local x, y = controls.relayPoint(delta:Dot(lens.CFrame.RightVector), delta:Dot(up))
				objective.Position = UDim2.fromScale(x, y)
				-- Keep the bearing true when the destination is due north.
				local dx, dy = x - 0.5 - nx * northRadius, y - 0.5 - ny * northRadius
				local diameter = mapDiameter
				if (dx * dx + dy * dy) * diameter * diameter < 14 * 14 then
					northRadius = if diameter >= 105 and (x - 0.5) * nx + (y - 0.5) * ny > 0.3 then 0.16 else 0
				end
			end
		end
		north.Visible = northRadius > 0
		north.Position = UDim2.fromScale(0.5 + nx * northRadius, 0.5 + ny * northRadius)
		local practice = workspace:FindFirstChild("VF_Practice")
		local localX = pos.X - (if practice then (practice:GetAttribute("Origin") or Vector3.zero).X else 0)
		local explored = rotation.Get(explore)
		local text = if onDock
			then if explored then string.upper(explored.name) elseif game.ReplicatedStorage:GetAttribute("VFPvP")
				then string.upper(game.ReplicatedStorage:GetAttribute("VFRotationMap") or "Dead Harbor")
				else "DEAD HARBOR"
			elseif localX < -42 then "MOTION LAB"
			elseif localX < -9 then "TRAVERSAL"
			else "FOUNDRY"
		if text ~= lastTitle then
			lastTitle = text
			title.Text = text
		end
		local body = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		local stamp = workspace:GetServerTimeNow()
		local lensActive = body and (body:GetAttribute("VFTrueSight") or 0) > stamp
		local jam = not lensActive and body and (body:GetAttribute("VFBlackout") or 0) > stamp
		local scan = lensActive or body and (body:GetAttribute("VFSweep") or 0) > stamp
		local rs = game.ReplicatedStorage
		local mode = rs:GetAttribute("VFMatchMode")
		local currentMode = if onDock then (if explored then "SOLO EXPLORE" elseif duel then mode or "" else "SOLO RELAY") else "TRAINING"
		if currentMode ~= lastMode then
			lastMode = currentMode
			playlist.Text = currentMode
			briefingUntil = now + 2.35
		end
		footer.Visible = now < briefingUntil or jam == true or scan == true or not onDock
		playlist.Visible = now < briefingUntil or not onDock

		local arena = workspace:FindFirstChild("VF_Arena")
		local function plot(icon: GuiObject, point: Vector3)
			local delta = point - pos
			local x, y = controls.relayPoint(delta:Dot(lens.CFrame.RightVector), delta:Dot(up))
			icon.Position = UDim2.fromScale(x, y)
		end
		for i, f in flags do
			local zone = duel and onDock and arena and arena:FindFirstChild("Zone" .. i)
			f.icon.Visible = zone ~= nil and zone ~= false and (mode ~= "RELAY" or rs:GetAttribute("VFZone") == i)
			if f.icon.Visible and zone and zone:IsA("BasePart") then
				plot(f.icon, zone.Position)
				local owner = rs:GetAttribute("VFFlag" .. i)
				f.scale.Scale = math.clamp(mapDiameter / 160, 0.62, 1.3)
				f.color(
					if owner == "Lumen" then A.amber elseif owner == "Vanta" then A.cyan else A.white,
					if mode == "SEARCH & DESTROY" and i == 3 then "B" else string.char(64 + i)
				)
			end
		end
		drone.Visible = body ~= nil and (body:GetAttribute("VFDrone") or 0) > stamp
		if drone.Visible and body and body:GetAttribute("VFDronePosition") then
			plot(drone, body:GetAttribute("VFDronePosition"))
		end
		local function sector(point: Vector3)
			return Vector3.new(math.round(point.X / 32) * 32, point.Y, math.round(point.Z / 32) * 32)
		end
		table.clear(visibleBots)
		local folder = workspace:FindFirstChild("VF_Opponents")
		if folder and onDock and not duel and not explore and not jam then
			for _, bot in folder:GetChildren() do
				local point = bot:GetAttribute("VFPingPosition")
				local pinged = point and (bot:GetAttribute("VFPingUntil") or 0) > stamp
				if scan and not pinged and bot:IsA("Model") and (bot:GetAttribute("VFBotHealth") or 0) > 0 then
					point = sector(bot:GetPivot().Position)
					pinged = true
				end
				if pinged then
					local d = bots[bot] or marker("●", Color3.fromHex("FF5149"), 14)
					bots[bot] = d
					visibleBots[bot] = true
					local offset = point - pos
					local x, y = controls.relayPoint(offset:Dot(lens.CFrame.RightVector), offset:Dot(up))
					d.Position = UDim2.fromScale(x, y)
					if not d.Visible then
						d.Visible = true
					end
				end
			end
		end
		for bot, d in bots do
			if not bot.Parent then
				d:Destroy()
				bots[bot] = nil
			elseif not visibleBots[bot] and d.Visible then
				d.Visible = false
			end
		end
		map.ImageTransparency = if jam then 0.88 else 0.19
		title.Text = if jam
			then "BLACKOUT"
			elseif lensActive then "Orbital VSAT"
			elseif scan then "UAV"
			elseif text == "DEADHARBOR" then "DEAD HARBOR"
			else text
		for _, p in players:GetPlayers() do
			if p == player then
				continue
			end
			local dot = dots[p]
			if not dot then
				dot = marker("◆", Color3.fromHex("7ACFFF"), 12)
				dots[p] = dot
			end
			local h = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
			local peer = h and h.RootPart
			local visible = false
			local enemy = onDock
				and duel
				and p:GetAttribute("VFTeam") ~= nil
				and player:GetAttribute("VFTeam") ~= p:GetAttribute("VFTeam")
			dot.TextColor3 = if enemy then Color3.fromHex("FF695E") else Color3.fromHex("7ACFFF")
			local ping = enemy
				and p.Character
				and (p.Character:GetAttribute("VFPingUntil") or 0) > stamp
				and p.Character:GetAttribute("VFPingPosition")
			local ghostHidden = enemy
				and p:GetAttribute("VFPerkGhost") == true
				and peer ~= nil
				and (peer.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude > 1.5
			local detectedByScan = scan and not ghostHidden and h and (h:GetAttribute("VFCloak") or 0) <= stamp
			dot.Text = if enemy and not detectedByScan then "●" elseif enemy then "▲" else "◆"
			if
				peer
				and not jam
				and h
				and h.Health > 0
				and deployment == p:GetAttribute("VFDeployReady")
				and (
					not onDock
					or (
						duel
						and player:GetAttribute("VFTeam") ~= nil
						and (
							player:GetAttribute("VFTeam") == p:GetAttribute("VFTeam")
							or (enemy and (detectedByScan or ping))
						)
					)
				)
			then
				local delta = (if ping then ping elseif enemy and scan then sector(peer.Position) else peer.Position)
					- pos
				if enemy then
					local x, y = controls.relayPoint(delta:Dot(lens.CFrame.RightVector), delta:Dot(up))
					dot.Position = UDim2.fromScale(x, y)
					visible = true
				elseif delta.Magnitude < 51 then
					dot.Position =
						UDim2.fromScale(0.5 + delta:Dot(lens.CFrame.RightVector) / 115.6, 0.5 - delta:Dot(up) / 115.6)
					visible = true
				end
			end
			dot.Visible = visible
		end
	end
end
