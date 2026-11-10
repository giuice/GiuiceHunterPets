package.path = "./?.lua;" .. package.path

local GHP = {}
_G.GHP = GHP

dofile("MapPetIndex.lua")

local function assertEqual(actual, expected, label)
    if actual ~= expected then
        error(string.format("%s: expected %s, got %s", label, tostring(expected), tostring(actual)), 2)
    end
end

local function assertTableLength(value, expected, label)
    if type(value) ~= "table" then
        error(label .. ": expected table", 2)
    end
    if #value ~= expected then
        error(string.format("%s: expected length %d, got %d", label, expected, #value), 2)
    end
end

local pets = {
    { zoneID = 1, name = "Common Cat", class = "Normal", family = { 1, "Cat" }, coords = { { 10, 20 } } },
    { zoneID = 1, name = "Rare Wolf", class = "Rare", family = { 2, "Wolf" }, coords = { { 30, 40 } } },
    { zoneID = 1, name = "Elite Bear", class = "Elite", family = { 3, "Bear" }, coords = { { 50, 60 } } },
    { zoneID = 1, name = "Rare Elite Spirit Beast", class = "Rare Elite", family = { 46, "Spirit Beast" }, coords = { { 55, 65 } } },
    { zoneID = 2, name = "Other Zone", class = "Rare", family = { 4, "Fox" }, coords = { { 70, 80 } } },
}

local index = GHP.BuildMapPetIndex(pets)

local allPets = GHP.GetPetsForMap(index, 1, 1)
assertTableLength(allPets, 4, "allPets")
assertEqual(allPets[1].name, "Common Cat", "allPets first")

local rarePets = GHP.GetPetsForMap(index, 1, 2)
assertTableLength(rarePets, 2, "rarePets")
assertEqual(rarePets[1].name, "Rare Wolf", "rarePets first")
assertEqual(rarePets[2].name, "Rare Elite Spirit Beast", "rarePets second")

local elitePets = GHP.GetPetsForMap(index, 1, 3)
assertTableLength(elitePets, 2, "elitePets")
assertEqual(elitePets[1].name, "Elite Bear", "elitePets first")
assertEqual(elitePets[2].name, "Rare Elite Spirit Beast", "elitePets second")

local rareElitePets = GHP.GetPetsForMap(index, 1, 5)
assertTableLength(rareElitePets, 3, "rareElitePets")
assertEqual(rareElitePets[1].name, "Rare Wolf", "rareElitePets first")
assertEqual(rareElitePets[2].name, "Elite Bear", "rareElitePets second")
assertEqual(rareElitePets[3].name, "Rare Elite Spirit Beast", "rareElitePets third")

local disabledPets = GHP.GetPetsForMap(index, 1, 4)
assertTableLength(disabledPets, 0, "disabledPets")

local missingMapPets = GHP.GetPetsForMap(index, 999, 1)
assertTableLength(missingMapPets, 0, "missingMapPets")

print("PASS map_pet_index_test: map indexing and filtering")

-- Pin grouping: one entry per pet, carrying all of its coordinates.
local groupedPets = {
    { zoneID = 1, NpcId = 100, name = "Many Spawns", class = "Normal", family = { 1, "Cat" },
      coords = { { 10, 10 }, { 20, 10 }, { 30, 10 }, { 20, 20 }, { 90, 90 } } },
    { zoneID = 1, NpcId = 200, name = "Single Spawn", class = "Rare", family = { 2, "Wolf" },
      coords = { { 42.5, 17.1 } } },
    { zoneID = 1, NpcId = 300, name = "Duplicates", class = "Normal", family = { 3, "Bear" },
      coords = { { 5, 5 }, { 5, 5 }, { 15, 5 }, { 5, 5 } } },
    { zoneID = 1, NpcId = 400, name = "Split Record", class = "Normal", family = { 4, "Fox" },
      coords = { { 50, 50 }, { 60, 50 } } },
    { zoneID = 1, NpcId = 400, name = "Split Record", class = "Normal", family = { 4, "Fox" },
      coords = { { 60, 50 }, { 70, 50 } } },
}

local entries = GHP.BuildMapPinEntries(groupedPets)
assertTableLength(entries, 4, "pin entries (one per NpcId)")

-- AC-008: a record with N coordinates gives one entry carrying all N.
local many = entries[1]
assertEqual(many.petData, groupedPets[1], "many petData")
assertTableLength(many.coords, 5, "many coords")
for i, coord in ipairs(groupedPets[1].coords) do
    assertEqual(many.coords[i][1], coord[1], "many coord x " .. i)
    assertEqual(many.coords[i][2], coord[2], "many coord y " .. i)
end
-- Centroid is (34, 28); the closest spawn point is (30, 10) at squared distance 340
-- versus (20, 20) at 260 -> (20, 20) wins.
assertEqual(many.x, 20, "many representative x")
assertEqual(many.y, 20, "many representative y")
assertEqual(many.representativeIndex, 4, "many representative index")

-- Single coordinate: the pin sits on it.
local single = entries[2]
assertTableLength(single.coords, 1, "single coords")
assertEqual(single.x, 42.5, "single x")
assertEqual(single.y, 17.1, "single y")
assertEqual(single.representativeIndex, 1, "single representative index")

-- Identical coordinates are de-duplicated.
local dupes = entries[3]
assertTableLength(dupes.coords, 2, "duplicate coords collapsed")
assertEqual(dupes.coords[1][1], 5, "dupes first x")
assertEqual(dupes.coords[2][1], 15, "dupes second x")

-- Two records with the same NpcId on one map are one pet with merged, de-duplicated coordinates.
local split = entries[4]
assertEqual(split.petData, groupedPets[4], "split uses the first record")
assertTableLength(split.coords, 3, "split coords merged")
assertEqual(split.coords[3][1], 70, "split merged third x")
assertEqual(split.x, 60, "split representative x (centroid 60,50)")
assertEqual(split.y, 50, "split representative y")

-- The representative point is one of the pet's coordinates and is deterministic,
-- including ties (equal distance to the centroid: the first coordinate wins).
local tiePets = {
    { zoneID = 1, NpcId = 500, name = "Tie", class = "Normal", family = { 1, "Cat" },
      coords = { { 10, 50 }, { 30, 50 } } },
}
for run = 1, 3 do
    local tieEntry = GHP.BuildMapPinEntries(tiePets)[1]
    assertEqual(tieEntry.x, 10, "tie representative x run " .. run)
    assertEqual(tieEntry.y, 50, "tie representative y run " .. run)
end

-- Records without coordinates produce no pin; an empty input gives no entries.
assertTableLength(GHP.BuildMapPinEntries({
    { zoneID = 1, NpcId = 600, name = "No Coords", class = "Normal", family = { 1, "Cat" }, coords = {} },
}), 0, "no coords")
assertTableLength(GHP.BuildMapPinEntries(nil), 0, "nil input")

print("PASS map_pet_index_test: pin grouping and representative point")
