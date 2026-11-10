local addonName, addonTable = ...

if UnitClass and select(3, UnitClass("player")) ~= 3 then
    return
end

local GHP = addonTable or _G.GHP or {}
_G.GHP = GHP

local pinSettingsTableOptions = {
    [1] = "allpets",
    [2] = "rarepets",
    [3] = "elitepets",
    [4] = "nopets",
    [5] = "rareelitepets",
}

local function IsRareClassification(classification)
    return classification == "Rare" or classification == "Rare Elite"
end

local function IsEliteClassification(classification)
    return classification == "Elite" or classification == "Rare Elite"
end

local function IsRareOrEliteClassification(classification)
    return classification == "Rare"
        or classification == "Elite"
        or classification == "Rare Elite"
end

function GHP.BuildMapPetIndex(pets)
    local index = {}

    for _, petData in ipairs(pets or {}) do
        if petData.zoneID then
            index[petData.zoneID] = index[petData.zoneID] or {}
            table.insert(index[petData.zoneID], petData)
        end
    end

    return index
end

function GHP.GetPetsForMap(index, mapID, settingValue)
    if not mapID or settingValue == 4 then
        return {}
    end

    local setting = pinSettingsTableOptions[settingValue or 1]
    local petsForMap = index and index[mapID] or {}
    local filteredPets = {}

    for _, petData in ipairs(petsForMap) do
        if setting == "allpets"
            or (setting == "rarepets" and IsRareClassification(petData.class))
            or (setting == "elitepets" and IsEliteClassification(petData.class))
            or (setting == "rareelitepets" and IsRareOrEliteClassification(petData.class)) then
            table.insert(filteredPets, petData)
        end
    end

    return filteredPets
end

-- Label source for each classification, keyed by the lower-case, space-free form of the Data.lua
-- class ("Normal", "Rare", "Elite", "Rare Elite") or the UnitClassification token.
-- `global` is a Blizzard global string, `key` a GiuiceHunterPets locale key.
local CLASSIFICATION_LABELS = {
    normal = { key = "NORMAL" },
    rare = { global = "MAP_LEGEND_RARE" },
    elite = { global = "ELITE" },
    rareelite = { global = "MAP_LEGEND_RAREELITE" },
    worldboss = { global = "MAP_LEGEND_WORLDBOSS" },
    trivial = { key = "CLASSIFICATION_TRIVIAL" },
    minus = { key = "CLASSIFICATION_MINOR" },
}

-- Readable, localised label for a Data.lua class or a UnitClassification token; UNKNOWN for anything else.
function GHP.GetClassificationLabel(classification)
    local source
    if type(classification) == "string" and not (issecretvalue and issecretvalue(classification)) then
        source = CLASSIFICATION_LABELS[(classification:lower():gsub(" ", ""))]
    end
    if source and source.global then
        return _G[source.global] or UNKNOWN
    elseif source then
        return LibStub("AceLocale-3.0"):GetLocale("GiuiceHunterPets")[source.key]
    end
    return UNKNOWN
end

-- Locale keys of the diet tokens used in GHP.FAMILY_DATA.
local DIET_LABEL_KEYS = {
    ["Meat"] = "DIET_MEAT",
    ["Fish"] = "DIET_FISH",
    ["Raw Meat"] = "DIET_RAW_MEAT",
    ["Raw Fish"] = "DIET_RAW_FISH",
    ["Cheese"] = "DIET_CHEESE",
    ["Bread"] = "DIET_BREAD",
    ["Fungus"] = "DIET_FUNGUS",
    ["Fruit"] = "DIET_FRUIT",
}

-- Localises a family diet ("Meat, Fish, ..." in English); tokens without a locale key stay in English.
function GHP.GetDietLabel(dietText)
    local L = LibStub("AceLocale-3.0"):GetLocale("GiuiceHunterPets")
    local labels = {}
    for token in (dietText or ""):gmatch("[^,]+") do
        token = token:match("^%s*(.-)%s*$")
        local key = DIET_LABEL_KEYS[token]
        table.insert(labels, key and L[key] or token)
    end
    return table.concat(labels, ", ")
end

-- True when familyID (a creature family ID: UnitCreatureFamily's second return or a Data.lua family[1])
-- is flagged exotic in GHP.FAMILY_DATA; false for nil, secret, unknown or non-exotic IDs.
-- Locale independent: the family name is never compared.
function GHP.IsExoticFamily(familyID)
    if (issecretvalue and issecretvalue(familyID)) or type(familyID) ~= "number" then
        return false
    end
    local familyInfo = GHP.FAMILY_DATA and GHP.FAMILY_DATA[familyID]
    return familyInfo ~= nil and familyInfo.exotic == 1
end

-- Groups the records of one map (e.g. the result of GHP.GetPetsForMap) into one pin entry per pet.
-- Records sharing an NpcId are one pet: their coordinates are merged and identical ones dropped.
-- Each entry is { petData = first record, coords = { { x, y }, ... } (0-100 map units),
-- x, y = representative spawn point, representativeIndex = its position in coords }.
-- The representative point is the spawn point closest to the centroid of the pet's coordinates
-- (first one on ties), so the pin sits in the densest area and on a real spawn point.
-- Entries keep the order in which each pet first appears; pets without coordinates are skipped.
function GHP.BuildMapPinEntries(pets)
    local entries = {}
    local entriesByNpcId = {}
    local seenCoords = {}

    for _, petData in ipairs(pets or {}) do
        local npcId = petData.NpcId or petData.id
        local entry = npcId and entriesByNpcId[npcId]
        if not entry then
            entry = { petData = petData, coords = {} }
            seenCoords[entry] = {}
            table.insert(entries, entry)
            if npcId then
                entriesByNpcId[npcId] = entry
            end
        end

        for _, coord in ipairs(petData.coords or {}) do
            local x, y = tonumber(coord[1]), tonumber(coord[2])
            if x and y then
                local key = x .. ":" .. y
                if not seenCoords[entry][key] then
                    seenCoords[entry][key] = true
                    table.insert(entry.coords, { x, y })
                end
            end
        end
    end

    local result = {}
    for _, entry in ipairs(entries) do
        local count = #entry.coords
        if count > 0 then
            local sumX, sumY = 0, 0
            for _, coord in ipairs(entry.coords) do
                sumX, sumY = sumX + coord[1], sumY + coord[2]
            end
            local centerX, centerY = sumX / count, sumY / count

            local bestIndex, bestDistance
            for i, coord in ipairs(entry.coords) do
                local dx, dy = coord[1] - centerX, coord[2] - centerY
                local distance = dx * dx + dy * dy
                if not bestDistance or distance < bestDistance then
                    bestIndex, bestDistance = i, distance
                end
            end

            entry.representativeIndex = bestIndex
            entry.x, entry.y = entry.coords[bestIndex][1], entry.coords[bestIndex][2]
            table.insert(result, entry)
        end
    end

    return result
end

function GHP.BuildTameableCreatureIndex(pets)
    local index = {}

    for _, petData in ipairs(pets or {}) do
        local npcId = petData.NpcId or petData.id
        if npcId then
            index[npcId] = true
        end
    end

    return index
end

-- Map the player is on, for pin lookups in `index` (a table keyed by zone mapID).
-- Returns nil inside instances: there is no pin data there, and in Midnight map and
-- position APIs are restricted on instance maps, so pin code must do nothing there.
-- Caves, buildings and city districts report a child map, so walk up to the first map
-- that has entries in `index`, stopping at zone level.
function GHP.GetPlayerPinMapID(index)
    if IsInInstance() then
        return nil
    end

    local mapID = C_Map.GetBestMapForUnit("player")
    if not mapID or (issecretvalue and issecretvalue(mapID)) then
        return nil
    end

    while not (index and index[mapID]) do
        local info = C_Map.GetMapInfo(mapID)
        if not info or info.mapType <= Enum.UIMapType.Zone or not info.parentMapID or info.parentMapID == 0 then
            break
        end
        mapID = info.parentMapID
    end

    return mapID
end
