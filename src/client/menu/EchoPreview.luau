--!strict
-- DEV_ONLY geometry and motion inspection. All three existing
-- skinned mesh assets share the same skeleton but have different origins.
local assets = game:GetService("AssetService")
local encoding = game:GetService("EncodingService")
local source = script.Parent:FindFirstChild("EchoLocal")
local meshes = { "118420973529708", "126258798682052", "97251911199976" }
local names = { "Body", "Head", "Hair" }
-- Image assets, in mesh order. Never use the rejected white body image or
-- a Decal container id here. Leave empty until all three are approved.
local maps: { string } = {}
local function bindMaps(parts: { MeshPart }): boolean
	local unique: { [string]: boolean } = {}
	local uris: { string } = {}
	for i = 1, #names do
		local id = maps[i]
		if not id or not id:match("^[1-9]%d*$") or id == "128982249020689" or unique[id] then
			return false
		end
		unique[id] = true
		uris[i] = "rbxassetid://" .. id
	end
	-- Do not switch a single mesh until every image, including the hair
	-- opacity atlas, is available on this client.
	local loaded: { [string]: boolean } = {}
	local ok = pcall(function()
		game:GetService("ContentProvider"):PreloadAsync(uris, function(uri, status)
			loaded[uri] = status == Enum.AssetFetchStatus.Success
		end)
	end)
	for _, uri in uris do
		if not ok or not loaded[uri] then
			return false
		end
	end
	for i, part in parts do
		if not part.Parent then
			return false
		end
		part.TextureID = uris[i]
		part.Color = Color3.new(1, 1, 1)
	end
	return true
end

-- Keep diagnostic colors confined to the Studio inspector.
local swatches = { Color3.fromRGB(113, 107, 91), Color3.fromRGB(157, 110, 85), Color3.fromRGB(38, 30, 27) }
type Clip = { duration: number, count: number, tracks: { number } }
type Draw = (boolean, number, boolean, number?) -> ()

local function decode(data: Folder, name: string): buffer
	local packed = require(data:FindFirstChild(name) :: ModuleScript)
	return encoding:DecompressBuffer(encoding:Base64Decode(buffer.fromstring(packed)), Enum.CompressionAlgorithm.Zstd)
end

local function readPose(bytes: buffer, offset: number): CFrame
	return CFrame.new(
		buffer.readf32(bytes, offset),
		buffer.readf32(bytes, offset + 4),
		buffer.readf32(bytes, offset + 8),
		buffer.readf32(bytes, offset + 12),
		buffer.readf32(bytes, offset + 16),
		buffer.readf32(bytes, offset + 20),
		buffer.readf32(bytes, offset + 24)
	)
end

return function(folder: Folder, base: CFrame): Draw?
	if not game:GetService("RunService"):IsStudio() or not source or not source:IsA("Folder") then
		return nil
	end
	local data = source :: Folder
	local model = Instance.new("Model")
	model.Name = "EchoPreview"
	model:SetAttribute("CosmeticOnly", true)
	local parts: { MeshPart } = {}
	local bones: { { Bone } } = {}
	local alive = true
	local ready = false
	local function dispose()
		alive = false
		model:Destroy()
	end
	folder.Destroying:Once(dispose)
	local rig
	local motion: { [string]: buffer } = {}
	local function load()
		rig = require(data:FindFirstChild("Rig") :: ModuleScript)
		motion.Idle = decode(data, "Idle")
		motion.Walk = decode(data, "Walk")
		for idx, id in meshes do
			local part = assets:CreateMeshPartAsync(Content.fromUri("rbxassetid://" .. id))
			if not alive then
				part:Destroy()
				return
			end
			part.Name = names[idx]
			part.Anchored = true
			part.CanCollide = false
			part.CanTouch = false
			part.CanQuery = false
			part.CastShadow = true
			part.Size *= rig.scale
			part.Color = swatches[idx]
			part.Parent = model
			parts[idx] = part
			local skeleton: { Bone } = {}
			for i, joint in rig.joints do
				local bone = Instance.new("Bone")
				bone.Name = joint.name
				bone.CFrame = if joint.parent == 0 then joint.rest - rig.centers[idx] else joint.rest
				bone.Parent = if joint.parent == 0 then part else skeleton[joint.parent]
				skeleton[i] = bone
			end
			bones[idx] = skeleton
		end
		local textured = bindMaps(parts)
		if alive then
			folder:SetAttribute("EchoTexturesReady", textured)
			ready = true
			folder:SetAttribute("EchoStatus", "geometry")
		end
	end
	folder:SetAttribute("EchoTexturesReady", false)
	folder:SetAttribute("EchoStatus", "loading")
	task.spawn(function()
		local ok, problem = pcall(load)
		if not ok and alive then
			folder:SetAttribute("EchoStatus", "unavailable")
			warn("ECHO preview unavailable", problem)
			dispose()
		end
	end)
	local rotation: number? = nil
	local lastTime = -1
	local lastWalk = false
	return function(visible, time, animate, yaw)
		if not ready or not alive then
			return
		end
		if not visible then
			model.Parent = nil
			rotation = nil
			return
		end
		local angle = yaw or 0
		if rotation ~= angle then
			local root = base * CFrame.Angles(0, math.pi + 0.22 + angle, 0)
			for i, part in parts do
				part.CFrame = root * CFrame.new(rig.centers[i])
			end
			rotation = angle
		end
		local t = if animate then time else 0
		local walking = folder:GetAttribute("EchoWalk") == true
		if lastTime ~= t or walking ~= lastWalk then
			lastWalk = walking
			local clip: Clip = if walking then rig.Walk else rig.Idle
			local bytes = if walking then motion.Walk else motion.Idle
			local frame = (t % clip.duration) / clip.duration * clip.count
			local from = math.floor(frame)
			local stride = #clip.tracks * 28
			for i, index in clip.tracks do
				local offset = from * stride + (i - 1) * 28
				local pose = readPose(bytes, offset):Lerp(readPose(bytes, offset + stride), frame - from)
				for _, skeleton in bones do
					skeleton[index].Transform = pose
				end
			end
			lastTime = t
		end
		if not model.Parent then
			model.Parent = folder
		end
	end
end
