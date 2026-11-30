local newWorld = dofile("tests/fixture.lua")
local Passed = 0

local function test(Name, Check)
	local Success, Detail = xpcall(Check, debug.traceback)
	if not Success then error(Name .. "\n" .. Detail, 0) end
	Passed = Passed + 1
	print("PASS " .. Name)
end

local function notes(World, Expected)
	assert(table.concat(World.Notes, ",") == Expected, "heard " .. table.concat(World.Notes, ","))
end

local function ready(Flavor, Options, Mode)
	local World = newWorld(Flavor, Options, Mode)
	World:Load()
	World:Enter()
	return World
end

test("Lua 5.1 event and playback fixture", function()
	local World = newWorld("retail")
	assert(World.Events.ADDON_LOADED == 1 and not World.Events.UNIT_POWER_UPDATE)
	World:Load()
	World:Enter()
	assert(World.Events.UNIT_POWER_UPDATE == 1)
	World:Power(1)
	assert(World.Notes[1] == "1.ogg:Master")
	World:Advance(1)
	assert(not World.Scripts.OnUpdate)
end)

test("bootstrap, addon identity, and repeat notifications", function()
	local World = newWorld("retail")
	World.G.KittyUI_OnShow()
	World:Fire("ADDON_LOADED", "Unrelated")
	assert(not World.Addon.initialized and not World.G.SlashCmdList.HEARKITTY)
	World:Load()
	World:Dispatch("ADDON_LOADED", "HearKitty")
	assert(World.Addon.initialized and not World.Events.ADDON_LOADED)
	assert(World.Registrations == 1 and World.Events.PLAYER_ENTERING_WORLD == 1)
	World.G.SlashCmdList.HEARKITTY("")
	assert(World.Opened == 42)
	assert(World.G.KittyUIFrame_AboutVersionLabel.Text == "Version fixture-version")
end)

test("saved preferences and late sound-pack registration", function()
	local Corrupt = ready("retail", "malformed")
	assert(Corrupt.G.KittyOptions.Enabled and Corrupt.G.KittyOptions.Channel == "Master")
	local Options = { Enabled = false, DoubleCrits = false, Channel = "invalid", SoundPack = "Later", Extra = 12 }
	local World = ready("retail", Options)
	assert(Options.Enabled == false and Options.DoubleCrits == false)
	assert(Options.Channel == "Master" and Options.Extra == 12 and Options.SoundPack == "Later")
	assert(World.G.KittyGetSelectedSoundPackName() == "Default")
	World.G.KittyRegisterSoundPack("Later", { LocalizedName = "Later", Credits = "Author" })
	assert(World.G.KittyGetSelectedSoundPackName() == "Later")
	assert(World.G.KittyGetSelectedSoundPackCredits() == "Author")
end)

test("modern defaults and legacy cancellation", function()
	local Modern = ready("retail", { Enabled = false })
	Modern.G.KittyUIFrame:OnDefault()
	assert(Modern.G.KittyOptions.Enabled)
	local Legacy = ready("era", { Enabled = false, Channel = "Ambience", SoundPack = "Missing" }, "legacy")
	Legacy.G.KittyUI_Show()
	assert(Legacy.Opened == Legacy.G.KittyUIFrame)
	Legacy.G.KittyUI_OnShow()
	Legacy.G.KittyUI_OnDefaults()
	assert(Legacy.G.KittyOptions.Enabled and Legacy.G.KittyOptions.SoundPack == "Default")
	Legacy.G.KittyUI_OnCancel()
	assert(not Legacy.G.KittyOptions.Enabled and Legacy.G.KittyOptions.Channel == "Ambience")
	assert(Legacy.G.KittyOptions.SoundPack == "Missing" and Legacy.SelectedPack == "Default")
end)

test("missing or late settings and metadata APIs", function()
	local World = newWorld("retail", nil, "missing")
	World.G.C_AddOns = nil
	World:Load()
	World.G.KittyUI_Show()
	assert(not World.Opened and World.Events.SETTINGS_LOADED)
	World.G.GetAddOnMetadata = function(Name) assert(Name == "HearKitty"); return "legacy-version" end
	World.G.InterfaceOptions_AddCategory = function() World.Registrations = World.Registrations + 1 end
	World.G.InterfaceOptionsFrame_OpenToCategory = function(Panel) World.Opened = Panel end
	World:Fire("SETTINGS_LOADED")
	World.G.KittyUI_Show()
	assert(World.Registrations == 1 and World.Opened == World.G.KittyUIFrame and not World.Events.SETTINGS_LOADED)
	assert(World.G.KittyUIFrame_AboutVersionLabel.Text == "Version legacy-version")
end)

test("unknown client and missing tracker APIs", function()
	local Unknown = ready("unknown")
	assert(Unknown.G.KittyOptions.Enabled and not Unknown.Events.PLAYER_ENTERING_WORLD)
	Unknown.G.KittyUI_Show()
	assert(Unknown.Opened == 42)
	local World = newWorld("retail")
	World.G.Enum.PowerType.ComboPoints = nil
	World:Load()
	World:Enter()
	World:Power(1)
	assert(World.Reads == 0 and not World.Events.UNIT_POWER_UPDATE)
	local Count, Cap, Reason = World.Addon.Compat.ReadPower("ComboPoints")
	assert(not Count and not Cap and Reason == "unsupported")
end)

test("optional event absence and player power token filtering", function()
	local World = newWorld("era")
	World.InvalidEvents.COMBO_TARGET_CHANGED = true
	World:Load()
	World:Enter()
	assert(not World.Events.COMBO_TARGET_CHANGED)
	local Reads = World.TargetReads
	World:Fire("UNIT_POWER_FREQUENT", "party1", "COMBO_POINTS")
	World:Fire("UNIT_POWER_UPDATE", "player", "MANA")
	World:Fire("UNIT_POWER_UPDATE", World.Secret, World.Secret)
	World:Flush()
	assert(World.TargetReads == Reads)
	World.Class = "DRUID"
	World.Form = 0
	World:Fire("UPDATE_SHAPESHIFT_FORM")
	assert(not World.Events.UNIT_POWER_UPDATE)
end)

test("candidate combo reader scopes on all five flavors", function()
	for _, Flavor in ipairs({ "retail", "era", "anniversary", "forever", "mists" }) do
		local World = ready(Flavor)
		World:Power(1)
		notes(World, "1.ogg:Master")
		if Flavor == "retail" then
			assert(World.Reads > 0 and World.TargetReads == 0 and not World.Events.PLAYER_TARGET_CHANGED)
		else
			assert(World.TargetReads > 0 and World.Reads == 0 and World.Events.PLAYER_TARGET_CHANGED)
		end
	end
end)

test("Retail uses frequent power events and deduplicates regular updates", function()
	local World = ready("retail")
	assert(World.Events.UNIT_POWER_FREQUENT == 1 and World.Events.UNIT_POWER_UPDATE == 1)
	World.Count = 1
	World:Fire("UNIT_POWER_FREQUENT", "player", "COMBO_POINTS")
	World:Power(1)
	World:Advance(1)
	notes(World, "1.ogg:Master")
end)

test("Retail and Mists secondary trackers read the correct power enum", function()
	for _, Case in ipairs({
		{ "retail", "PALADIN", nil, "HOLY_POWER", 9 },
		{ "retail", "MONK", 269, "CHI", 12 },
		{ "retail", "WARLOCK", nil, "SOUL_SHARDS", 7 },
		{ "retail", "MAGE", 62, "ARCANE_CHARGES", 16 },
		{ "retail", "EVOKER", nil, "ESSENCE", 19 },
		{ "mists", "PALADIN", nil, "HOLY_POWER", 9 },
		{ "mists", "MONK", nil, "CHI", 12 },
		{ "mists", "WARLOCK", nil, "SOUL_SHARDS", 7 },
	}) do
		local World = newWorld(Case[1])
		World.Class, World.Spec = Case[2], Case[3]
		World:Load()
		World:Enter()
		local Reads = World.Reads
		World:Fire("UNIT_POWER_UPDATE", "player", "COMBO_POINTS")
		assert(World.Reads == Reads and World.TargetReads == 0)
		World:Power(1, Case[4])
		assert(World.LastCountPower == Case[5] and World.LastCapPower == Case[5], Case[4])
		notes(World, "1.ogg:Master")
	end
end)

test("Retail spec changes switch tracker eligibility without stale notes", function()
	local World = newWorld("retail")
	World.Class, World.Spec = "MAGE", 63
	World:Load()
	World:Enter()
	assert(not World.Events.UNIT_POWER_UPDATE)
	World.Spec, World.Count = 62, 1
	World:Fire("PLAYER_SPECIALIZATION_CHANGED", "player")
	World:Power(3, "ARCANE_CHARGES")
	notes(World, "2.ogg:Master")
	World.Spec = 64
	World:Fire("PLAYER_SPECIALIZATION_CHANGED", "player")
	assert(not World.Events.UNIT_POWER_UPDATE and not World.Scripts.OnUpdate)
	World:Advance(1)
	notes(World, "2.ogg:Master")
end)

test("Essence at zero clears queued cues and stays quiet", function()
	local World = newWorld("retail")
	World.Class = "EVOKER"
	World:Load()
	World:Enter()
	World:Power(2, "ESSENCE")
	World:Power(0, "ESSENCE")
	assert(not World.Scripts.OnUpdate)
	World:Advance(1)
	notes(World, "1.ogg:Master")
end)

test("secrets, invalid power, and readable zero", function()
	local World = ready("retail")
	local Compat = World.Addon.Compat
	local Count, Cap = Compat.ReadPower("ComboPoints")
	assert(Count == 0 and Cap == 5)
	for _, Sample in ipairs({
		{ World.Secret, 5, "restricted" }, { 1, World.Secret, "restricted" },
		{ World.Secret, World.Secret, "restricted" }, { 6, 5, "invalid" },
		{ -1, 5, "invalid" }, { 2, 0, "invalid" }, { 1.5, 5, "invalid" },
		{ 0, math.huge, "invalid" }, { 0, 0 / 0, "invalid" },
	}) do
		World.Count, World.Cap = Sample[1], Sample[2]
		local Value, Max, Reason = Compat.ReadPower("ComboPoints")
		assert(Value == nil and Max == nil and Reason == Sample[3])
	end
	World.Count, World.Cap, World.RestrictCap = 1, 5, true
	local Reads = World.Reads
	local Value, Max, Reason = Compat.ReadPower("ComboPoints")
	assert(Value == nil and Max == nil and Reason == "restricted" and World.Reads == Reads)
end)

test("pending cue drops on secret input and recovery seeds silently", function()
	local World = ready("retail")
	World.G.KittyDebug = true
	World:Power(2)
	World:Power(World.Secret)
	assert(not World.Scripts.OnUpdate)
	World:Power(4)
	World:Power(5)
	notes(World, "1.ogg:Master,5.ogg:Master")
	assert(#World.Messages > 0)
end)

test("delayed playback rechecks cap before emitting", function()
	local World = ready("retail")
	World:Power(3)
	World.Cap = World.Secret
	World:Advance(1)
	notes(World, "1.ogg:Master")
	assert(not World.Scripts.OnUpdate)
	World.Cap = 5
	World:Power(3)
	World:Power(4)
	notes(World, "1.ogg:Master,4.ogg:Master")
end)

test("same-frame target events coalesce and silently rebaseline", function()
	local World = ready("forever")
	World:Power(2)
	World.Count = 3
	World:Fire("UNIT_POWER_FREQUENT", "player", "COMBO_POINTS")
	World:Fire("PLAYER_TARGET_CHANGED")
	World:Fire("COMBO_TARGET_CHANGED")
	assert(#World.Deferred == 1 and not World.Scripts.OnUpdate)
	World:Flush()
	notes(World, "1.ogg:Master")
	World:Power(4)
	World.HasTarget = false
	World:Fire("PLAYER_TARGET_CHANGED")
	World:Flush()
	assert(not World.Scripts.OnUpdate)
	notes(World, "1.ogg:Master,4.ogg:Master")
end)

test("form, spec and cap events use the right baseline", function()
	local World = newWorld("retail")
	World.Class, World.Form = "DRUID", 1
	World:Load()
	World:Enter()
	World:Power(2)
	World.Form = 0
	World:Fire("UPDATE_SHAPESHIFT_FORM")
	assert(not World.Scripts.OnUpdate)
	World.Form, World.Count = 1, 3
	World:Fire("UPDATE_SHAPESHIFT_FORM")
	World:Power(4)
	World:Fire("PLAYER_SPECIALIZATION_CHANGED", "party1")
	assert(World.Scripts.OnUpdate)
	World.Cap = 6
	World:Fire("UNIT_MAXPOWER", "player", "COMBO_POINTS")
	assert(not World.Scripts.OnUpdate)
	World:Power(5)
	notes(World, "1.ogg:Master,4.ogg:Master,4.ogg:Master")
end)

test("PvP preparation mutes gameplay and recovery reseeds", function()
	local World = ready("retail")
	World.G.C_UnitAuras = { GetAuraDataByIndex = function() error("unexpected aura read") end }
	World:Power(2)
	World.MatchState = 2
	World:Fire("PVP_MATCH_STATE_CHANGED")
	assert(not World.Scripts.OnUpdate)
	World:Power(3)
	World.MatchState = 0
	World:Fire("PVP_MATCH_STATE_CHANGED")
	World:Power(4)
	notes(World, "1.ogg:Master,4.ogg:Master")
end)

test("rapid increments play inclusive endpoints and detach when idle", function()
	local World = ready("retail")
	World:Power(1)
	World:Power(3)
	World:Power(3)
	World:Advance(0.35)
	World:Advance(0.35)
	notes(World, "1.ogg:Master,2.ogg:Master,3.ogg:Master")
	World:Advance(0.35)
	assert(not World.Scripts.OnUpdate)
end)

test("decay, max-only, and full spend rules", function()
	local World = ready("retail", { DoubleCrits = false })
	World:Power(2)
	World.G.KittyEnableDoubleCrits(true)
	World:Power(1)
	World:Power(0)
	World.G.KittyEnableOnlyPlay5(true)
	World.Cap = 6
	World:Fire("UNIT_MAXPOWER", "player", "COMBO_POINTS")
	World:Power(5)
	World:Power(6)
	World:Power(0)
	notes(World, "2.ogg:Master,0.ogg:Master,5.ogg:Master,0.ogg:Master")
end)

test("previews use their own cap and sound-pack mapping", function()
	local World = ready("retail")
	World.G.KittyRegisterSoundPack("Custom", {
		LocalizedName = "Custom", Combo5StackSound5 = "preview.ogg", Combo6StackSound6 = "gameplay.ogg",
		Combo5StackSound2 = "mapped.ogg",
	})
	World.G.KittySelectSoundPack("Custom")
	World.G.KittySetSoundChannel("SFX")
	World.Cap, World.Count = 6, 5
	World:Fire("UNIT_MAXPOWER", "player", "COMBO_POINTS")
	World.Addon.PlayPreview(5, 5, 5)
	World:Power(6)
	World.Addon.PlayPreview(1, 1, 6)
	World.Addon.PlayPreview(8, 8, 8)
	notes(World, "preview.ogg:SFX,gameplay.ogg:SFX,mapped.ogg:SFX")
end)

test("disable and settings changes cancel stale queue entries", function()
	local World = ready("retail")
	World:Power(2)
	World.G.KittyEnable(false)
	World:Power(3)
	World:Advance(1)
	World.G.KittyEnable(true)
	World:Power(4)
	World:Power(5)
	World.G.KittySetSoundChannel("SFX")
	World:Advance(1)
	assert(not World.Scripts.OnUpdate)
	notes(World, "1.ogg:Master,4.ogg:Master")
end)

print(Passed .. " regression cases passed")
