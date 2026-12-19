--!strict
-- MENU-01 pure navigation state. The UI renders this; it never stores authority.
export type State = {
	destination: string,
	history: { string },
	operator: string,
	owned: { [string]: boolean },
	loadoutSlot: number,
	activeSlot: string,
	reticle: string,
	deployMap: string?,
	queue: string,
}

local MenuData = require("./MenuData")

local MenuState = {}

local VALID: { [string]: boolean } = {}
for _, d in MenuData.Destinations do
	VALID[d.id] = true
end

function MenuState.New(operatorId: string?, owned: { [string]: boolean }?): State
	return {
		destination = "play",
		history = {},
		operator = operatorId or "op_zero",
		owned = owned or { op_zero = true, op_nova = true },
		loadoutSlot = 1,
		activeSlot = "Primary",
		reticle = "Clearline",
		deployMap = nil,
		queue = "unavailable",
	}
end

function MenuState.IsDestination(id: string): boolean
	return VALID[id] == true
end

function MenuState.Select(state: State, id: string): boolean
	if not VALID[id] then
		return false
	end
	if state.destination ~= id then
		table.insert(state.history, state.destination)
		state.destination = id
	end
	return true
end

function MenuState.Back(state: State): string
	local previous = table.remove(state.history)
	if previous and VALID[previous] then
		state.destination = previous
	else
		state.destination = "play"
		table.clear(state.history)
	end
	return state.destination
end

function MenuState.Owns(state: State, operatorId: string): boolean
	return state.owned[operatorId] == true
end

function MenuState.SelectOperator(state: State, operatorId: string): boolean
	if not MenuData.Operator(operatorId) or not MenuState.Owns(state, operatorId) then
		return false
	end
	state.operator = operatorId
	return true
end

function MenuState.CanDeploy(mapId: string): boolean
	local map = MenuData.Map(mapId)
	return map ~= nil and map.playable
end

function MenuState.BeginDeploy(state: State, mapId: string): boolean
	if not MenuState.CanDeploy(mapId) then
		return false
	end
	state.deployMap = mapId
	return true
end

function MenuState.EndDeploy(state: State): ()
	state.deployMap = nil
end

-- Matchmaking stays unavailable until the server feature flag is enabled.
function MenuState.Queue(state: State, action: string, enabled: boolean): boolean
	if not enabled then
		state.queue = "unavailable"
		return false
	end
	if action == "queue" then
		state.queue = "queued"
		return true
	end
	if action == "cancel" then
		state.queue = "idle"
		return true
	end
	return false
end

return MenuState
