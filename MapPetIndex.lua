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
    return classification == "Rare"
end

local function IsEliteClassification(classification)
    return classification == "Elite"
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
