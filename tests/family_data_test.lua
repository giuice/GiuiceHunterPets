package.path = "./?.lua;" .. package.path

local GHP = {}
_G.GHP = GHP

-- Minimal AceLocale stub: every NewLocale table is kept, GetLocale returns the active one.
local localeTables = {}
local activeLocale = "enUS"
_G.LibStub = function(name)
    assert(name == "AceLocale-3.0", "unexpected LibStub library: " .. tostring(name))
    return {
        NewLocale = function(_, _, locale)
            localeTables[locale] = {}
            return localeTables[locale]
        end,
        GetLocale = function() return localeTables[activeLocale] end,
    }
end
dofile("locales/ghp-enUS.lua")
dofile("locales/ghp-ptBR.lua")
dofile("locales/ghp-zhCN.lua")

-- Blizzard global strings used by GHP.GetClassificationLabel (values checked in the 12.x GlobalStrings).
local GLOBALS = {
    enUS = { ELITE = "Elite", MAP_LEGEND_RARE = "Rare", MAP_LEGEND_RAREELITE = "Rare Elite",
             MAP_LEGEND_WORLDBOSS = "World Boss", UNKNOWN = "Unknown" },
    ptBR = { ELITE = "Elite", MAP_LEGEND_RARE = "Raro", MAP_LEGEND_RAREELITE = "Elite Raro",
             MAP_LEGEND_WORLDBOSS = "Chefe Mundial", UNKNOWN = "Desconhecido" },
    zhCN = { ELITE = "精英", MAP_LEGEND_RARE = "稀有", MAP_LEGEND_RAREELITE = "稀有精英",
             MAP_LEGEND_WORLDBOSS = "世界首领", UNKNOWN = "未知" },
}
local function UseLocale(locale)
    activeLocale = locale
    for name, value in pairs(GLOBALS[locale]) do
        _G[name] = value
    end
end
UseLocale("enUS")

dofile("FamilyData.lua")
dofile("MapPetIndex.lua")

local failures = {}
local function fail(message)
    table.insert(failures, message)
end
local function assertEqual(actual, expected, label)
    if actual ~= expected then
        fail(string.format("%s: expected %s, got %s", label, tostring(expected), tostring(actual)))
    end
end

-- Families present in Data.lua that are not in GHP.FAMILY_DATA (none today).
local KNOWN_MISSING = {}
-- Families whose diet is empty in the source table: mechanical pets do not eat.
local KNOWN_EMPTY_DIET = { [154] = "Mechanical" }

-- LuaJIT cannot load Data.lua (too many constants), so scan it as text.
local file = assert(io.open("Data.lua", "rb"), "cannot open Data.lua")
local source = file:read("*a")
file:close()

local familyNames, recordCount, familyFieldCount = {}, 0, 0
for _ in source:gmatch('%["family"%]') do
    familyFieldCount = familyFieldCount + 1
end
for id, name in source:gmatch('%["family"%] = { (%d+), "([^"]*)" }') do
    recordCount = recordCount + 1
    familyNames[tonumber(id)] = name
end
assert(recordCount > 0, "no family fields found in Data.lua")
assertEqual(recordCount, familyFieldCount, "Data.lua family fields matching { id, \"Name\" }")

assert(type(GHP.FAMILY_DATA) == "table", "FamilyData.lua must define GHP.FAMILY_DATA")

local distinctFamilies = 0
for id, name in pairs(familyNames) do
    distinctFamilies = distinctFamilies + 1
    -- The pin tooltip looks the family up as GHP.FAMILY_DATA[petData.family[1]].
    local petData = { family = { id, name } }
    local familyInfo = GHP.FAMILY_DATA[petData.family[1]]
    if not familyInfo and not KNOWN_MISSING[id] then
        fail(string.format("family %d (%s) from Data.lua has no GHP.FAMILY_DATA entry", id, name))
    end
end

local DIET_TOKENS = { Meat = true, Fish = true, ["Raw Meat"] = true, ["Raw Fish"] = true,
                      Cheese = true, Bread = true, Fungus = true, Fruit = true }

local familyCount = 0
for id, info in pairs(GHP.FAMILY_DATA) do
    familyCount = familyCount + 1
    local label = string.format("family %d (%s)", id, tostring(familyNames[id]))
    if info.exotic ~= 0 and info.exotic ~= 1 then
        fail(label .. ": exotic must be 0 or 1")
    end
    if type(info.diet) ~= "string" then
        fail(label .. ": diet must be a string")
    elseif info.diet == "" then
        if not KNOWN_EMPTY_DIET[id] then
            fail(label .. ": empty diet")
        end
    else
        for token in info.diet:gmatch("[^,]+") do
            token = token:match("^%s*(.-)%s*$")
            if not DIET_TOKENS[token] then
                fail(label .. ": unexpected diet token " .. token)
            end
        end
        -- enUS keeps the English names; every translated name differs, which proves each token is mapped.
        assertEqual(GHP.GetDietLabel(info.diet), info.diet, label .. " enUS diet label")
        local englishTokens = {}
        for token in info.diet:gmatch("[^,]+") do
            englishTokens[token:match("^%s*(.-)%s*$")] = true
        end
        for _, locale in ipairs({ "ptBR", "zhCN" }) do
            UseLocale(locale)
            local translated = GHP.GetDietLabel(info.diet)
            UseLocale("enUS")
            for token in translated:gmatch("[^,]+") do
                if englishTokens[token:match("^%s*(.-)%s*$")] then
                    fail(label .. ": diet token not translated in " .. locale .. ": " .. token)
                end
            end
        end
    end
    if type(info.abilities) ~= "table" or #info.abilities == 0 then
        fail(label .. ": needs at least one ability")
    else
        for i, ability in ipairs(info.abilities) do
            if type(ability.spell_id) ~= "number" then
                fail(string.format("%s: ability %d has no numeric spell_id", label, i))
            end
            if type(ability.name) ~= "string" or ability.name == "" then
                fail(string.format("%s: ability %d has no name slug", label, i))
            end
        end
    end
end

-- Diet labels
assertEqual(GHP.GetDietLabel(""), "", "empty diet")
assertEqual(GHP.GetDietLabel("Meat, Grass"), "Meat, Grass", "unknown diet token falls back to English")
UseLocale("ptBR")
assertEqual(GHP.GetDietLabel("Meat, Fish, Raw Meat, Raw Fish"), "Carne, Peixe, Carne crua, Peixe cru", "ptBR diet")
assertEqual(GHP.GetDietLabel("Cheese, Bread, Fungus, Fruit"), "Queijo, Pão, Fungo, Fruta", "ptBR diet 2")
UseLocale("zhCN")
assertEqual(GHP.GetDietLabel("Meat, Fish, Raw Meat, Raw Fish"), "肉类, 鱼类, 生肉, 生鱼", "zhCN diet")
assertEqual(GHP.GetDietLabel("Cheese, Bread, Fungus, Fruit"), "奶酪, 面包, 真菌, 水果", "zhCN diet 2")
UseLocale("enUS")

-- Classification labels: data classes and UnitClassification tokens.
local expected = {
    enUS = {
        Normal = "Normal", Rare = "Rare", Elite = "Elite", ["Rare Elite"] = "Rare Elite",
        normal = "Normal", rare = "Rare", elite = "Elite", rareelite = "Rare Elite",
        worldboss = "World Boss", trivial = "Trivial", minus = "Minor",
    },
    ptBR = {
        Normal = "Normal", Rare = "Raro", Elite = "Elite", ["Rare Elite"] = "Elite Raro",
        normal = "Normal", rare = "Raro", elite = "Elite", rareelite = "Elite Raro",
        worldboss = "Chefe Mundial", trivial = "Trivial", minus = "Menor",
    },
    zhCN = {
        Normal = "普通", Rare = "稀有", Elite = "精英", ["Rare Elite"] = "稀有精英",
        normal = "普通", rare = "稀有", elite = "精英", rareelite = "稀有精英",
        worldboss = "世界首领", trivial = "低等级", minus = "次级",
    },
}
for _, locale in ipairs({ "enUS", "ptBR", "zhCN" }) do
    UseLocale(locale)
    for key, label in pairs(expected[locale]) do
        assertEqual(GHP.GetClassificationLabel(key), label, locale .. " classification " .. key)
    end
    for _, unknown in ipairs({ "boss", "", 5 }) do
        assertEqual(GHP.GetClassificationLabel(unknown), GLOBALS[locale].UNKNOWN, locale .. " unknown classification " .. tostring(unknown))
    end
    assertEqual(GHP.GetClassificationLabel(nil), GLOBALS[locale].UNKNOWN, locale .. " nil classification")
end
UseLocale("enUS")

-- Exotic families by creature family ID (AC-018). Exotic in 12.x: client CreatureFamily/SkillLine data
-- ("Pet - Exotic ..." skill lines) plus warcraft.wiki.gg/petopia for Water Strider and Stone Hound.
local EXOTIC_IDS = {
    [38] = "Chimaera", [39] = "Devilsaur", [41] = "Aqiri", [42] = "Worm", [43] = "Clefthoof",
    [45] = "Core Hound", [46] = "Spirit Beast", [55] = "Shale Beast", [126] = "Water Strider",
    [128] = "Stone Hound", [290] = "Pterrordax", [292] = "Carapid", [315] = "Whiptail",
}
for id, name in pairs(EXOTIC_IDS) do
    assertEqual(GHP.IsExoticFamily(id), true, string.format("family %d (%s) is exotic", id, name))
end
for id, info in pairs(GHP.FAMILY_DATA) do
    if info.exotic == 1 and not EXOTIC_IDS[id] then
        fail(string.format("family %d (%s) is flagged exotic but is not in the exotic list", id, tostring(familyNames[id])))
    end
end
assertEqual(GHP.IsExoticFamily(1), false, "Wolf (1) is not exotic")
assertEqual(GHP.IsExoticFamily(68), false, "Hydra (68) is not exotic")
assertEqual(GHP.IsExoticFamily(nil), false, "nil family ID")
assertEqual(GHP.IsExoticFamily(99999), false, "unknown family ID")
assertEqual(GHP.IsExoticFamily("Clefthoof"), false, "a family name is not a family ID")
_G.issecretvalue = function(value) return value == 43 end
assertEqual(GHP.IsExoticFamily(43), false, "secret family ID")
_G.issecretvalue = nil

if #failures > 0 then
    error("family_data_test failed:\n  " .. table.concat(failures, "\n  "), 0)
end

print(string.format("PASS family_data_test: %d Data.lua records, %d distinct families resolved, %d table entries checked",
    recordCount, distinctFamilies, familyCount))
