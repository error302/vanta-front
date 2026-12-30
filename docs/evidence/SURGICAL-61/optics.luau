local p = game.Players.LocalPlayer
local oldId = p:GetAttribute("VFOpticArtVariant")
local oldBuild = p:GetAttribute("VFArcBuild")
local out = {}
local ok, err = pcall(function()
	for variant = 0, 7 do
		local id = if variant == 7 then 0 else variant
		p:SetAttribute("VFArcBuild", if id == 0 then 0 else 1)
		p:SetAttribute("VFOpticArtVariant", if id > 0 then id else nil)
		task.wait(0.32)
		local m = workspace:FindFirstChild("VF_Pulse")
		if not m then
			error("prop absent")
		end
		local clean, decor, actual, solid = 0, 0, 0, 0
		for _, item in m:GetDescendants() do
			if item.Name == "CleanArcDisplay" then
				clean += 1
			end
			if item:GetAttribute("OpticArtVariant") then
				decor += 1
				actual = item:GetAttribute("OpticArtVariant")
			end
			if
				item:IsA("BasePart")
				and item:IsDescendantOf(m.ArcSockets)
				and (item.CanQuery or item.CanTouch or item.CanCollide)
			then
				solid += 1
			end
		end
		table.insert(
			out,
			{
				id = id,
				clean = clean,
				decor = decor,
				actual = actual,
				solid = solid,
				hidden = m.TrialShell.Transparency == 1,
				mode = p.CameraMode.Name,
			}
		)
	end
end)
p:SetAttribute("VFArcBuild", oldBuild)
p:SetAttribute("VFOpticArtVariant", oldId)
if not ok then
	return tostring(err)
end
return game.HttpService:JSONEncode(out)
