local function loadAddonFile(Path, Globals, Addon)
	local File = assert(io.open(Path, "rb"))
	local Source = File:read("*a"):gsub("^\239\187\191", "")
	File:close()
	local Chunk = assert(loadstring(Source, "@" .. Path))
	setfenv(Chunk, Globals)("HearKitty", Addon)
end

local function widget()
	return {
		SetText = function(Self, Value) Self.Text = Value end,
		SetChecked = function(Self, Value) Self.Checked = Value end,
		GetChecked = function(Self) return Self.Checked end,
		Show = function(Self) Self.Shown = true end,
		Hide = function(Self) Self.Shown = false end,
		Enable = function(Self) Self.Enabled = true end,
		Disable = function(Self) Self.Enabled = false end,
	}
end

local projectIDs = { retail = 1, era = 2, anniversary = 5, forever = 18, mists = 19 }
local interfaces = { retail = 120105, era = 11509, anniversary = 20506, forever = 16001, mists = 50504 }

return function(Flavor, Options, SettingsMode)
	local World = {
		Flavor = Flavor, Class = "ROGUE", Count = 0, Cap = 5, HasTarget = true,
		Events = {}, Scripts = {}, Deferred = {}, Notes = {}, Messages = {},
		InvalidEvents = {}, Registrations = 0, Reads = 0, TargetReads = 0,
	}
	local function rejectSecret()
		error("a secret value reached an ordinary Lua operation")
	end
	World.Secret = setmetatable({}, {
		__tostring = rejectSecret, __concat = rejectSecret,
		__lt = rejectSecret, __le = rejectSecret, __add = rejectSecret,
	})

	local Addon = {}
	local G = setmetatable({}, { __index = _G })
	World.G, World.Addon = G, Addon
	G._G = G
	G.KittyOptions = Options
	G.WOW_PROJECT_ID = projectIDs[Flavor]
	G.WOW_PROJECT_MAINLINE = projectIDs.retail
	G.WOW_PROJECT_CAMELOT = projectIDs.forever
	G.WOW_PROJECT_CLASSIC = projectIDs.era
	G.WOW_PROJECT_BURNING_CRUSADE_CLASSIC = projectIDs.anniversary
	G.WOW_PROJECT_MISTS_CLASSIC = projectIDs.mists
	G.GetBuildInfo = function() return "test", "test", "test", interfaces[Flavor] or 0 end
	G.UnitClass = function() return World.Class, World.Class end
	G.UnitLevel = function() return 60 end
	G.UnitExists = function(Unit) assert(Unit == "target"); return World.HasTarget end
	G.GetShapeshiftFormID = function() return World.Form or 0 end
	G.GetTime = function() return 0 end
	G.InCombatLockdown = function() return World.InCombat == true end
	G.C_Timer = { After = function(_, Callback) table.insert(World.Deferred, Callback) end }
	G.C_EventUtils = { IsEventValid = function(Event) return not World.InvalidEvents[Event] end }
	G.issecretvalue = function(Value) return rawequal(Value, World.Secret) end
	G.Enum = {
		PowerType = { ComboPoints = 4, SoulShards = 7, HolyPower = 9, Chi = 12, ArcaneCharges = 16, Essence = 19 },
		PvPMatchState = { Waiting = 1, StartUp = 2 },
	}
	G.C_Secrets = {
		ShouldUnitPowerBeSecret = function() return World.RestrictCount == true end,
		ShouldUnitPowerMaxBeSecret = function() return World.RestrictCap == true end,
	}
	G.C_PvP = { GetActiveMatchState = function() return World.MatchState or 0 end }
	G.C_SpecializationInfo = {
		GetSpecialization = function() return 1 end,
		GetSpecializationInfo = function() return World.Spec end,
	}
	G.UnitPower = function(Unit, Power)
		assert(Unit == "player" and type(Power) == "number", "missing explicit power type")
		World.Reads = World.Reads + 1
		World.LastCountPower = Power
		return World.Count
	end
	G.UnitPowerMax = function(Unit, Power)
		assert(Unit == "player" and type(Power) == "number", "missing explicit power type")
		World.LastCapPower = Power
		return World.Cap
	end
	G.GetComboPoints = function(Unit, Target)
		assert(Unit == "player" and Target == "target")
		World.TargetReads = World.TargetReads + 1
		return World.Count
	end
	G.PlaySoundFile = function(Path, Channel)
		table.insert(World.Notes, Path:match("[^\\]+$") .. ":" .. Channel)
	end
	G.DEFAULT_CHAT_FRAME = { AddMessage = function(_, Message) table.insert(World.Messages, Message) end }
	G.SlashCmdList = {}
	G.strlower = string.lower
	G.format = string.format
	G.PETITION_CREATOR = "By %s"
	G.tinsert = table.insert
	G.sort = table.sort
	G.C_AddOns = { GetAddOnMetadata = function(Name, Field)
		assert(Name == "HearKitty" and Field == "Version")
		return "fixture-version"
	end }
	if SettingsMode == "legacy" then
		G.InterfaceOptions_AddCategory = function(Panel)
			assert(Panel == G.KittyUIFrame)
			World.Registrations = World.Registrations + 1
		end
		G.InterfaceOptionsFrame_OpenToCategory = function(Panel) World.Opened = Panel end
	elseif SettingsMode ~= "missing" then
		G.Settings = {
			RegisterCanvasLayoutCategory = function(Panel)
				assert(Panel == G.KittyUIFrame)
				return { GetID = function() return 42 end }
			end,
			RegisterAddOnCategory = function() World.Registrations = World.Registrations + 1 end,
			OpenToCategory = function(ID)
				assert(type(ID) == "number")
				World.Opened = ID
			end,
		}
	end
	G.CreateFrame = function()
		return {
			RegisterEvent = function(_, Event)
				assert(not World.InvalidEvents[Event], "registered an invalid event")
				World.Events[Event] = (World.Events[Event] or 0) + 1
			end,
			UnregisterEvent = function(_, Event)
				assert(not World.InvalidEvents[Event], "unregistered an invalid event")
				World.Events[Event] = nil
			end,
			SetScript = function(_, Event, Callback) World.Scripts[Event] = Callback end,
		}
	end
	G.KittyUIFrame = {}
	for _, Key in ipairs({
		"AboutVersionLabel", "EnableSoundsCheck", "SoundPackDropDown", "SoundPackCreditsLabel",
		"UseEffectsChannelCheck", "DoubleCritsCheck", "OnlyPlay5Check", "DisabledWarningLabel",
	}) do
		G["KittyUIFrame_" .. Key] = widget()
	end
	G.UIDropDownMenu_SetWidth = function() end
	G.UIDropDownMenu_Initialize = function() end
	G.UIDropDownMenu_SetSelectedValue = function(_, Value) World.SelectedPack = Value end

	for _, Path in ipairs({
		"VgerCore/VgerCore.lua", "Localization.lua", "UIStrings.lua",
		"HearKittyCompat.lua", "HearKitty.lua", "HearKittyOptions.lua",
	}) do
		loadAddonFile(Path, G, Addon)
	end
	G.KittyUI_OnLoad()

	function World:Dispatch(Event, ...)
		self.Scripts.OnEvent(G.KittyCoreFrame, Event, ...)
	end
	function World:Fire(Event, ...)
		if self.Events[Event] then self:Dispatch(Event, ...) end
	end
	function World:Flush()
		local Deferred = self.Deferred
		self.Deferred = {}
		for _, Callback in ipairs(Deferred) do Callback() end
	end
	function World:Advance(Elapsed)
		self:Flush()
		if self.Scripts.OnUpdate then self.Scripts.OnUpdate(G.KittyCoreFrame, Elapsed) end
	end
	function World:Load()
		self:Fire("ADDON_LOADED", "HearKitty")
	end
	function World:Enter()
		self:Fire("PLAYER_ENTERING_WORLD")
		self:Flush()
	end
	function World:Power(Count, Token)
		self.Count = Count
		self:Fire("UNIT_POWER_UPDATE", "player", Token or "COMBO_POINTS")
		self:Flush()
	end
	return World
end
