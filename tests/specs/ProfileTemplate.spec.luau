--!nonstrict
return function(T)
	local describe, it, expect = T.describe, T.it, T.expect
	local Shared = game:GetService("ReplicatedStorage").Shared
	local ProfileTemplate = require(Shared.ProfileTemplate)
	local Constants = require(Shared.Constants)
	local DateUtil = require(Shared.DateUtil)

	-- Saved data must be plain tables and primitives only.
	local function assertPlain(value, path)
		local kind = type(value)
		if kind == "table" then
			for k, v in pairs(value) do
				assertPlain(v, path .. "." .. tostring(k))
			end
		elseif kind ~= "string" and kind ~= "number" and kind ~= "boolean" then
			error(path .. " has unsaveable type " .. typeof(value))
		end
	end

	describe("ProfileTemplate.New", function()
		it("has every section", function()
			local p = ProfileTemplate.New(1, 0)
			local sections = { "Meta", "Time", "Character", "Finance", "Career", "Flags", "World", "Npcs", "Decisions" }
			for _, name in sections do
				if type(p[name]) ~= "table" then
					error("missing section " .. name)
				end
			end
		end)

		it("records slot and timestamps", function()
			expect(ProfileTemplate.New(1, 0).Meta):toEqual({ slotId = 1, createdAt = 0, lastSaved = 0 })
		end)

		it("starts at age 1 with no money", function()
			local p = ProfileTemplate.New(1, 0)
			expect(DateUtil.AgeAt(p.Character.birth, p.Time.date)):toBe(1)
			expect(p.Finance.money):toBe(0)
		end)

		it("starts in the default world", function()
			expect(Constants.DEFAULT_WORLD_ID):toBeTruthy()
			expect(ProfileTemplate.New(1, 0).World.worldId):toBe(Constants.DEFAULT_WORLD_ID)
		end)

		it("returns independent tables on each call", function()
			local a = ProfileTemplate.New(1, 0)
			local pristine = ProfileTemplate.New(1, 0)
			a.Time.date.month = -1
			a.Character.stats.health = -1
			table.insert(a.Finance.ledger, {})
			a.Flags.changed = true
			expect(ProfileTemplate.New(1, 0)):toEqual(pristine)
		end)

		it("contains only saveable data", function()
			assertPlain(ProfileTemplate.New(1, 0), "profile")
		end)
	end)
end
