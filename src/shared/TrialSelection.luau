--!strict
-- LOADOUT-01 truthful client view of the Studio trial preset selection.
-- Phases: idle -> pending -> confirmed | rejected. Only `confirmed` is shown
-- and equipped; a rejected request never replaces it.
local arsenal = require("./TrialArsenal")

export type Selection = arsenal.Selection
export type Phase = "idle" | "pending" | "confirmed" | "rejected"
export type State = {
	confirmed: Selection,
	phase: Phase,
	reason: string?,
	pendingToken: number?,
	requested: string?,
	nextToken: number,
}

local M = {}

function M.New(primary: any, secondary: any, melee: any, start: any): State
	return {
		confirmed = arsenal.resolve(primary, secondary, melee, start),
		phase = "idle",
		reason = nil,
		pendingToken = nil,
		requested = nil,
		nextToken = 0,
	}
end

function M.Equipped(state: State): Selection
	return state.confirmed
end

function M.Status(state: State): string
	if state.phase == "pending" then
		return "PENDING"
	elseif state.phase == "rejected" then
		return "NOT EQUIPPED"
	end
	return "EQUIPPED"
end

-- A new request supersedes any earlier pending request. The token makes late
-- replies from earlier requests harmless.
function M.Begin(state: State, label: string?): number
	state.nextToken += 1
	state.pendingToken = state.nextToken
	state.requested = label
	state.phase = "pending"
	state.reason = nil
	return state.pendingToken
end

-- Only the latest pending token may settle the state.
function M.Acknowledge(state: State, ack: any): boolean
	if type(ack) ~= "table" then
		return false
	end
	local token = ack.token
	if type(token) ~= "number" or state.pendingToken == nil or token ~= state.pendingToken then
		return false
	end
	if type(ack.selection) == "table" then
		local s = ack.selection
		state.confirmed = arsenal.resolve(s.primary, s.secondary, s.melee, s.start)
	end
	state.pendingToken = nil
	state.requested = nil
	if ack.ok == true then
		state.phase = "confirmed"
		state.reason = nil
	else
		state.phase = "rejected"
		state.reason = if type(ack.reason) == "string" then ack.reason else "Rejected"
	end
	return true
end

-- Adopt server-confirmed attributes that arrive outside a pending request.
function M.Sync(state: State, primary: any, secondary: any, melee: any, start: any): boolean
	local nextSelection = arsenal.resolve(primary, secondary, melee, start)
	if state.phase == "pending" then
		return false
	end
	local current = state.confirmed
	local changed = current.primary ~= nextSelection.primary
		or current.secondary ~= nextSelection.secondary
		or current.melee ~= nextSelection.melee
		or current.start ~= nextSelection.start
	if not changed then
		return false
	end
	state.confirmed = nextSelection
	state.phase = "idle"
	state.reason = nil
	return true
end

function M.ReasonText(reason: string?): string
	if reason == "Unavailable" then
		return "Session kit selection is closed here."
	elseif reason == "InMatch" then
		return "Return to the lobby to change the preset."
	elseif reason == "Invalid" then
		return "That weapon preset is not valid."
	elseif reason == "NotReady" then
		return "Profile is still loading. Try again."
	elseif reason == "Offline" then
		return "Not connected to the server yet."
	end
	return "Selection was rejected."
end

return table.freeze(M)
