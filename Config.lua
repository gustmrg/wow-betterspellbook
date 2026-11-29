local addonName, ns = ...

-- Options > AddOns > BetterSpellbook, built with the native Settings API.
local Config = {}
ns.Config = Config

local function AddCheckbox(category, key, label, tooltip, onChange)
    local setting = Settings.RegisterAddOnSetting(category, addonName .. "_" .. key, key, ns.db,
        Settings.VarType.Boolean, label, ns.DEFAULTS[key])
    setting:SetValueChangedCallback(onChange)
    Settings.CreateCheckbox(category, setting, tooltip)
end

local function AddScaleSlider(category)
    local setting = Settings.RegisterAddOnSetting(category, addonName .. "_scale", "scale", ns.db,
        Settings.VarType.Number, "Scale", ns.DEFAULTS.scale)
    setting:SetValueChangedCallback(function()
        ns.Book:ApplySettings()
    end)
    local options = Settings.CreateSliderOptions(0.5, 1.5, 0.05)
    options:SetLabelFormatter(MinimalSliderWithSteppersMixin.Label.Right, function(value)
        return ("%.2f"):format(value)
    end)
    Settings.CreateSlider(category, setting, options, "Size of the spellbook window.")
end

-- Registered after the SavedVariables load: RegisterAddOnSetting writes the default into ns.db.
ns.RegisterEvent("ADDON_LOADED", function(_, loadedName)
    if loadedName ~= addonName then
        return
    end
    local category, layout = Settings.RegisterVerticalLayoutCategory("BetterSpellbook")

    -- The book opens above this panel (same strata, raised on show). The panel isn't closed from
    -- here: driving Blizzard's settings panel from addon code risks tainting it.
    local addSearchTags = true
    layout:AddInitializer(CreateSettingsButtonInitializer("Spellbook", "Open", function()
        ns.Book:Open()
    end, "Opens BetterSpellbook.", addSearchTags))

    AddCheckbox(category, "replaceKey", "Open with the spellbook key",
        "The key bound to Blizzard's spellbook opens BetterSpellbook instead.",
        function()
            ns.Keybinding:Apply()
        end)
    AddScaleSlider(category)
    AddCheckbox(category, "highlightUnbound", "Highlight spells missing from action bars",
        "Active spells that aren't on any action bar glow, as in the retail spellbook.",
        function()
            ns.Book:Refresh(true)
        end)
    if WT_API then
        AddCheckbox(category, "showTrainer", "Show What's Training tab",
            "Adds a tab with the spells What's Training lists as left to learn at your trainer.",
            function()
                ns.Book:Refresh(true)
            end)
    end

    Settings.RegisterAddOnCategory(category)
    Config.category = category
end)

function Config:Open()
    if InCombatLockdown() then
        UIErrorsFrame:AddMessage(ERR_NOT_IN_COMBAT, 1, 0.1, 0.1)
        return
    end
    Settings.OpenToCategory(self.category:GetID())
end
