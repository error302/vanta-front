--!strict
-- DEV_ONLY boot marker. Gameplay controllers (input/camera/movement) start in
-- M1; this file only proves the client script root is wired, the shared
-- feature-flag module loads on the client, and it runs once per client
-- session from StarterPlayerScripts. Clients never decide feature flags.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local shared = ReplicatedStorage:WaitForChild("shared")
local FeatureFlags = require(shared:WaitForChild("Config"):WaitForChild("FeatureFlags"))

local flags = FeatureFlags.new()
print(`[DEV_ONLY] VANTA_FRONT client bootstrap loaded (combat={tostring(flags.CombatEnabled)})`)
