local _, addon = ...
local Compat = {}
addon.Compat = Compat

local function isProject(Project)
	return type(Project) == "number" and type(WOW_PROJECT_ID) == "number" and WOW_PROJECT_ID == Project
end

if isProject(WOW_PROJECT_MAINLINE) then
	Compat.Flavor = "retail"
elseif isProject(WOW_PROJECT_CAMELOT) then
	Compat.Flavor = "forever"
elseif isProject(WOW_PROJECT_CLASSIC) then
	Compat.Flavor = "era"
elseif isProject(WOW_PROJECT_BURNING_CRUSADE_CLASSIC) then
	Compat.Flavor = "anniversary"
elseif isProject(WOW_PROJECT_MISTS_CLASSIC) then
	Compat.Flavor = "mists"
end

-- These events are common to the known builds. For optional events on clients without
-- the validator, use only the events seen in the corresponding client UI source.
local commonEvents = {
	PLAYER_ENTERING_WORLD = true,
	UPDATE_SHAPESHIFT_FORM = true,
	UNIT_POWER_UPDATE = true,
	UNIT_MAXPOWER = true,
	PLAYER_REGEN_DISABLED = true,
	PLAYER_REGEN_ENABLED = true,
}
local classicTargetEvents = {
	COMBO_TARGET_CHANGED = true,
	PLAYER_TARGET_CHANGED = true,
	UNIT_POWER_FREQUENT = true,
}

function Compat.RegisterEvent(Frame, Event)
	if not Compat.Flavor then return false end
	local IsEventValid = C_EventUtils and C_EventUtils.IsEventValid
	local valid
	if IsEventValid then
		valid = IsEventValid(Event)
	else
		local flavor = Compat.Flavor
		valid = commonEvents[Event] or (flavor ~= "retail" and classicTargetEvents[Event])
			or ((flavor == "retail" or flavor == "mists") and Event == "PLAYER_SPECIALIZATION_CHANGED")
	end
	if not valid then return false end
	Frame:RegisterEvent(Event)
	return true
end

function Compat.PowerType(Name)
	local PowerTypes = Enum and Enum.PowerType
	local PowerType = PowerTypes and PowerTypes[Name]
	if type(PowerType) == "number" then return PowerType end
end
