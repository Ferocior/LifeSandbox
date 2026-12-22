--!nonstrict
return function(T)
	local describe, it, expect = T.describe, T.it, T.expect
	local Signal = require(game:GetService("ReplicatedStorage").Shared.Signal)

	describe("Signal", function()
		it("passes arguments to connected handlers", function()
			local s, got = Signal.new(), nil
			s:Connect(function(a, b)
				got = { a, b }
			end)
			s:FireSync(1, "two")
			expect(got):toEqual({ 1, "two" })
		end)

		it("Disconnect removes only that handler and is safe to repeat", function()
			local s, log = Signal.new(), {}
			local a = s:Connect(function()
				table.insert(log, "a")
			end)
			s:Connect(function()
				table.insert(log, "b")
			end)
			a:Disconnect()
			a:Disconnect()
			s:FireSync()
			expect(log):toEqual({ "b" })
		end)

		T.knownBug("Q001-B1", "repeat Disconnect keeps a duplicate connection", "expected 1, got 0", function()
			local s, calls = Signal.new(), 0
			local function handler()
				calls += 1
			end
			local first = s:Connect(handler)
			s:Connect(handler)
			first:Disconnect()
			first:Disconnect()
			s:FireSync()
			expect(calls):toBe(1)
		end)

		it("Fire does not wait for a yielding handler", function()
			local s, log = Signal.new(), {}
			s:Connect(function()
				table.insert(log, "start")
				coroutine.yield() -- never resumed, so the test stays deterministic
				table.insert(log, "resumed")
			end)
			s:Connect(function()
				table.insert(log, "second")
			end)
			s:Fire()
			table.insert(log, "after")
			expect(log):toEqual({ "start", "second", "after" })
		end)

		it("FireSync runs handlers in order and completes before returning", function()
			local s, log = Signal.new(), {}
			for i = 1, 3 do
				s:Connect(function()
					table.insert(log, i)
				end)
			end
			s:FireSync()
			table.insert(log, "returned")
			expect(log):toEqual({ 1, 2, 3, "returned" })
		end)

		it("FireSync continues past a failing handler (one warning is expected)", function()
			local s, log = Signal.new(), {}
			s:Connect(function()
				table.insert(log, 1)
			end)
			s:Connect(function()
				error("intentional test error")
			end)
			s:Connect(function()
				table.insert(log, 3)
			end)
			s:FireSync()
			expect(log):toEqual({ 1, 3 })
		end)

		it("disconnecting during FireSync does not skip the next handler", function()
			local s, log, first = Signal.new(), {}, nil
			first = s:Connect(function()
				table.insert(log, 1)
				first:Disconnect()
			end)
			s:Connect(function()
				table.insert(log, 2)
			end)
			s:FireSync()
			s:FireSync()
			expect(log):toEqual({ 1, 2, 2 })
		end)

		it("a handler connected during FireSync waits for the next fire", function()
			local s, late, added = Signal.new(), 0, false
			s:Connect(function()
				if not added then
					added = true
					s:Connect(function()
						late += 1
					end)
				end
			end)
			s:FireSync()
			expect(late):toBe(0)
			s:FireSync()
			expect(late):toBe(1)
		end)
	end)
end
