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
	selectedArena: string?,
	playlistExpanded: boolean,
	squadExpanded: boolean,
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
		selectedArena = nil,
		playlistExpanded = false,
		squadExpanded = false,
		queue = "unavailable",
	}
end

-- Store has a permanent entry point; an empty catalog still shows CLOSED
-- on the page, with no purchase actions. Never mutate the frozen tab order.
function MenuState.VisibleTabs(_productCount: number): { string }
	return table.clone(MenuData.PrimaryTabs)
end

-- Five text destinations share the remaining width after the compact gear.
-- Keep Settings last, but preserve its full-height input target.
function MenuState.NavWidths(width: number, height: number, gap: number, count: number): (number, number)
	local available = math.max(0, width - gap * (count - 1))
	local gear = math.min(math.clamp(math.round(height * 0.85), 44, 64), available / count)
	return (available - gear) / math.max(1, count - 1), gear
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

-- One shared arena. A direct deploy cannot interrupt another player's
-- solo run. With peers present, offer the existing mode picker first.
function MenuState.HarborAction(count: number, versus: boolean, phase: string?, peers: boolean): string
	if phase == "Results" or count >= 12 or (count > 0 and not versus) then
		return "busy"
	elseif versus then
		return "join"
	end
	return if peers then "choose" else "solo"
end

-- A queue admission can reach the client before it opens the briefing.
-- Direct deployments send once, after the server has installed the session.
function MenuState.DeployStep(target: string, admitted: string?, queue: string?, sent: boolean): string
	if admitted == target then
		return "enter"
	elseif admitted ~= nil or sent or queue == nil or queue == "queued" then
		return "wait"
	end
	return "request"
end

function MenuState.EndDeploy(state: State): ()
	state.deployMap = nil
end

export type MenuAction = "open" | "close" | "none"

-- The menu is the lobby: it is open exactly when the player is not deployed.
-- A deploy still in flight owns the transition, so it is never interrupted;
-- a destroyed menu never acts.
function MenuState.MenuAction(deployed: boolean, open: boolean, deploying: boolean, destroyed: boolean): MenuAction
	if destroyed or deploying then
		return "none"
	end
	if deployed then
		return if open then "close" else "none"
	end
	return if open then "none" else "open"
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

-- Next focus index in a ring of `count` items. `current` is 1-based, or 0 when
-- nothing is selected: forward then starts at the first item, backward at the
-- last. Returns 0 only for an empty list.
function MenuState.FocusIndex(current: number, step: number, count: number): number
	if count <= 0 then
		return 0
	end
	local index = current
	if index < 1 or index > count then
		index = if step >= 0 then 0 else count + 1
	end
	return (index - 1 + step) % count + 1
end

-- Header wordmark that fits a viewport. The logo mark is always drawn; the
-- text shortens or hides when the header runs out of room next to the profile
-- block (narrow phones, large UI scale). `room` is the pixel space between the
-- logo and the right-hand profile block.
function MenuState.BrandText(width: number, room: number): string?
	if width < 400 or room < 72 then
		return nil
	elseif width < 560 or room < 150 then
		return "VANTA"
	end
	return "VANTA FRONT"
end

return MenuState
