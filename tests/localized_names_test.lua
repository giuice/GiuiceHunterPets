package.path = "./?.lua;" .. package.path

-- Database name language helpers (LocalizedNames.lua) and the finder index/search using them.

local GHP = {}
_G.GHP = GHP
_G.GHP_SavedVars = {}

local clientLocale = "zhCN"
_G.GetLocale = function() return clientLocale end
_G.UnitClass = function() return "Hunter", "HUNTER", 3 end

dofile("LocalizedNames.lua")
dofile("PetFinder.lua")

GHP.localized_names = {
    zhCN = {
        npcNames = { [3099] = "可怕的杂斑野猪", [14020] = "克洛玛古斯", [9998] = "Same" },
        familyNames = { [5] = "野猪", [45] = "熔岩犬" },
        zoneNames = { [1] = "杜隆塔尔" },
        instanceNames = { ["Blackwing Lair"] = "黑翼之巢" },
    },
    ptBR = {
        npcNames = { [3099] = "Mosquetusco Hediondo", [14020] = "Chromaggus" },
        familyNames = { [5] = "Javali", [45] = "Cão-magma" },
        zoneNames = { [1] = "Durotar" },
        instanceNames = { ["Blackwing Lair"] = "Covil Asa Negra" },
    },
}

local failures = {}
local function fail(message)
    table.insert(failures, message)
end
local function assertEqual(actual, expected, label)
    if actual ~= expected then
        fail(string.format("%s: expected %s, got %s", label, tostring(expected), tostring(actual)))
    end
end

-- Setting normalisation and auto language.
assertEqual(GHP.NormalizeNameLanguage(nil), "auto", "normalize nil")
assertEqual(GHP.NormalizeNameLanguage("bogus"), "auto", "normalize unknown")
for _, value in ipairs({ "auto", "enUS", "zhCN", "ptBR", "bilingual", "bilingualPtBR" }) do
    assertEqual(GHP.NormalizeNameLanguage(value), value, "normalize " .. value)
end

clientLocale = "zhCN"
_G.GHP_SavedVars.nameLanguage = "auto"
assertEqual(GHP.GetActiveNameLanguage(), "bilingual", "auto on zhCN client shows bilingual names")
clientLocale = "enUS"
assertEqual(GHP.GetActiveNameLanguage(), "enUS", "auto on enUS client")
clientLocale = "ptBR"
assertEqual(GHP.GetActiveNameLanguage(), "bilingualPtBR", "auto on ptBR client shows Portuguese + English")
clientLocale = "deDE"
assertEqual(GHP.GetActiveNameLanguage(), "enUS", "auto on other clients falls back to English")

clientLocale = "zhCN"
_G.GHP_SavedVars.nameLanguage = "enUS"
assertEqual(GHP.GetActiveNameLanguage(), "enUS", "explicit English overrides client")
_G.GHP_SavedVars.nameLanguage = "zhCN"
clientLocale = "enUS"
assertEqual(GHP.GetActiveNameLanguage(), "zhCN", "explicit Chinese overrides client")
_G.GHP_SavedVars.nameLanguage = "ptBR"
assertEqual(GHP.GetActiveNameLanguage(), "ptBR", "explicit Portuguese overrides client")
_G.GHP_SavedVars.nameLanguage = "zhCN"

-- Creature, family and zone name lookups.
assertEqual(GHP.GetLocalizedCreatureName(3099, "Dire Mottled Boar"), "可怕的杂斑野猪", "zhCN NPC name")
assertEqual(GHP.GetLocalizedCreatureName(9999, "Missing Pet"), "Missing Pet", "missing NPC falls back")
assertEqual(GHP.GetLocalizedFamilyName(5, "Boar"), "野猪", "zhCN family name")
assertEqual(GHP.GetLocalizedFamilyName(1, "Wolf"), "Wolf", "missing family falls back")
assertEqual(GHP.GetLocalizedZoneName({ zone_name = "Durotar", zoneID = 1 }), "杜隆塔尔", "zhCN zone by map ID")
assertEqual(GHP.GetLocalizedZoneName({ zone_name = "Durotar", zoneID = 9999 }), "Durotar", "missing map falls back")
assertEqual(GHP.GetLocalizedZoneName({ zone_name = "Blackwing Lair", zoneID = 0 }), "黑翼之巢", "zhCN instance name")
assertEqual(GHP.GetLocalizedZoneName({ zone_name = "", zoneID = 0 }), "", "unknown location stays empty")
assertEqual(GHP.GetLocalizedZoneName(nil), "", "nil record zone")

local name, familyName, zoneName = GHP.GetLocalizedRecordNames({
    name = "Dire Mottled Boar", zone_name = "Durotar", zoneID = 1,
    family = { 5, "Boar" }, NpcId = 3099,
})
assertEqual(name, "可怕的杂斑野猪", "record localized name")
assertEqual(familyName, "野猪", "record localized family")
assertEqual(zoneName, "杜隆塔尔", "record localized zone")

_G.GHP_SavedVars.nameLanguage = "enUS"
assertEqual(GHP.GetLocalizedCreatureName(3099, "Dire Mottled Boar"), "Dire Mottled Boar", "English NPC name")
assertEqual(GHP.GetLocalizedFamilyName(5, "Boar"), "Boar", "English family name")
assertEqual(GHP.GetLocalizedZoneName({ zone_name = "Durotar", zoneID = 1 }), "Durotar", "English zone name")

-- Bilingual mode shows Chinese / English, once when both are equal, and falls back when missing.
_G.GHP_SavedVars.nameLanguage = "bilingual"
assertEqual(GHP.GetLocalizedCreatureName(3099, "Dire Mottled Boar"), "可怕的杂斑野猪 / Dire Mottled Boar", "bilingual NPC name")
assertEqual(GHP.GetLocalizedFamilyName(5, "Boar"), "野猪 / Boar", "bilingual family name")
assertEqual(GHP.GetLocalizedZoneName({ zone_name = "Durotar", zoneID = 1 }), "杜隆塔尔 / Durotar", "bilingual zone name")
assertEqual(GHP.GetLocalizedZoneName({ zone_name = "Blackwing Lair", zoneID = 0 }), "黑翼之巢 / Blackwing Lair", "bilingual instance name")
assertEqual(GHP.GetLocalizedCreatureName(9998, "Same"), "Same", "bilingual identical names shown once")
assertEqual(GHP.GetLocalizedCreatureName(9999, "Missing Pet"), "Missing Pet", "bilingual missing translation falls back")
local biName, biFamily, biZone = GHP.GetLocalizedRecordNames({
    name = "Dire Mottled Boar", zone_name = "Durotar", zoneID = 1,
    family = { 5, "Boar" }, NpcId = 3099,
})
assertEqual(biName, "可怕的杂斑野猪 / Dire Mottled Boar", "bilingual record name")
assertEqual(biFamily, "野猪 / Boar", "bilingual record family")
assertEqual(biZone, "杜隆塔尔 / Durotar", "bilingual record zone")

-- Portuguese (Brazil) single and bilingual (ptBR / English) modes.
_G.GHP_SavedVars.nameLanguage = "ptBR"
assertEqual(GHP.GetLocalizedCreatureName(3099, "Dire Mottled Boar"), "Mosquetusco Hediondo", "ptBR NPC name")
assertEqual(GHP.GetLocalizedFamilyName(5, "Boar"), "Javali", "ptBR family name")
assertEqual(GHP.GetLocalizedZoneName({ zone_name = "Durotar", zoneID = 1 }), "Durotar", "ptBR zone name")
assertEqual(GHP.GetLocalizedZoneName({ zone_name = "Blackwing Lair", zoneID = 0 }), "Covil Asa Negra", "ptBR instance name")
_G.GHP_SavedVars.nameLanguage = "bilingualPtBR"
assertEqual(GHP.GetLocalizedCreatureName(3099, "Dire Mottled Boar"), "Mosquetusco Hediondo / Dire Mottled Boar", "ptBR bilingual NPC name")
assertEqual(GHP.GetLocalizedFamilyName(5, "Boar"), "Javali / Boar", "ptBR bilingual family name")
assertEqual(GHP.GetLocalizedZoneName({ zone_name = "Durotar", zoneID = 1 }), "Durotar", "ptBR bilingual identical zone shown once")
assertEqual(GHP.GetLocalizedZoneName({ zone_name = "Blackwing Lair", zoneID = 0 }), "Covil Asa Negra / Blackwing Lair", "ptBR bilingual instance name")
assertEqual(GHP.GetLocalizedCreatureName(9999, "Missing Pet"), "Missing Pet", "ptBR bilingual missing falls back")

-- Finder index and search use the displayed language, while matching English names too.
local records = {
    { name = "Dire Mottled Boar", zone_name = "Durotar", zoneID = 1, class = "Normal",
      family = { 5, "Boar" }, NpcId = 3099, coords = { { 50, 50 } } },
    { name = "Wolf", zone_name = "Durotar", zoneID = 1, class = "Elite",
      family = { 1, "Wolf" }, NpcId = 2, coords = { { 40, 40 } } },
    { name = "Chromaggus", zone_name = "Blackwing Lair", zoneID = 0, class = "Elite",
      family = { 45, "Core Hound" }, NpcId = 14020, coords = { { 60, 60 } } },
}
GHP.pet_by_zones = records
_G.GHP_SavedVars.nameLanguage = "zhCN"
local zhIndex = GHP.GetPetFinderIndex("未知位置")
assertEqual(#GHP.QueryPetFinder(zhIndex, "野猪", "all"), 1, "search Chinese pet name")
assertEqual(#GHP.QueryPetFinder(zhIndex, "boar", "all"), 1, "search English pet name while Chinese display")
assertEqual(#GHP.QueryPetFinder(zhIndex, "杜隆塔尔", "all"), 2, "search Chinese zone name")
assertEqual(#GHP.QueryPetFinder(zhIndex, "durotar", "all"), 2, "search English zone name while Chinese display")
assertEqual(#GHP.QueryPetFinder(zhIndex, "黑翼之巢", "all"), 1, "search Chinese instance name")
assertEqual(#GHP.QueryPetFinder(zhIndex, "blackwing", "all"), 1, "search English instance name")
assertEqual(#GHP.QueryPetFinder(zhIndex, "熔岩犬", "all"), 1, "search Chinese family name")
assertEqual(#GHP.QueryPetFinder(zhIndex, "core hound", "all"), 1, "search English family name")
assertEqual(GHP.QueryPetFinder(zhIndex, "野猪", "all")[1], records[1], "Chinese search returns the record")

_G.GHP_SavedVars.nameLanguage = "enUS"
local enIndex = GHP.GetPetFinderIndex("Unknown location")
assertEqual(enIndex ~= zhIndex, true, "index rebuilt for the new language")
assertEqual(#GHP.QueryPetFinder(enIndex, "杜隆塔尔", "all"), 0, "English display index does not match Chinese")
assertEqual(#GHP.QueryPetFinder(enIndex, "durotar", "all"), 2, "English display index matches English")
_G.GHP_SavedVars.nameLanguage = "zhCN"
local zhIndexAgain = GHP.GetPetFinderIndex("未知位置")
assertEqual(zhIndexAgain ~= enIndex, true, "index rebuilt when switching back")
assertEqual(GHP.GetPetFinderIndex("未知位置"), zhIndexAgain, "same language reuses the index")

_G.GHP_SavedVars.nameLanguage = "bilingual"
local biIndex = GHP.GetPetFinderIndex("未知位置")
assertEqual(biIndex ~= zhIndexAgain, true, "index rebuilt for bilingual")
assertEqual(#GHP.QueryPetFinder(biIndex, "野猪", "all"), 1, "bilingual search Chinese name")
assertEqual(#GHP.QueryPetFinder(biIndex, "boar", "all"), 1, "bilingual search English name")
assertEqual(#GHP.QueryPetFinder(biIndex, "杜隆塔尔", "all"), 2, "bilingual search Chinese zone")
assertEqual(#GHP.QueryPetFinder(biIndex, "durotar", "all"), 2, "bilingual search English zone")

_G.GHP_SavedVars.nameLanguage = "bilingualPtBR"
local ptIndex = GHP.GetPetFinderIndex("Unknown location")
assertEqual(ptIndex ~= biIndex, true, "index rebuilt for Portuguese bilingual")
assertEqual(#GHP.QueryPetFinder(ptIndex, "mosquetusco", "all"), 1, "Portuguese bilingual search ptBR name")
assertEqual(#GHP.QueryPetFinder(ptIndex, "boar", "all"), 1, "Portuguese bilingual search English name")
assertEqual(#GHP.QueryPetFinder(ptIndex, "javali", "all"), 1, "Portuguese bilingual search ptBR family")
assertEqual(#GHP.QueryPetFinder(ptIndex, "core hound", "all"), 1, "Portuguese bilingual search English family")

-- Settings change callback refreshes the minimap pins and the open finder view.
local calls = {}
function GHP.RefreshMinimapPins() table.insert(calls, "minimap") end
local finder = {
    IsShown = function() return true end,
    RefreshForLanguage = function() table.insert(calls, "finder") end,
}
GHP.frames = { mainFrame = { finder = finder } }
GHP.OnNameLanguageSettingChanged(nil, "enUS")
assertEqual(GHP_SavedVars.nameLanguage, "enUS", "setting callback saves the language")
assertEqual(calls[1], "minimap", "setting callback refreshes minimap pins")
assertEqual(calls[2], "finder", "setting callback refreshes the finder view")

-- The generated zhCN data file loads and provides the expected names.
GHP.localized_names = nil
assert(loadfile("LocalizedNamesData.lua"))("GiuiceHunterPets", GHP)
local zhData = assert(GHP.localized_names and GHP.localized_names.zhCN, "generated zhCN data missing")
assertEqual(zhData.npcNames[3099], "可怕的杂斑野猪", "generated pet name")
assertEqual(zhData.npcNames[26597], "“母鹅”托比·铁栓", "generated stable master name with quotes")
assertEqual(zhData.npcNames[204828], "难捉的熔岩牙", "generated placeholder override name")
assertEqual(zhData.npcNames[107836], "艾米02", "generated ASCII-name override")
assertEqual(zhData.familyNames[5], "野猪", "generated family name")
assertEqual(zhData.zoneNames[1], "杜隆塔尔", "generated zone name")
assertEqual(zhData.instanceNames["Blackwing Lair"], "黑翼之巢", "generated instance name")
local ptData = assert(GHP.localized_names.ptBR, "generated ptBR data missing")
assertEqual(ptData.npcNames[3099], "Mosquetusco Hediondo", "generated ptBR pet name")
assertEqual(ptData.familyNames[5], "Javali", "generated ptBR family name")
assertEqual(ptData.zoneNames[1], "Durotar", "generated ptBR zone name")
assertEqual(ptData.instanceNames["Blackwing Lair"], "Covil Asa Negra", "generated ptBR instance name")

if #failures > 0 then
    error("localized_names_test failed:\n  " .. table.concat(failures, "\n  "), 0)
end

print("PASS localized_names_test: database name language selection, zhCN lookups and localized finder search")
