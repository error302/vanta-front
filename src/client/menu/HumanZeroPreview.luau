--!strict
-- Lobby cosmetic preview of the approved human ZERO. Never used as a gameplay rig.
type Draw = (visible: boolean, time: number, animate: boolean, yaw: number?) -> ()

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ContentProvider = game:GetService("ContentProvider")
local ZeroMenuIdle = require(script.Parent:WaitForChild("ZeroMenuIdle"))

-- The approved ZERO atlas is shared by all 11 imported material primitives.
-- Colors are area-weighted median samples of that exact GLB's albedo UVs;
-- mesh IDs were matched against source primitive bounding-box dimensions.
local atlasColor = "rbxassetid://136574955705992"
local atlasNormal = "rbxassetid://129171422842018"
local palette: { [string]: { color: Color3, material: Enum.Material, reflectance: number? } } = {
	["rbxassetid://136117310877873"] = { color = Color3.fromRGB(64, 71, 57), material = Enum.Material.Plastic },
	["rbxassetid://82303506928718"] = { color = Color3.fromRGB(84, 93, 80), material = Enum.Material.Plastic },
	["rbxassetid://125592717449770"] = { color = Color3.fromRGB(41, 45, 43), material = Enum.Material.Plastic },
	["rbxassetid://76516210515943"] = { color = Color3.fromRGB(117, 112, 93), material = Enum.Material.Plastic },
	["rbxassetid://74841718733050"] = { color = Color3.fromRGB(103, 108, 88), material = Enum.Material.Plastic },
	["rbxassetid://112318176663379"] = {
		color = Color3.fromRGB(42, 48, 43),
		material = Enum.Material.SmoothPlastic,
		reflectance = 0.04,
	},
	["rbxassetid://89804399226026"] = {
		color = Color3.fromRGB(86, 94, 80),
		material = Enum.Material.SmoothPlastic,
		reflectance = 0.04,
	},
	["rbxassetid://135509018775413"] = {
		color = Color3.fromRGB(71, 73, 69),
		material = Enum.Material.Metal,
		reflectance = 0.16,
	},
	["rbxassetid://120591160434116"] = { color = Color3.fromRGB(67, 66, 59), material = Enum.Material.Plastic },
	["rbxassetid://130166625244675"] = { color = Color3.fromRGB(169, 167, 149), material = Enum.Material.Plastic },
	["rbxassetid://82016501844745"] = {
		color = Color3.fromRGB(33, 45, 45),
		material = Enum.Material.SmoothPlastic,
		reflectance = 0.04,
	},
}

local function findSource(): Model?
	local config =
		require(ReplicatedStorage:WaitForChild("shared"):WaitForChild("Config"):WaitForChild("LobbyOperator"))
	if not config.Enabled then
		return nil
	end
	local assets = ReplicatedStorage:FindFirstChild("VF_HumanZeroAssets_DEV_ONLY")
	local source = assets and assets:FindFirstChild("HumanZero")
	if source and source:IsA("Model") then
		return source
	end
	return nil
end

local function prepare(model: Model, knownAsset: boolean)
	local pending: { { part: MeshPart, appearance: SurfaceAppearance } } = {}
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") then
			item.Anchored = true
			item.CanCollide = false
			item.CanTouch = false
			item.CanQuery = false
			item.CastShadow = item.Transparency < 0.95
			if item:IsA("MeshPart") then
				local fallback = palette[item.MeshId]
				local appearance = item:FindFirstChildOfClass("SurfaceAppearance")
				-- SurfaceAppearance map properties are Plugin-only, even for reads.
				-- Match the verified import and its exact mesh IDs instead.
				if knownAsset and fallback and appearance then
					-- An unavailable image must never show the entire character as white clay.
					-- Detach the cloned PBR surface while the two authored images load.
					item.Color = fallback.color
					item.Material = fallback.material
					item.Reflectance = fallback.reflectance or 0
					appearance.Parent = nil
					table.insert(pending, { part = item, appearance = appearance })
				end
			end
		end
	end
	if #pending == 0 then
		return
	end
	model:SetAttribute("TextureState", "fallback-loading")
	local destroyed = false
	model.Destroying:Connect(function()
		destroyed = true
		for _, entry in pending do
			entry.appearance:Destroy()
		end
		table.clear(pending)
	end)
	task.spawn(function()
		local loaded: { [string]: boolean } = {}
		-- Preload typed ImageLabel instances rather than untyped URI strings:
		-- the latter returned false failures for the exact same atlas.
		local colorProbe = Instance.new("ImageLabel")
		colorProbe.Image = atlasColor
		local normalProbe = Instance.new("ImageLabel")
		normalProbe.Image = atlasNormal
		local ok = pcall(function()
			ContentProvider:PreloadAsync({ colorProbe, normalProbe }, function(id, status)
				loaded[id] = status == Enum.AssetFetchStatus.Success
			end)
		end)
		colorProbe:Destroy()
		normalProbe:Destroy()
		if destroyed then
			return
		end
		local ready = ok and loaded[atlasColor] == true and loaded[atlasNormal] == true
		for _, entry in pending do
			if ready then
				entry.part.Color = Color3.new(1, 1, 1)
				entry.part.Material = Enum.Material.SmoothPlastic
				entry.part.Reflectance = 0
				entry.appearance.Color = Color3.new(1, 1, 1)
				entry.appearance.Parent = entry.part
			else
				entry.appearance:Destroy()
			end
		end
		table.clear(pending)
		model:SetAttribute("TextureState", if ready then "authored-atlas" else "fallback-unavailable")
	end)
end

local function partVertical(part: BasePart): (number, number)
	local minY, maxY = math.huge, -math.huge
	local sx, sy, sz = part.Size.X * 0.5, part.Size.Y * 0.5, part.Size.Z * 0.5
	for _, ox in { -sx, sx } do
		for _, oy in { -sy, sy } do
			for _, oz in { -sz, sz } do
				local y = part.CFrame:PointToWorldSpace(Vector3.new(ox, oy, oz)).Y
				minY = math.min(minY, y)
				maxY = math.max(maxY, y)
			end
		end
	end
	return minY, maxY
end

-- GetBoundingBox includes the transparent RootPart, which extends below the
-- boots. Scale and plant from visible MeshParts only.
local function visibleExtents(model: Model): (number, number)
	local minY, maxY = math.huge, -math.huge
	for _, item in model:GetDescendants() do
		if item:IsA("MeshPart") and item.Transparency < 0.95 then
			local low, high = partVertical(item)
			minY = math.min(minY, low)
			maxY = math.max(maxY, high)
		end
	end
	return minY, maxY
end

local function plant(model: Model, base: CFrame, yaw: number)
	model:PivotTo(CFrame.new(base.Position) * CFrame.Angles(0, yaw, 0))
	local minY = visibleExtents(model)
	model:PivotTo(model:GetPivot() + Vector3.new(0, base.Position.Y - minY, 0))
end

local function shadowPart(folder: Folder, name: string): Part
	local shadow = Instance.new("Part")
	shadow.Name = name
	shadow.Shape = Enum.PartType.Cylinder
	shadow.Anchored = true
	shadow.CanCollide = false
	shadow.CanTouch = false
	shadow.CanQuery = false
	shadow.CastShadow = false
	shadow.Material = Enum.Material.SmoothPlastic
	shadow.Color = Color3.fromHex("07090C")
	shadow.Transparency = 0.22
	shadow.Size = Vector3.new(0.05, 0.98, 0.58)
	shadow.Parent = folder
	return shadow
end

local function placeShadow(shadow: Part, foot: Vector3, floorY: number)
	shadow.CFrame = CFrame.new(foot.X, floorY + 0.02, foot.Z) * CFrame.Angles(0, 0, math.rad(90))
end

return function(folder: Folder, base: CFrame, operatorId: string, portrait: boolean?, localPreview: boolean?): Draw?
	if operatorId ~= "op_zero" then
		return nil
	end
	local source = findSource()
	if not source then
		return nil
	end
	local config =
		require(ReplicatedStorage:WaitForChild("shared"):WaitForChild("Config"):WaitForChild("LobbyOperator"))
	local model = source:Clone()
	model.Name = "HumanZeroPreview"
	model:SetAttribute("LobbyAssetId", config.AssetId)
	model:SetAttribute("CosmeticOnly", true)
	prepare(model, config.AssetId == 117912996699104)
	local minY, maxY = visibleExtents(model)
	local visibleHeight = maxY - minY
	if visibleHeight > 0.1 then
		model:ScaleTo(model:GetScale() * (config.TargetHeight / visibleHeight))
	end
	-- Imported Scene has bones and an AnimationController, but the place model
	-- dropped VF_ZERO_MenuIdle_Prototype_4s. Play the locally baked clip.
	for _, item in model:GetDescendants() do
		if item:IsA("Animator") or item:IsA("AnimationController") then
			item:Destroy()
		end
	end
	-- Keep the baked idle pose. Extra upper-arm adduction buried both arms
	-- inside the vest; the source clip already hangs the hands clear of the torso.
	ZeroMenuIdle.apply(model, 0, false)
	model:SetAttribute("IdlePlayback", "menu-idle-clip")
	local leftShadow = shadowPart(folder, "FootShadowL")
	local rightShadow = shadowPart(folder, "FootShadowR")
	local shown = false
	local previousYaw = 0
	local fallback: Draw? = nil
	local watches: { RBXScriptConnection } = {}
	local function disconnect()
		for _, watch in watches do
			watch:Disconnect()
		end
		table.clear(watches)
	end
	folder.Destroying:Connect(function()
		disconnect()
		model:Destroy()
		leftShadow:Destroy()
		rightShadow:Destroy()
	end)

	-- A failed mesh can leave a perfectly posed skeleton with only shadows
	-- visible. Use the existing alternate ZERO for this preview's lifetime.
	-- Remote squad members keep their separate, unarmed presentation.
	if localPreview then
		local alternate = require(script.Parent.ZeroPreview)
		local function checkMesh(id: string)
			local status = if id == "" then Enum.AssetFetchStatus.Failure else ContentProvider:GetAssetFetchStatus(id)
			if fallback or (status ~= Enum.AssetFetchStatus.Failure and status ~= Enum.AssetFetchStatus.TimedOut) then
				return
			end
			-- Keep the taller helmet below the PLAY header on the rear of the deck.
			local origin = if portrait then base else base + Vector3.new(0, 0, -2.2)
			local draw = alternate(folder, origin, operatorId, portrait)
			if draw then
				disconnect()
				fallback = draw
				model.Parent = nil
				leftShadow.Parent = nil
				rightShadow.Parent = nil
				folder:SetAttribute("ZeroPreview", "mesh-fallback")
				if shown then
					draw(true, 0, false, previousYaw)
				end
			end
		end
		for _, item in model:GetDescendants() do
			if item:IsA("MeshPart") then
				local id = item.MeshId
				checkMesh(id)
				if fallback then
					break
				end
				if id ~= "" then
					table.insert(watches, ContentProvider:GetAssetFetchStatusChangedSignal(id):Connect(function()
						checkMesh(id)
					end))
				end
			end
		end
	end
	return function(visible: boolean, time: number, animate: boolean, yaw: number?)
		if fallback then
			fallback(visible, time, animate, yaw)
			return
		end
		if not visible then
			model.Parent = nil
			leftShadow.Parent = nil
			rightShadow.Parent = nil
			shown = false
			return
		end
		local nextYaw = yaw or 0
		ZeroMenuIdle.apply(model, time, animate)
		if not shown or previousYaw ~= nextYaw or not model.Parent then
			previousYaw = nextYaw
			-- Face the PLAY camera in a three-quarter hero stance.
			plant(model, base, math.pi - 0.38 + nextYaw)
			model.Parent = folder
			shown = true
		else
			-- Idle bone motion can lift the soles; keep the visible boots on the deck.
			local soleY = visibleExtents(model)
			if math.abs(soleY - base.Position.Y) > 0.002 then
				model:PivotTo(model:GetPivot() + Vector3.new(0, base.Position.Y - soleY, 0))
			end
		end
		local left = model:FindFirstChild("Foot.L", true)
		local right = model:FindFirstChild("Foot.R", true)
		leftShadow.Parent = folder
		rightShadow.Parent = folder
		if left and left:IsA("Bone") then
			placeShadow(leftShadow, left.WorldPosition, base.Position.Y)
		end
		if right and right:IsA("Bone") then
			placeShadow(rightShadow, right.WorldPosition, base.Position.Y)
		end
	end
end
