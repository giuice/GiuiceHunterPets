package.path = "./?.lua;" .. package.path

-- Loads Settings.lua with a stubbed Settings API and checks saved-variable defaults (AC-026)
-- and the unit tooltip checkbox (AC-019 setting part).

local ADDON_NAME = "GiuiceHunterPets"
local GHP = {}

_G.LibStub = function(name)
    assert(name == "AceLocale-3.0", "unexpected LibStub library: " .. tostring(name))
    local locale
    return {
        NewLocale = function() locale = {} _G.__ghpLocale = locale return locale end,
        GetLocale = function() return _G.__ghpLocale end,
    }
end
dofile("locales/ghp-enUS.lua")

_G.UnitClass = function() return "Hunter", "HUNTER", 3 end
_G.CopyTable = function(source)
    local copy = {}
    for key, value in pairs(source) do
        copy[key] = type(value) == "table" and CopyTable(value) or value
    end
    return copy
end

local frames = {}
_G.CreateFrame = function()
    local frame = { scripts = {}, events = {} }
    function frame:RegisterEvent(event) self.events[event] = true end
    function frame:UnregisterEvent(event) self.events[event] = nil end
    function frame:SetScript(name, handler) self.scripts[name] = handler end
    table.insert(frames, frame)
    return frame
end

local proxySettings, checkboxes = {}, {}
_G.Settings = {
    RegisterVerticalLayoutCategory = function(name)
        return { name = name, GetID = function() return 42 end }
    end,
    RegisterProxySetting = function(_, variable, varType, name, defaultValue, getValue, setValue)
        local setting = { variable = variable, varType = varType, name = name, defaultValue = defaultValue,
                          GetValue = getValue, SetValue = setValue }
        function setting:SetValueChangedCallback(callback) self.callback = callback end
        proxySettings[variable] = setting
        return setting
    end,
    CreateCheckbox = function(_, setting, tooltip) table.insert(checkboxes, { setting = setting, tooltip = tooltip }) end,
    CreateDropdown = function() end,
    CreateControlTextContainer = function()
        return { Add = function() end, GetData = function() return {} end }
    end,
    RegisterAddOnCategory = function() end,
}

local failures = {}
local function fail(message) table.insert(failures, message) end
local function assertEqual(actual, expected, label)
    if actual ~= expected then
        fail(string.format("%s: expected %s, got %s", label, tostring(expected), tostring(actual)))
    end
end

_G.GHP_SavedVars = nil
assert(loadfile("Settings.lua"))(ADDON_NAME, GHP)

local savedVarsFrame
for _, frame in ipairs(frames) do
    if frame.events.ADDON_LOADED then savedVarsFrame = frame end
end
assert(savedVarsFrame, "Settings.lua must register ADDON_LOADED")

-- Simulates the client restoring a saved table, then firing ADDON_LOADED.
local function LoadSavedVars(saved)
    _G.GHP_SavedVars = saved
    savedVarsFrame.events.ADDON_LOADED = true
    savedVarsFrame.scripts.OnEvent(savedVarsFrame, "ADDON_LOADED", ADDON_NAME)
end

-- New install: every default, tooltip lines on.
assertEqual(GHP_SavedVars.tooltips, true, "new install tooltips default")
assertEqual(GHP_SavedVars.worldMapPins, 1, "new install worldMapPins default")
assertEqual(GHP_SavedVars.searchMode, "name", "new install searchMode default")
-- AC-003: the pet finder classification filter defaults to Rare and Elite.
assertEqual(GHP_SavedVars.finderClass, "rareelite", "new install finderClass default")
assertEqual(GHP_SavedVars.nameLanguage, "auto", "new install nameLanguage default")

-- AC-026: a table saved by 1.1 keeps its values; nothing is overwritten.
local position = { "CENTER", "UIParent", "CENTER", 120, -40 }
LoadSavedVars({
    worldMapPins = 5, minimapPins = false, stableMasterPins = false, tooltips = true,
    position = position, minimap = { hide = true, minimapPos = 200 },
})
assertEqual(GHP_SavedVars.worldMapPins, 5, "1.1 worldMapPins kept")
assertEqual(GHP_SavedVars.minimapPins, false, "1.1 minimapPins kept")
assertEqual(GHP_SavedVars.stableMasterPins, false, "1.1 stableMasterPins kept")
assertEqual(GHP_SavedVars.position, position, "1.1 position kept")
assertEqual(GHP_SavedVars.minimap.hide, true, "1.1 minimap hide kept")
assertEqual(GHP_SavedVars.minimap.minimapPos, 200, "1.1 minimap position kept")
assertEqual(GHP_SavedVars.tooltips, true, "1.1 tooltips kept")

-- An older table lacking keys gets the defaults for the missing ones only.
LoadSavedVars({ worldMapPins = 3 })
assertEqual(GHP_SavedVars.worldMapPins, 3, "old worldMapPins kept")
assertEqual(GHP_SavedVars.tooltips, true, "missing tooltips defaults to true")
assertEqual(GHP_SavedVars.minimapPins, true, "missing minimapPins defaults to true")
assertEqual(GHP_SavedVars.stableMasterPins, true, "missing stableMasterPins defaults to true")
assertEqual(GHP_SavedVars.minimap.hide, false, "missing minimap defaults to shown")
assertEqual(GHP_SavedVars.searchMode, "name", "missing searchMode defaults to name")
assertEqual(GHP_SavedVars.finderClass, "rareelite", "missing finderClass defaults to rareelite")
assertEqual(GHP_SavedVars.nameLanguage, "auto", "missing nameLanguage defaults to auto")

-- A saved finder filter survives a reload (unknown values are normalised where it is read).
LoadSavedVars({ finderClass = "all" })
assertEqual(GHP_SavedVars.finderClass, "all", "saved finderClass kept")

-- AC-014: a saved search mode survives a reload.
LoadSavedVars({ searchMode = "family" })
assertEqual(GHP_SavedVars.searchMode, "family", "saved searchMode kept")

-- A saved database name language survives a reload.
LoadSavedVars({ nameLanguage = "zhCN" })
assertEqual(GHP_SavedVars.nameLanguage, "zhCN", "saved nameLanguage kept")

-- The unit tooltip checkbox: boolean proxy setting, default on, registered as a checkbox.
local tooltipSetting
for _, checkbox in ipairs(checkboxes) do
    if checkbox.setting.variable == "GHP_UnitTooltips" then tooltipSetting = checkbox end
end
assert(tooltipSetting, "unit tooltip checkbox not registered")
local setting = tooltipSetting.setting
assertEqual(setting.varType, "boolean", "tooltip setting type")
assertEqual(setting.defaultValue, true, "tooltip setting default")
assertEqual(setting.name, _G.__ghpLocale["SETTING_UNIT_TOOLTIPS"], "tooltip setting label from locale")
assertEqual(tooltipSetting.tooltip, _G.__ghpLocale["SETTING_UNIT_TOOLTIPS_TOOLTIP"], "tooltip setting description from locale")

LoadSavedVars({ tooltips = "legacy" })
assertEqual(setting.GetValue(), true, "non-boolean saved value reads as on")
assertEqual(GHP_SavedVars.tooltips, "legacy", "non-boolean saved value left untouched on load")
setting.SetValue(false)
assertEqual(GHP_SavedVars.tooltips, false, "unchecking stores false")
assertEqual(setting.GetValue(), false, "unchecked reads as off")
setting.SetValue(true)
assertEqual(GHP_SavedVars.tooltips, true, "checking stores true")
LoadSavedVars({ tooltips = false })
assertEqual(GHP_SavedVars.tooltips, false, "saved false survives defaults")
assertEqual(setting.GetValue(), false, "saved false reads as off")

if #failures > 0 then
    error("settings_defaults_test failed:\n  " .. table.concat(failures, "\n  "), 0)
end

print("PASS settings_defaults_test: saved-variable defaults keep 1.1 values, unit tooltip checkbox")
