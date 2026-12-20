--!strict
-- Owner: AI 1. Pure date math on GameDate {year, month}. No Roblox APIs (unit-testable).
local Types = require(script.Parent.Types)
local DateUtil = {}

function DateUtil.ToIndex(d: Types.GameDate): number
	return d.year * 12 + (d.month - 1)
end

function DateUtil.FromIndex(i: number): Types.GameDate
	return { year = i // 12, month = (i % 12) + 1 }
end

function DateUtil.AddMonths(d: Types.GameDate, n: number): Types.GameDate
	return DateUtil.FromIndex(DateUtil.ToIndex(d) + n)
end

function DateUtil.AgeAt(birth: Types.GameDate, now: Types.GameDate): number
	return (DateUtil.ToIndex(now) - DateUtil.ToIndex(birth)) // 12
end

return DateUtil
