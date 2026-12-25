--!strict
-- DEV_ONLY. Freight shells over the existing two training lane headers.
local v, rgb = Vector3.new, Color3.fromHex
local frame, hardware, hazard = rgb("243139"), rgb("919E9E"), rgb("D0983F")

local function stencil(panel: BasePart, caption: string, detail: string)
	local face = Instance.new("SurfaceGui")
	face.Face = Enum.NormalId.Back
	face.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	face.CanvasSize = Vector2.new(696, 204)
	face.LightInfluence = 0.54
	face.MaxDistance = 90
	face.Parent = panel
	for line, text in { caption, detail } do
		local ink = Instance.new("TextLabel")
		ink.Size = UDim2.fromScale(0.94, if line == 1 then 0.6 else 0.24)
		ink.Position = UDim2.fromScale(0.03, if line == 1 then 0.045 else 0.68)
		ink.BackgroundTransparency = 1
		ink.Font = if line == 1 then Enum.Font.GothamBold else Enum.Font.Code
		ink.TextScaled = true
		ink.TextColor3 = rgb("E5DCC3")
		ink.Text = text
		ink.Parent = face
	end
end

return function(scene: Instance)
	local assembly = Instance.new("Model")
	assembly.Name = "VF_CargoGates"
	for _, side in { -1, 1 } do
		local paint = if side < 0 then rgb("2B4965") else rgb("613E38")
		local dark = paint:Lerp(frame, 0.55)
		local function box(name: string, x: number, y: number, z: number, size: Vector3, color: Color3): Part
			local p = Instance.new("Part")
			p.Name = name
			p.Size = size
			p.Position = v(side * x, y, z)
			p.Material = Enum.Material.Metal
			p.Color = color
			p.Anchored = true
			p.CastShadow = false
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
			p.Parent = assembly
			return p
		end

		box("Skin", 25, 13.3, -14, v(38, 6.56, 2.8), paint)
		for _, y in { 10.18, 16.42 } do
			box("Sill", 25, y, -14, v(38, 0.36, 3.18), dark)
			for _, x in { 6.42, 43.58 } do
				box("Casting", x, y, -12.45, v(0.84, 0.46, 0.42), frame)
				box("Socket", x, y, -12.23, v(0.38, 0.15, 0.04), rgb("101921"))
			end
		end
		-- Twin doors next to the central aisle. Rib spacing leaves a flat bay for painted codes.
		for _, x in { 6.18, 10.2, 14.2, 43.8 } do
			box("DoorSeal", x, 13.3, -12.54, v(0.29, 5.91, 0.22), dark)
		end
		for _, x in { 8.2, 12.2 } do
			box("LockRod", x, 13.3, -12.28, v(0.14, 5.93, 0.15), hardware)
			for _, y in { 11.25, 15.35 } do
				box("Bracket", x, y, -12.39, v(0.52, 0.29, 0.48), frame)
			end
			box("Latch", x + 0.52, 12, -12.14, v(1.3, 0.17, 0.18), hardware).Orientation = v(0, 0, -6 * side)
		end
		for i = 0, 18 do
			local x = 15.4 + i * 1.5
			if i == 0 or i >= 6 then
				box("Rib", x, 13.3, -12.56, v(0.64, 5.92, 0.23), dark)
			end
		end
		local panel = box("LaneCode", 19.9, 13.3, -12.58, v(7.1, 2.08, 0.08), paint)
		if side < 0 then
			stencil(panel, "01  TRAVERSAL", "VFAU  047182   /   42G1")
		else
			stencil(panel, "02  TARGETS", "VFAU  106329   /   42G1")
		end
		for _, x in { 7, 43 } do
			box("Support", x, 5.8, -12.92, v(1.8, 6.42, 0.25), frame)
			box("Flange", x - 0.84, 5.8, -12.77, v(0.17, 6.42, 0.19), hardware)
			for i = 0, 3 do
				box("Caution", x, 3.45 + i * 0.76, -12.76, v(1.45, 0.37, 0.05), hazard).Orientation = v(0, 0, 24 * side)
			end
		end
	end
	assembly.Parent = scene
end
