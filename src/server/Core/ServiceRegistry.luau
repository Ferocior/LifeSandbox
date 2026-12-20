--!nonstrict
-- Owner: AI 1. Service lookup. Services receive this in Init(registry) / Start(registry).
local Registry = { _services = {} }

function Registry.Register(name: string, service)
	Registry._services[name] = service
end

function Registry.TryGet(name: string)
	return Registry._services[name]
end

function Registry.Get(name: string)
	local s = Registry._services[name]
	assert(s, "Service not loaded: " .. name)
	return s
end

return Registry
