--!strict
local Components = require(script.Parent.Components)
local function draw(button: TextButton, photo: number, line: number, asset: number?, title: string, mode: string, view: string, voting: boolean, compact: boolean?)
	button.BackgroundColor3 = Color3.fromHex("0A121A")
	button.BackgroundTransparency = 0.1
	local width = button.Size.X.Offset
	local bottom = button.Size.Y.Offset
	local function row(name: string, value: string, x: number, y: number, w: number, h: number, size: number, color: string, right: boolean?)
		local label = Components.Label(button, {
			name = name, text = value, color = color, textSize = size,
			align = if right then Enum.TextXAlignment.Right else Enum.TextXAlignment.Left,
			position = UDim2.fromOffset(x, y), size = UDim2.fromOffset(w, h),
		})
		label.FontFace = Components.Face(if name == "Location" then Enum.FontWeight.Heavy else Enum.FontWeight.Bold)
		label.TextScaled = false
		label.TextSize = size
		label.TextTruncate = Enum.TextTruncate.AtEnd
		label.ZIndex = 4
		return label
	end
	if compact then
		local pad = 8
		local badge = 50
		local half = bottom / 2
		local titleWidth = math.max(50,width-pad*2-badge)
		local titleSize = math.clamp(math.floor(titleWidth / math.max(1, 0.53 * #title)), 10, 14)
		row("Location", string.upper(title), pad, 1, titleWidth, half, titleSize, "F4F7FA")
		-- Session is updated by the caller with the actual network latency.
		row("Session", "", width-badge-pad, 1, badge, half, 11, "78E4EE", true)
		row("ModeStrip", if mode == "SOLO RELAY" then "RELAY" else string.upper(mode), pad, half, width-pad*2-57, half, 11, "ADBDC9")
		row("Change", "CHANGE >", width-pad-57, half, 57, half, 11, "FFC15F", true)
		local edge = Components.Frame(button, {name="Edge",size=UDim2.new(0,2,1,0),color="64E5E1"})
		edge.ZIndex=5
		return
	end
	if photo >= 14 then
		local bg = Components.Frame(button, { name="Vista", size=UDim2.new(1,0,0,photo), color="203746" })
		bg.ZIndex = 2
		if asset and asset > 0 and not voting then
			local image = Instance.new("ImageLabel")
			image.Name = "MapPreview"
			image.BackgroundTransparency = 1
			image.Size = UDim2.fromScale(1, 1)
			image.Image = "rbxassetid://" .. tostring(asset)
			image.ScaleType = Enum.ScaleType.Crop
			image.ZIndex = 3
			image.Parent = bg
			local fade = Instance.new("UIGradient")
			fade.Rotation = 90
			fade.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0,0), NumberSequenceKeypoint.new(0.68,0),
				NumberSequenceKeypoint.new(1,0.56),
			})
			fade.Parent = image
			local function refresh()
				button:SetAttribute("ImageDelivery", if image.IsLoaded then "ready" else "loading")
			end
			image:GetPropertyChangedSignal("IsLoaded"):Connect(refresh)
			refresh()
		else
			row("Status", if voting then "VOTE IN PROGRESS" else "TRAINING RANGE", 11,0,width-20,photo,line,"8DE6ED")
		end
	end
	local edge = Components.Frame(button, {name="Edge",size=UDim2.new(0,3,1,0),color="64E5E1"})
	edge.ZIndex = 5
	local h = (bottom-photo)/3
	local pad = if width < 200 then 8 else 12
	local inner = width - pad * 2
	local badge = if width < 200 then 34 else 51
	row("Location", string.upper(title),pad,photo+1,inner-badge,h+4,
		math.clamp(math.floor((inner-badge)/(0.53 * #title)),12,line+7),"F4F7FA")
	local session = if voting then "VOTE" elseif mode == "SOLO RELAY" or mode == "SOLO EXPLORE" or mode == "PRACTICE" then "SOLO" else "PVP"
	row("Session", session, pad+inner-badge,photo+2,badge,h+2,line,"78E4EE",true)
	row("ModeStrip", if mode == "SOLO RELAY" then "RELAY" else string.upper(mode),pad,photo+h+2,inner,h,line,"E1E8ED")
	row("Perspective", if view=="TPS" then "THIRD PERSON" elseif view=="Fists" then "FISTS" else "FIRST PERSON",pad,photo+2*h,inner-48,h,line-1,"ADBDC9")
	row("Change", "CHANGE",pad+inner-58,photo+2*h,58,h,line-1,"FFC15F",true)
end
return draw
