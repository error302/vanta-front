--!strict
-- Lune-runnable unit tests for the pure lifecycle kernel.
-- Run: lune run tests/bootstrap.spec.luau

local Kernel = require("../src/shared/Kernel")

type KernelInstance = typeof(Kernel.new())

local passed = 0

local function check(condition: boolean, message: string)
	if not condition then
		error(`FAIL: {message}`, 2)
	end
	passed += 1
end

local function checkEqual<T>(actual: T, expected: T, message: string)
	check(actual == expected, `{message} (expected {tostring(expected)}, got {tostring(actual)})`)
end

-- 1) Ordered Init/Start and reverse Stop.
do
	local events: { string } = {}
	local kernel = Kernel.new()

	local function makeService(name: string): any
		return {
			Name = name,
			Init = function(_self: KernelInstance)
				table.insert(events, `{name}:Init`)
			end,
			Start = function(_self: KernelInstance)
				table.insert(events, `{name}:Start`)
			end,
			Stop = function(_self: KernelInstance)
				table.insert(events, `{name}:Stop`)
			end,
		}
	end

	kernel:Register(makeService("Alpha"))
	kernel:Register(makeService("Beta"))

	check(kernel:Has("Alpha"), "Has returns true for a registered service")
	check(not kernel:Has("Missing"), "Has returns false for a missing service")
	checkEqual(kernel:Get("Missing"), nil, "Get returns nil for a missing service")

	local initOk, initError = kernel:Init()
	check(initOk, `Init succeeds: {tostring(initError)}`)
	checkEqual(kernel:State(), "initialized", "state after Init")

	local startOk, startError = kernel:Start()
	check(startOk, `Start succeeds: {tostring(startError)}`)
	checkEqual(kernel:State(), "running", "state after Start")

	local stopOk, stopError = kernel:Stop()
	check(stopOk, `Stop succeeds: {tostring(stopError)}`)
	checkEqual(kernel:State(), "stopped", "state after Stop")

	checkEqual(
		table.concat(events, ","),
		"Alpha:Init,Beta:Init,Alpha:Start,Beta:Start,Beta:Stop,Alpha:Stop",
		"lifecycle ordering"
	)
end

-- 2) Duplicate registration is a programmer error.
do
	local kernel = Kernel.new()
	kernel:Register({ Name = "Only" })
	local ok = pcall(function()
		kernel:Register({ Name = "Only" })
	end)
	check(not ok, "duplicate registration errors")
end

-- 3) A failing Start rolls back already-started services.
do
	local stopped: { string } = {}
	local kernel = Kernel.new()
	kernel:Register({
		Name = "Good",
		Start = function(_self: KernelInstance) end,
		Stop = function(_self: KernelInstance)
			table.insert(stopped, "Good")
		end,
	})
	kernel:Register({
		Name = "Broken",
		Start = function(_self: KernelInstance)
			error("boom")
		end,
	})

	local initOk = kernel:Init()
	check(initOk, "rollback fixture Init")
	local startOk, startError = kernel:Start()
	check(not startOk, "failing Start returns false")
	check(
		type(startError) == "string" and string.find(startError, "Broken.Start", 1, true) ~= nil,
		"Start error names the failing service"
	)
	checkEqual(kernel:State(), "failed", "state after Start rollback")
	checkEqual(table.concat(stopped, ","), "Good", "already-started service was stopped during rollback")
end

-- 4) Stop continues cleanup even if one Stop callback errors.
do
	local cleaned: { string } = {}
	local kernel = Kernel.new()
	kernel:Register({
		Name = "First",
		Stop = function(_self: KernelInstance)
			table.insert(cleaned, "First")
		end,
	})
	kernel:Register({
		Name = "BadStop",
		Stop = function(_self: KernelInstance)
			table.insert(cleaned, "BadStop")
			error("stop boom")
		end,
	})

	check(kernel:Init(), "cleanup fixture Init")
	check(kernel:Start(), "cleanup fixture Start")
	local stopOk, stopError = kernel:Stop()
	check(not stopOk, "Stop reports the failing callback")
	check(
		type(stopError) == "string" and string.find(stopError, "BadStop.Stop", 1, true) ~= nil,
		"Stop error names the failing service"
	)
	checkEqual(kernel:State(), "stopped", "state after Stop with errors")
	checkEqual(table.concat(cleaned, ","), "BadStop,First", "all Stop callbacks still ran in reverse order")
end

print(`bootstrap.spec.luau: {passed} checks passed`)
