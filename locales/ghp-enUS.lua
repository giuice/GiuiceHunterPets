-- Base locale (English). Every key used by the addon must be defined here;
-- other locales fall back to these values for keys they do not define.
-- Runtime code reads it with LibStub("AceLocale-3.0"):GetLocale("GiuiceHunterPets").
local L = LibStub("AceLocale-3.0"):NewLocale("GiuiceHunterPets", "enUS", true)
if not L then return end

-- Stable window
L["WINDOW_TITLE"] = "Giuice's hunter pets viewer"
L["SEARCH_OPTIONS"] = "Search Options"
L["FAMILY"] = "Family"
L["DIET"] = "Diet"
L["NORMAL"] = "Normal"
L["STABLE_UNLOADED"] = "Stable data is not available right now. Full stable data may require leaving the instance or opening a stable master."
L["STABLE_EMPTY"] = "No stable pets were returned for this hunter."
L["ACTIVE_PETS_HINT"] = "Only your active pets are listed below."
L["FAMILY_FILTER_ALL"] = "All families"
L["FAMILY_FILTER_COUNT"] = "%d families"
L["NO_SEARCH_MATCH"] = "No pets match your search."
L["NO_PET_TO_SHOW"] = "No pet to show yet. Pets will appear here once the game returns your active or stabled pets."
L["LOADED_MESSAGE"] = "GiuiceHunterPets loaded successfully!"

-- Main window views
L["TAB_MY_PETS"] = "My pets"
L["TAB_PET_FINDER"] = "Pet finder"

-- Pet finder (wild pets from the addon data)
L["FINDER_CLASSIFICATION"] = "Classification"
L["FINDER_CLASS_ALL"] = "All"
L["FINDER_CLASS_RARE"] = "Rare"
L["FINDER_CLASS_ELITE"] = "Elite"
L["FINDER_CLASS_RARE_AND_ELITE"] = "Rare and Elite"
L["FINDER_RESULT_COUNT"] = "%d pets found"
L["FINDER_NO_MATCH"] = "No wild pets match your search."
L["FINDER_SELECT_HINT"] = "Select a pet in the list to see its details."
L["FINDER_ZONE"] = "Zone: %s"
L["FINDER_SHOW_ON_MAP"] = "Show on map"
L["UNKNOWN_LOCATION"] = "Unknown location"
L["FINDER_INSTANCE_NO_MAP"] = "Inside an instance - no map"
L["FINDER_MAP_IN_COMBAT"] = "The pet finder can't open the world map during combat."

-- Minimap button tooltip
L["MINIMAP_LEFT_CLICK"] = "Left Click: Toggle pet window"
L["MINIMAP_RIGHT_CLICK"] = "Right Click: Open settings"

-- World-map pin tooltip
L["PIN_LEVEL_RANGE"] = "Level %d-%d"
L["PIN_SPAWN_POINTS"] = "%d spawn points (shown while hovering)"
L["PIN_CLICK_WAYPOINT"] = "Click to set a waypoint"
L["PIN_WAYPOINT_INVALID_MAP"] = "You can't place a waypoint on this map."
L["PIN_ABILITIES"] = "Abilities:"

-- Pet family diet (food types)
L["DIET_MEAT"] = "Meat"
L["DIET_FISH"] = "Fish"
L["DIET_RAW_MEAT"] = "Raw Meat"
L["DIET_RAW_FISH"] = "Raw Fish"
L["DIET_CHEESE"] = "Cheese"
L["DIET_BREAD"] = "Bread"
L["DIET_FUNGUS"] = "Fungus"
L["DIET_FRUIT"] = "Fruit"

-- Creature classification (labels with no matching Blizzard global string)
L["CLASSIFICATION_TRIVIAL"] = "Trivial"
L["CLASSIFICATION_MINOR"] = "Minor"

-- Unit tooltip
L["UNIT_TOOLTIP_HEADER"] = "Hunter Pet Information:"
L["UNIT_CLASSIFICATION"] = "Classification: %s"
L["UNIT_TAMEABLE"] = "Tamable: %s"
L["TAMEABLE_YES_REQUIRES_BM"] = "Yes - Requires Beast Mastery"
L["TAMEABLE_YES_EXOTIC"] = "Yes (Exotic)"
L["CREATURE_ID"] = "Creature ID: %s"

-- Settings panel
L["SETTING_STABLE_MASTER_PINS"] = "Show Stable Master Pins"
L["SETTING_STABLE_MASTER_PINS_TOOLTIP"] = "Enable or disable showing stable master pins on the world map and minimap"
L["SETTING_WORLD_MAP_PINS"] = "Show Pet Pins on World Map"
L["SETTING_WORLD_MAP_PINS_TOOLTIP"] = "Enable or disable showing tameable pet locations on the world map."
L["SETTING_PINS_ALL"] = "All Pet Pins"
L["SETTING_PINS_RARE"] = "Rare Pet Pins"
L["SETTING_PINS_ELITE"] = "Elite Pet Pins"
L["SETTING_PINS_RARE_AND_ELITE"] = "Rare and Elite Pet Pins"
L["SETTING_PINS_DISABLED"] = "Disable Pet Pins"
L["SETTING_MINIMAP_PINS"] = "Show Pet Pins on Minimap"
L["SETTING_MINIMAP_PINS_TOOLTIP"] = "Enable or disable showing nearby tameable pets on the minimap"
L["SETTING_UNIT_TOOLTIPS"] = "Show Pet Info in Beast Tooltips"
L["SETTING_UNIT_TOOLTIPS_TOOLTIP"] = "Enable or disable the hunter pet lines (family, classification, tamable, creature ID) added to beast tooltips"
L["SETTING_NAME_LANGUAGE"] = "Database Name Language"
L["SETTING_NAME_LANGUAGE_TOOLTIP"] = "Choose the language used for pet, family and zone names from the addon database, or show Chinese/Portuguese and English together."
L["SETTING_NAME_LANGUAGE_AUTO"] = "Follow Client"
L["SETTING_NAME_LANGUAGE_BILINGUAL"] = "Chinese + English (Bilingual)"
L["SETTING_NAME_LANGUAGE_BILINGUAL_PTBR"] = "Portuguese (Brazil) + English (Bilingual)"
L["SETTING_NAME_LANGUAGE_ENGLISH"] = "English"
L["SETTING_NAME_LANGUAGE_CHINESE"] = "Chinese (Simplified)"
L["SETTING_NAME_LANGUAGE_PORTUGUESE"] = "Portuguese (Brazil)"
