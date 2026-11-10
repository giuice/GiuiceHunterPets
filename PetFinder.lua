local addonName, addonTable = ...

if UnitClass and select(3, UnitClass("player")) ~= 3 then
    return
end

-- Pure pet finder logic (no WoW API): search index and query over the wild-pet records of
-- GHP.pet_by_zones. Reads only static data, never the stable.
local GHP = addonTable or _G.GHP or {}
_G.GHP = GHP

-- Classification filter values (saved in GHP_SavedVars.finderClass), in menu order.
-- Same semantics as the map pin filter: "rare" includes Rare Elite, "elite" includes Rare Elite.
GHP.PET_FINDER_CLASSES = { "all", "rare", "elite", "rareelite" }
GHP.PET_FINDER_DEFAULT_CLASS = "rareelite"

local CLASS_FILTERS = {
    all = nil, -- every classification
    rare = { ["Rare"] = true, ["Rare Elite"] = true },
    elite = { ["Elite"] = true, ["Rare Elite"] = true },
    rareelite = { ["Rare"] = true, ["Elite"] = true, ["Rare Elite"] = true },
}

-- Saved or requested filter value; anything unknown falls back to the default ("rareelite").
function GHP.NormalizePetFinderClass(value)
    for _, known in ipairs(GHP.PET_FINDER_CLASSES) do
        if value == known then
            return value
        end
    end
    return GHP.PET_FINDER_DEFAULT_CLASS
end

-- True when the record has a usable map: a zone name and a positive uiMapID.
-- Records with an empty zone_name carry no map (or a Wowhead area ID instead of a uiMapID).
function GHP.PetHasKnownMap(record)
    return type(record) == "table"
        and type(record.zone_name) == "string" and record.zone_name ~= ""
        and type(record.zoneID) == "number" and record.zoneID > 0
end

-- True when the record lives only inside an instance (dungeon, raid, scenario): zone_name holds
-- the instance name and zoneID is 0, so it has no world map and never gets pins
-- (scrapper/area_map_resolver.py). An empty zone_name with zoneID 0 is an unknown location.
function GHP.PetIsInInstance(record)
    return type(record) == "table"
        and type(record.zone_name) == "string" and record.zone_name ~= ""
        and record.zoneID == 0
end

-- uiMapID that "Show on map" opens for the record, or nil when its location is unknown: the record
-- has no usable map (GHP.PetHasKnownMap) or mapExists(zoneID) is false (a uiMapID the client does
-- not know). mapExists is injected (C_Map.GetMapInfo in the game) so the decision stays testable.
function GHP.ResolvePetFinderMapID(record, mapExists)
    if not GHP.PetHasKnownMap(record) then
        return nil
    end
    if mapExists and not mapExists(record.zoneID) then
        return nil
    end
    return record.zoneID
end

-- The chosen pet on its map: the records of mapRecords (the records of record.zoneID) with the
-- same NpcId and zoneID as record, or just record when it has no NpcId or none matches.
function GHP.GetPetFinderMapRecords(mapRecords, record)
    local result = {}
    if record.NpcId ~= nil then
        for _, other in ipairs(mapRecords or {}) do
            if other.NpcId == record.NpcId and other.zoneID == record.zoneID then
                table.insert(result, other)
            end
        end
    end
    if #result == 0 then
        result[1] = record
    end
    return result
end

local function Lower(value)
    return type(value) == "string" and value:lower() or ""
end

-- Builds the search index once: the records sorted by name, then zone (references, not copies),
-- and one lower-cased search key per record (name, family name and zone name, or
-- unknownZoneLabel for records without a zone, as the finder displays it).
function GHP.BuildPetFinderIndex(records, unknownZoneLabel)
    local entries = {}
    for i, record in ipairs(records or {}) do
        local family = type(record.family) == "table" and record.family[2] or nil
        local zone = record.zone_name
        if type(zone) ~= "string" or zone == "" then
            zone = unknownZoneLabel
        end
        entries[i] = {
            record = record,
            name = Lower(record.name),
            zone = Lower(zone),
            npcId = tonumber(record.NpcId) or 0,
            position = i,
            key = Lower(record.name) .. "\n" .. Lower(family) .. "\n" .. Lower(zone),
        }
    end

    table.sort(entries, function(a, b)
        if a.name ~= b.name then return a.name < b.name end
        if a.zone ~= b.zone then return a.zone < b.zone end
        if a.npcId ~= b.npcId then return a.npcId < b.npcId end
        return a.position < b.position
    end)

    local index = { records = {}, keys = {}, classes = {} }
    for i, entry in ipairs(entries) do
        index.records[i] = entry.record
        index.keys[i] = entry.key
        index.classes[i] = entry.record.class
    end
    return index
end

-- Records matching text (case-insensitive plain substring of name, family or zone; empty text
-- matches all) and the classification filter (nil or unknown: the default), in index order
-- (by name, then zone). Returns a new array of the original record tables.
function GHP.QueryPetFinder(index, text, classFilter)
    local results = {}
    if not index then
        return results
    end

    local allowed = CLASS_FILTERS[GHP.NormalizePetFinderClass(classFilter)]
    local needle = type(text) == "string" and text:match("^%s*(.-)%s*$"):lower() or ""
    if needle == "" then
        needle = nil
    end

    local records, keys, classes = index.records, index.keys, index.classes
    local find = string.find
    local count = 0
    for i = 1, #records do
        if (not allowed or allowed[classes[i]]) and (not needle or find(keys[i], needle, 1, true)) then
            count = count + 1
            results[count] = records[i]
        end
    end
    return results
end

-- Index over GHP.pet_by_zones, built on first use (Data.lua loads after most files) and rebuilt
-- only when that table is replaced. Returns nil while the data is not loaded.
function GHP.GetPetFinderIndex(unknownZoneLabel)
    local records = GHP.pet_by_zones
    if not records then
        return nil
    end
    if GHP.petFinderIndexSource ~= records then
        GHP.petFinderIndex = GHP.BuildPetFinderIndex(records, unknownZoneLabel)
        GHP.petFinderIndexSource = records
    end
    return GHP.petFinderIndex
end
