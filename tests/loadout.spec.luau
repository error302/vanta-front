--!strict
-- LOADOUT-01 pure checks: atomic trial preset selection, acknowledgement,
-- rejection truthfulness, match entry, respawns, Studio gate and isolation.
local arsenal = require("../src/shared/TrialArsenal")
local selection = require("../src/shared/TrialSelection")

local count = 0
local function check(condition: boolean, name: string)
	assert(condition, name)
	count += 1
end

local function nearSelection(a: any, expected: any): boolean
	return a.primary == expected.primary
		and a.secondary == expected.secondary
		and a.melee == expected.melee
		and a.start == expected.start
end

local function serverSelection(attrs: any): any
	return arsenal.resolve(attrs.VFTrialPrimary, attrs.VFSide, attrs.VFMelee, attrs.VFStartSlot)
end

local function serverRequest(attrs: any, value: any, flags: any): any
	local result = arsenal.request(value, serverSelection(attrs), flags)
	if result.ok then
		attrs.VFTrialPrimary = result.selection.primary
		attrs.VFSide = result.selection.secondary
		attrs.VFMelee = result.selection.melee
		attrs.VFStartSlot = result.selection.start
	end
	return result
end

local function spawn(attrs: any, studio: boolean): any
	return arsenal.spawn(studio, attrs.VFTrialPrimary, attrs.VFSide, attrs.VFMelee, attrs.VFStartSlot)
end

local function ackPayload(result: any, token: any): any
	return {
		ok = result.ok,
		reason = result.reason,
		requested = result.requested,
		token = token,
		selection = result.selection,
	}
end

local OPEN = { available = true, ready = true, deployReady = false }

-- Defaults and default regression.
local defaults = { primary = "ar_01", secondary = "side_01", melee = "Knife", start = "Gun" }
local empty = {}
check(nearSelection(arsenal.resolve(nil, nil, nil, nil), defaults), "resolve empty defaults")
check(nearSelection(arsenal.resolve("bogus", "sr_01", "ar_01", "hands"), defaults), "resolve rejects wrong slots")
check(nearSelection(spawn(empty, true), defaults), "Studio spawn default")
check(nearSelection(spawn(empty, false), defaults), "Non-Studio spawn default")
check(arsenal.spawn(false, "sr_01", "side_02", "Baton", "Melee").primary == "ar_01", "Non-Studio gate keeps ARC-7")
local defaultState = selection.New(nil, nil, nil, nil)
check(nearSelection(selection.Equipped(defaultState), defaults), "client default equipped")
check(selection.Status(defaultState) == "EQUIPPED", "default status")

-- Selection acknowledgement, match entry and two respawns.
local attrsA = {}
local stateA = selection.New(attrsA.VFTrialPrimary, attrsA.VFSide, attrsA.VFMelee, attrsA.VFStartSlot)
local tokenA = selection.Begin(stateA, "ZENITH")
check(stateA.phase == "pending" and selection.Status(stateA) == "PENDING", "request is pending")
check(nearSelection(selection.Equipped(stateA), defaults), "pending does not claim equipped")
local requestA = serverRequest(attrsA, { id = "sr_01", token = tokenA }, OPEN)
check(requestA.ok and requestA.requested == "sr_01", "valid selection accepted")
check(
	nearSelection(requestA.selection, { primary = "sr_01", secondary = "side_01", melee = "Knife", start = "Gun" }),
	"effective selection keeps secondary and melee"
)
check(selection.Acknowledge(stateA, ackPayload(requestA, tokenA)), "acknowledgement matched")
check(stateA.phase == "confirmed" and selection.Status(stateA) == "EQUIPPED", "confirmed status")
check(selection.Equipped(stateA).primary == "sr_01", "client confirms ZENITH")
local entry = spawn(attrsA, true)
check(entry.primary == "sr_01" and entry.start == "Gun", "match entry uses ZENITH")
check(arsenal.get(entry.primary).name == "ZENITH", "entry weapon name")
local respawn1 = spawn(attrsA, true)
local respawn2 = spawn(attrsA, true)
check(respawn1.primary == "sr_01" and respawn1.start == "Gun", "first respawn keeps ZENITH")
check(respawn2.primary == "sr_01" and respawn2.start == "Gun", "second respawn keeps ZENITH")
check(attrsA.VFTrialPrimary == "sr_01", "attributes persist across respawns")

-- Single id slot assignment and full preset request.
local sideResult = serverRequest(attrsA, { id = "side_02", token = 2 }, OPEN)
check(
	sideResult.ok and sideResult.selection.secondary == "side_02" and sideResult.selection.start == "Secondary",
	"handgun starts in Secondary"
)
check(sideResult.selection.primary == "sr_01", "handgun keeps existing primary")
local meleeResult = serverRequest(attrsA, { id = "Baton", token = 3 }, OPEN)
check(
	meleeResult.ok and meleeResult.selection.melee == "Baton" and meleeResult.selection.start == "Melee",
	"melee starts in Melee"
)
local presetResult = serverRequest(attrsA, {
	preset = { primary = "lmg_01", secondary = "side_02", melee = "Baton", start = "Melee" },
	token = 4,
}, OPEN)
check(presetResult.ok and presetResult.selection.start == "Melee", "full preset accepted atomically")
check(presetResult.requested == "Baton", "preset reports requested start item")
check(spawn(attrsA, true).primary == "lmg_01", "preset spawn uses primary")
check(spawn(attrsA, true).start == "Melee", "preset spawn uses start slot")

-- Invalid selection denial.
local beforeInvalid = serverSelection(attrsA)
for _, bad in
	{
		"unknown",
		"",
		{ id = "unknown", token = 5 },
		{ id = false },
		{ preset = { primary = "side_01", secondary = "side_01", melee = "Knife", start = "Gun" } },
		{ preset = { primary = "ar_01", secondary = "ar_01", melee = "Knife", start = "Gun" } },
		{ preset = { primary = "ar_01", secondary = "side_01", melee = "Baton", start = "Hands" } },
		{ preset = { primary = "ar_01", secondary = "side_01" } },
		42,
	}
do
	local denied = serverRequest(attrsA, bad, OPEN)
	check(not denied.ok and denied.reason == "Invalid", "invalid denied: " .. tostring(bad))
	check(nearSelection(denied.selection, beforeInvalid), "invalid keeps effective selection")
	check(nearSelection(serverSelection(attrsA), beforeInvalid), "invalid keeps attributes")
end
local assertDenied = serverRequest(attrsA, "definitely_not_a_weapon", OPEN)
check(assertDenied.requested == "definitely_not_a_weapon" and not assertDenied.ok, "denial reports requested id")

-- Rejected request keeps UI truthful.
local attrsR = { VFTrialPrimary = "sr_01", VFSide = "side_01", VFMelee = "Knife", VFStartSlot = "Gun" }
local stateR = selection.New("sr_01", "side_01", "Knife", "Gun")
local tokenR = selection.Begin(stateR, "SMG")
local deniedR = serverRequest(attrsR, { id = "nope", token = tokenR }, OPEN)
check(not deniedR.ok and deniedR.reason == "Invalid", "server rejects invalid")
check(selection.Acknowledge(stateR, ackPayload(deniedR, tokenR)), "rejection acknowledged")
check(stateR.phase == "rejected" and selection.Status(stateR) == "NOT EQUIPPED", "rejected status")
check(stateR.reason == "Invalid", "rejection reason kept")
check(selection.Equipped(stateR).primary == "sr_01", "rejected request does not claim equipped")
check(selection.ReasonText("Invalid"):find("not valid") ~= nil, "reason text shown")

-- Canonical session eligibility and explicit factory-only fallback.
for _, id in
	{
		"sr_01",
		{ id = "lmg_02", token = 6 },
		{ preset = { primary = "sg_01", secondary = "side_01", melee = "Knife", start = "Gun" } },
	}
do
	local gated = serverRequest(attrsA, id, { available = false, ready = true, deployReady = false })
	check(not gated.ok and gated.reason == "Unavailable", "gate denial")
	check(nearSelection(gated.selection, beforeInvalid), "gate keeps selection")
end
local gatedAttrs = { VFTrialPrimary = "sr_01", VFSide = "side_02", VFMelee = "Baton", VFStartSlot = "Gun" }
check(
	spawn(gatedAttrs, false).primary == "ar_01" and spawn(gatedAttrs, false).start == "Gun",
	"factory-only spawn stays ARC-7"
)
check(spawn(gatedAttrs, true).primary == "sr_01", "canonical Studio spawn uses selection")
check(arsenal.available(true, 0, 0), "offline Studio eligibility unchanged")
check(arsenal.available(true, 85291622942077, 10787650062), "canonical Studio eligibility unchanged")
check(arsenal.available(false, 85291622942077, 10787650062), "canonical live kit allowed")
check(not arsenal.available(false, 85291622942077, 10787650062, true), "factory-only canonical override")
check(not arsenal.available(false, 1, 10787650062), "noncanonical live kit denied")
check(not arsenal.available(false, 0, 0), "offline live kit denied")
check(not arsenal.available(true, 85291622942077, 1), "universe lock unchanged")
check(not arsenal.available(true, 1, 10787650062), "place lock unchanged")

-- Session and deploy denials.
local notReady = serverRequest(
	attrsA,
	{ id = "smg_01", token = 7 },
	{ available = true, ready = false, deployReady = false }
)
check(not notReady.ok and notReady.reason == "NotReady", "session not ready denial")
local inMatch = serverRequest(
	attrsA,
	{ id = "smg_01", token = 8 },
	{ available = true, ready = true, deployReady = true }
)
check(not inMatch.ok and inMatch.reason == "InMatch", "in-match denial")
check(nearSelection(serverSelection(attrsA), beforeInvalid), "denials keep attributes")
check(spawn(attrsA, true).primary == "lmg_01", "respawn after denial keeps confirmed")

-- Attribute sync is ignored during a pending request.
local syncState = selection.New("ar_01", "side_01", "Knife", "Gun")
check(selection.Sync(syncState, "sr_01", "side_01", "Knife", "Gun"), "sync adopts server truth")
check(selection.Equipped(syncState).primary == "sr_01", "sync updates equipped")
selection.Begin(syncState, "BASTION")
check(not selection.Sync(syncState, "smg_01", "side_01", "Knife", "Gun"), "sync ignored while pending")
check(selection.Equipped(syncState).primary == "sr_01", "pending sync keeps confirmed")

-- Rapid preset changes: latest token wins; late replies are ignored.
local attrsRapid = {}
local rapidState = selection.New(nil, nil, nil, nil)
local firstToken = selection.Begin(rapidState, "ZENITH")
local firstResult = serverRequest(attrsRapid, { id = "sr_01", token = firstToken }, OPEN)
local secondToken = selection.Begin(rapidState, "BASTION")
check(secondToken > firstToken, "rapid request gets a new token")
local secondResult = serverRequest(attrsRapid, { id = "lmg_01", token = secondToken }, OPEN)
check(secondResult.ok and attrsRapid.VFTrialPrimary == "lmg_01", "last rapid request wins on server")
check(selection.Acknowledge(rapidState, ackPayload(secondResult, secondToken)), "latest ack accepted")
check(selection.Equipped(rapidState).primary == "lmg_01", "latest selection equipped")
check(not selection.Acknowledge(rapidState, ackPayload(firstResult, firstToken)), "stale ack rejected")
check(selection.Equipped(rapidState).primary == "lmg_01", "stale ack cannot regress selection")
local lateReject = { ok = false, reason = "InMatch", token = firstToken, selection = firstResult.selection }
check(not selection.Acknowledge(rapidState, lateReject), "late rejected ack ignored")
check(rapidState.phase == "confirmed", "rapid phase stays confirmed")

-- Rapid sequence of five single-id changes ends on the final request.
local attrsChain = {}
local chain = { "sr_01", "lmg_02", "smg_01", "sg_02", "side_02" }
local lastChain = nil
for i, id in chain do
	lastChain = serverRequest(attrsChain, { id = id, token = i }, OPEN)
	check(lastChain.ok, "rapid chain accepted " .. id)
end
check(
	lastChain.selection.primary == "sg_02" and lastChain.selection.secondary == "side_02",
	"chain keeps prior primary and final handgun"
)
check(lastChain.selection.start == "Secondary", "chain final start slot")

-- Two-client isolation.
local attrsClientA, attrsClientB = {}, {}
local stateClientA = selection.New(nil, nil, nil, nil)
local stateClientB = selection.New(nil, nil, nil, nil)
local tokenClientA = selection.Begin(stateClientA, "ZENITH")
local resultClientA = serverRequest(attrsClientA, { id = "sr_01", token = tokenClientA }, OPEN)
check(selection.Acknowledge(stateClientA, ackPayload(resultClientA, tokenClientA)), "client A ack")
local tokenClientB = selection.Begin(stateClientB, "DYNAMO")
local resultClientB = serverRequest(attrsClientB, { id = "lmg_02", token = tokenClientB }, OPEN)
check(selection.Acknowledge(stateClientB, ackPayload(resultClientB, tokenClientB)), "client B ack")
check(spawn(attrsClientA, true).primary == "sr_01", "client A spawn isolated")
check(spawn(attrsClientB, true).primary == "lmg_02", "client B spawn isolated")
check(
	stateClientA.confirmed.primary == "sr_01" and stateClientB.confirmed.primary == "lmg_02",
	"client states isolated"
)
local invalidB = serverRequest(attrsClientB, { id = "unknown", token = 99 }, OPEN)
check(not invalidB.ok and spawn(attrsClientB, true).primary == "lmg_02", "client B denial does not affect B")
check(spawn(attrsClientA, true).primary == "sr_01", "client B denial does not affect A")
local tokenClientA2 = selection.Begin(stateClientA, "BREAKWATER")
check(
	selection.Acknowledge(
		stateClientB,
		ackPayload(serverRequest(attrsClientA, { id = "sg_01", token = tokenClientA2 }, OPEN), tokenClientB)
	) == false,
	"cross-client ack token does not settle other state"
)

print(string.format("loadout checks %d passed", count))
