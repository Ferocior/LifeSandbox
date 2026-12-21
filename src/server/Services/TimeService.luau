--!nonstrict
-- Owner: AI 2. Manual time (D-004): no timers or Heartbeat loops. Writes the `Time` profile section only.
-- Contract: docs/API_CONTRACTS.md (TimeService), docs/ARCHITECTURE.md section 4.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Constants = require(Shared.Constants)
local DateUtil = require(Shared.DateUtil)
local Remotes = require(Shared.Remotes)
local Signal = require(Shared.Signal)
local RemoteGuard = require(script.Parent.Parent.Core.RemoteGuard)

local TimeService = {}

-- Fired with FireSync as (player, date), once per month step. Handlers must not yield.
TimeService.MonthAdvanced = Signal.new()
TimeService.YearAdvanced = Signal.new() -- only when the new month is 1

local profileStore = nil
local pauseReasons = {} -- [player] = { [reason] = true }
local stepping = {} -- [player] = true while Advance is running

local function fail(code, message)
	return { ok = false, code = code, error = message }
end

local function copyDate(date)
	return { year = date.year, month = date.month }
end

local function getProfile(player)
	if not profileStore then
		return nil
	end
	return profileStore.Get(player)
end

-- Pure month stepping (no profile, signals or Roblox state), exposed for tests.
-- applyMonth(date) -> (applied: boolean, paused: boolean). applied=false aborts without counting the month.
-- Returns monthsAdvanced, stoppedBy ("Done" | "Decision"), endDate. Stops once age reaches maxAge.
function TimeService.StepMonths(birth, date, months, maxAge, applyMonth)
	local current = copyDate(date)
	local advanced = 0
	while advanced < months and DateUtil.AgeAt(birth, current) < maxAge do
		local nextDate = DateUtil.AddMonths(current, 1)
		local applied, paused = applyMonth(nextDate)
		if not applied then
			break
		end
		current = nextDate
		advanced += 1
		if paused then
			return advanced, "Decision", current
		end
	end
	return advanced, "Done", current
end

-- nil when the player has no active profile.
function TimeService.GetDate(player)
	local profile = getProfile(player)
	return profile and copyDate(profile.Time.date)
end

-- nil when the player has no active profile.
function TimeService.GetAge(player)
	local profile = getProfile(player)
	if not profile then
		return nil
	end
	return DateUtil.AgeAt(profile.Character.birth, profile.Time.date)
end

function TimeService.SetPaused(player, reason: string, paused: boolean)
	local reasons = pauseReasons[player]
	if paused then
		if not reasons then
			reasons = {}
			pauseReasons[player] = reasons
		end
		reasons[reason] = true
	elseif reasons then
		reasons[reason] = nil
		if next(reasons) == nil then
			pauseReasons[player] = nil
		end
	end
end

function TimeService.IsPaused(player): boolean
	return pauseReasons[player] ~= nil
end

function TimeService.Advance(player, months: number, source: string)
	if source ~= "Button" and source ~= "Choice" then
		return fail("BAD_ARGS", "Unknown time source")
	end
	if type(months) ~= "number" or months ~= math.floor(months) or months < 1 or months == math.huge then
		return fail("BAD_ARGS", "Months must be a positive whole number")
	end
	if source == "Button" and not table.find(Constants.ADVANCE_STEPS, months) then
		return fail("BAD_ARGS", "That Age Up step is not available")
	end
	local profile = getProfile(player)
	if not profile then
		return fail("NO_PROFILE", "No active life")
	end
	if stepping[player] then
		return fail("NOT_ALLOWED", "Time is already advancing")
	end
	if TimeService.IsPaused(player) then
		return fail("PAUSED", "Resolve the pending event first")
	end
	local birth = profile.Character.birth
	if DateUtil.AgeAt(birth, profile.Time.date) >= Constants.MVP_MAX_AGE then
		return fail("END_OF_CONTENT", "You have reached the end of this version")
	end

	local requested = math.min(months, Constants.MAX_ADVANCE_MONTHS)
	local updateFailure = nil
	local function applyMonth(date)
		local result = profileStore.Update(player, "Time", "TimeService", function(time)
			time.date = copyDate(date)
		end)
		if not result.ok then
			updateFailure = result
			return false, false
		end
		TimeService.MonthAdvanced:FireSync(player, copyDate(date))
		if date.month == 1 then
			TimeService.YearAdvanced:FireSync(player, copyDate(date))
		end
		return true, TimeService.IsPaused(player)
	end

	stepping[player] = true
	local ran, advanced, stoppedBy, endDate =
		pcall(TimeService.StepMonths, birth, profile.Time.date, requested, Constants.MVP_MAX_AGE, applyMonth)
	stepping[player] = nil
	if not ran then
		error(advanced, 0)
	end
	if advanced == 0 and updateFailure then
		return updateFailure
	end

	return {
		ok = true,
		value = {
			monthsAdvanced = advanced,
			requested = requested,
			stoppedBy = stoppedBy,
			date = endDate,
			age = DateUtil.AgeAt(birth, endDate),
		},
	}
end

function TimeService.Init(registry)
	profileStore = registry.TryGet("ProfileStore")
	if not profileStore then
		warn("[TimeService] ProfileStore missing: time calls return NO_PROFILE")
		return
	end
	profileStore.Unloading:Connect(function(player)
		pauseReasons[player] = nil
		stepping[player] = nil
	end)
end

function TimeService.Start()
	RemoteGuard.BindFunction(
		Remotes.Get("Time_Advance"),
		"Time_Advance",
		{ RemoteGuard.Is.Int(1, 12) },
		function(player, months)
			return TimeService.Advance(player, months, "Button") -- rejects months outside ADVANCE_STEPS
		end
	)
end

return TimeService
