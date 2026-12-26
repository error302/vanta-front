--!strict
-- Cosmetic lobby-only stage. The server supplies actual same-server Roblox
-- Party members. No synthetic rigs, fake leaders or combat equipment.
local Players = game:GetService("Players")
local preview = require(script.Parent.ZeroPreview)
local Components = require(script.Parent.Components)
local Theme = require(
	game:GetService("ReplicatedStorage"):WaitForChild("shared"):WaitForChild("Config"):WaitForChild("MenuTheme")
)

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
	local bg = Components.Frame(
		gui,
		{ size = UDim2.fromScale(1, 1), color = Theme.Color.Ink, transparency = 0.12, radius = 4 }
	)
	Components.Label(bg, {
		text = label,
		size = UDim2.fromScale(1, 1),
		align = Enum.TextXAlignment.Center,
		textSize = 12,
		truncate = Enum.TextTruncate.AtEnd,
	})
	return gui
end

function PartyPreview.new(stageFolder: Folder, base: CFrame)
	local root = Instance.new("Folder")
	root.Name = "PartyPreview"
	root.Parent = stageFolder
	local localPlayer = Players.LocalPlayer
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
		if #real > 0 then
			local own = addName(group, base.Position + Vector3.new(0, 5.9, 0), "YOU")
			table.insert(entries, function(show)
				own.Enabled = show
			end)
		end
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

	local function update(show: boolean, t: number)
		if show == visible and t - lastTick < 0.2 then
			return
		end
		visible = show
		lastTick = t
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
