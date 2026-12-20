--!nonstrict
-- Owner: AI 1. Client bootstrap. Controllers live in Controllers/ and are listed in ServiceManifest.Client.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Manifest = require(Shared.ServiceManifest)
local Controllers = script.Parent:WaitForChild("Controllers")

local loaded = {}
local registry = {
	Get = function(name)
		return assert(loaded[name], "Controller not loaded: " .. name)
	end,
	TryGet = function(name)
		return loaded[name]
	end,
}

for _, entry in Manifest.Client do
	local module = Controllers:FindFirstChild(entry.name)
	if module then
		local ok, result = pcall(require, module)
		if ok then
			loaded[entry.name] = result
		else
			warn(("[Boot] %s failed to load: %s"):format(entry.name, tostring(result)))
		end
	else
		warn(("[Boot] controller not implemented yet: %s (%s)"):format(entry.name, entry.owner))
	end
end

for _, phase in { "Init", "Start" } do
	for _, entry in Manifest.Client do
		local c = loaded[entry.name]
		if c and type(c[phase]) == "function" then
			local ok, err = pcall(c[phase], registry)
			if not ok then
				warn(("[Boot] %s.%s failed: %s"):format(entry.name, phase, tostring(err)))
			end
		end
	end
end
