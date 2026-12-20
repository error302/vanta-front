--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
require(script.Parent.MainMap)()

local shared = ReplicatedStorage:WaitForChild("shared")
local Kernel = require(shared:WaitForChild("Kernel"))
local configFolder = shared:WaitForChild("Config")
local FeatureFlags = require(configFolder:WaitForChild("FeatureFlags"))
local Ids = require(configFolder:WaitForChild("Ids"))
local RemoteRegistry = require(shared:WaitForChild("Net"):WaitForChild("RemoteRegistry"))

type KernelInstance = typeof(Kernel.new())

local kernel = Kernel.new()
local flags = FeatureFlags.new()
local remotes = RemoteRegistry.new()

-- DEV_ONLY diagnostic service: proves lifecycle wiring in Output without
-- pretending to be gameplay. Real authoritative services register here in
-- dependency order as later M0/M1 tickets land.
kernel:Register({
	Name = Ids.DevDiagnosticsServiceName,
	Start = function(_self: KernelInstance)
		print("[DEV_ONLY] VANTA_FRONT server bootstrap started")
		print(
			`[DEV_ONLY] features combat={tostring(flags.CombatEnabled)} matchmaking={tostring(flags.MatchmakingEnabled)} gridshift={tostring(
				flags.GridshiftEnabled
			)} store={tostring(flags.StoreEnabled)} ranked={tostring(flags.RankedEnabled)} extraction={tostring(
				flags.ExtractionEnabled
			)} remotes={remotes:Count()} registryVersion={remotes:Version()}`
		)
	end,
	Stop = function(_self: KernelInstance)
		print("[DEV_ONLY] VANTA_FRONT server bootstrap stopped")
	end,
})

kernel:Register(require(script.Parent.MenuService))
kernel:Register(require(script.Parent.MatchService))

if game:GetService("RunService"):IsStudio() or (game.PlaceId == 85291622942077 and game.GameId == 10787650062) then
	remotes:Register({
		Id = "vf_request",
		Name = "VF_Request",
		Direction = "ClientToServer",
		ClassName = "RemoteEvent",
		SchemaVersion = 1,
	})
	remotes:Register({
		Id = "vf_response",
		Name = "VF_Response",
		Direction = "ServerToClient",
		ClassName = "RemoteEvent",
		SchemaVersion = 1,
	})
	kernel:Register(require(script.Parent.TrainingService))
	kernel:Register(require(script.Parent.TrainingSession))
end

local initOk, initError = kernel:Init()
if not initOk then
	warn(`[VANTA_FRONT] kernel Init failed: {tostring(initError)}`)
	return
end

local startOk, startError = kernel:Start()
if not startOk then
	warn(`[VANTA_FRONT] kernel Start failed: {tostring(startError)}`)
	return
end

game:BindToClose(function()
	local stopOk, stopError = kernel:Stop()
	if not stopOk then
		warn(`[VANTA_FRONT] kernel Stop failed: {tostring(stopError)}`)
	end
end)

print(`[VANTA_FRONT] server running (services: {table.concat(kernel:Names(), ", ")})`)
