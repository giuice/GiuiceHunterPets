package.path = "./?.lua;" .. package.path

-- Loads GiuiceTooltipEnhancement.lua with stubbed WoW APIs and checks the lines it adds to a beast's
-- unit tooltip: readable classification (AC-017), exotic status from the family ID (AC-018) and the
-- tooltip setting (AC-019, automated part).

local ADDON_NAME = "GiuiceHunterPets"
local GHP = {}
_G.GHP = GHP

-- Minimal AceLocale stub: every NewLocale table is kept. GetLocale returns a view of the active
-- locale, so a file that keeps the table from load time follows UseLocale (simulates the client locale).
local localeTables = {}
local activeLocale = "enUS"
local activeLocaleView = setmetatable({}, { __index = function(_, key) return localeTables[activeLocale][key] end })
_G.LibStub = function(name)
    assert(name == "AceLocale-3.0", "unexpected LibStub library: " .. tostring(name))
    return {
        NewLocale = function(_, _, locale)
            localeTables[locale] = {}
            return localeTables[locale]
        end,
        GetLocale = function() return activeLocaleView end,
    }
end
dofile("locales/ghp-enUS.lua")
dofile("locales/ghp-ptBR.lua")
dofile("locales/ghp-zhCN.lua")

-- Blizzard global strings used by the tooltip (stub values).
local GLOBALS = {
    enUS = { ELITE = "Elite", MAP_LEGEND_RARE = "Rare", MAP_LEGEND_RAREELITE = "Rare Elite",
             MAP_LEGEND_WORLDBOSS = "World Boss", UNKNOWN = "Unknown", YES = "Yes", NO = "No",
             STABLE_PET_INFO_FAMILY_LABEL = "Family: %s" },
    ptBR = { ELITE = "Elite", MAP_LEGEND_RARE = "Raro", MAP_LEGEND_RAREELITE = "Elite Raro",
             MAP_LEGEND_WORLDBOSS = "Chefe Mundial", UNKNOWN = "Desconhecido", YES = "Sim", NO = "Não",
             STABLE_PET_INFO_FAMILY_LABEL = "Família: %s" },
    zhCN = { ELITE = "精英", MAP_LEGEND_RARE = "稀有", MAP_LEGEND_RAREELITE = "稀有精英",
             MAP_LEGEND_WORLDBOSS = "世界首领", UNKNOWN = "未知", YES = "是", NO = "否",
             STABLE_PET_INFO_FAMILY_LABEL = "种类：%s" },
}
local function UseLocale(locale)
    activeLocale = locale
    for name, value in pairs(GLOBALS[locale]) do
        _G[name] = value
    end
end
UseLocale("enUS")

-- Secret values: an opaque userdata that errors when concatenated, formatted or split.
local SECRET = newproxy(true)
getmetatable(SECRET).__concat = function() error("secret value concatenated") end
getmetatable(SECRET).__tostring = function() error("secret value formatted") end
_G.issecretvalue = function(value) return value == SECRET end
local identityRestricted = false
_G.C_Secrets = { ShouldUnitIdentityBeSecret = function() return identityRestricted end }

_G.UnitClass = function() return "Hunter", "HUNTER", 3 end
local currentSpec
_G.C_SpecializationInfo = { GetSpecialization = function() return currentSpec end }

_G.strsplit = function(separator, text)
    assert(type(text) == "string", "strsplit on a non-string")
    local parts = {}
    for part in (text .. separator):gmatch("(.-)%" .. separator) do
        table.insert(parts, part)
    end
    return unpack(parts)
end

-- The unit under the mouse.
local unitData
_G.UnitGUID = function() return unitData.guid end
_G.UnitCreatureType = function() return unitData.typeName, unitData.typeID end
_G.UnitCreatureFamily = function() return unitData.familyName, unitData.familyID end
_G.UnitClassification = function() return unitData.classification end

local lines = {}
_G.GameTooltip = {
    GetUnit = function() return unitData.name, "mouseover" end,
    AddLine = function(_, text) table.insert(lines, text) end,
}

local eventFrame
_G.CreateFrame = function()
    eventFrame = { scripts = {}, events = {} }
    function eventFrame:RegisterEvent(event) self.events[event] = true end
    function eventFrame:SetScript(name, handler) self.scripts[name] = handler end
    return eventFrame
end

local postCall
_G.Enum = { TooltipDataType = { Unit = 2 } }
_G.TooltipDataProcessor = {
    AddTooltipPostCall = function(dataType, callback)
        assert(dataType == Enum.TooltipDataType.Unit, "unit tooltip post call expected")
        postCall = callback
    end,
}

local function LoadAddonFile(path)
    assert(loadfile(path))(ADDON_NAME, GHP)
end
LoadAddonFile("MapPetIndex.lua")
LoadAddonFile("FamilyData.lua")
LoadAddonFile("GiuiceTooltipEnhancement.lua")

GHP.pet_by_zones = {
    { NpcId = 1001, name = "Test Wolf", family = { 1, "Wolf" } },
    { NpcId = 1043, name = "Test Clefthoof", family = { 43, "Clefthoof" } },
    { NpcId = 1315, name = "Test Whiptail", family = { 315, "Whiptail" } },
    { NpcId = 1046, name = "Test Spirit Beast", family = { 46, "Spirit Beast" } },
}

assert(eventFrame and eventFrame.events.PLAYER_LOGIN, "tooltip file must register PLAYER_LOGIN")
eventFrame.scripts.OnEvent(eventFrame, "PLAYER_LOGIN")
assert(postCall, "unit tooltip post call not registered on PLAYER_LOGIN")

local failures = {}
local function fail(message) table.insert(failures, message) end
local function assertEqual(actual, expected, label)
    if actual ~= expected then
        fail(string.format("%s: expected %s, got %s", label, tostring(expected), tostring(actual)))
    end
end

local function Beast(npcId, familyName, familyID, classification)
    return {
        name = "Beast", guid = "Creature-0-1234-0-5678-" .. npcId .. "-0000ABCDEF",
        typeName = "Beast", typeID = 1, familyName = familyName, familyID = familyID,
        classification = classification,
    }
end

local function Hover(unit)
    unitData = unit
    lines = {}
    local ok, err = pcall(postCall, GameTooltip, {})
    if not ok then fail("tooltip handler raised: " .. tostring(err)) end
    return lines
end

local function TameableLine(text) return string.format(localeTables[activeLocale]["UNIT_TAMEABLE"], text) end
local L = function(key) return localeTables[activeLocale][key] end

-- AC-017: the classification line shows a readable, localised label, never the raw token.
local classificationCases = {
    enUS = { normal = "Normal", rare = "Rare", elite = "Elite", rareelite = "Rare Elite",
             worldboss = "World Boss", somethingnew = "Unknown" },
    ptBR = { normal = "Normal", rare = "Raro", elite = "Elite", rareelite = "Elite Raro",
             worldboss = "Chefe Mundial", somethingnew = "Desconhecido" },
    zhCN = { normal = "普通", rare = "稀有", elite = "精英", rareelite = "稀有精英",
             worldboss = "世界首领", somethingnew = "未知" },
}
for _, locale in ipairs({ "enUS", "ptBR", "zhCN" }) do
    UseLocale(locale)
    for token, label in pairs(classificationCases[locale]) do
        local result = Hover(Beast(1001, "Wolf", 1, token))
        assertEqual(result[4], string.format(L("UNIT_CLASSIFICATION"), label), locale .. " classification line " .. token)
        if result[4] and result[4]:find(token, 1, true) then
            fail(locale .. " classification line shows the raw token " .. token)
        end
    end
end
UseLocale("enUS")

-- Full line set for a tameable rare elite Clefthoof, level 1 hunter with no specialization.
currentSpec = nil
local result = Hover(Beast(1043, "Clefthoof", 43, "rareelite"))
assertEqual(#result, 6, "line count")
assertEqual(result[1], " ", "spacer line")
assertEqual(result[2], "Hunter Pet Information:", "header line")
assertEqual(result[3], "Family: Clefthoof", "family line")
assertEqual(result[4], "Classification: Rare Elite", "classification line")
assertEqual(result[5], TameableLine("|cFFFFFF00Yes - Requires Beast Mastery|r"), "Clefthoof no spec tameable line")
assertEqual(result[6], "Creature ID: 1043", "creature ID line")

-- AC-018: exotic status comes from the family ID, whatever the localised family name is.
UseLocale("ptBR")
local requiresBM = TameableLine("|cFFFFFF00" .. L("TAMEABLE_YES_REQUIRES_BM") .. "|r")
local exoticYes = TameableLine("|cFF00FF00" .. L("TAMEABLE_YES_EXOTIC") .. "|r")
for _, spec in ipairs({ false, 2, 3 }) do
    currentSpec = spec or nil
    local specLabel = "spec " .. tostring(currentSpec)
    assertEqual(Hover(Beast(1043, "Fenda-casco", 43, "normal"))[5], requiresBM, "ptBR Clefthoof " .. specLabel)
    assertEqual(Hover(Beast(1315, "Chicotecauda", 315, "normal"))[5], requiresBM, "ptBR Whiptail " .. specLabel)
    assertEqual(Hover(Beast(1046, "Fera Espiritual", 46, "normal"))[5], requiresBM, "ptBR Spirit Beast " .. specLabel)
    assertEqual(Hover(Beast(1001, "Lobo", 1, "normal"))[5], TameableLine("|cFF00FF00Sim|r"), "ptBR Wolf " .. specLabel)
end
currentSpec = 1
assertEqual(Hover(Beast(1043, "Fenda-casco", 43, "normal"))[5], exoticYes, "ptBR Clefthoof Beast Mastery")
assertEqual(Hover(Beast(1315, "Chicotecauda", 315, "normal"))[5], exoticYes, "ptBR Whiptail Beast Mastery")
-- A family name that matches an English exotic name does not make a non-exotic ID exotic.
assertEqual(Hover(Beast(1001, "Clefthoof", 1, "normal"))[5], TameableLine("|cFF00FF00Sim|r"), "name is ignored")
-- Beasts missing from the data stay "No" (unchanged behaviour).
assertEqual(Hover(Beast(9999, "Lobo", 1, "normal"))[5], TameableLine("|cFFFF0000Não|r"), "not in data")

-- Chinese (zhCN) tooltip lines.
UseLocale("zhCN")
currentSpec = nil
local zhResult = Hover(Beast(1043, "裂蹄牛", 43, "rareelite"))
assertEqual(zhResult[2], "猎人宠物信息：", "zhCN header line")
assertEqual(zhResult[3], "种类：裂蹄牛", "zhCN family line")
assertEqual(zhResult[4], "分类：稀有精英", "zhCN classification line")
assertEqual(zhResult[5], TameableLine("|cFFFFFF00" .. L("TAMEABLE_YES_REQUIRES_BM") .. "|r"), "zhCN Clefthoof no spec tameable line")
assertEqual(zhResult[6], "生物 ID：1043", "zhCN creature ID line")
UseLocale("enUS")
currentSpec = nil

-- Secret values: nothing is added and nothing errors.
for field, label in pairs({ guid = "GUID", typeID = "creature type", familyName = "family name",
                            familyID = "family ID" }) do
    local unit = Beast(1043, "Clefthoof", 43, "normal")
    unit[field] = SECRET
    assertEqual(#Hover(unit), 0, "secret " .. label .. " adds no lines")
end
local secretClassification = Beast(1043, "Clefthoof", 43, "normal")
secretClassification.classification = SECRET
assertEqual(Hover(secretClassification)[4], "Classification: Unknown", "secret classification shows Unknown")
identityRestricted = true
assertEqual(#Hover(Beast(1043, "Clefthoof", 43, "normal")), 0, "identity restricted adds no lines")
identityRestricted = false

-- Non-beasts get nothing.
local humanoid = Beast(1001, nil, nil, "normal")
humanoid.typeID = 7
assertEqual(#Hover(humanoid), 0, "non-beast adds no lines")

-- AC-019 (automated part): the tooltip setting is read at tooltip time; only false turns lines off.
_G.GHP_SavedVars = { tooltips = false }
assertEqual(#Hover(Beast(1043, "Clefthoof", 43, "normal")), 0, "setting off adds no lines")
GHP_SavedVars.tooltips = true
assertEqual(#Hover(Beast(1043, "Clefthoof", 43, "normal")), 6, "setting back on restores lines without reload")
GHP_SavedVars.tooltips = nil
assertEqual(#Hover(Beast(1043, "Clefthoof", 43, "normal")), 6, "missing setting counts as on")
GHP_SavedVars.tooltips = { legacy = true }
assertEqual(#Hover(Beast(1043, "Clefthoof", 43, "normal")), 6, "non-boolean setting counts as on")
_G.GHP_SavedVars = nil
assertEqual(#Hover(Beast(1043, "Clefthoof", 43, "normal")), 6, "missing saved variables count as on")

if #failures > 0 then
    error("unit_tooltip_test failed:\n  " .. table.concat(failures, "\n  "), 0)
end

print("PASS unit_tooltip_test: classification labels, exotic by family ID, secret guards, tooltip setting")
