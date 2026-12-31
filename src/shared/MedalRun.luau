--!strict
-- Presentation only. The HUD supplies positive changes from replicated life counters.
local Run = {}
export type State = { chain: number, last: number, pending: { string }, since: number, newest: number, active: string? }
function Run.new(): State
	return { chain = 0, last = -math.huge, pending = {}, newest = -math.huge, since = -math.huge, active = nil }
end
local function enqueue(run: State, name: string)
	if not table.find(run.pending, name) then
		if #run.pending >= 3 then
			table.remove(run.pending, 1)
		end
		table.insert(run.pending, name)
	end
end
function Run.record(run: State, now: number, downs: number, heads: number, captures: number, clutch: boolean)
	run.newest = now
	if heads > 0 then
		enqueue(run, "HEADSHOT")
	end
	if downs > 0 then
		run.chain = if now - run.last <= 4 then run.chain + downs else downs
		run.last = now
		if run.chain >= 2 then
			enqueue(run, if run.chain == 2 then "DOUBLE KILL" elseif run.chain == 3 then "TRIPLE KILL" else "CROSSFLOW")
		elseif clutch then
			enqueue(run, "BREAKWATER")
		end
	end
	if captures > 0 then
		enqueue(run, "TAKEOVER")
	end
end
function Run.next(run: State, now: number, blocked: boolean): (string?, number)
	if blocked then
		if now - run.newest > 3.2 then
			table.clear(run.pending)
		end
		run.active = nil
		return nil, 0
	end
	if not run.active or now - run.since >= 1.12 then
		if #run.pending == 0 then
			run.active = nil
			return nil, 0
		end
		run.active = table.remove(run.pending, 1)
		run.since = now
	end
	return run.active, now - run.since
end
return table.freeze(Run)
