--!strict
-- One arena per server. Admission is deferred until the ballot closes.
local Ballot = {}
export type State = {
	id: number,
	mode: string?,
	members: { [number]: boolean },
	votes: { [number]: string },
	lastCast: { [number]: number },
	count: number,
	ends: number?,
	expires: number?,
}

function Ballot.new(): State
	return { id = 0, members = {}, votes = {}, lastCast = {}, count = 0, mode = nil, ends = nil, expires = nil }
end

function Ballot.join(b: State, uid: number, mode: string, now: number): boolean
	if b.members[uid] or b.count >= 12 or (b.mode and mode ~= b.mode)
		or (b.ends and now >= b.ends) or (b.expires and now >= b.expires) then
		return false
	end
	if b.count == 0 then
		b.id += 1
		b.mode = mode
		b.expires = now + 90
	else
		b.ends = b.ends or now + 12
		b.expires = nil
	end
	b.members[uid] = true
	b.count += 1
	return true
end

function Ballot.leave(b: State, uid: number, now: number)
	if not b.members[uid] then
		return
	end
	b.members[uid] = nil
	b.votes[uid] = nil
	b.lastCast[uid] = nil
	b.count -= 1
	if b.count < 2 then
		b.ends = nil
		b.expires = if b.count == 1 then now + 90 else nil
	end
	if b.count == 0 then
		b.mode = nil
	end
end

-- The server resolves the submitted string through MapRotationConfig.Get first.
function Ballot.cast(b: State, uid: number, id: number, map: string, now: number): boolean
	if id ~= b.id or not b.members[uid] or b.votes[uid] == map or (b.ends and now >= b.ends)
		or (b.expires and now >= b.expires) or now - (b.lastCast[uid] or -1) < 0.2 then
		return false
	end
	b.votes[uid] = map
	b.lastCast[uid] = now
	return true
end

function Ballot.tally(b: State): { [string]: number }
	local totals: { [string]: number } = {}
	for _, map in b.votes do
		totals[map] = (totals[map] or 0) + 1
	end
	return totals
end

-- Break positive ties uniformly. No votes delegates to the existing rotation.
function Ballot.winner(b: State, now: number, rotation: any, current: string?, suggested: string?): string?
	if not b.ends or now < b.ends or b.count < 2 then
		return nil
	end
	local totals = Ballot.tally(b)
	if not next(totals) and suggested and rotation.Get(suggested) then
		return suggested
	end
	local first = rotation.Next(current, totals).id
	if not totals[first] then
		return first
	end
	local tied = {}
	for map, count in totals do
		if count == totals[first] then
			table.insert(tied, map)
		end
	end
	return tied[math.random(#tied)]
end

return table.freeze(Ballot)
