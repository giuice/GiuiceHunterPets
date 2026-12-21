local addonName, addonTable = ...

if UnitClass and select(3, UnitClass("player")) ~= 3 then
    return
end

local GHP = addonTable or _G.GHP or {}
_G.GHP = GHP

-- Database names (pet, family, zone) from LocalizedNamesData.lua, keyed by language code.
-- "auto" follows the game client locale (bilingual on zhCN and ptBR clients, English elsewhere);
-- languages without a generated table fall back to English.
local VALID_NAME_LANGUAGES = {
    auto = true,
    enUS = true,
    zhCN = true,
    ptBR = true,
    bilingual = true,
    bilingualPtBR = true,
}

function GHP.NormalizeNameLanguage(value)
    if type(value) == "string" and VALID_NAME_LANGUAGES[value] then
        return value
    end
    return "auto"
end

function GHP.GetNameLanguageSetting()
    return GHP.NormalizeNameLanguage(GHP_SavedVars and GHP_SavedVars.nameLanguage)
end

function GHP.GetActiveNameLanguage()
    local setting = GHP.GetNameLanguageSetting()
    if setting ~= "auto" then
        return setting
    end
    local locale = GetLocale and GetLocale() or "enUS"
    if locale == "zhCN" then
        return "bilingual"
    end
    if locale == "ptBR" then
        return "bilingualPtBR"
    end
    return "enUS"
end

local function IsBilingualLanguage(language)
    return language == "bilingual" or language == "bilingualPtBR"
end

local function IsLocalizedNameLanguage(language)
    return language == "zhCN" or language == "ptBR" or IsBilingualLanguage(language)
end

local function GetLanguageData()
    local language = GHP.GetActiveNameLanguage()
    local dataLanguage = language
    if language == "bilingual" then
        dataLanguage = "zhCN"
    elseif language == "bilingualPtBR" then
        dataLanguage = "ptBR"
    end
    local data = GHP.localized_names and GHP.localized_names[dataLanguage]
    return language, data
end

-- In bilingual mode show "localized / English" (once when both are equal); otherwise the localized name.
local function FormatLocalizedName(language, localizedName, fallbackName)
    if type(localizedName) ~= "string" or localizedName == "" then
        return fallbackName
    end
    if IsBilingualLanguage(language) then
        if type(fallbackName) == "string" and fallbackName ~= "" and fallbackName ~= localizedName then
            return localizedName .. " / " .. fallbackName
        end
    end
    return localizedName
end

-- Localized creature/NPC name by ID; fallbackName is the English name from the data.
function GHP.GetLocalizedCreatureName(npcID, fallbackName)
    local language, data = GetLanguageData()
    if IsLocalizedNameLanguage(language) and data then
        return FormatLocalizedName(language, data.npcNames and data.npcNames[npcID], fallbackName)
    end
    return fallbackName
end

-- Localized pet family name by creature family ID; fallbackName is the English name from the data.
function GHP.GetLocalizedFamilyName(familyID, fallbackName)
    local language, data = GetLanguageData()
    if IsLocalizedNameLanguage(language) and data then
        return FormatLocalizedName(language, data.familyNames and data.familyNames[familyID], fallbackName)
    end
    return fallbackName
end

-- Localized zone name of a Data.lua / StableMastersData.lua record: by uiMapID when it has a map,
-- else by the English instance name (zoneID 0 with a non-empty zone_name). Falls back to the data name.
function GHP.GetLocalizedZoneName(record)
    if type(record) ~= "table" then
        return ""
    end
    local zoneName = type(record.zone_name) == "string" and record.zone_name or ""
    local language, data = GetLanguageData()
    if IsLocalizedNameLanguage(language) and data then
        local zoneID = tonumber(record.zoneID)
        if zoneID and zoneID > 0 then
            return FormatLocalizedName(language, data.zoneNames and data.zoneNames[zoneID], zoneName)
        elseif zoneName ~= "" then
            return FormatLocalizedName(language, data.instanceNames and data.instanceNames[zoneName], zoneName)
        end
    end
    return zoneName
end

-- Localized pet name, family name and zone name of a pet record, in that order.
function GHP.GetLocalizedRecordNames(record)
    if type(record) ~= "table" then
        return nil, nil, nil
    end
    local family = type(record.family) == "table" and record.family or {}
    return GHP.GetLocalizedCreatureName(record.NpcId, record.name),
        GHP.GetLocalizedFamilyName(family[1], family[2]),
        GHP.GetLocalizedZoneName(record)
end

-- Called by the settings panel when the database name language changes: refresh the displayed
-- localized names (the finder index rebuilds itself for the new active language).
function GHP.OnNameLanguageSettingChanged(setting, value)
    if value ~= nil and GHP_SavedVars then
        GHP_SavedVars.nameLanguage = value
    end
    if GHP.RefreshMinimapPins then
        GHP.RefreshMinimapPins()
    end
    local frame = GHP.frames and GHP.frames.mainFrame
    if frame and frame.finder and frame.finder:IsShown() and frame.finder.RefreshForLanguage then
        frame.finder.RefreshForLanguage()
    end
end
