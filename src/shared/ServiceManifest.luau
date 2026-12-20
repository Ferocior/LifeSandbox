--!strict
-- Owner: AI 1. Load order + ownership. Services/controllers missing from disk are skipped with a warning.
-- Rule: never call another service at require-time; resolve via Registry.Get inside Init/Start/handlers.
return table.freeze({
	Server = table.freeze({
		{ name = "ProfileStore", owner = "AI3" },
		{ name = "TimeService", owner = "AI2" },
		{ name = "CharacterService", owner = "AI3" },
		{ name = "EconomyService", owner = "AI3" },
		{ name = "EmploymentService", owner = "AI3" },
		{ name = "WorldService", owner = "AI2" },
		{ name = "NpcService", owner = "AI2" },
		{ name = "InteractionService", owner = "AI2" },
		{ name = "DecisionService", owner = "AI3" },
		{ name = "SaveService", owner = "AI3" },
		{ name = "StateSyncService", owner = "AI3" },
	}),
	Client = table.freeze({
		{ name = "StateController", owner = "AI4" },
		{ name = "CameraController", owner = "AI4" },
		{ name = "NotificationController", owner = "AI4" },
		{ name = "ScreenController", owner = "AI4" },
	}),
})
