--!strict
-- Owner: AI 3. Character tunables, keyed by worldId (D-014). Services look up Profile.World.worldId.
-- statRoll: inclusive integer range rolled per stat at creation. yearlyDrift: inclusive range added on each YearAdvanced.
export type Range = { number }
export type WorldCharacterData = {
	statRoll: { [string]: Range },
	yearlyDrift: { [string]: Range },
}

local data: { [string]: WorldCharacterData } = {
	Hometown = {
		statRoll = {
			health = { 40, 70 },
			happiness = { 40, 70 },
			smarts = { 35, 65 },
			looks = { 30, 70 },
			morality = { 45, 55 },
		},
		yearlyDrift = {
			health = { -1, 1 },
			happiness = { -2, 2 },
			smarts = { 0, 2 },
			looks = { -1, 1 },
			morality = { 0, 0 },
		},
	},
}

return data
