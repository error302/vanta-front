--!strict
-- DEV_ONLY. One place for the harbor art's client quality and comfort gates.
-- Safe to require on the server (LocalPlayer is nil there, so everything stays high).
local players = game:GetService("Players")
local quality = {}

local function localPlayer(): Player?
	return players.LocalPlayer
end

function quality.preset(): string
	local player = localPlayer()
	return if player then player:GetAttribute("VFGraphicsPreset") or "Medium" else "Medium"
end

function quality.low(): boolean
	return quality.preset() == "Low"
end

function quality.reduced(): boolean
	local player = localPlayer()
	return player ~= nil and player:GetAttribute("VFReducedMotion") == true
end

function quality.menuOpen(): boolean
	local player = localPlayer()
	return player ~= nil and player:GetAttribute("VFMenuOpen") == true
end

-- Emission rate for a decorative emitter: zero while hidden or reduced, lower on Low.
function quality.rate(base: number): number
	if quality.reduced() or quality.menuOpen() then
		return 0
	end
	return if quality.low() then base * 0.45 else base
end

return quality
