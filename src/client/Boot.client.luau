--!strict
-- DEV_ONLY training start. Feature flags remain server controlled.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local shared = ReplicatedStorage:WaitForChild("shared")
local FeatureFlags = require(shared:WaitForChild("Config"):WaitForChild("FeatureFlags"))

local flags = FeatureFlags.new()
print(`[DEV_ONLY] VANTA_FRONT client bootstrap loaded (combat={tostring(flags.CombatEnabled)})`)

if game:GetService("RunService"):IsStudio() or (game.PlaceId == 85291622942077 and game.GameId == 10787650062) then
	require(script.Parent:WaitForChild("MainMapReady"))
	require(script.Parent:WaitForChild("TrainingView"))
end

-- Premium lobby, navigation and deployment loading (MENU-02..06).
require(script.Parent:WaitForChild("menu"):WaitForChild("MenuApp"))
