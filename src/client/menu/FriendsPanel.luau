--!strict
-- A local-only friends drawer. Roblox owns friend presence and invite delivery;
-- the drawer never invents party members or sends an invite automatically.
local Players = game:GetService("Players")
local SocialService = game:GetService("SocialService")
local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Theme = require(ReplicatedStorage:WaitForChild("shared"):WaitForChild("Config"):WaitForChild("MenuTheme"))
local Components = require(script.Parent.Components)

local FriendsPanel = {}

function FriendsPanel.Open(
	parent: Instance,
	trigger: TextButton,
	width: number,
	toast: (string) -> (),
	marginRight: number,
	top: number,
	maxHeight: number,
	squad: { Player },
	partyKnown: boolean
)
	if parent:FindFirstChild("FriendsPanel") then
		return
	end
	local player = Players.LocalPlayer
	local color = Theme.Color
	local value = player:GetAttribute("VFTextScale")
	local level = if type(value) == "number" then math.clamp(value, Theme.TextScale.Min, Theme.TextScale.Max) else Theme.TextScale.Default
	local function font(size: number): number
		return Theme.TextSize(size, 1, level)
	end
	local function px(size: number): number
		return math.round(size * level / 100)
	end
	-- One set of edges for the fixed actions and the scrolling roster.
	local headerH, backW, footerH = px(26), px(62), px(30)
	local statusY = headerH + 5
	local statusH = if width < px(276) then px(32) else px(22)
	local listY, bottom = statusY + statusH + 2, footerH + 8
	local inviteW = px(62)
	local availableH = math.max(1, math.min(340, maxHeight))
	local partyRows = math.min(#squad, 4)
	local baseHeight = listY + bottom + px(55) + partyRows * px(24)
	local panel = Components.Frame(parent, {
		name = "FriendsPanel",
		size = UDim2.fromOffset(width, math.min(availableH, baseHeight)),
		position = UDim2.new(1, -marginRight, 0, top),
		anchor = Vector2.new(1, 0),
		color = color.Overlay,
		transparency = 0,
		radius = Theme.Chrome.Radius,
		zIndex = 20,
	})
	panel.Active = true
	panel.ClipsDescendants = true
	Components.Stroke(panel, color.Line, 0.3, 1)
	Components.Label(panel, {
		name = "FriendsHeading",
		text = "SOCIAL",
		size = UDim2.new(1, -backW - 20, 0, headerH),
		position = UDim2.fromOffset(12, 3),
		color = color.Text,
		textSize = font(16),
		truncate = Enum.TextTruncate.AtEnd,
	})
	local status = Components.Label(panel, {
		name = "FriendsStatus",
		text = "Checking online friends...",
		size = UDim2.new(1, -20, 0, statusH),
		position = UDim2.fromOffset(10, statusY),
		color = color.Muted,
		textSize = font(12),
		wrap = true,
	})
	local list = Instance.new("ScrollingFrame")
	list.Name = "OnlineFriends"
	list.Size = UDim2.new(1, -16, 1, -listY - bottom)
	list.Position = UDim2.fromOffset(8, listY)
	list.BorderSizePixel = 0
	list.BackgroundTransparency = 1
	list.CanvasSize = UDim2.new()
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.ScrollingDirection = Enum.ScrollingDirection.Y
	list.ScrollBarThickness = 4
	list.ScrollBarImageColor3 = Color3.fromHex(color.Line)
	list.Visible = true
	list.Parent = panel
	Components.List(list, 3)
	Components.Padding(list, 0, 0, 0, 0)

	-- Local account status only. The platform owns joining, muting and
	-- proximity. Do not expose a microphone or someone else's eligibility.
	local voice = Components.Label(list, {
		name = "AccountVoice",
		text = "Checking voice...",
		size = UDim2.new(1, -2, 0, px(18)),
		color = color.Muted,
		textSize = font(12),
		truncate = Enum.TextTruncate.AtEnd,
	})
	voice.LayoutOrder = -11
	task.spawn(function()
		local ok, enabled = pcall(function()
			return game:GetService("VoiceChatService"):IsVoiceEnabledForUserIdAsync(player.UserId)
		end)
		if voice.Parent then
			voice.Text = if not ok then "Voice status unavailable"
				elseif enabled then "Account voice enabled"
				else "Account voice unavailable"
		end
	end)

	local partyHeader = Components.Label(list, {
		name = "PartyHeading",
		text = if partyKnown then "PARTY" else "PARTY STATUS UNAVAILABLE",
		size = UDim2.new(1, -2, 0, px(16)),
		color = color.Muted,
		textSize = font(11),
	})
	partyHeader.LayoutOrder = -10
	partyHeader.Visible = availableH >= 132
	for i, member in squad do
		if i > 4 then
			break
		end
		local memberLabel = Components.Label(list, {
			name = "PartyMember",
			text = member.DisplayName .. (if member == player then "  (YOU)" else ""),
			size = UDim2.new(1, -2, 0, px(19)),
			textSize = font(12),
			truncate = Enum.TextTruncate.AtEnd,
		})
		memberLabel.LayoutOrder = -10 + i
	end
	local onlineHeader = Components.Label(list, {
		name = "OnlineHeading",
		text = "ONLINE FRIENDS",
		size = UDim2.new(1, -2, 0, px(16)),
		color = color.Muted,
		textSize = font(11),
	})
	onlineHeader.LayoutOrder = 0
	onlineHeader.Visible = false

	local function dismiss()
		local focused = GuiService.SelectedObject
		local hadFocus = focused ~= nil and focused:IsDescendantOf(panel)
		panel:Destroy()
		if hadFocus and trigger.Parent then
			GuiService.SelectedObject = trigger
		end
	end

	local busy = false
	local function invite(userId: number?)
		if busy or not panel.Parent then
			return
		end
		busy = true
		status.Text = "Checking invite availability..."
		task.spawn(function()
			local ok, allowed = pcall(function()
				if userId then
					return SocialService:CanSendGameInviteAsync(player, userId)
				end
				return SocialService:CanSendGameInviteAsync(player)
			end)
			if not panel.Parent then
				return
			end
			if not ok or not allowed then
				status.Text = "Invites unavailable in this session."
				busy = false
				return
			end
			local options = Instance.new("ExperienceInviteOptions")
			if userId then
				options.InviteUser = userId
			end
			local opened = pcall(function()
				SocialService:PromptGameInvite(player, options)
			end)
			if panel.Parent then
				if not opened then
					status.Text = "Could not open Roblox invites."
				else
					-- Native dialog is the next surface, not another stacked game panel.
					dismiss()
					if RunService:IsStudio() then
						toast("Invite requested. Verify the dialog in Roblox.")
					end
				end
			end
			busy = false
		end)
	end
	local close = Components.Button(panel, {
		name = "CloseFriends",
		text = "BACK",
		size = UDim2.fromOffset(backW, headerH),
		position = UDim2.new(1, -backW - 6, 0, 3),
		transparent = true,
		textSize = font(12),
		onActivate = dismiss,
	})
	Components.Button(panel, {
		name = "NativeInvite",
		text = "INVITE FRIENDS",
		size = UDim2.new(1, -16, 0, footerH),
		position = UDim2.new(0, 8, 1, -footerH - 4),
		textSize = font(13),
		onActivate = function()
			invite(nil)
		end,
	})
	if GuiService.SelectedObject == trigger then
		GuiService.SelectedObject = close
	end

	task.spawn(function()
		-- This Roblox presence response is cached for 30 seconds by the platform.
		-- Never infer offline users from an unavailable response.
		local ok, data = pcall(function()
			return player:GetFriendsOnlineAsync(50)
		end)
		if not panel.Parent then
			return
		end
		if not ok or type(data) ~= "table" then
			status.Text = "Online status unavailable."
			return
		end
		local seen: { [number]: boolean } = {}
		local count = 0
		for _, raw in data do
			if type(raw) == "table" and raw.IsOnline == true then
				local id = tonumber(raw.VisitorId)
				local name = if type(raw.DisplayName) == "string" and raw.DisplayName ~= ""
					then raw.DisplayName
					else raw.UserName
				if id and id > 0 and id % 1 == 0 and not seen[id] and type(name) == "string" and name ~= "" then
					seen[id] = true
					count += 1
					local row = Components.Frame(list, {
						name = "OnlineFriend",
						size = UDim2.new(1, 0, 0, px(36)),
						color = color.Panel,
						radius = Theme.Chrome.Radius,
					})
					row.LayoutOrder = count
					Components.Label(row, {
						name = "FriendName",
						text = name,
						size = UDim2.new(1, -inviteW - 14, 1, 0),
						position = UDim2.fromOffset(8, 0),
						textSize = font(13),
						truncate = Enum.TextTruncate.AtEnd,
					})
					local userId = id
					Components.Button(row, {
						name = "InviteOnlineFriend",
						text = "INVITE",
						size = UDim2.new(0, inviteW, 1, -4),
						position = UDim2.new(1, -inviteW - 3, 0, 2),
						textSize = font(12),
						onActivate = function()
							invite(userId)
						end,
					})
				end
			end
		end
		onlineHeader.Visible = count > 0
		panel.Size = UDim2.fromOffset(width, math.min(availableH, baseHeight + math.min(count, 4) * px(41)))
		if busy then
			return
		end
		status.Text = if count == 0 then "No online friends shown." else string.format("%d online shown", count)
	end)
end

return FriendsPanel
