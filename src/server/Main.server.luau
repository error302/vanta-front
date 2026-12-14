--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local shared = ReplicatedStorage:WaitForChild("shared")
local Kernel = require(shared:WaitForChild("Kernel"))

type KernelInstance = typeof(Kernel.new())

local kernel = Kernel.new()

-- DEV_ONLY diagnostic service: proves lifecycle wiring in Output without
-- pretending to be gameplay. Real authoritative services register here in
-- dependency order as later M0/M1 tickets land.
kernel:Register({
	Name = "DevDiagnostics",
	Start = function(_self: KernelInstance)
		print("[DEV_ONLY] VANTA_FRONT server bootstrap started")
	end,
	Stop = function(_self: KernelInstance)
		print("[DEV_ONLY] VANTA_FRONT server bootstrap stopped")
	end,
})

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
