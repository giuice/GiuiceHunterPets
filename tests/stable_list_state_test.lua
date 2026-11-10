package.path = "./?.lua;" .. package.path

local GHP = { utils = {} }
_G.GHP = GHP

-- Minimal AceLocale stub: StablePetList.lua reads its messages from the enUS base table.
local localeTable = {}
_G.LibStub = function(name)
    assert(name == "AceLocale-3.0", "unexpected LibStub library: " .. tostring(name))
    return {
        NewLocale = function(_, _, locale) return locale == "enUS" and localeTable or nil end,
        GetLocale = function() return localeTable end,
    }
end
dofile("locales/ghp-enUS.lua")

dofile("StablePetList.lua")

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

local tests = {}

function tests.nil_stabled_list_is_unloaded()
    local state = GHP.utils.GetStablePetListState(nil, false)
    assertEqual(state.status, "unloaded", "status")
    assertTableLength(state.pets, 0, "pets")
    assertEqual(state.message, "Stable data is not available right now. Full stable data may require leaving the instance or opening a stable master.", "message")
end

function tests.nil_stabled_list_is_unloaded_away_from_stable_master()
    local state = GHP.utils.GetStablePetListState(nil, false)
    assertEqual(state.status, "unloaded", "status")
    assertTableLength(state.pets, 0, "pets")
    assertEqual(state.message, "Stable data is not available right now. Full stable data may require leaving the instance or opening a stable master.", "message")
end

function tests.empty_stabled_list_at_stable_master_is_empty()
    local state = GHP.utils.GetStablePetListState({}, true)
    assertEqual(state.status, "empty", "status")
    assertTableLength(state.pets, 0, "pets")
    assertEqual(state.message, "No stable pets were returned for this hunter.", "message")
end

function tests.empty_stabled_list_is_unloaded_away_from_stable_master()
    local state = GHP.utils.GetStablePetListState({}, false)
    assertEqual(state.status, "unloaded", "status")
    assertTableLength(state.pets, 0, "pets")
    assertEqual(state.message, "Stable data is not available right now. Full stable data may require leaving the instance or opening a stable master.", "message")
end

function tests.stabled_pets_take_priority()
    local stabledPets = {
        { name = "Stable One", familyName = "Bear", level = 70 },
    }
    local state = GHP.utils.GetStablePetListState(stabledPets, false)
    assertEqual(state.status, "loaded", "status")
    assertTableLength(state.pets, 1, "pets")
    assertEqual(state.message, nil, "message")
end

function tests.search_does_not_reveal_pets_when_stable_is_unloaded()
    local state = GHP.utils.GetStablePetListState({}, false)
    local filteredPets = GHP.utils.FilterStablePets(state.pets, "Active", "name")
    assertTableLength(filteredPets, 0, "filteredPets")
end

function tests.filters_by_name_family_and_level_safely()
    local pets = {
        { name = "Shadow", familyName = "Spirit Beast", level = 70 },
        { name = "Bark", familyName = "Wolf", level = 65 },
        { name = nil, familyName = nil, level = nil },
    }

    local byName = GHP.utils.FilterStablePets(pets, "sha", "name")
    assertTableLength(byName, 1, "byName")
    assertEqual(byName[1].name, "Shadow", "byName first")

    local byFamily = GHP.utils.FilterStablePets(pets, "wolf", "family")
    assertTableLength(byFamily, 1, "byFamily")
    assertEqual(byFamily[1].name, "Bark", "byFamily first")

    local byLevel = GHP.utils.FilterStablePets(pets, "70", "level")
    assertTableLength(byLevel, 1, "byLevel")
    assertEqual(byLevel[1].name, "Shadow", "byLevel first")
end

function tests.active_pets_are_indexed_by_slot_id()
    local activePets = {
        { name = "Slot One", slotID = 1 },
        { name = "Slot Four", slotID = 4 },
    }

    local petsBySlot = GHP.utils.IndexActivePetsBySlot(activePets, 5)
    assertEqual(petsBySlot[1].name, "Slot One", "slot one")
    assertEqual(petsBySlot[2], nil, "slot two")
    assertEqual(petsBySlot[3], nil, "slot three")
    assertEqual(petsBySlot[4].name, "Slot Four", "slot four")
    assertEqual(petsBySlot[5], nil, "slot five")
end

function tests.active_pets_without_slot_id_do_not_shift_into_empty_slots()
    local activePets = {
        { name = "Missing Slot" },
        { name = "Slot Three", slotID = 3 },
    }

    local petsBySlot = GHP.utils.IndexActivePetsBySlot(activePets, 5)
    assertEqual(petsBySlot[1], nil, "slot one")
    assertEqual(petsBySlot[2], nil, "slot two")
    assertEqual(petsBySlot[3].name, "Slot Three", "slot three")
end

function tests.active_pet_abilities_are_combined_for_details()
    local pet = {
        petAbilities = { 17253, 24423 },
        specAbilities = { 264662, 388035 },
    }

    local abilities = GHP.utils.GetPetDisplayAbilities(pet)
    assertTableLength(abilities, 4, "abilities")
    assertEqual(abilities[1], 17253, "first ability")
    assertEqual(abilities[4], 388035, "last ability")
end

-- AC-015: active pets are merged into the stable list once each and found by search.
function tests.active_pets_are_merged_once_before_stabled_pets()
    local activePets = {
        { name = "Slot Two", familyName = "Wolf", level = 70, slotID = 2, petNumber = 202 },
        { name = "Slot One", familyName = "Bear", level = 70, slotID = 1, petNumber = 101 },
    }
    local stabledPets = {
        { name = "Stabled", familyName = "Cat", level = 60, slotID = 7, petNumber = 707 },
        -- Same pet returned by both APIs: must appear once, as the active entry
        { name = "Slot One", familyName = "Bear", level = 70, slotID = 1, petNumber = 101 },
    }

    local merged = GHP.utils.MergeActiveAndStabledPets(activePets, stabledPets)
    assertTableLength(merged, 3, "merged")
    assertEqual(merged[1].name, "Slot One", "first is active slot 1")
    assertEqual(merged[2].name, "Slot Two", "second is active slot 2")
    assertEqual(merged[3].name, "Stabled", "stabled pets follow")
    assertEqual(merged[1].isActive, true, "slot 1 marked active")
    assertEqual(merged[2].isActive, true, "slot 2 marked active")
    assertEqual(merged[3].isActive, nil, "stabled pet not marked active")
    assertEqual(activePets[1].isActive, nil, "input tables are not modified")

    local found = GHP.utils.FilterStablePets(merged, "slot two", "name")
    assertTableLength(found, 1, "search finds an active pet")
    assertEqual(found[1].petNumber, 202, "found active pet")
end

function tests.merge_dedupes_by_slot_id_when_pet_number_is_missing()
    local merged = GHP.utils.MergeActiveAndStabledPets(
        { { name = "Active", slotID = 3 } },
        { { name = "Active copy", slotID = 3 }, { name = "Other", slotID = 8 } })
    assertTableLength(merged, 2, "merged")
    assertEqual(merged[1].name, "Active", "active kept")
    assertEqual(merged[2].name, "Other", "other stabled kept")
end

function tests.merge_handles_missing_lists()
    assertTableLength(GHP.utils.MergeActiveAndStabledPets(nil, nil), 0, "both nil")
    local onlyActive = GHP.utils.MergeActiveAndStabledPets({ { name = "Solo", slotID = 1, petNumber = 1 } }, nil)
    assertTableLength(onlyActive, 1, "only active")
    assertEqual(onlyActive[1].isActive, true, "only active marked")
    assertTableLength(GHP.utils.MergeActiveAndStabledPets(nil, { { name = "S", slotID = 7 } }), 1, "only stabled")
end

-- AC-013: family filter combined with the text search.
local function FamilyFixture()
    return {
        { name = "Shadow", familyName = "Wolf", level = 70 },
        { name = "Bark", familyName = "Wolf", level = 65 },
        { name = "Grizzly", familyName = "Bear", level = 70 },
        { name = "Whiskers", familyName = "Cat", level = 70 },
    }
end

function tests.family_filter_keeps_only_selected_families()
    local filtered = GHP.utils.FilterStablePets(FamilyFixture(), "", "name", { Wolf = true, Bear = true })
    assertTableLength(filtered, 3, "two families")
    for _, pet in ipairs(filtered) do
        if pet.familyName ~= "Wolf" and pet.familyName ~= "Bear" then
            error("unexpected family " .. tostring(pet.familyName))
        end
    end
end

function tests.family_filter_combines_with_text_search()
    local filtered = GHP.utils.FilterStablePets(FamilyFixture(), "sha", "name", { Wolf = true, Bear = true })
    assertTableLength(filtered, 1, "families and text")
    assertEqual(filtered[1].name, "Shadow", "match")

    local byLevel = GHP.utils.FilterStablePets(FamilyFixture(), "70", "level", { Wolf = true, Bear = true })
    assertTableLength(byLevel, 2, "families and level")

    local noMatch = GHP.utils.FilterStablePets(FamilyFixture(), "whisk", "name", { Wolf = true })
    assertTableLength(noMatch, 0, "text matches only an unselected family")
end

function tests.empty_family_selection_means_all_families()
    assertTableLength(GHP.utils.FilterStablePets(FamilyFixture(), "", "name", {}), 4, "empty set")
    assertTableLength(GHP.utils.FilterStablePets(FamilyFixture(), "", "name", nil), 4, "nil set")
end

function tests.family_choices_are_the_families_present_sorted_once()
    local families = GHP.utils.GetPetFamilies({
        { familyName = "Wolf" }, { familyName = "bear" }, { familyName = "Wolf" }, { familyName = nil }, { familyName = "" },
        { familyName = "Cat" },
    })
    assertTableLength(families, 3, "families")
    assertEqual(families[1], "bear", "first")
    assertEqual(families[2], "Cat", "second")
    assertEqual(families[3], "Wolf", "third")
end

function tests.stale_family_selections_are_dropped()
    local selected = { Wolf = true, Raptor = true }
    local changed = GHP.utils.PruneFamilySelection(selected, { "Bear", "Wolf" })
    assertEqual(changed, true, "changed")
    assertEqual(selected.Wolf, true, "present family kept")
    assertEqual(selected.Raptor, nil, "missing family dropped")
    assertEqual(GHP.utils.PruneFamilySelection(selected, { "Wolf" }), false, "nothing to drop")
end

-- AC-014 (default handling): unknown or missing saved search modes fall back to name.
function tests.search_mode_falls_back_to_name()
    assertEqual(GHP.utils.NormalizeSearchMode(nil), "name", "nil")
    assertEqual(GHP.utils.NormalizeSearchMode("bogus"), "name", "unknown")
    assertEqual(GHP.utils.NormalizeSearchMode(3), "name", "non-string")
    assertEqual(GHP.utils.NormalizeSearchMode("family"), "family", "family")
    assertEqual(GHP.utils.NormalizeSearchMode("level"), "level", "level")
    assertEqual(GHP.utils.NormalizeSearchMode("name"), "name", "name")
end

local passed = 0
for name, test in pairs(tests) do
    test()
    passed = passed + 1
    print("PASS stable_list_state_test." .. name)
end

print(string.format("PASS stable_list_state_test: %d tests", passed))
