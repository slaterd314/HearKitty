local _, addon = ...
local Compat = {}
addon.Compat = Compat

-- Compares a project constant with the current client ID. Both must be numbers
-- so an undefined project constant cannot match an undefined client ID.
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
	PLAYER_LEVEL_UP = true,
	UPDATE_SHAPESHIFT_FORM = true,
	UNIT_POWER_UPDATE = true,
	UNIT_POWER_FREQUENT = true,
	UNIT_MAXPOWER = true,
	PLAYER_REGEN_DISABLED = true,
	PLAYER_REGEN_ENABLED = true,
}
local classicTargetEvents = {
	COMBO_TARGET_CHANGED = true,
	PLAYER_TARGET_CHANGED = true,
}

-- Registers an event name on the supplied frame when the client supports it.
-- Uses C_EventUtils.IsEventValid when available and the per-flavor allowlist
-- otherwise. Returns true after registration or false if the client is unknown
-- or the event fails validation. Callers can use the result to track which
-- events they need to unregister later.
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
			or ((flavor == "retail" or flavor == "forever") and Event == "PVP_MATCH_STATE_CHANGED")
	end
	if not valid then return false end
	Frame:RegisterEvent(Event)
	return true
end

-- Looks up an Enum.PowerType member by name, such as "ComboPoints".
-- Returns a numeric power ID or nil if the enum or member is missing or the
-- member is nonnumeric. A numeric ID of zero is a valid result.
function Compat.PowerType(Name)
	local PowerTypes = Enum and Enum.PowerType
	local PowerType = PowerTypes and PowerTypes[Name]
	if type(PowerType) == "number" then return PowerType end
end

-- Reports whether a value can safely be inspected and compared. Prefers the
-- per-value issecretvalue check, then falls back to the client's current
-- restriction status. If neither API exists, treats values as unreadable on
-- Retail and Forever and as readable elsewhere. Callers check the type and
-- contents separately after this guard.
function Compat.IsReadable(Value)
	if issecretvalue then return not issecretvalue(Value) end
	local HasSecretRestrictions = C_Secrets and C_Secrets.HasSecretRestrictions
	if HasSecretRestrictions then return not HasSecretRestrictions() end
	return Compat.Flavor ~= "retail" and Compat.Flavor ~= "forever"
end

-- Uses an explicit numeric power ID and a count reader that returns a count or
-- nil plus a reason. Checks the available secret-power predicates before
-- reading either value, then checks each result before inspecting it.
-- Returns an integer count from zero through the cap and a positive, finite
-- integer cap. On failure returns nil, nil, and one of "unsupported" for
-- missing inputs, "restricted" for secret data, "invalid" for malformed or
-- out-of-range values, or the reason supplied by the count reader.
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

-- Reads the player's current count for an explicit power ID. readSample calls
-- this adapter after checking restrictions and validates the returned count.
local function readPlayerPower(PowerType)
	return UnitPower("player", PowerType)
end

-- Reads a player-scoped resource named in Enum.PowerType through UnitPower
-- and UnitPowerMax. Returns count and cap on success or nil, nil, and the
-- shared sample failure reason. A readable zero count is a valid sample.
function Compat.ReadPower(Name)
	return readSample(Compat.PowerType(Name), UnitPower and readPlayerPower)
end

-- Reads the player's combo points on the current target. Returns the count on
-- success, or nil and a reason. An unreadable target check yields "restricted",
-- an absent target yields "no-target", and an error from GetComboPoints yields
-- "unavailable". The sample reader checks the count itself for restrictions.
local function readTargetComboPoints()
	local Exists = UnitExists("target")
	if not Compat.IsReadable(Exists) then return nil, "restricted" end
	if not Exists then return nil, "no-target" end
	-- Restricted PvP target tokens can make this API unavailable before it returns a value.
	local Success, Count = pcall(GetComboPoints, "player", "target")
	if not Success then return nil, "unavailable" end
	return Count
end

-- Reads target-bound combo points with GetComboPoints and pairs them with the
-- player's ComboPoints cap from UnitPowerMax. Returns count and cap on success
-- or nil, nil, and a reason. Missing UnitExists or GetComboPoints yields
-- "unsupported". A valid target with zero points can return zero.
function Compat.ReadTargetComboPoints()
	local ReadCount = UnitExists and GetComboPoints and readTargetComboPoints
	return readSample(Compat.PowerType("ComboPoints"), ReadCount)
end

local comboPoints = { Power = "ComboPoints", Token = "COMBO_POINTS", Decays = true }
local targetComboPoints = {
	Power = "ComboPoints", Token = "COMBO_POINTS", Decays = true, TargetBound = true,
}
local holyPower = { Power = "HolyPower", Token = "HOLY_POWER", Decays = true, MinLevel = 2 }
local chi = { Power = "Chi", Token = "CHI", Decays = true, MinLevel = 3 }
local soulShards = { Power = "SoulShards", Token = "SOUL_SHARDS", Decays = true }
local retailTrackers = {
	PALADIN = holyPower,
	MONK = { Power = "Chi", Token = "CHI", Decays = true, MinLevel = 3, Spec = 269 },
	WARLOCK = soulShards,
	MAGE = { Power = "ArcaneCharges", Token = "ARCANE_CHARGES", Decays = true, Spec = 62 },
	EVOKER = { Power = "Essence", Token = "ESSENCE", Decays = true, SuppressZero = true },
}
local mistsTrackers = { PALADIN = holyPower, MONK = chi, WARLOCK = soulShards }

-- Resolves the active player specialization index to a numeric specialization
-- ID. Prefers the namespaced APIs and falls back to the corresponding legacy
-- globals. Returns nil when either API is missing, the index is unreadable,
-- nonnumeric, or less than one, or the resulting ID is unreadable or nonnumeric.
local function playerSpec()
	local API = C_SpecializationInfo
	local GetSpec = API and API.GetSpecialization or GetSpecialization
	local GetSpecInfo = API and API.GetSpecializationInfo or GetSpecializationInfo
	if not GetSpec or not GetSpecInfo then return end
	local Index = GetSpec()
	if not Compat.IsReadable(Index) or type(Index) ~= "number" or Index < 1 then return end
	local ID = GetSpecInfo(Index)
	if Compat.IsReadable(ID) and type(ID) == "number" then return ID end
end

-- Chooses a resource descriptor for the player's client, class, and form.
-- Rogues and cat-form Druids use player-scoped combo points on Retail and
-- target-bound combo points on the other known flavors. Retail and Mists also
-- use the class-specific resource tables above. A candidate must have a power
-- enum and meet any specialization, level, and timer requirements. Target-bound
-- tracking needs the timer to combine target and power updates in one sample.
-- Returns the shared descriptor, which callers compare by identity, or nil
-- when tracking is unavailable or the player is ineligible.
function Compat.SelectTracker()
	local flavor = Compat.Flavor
	if not flavor or not UnitClass then return end
	local _, Class = UnitClass("player")
	if not Compat.IsReadable(Class) or type(Class) ~= "string" then return end
	if Class == "DRUID" then
		local Form = GetShapeshiftFormID and GetShapeshiftFormID()
		if not Compat.IsReadable(Form) or Form ~= (CAT_FORM or 1) then return end
	end

	local Tracker
	if Class == "ROGUE" or Class == "DRUID" then
		Tracker = flavor == "retail" and comboPoints or targetComboPoints
	else
		local Trackers = flavor == "retail" and retailTrackers or flavor == "mists" and mistsTrackers
		Tracker = Trackers and Trackers[Class]
	end
	if not Tracker or not Compat.PowerType(Tracker.Power) then return end
	if Tracker.TargetBound and not (C_Timer and C_Timer.After) then return end
	if Tracker.Spec and playerSpec() ~= Tracker.Spec then return end
	if Tracker.MinLevel then
		local Level = UnitLevel and UnitLevel("player")
		if not Compat.IsReadable(Level) or type(Level) ~= "number" or Level < Tracker.MinLevel then return end
	end
	return Tracker
end

-- Samples a descriptor returned by SelectTracker. Target-bound descriptors use
-- the current-target combo reader and all others use the named player resource.
-- Passes through count and cap on success or nil, nil, and the reader's reason.
function Compat.ReadTracker(Tracker)
	if Tracker.TargetBound then return Compat.ReadTargetComboPoints() end
	return Compat.ReadPower(Tracker.Power)
end

-- Checks whether the client exposes both the active PvP match-state API and a
-- StartUp enum value. A truthy result lets the caller attempt to subscribe to
-- match-state changes through RegisterEvent.
function Compat.HasPreparationSignal()
	local States = Enum and Enum.PvPMatchState
	return C_PvP and C_PvP.GetActiveMatchState and States and States.StartUp ~= nil
end

-- Returns true when the readable numeric PvP state is Waiting or StartUp.
-- The gameplay caller uses this result to suspend resource sampling during
-- preparation. Returns false when the signal is unavailable, the state is
-- unreadable or nonnumeric, or the match is in any other state.
function Compat.IsPreparingForPvp()
	if not Compat.HasPreparationSignal() then return false end
	local State = C_PvP.GetActiveMatchState()
	if not Compat.IsReadable(State) or type(State) ~= "number" then return false end
	local States = Enum.PvPMatchState
	return State == States.Waiting or State == States.StartUp
end
