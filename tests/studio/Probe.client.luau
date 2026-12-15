--!strict
-- Run only through controls.project.json so the probe shares Boot's client VM.
local p = game:GetService("Players").LocalPlayer
local inputs = require(script.Parent:WaitForChild("client"):WaitForChild("Inputs"))
assert(not inputs.remap("View", Enum.KeyCode.W), "W reserved")
assert(not inputs.remap("View", Enum.KeyCode.Q), "Q already assigned")
assert(inputs.remap("View", Enum.KeyCode.B), "B remap failed")
inputs.changed:Connect(function(name: string, down: boolean)
	local key = name .. (if down then "Down" else "Up")
	script:SetAttribute(key, (script:GetAttribute(key) or 0) + 1)
end)
script:GetAttributeChangedSignal("Mode"):Connect(function()
	inputs.setContext(script:GetAttribute("Mode"))
end)
script:SetAttribute("Ready", p ~= nil)
