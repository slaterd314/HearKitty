-- Hear Kitty  by Vger-Azjol-Nerub
-- www.vgermods.com
-- © 2006-2026 Travis Spomer.  This mod is released under the Creative Commons Attribution-NonCommercial-NoDerivs 3.0 license.
-- See Readme.htm for more information.
-- 
-- Main non-UI code
------------------------------------------------------------

local addonName, addon = ...
local Compat = addon.Compat

HearKittyVersion = 1.1203

-- Hear Kitty requires this version of VgerCore:
local KittyVgerCoreVersionRequired = 1.21

-- Timer
local KittyLoadTime = GetTime()
local KittyTimerCountdown = 0

-- Other
local KittyThisResourceDecays = false -- Does this resource decay over time?  (For example, Holy Power.  Not counting expiring buffs.)
local KittyLastSoundPlayed = 0
local KittyQueueActive = false
local KittySoundOnTimer = nil
local KittyRequeuesOnTimer = 0
local KittyIsFirstBuffChange = true

-- Sound packs (the default sound pack is actually registered later in the file)
local KittySoundPacks = { }
KittyDefaultSoundPackInternalName = "Default"

local defaultOptions = {
	Enabled = true,
	SoundPack = KittyDefaultSoundPackInternalName,
	Channel = "Master",
	DoubleCrits = true,
	OnlyPlay5 = false,
}
local soundChannels = { Master = true, SFX = true, Music = true, Ambience = true }

local KittyDefaultSoundPack =
{
	LocalizedName = KittyLocal.DefaultSoundPackName,
	Credits = KittyUIFrame_AboutHeaderLabel_Text,
	SoundDelay = 0.35,
	LongSoundDelay = 1, -- for transitioning from 0 to 1

	Combo7StackSound0 = "Interface\\AddOns\\HearKitty\\Marcato\\0.ogg",
	Combo7StackSound1 = "Interface\\AddOns\\HearKitty\\Marcato\\1.ogg",
	Combo7StackSound2 = "Interface\\AddOns\\HearKitty\\Marcato\\2.ogg",
	Combo7StackSound3 = "Interface\\AddOns\\HearKitty\\Marcato\\3.ogg",
	Combo7StackSound4 = "Interface\\AddOns\\HearKitty\\Marcato\\3a.ogg",
	Combo7StackSound5 = "Interface\\AddOns\\HearKitty\\Marcato\\4.ogg",
	Combo7StackSound6 = "Interface\\AddOns\\HearKitty\\Marcato\\4a.ogg",
	Combo7StackSound7 = "Interface\\AddOns\\HearKitty\\Marcato\\5.ogg",

	Combo6StackSound0 = "Interface\\AddOns\\HearKitty\\Marcato\\0.ogg",
	Combo6StackSound1 = "Interface\\AddOns\\HearKitty\\Marcato\\1.ogg",
	Combo6StackSound2 = "Interface\\AddOns\\HearKitty\\Marcato\\2.ogg",
	Combo6StackSound3 = "Interface\\AddOns\\HearKitty\\Marcato\\3.ogg",
	Combo6StackSound4 = "Interface\\AddOns\\HearKitty\\Marcato\\3a.ogg",
	Combo6StackSound5 = "Interface\\AddOns\\HearKitty\\Marcato\\4.ogg",
	Combo6StackSound6 = "Interface\\AddOns\\HearKitty\\Marcato\\5.ogg",

	Combo5StackSound0 = "Interface\\AddOns\\HearKitty\\Marcato\\0.ogg",
	Combo5StackSound1 = "Interface\\AddOns\\HearKitty\\Marcato\\1.ogg",
	Combo5StackSound2 = "Interface\\AddOns\\HearKitty\\Marcato\\2.ogg",
	Combo5StackSound3 = "Interface\\AddOns\\HearKitty\\Marcato\\3.ogg",
	Combo5StackSound4 = "Interface\\AddOns\\HearKitty\\Marcato\\4.ogg",
	Combo5StackSound5 = "Interface\\AddOns\\HearKitty\\Marcato\\5.ogg",

	Combo4StackSound0 = "Interface\\AddOns\\HearKitty\\Marcato\\0.ogg",
	Combo4StackSound1 = "Interface\\AddOns\\HearKitty\\Marcato\\1.ogg",
	Combo4StackSound2 = "Interface\\AddOns\\HearKitty\\Marcato\\3.ogg",
	Combo4StackSound3 = "Interface\\AddOns\\HearKitty\\Marcato\\4.ogg",
	Combo4StackSound4 = "Interface\\AddOns\\HearKitty\\Marcato\\5.ogg",

	Combo3StackSound0 = "Interface\\AddOns\\HearKitty\\Marcato\\0.ogg",
	Combo3StackSound1 = "Interface\\AddOns\\HearKitty\\Marcato\\2.ogg",
	Combo3StackSound2 = "Interface\\AddOns\\HearKitty\\Marcato\\4.ogg",
	Combo3StackSound3 = "Interface\\AddOns\\HearKitty\\Marcato\\5.ogg",
}


------------------------------------------------------------
-- Hear Kitty events
------------------------------------------------------------

local activeTracker
local targetSamplePending
local gameplay = { Generation = 0 }

function addon.InvalidateResource()
	gameplay.Generation = gameplay.Generation + 1
	gameplay.Tracker = nil
	gameplay.Count = nil
	gameplay.Cap = nil
	KittyStopTimer()
end

function addon.SettingsChanged()
	KittyStopTimer()
end

function addon.OnResourceSample(Tracker, Count, Cap)
	if Count == nil then
		if gameplay.Tracker then addon.InvalidateResource() end
		return
	end
	if gameplay.Tracker ~= Tracker or gameplay.Cap ~= Cap then
		addon.InvalidateResource()
		gameplay.Tracker, gameplay.Count, gameplay.Cap = Tracker, Count, Cap
		return
	end
	if Count == gameplay.Count then return end
	if Tracker.SuppressZero and Count == 0 then
		KittyStopTimer()
		return
	end

	local Previous = gameplay.Count
	gameplay.Count = Count
	if KittyOptions.Enabled and addon.OnResourceTransition then
		addon.OnResourceTransition(Tracker, Previous, Count, Cap, gameplay.Generation)
	end
end

function addon.ReadActiveResource()
	if not activeTracker then return nil, nil, "unsupported" end
	if Compat.SelectTracker() ~= activeTracker then return nil, nil, "context-changed" end
	if Compat.IsPreparingForPvp() then return nil, nil, "pvp-preparation" end
	return Compat.ReadTracker(activeTracker)
end

local function SampleResource()
	if not activeTracker or not addon.OnResourceSample then return end
	local Count, Cap, Reason = addon.ReadActiveResource()
	if KittyDebug then
		local Sample = Reason or (Count .. "/" .. Cap)
		VgerCore.Message(activeTracker.Token .. ": " .. Sample)
	end
	addon.OnResourceSample(activeTracker, Count, Cap)
end

local function ScheduleSample()
	if not activeTracker then return end
	if not activeTracker.TargetBound then
		SampleResource()
	elseif not targetSamplePending then
		-- Process target and power notifications from the same frame together.
		targetSamplePending = true
		C_Timer.After(0, function()
			targetSamplePending = false
			if activeTracker and activeTracker.TargetBound then SampleResource() end
		end)
	end
end

local trackerEvents = {
	"UNIT_POWER_UPDATE", "UNIT_POWER_FREQUENT", "UNIT_MAXPOWER", "PLAYER_TARGET_CHANGED",
	"COMBO_TARGET_CHANGED", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED",
	"PVP_MATCH_STATE_CHANGED",
}

local function RefreshTracker(Frame, Reset)
	local Tracker = Compat.SelectTracker()
	if activeTracker ~= Tracker then
		for _, Event in ipairs(trackerEvents) do Frame:UnregisterEvent(Event) end
		activeTracker = Tracker
		if Tracker then
			Compat.RegisterEvent(Frame, "UNIT_POWER_UPDATE")
			Compat.RegisterEvent(Frame, "UNIT_MAXPOWER")
			Compat.RegisterEvent(Frame, "PLAYER_REGEN_DISABLED")
			Compat.RegisterEvent(Frame, "PLAYER_REGEN_ENABLED")
			if Compat.HasPreparationSignal() then Compat.RegisterEvent(Frame, "PVP_MATCH_STATE_CHANGED") end
			if Tracker.TargetBound then
				Compat.RegisterEvent(Frame, "UNIT_POWER_FREQUENT")
				Compat.RegisterEvent(Frame, "PLAYER_TARGET_CHANGED")
				Compat.RegisterEvent(Frame, "COMBO_TARGET_CHANGED")
			end
		end
		Reset = true
	end
	if Reset then addon.InvalidateResource() end
	ScheduleSample()
end

-- Called when an event that Hear Kitty cares about is fired.
function KittyOnEvent(self, Event, arg1, arg2)
	if Event == "ADDON_LOADED" then
		if arg1 == addonName then KittyInitialize() end
		return
	end
	if not addon.initialized then return end
	if Event == "SETTINGS_LOADED" then
		if addon.InitializeSettings() then self:UnregisterEvent(Event) end
		return
	end

	if Event == "UNIT_POWER_UPDATE" or Event == "UNIT_POWER_FREQUENT" or Event == "UNIT_MAXPOWER" then
		if activeTracker and Compat.IsReadable(arg1) and Compat.IsReadable(arg2)
			and arg1 == "player" and arg2 == activeTracker.Token then
			ScheduleSample()
		end
	elseif Event == "PLAYER_ENTERING_WORLD" or Event == "ACTIVE_PLAYER_SPECIALIZATION_CHANGED" then
		RefreshTracker(self, true)
	elseif Event == "PLAYER_SPECIALIZATION_CHANGED" then
		if Compat.IsReadable(arg1) and arg1 == "player" then RefreshTracker(self, true) end
	elseif Event == "UPDATE_SHAPESHIFT_FORM" or Event == "PLAYER_LEVEL_UP" then
		RefreshTracker(self, false)
	elseif Event == "PLAYER_TARGET_CHANGED" then
		if activeTracker and activeTracker.TargetBound then
			addon.InvalidateResource()
			ScheduleSample()
		end
	elseif Event == "COMBO_TARGET_CHANGED" or Event == "PLAYER_REGEN_DISABLED"
		or Event == "PLAYER_REGEN_ENABLED" or Event == "PVP_MATCH_STATE_CHANGED" then
		ScheduleSample()
	end
end

-- Initializes Hear Kitty after all saved variables have been loaded.
function KittyInitialize()
	if addon.initialized then return end

	-- Check the current version of VgerCore.
	if (not VgerCore) or (not VgerCore.Version) or (VgerCore.Version < KittyVgerCoreVersionRequired) then
		if DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage("|cfffe8460" .. KittyLocal.NeedNewerVgerCoreMessage) end
		message(KittyLocal.NeedNewerVgerCoreMessage)
		return
	end

	SLASH_HEARKITTY1 = "/hearkitty"
	SlashCmdList["HEARKITTY"] = KittyCommand

	-- If they don't have any options set yet (no saved variable), reset them.  If they upgraded
	-- from a previous version and are missing one or more options, fill them in with defaults.
	KittyFillMissingOptions()
	addon.initialized = true
	if addon.InitializeSettings and not addon.InitializeSettings()
		and C_EventUtils and C_EventUtils.IsEventValid and C_EventUtils.IsEventValid("SETTINGS_LOADED") then
		KittyCoreFrame:RegisterEvent("SETTINGS_LOADED")
	end

	KittyCoreFrame:UnregisterEvent("ADDON_LOADED")
	for _, Event in ipairs({
		"PLAYER_ENTERING_WORLD", "PLAYER_LEVEL_UP", "UPDATE_SHAPESHIFT_FORM",
		"PLAYER_SPECIALIZATION_CHANGED", "ACTIVE_PLAYER_SPECIALIZATION_CHANGED",
	}) do
		Compat.RegisterEvent(KittyCoreFrame, Event)
	end

end

-- Handles timer updates.  Called once per video frame.
function KittyOnUpdate(self, Elapsed)
	KittyTimerCountdown = KittyTimerCountdown - Elapsed
	if KittyTimerCountdown <= 0 then
		-- Was there a sound on the timer?  If not, then the timer can now be shut off.
		if KittySoundOnTimer == nil then
			KittyStopTimer()
			return
		end
		-- Play this sound effect.
		KittyPlayOneSound(KittySoundOnTimer)
		-- Then, queue the next sound if there is one, or queue the "sounds are done" timer.
		KittyTimerCountdown = KittyTimerCountdown + KittyGetSoundDelay()
		if KittyRequeuesOnTimer > 0 then
			KittySoundOnTimer = KittySoundOnTimer + 1
			KittyRequeuesOnTimer = KittyRequeuesOnTimer - 1
		else
			KittySoundOnTimer = nil
		end
	end
end

------------------------------------------------------------
-- Hear Kitty methods
------------------------------------------------------------

local function SetOption(Key, Value)
	if KittyOptions[Key] == Value then return end
	KittyOptions[Key] = Value
	if addon.SettingsChanged then addon.SettingsChanged(Key) end
end

-- Resets Hear Kitty's known options to their defaults.
function KittyResetOptions()
	if type(KittyOptions) ~= "table" then KittyOptions = {} end
	for key, value in pairs(defaultOptions) do
		SetOption(key, value)
	end
end

-- Adds default values for any Hear Kitty options that are missing.  This can happen after an upgrade.
function KittyFillMissingOptions()
	if type(KittyOptions) ~= "table" then KittyOptions = {} end
	for key, default in pairs(defaultOptions) do
		if type(KittyOptions[key]) ~= type(default) then KittyOptions[key] = default end
	end
	if KittyOptions.SoundPack == "" then KittyOptions.SoundPack = defaultOptions.SoundPack end
	if not soundChannels[KittyOptions.Channel] then KittyOptions.Channel = defaultOptions.Channel end
end

-- Starts the timer counting down from a specified duration.
function KittyStartTimer(Duration)
	KittyQueueActive = true
	KittyTimerCountdown = Duration
	KittyCoreFrame:SetScript("OnUpdate", KittyOnUpdate)
end

-- Immediately stops the timer from firing.  Does not clear any other state information.
function KittyStopTimer()
	KittyQueueActive = false
	KittyTimerCountdown = nil
	KittySoundOnTimer = nil
	KittyCoreFrame:SetScript("OnUpdate", nil)
end

-- Processes a Hear Kitty slash command.
function KittyCommand(Command)
	local Lower = strlower(Command)
	if Lower == "" or Lower == nil then
		KittyUI_Show()
	elseif Lower == KittyLocal.EnabledCommand then
		KittyEnable(true)
		KittySayIfOn()
	elseif Lower == KittyLocal.DisabledCommand then
		KittyEnable(false)
		KittySayIfOn()
	else
		KittyUsage()
	end
end

-- Enables or disables Hear Kitty sound effects.
function KittyEnable(Enabled)
	VgerCore.Assert(Enabled == true or Enabled == false, "New value should be true or false.")
	SetOption("Enabled", Enabled)
	KittyStopTimer()
end

-- Sets the channel that Hear Kitty sound effects play through.
function KittySetSoundChannel(Channel)
	if not soundChannels[Channel] then return end
	SetOption("Channel", Channel)
end

-- Prints a message stating whether or not Hear Kitty is enabled.
function KittySayIfOn()
	if KittyOptions.Enabled then
		VgerCore.Message(VgerCore.Color.Blue .. KittyLocal.EnabledMessage)
	else
		VgerCore.Message(VgerCore.Color.Blue .. KittyLocal.DisabledMessage)
	end
end

-- Enables or disables double crit sounds.
function KittyEnableDoubleCrits(Double)
	VgerCore.Assert(Double == true or Double == false, "New value should be true or false.")
	SetOption("DoubleCrits", Double)
end

-- Enables or disables "only play 5" mode.
function KittyEnableOnlyPlay5(OnlyPlay5)
	VgerCore.Assert(OnlyPlay5 == true or OnlyPlay5 == false, "New value should be true or false.")
	SetOption("OnlyPlay5", OnlyPlay5)
end

-- Plays the appropriate sound effect for when the number of combo points changes.
-- This method does not check if sounds are currently enabled.
function KittyComboSound(ComboPoints)
	if KittyDebug then VgerCore.Message("KITTYCOMBOSOUND(" .. ComboPoints .. ") out of " .. KittyCurrentMaxStacks .. " and last sound " .. KittyLastSoundPlayed) end
	if ComboPoints < 0 then ComboPoints = 0 elseif ComboPoints > KittyCurrentMaxStacks then ComboPoints = KittyCurrentMaxStacks end
	-- Don't replay the same sound we played last.
	if ComboPoints == KittyLastSoundPlayed then
		if KittyDebug then VgerCore.Message("Bailing out because we just played sound #" .. ComboPoints) end
		return
	end

	-- Ignore the very first buff event that happens within 30 seconds, so we don't play a bunch of sounds right when logging in if you happen to have a bunch of Lightning
	-- Shield stacks saved up, for example.
	if KittyIsFirstBuffChange then
		KittyIsFirstBuffChange = nil
		if GetTime() < (KittyLoadTime + 30) then
			KittyLastSoundPlayed = ComboPoints
			if KittyDebug then VgerCore.Message("Bailing out because we just started") end
			return
		end
	end

	-- If they have the double crits option disabled, this is all very easy.  Never queue.
	-- (Enabling "only play 5" forces double crits off.)
	if KittyOptions.DoubleCrits == false or KittyOptions.OnlyPlay5 then
		if (not KittyOptions.OnlyPlay5) or ComboPoints == 0 or ComboPoints == KittyCurrentMaxStacks then
			KittyPlayOneSound(ComboPoints)
		end
		KittyLastSoundPlayed = ComboPoints
		if KittyDebug then VgerCore.Message("Bailing out due to options") end
		return
	end

	-- What we do next depends on whether we've increased or decreased combo points.
	if ComboPoints < KittyLastSoundPlayed then
		-- If the number of combo points has decreased, then they must have spent some.  Play the zero
		-- sound effect.  Then, if they have more than zero, they must have also gained some, so queue
		-- additional sounds.
		KittyStopTimer()
		if KittyThisResourceDecays then
			-- Special case for Holy Power and Chi (resources that decay over time)
			if ComboPoints > 0 and KittyLastSoundPlayed - ComboPoints == 1 and not InCombatLockdown() then
				-- They lost one of the resource since last time and aren't in combat, so the resource probably just decayed.
				-- Don't play a sound.

				-- REVIEW: This still isn't perfect for combo points; it's possible to, for example, have 4 combo points, then
				-- deselect your target, and then have 2 by the time a new target is selected.  UNIT_COMBO_POINTS doesn't
				-- fire between the 4 and 2, so it appears that the combo points were spent and 2 more were generated.
				-- Maybe I need to save the unit ID of the target to catch that case.  Needs more investigation.  (As of 6.0)
				if KittyDebug then VgerCore.Message("Staying quiet because points decayed to " .. ComboPoints) end
			else
				-- They lost more than one of the resource since last time, OR they are now completely
				-- out of their resource, so play the sound.
				if KittyDebug then VgerCore.Message("Playing single sound " .. ComboPoints) end
				KittyPlayOneSound(ComboPoints)
			end
		else
			if KittyDebug then VgerCore.Message("Playing a range from 0 to " .. ComboPoints) end
			KittyPlaySoundRange(0, ComboPoints, KittyGetSoundDelay(true))
		end
	elseif ComboPoints > KittyLastSoundPlayed then
		-- If the number of combo points increased, play the new range of sounds.  If one's already queued,
		-- we'll just queue more instead of playing anything immediately.
		if KittyDebug then VgerCore.Message("Playing a range from " .. (KittyLastSoundPlayed + 1) .. " to " .. ComboPoints) end
		KittyPlaySoundRange(KittyLastSoundPlayed + 1, ComboPoints)
	else
		if KittyDebug then VgerCore.Message("Didn't play anything because new combo points were last sound played") end
	end

	-- Remember the last number played from this function so we can play the correct sounds next time.
	KittyLastSoundPlayed = ComboPoints
end

-- Plays a range of sounds, queueing as necessary.  Optionally specifies the duration for the first sound queue;
-- subsequent sounds will use the standard duration.
function KittyPlaySoundRange(Start, End, FirstDuration)
	VgerCore.Assert(Start <= End, "Start should be less than or equal to End.")
	if Start > End then return end

	-- If there are other sounds waiting in the queue, just add to the queue and don't play anything immediately.
	if KittyQueueActive then
		if KittySoundOnTimer then
			-- There are other actual sounds waiting in the queue.
			KittyRequeuesOnTimer = End - KittySoundOnTimer
		else
			-- There are no sounds waiting in the queue, but we just finished playing the last one.
			KittySoundOnTimer = Start
			KittyRequeuesOnTimer = End - Start - 1
		end
		return
	end

	-- Play the starting sound.
	KittyPlayOneSound(Start)

	-- Finally, queue other sounds as necessary.
	if Start == End then
		-- We don't need to queue other sounds, but we do need to put "nothing" on the queue so that the next sound
		-- played still has to wait its turn.
		KittySoundOnTimer = nil
		KittyRequeuesOnTimer = 0
	else
		KittySoundOnTimer = Start + 1
		KittyRequeuesOnTimer = End - Start - 1
	end
	if FirstDuration == nil then FirstDuration = KittyGetSoundDelay() end
	KittyStartTimer(FirstDuration)
end

-- Immediately plays one combo point sound effect.  (Contrast with KittyComboSound.)
-- Pass in EvenIfOff to play the sound effect even if sounds are disabled.
function KittyPlayOneSound(ComboPoints, EvenIfOff)
	VgerCore.Assert(KittyCurrentMaxStacks, "KittyCurrentMaxStacks should be set.")

	if (not EvenIfOff) and not KittyOptions.Enabled then return end

	-- Look in the current sound pack for the appropriate sound to play. If it's not present, see if it's something
	-- we can guess a decent sound for. If THAT'S not present, just use the sound from the default sound pack.
	local SoundKey = "Combo" .. KittyCurrentMaxStacks .. "StackSound" .. ComboPoints
	local Filename = KittyCurrentSoundPack()[SoundKey]
	if not Filename then
		-- This sound pack doesn't have a sound defined for this situation. See if we can pick a decent one from the
		-- basic set of 5-point sounds.
		local AltSoundKey
		if KittyCurrentMaxStacks == 3 then
			if ComboPoints == 0 then
				AltSoundKey = "Combo5StackSound0"
			else
				AltSoundKey = "Combo5StackSound" .. (ComboPoints + 2)
			end
		elseif KittyCurrentMaxStacks == 4 then
			if ComboPoints < 3 then
				AltSoundKey = "Combo5StackSound" .. ComboPoints
			else
				AltSoundKey = "Combo5StackSound" .. (ComboPoints + 1)
			end
		elseif KittyCurrentMaxStacks == 6 then
			if ComboPoints == 0 then
				AltSoundKey = "Combo5StackSound0"
			elseif ComboPoints == 1 then
				AltSoundKey = "Combo5StackSound2"
			else
				AltSoundKey = "Combo5StackSound" .. (ComboPoints - 1)
			end
		elseif KittyCurrentMaxStacks == 7 then
			if ComboPoints < 3 then
				AltSoundKey = "Combo5StackSound" .. ComboPoints
			else
				AltSoundKey = "Combo5StackSound" .. (ComboPoints - 2)
			end
		end
		if AltSoundKey then
			if KittyDebug then VgerCore.Message("[" .. ComboPoints .. "/" .. KittyCurrentMaxStacks .. "]  No sound defined to trying alternate:") end
			Filename = KittyCurrentSoundPack()[AltSoundKey]
		end
	end
	if not Filename then Filename = KittyDefaultSoundPack[SoundKey] end
	if not Filename then
		VgerCore.Fail("Hear Kitty has no sound defined for " .. tostring(ComboPoints) .. "/" .. tostring(KittyCurrentMaxStacks) .. ".  Did an ability change?")
		Filename = "Combo5StackSound1"
	end
	if KittyDebug then VgerCore.Message("[" .. ComboPoints .. "/" .. KittyCurrentMaxStacks .. "]  "  .. Filename) end
	PlaySoundFile(Filename, KittyOptions.Channel)
end

-- Returns the currently selected sound pack if available, or the default one if the selected one
-- isn't installed.
function KittyCurrentSoundPack()
	return KittySoundPacks[KittyOptions.SoundPack] or KittyDefaultSoundPack
end

-- Gets the length of the sounds in the current sound pack.  If Long is true, returns the special length
-- of the "0" sound effect.
function KittyGetSoundDelay(Long)
	local SoundPack = KittyCurrentSoundPack()
	if Long then
		return SoundPack.LongSoundDelay or KittyDefaultSoundPack.LongSoundDelay
	else
		return SoundPack.SoundDelay or KittyDefaultSoundPack.SoundDelay
	end
end

-- Displays Hear Kitty usage information.
function KittyUsage()
	VgerCore.Message(" ")
	VgerCore.MultilineMessage(KittyLocal.Usage, VgerCore.Color.Blue)
	VgerCore.Message(" ")
end

------------------------------------------------------------
-- Hear Kitty sound packs
------------------------------------------------------------

-- Registers a new Hear Kitty sound pack for use.
function KittyRegisterSoundPack(Name, Options)
	if not Name or not Options then
		VgerCore.Fail("Usage: KittyRegisterSoundPack(\"Name\", { LocalizedName = \"Localized name\", ... })")
		return
	end
	if KittySoundPacks[Name] then
		VgerCore.Fail("Couldn't install this Hear Kitty sound pack because another one with the name \"" .. Name .. "\" has already been registered.")
		return
	end

	Options.Name = Name
	KittySoundPacks[Name] = Options
end

-- Selects a new sound pack based on its internal name.  (Register it first with KittyRegisterSoundPack.)
function KittySelectSoundPack(Name)
	if not KittySoundPacks[Name] then
		VgerCore.Fail("Usage: KittySelectSoundPack(\"Name\").  Name is the internal name of the sound pack, not the localized name.")
		return
	end

	addon.SetSoundPackPreference(Name)
end

function addon.SetSoundPackPreference(Name)
	SetOption("SoundPack", Name)
end

-- Returns the internal name of the currently selected sound pack.
function KittyGetSelectedSoundPackName()
	VgerCore.Assert(KittyOptions.SoundPack, "KittyGetSelectedSoundPackName shouldn't be called before Hear Kitty finishes initializing.")
	if KittySoundPacks[KittyOptions.SoundPack] then
		return KittyOptions.SoundPack
	else
		-- If the currently selected sound pack isn't actually installed anymore, return the name
		-- of the default sound pack instead.
		return KittyDefaultSoundPackInternalName
	end
end

-- Returns the credits information for the currently selected sound pack.
function KittyGetSelectedSoundPackCredits()
	local SoundPack = KittyCurrentSoundPack()
	return SoundPack.Credits
end

-- Returns the live table of sound pack information.  Don't change it or Hear Kitty will scratch your eyes out!
function KittyGetSoundPacks()
	local TableCopy = { }

	local Name, Options
	for Name, Options in pairs(KittySoundPacks) do
		tinsert(TableCopy, Options)
	end
	sort(TableCopy, KittyLocalizedNameComparer)

	return TableCopy
end

-- Function used to sort a table of tables alphabetically by the inner tables' LocalizedName property values.
function KittyLocalizedNameComparer(a, b)
	return strlower(a.LocalizedName) < strlower(b.LocalizedName)
end

------------------------------------------------------------

-- Core frame setup
if not KittyCoreFrame then
	KittyCoreFrame = CreateFrame("Frame", "KittyCoreFrame")
end

KittyCoreFrame:SetScript("OnEvent", KittyOnEvent)

KittyCoreFrame:RegisterEvent("ADDON_LOADED")

-- Register the default sound pack
KittyRegisterSoundPack(KittyDefaultSoundPackInternalName, KittyDefaultSoundPack)
