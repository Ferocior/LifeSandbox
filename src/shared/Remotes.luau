--!nonstrict
-- Owner: AI 1. Remote names are the network contract (docs/API_CONTRACTS.md section 3).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Remotes = {}

-- Client -> Server (RemoteFunction, every one returns Result<T>)
Remotes.Functions = table.freeze({
	"Slots_List", "Slots_Create", "Slots_Load", "Slots_Delete", "Save_Now",
	"Time_SetSpeed", "World_Enter", "World_Exit",
	"Interact_GetOptions", "Interact_Execute",
	"Jobs_GetListings", "Jobs_Apply", "Jobs_Quit",
	"Decision_Choose",
})

-- Server -> Client (RemoteEvent)
Remotes.Events = table.freeze({ "State_Snapshot", "State_Delta", "Notify", "Decision_Prompt" })

local FOLDER_NAME = "LifeSandboxRemotes"

function Remotes.Init()
	assert(RunService:IsServer(), "Remotes.Init is server-only")
	local folder = Instance.new("Folder")
	folder.Name = FOLDER_NAME
	for _, name in Remotes.Functions do
		local r = Instance.new("RemoteFunction")
		r.Name = name
		r.Parent = folder
	end
	for _, name in Remotes.Events do
		local r = Instance.new("RemoteEvent")
		r.Name = name
		r.Parent = folder
	end
	folder.Parent = ReplicatedStorage
	return folder
end

function Remotes.Get(name: string)
	local folder = ReplicatedStorage:WaitForChild(FOLDER_NAME, 15)
	assert(folder, "Remotes folder missing")
	local remote = folder:WaitForChild(name, 15)
	assert(remote, "Remote missing: " .. name)
	return remote
end

return Remotes
