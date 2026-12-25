--!strict
-- Icons are drawn locally. The weapon portrait shares the actual ARC mesh.
local storage = game:GetService("ReplicatedStorage")
local players = game:GetService("Players")
local input = game:GetService("UserInputService")
local inputs = require(script.Parent.Inputs)
local catalog = require(storage.shared.TrialArsenal)
local kit = require(storage.shared.FieldKit)
local remote = storage:WaitForChild("VF_Request") :: RemoteEvent
local enabled = game:GetService("RunService"):IsStudio() and game.PlaceId == 0
local white = Color3.fromHex("F4FAFF")
local amber = Color3.fromHex("FFC15C")
local function block(p: Instance, x: number, y: number, w: number, h: number, angle: number?)
	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.new(0.5, x, 0.5, y)
	f.Size = UDim2.fromOffset(w, h)
	f.Rotation = angle or 0
	f.BorderSizePixel = 0
	f.BackgroundColor3 = white
	f.Parent = p
	return f
end
local function button(p: Instance, name: string)
	local b = Instance.new("TextButton")
	b.Name = name
	b.BackgroundTransparency = 1
	b.Size = UDim2.fromScale(1, 1)
	b.Text = ""
	b.Selectable = false
	b.AutoButtonColor = false
	b.Parent = p
	b.Activated:Connect(function()
		if not inputs.enabled() then
			return
		end
		if name == "Frag" or name == "Smoke" then
			remote:FireServer("Gear", name, workspace.CurrentCamera.CFrame.LookVector)
		else
			remote:FireServer(name)
		end
	end)
	return b
end
local function glyph(p: Instance)
	local view = Instance.new("ViewportFrame")
	view.Size = UDim2.fromScale(1, 1)
	view.BackgroundTransparency = 1
	view.Ambient = white
	view.LightColor = white
	view.Parent = p
	local art = storage:FindFirstChild("VF_Cyber")
	local src = art and art:FindFirstChild("ARC7", true)
	if not src or not src:IsA("MeshPart") then
		return nil
	end
	local gun = src:Clone()
	for _, child in gun:GetChildren() do
		if child:IsA("SurfaceAppearance") then
			child:Destroy()
		end
	end
	gun.TextureID = ""
	gun.Color = white
	gun.Material = Enum.Material.SmoothPlastic
	gun.CFrame = CFrame.identity
	gun.Parent = view
	local cam = Instance.new("Camera")
	cam.FieldOfView = 24
	cam.CFrame = CFrame.lookAt(Vector3.xAxis * math.max(gun.Size.Y * 2.6, gun.Size.Z * 0.78), Vector3.zero)
	cam.Parent = view
	view.CurrentCamera = cam
	return view
end
return function(ammo: Frame, title: TextLabel, streak: Frame, points: TextLabel)
	local zone = button(ammo, "Cycle")
	local action = button(streak, "Streak")
	action.Size = UDim2.new(1, 0, 1, 14)
	action.Position = UDim2.fromOffset(0, -7)
	local gun = glyph(ammo)
	if gun then
		gun.Size = UDim2.fromOffset(47, 19)
		gun.Position = UDim2.fromOffset(9, 11)
	end
	local silhouette = Instance.new("Frame")
	silhouette.Size = UDim2.fromOffset(54, 22)
	silhouette.Position = UDim2.fromOffset(5, 10)
	silhouette.BackgroundTransparency = 1
	silhouette.Parent = ammo
	local lastKind = ""
	local function shape(kind: string)
		if lastKind == kind then
			return
		end
		lastKind = kind
		silhouette:ClearAllChildren()
		if kind == "HANDGUN" then
			block(silhouette, 0, -4, 25, 6)
			block(silhouette, 7, 3, 6, 12, -13)
			block(silhouette, 2, 1, 6, 2)
			return
		end
		local compact = kind == "SMG"
		local long = kind == "SNIPER"
		block(silhouette, 1, 0, if compact then 21 else 28, 6)
		block(silhouette, if compact then -11 else -17, 0, if long then 20 else 12, 2)
		block(silhouette, 14, -1, 10, 3)
		block(silhouette, 19, 0, 5, 8)
		block(silhouette, 7, 5, 4, 9, -16)
		if long then
			block(silhouette, 0, -5, 14, 4)
		elseif kind == "SHOTGUN" then
			block(silhouette, -12, 3, 12, 3)
		else
			block(silhouette, -3, 5, if kind == "LMG" then 10 else 4, 8, 12)
		end
	end
	local knife = block(zone, 0, 0, 1, 1)
	knife.BackgroundTransparency = 1
	block(knife, -11, 3, 14, 5, -16)
	block(knife, -4, 1, 2, 12, -16)
	block(knife, 8, -2, 21, 6, -16)
	block(knife, 18, -5, 5, 5, 29)
	local fists = block(zone, 0, 0, 1, 1)
	fists.BackgroundTransparency = 1
	for i = -1, 2 do
		block(fists, 5 * i - 2, -4, 4, 11 - math.abs(i), 0)
	end
	block(fists, 0, 5, 18, 6)
	block(fists, -9, 2, 5, 9, -30)
	local icons = {}
	for i, name in { "Frag", "Smoke" } do
		local b = button(ammo, name)
		b.Size = UDim2.fromOffset(42, 44)
		b.BackgroundColor3 = Color3.fromHex("111A24")
		b.BackgroundTransparency = 0.66
		Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
		local body = block(b, -3, 3, if i == 1 then 15 else 12, if i == 1 then 16 else 19)
		Instance.new("UICorner", body).CornerRadius = UDim.new(0, if i == 1 then 7 else 2)
		block(b, -3, -7, 7, 4)
		block(b, 2, -10, 12, 2, 8)
		block(b, 8, -5, 2, 11, -16)
		for j = -1, 1 do
			block(b, -3, 3 + j * 4, if i == 1 then 11 else 8, 1).BackgroundColor3 = Color3.fromHex("263847")
		end
		if i == 1 then
			block(b, -3, 3, 1, 14).BackgroundColor3 = Color3.fromHex("263847")
		end
		local count = Instance.new("TextLabel")
		count.BackgroundTransparency = 1
		count.Size = UDim2.fromOffset(12, 14)
		count.Position = UDim2.fromOffset(28, 26)
		count.TextColor3 = white
		count.TextStrokeTransparency = 0.2
		count.Font = Enum.Font.RobotoCondensed
		count.TextSize = 13
		count.Parent = b
		local key = count:Clone()
		key.Position = UDim2.fromOffset(1, 1)
		key.Text = if i == 1 then "G" else "B"
		key.TextColor3 = amber
		key.Parent = b
		table.insert(icons, { b = b, key = key, count = count, name = name })
	end
	local last = ""
	return function(h: Humanoid?, narrow: boolean, downs: number, loading: boolean)
		if not h then
			return
		end
		local id = h:GetAttribute("VFWeapon") or "ar_01"
		local slot = h:GetAttribute("VFSlot") or "Gun"
		local used = h:GetAttribute("VFUsed") or 0
		local hardline = players.LocalPlayer ~= nil and players.LocalPlayer:GetAttribute("VFPerkHardline") == true
		local ready = kit.ready(downs * 100, used, hardline)
		local touch = input.PreferredInput == Enum.PreferredInput.Touch
		local signature = table.concat({
			slot,
			id,
			tostring(narrow),
			tostring(touch),
			tostring(loading),
			tostring(h:GetAttribute("VFFrag")),
			tostring(h:GetAttribute("VFSmoke")),
			tostring(ready),
			tostring(downs),
			tostring(used),
		}, "/")
		if signature == last then
			return
		end
		last = signature
		knife.Visible = slot == "Knife" or slot == "Baton"
		fists.Visible = slot == "Fists"
		local useMesh = gun ~= nil and id == "ar_01"
		silhouette.Visible = slot == "Gun" and not narrow and not useMesh
		if silhouette.Visible then
			shape(catalog.get(id).kind)
		end
		if gun then
			gun.Visible = slot == "Gun" and not narrow and useMesh
		end
		title.Text = if slot == "Fists" then "FISTS" else catalog.get(id).name
		for i, icon in icons do
			icon.b.Visible = enabled
			icon.b.Position = if narrow
				then UDim2.new(1, 3 + 43 * (i - 1), 0, 6)
				else UDim2.fromOffset(-94 + 45 * (i - 1), 4)
			icon.key.Visible = not touch
			local n = h:GetAttribute("VF" .. icon.name) or 0
			icon.count.Text = tostring(n)
			icon.count.TextColor3 = if n > 0 then white else amber
			icon.b.Active = n > 0
		end
		action.Visible = enabled and ready ~= nil
		points.TextColor3 = if action.Visible then amber else white
		if enabled then
			local nextTier = if used < 3 then kit.tiers[used + 1] else 0
			if hardline and nextTier > 0 then
				nextTier = math.max(0, nextTier - 100)
			end
			points.Text = if ready
				then (if touch then "TAP  " else "[4]  ") .. kit.names[ready]
				elseif used == 3 then "COMPLETE"
				else kit.names[used + 1] .. "  " .. math.round(downs * 100) .. " / " .. nextTier
		end
	end
end
