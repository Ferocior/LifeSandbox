--!nonstrict
-- Owner: AI 1. Server bootstrap. Do not edit; add services via ServiceManifest (request through AI 1).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared.Remotes)
local Manifest = require(Shared.ServiceManifest)
local Registry = require(script.Parent.Core.ServiceRegistry)
local Services = script.Parent:WaitForChild("Services")

Remotes.Init()

for _, entry in Manifest.Server do
	local module = Services:FindFirstChild(entry.name)
	if module then
		local ok, result = pcall(require, module)
		if ok then
			Registry.Register(entry.name, result)
		else
			warn(("[Boot] %s failed to load: %s"):format(entry.name, tostring(result)))
		end
	else
		warn(("[Boot] service not implemented yet: %s (%s)"):format(entry.name, entry.owner))
	end
end

for _, phase in { "Init", "Start" } do
	for _, entry in Manifest.Server do
		local svc = Registry.TryGet(entry.name)
		if svc and type(svc[phase]) == "function" then
			local ok, err = pcall(svc[phase], Registry)
			if not ok then
				warn(("[Boot] %s.%s failed: %s"):format(entry.name, phase, tostring(err)))
			end
		end
	end
end
print("[Boot] LifeSandbox server ready")
