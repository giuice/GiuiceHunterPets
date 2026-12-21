package.path = "./?.lua;" .. package.path

-- Minimal LibStub/AceLocale stub that records each NewLocale table by locale.
local tables = {}
local defaults = {}
_G.LibStub = function(name)
    assert(name == "AceLocale-3.0", "unexpected LibStub library: " .. tostring(name))
    return {
        NewLocale = function(_, application, locale, isDefault)
            assert(application == "GiuiceHunterPets", "unexpected locale namespace: " .. tostring(application))
            tables[locale] = {}
            defaults[locale] = isDefault == true
            return tables[locale]
        end,
    }
end

dofile("locales/ghp-enUS.lua")
dofile("locales/ghp-ptBR.lua")
dofile("locales/ghp-zhCN.lua")

local failures = {}
local function fail(message)
    table.insert(failures, message)
end

local base = tables.enUS
assert(base, "enUS table not registered")
local translations = { ptBR = tables.ptBR, zhCN = tables.zhCN }
if not defaults.enUS then fail("enUS must be registered as the default locale") end
for locale, translation in pairs(translations) do
    assert(translation, locale .. " table not registered")
    if defaults[locale] then fail(locale .. " must not be registered as the default locale") end
end

-- Format specifiers (%s, %d, ...) must match so string.format calls work in every locale.
local function Specifiers(text)
    local list = {}
    for spec in tostring(text):gmatch("%%[%-%d%.]*%a") do
        table.insert(list, spec)
    end
    return table.concat(list, ",")
end

local baseCount = 0
for key, value in pairs(base) do
    baseCount = baseCount + 1
    if type(value) ~= "string" or value == "" then
        fail("enUS key has no text: " .. key)
    end
    for locale, translation in pairs(translations) do
        if translation[key] == nil then
            fail(locale .. " is missing key: " .. key)
        elseif type(translation[key]) ~= "string" or translation[key] == "" then
            fail(locale .. " key has no text: " .. key)
        elseif Specifiers(translation[key]) ~= Specifiers(value) then
            fail(string.format("format specifiers differ for %s: enUS [%s] %s [%s]", key, Specifiers(value), locale, Specifiers(translation[key])))
        end
    end
end
for locale, translation in pairs(translations) do
    for key in pairs(translation) do
        if base[key] == nil then
            fail(locale .. " key is not in the enUS base: " .. key)
        end
    end
end

-- Hard-coded English labels listed in the code audit (current-capabilities.md section 5)
-- must not remain as string literals in runtime code.
local auditedLiterals = {
    ["GiuiceHunterPets.lua"] = {
        "Giuice's hunter pets viewer", "Search Options", "\"Name\"", "\"Family\"", "\"Level\"",
        "\"Specialization\"", "\"Diet\"", "\"Status\"", "\"Unknown\"", "\"Exotic\"", "\"Normal\"",
        "Your active pets are shown", "No pets match your search.", "No pet to show yet",
        "Left Click: Toggle pet window", "Right Click: Open settings", "loaded successfully!",
    },
    ["GiuiceHunterPetListItemMixin.lua"] = { "(Exotic)" },
    ["StablePetList.lua"] = { "Stable data is not available right now", "No stable pets were returned" },
    ["GiuiceWorldMapButton.lua"] = {
        "\"Level %d-%d\"", "\"Diet: ", "\"Type: ", "Exotic Pet", "Abilities:",
        "AddLine(petData.class", "No Exotic", "\"Class: ", "\"Unknown\"", "\"Abilities\"",
    },
    ["GiuiceTooltipEnhancement.lua"] = {
        "Hunter Pet Information:", "\"Family: \"", "Classification: ", "Tamable: ",
        "Requires Beast Mastery", "Yes (Exotic)", "Yes|r", "No|r", "Creature ID: ", "\"Unknown\"",
    },
    ["StableMasterPins.lua"] = { "\"Stable Master\"", "\"Faction: \"" },
    ["PetFinder.lua"] = { "\"Unknown location\"", "\"Unknown\"" },
    ["PetFinderView.lua"] = {
        "\"My pets\"", "\"Pet finder\"", "\"Classification\"", "\"Rare and Elite\"", "pets found",
        "No wild pets match", "Select a pet in the list", "\"Zone: ", "\"Show on map\"", "\"Unknown location\"",
        "\"Unknown\"", "\"Abilities:\"", "\"Exotic\"", "\"Diet: ",
    },
    ["Settings.lua"] = {
        "Show Stable Master Pins", "stable master pins on the world map and minimap",
        "Show Pet Pins on World Map", "tameable pet locations on the world map", "All Pet Pins",
        "Rare Pet Pins", "Elite Pet Pins", "Rare and Elite Pet Pins", "Disable Pet Pins",
        "Show Pet Pins on Minimap", "nearby tameable pets on the minimap",
    },
}

local scannedFiles = 0
for path, literals in pairs(auditedLiterals) do
    local file = assert(io.open(path, "rb"), "cannot open " .. path)
    local source = file:read("*a")
    file:close()
    scannedFiles = scannedFiles + 1
    for _, literal in ipairs(literals) do
        if source:find(literal, 1, true) then
            fail(string.format("%s still contains hard-coded text: %s", path, literal))
        end
    end
end

if #failures > 0 then
    error("locale_parity_test failed:\n  " .. table.concat(failures, "\n  "), 0)
end

print(string.format("PASS locale_parity_test: %d enUS keys present in ptBR and zhCN, no extra keys, %d runtime files free of audited literals", baseCount, scannedFiles))
