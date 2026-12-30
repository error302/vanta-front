local rs = game:GetService("RunService")
local prior = 0
local groups = { { "steer", 99, 102 }, { "view", 198, 202 }, { "observer", 299, 302 }, { "presentation", 303, 1999 } }
local durations = {}
for _, g in groups do
	local values = {}
	durations[g[1]] = values
	rs:BindToRenderStep("Before61" .. g[1], g[2], function()
		prior = os.clock()
	end)
	rs:BindToRenderStep("After61" .. g[1], g[3], function()
		table.insert(values, (os.clock() - prior) * 1000)
	end)
end
task.delay(55, function()
	local report = {}
	for _, g in groups do
		rs:UnbindFromRenderStep("Before61" .. g[1])
		rs:UnbindFromRenderStep("After61" .. g[1])
		local values = durations[g[1]]
		table.sort(values)
		local n = #values
		report[g[1]] =
			{ n = n, p50 = values[math.ceil(n * 0.5)], p95 = values[math.ceil(n * 0.95)], p99 = values[math.ceil(
				n * 0.99
			)] }
	end
	workspace.CurrentCamera:SetAttribute("VFCost61", game.HttpService:JSONEncode(report))
end)
return "running"
