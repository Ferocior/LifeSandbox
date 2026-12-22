--!nonstrict
-- MOCK: fake PlayerView for UI work without a server. Not game data.
-- Only StateController.SetMock(true) loads it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Constants = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Constants"))

return table.freeze({
	slotId = 1,
	firstName = "Mock",
	lastName = "Player",
	gender = "NonBinary",
	portraitId = 1,
	age = Constants.START_AGE,
	date = table.freeze({ year = Constants.START_DATE.year, month = Constants.START_DATE.month }),
	paused = false,
	stats = table.freeze({ health = 80, happiness = 70, smarts = 45, looks = 55, morality = 50 }),
	money = Constants.START_MONEY,
	location = table.freeze({ id = "mock_location", name = "Mock location", kind = "Mock", inside = true }),
})
