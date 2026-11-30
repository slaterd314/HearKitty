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

function Compat.IsReadable(Value)
	if issecretvalue then return not issecretvalue(Value) end
	local HasSecretRestrictions = C_Secrets and C_Secrets.HasSecretRestrictions
	if HasSecretRestrictions then return not HasSecretRestrictions() end
	return Compat.Flavor ~= "retail" and Compat.Flavor ~= "forever"
end

local function readSample(PowerType, ReadCount)
	if not PowerType or not UnitPowerMax or not ReadCount then return nil, nil, "unsupported" end
	local ShouldPowerBeSecret = C_Secrets and C_Secrets.ShouldUnitPowerBeSecret
	local ShouldMaxBeSecret = C_Secrets and C_Secrets.ShouldUnitPowerMaxBeSecret
	if (ShouldPowerBeSecret and ShouldPowerBeSecret("player", PowerType))
		or (ShouldMaxBeSecret and ShouldMaxBeSecret("player", PowerType)) then
		return nil, nil, "restricted"
	end

	local Count, Reason = ReadCount(PowerType)
	if not Compat.IsReadable(Count) then return nil, nil, "restricted" end
	if Reason then return nil, nil, Reason end
	local Cap = UnitPowerMax("player", PowerType)
	if not Compat.IsReadable(Cap) then return nil, nil, "restricted" end
	if type(Cap) ~= "number" or Cap <= 0 or Cap >= math.huge or Cap % 1 ~= 0
		or type(Count) ~= "number" or Count < 0 or Count > Cap or Count % 1 ~= 0 then
		return nil, nil, "invalid"
	end
	return Count, Cap
end

local function readPlayerPower(PowerType)
	return UnitPower("player", PowerType)
end

function Compat.ReadPower(Name)
	return readSample(Compat.PowerType(Name), UnitPower and readPlayerPower)
end

local function readTargetComboPoints()
	local Exists = UnitExists("target")
	if not Compat.IsReadable(Exists) then return nil, "restricted" end
	if not Exists then return nil, "no-target" end
	-- Restricted PvP target tokens can make this API unavailable before it returns a value.
	local Success, Count = pcall(GetComboPoints, "player", "target")
	if not Success then return nil, "unavailable" end
	return Count
end

function Compat.ReadTargetComboPoints()
	local ReadCount = UnitExists and GetComboPoints and readTargetComboPoints
	return readSample(Compat.PowerType("ComboPoints"), ReadCount)
end
