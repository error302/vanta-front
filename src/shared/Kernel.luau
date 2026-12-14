--!strict
-- Minimal ordered service lifecycle used by server/client bootstraps.
-- Services are initialized and started in registration order, and stopped in
-- reverse order. This module intentionally has no Roblox API dependencies so
-- the lifecycle can be unit-tested with Lune outside Studio.

export type Service = {
	Name: string,
	Init: ((self: Kernel) -> ())?,
	Start: ((self: Kernel) -> ())?,
	Stop: ((self: Kernel) -> ())?,
}

export type KernelState = "new" | "initialized" | "running" | "stopped" | "failed"

export type Kernel = {
	_services: { [string]: Service },
	_order: { string },
	_started: { Service },
	_state: KernelState,

	Register: (self: Kernel, service: Service) -> (),
	Get: (self: Kernel, name: string) -> Service?,
	Has: (self: Kernel, name: string) -> boolean,
	Names: (self: Kernel) -> { string },
	State: (self: Kernel) -> KernelState,
	Init: (self: Kernel) -> (boolean, string?),
	Start: (self: Kernel) -> (boolean, string?),
	Stop: (self: Kernel) -> (boolean, string?),
}

local Kernel = {}
Kernel.__index = Kernel

function Kernel.new(): Kernel
	local self = setmetatable({
		_services = {},
		_order = {},
		_started = {},
		_state = "new",
	}, { __index = Kernel }) :: Kernel
	return self
end

function Kernel.Register(self: Kernel, service: Service)
	if self._state ~= "new" then
		error("Kernel services must be registered before Init", 2)
	end
	if type(service) ~= "table" or type(service.Name) ~= "string" or service.Name == "" then
		error("Kernel service requires a non-empty Name", 2)
	end
	if self._services[service.Name] ~= nil then
		error(`Kernel service already registered: {service.Name}`, 2)
	end

	self._services[service.Name] = service
	table.insert(self._order, service.Name)
end

function Kernel.Get(self: Kernel, name: string): Service?
	return self._services[name]
end

function Kernel.Has(self: Kernel, name: string): boolean
	return self._services[name] ~= nil
end

function Kernel.Names(self: Kernel): { string }
	local names = table.clone(self._order)
	return names
end

function Kernel.State(self: Kernel): KernelState
	return self._state
end

local function callService(service: Service, methodName: "Init" | "Start" | "Stop", kernel: Kernel): (boolean, string?)
	local method: ((Kernel) -> ())?
	if methodName == "Init" then
		method = service.Init
	elseif methodName == "Start" then
		method = service.Start
	else
		method = service.Stop
	end
	if method == nil then
		return true, nil
	end
	local packed = table.pack(pcall(method, kernel))
	local ok = packed[1] == true
	local err = packed[2]
	if ok then
		return true, nil
	end
	return false, `{service.Name}.{methodName} failed: {tostring(err)}`
end

function Kernel.Init(self: Kernel): (boolean, string?)
	if self._state ~= "new" then
		return false, `Init requires state "new", got "{self._state}"`
	end

	for _, name in self._order do
		local service = self._services[name]
		local ok, err = callService(service, "Init", self)
		if not ok then
			self._state = "failed"
			return false, err
		end
	end

	self._state = "initialized"
	return true, nil
end

function Kernel.Start(self: Kernel): (boolean, string?)
	if self._state ~= "initialized" then
		return false, `Start requires state "initialized", got "{self._state}"`
	end

	for _, name in self._order do
		local service = self._services[name]
		local ok, err = callService(service, "Start", self)
		if not ok then
			-- Roll back already-started services in reverse order.
			for index = #self._started, 1, -1 do
				callService(self._started[index], "Stop", self)
			end
			table.clear(self._started)
			self._state = "failed"
			return false, err
		end
		table.insert(self._started, service)
	end

	self._state = "running"
	return true, nil
end

function Kernel.Stop(self: Kernel): (boolean, string?)
	if self._state == "new" or self._state == "stopped" or self._state == "failed" then
		return false, `Stop requires a live kernel, got "{self._state}"`
	end

	local firstError: string? = nil
	for index = #self._started, 1, -1 do
		local ok, err = callService(self._started[index], "Stop", self)
		if not ok and firstError == nil then
			firstError = err
		end
	end

	table.clear(self._started)
	self._state = "stopped"
	if firstError ~= nil then
		return false, firstError
	end
	return true, nil
end

return Kernel
