--!strict
-- DEV_ONLY. Either attribute may arrive first. Hold both Studio entry points.
local storage = game:GetService("ReplicatedStorage")
if game:GetService("RunService"):IsStudio() or (game.PlaceId == 85291622942077 and game.GameId == 10787650062) then
	local deadline = os.clock() + 30
	while storage:GetAttribute("VFMainReady") ~= (storage:GetAttribute("VFMap") or "TrainingFacility") do
		assert(os.clock() < deadline, "[DEV_ONLY] Server map selection timed out")
		task.wait()
	end
end
return true
