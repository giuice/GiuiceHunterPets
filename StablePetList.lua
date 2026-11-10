local addonName, GHP = ...

if UnitClass and select(3, UnitClass("player")) ~= 3 then
    return
end

GHP = GHP or _G.GHP or {}
GHP.utils = GHP.utils or {}

local L = LibStub("AceLocale-3.0"):GetLocale("GiuiceHunterPets")
local UNLOADED_MESSAGE = L["STABLE_UNLOADED"]
local EMPTY_MESSAGE = L["STABLE_EMPTY"]

function GHP.utils.GetStablePetListState(stabledPets, isAtStableMaster)
    if stabledPets and #stabledPets > 0 then
        return {
            status = "loaded",
            pets = stabledPets,
            message = nil,
        }
    end

    if isAtStableMaster and stabledPets then
        return {
            status = "empty",
            pets = {},
            message = EMPTY_MESSAGE,
        }
    end

    return {
        status = "unloaded",
        pets = {},
        message = UNLOADED_MESSAGE,
    }
end

local function LowerText(value)
    return tostring(value or ""):lower()
end

-- selectedFamilies is a set { [familyName] = true }; nil or empty means every family.
function GHP.utils.FilterStablePets(pets, searchText, searchType, selectedFamilies)
    local hasFamilyFilter = selectedFamilies ~= nil and next(selectedFamilies) ~= nil
    if (not searchText or searchText == "") and not hasFamilyFilter then
        return pets
    end

    local needle = searchText and searchText ~= "" and searchText:lower() or nil
    local filteredPets = {}

    for _, pet in ipairs(pets) do
        local value
        if searchType == "family" then
            value = pet.familyName
        elseif searchType == "level" then
            value = pet.level
        else
            value = pet.name
        end

        local familyMatches = not hasFamilyFilter or (pet.familyName ~= nil and selectedFamilies[pet.familyName] == true)
        if familyMatches and (not needle or LowerText(value):find(needle, 1, true)) then
            table.insert(filteredPets, pet)
        end
    end

    return filteredPets
end

local SEARCH_MODES = { name = true, family = true, level = true }

-- Saved search mode read back from GHP_SavedVars; anything unknown falls back to "name".
function GHP.utils.NormalizeSearchMode(mode)
    if type(mode) == "string" and SEARCH_MODES[mode] then
        return mode
    end
    return "name"
end

local function GetPetKey(pet)
    return pet.petNumber or pet.slotID
end

local function ActiveSlotOrder(a, b)
    local slotA = type(a.slotID) == "number" and a.slotID or math.huge
    local slotB = type(b.slotID) == "number" and b.slotID or math.huge
    return slotA < slotB
end

-- Active pets first (by slot, copied and marked isActive), then stabled pets in API order.
-- A pet returned by both lists (same petNumber, else same slotID) appears once, as active.
function GHP.utils.MergeActiveAndStabledPets(activePets, stabledPets)
    local merged = {}
    local seen = {}

    local active = {}
    for _, pet in ipairs(activePets or {}) do
        local copy = {}
        for key, value in pairs(pet) do
            copy[key] = value
        end
        copy.isActive = true
        table.insert(active, copy)
    end
    table.sort(active, ActiveSlotOrder)

    for _, pet in ipairs(active) do
        local key = GetPetKey(pet)
        if key == nil or not seen[key] then
            if key ~= nil then seen[key] = true end
            table.insert(merged, pet)
        end
    end

    for _, pet in ipairs(stabledPets or {}) do
        local key = GetPetKey(pet)
        if key == nil or not seen[key] then
            if key ~= nil then seen[key] = true end
            table.insert(merged, pet)
        end
    end

    return merged
end

-- Sorted list of the distinct family names among pets (choices for the family filter).
function GHP.utils.GetPetFamilies(pets)
    local families, seen = {}, {}
    for _, pet in ipairs(pets or {}) do
        local family = pet.familyName
        if type(family) == "string" and family ~= "" and not seen[family] then
            seen[family] = true
            table.insert(families, family)
        end
    end
    table.sort(families, function(a, b)
        local lowerA, lowerB = a:lower(), b:lower()
        if lowerA == lowerB then
            return a < b
        end
        return lowerA < lowerB
    end)
    return families
end

-- Drops selected families that are no longer among the choices; returns true if any was dropped.
function GHP.utils.PruneFamilySelection(selectedFamilies, families)
    local present = {}
    for _, family in ipairs(families or {}) do
        present[family] = true
    end
    local changed = false
    for family in pairs(selectedFamilies) do
        if not present[family] then
            selectedFamilies[family] = nil
            changed = true
        end
    end
    return changed
end

local function IsValidActivePetSlot(slotID, maxSlots)
    return type(slotID) == "number" and slotID >= 1 and slotID <= maxSlots and math.floor(slotID) == slotID
end

function GHP.utils.IndexActivePetsBySlot(activePets, maxSlots)
    local petsBySlot = {}

    for _, pet in ipairs(activePets or {}) do
        if pet and IsValidActivePetSlot(pet.slotID, maxSlots or 0) then
            petsBySlot[pet.slotID] = pet
        end
    end

    return petsBySlot
end

local function AppendAbilities(target, abilities)
    for _, abilityID in ipairs(abilities or {}) do
        table.insert(target, abilityID)
    end
end

function GHP.utils.GetPetDisplayAbilities(petInfo)
    local abilities = {}

    if not petInfo then
        return abilities
    end

    if petInfo.abilities and #petInfo.abilities > 0 then
        AppendAbilities(abilities, petInfo.abilities)
        return abilities
    end

    AppendAbilities(abilities, petInfo.petAbilities)
    AppendAbilities(abilities, petInfo.specAbilities)

    return abilities
end
