-- Hear Kitty by Vger-Azjol-Nerub
-- See Readme.htm for more information.

------------------------------------------------------------

local addonName, addon = ...
local KittyUICancelOptions = nil

------------------------------------------------------------
-- Interface Options
------------------------------------------------------------

local HearKittyOptionsCategory
local LegacyCategoryRegistered
local RefreshSettings

function KittyUI_OnLoad()
	KittyUIFrame.name = "Hear Kitty"
	KittyUIFrame.ID = KittyUIFrame.name
	KittyUIFrame.default = KittyUI_OnDefaults
	KittyUIFrame.cancel = KittyUI_OnCancel
	KittyUIFrame.okay = function() KittyUICancelOptions = nil end
	KittyUIFrame.OnDefault = KittyUI_OnDefaults
	KittyUIFrame.OnRefresh = RefreshSettings
	addon.InitializeSettings()
end

function addon.InitializeSettings()
	if not addon.initialized or not KittyUIFrame then return false end
	if HearKittyOptionsCategory or LegacyCategoryRegistered then return true end

	local GetMetadata = C_AddOns and C_AddOns.GetAddOnMetadata or GetAddOnMetadata
	local Version = GetMetadata and GetMetadata(addonName, "Version")
	if Version and KittyUIFrame_AboutVersionLabel then
		KittyUIFrame_AboutVersionLabel:SetText(string.format(KittyUIFrame_AboutVersionLabel_Text, Version))
	end

	if Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory and Settings.OpenToCategory then
		HearKittyOptionsCategory = Settings.RegisterCanvasLayoutCategory(KittyUIFrame, KittyUIFrame.name)
		if HearKittyOptionsCategory then
			Settings.RegisterAddOnCategory(HearKittyOptionsCategory)
		end
	elseif InterfaceOptions_AddCategory and InterfaceOptionsFrame_OpenToCategory then
		InterfaceOptions_AddCategory(KittyUIFrame)
		LegacyCategoryRegistered = true
	end
	return HearKittyOptionsCategory ~= nil or LegacyCategoryRegistered == true
end

function KittyUI_Show()
	if not addon.InitializeSettings() then return end
	if HearKittyOptionsCategory and Settings and Settings.OpenToCategory then
		local categoryID = HearKittyOptionsCategory.GetID and HearKittyOptionsCategory:GetID()
		if type(categoryID) == "number" then Settings.OpenToCategory(categoryID) end
	elseif LegacyCategoryRegistered and InterfaceOptionsFrame_OpenToCategory then
		InterfaceOptionsFrame_OpenToCategory(KittyUIFrame)
	end
end

function RefreshSettings()
	if not addon.initialized then return end
	-- When the Hear Kitty Interface Options window is shown, update the state of controls based on current Hear Kitty options.
	KittyUIFrame_EnableSoundsCheck:SetChecked(KittyOptions.Enabled)
	UIDropDownMenu_SetWidth(KittyUIFrame_SoundPackDropDown, 140)
	UIDropDownMenu_Initialize(KittyUIFrame_SoundPackDropDown, KittyUIFrame_SoundPackDropDown_Initialize)
	UIDropDownMenu_SetSelectedValue(KittyUIFrame_SoundPackDropDown, KittyGetSelectedSoundPackName())
	KittyUIFrame_SoundPackCreditsLabel:SetText(KittyGetSelectedSoundPackCredits())
	KittyUIFrame_UseEffectsChannelCheck:SetChecked(KittyOptions.Channel == "SFX")
	KittyUIFrame_DoubleCritsCheck:SetChecked(KittyOptions.DoubleCrits)
	KittyUIFrame_OnlyPlay5Check:SetChecked(KittyOptions.OnlyPlay5)
	if KittyOptions.Enabled then
		KittyUIFrame_DisabledWarningLabel:Hide()
	else
		KittyUIFrame_DisabledWarningLabel:Show()
	end
	if KittyOptions.OnlyPlay5 then
		KittyUIFrame_DoubleCritsCheck:Disable()
	else
		KittyUIFrame_DoubleCritsCheck:Enable()
	end
end

function KittyUI_OnShow()
	if not addon.initialized then return end
	if LegacyCategoryRegistered and not KittyUICancelOptions then
		KittyUICancelOptions = {
			Enabled = KittyOptions.Enabled,
			DoubleCrits = KittyOptions.DoubleCrits,
			OnlyPlay5 = KittyOptions.OnlyPlay5,
			Channel = KittyOptions.Channel,
			SoundPack = KittyOptions.SoundPack,
		}
	end
	RefreshSettings()
end

function KittyUI_OnCancel()
	if KittyUICancelOptions then
		local snapshot = KittyUICancelOptions
		KittyUICancelOptions = nil
		KittyEnable(snapshot.Enabled)
		KittyEnableDoubleCrits(snapshot.DoubleCrits)
		KittyEnableOnlyPlay5(snapshot.OnlyPlay5)
		KittySetSoundChannel(snapshot.Channel)
		addon.SetSoundPackPreference(snapshot.SoundPack)
		RefreshSettings()
	end
end

function KittyUI_OnDefaults()
	if not addon.initialized then return end
	KittyResetOptions()
	RefreshSettings()
end

function KittyUIFrame_EnableSoundsCheck_OnClick()
	KittyEnable(KittyUIFrame_EnableSoundsCheck:GetChecked())
	if KittyOptions.Enabled then
		KittyUIFrame_DisabledWarningLabel:Hide()
	else
		KittyUIFrame_DisabledWarningLabel:Show()
	end
	-- Play a sound to illustrate the effects of this option.
	if KittyOptions.Enabled then
		KittyStopTimer()
		KittyCurrentMaxStacks = 5
		if KittyOptions.OnlyPlay5 then
			KittyPlayOneSound(5, true)
		else
			KittyPlayOneSound(0, true)
		end
	end
end

function KittyUIFrame_SoundPackDropDown_Initialize()
	local Options, _
	for _, Options in pairs(KittyGetSoundPacks()) do
		UIDropDownMenu_AddButton({
			func = KittyUIFrame_SoundPackDropDown_ItemClicked,
			value = Options.Name,
			text = Options.LocalizedName,
		})
	end
end

function KittyUIFrame_SoundPackDropDown_ItemClicked(self)
	KittySelectSoundPack(self.value)
	UIDropDownMenu_SetSelectedValue(KittyUIFrame_SoundPackDropDown, self.value)
	KittyUIFrame_SoundPackCreditsLabel:SetText(KittyGetSelectedSoundPackCredits())
	-- Play sounds to help them pick the right one.
	KittyStopTimer()
	KittyCurrentMaxStacks = 5
	KittyPlaySoundRange(1, 5)
end

function KittyUIFrame_UseEffectsChannelCheck_OnClick()
	if KittyUIFrame_UseEffectsChannelCheck:GetChecked() then
		KittySetSoundChannel("SFX")
	else
		KittySetSoundChannel("Master")
	end
	-- Play a sound to illustrate the effects of this option.
	if KittyOptions.Enabled then
		KittyStopTimer()
		KittyCurrentMaxStacks = 5
		if KittyOptions.OnlyPlay5 then
			KittyPlayOneSound(5)
		else
			KittyPlayOneSound(0)
		end
	end
end

function KittyUIFrame_DoubleCritsCheck_OnClick()
	KittyEnableDoubleCrits(KittyUIFrame_DoubleCritsCheck:GetChecked())
	-- Play a sound to illustrate the effects of this option.
	if KittyOptions.Enabled then
		KittyStopTimer()
		KittyCurrentMaxStacks = 5
		if KittyOptions.DoubleCrits then
			KittyPlaySoundRange(1, 2)
		else
			KittyPlayOneSound(2)
		end
	end
end

function KittyUIFrame_OnlyPlay5Check_OnClick()
	KittyEnableOnlyPlay5(KittyUIFrame_OnlyPlay5Check:GetChecked())
	if KittyOptions.OnlyPlay5 then
		KittyUIFrame_DoubleCritsCheck:Disable()
	else
		KittyUIFrame_DoubleCritsCheck:Enable()
	end
	-- Play a sound to illustrate the effects of this option.
	if KittyOptions.Enabled then
		KittyStopTimer()
		KittyCurrentMaxStacks = 5
		if KittyOptions.OnlyPlay5 then
			KittyPlayOneSound(5)
		else
			KittyPlaySoundRange(1, 5)
		end
	end
end

------------------------------------------------------------
-- Other Hear Kitty UI methods
------------------------------------------------------------

-- Shows a tooltip for a given control if available.
-- The tooltip used will be the string with the name of the control plus "_Tooltip" on the end.
-- The title of the tooltip will be the text on a control with the same name plus "_Label" on the
-- end if available, or otherwise the actual text on the control if there is any.  If the tooltip text
-- OR title is missing, no tooltip is displayed.
function KittyUI_TooltipOn(this)
	local TooltipText = getglobal(this:GetName() .. "_Tooltip")
	if TooltipText then
		local Label
		local FontString = getglobal(this:GetName() .. "_Label")
		if FontString then
			Label = FontString:GetText()
		elseif this.GetText and this:GetText() then
			Label = this:GetText()
		end
		if Label then
			GameTooltip:ClearLines()
			GameTooltip:SetOwner(this, "ANCHOR_BOTTOMRIGHT")
			GameTooltip:AddLine(Label, 1, 1, 1, 1)
			GameTooltip:AddLine(TooltipText, nil, nil, nil, 1, 1)
			GameTooltip:Show()
		end
	end
end

-- Hides the game tooltip.
function KittyUI_TooltipOff()
	GameTooltip:Hide()
end
