package.path = "./?.lua;" .. package.path

-- Pure pet finder query (PetFinder.lua): AC-001 (text search), AC-003 (classification filter
-- and default), AC-028 finder part (results independent of the stable).

local GHP = {}
_G.GHP = GHP

dofile("PetFinder.lua")

local failures = {}
local function fail(message) table.insert(failures, message) end
local function assertEqual(actual, expected, label)
    if actual ~= expected then
        fail(string.format("%s: expected %s, got %s", label, tostring(expected), tostring(actual)))
    end
end

-- Names of the returned records, in order, joined for compact comparisons.
local function Names(results)
    local names = {}
    for i, record in ipairs(results) do
        names[i] = record.name .. "@" .. record.zone_name
    end
    return table.concat(names, ", ")
end

local function Record(name, zone, zoneID, class, familyID, familyName, npcId)
    return {
        zone_name = zone, zoneID = zoneID, name = name, minlevel = 10, maxlevel = 12, class = class,
        family = { familyID, familyName }, displayId = 0, NpcId = npcId, coords = { { 50, 50 } },
    }
end

-- Fixture records (AC-001 / AC-003), deliberately not in sorted order.
local records = {
    Record("Thistle Boar", "Elwynn Forest", 37, "Normal", 5, "Boar", 1),
    Record("Blackrock Worg", "Redridge Mountains", 49, "Elite", 1, "Wolf", 2),
    Record("Ironfur Bear", "Blackrock Mountain", 33, "Rare", 4, "Bear", 3),
    Record("Ashmane Boar", "Blasted Lands", 17, "Rare Elite", 5, "Boar", 4),
    Record("Loque'nahak", "Sholazar Basin", 119, "Rare", 46, "Spirit Beast", 5),
    Record("Ember Worg", "Burning Steppes", 36, "Normal", 1, "Wolf", 6),
    Record("Lost Kitten", "", 0, "Elite", 2, "Cat", 7),
    Record("Thistle Boar", "Dun Morogh", 27, "Normal", 5, "Boar", 8),
    Record("Mountain Boar", "Loch Modan", 48, "Elite", 5, "Boar", 9),
}
local recordsBefore = Names(records)

local index = GHP.BuildPetFinderIndex(records, "Unknown location")

-- AC-001: name, zone or family contains the text, case-insensitively; order by name, then zone.
assertEqual(Names(GHP.QueryPetFinder(index, "boar", "all")),
    "Ashmane Boar@Blasted Lands, Mountain Boar@Loch Modan, Thistle Boar@Dun Morogh, Thistle Boar@Elwynn Forest",
    "boar (name and family)")
assertEqual(Names(GHP.QueryPetFinder(index, "BOAR", "all")), Names(GHP.QueryPetFinder(index, "boar", "all")),
    "case-insensitive search")
assertEqual(Names(GHP.QueryPetFinder(index, "Blackrock", "all")),
    "Blackrock Worg@Redridge Mountains, Ironfur Bear@Blackrock Mountain",
    "Blackrock (name and zone)")
assertEqual(Names(GHP.QueryPetFinder(index, "spirit beast", "all")), "Loque'nahak@Sholazar Basin",
    "family name")
assertEqual(Names(GHP.QueryPetFinder(index, "wolf", "all")),
    "Blackrock Worg@Redridge Mountains, Ember Worg@Burning Steppes", "family Wolf")
assertEqual(Names(GHP.QueryPetFinder(index, "  wolf  ", "all")), Names(GHP.QueryPetFinder(index, "wolf", "all")),
    "surrounding spaces ignored")
assertEqual(#GHP.QueryPetFinder(index, "no such pet", "all"), 0, "no match gives an empty list")
-- Lua pattern characters are matched literally.
assertEqual(Names(GHP.QueryPetFinder(index, "loque'", "all")), "Loque'nahak@Sholazar Basin", "apostrophe")
assertEqual(#GHP.QueryPetFinder(index, "%a", "all"), 0, "pattern characters are literal")
-- Records without a zone are listed and match the unknown-location label shown for them.
assertEqual(Names(GHP.QueryPetFinder(index, "kitten", "all")), "Lost Kitten@", "unknown-zone record listed")
assertEqual(Names(GHP.QueryPetFinder(index, "unknown loc", "all")), "Lost Kitten@", "unknown-location label searchable")

-- Empty text returns everything the filter allows, sorted by name then zone.
assertEqual(#GHP.QueryPetFinder(index, "", "all"), #records, "empty text, all")
assertEqual(#GHP.QueryPetFinder(index, nil, "all"), #records, "nil text, all")
assertEqual(Names(GHP.QueryPetFinder(index, "", "all")),
    "Ashmane Boar@Blasted Lands, Blackrock Worg@Redridge Mountains, Ember Worg@Burning Steppes, "
    .. "Ironfur Bear@Blackrock Mountain, Loque'nahak@Sholazar Basin, Lost Kitten@, Mountain Boar@Loch Modan, "
    .. "Thistle Boar@Dun Morogh, Thistle Boar@Elwynn Forest",
    "all records sorted by name then zone")

-- AC-003: classification filter values with the map filter semantics.
assertEqual(Names(GHP.QueryPetFinder(index, "", "rare")),
    "Ashmane Boar@Blasted Lands, Ironfur Bear@Blackrock Mountain, Loque'nahak@Sholazar Basin",
    "rare includes Rare Elite")
assertEqual(Names(GHP.QueryPetFinder(index, "", "elite")),
    "Ashmane Boar@Blasted Lands, Blackrock Worg@Redridge Mountains, Lost Kitten@, Mountain Boar@Loch Modan",
    "elite includes Rare Elite")
local rareAndElite = GHP.QueryPetFinder(index, "", "rareelite")
assertEqual(Names(rareAndElite),
    "Ashmane Boar@Blasted Lands, Blackrock Worg@Redridge Mountains, Ironfur Bear@Blackrock Mountain, "
    .. "Loque'nahak@Sholazar Basin, Lost Kitten@, Mountain Boar@Loch Modan",
    "rare and elite")
for _, record in ipairs(rareAndElite) do
    if record.class ~= "Rare" and record.class ~= "Elite" and record.class ~= "Rare Elite" then
        fail("rare and elite returned a " .. tostring(record.class) .. " record")
    end
end
assertEqual(Names(GHP.QueryPetFinder(index, "boar", "rareelite")),
    "Ashmane Boar@Blasted Lands, Mountain Boar@Loch Modan", "text and classification combined")

-- Default filter is Rare and Elite; nil or unknown filter values use it.
assertEqual(GHP.PET_FINDER_DEFAULT_CLASS, "rareelite", "default classification filter")
assertEqual(Names(GHP.QueryPetFinder(index, "", nil)), Names(rareAndElite), "nil filter uses the default")
assertEqual(Names(GHP.QueryPetFinder(index, "", "bogus")), Names(rareAndElite), "unknown filter uses the default")
assertEqual(GHP.NormalizePetFinderClass(nil), "rareelite", "normalize nil")
assertEqual(GHP.NormalizePetFinderClass("bogus"), "rareelite", "normalize unknown")
assertEqual(GHP.NormalizePetFinderClass(5), "rareelite", "normalize non-string")
for _, value in ipairs({ "all", "rare", "elite", "rareelite" }) do
    assertEqual(GHP.NormalizePetFinderClass(value), value, "normalize " .. value)
end
assertEqual(#GHP.PET_FINDER_CLASSES, 4, "four classification choices")

-- The records are not copied or modified: results hold the original tables.
assertEqual(Names(records), recordsBefore, "input order unchanged")
local found = GHP.QueryPetFinder(index, "loque", "all")[1]
assertEqual(found, records[5], "result is the original record table")

-- Each query returns a new array, so earlier results stay valid.
local first = GHP.QueryPetFinder(index, "boar", "all")
local second = GHP.QueryPetFinder(index, "wolf", "all")
assertEqual(#first, 4, "earlier result kept")
assertEqual(first ~= second, true, "new result array per query")

-- Missing or empty input.
assertEqual(#GHP.QueryPetFinder(GHP.BuildPetFinderIndex(nil), "", "all"), 0, "nil records")
assertEqual(#GHP.QueryPetFinder(nil, "", "all"), 0, "nil index")

-- Lazy index over GHP.pet_by_zones: nil until the data exists, rebuilt only when the table changes.
GHP.pet_by_zones = nil
assertEqual(GHP.GetPetFinderIndex("Unknown location"), nil, "no data yet")
GHP.pet_by_zones = records
local lazy = GHP.GetPetFinderIndex("Unknown location")
assertEqual(lazy ~= nil, true, "index built from pet_by_zones")
assertEqual(GHP.GetPetFinderIndex("Unknown location"), lazy, "index cached")
GHP.pet_by_zones = { records[1] }
assertEqual(GHP.GetPetFinderIndex("Unknown location") ~= lazy, true, "index rebuilt for new data")
assertEqual(#GHP.QueryPetFinder(GHP.GetPetFinderIndex("Unknown location"), "", "all"), 1, "rebuilt index content")

-- AC-028 (finder part): results do not depend on the stable. The query has no stable input, and
-- any C_StableInfo state gives the same result.
local baseline = Names(GHP.QueryPetFinder(index, "boar", "all"))
_G.C_StableInfo = {
    GetStabledPetList = function() return { { name = "Thistle Boar", familyName = "Boar", slotID = 6 } } end,
    GetActivePetList = function() return { { name = "Ashmane Boar", familyName = "Boar", slotID = 1 } } end,
    IsAtStableMaster = function() return true end,
}
assertEqual(Names(GHP.QueryPetFinder(index, "boar", "all")), baseline, "same results with a full stable")
_G.C_StableInfo = { GetStabledPetList = function() return nil end, GetActivePetList = function() return {} end }
assertEqual(Names(GHP.QueryPetFinder(index, "boar", "all")), baseline, "same results with an unloaded stable")
_G.C_StableInfo = nil
assertEqual(Names(GHP.QueryPetFinder(index, "boar", "all")), baseline, "same results without the stable API")
local source = assert(io.open("PetFinder.lua", "rb")):read("*a")
if source:find("C_StableInfo", 1, true) or source:find("GetStabledPetList", 1, true) then
    fail("PetFinder.lua must not read the stable")
end

-- GHP.PetHasKnownMap: a zone name and a positive uiMapID.
assertEqual(GHP.PetHasKnownMap(records[1]), true, "known map")
assertEqual(GHP.PetHasKnownMap(records[7]), false, "empty zone name and zoneID 0")
assertEqual(GHP.PetHasKnownMap({ zone_name = "", zoneID = 1234 }), false, "empty zone name with an area ID")
assertEqual(GHP.PetHasKnownMap({ zone_name = "Somewhere", zoneID = 0 }), false, "zoneID 0")
assertEqual(GHP.PetHasKnownMap({ zone_name = "Somewhere" }), false, "missing zoneID")
assertEqual(GHP.PetHasKnownMap({ zone_name = "Somewhere", zoneID = "12" }), false, "non-number zoneID")
assertEqual(GHP.PetHasKnownMap(nil), false, "nil record")

-- GHP.ResolvePetFinderMapID ("Show on map" decision, AC-004): nil means "Unknown location".
local clientMaps = { [37] = true, [27] = true }
local function MapExists(mapID) return clientMaps[mapID] == true end
assertEqual(GHP.ResolvePetFinderMapID(records[1], MapExists), 37, "known map resolves to its zoneID")
assertEqual(GHP.ResolvePetFinderMapID(records[7], MapExists), nil, "empty zone name and zoneID 0")
assertEqual(GHP.ResolvePetFinderMapID({ zone_name = "", zoneID = 37 }, MapExists), nil, "empty zone name")
assertEqual(GHP.ResolvePetFinderMapID({ zone_name = "Elwynn Forest", zoneID = 0 }, MapExists), nil, "zoneID 0")
assertEqual(GHP.ResolvePetFinderMapID(nil, MapExists), nil, "nil record")
assertEqual(GHP.ResolvePetFinderMapID(records[2], MapExists), nil, "map the client does not know")
assertEqual(GHP.ResolvePetFinderMapID(records[2]), 49, "no predicate: data check only")

-- Instance-only pets: zone_name is the instance name and zoneID is 0 (no world map).
local raidPet = Record("Chromaggus", "Blackwing Lair", 0, "Elite", 45, "Core Hound", 14020)
local lostPet = Record("Lost Kitten", "", 0, "Elite", 2, "Cat", 7)
assertEqual(GHP.PetIsInInstance(raidPet), true, "instance name with zoneID 0")
assertEqual(GHP.PetIsInInstance(lostPet), false, "empty zone name: unknown location, not an instance")
assertEqual(GHP.PetIsInInstance(records[1]), false, "record with a map")
assertEqual(GHP.PetIsInInstance({ zone_name = "", zoneID = 1234 }), false, "area ID without a name")
assertEqual(GHP.PetIsInInstance({ zone_name = "Blackwing Lair" }), false, "missing zoneID")
assertEqual(GHP.PetIsInInstance(nil), false, "nil record")
assertEqual(GHP.PetHasKnownMap(raidPet), false, "instance pet has no known map")
assertEqual(GHP.ResolvePetFinderMapID(raidPet, function() return true end), nil, "instance pet never opens a map")
local instanceIndex = GHP.BuildPetFinderIndex({ records[1], raidPet, lostPet }, "Unknown location")
assertEqual(Names(GHP.QueryPetFinder(instanceIndex, "blackwing", "all")), "Chromaggus@Blackwing Lair",
    "instance name searchable")
assertEqual(Names(GHP.QueryPetFinder(instanceIndex, "unknown loc", "all")), "Lost Kitten@",
    "instance pet does not match the unknown-location label")

-- GHP.GetPetFinderMapRecords: every record of the same NpcId on the same map.
local spawnA = { zone_name = "Elwynn Forest", zoneID = 37, name = "Pet", NpcId = 100, coords = { { 1, 1 } } }
local spawnB = { zone_name = "Elwynn Forest", zoneID = 37, name = "Pet", NpcId = 100, coords = { { 2, 2 } } }
local otherPet = { zone_name = "Elwynn Forest", zoneID = 37, name = "Other", NpcId = 101, coords = { { 3, 3 } } }
local elsewhere = { zone_name = "Dun Morogh", zoneID = 27, name = "Pet", NpcId = 100, coords = { { 4, 4 } } }
local sameMap = GHP.GetPetFinderMapRecords({ spawnA, otherPet, spawnB, elsewhere }, spawnB)
assertEqual(#sameMap, 2, "same pet records on the map")
assertEqual(sameMap[1], spawnA, "first matching record")
assertEqual(sameMap[2], spawnB, "second matching record")
assertEqual(GHP.GetPetFinderMapRecords(nil, spawnA)[1], spawnA, "no map records: the record itself")
local noNpc = { zone_name = "Elwynn Forest", zoneID = 37, name = "No id", coords = { { 5, 5 } } }
local noNpcResult = GHP.GetPetFinderMapRecords({ spawnA, noNpc }, noNpc)
assertEqual(#noNpcResult == 1 and noNpcResult[1] == noNpc, true, "record without NpcId: only itself")

-- Performance smoke check: a 7,500-record index answers a query quickly.
local big = {}
for i = 1, 7500 do
    big[i] = Record("Pet " .. i, "Zone " .. (i % 120), i % 120 + 1, (i % 3 == 0) and "Rare" or "Normal", i % 60, "Family " .. (i % 60), i)
end
local bigIndex = GHP.BuildPetFinderIndex(big, "Unknown location")
local started = os.clock()
for _ = 1, 20 do
    GHP.QueryPetFinder(bigIndex, "zone 1", "all")
end
local perQuery = (os.clock() - started) / 20
if perQuery > 0.05 then
    fail(string.format("query over 7,500 records took %.3f s", perQuery))
end

if #failures > 0 then
    error("pet_finder_test failed:\n  " .. table.concat(failures, "\n  "), 0)
end

print(string.format("PASS pet_finder_test: search, classification filter, stable independence (%.2f ms per 7,500-record query)", perQuery * 1000))
