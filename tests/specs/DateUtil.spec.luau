--!nonstrict
return function(T)
	local describe, it, expect = T.describe, T.it, T.expect
	local DateUtil = require(game:GetService("ReplicatedStorage").Shared.DateUtil)

	local function date(year, month)
		return { year = year, month = month }
	end

	describe("DateUtil", function()
		it("round-trips every month through ToIndex/FromIndex", function()
			for year = 1999, 2101 do
				for month = 1, 12 do
					expect(DateUtil.FromIndex(DateUtil.ToIndex(date(year, month)))):toEqual(date(year, month))
				end
			end
		end)

		it("gives consecutive months consecutive indexes across a year", function()
			expect(DateUtil.ToIndex(date(2025, 1)) - DateUtil.ToIndex(date(2024, 12))):toBe(1)
		end)

		it("AddMonths crosses year boundaries both ways", function()
			expect(DateUtil.AddMonths(date(2024, 12), 1)):toEqual(date(2025, 1))
			expect(DateUtil.AddMonths(date(2025, 1), -1)):toEqual(date(2024, 12))
			expect(DateUtil.AddMonths(date(2024, 11), 25)):toEqual(date(2026, 12))
			expect(DateUtil.AddMonths(date(2024, 6), 12)):toEqual(date(2025, 6))
			expect(DateUtil.AddMonths(date(2024, 6), 0)):toEqual(date(2024, 6))
		end)

		it("AddMonths does not mutate its input", function()
			local d = date(2024, 12)
			DateUtil.AddMonths(d, 5)
			expect(d):toEqual(date(2024, 12))
		end)

		it("AgeAt counts whole years only", function()
			local birth = date(2024, 1)
			expect(DateUtil.AgeAt(birth, date(2024, 1))):toBe(0)
			expect(DateUtil.AgeAt(birth, date(2024, 12))):toBe(0)
			expect(DateUtil.AgeAt(birth, date(2025, 1))):toBe(1)
			expect(DateUtil.AgeAt(birth, date(2025, 12))):toBe(1)
			expect(DateUtil.AgeAt(birth, date(2026, 1))):toBe(2)
		end)
	end)
end
