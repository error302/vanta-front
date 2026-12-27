--!strict
-- A single world-space dial on the upper end of the capture cylinder.
-- Keep the paint on the deck so feet, walls and props occlude the markings.
local COUNT = 32
local polar = math.pi * 2 / COUNT
local function draw(pad: BasePart): SurfaceGui
	local face = Instance.new("SurfaceGui")
	face.Name = "VF_ZoneDial"
	face.Face = Enum.NormalId.Right
	face.LightInfluence = 0
	face.Active = false
	face.CanvasSize = Vector2.new(512, 512)
	face.MaxDistance = 130
	for i = 1, COUNT do
		local a = (i - 1) * polar
		local cardinal = (i - 1) % 8 == 0
		local mark = Instance.new("Frame")
		mark.Name = tostring(i)
		mark.AnchorPoint = Vector2.new(0.5, 0.5)
		mark.BorderSizePixel = 0
		mark.Size = if cardinal then UDim2.fromOffset(15, 32) else UDim2.fromOffset(44, 9)
		local radius = if cardinal then 237 else 249
		mark.Position = UDim2.fromOffset(256 + radius * math.sin(a), 256 - radius * math.cos(a))
		mark.Rotation = (i - 1) * 360 / COUNT
		mark.Parent = face
	end
	face.Parent = pad
	return face
end

return function(pad: BasePart, enabled: boolean, ink: Color3, percent: number, contested: boolean)
	local current = pad:FindFirstChild("VF_ZoneDial") :: SurfaceGui?
	if not enabled then
		pad.LocalTransparencyModifier = 1
		if current then
			current.Enabled = false
		end
		return
	end
	local face = current or draw(pad)
	local filled = math.floor(math.clamp(percent, 0, 100) * COUNT / 100)
	if
		face.Enabled
		and face:GetAttribute("Ink") == ink
		and face:GetAttribute("Filled") == filled
		and face:GetAttribute("Contested") == contested
	then
		return
	end
	face.Enabled = true
	pad.LocalTransparencyModifier = 0.88
	face:SetAttribute("Ink", ink)
	face:SetAttribute("Filled", filled)
	face:SetAttribute("Contested", contested)
	for _, child in face:GetChildren() do
		if child:IsA("Frame") then
			local index = tonumber(child.Name) or 0
			local lit = index <= filled
			child.BackgroundColor3 = if contested and index % 4 < 2
				then Color3.fromHex("FFF5E0")
				elseif lit then Color3.fromHex("DFFFFB")
				else ink
			child.BackgroundTransparency = if filled > 0 and not lit then 0.45 else 0
		end
	end
end
