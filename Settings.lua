local addonName, GHP = ...

if UnitClass and select(3, UnitClass("player")) ~= 3 then
    return
end


local defaults = {
    worldMapPins = 1, -- Default to "All Pets Pins"
    stableMasterPins = true,
    tooltips = true,
    minimapPins = true,
    position = nil,
    minimap = { hide = false }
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
    local name = "Show Stable Master Pins"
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

    local tooltip = "Enable or disable showing stable master pins on the world map and minimap"
    setting:SetValueChangedCallback(function(setting, value)
        GHP.OnStableMasterPinsSettingChanged(setting, value)
    end)
    Settings.CreateCheckbox(category, setting, tooltip)
end

do
    local name = "Show Pet Pins on World Map"
    local variable = "GHP_WorldMapPins"
    local variableKey = "worldMapPins"
    local defaultValue = 1

    local tooltip = "Enable or disable showing tameable pet locations on the world map."

    local function GetOptions()
        local container = Settings.CreateControlTextContainer()
        container:Add(1, "All Pet Pins")
        container:Add(2, "Rare Pet Pins")
        container:Add(3, "Elite Pet Pins")
        container:Add(5, "Rare and Elite Pet Pins")
        container:Add(4, "Disable Pet Pins")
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
    local name = "Show Pet Pins on Minimap"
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

    local tooltip = "Enable or disable showing nearby tameable pets on the minimap"
    setting:SetValueChangedCallback(function(setting, value)
        GHP.OnMinimapPinsSettingChanged(setting, value)
    end)
    Settings.CreateCheckbox(category, setting, tooltip)
    
end

-- Register the category
Settings.RegisterAddOnCategory(category)
