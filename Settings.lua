local addonName, GHP = ...

if UnitClass and select(3, UnitClass("player")) ~= 3 then
    return
end

local L = LibStub("AceLocale-3.0"):GetLocale("GiuiceHunterPets")

local defaults = {
    worldMapPins = 1, -- Default to "All Pets Pins"
    stableMasterPins = true,
    tooltips = true,
    minimapPins = true,
    position = nil,
    minimap = { hide = false },
    searchMode = "name", -- Stable window search mode: "name", "family" or "level"
    finderClass = "rareelite", -- Pet finder classification filter: "all", "rare", "elite" or "rareelite"
    nameLanguage = "auto", -- Database names (pet, family, zone): "auto", "enUS" or "zhCN"
}

-- Fill keys missing from GHP_SavedVars (new install or a table saved by an older version)
local function ApplySavedVarDefaults()
    GHP_SavedVars = GHP_SavedVars or {}
    for key, value in pairs(defaults) do
        if GHP_SavedVars[key] == nil then
            GHP_SavedVars[key] = type(value) == "table" and CopyTable(value) or value
        end
    end
end

ApplySavedVarDefaults()

-- SavedVariables are loaded after all addon files run, replacing the table above,
-- so apply defaults again once they are available. This file loads before the
-- other files, so this handler is registered before their ADDON_LOADED handlers.
local savedVarsFrame = CreateFrame("Frame")
savedVarsFrame:RegisterEvent("ADDON_LOADED")
savedVarsFrame:SetScript("OnEvent", function(self, event, loadedAddonName)
    if loadedAddonName == addonName then
        self:UnregisterEvent("ADDON_LOADED")
        ApplySavedVarDefaults()
    end
end)

-- Create settings category
local category = Settings.RegisterVerticalLayoutCategory("Giuice Hunter Pets")
GHP.category_id = category:GetID()


do
    local name = L["SETTING_STABLE_MASTER_PINS"]
    local variable = "GHP_StableMasterPins"
    local defaultValue = true

    local function GetValue()
        if GHP_SavedVars.stableMasterPins == nil then
            return defaultValue
        end

        return GHP_SavedVars.stableMasterPins
    end

    local function SetValue(value)
        GHP_SavedVars.stableMasterPins = value
    end

    local setting = Settings.RegisterProxySetting(category,
        variable,
        type(defaultValue),
        name,
        defaultValue,
        GetValue,
        SetValue
    )

    local tooltip = L["SETTING_STABLE_MASTER_PINS_TOOLTIP"]
    setting:SetValueChangedCallback(function(setting, value)
        GHP.OnStableMasterPinsSettingChanged(setting, value)
    end)
    Settings.CreateCheckbox(category, setting, tooltip)
end

do
    local name = L["SETTING_WORLD_MAP_PINS"]
    local variable = "GHP_WorldMapPins"
    local variableKey = "worldMapPins"
    local defaultValue = 1

    local tooltip = L["SETTING_WORLD_MAP_PINS_TOOLTIP"]

    local function GetOptions()
        local container = Settings.CreateControlTextContainer()
        container:Add(1, L["SETTING_PINS_ALL"])
        container:Add(2, L["SETTING_PINS_RARE"])
        container:Add(3, L["SETTING_PINS_ELITE"])
        container:Add(5, L["SETTING_PINS_RARE_AND_ELITE"])
        container:Add(4, L["SETTING_PINS_DISABLED"])
        return container:GetData()
    end

    local function GetValue()
        return GHP_SavedVars.worldMapPins or defaultValue
    end

    local function SetValue(value)
        GHP_SavedVars.worldMapPins = value
    end

    local setting = Settings.RegisterProxySetting(category,
        variable,
        type(defaultValue),
        name,
        defaultValue,
        GetValue,
        SetValue
    )

    Settings.CreateDropdown(category, setting, GetOptions, tooltip)
    
    setting:SetValueChangedCallback(function(setting, value)
        GHP.OnWorldMapPinsSettingChanged(setting, value)
    end)
end



do
    -- Minimap Pins checkbox
    local name = L["SETTING_MINIMAP_PINS"]
    local variable = "GHP_MinimapPins"
    local variableKey = "minimapPins"
    local variableTbl = GHP_SavedVars -- Pass the table here
    local defaultValue = true

    local function GetValue()
        if GHP_SavedVars.minimapPins == nil then
            return defaultValue
        end

        return GHP_SavedVars.minimapPins
    end

    local function SetValue(value)
        GHP_SavedVars.minimapPins = value
    end

    local setting = Settings.RegisterProxySetting(category,
        variable,
        type(defaultValue),
        name,
        defaultValue,
        GetValue,
        SetValue
    )

    -- local setting = Settings.RegisterAddOnSetting(category,
    --     variableKey,    -- Key in the saved variables table
    --     variable,       -- Variable name 
    --     variableTbl,    -- Table to store the setting
    --     type(defaultValue), -- Type
    --     name,           -- Display name
    --     defaultValue)   -- Default value

    local tooltip = L["SETTING_MINIMAP_PINS_TOOLTIP"]
    setting:SetValueChangedCallback(function(setting, value)
        GHP.OnMinimapPinsSettingChanged(setting, value)
    end)
    Settings.CreateCheckbox(category, setting, tooltip)

end

do
    -- Unit tooltip lines checkbox; the tooltip handler reads GHP_SavedVars.tooltips each time
    local name = L["SETTING_UNIT_TOOLTIPS"]
    local variable = "GHP_UnitTooltips"
    local defaultValue = true

    local function GetValue()
        -- Only false turns the lines off (a missing or non-boolean value from an older version counts as on)
        return GHP_SavedVars.tooltips ~= false
    end

    local function SetValue(value)
        GHP_SavedVars.tooltips = value
    end

    local setting = Settings.RegisterProxySetting(category,
        variable,
        type(defaultValue),
        name,
        defaultValue,
        GetValue,
        SetValue
    )

    local tooltip = L["SETTING_UNIT_TOOLTIPS_TOOLTIP"]
    Settings.CreateCheckbox(category, setting, tooltip)
end

do
    -- Database name language dropdown: English data names or generated Chinese names; "auto" follows the client.
    local name = L["SETTING_NAME_LANGUAGE"]
    local variable = "GHP_NameLanguage"
    local defaultValue = "auto"
    local tooltip = L["SETTING_NAME_LANGUAGE_TOOLTIP"]

    local function GetOptions()
        local container = Settings.CreateControlTextContainer()
        container:Add("auto", L["SETTING_NAME_LANGUAGE_AUTO"])
        container:Add("bilingual", L["SETTING_NAME_LANGUAGE_BILINGUAL"])
        container:Add("bilingualPtBR", L["SETTING_NAME_LANGUAGE_BILINGUAL_PTBR"])
        container:Add("enUS", L["SETTING_NAME_LANGUAGE_ENGLISH"])
        container:Add("zhCN", L["SETTING_NAME_LANGUAGE_CHINESE"])
        container:Add("ptBR", L["SETTING_NAME_LANGUAGE_PORTUGUESE"])
        return container:GetData()
    end

    local function GetValue()
        local value = GHP_SavedVars.nameLanguage
        if value == "auto" or value == "bilingual" or value == "bilingualPtBR"
            or value == "enUS" or value == "zhCN" or value == "ptBR" then
            return value
        end
        return defaultValue
    end

    local function SetValue(value)
        GHP_SavedVars.nameLanguage = value
    end

    local setting = Settings.RegisterProxySetting(category,
        variable,
        type(defaultValue),
        name,
        defaultValue,
        GetValue,
        SetValue
    )

    Settings.CreateDropdown(category, setting, GetOptions, tooltip)
    setting:SetValueChangedCallback(function(setting, value)
        if GHP.OnNameLanguageSettingChanged then
            GHP.OnNameLanguageSettingChanged(setting, value)
        end
    end)
end

-- Register the category
Settings.RegisterAddOnCategory(category)
