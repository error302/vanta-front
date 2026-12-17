--!strict
-- DEV_ONLY. Bundled only with the isolated device candidate.
local player = game:GetService("Players").LocalPlayer
local run = game:GetService("RunService")
if not run:IsStudio() and player.UserId ~= game.CreatorId then
	return
end
local gui = Instance.new("ScreenGui")
gui.Name = "VF_DeviceTiming"
gui.ResetOnSpawn = false
gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
gui.DisplayOrder = 4
local value = Instance.new("TextLabel")
value.Name = "Sample"
value.AnchorPoint = Vector2.new(0.5, 0)
value.Position = UDim2.new(0.5, 0, 0, 39)
value.Size = UDim2.fromOffset(206, 19)
value.BackgroundColor3 = Color3.fromHex("101724")
value.BackgroundTransparency = 0.16
value.BorderSizePixel = 0
value.TextColor3 = Color3.fromHex("FFC15C")
value.Font = Enum.Font.Code
value.TextSize = 12
value.Text = "DEV  /  warming up"
value.Parent = gui
gui.Parent = player:WaitForChild("PlayerGui")

local samples: { number } = {}
local elapsed = 0
local ready = false
local input = game:GetService("UserInputService")
local active = true
input.WindowFocusReleased:Connect(function()
	active = false
end)
input.WindowFocused:Connect(function()
	active = true
	ready = false
	elapsed = 0
	table.clear(samples)
	value.Text = "DEV  /  warming up"
end)
run.RenderStepped:Connect(function(dt)
	if not active or dt <= 0 then
		return
	end
	elapsed += dt
	if not ready then
		if elapsed >= 3 then
			ready = true
			elapsed = 0
			value.Text = "DEV  /  sampling 5 s"
		end
		return
	end
	table.insert(samples, dt * 1000)
	if elapsed < 5 then
		return
	end
	table.sort(samples)
	local n = #samples
	value.Text = string.format(
		"%.0f fps  p50 %.1f p95 %.1f ms",
		n / elapsed,
		samples[math.ceil(n * 0.5)],
		samples[math.ceil(n * 0.95)]
	)
	value:SetAttribute("SampleFrames", n)
	table.clear(samples)
	elapsed = 0
end)
