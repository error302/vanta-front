--!strict
-- Cosmetic lobby-only stage. The server supplies actual same-server Roblox
-- Party members. No synthetic rigs, fake leaders or combat equipment.
local Players = game:GetService("Players")
local preview = require(script.Parent.ZeroPreview)
local Components = require(script.Parent.Components)
type Draw = (boolean, number) -> ()
local PartyPreview = {}
local offsets = {
	Vector3.new(-2.65, 0, -1.55),
	Vector3.new(2.65, 0, -1.55),
	Vector3.new(-4.85, 0, -3.15),
}

local function addName(host: Folder, point: Vector3, label: string): BillboardGui
	local anchor = Instance.new("Part")
	anchor.Name = "NameplateAnchor"
	anchor.Size = Vector3.one * 0.05
	anchor.Position = point
	anchor.Transparency = 1
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanTouch = false
	anchor.CanQuery = false
	anchor.CastShadow = false
	anchor.Parent = host
	local gui = Instance.new("BillboardGui")
	gui.Name = "PartyNameplate"
	gui.Size = UDim2.fromOffset(132, 22)
	gui.AlwaysOnTop = false
	gui.MaxDistance = 60
	gui.Enabled = false
	gui.Parent = anchor
	local name = Components.Label(gui, {
		color = "75DDFF",
		text = label,
		size = UDim2.fromScale(1, 1),
		align = Enum.TextXAlignment.Center,
		textSize = 13,
		truncate = Enum.TextTruncate.AtEnd,
	})
	name.TextStrokeTransparency = 0.06
	name.FontFace = Components.Face(Enum.FontWeight.Bold)
	return gui
end

function PartyPreview.new(stageFolder: Folder, base: CFrame)
	local root = Instance.new("Folder")
	root.Name = "PartyPreview"
	root.Parent = stageFolder
	local localPlayer = Players.LocalPlayer
	-- A real gamertag above the player's own operator, even in a solo lobby.
	-- Project the stage's world anchor into the existing menu UI so the text
	-- is not affected by world lighting, occlusion or depth of field.
	local menuRoot = localPlayer:WaitForChild("PlayerGui"):WaitForChild("VF_Menu"):WaitForChild("Root") :: Frame
	local ownPoint = base.Position + Vector3.new(0, 6.32, 0)
	local ownLabel = Components.Label(menuRoot, {
		name = "LocalPlayerNameplate",
		color = "F4D66C",
		text = localPlayer.Name,
		size = UDim2.fromOffset(200, 22),
		anchor = Vector2.new(0.5, 0.5),
		align = Enum.TextXAlignment.Center,
		textSize = 15,
		truncate = Enum.TextTruncate.AtEnd,
		zIndex = 3,
	})
	ownLabel.FontFace = Components.Face(Enum.FontWeight.Bold)
	ownLabel.TextStrokeTransparency = 0.22
	ownLabel.TextStrokeColor3 = Color3.fromHex("111417")
	ownLabel.Active = false
	ownLabel.Selectable = false
	ownLabel.Visible = false
	ownLabel.RichText = true
	root.Destroying:Connect(function()
		ownLabel:Destroy()
	end)
	local function refreshOwnName()
		local level = localPlayer:GetAttribute("VFLevel")
		local prefix = if typeof(level) == "number" and level >= 1
			then '<font color="#EDEBE4">' .. tostring(math.floor(level)) .. '</font>  '
			else ""
		ownLabel.Text = prefix .. localPlayer.Name
	end
	refreshOwnName()
	local signature = ""
	local count = 1
	local entries: { Draw } = {}
	local visible = false
	local lastTick = -math.huge
	local group = Instance.new("Folder")
	group.Name = "Members"
	group.Parent = root

	local function setMembers(members: { Player }): boolean
		local real: { Player } = {}
		local ids: { [number]: boolean } = {}
		local keys = {}
		for _, member in members do
			if member ~= localPlayer and member.Parent == Players and not ids[member.UserId] and #real < #offsets then
				ids[member.UserId] = true
				table.insert(real, member)
				table.insert(keys, tostring(member.UserId) .. ":" .. tostring(member:GetAttribute("VFOperator")))
			end
		end
		local nextSignature = table.concat(keys, "|")
		if nextSignature == signature then
			return false
		end
		signature = nextSignature
		count = 1 + #real
		group:Destroy()
		group = Instance.new("Folder")
		group.Name = "Members"
		group.Parent = root
		table.clear(entries)
		for index, member in real do
			local host = Instance.new("Folder")
			host.Name = "Member_" .. tostring(member.UserId)
			host.Parent = group
			local position = base.Position + offsets[index]
			local plate = addName(host, position + Vector3.new(0, 5.85, 0), member.DisplayName)
			local operator = member:GetAttribute("VFOperator")
			local draw = if operator == "op_zero" or operator == "op_nova"
				then preview(host, CFrame.new(position), operator, false, false)
				else nil
			if draw then
				local direction = draw
				local shown = false
				local yaw = if offsets[index].X < 0 then 0.14 else -0.14
				table.insert(entries, function(show, t)
					-- Existing baked idle, no weapon prop, at rest for remote preview.
					if shown ~= show then
						direction(show, t, false, yaw)
						shown = show
					end
					plate.Enabled = show
				end)
			else
				-- If a selected operator has no approved neutral model, show the
				-- real Roblox avatar instead of inventing the selected operator.
				local avatar: Model? = nil
				local alive = true
				host.Destroying:Connect(function()
					alive = false
					if avatar then
						avatar:Destroy()
					end
				end)
				table.insert(entries, function(show)
					if avatar then
						avatar.Parent = if show then host else nil
					end
					plate.Enabled = show and avatar ~= nil
				end)
				task.spawn(function()
					if member.UserId <= 0 then
						return
					end
					local success, model = pcall(function()
						return Players:CreateHumanoidModelFromUserIdAsync(member.UserId)
					end)
					if not success or not model then
						return
					end
					if not alive then
						model:Destroy()
						return
					end
					for _, item in model:GetDescendants() do
						if item:IsA("LuaSourceContainer") or item:IsA("Tool") then
							item:Destroy()
						elseif item:IsA("BasePart") then
							item.Anchored = true
							item.CanCollide = false
							item.CanTouch = false
							item.CanQuery = false
						elseif item:IsA("Humanoid") then
							item.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
						end
					end
					local _, size = model:GetBoundingBox()
					if size.Y > 0.1 then
						model:ScaleTo(model:GetScale() * 5.6 / size.Y)
					end
					model:PivotTo(CFrame.new(position) * CFrame.Angles(0, math.pi, 0))
					local cf, bounds = model:GetBoundingBox()
					local bottom = cf.Position.Y - bounds.Y * 0.5
					model:PivotTo(model:GetPivot() + Vector3.new(0, position.Y - bottom, 0))
					avatar = model
					avatar.Name = "ActualRobloxAvatar"
					if visible then
						avatar.Parent = host
						plate.Enabled = true
					end
				end)
			end
		end
		lastTick = -math.huge
		return true
	end

	local function update(show: boolean, t: number, showOwn: boolean)
		local camera = workspace.CurrentCamera
		if camera and showOwn then
			local point, onScreen = camera:WorldToScreenPoint(ownPoint)
			ownLabel.Position = UDim2.fromOffset(point.X, point.Y)
			ownLabel.Visible = onScreen and point.Z > 0
		else
			ownLabel.Visible = false
		end
		if show == visible and t - lastTick < 0.2 then
			return
		end
		visible = show
		lastTick = t
		refreshOwnName()
		for _, draw in entries do
			draw(show, t)
		end
	end
	return {
		setMembers = setMembers,
		count = function()
			return count
		end,
		update = update,
	}
end

return PartyPreview
