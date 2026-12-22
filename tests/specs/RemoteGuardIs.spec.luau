--!nonstrict
return function(T)
	local describe, it, expect = T.describe, T.it, T.expect
	local RemoteGuard = require(game:GetService("ServerScriptService").Server.Core.RemoteGuard)
	local Is = RemoteGuard.Is

	-- select() keeps nil arguments, which a list literal loop would skip.
	local function check(predicate, expected, ...)
		for i = 1, select("#", ...) do
			local value = (select(i, ...))
			if predicate(value) ~= expected then
				error(("case %d (%s %s): expected %s"):format(i, typeof(value), tostring(value), tostring(expected)))
			end
		end
	end

	describe("RemoteGuard.Is", function()
		it("Int accepts whole numbers inside the inclusive range", function()
			check(Is.Int(1, 10), true, 1, 5, 10)
			check(Is.Int(-5, -1), true, -5, -1)
		end)

		it("Int rejects bad types, floats, NaN, infinity and out of range", function()
			check(Is.Int(1, 10), false, nil, 0, 11, -1, 1.5, "5", true, {}, 0 / 0, math.huge, -math.huge)
		end)

		it("String accepts 1..maxLen bytes", function()
			check(Is.String(5), true, "a", "abcde", " ")
		end)

		it("String accepts valid multibyte UTF-8", function()
			check(Is.String(5), true, "é")
		end)

		it("String rejects empty, too long and non-strings", function()
			check(Is.String(5), false, nil, "", "abcdef", 5, true, {})
			check(Is.String(1), false, "é") -- length is bytes, not characters
		end)

		T.knownBug("Q001-B2", "String rejects invalid UTF-8", "expected false, got true", function()
			expect(Is.String(5)("\255")):toBe(false)
		end)

		it("Table accepts tables only", function()
			check(Is.Table(), true, {}, { 1 }, { a = {} })
			check(Is.Table(), false, nil, "x", 1, false, print)
		end)

		it("returns a predicate rather than a result", function()
			expect(type(Is.Table())):toBe("function")
		end)
	end)
end
