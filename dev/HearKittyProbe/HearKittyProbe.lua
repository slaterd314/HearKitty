local frame = CreateFrame("Frame")
local enabled = false
local sequence = 0
local targetGeneration = 0
local events = {
	"PLAYER_ENTERING_WORLD", "PLAYER_TARGET_CHANGED", "COMBO_TARGET_CHANGED",
	"UPDATE_SHAPESHIFT_FORM", "PLAYER_SPECIALIZATION_CHANGED", "UNIT_POWER_UPDATE",
	"UNIT_POWER_FREQUENT", "UNIT_MAXPOWER",
	"PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED",
}

local function isSecret(value)
	return issecretvalue and issecretvalue(value)
end

local function label(value)
	if isSecret(value) then return "restricted" end
	if type(value) == "number" or type(value) == "string" then return tostring(value) end
	return "unavailable"
end

local function query(func, ...)
	if type(func) ~= "function" then return "unsupported" end
	local ok, value = pcall(func, ...)
	if not ok then return "query-failed" end
	return label(value)
end

local function powerLabel(func, predicate, powerType)
	if type(powerType) ~= "number" then return "unsupported" end
	if predicate and predicate("player", powerType) then return "restricted" end
	return query(func, "player", powerType)
end

local function trace(event)
	sequence = sequence + 1
	local powers = Enum and Enum.PowerType
	local powerType = (powers and powers.ComboPoints) or SPELL_POWER_COMBO_POINTS
	local secrets = C_Secrets or {}
	local count = powerLabel(UnitPower, secrets.ShouldUnitPowerBeSecret, powerType)
	local cap = powerLabel(UnitPowerMax, secrets.ShouldUnitPowerMaxBeSecret, powerType)
	local targetCount = "no-target"
	local hasTarget = UnitExists("target")
	if isSecret(hasTarget) then
		targetCount = "restricted"
	elseif hasTarget then
		local predicate = secrets.ShouldUnitPowerBeSecret
		if predicate and type(powerType) == "number" and predicate("player", powerType) then
			targetCount = "restricted"
		else
			targetCount = query(GetComboPoints, "player", "target")
		end
	end
	print(("[HearKittyProbe] #%d %s target-generation=%d player=%s cap=%s target=%s legacy-cap=%s"):format(
		sequence, event, targetGeneration, count, cap, targetCount, label(MAX_COMBO_POINTS)))
end

frame:SetScript("OnEvent", function(_, event, unit, token)
	if event == "UNIT_POWER_UPDATE" or event == "UNIT_POWER_FREQUENT" or event == "UNIT_MAXPOWER" then
		if isSecret(unit) or isSecret(token) or unit ~= "player" or token ~= "COMBO_POINTS" then return end
	elseif event == "PLAYER_SPECIALIZATION_CHANGED" then
		if isSecret(unit) or unit ~= "player" then return end
	elseif event == "PLAYER_TARGET_CHANGED" then
		targetGeneration = targetGeneration + 1
	end
	trace(event)
end)

SLASH_HEARKITTYPROBE1 = "/hearkittyprobe"
SlashCmdList.HEARKITTYPROBE = function()
	enabled = not enabled
	if not enabled then
		frame:UnregisterAllEvents()
		print("[HearKittyProbe] stopped")
		return
	end

	local version, build, date, interface = GetBuildInfo()
	print(("[HearKittyProbe] version=%s build=%s date=%s interface=%s project=%s locale=%s"):format(
		label(version), label(build), label(date), label(interface), label(WOW_PROJECT_ID), label(GetLocale())))
	for _, name in ipairs({
		"WOW_PROJECT_MAINLINE", "WOW_PROJECT_CAMELOT", "WOW_PROJECT_CLASSIC",
		"WOW_PROJECT_BURNING_CRUSADE_CLASSIC", "WOW_PROJECT_MISTS_CLASSIC",
	}) do
		print("[HearKittyProbe] " .. name .. "=" .. label(_G[name]))
	end
	for _, event in ipairs(events) do
		local isEventValid = C_EventUtils and C_EventUtils.IsEventValid
		if not isEventValid or isEventValid(event) then
			frame:RegisterEvent(event)
		end
	end
	trace("start")
end
