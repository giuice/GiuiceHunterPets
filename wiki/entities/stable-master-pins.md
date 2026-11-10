---
type: entity
id: ENTITY-001
title: Stable Master Pins
name: Stable Master Pins
created: 2026-05-04
updated: 2026-11-10
tags: [architecture, testing, release]
sources:
  - .codewiki/tasks/0001-prd-stable-master-pins.md
  - .codewiki/tasks/tasks-0001-prd-stable-master-pins.md
  - StableMasterPins.lua
  - StableMasterIndex.lua
  - StableMastersData.lua
  - Settings.lua
  - scrapper/generated/stable-master-area-resolution.md
  - tests/stable_master_index_test.lua
  - tests/stable_master_pins_settings_test.lua
status: active
key_files:
  - GiuiceHunterPets.toc
  - StableMastersData.lua
  - StableMasterIndex.lua
  - StableMasterPins.lua
  - Settings.lua
  - tests/stable_master_index_test.lua
  - tests/stable_master_pins_settings_test.lua
file_hashes: {}
linked_issues: []
linked_lessons:
  - lessons/data-refresh-pipeline.md
confidence: medium
contested: false
contradictions: []
verified_by: human
approved: true
---

# ENTITY-001: Stable Master Pins

## Purpose

Stable Master Pins add Hunter-only world map and minimap pins for stable master NPCs. The feature lets Hunters find stable masters from the existing map workflow without mixing stable master data into pet data structures.

The implementation deliberately keeps stable masters independent from tameable pet pins: separate source data, separate zone index, separate renderer, separate settings key, and separate HereBeDragons-Pins keys.

## Key Files

- `StableMastersData.lua` defines `GHP.stable_masters` (401 records) from the stable master data pipeline.
- `StableMasterIndex.lua` groups stable master records by `zoneID` and rebuilds only when the `GHP.stable_masters` table reference changes.
- `StableMasterPins.lua` renders world map and minimap pins, applies the faction filter, handles tooltips, pools its pin frames and owns stable-master-specific HBD-Pins keys.
- `Settings.lua` exposes the `Show Stable Master Pins` checkbox through `Settings.RegisterProxySetting` and holds the `stableMasterPins = true` default in its `defaults` table.
- `GiuiceHunterPets.toc` loads `StableMastersData.lua`, `StableMasterIndex.lua`, and `StableMasterPins.lua` before the pet map renderer `GiuiceWorldMapButton.lua`.

## Current Behavior

Stable master pins are part of the broader [[hunter-only-runtime-initialization]] model. `StableMastersData.lua`, `StableMasterIndex.lua`, `StableMasterPins.lua`, and the shared settings module all exit early for non-Hunter characters before registering data, indexes, settings, frames, or pin refresh hooks. For Hunters, `StableMasterPins.lua` places pins for the player's current map (`GHP.GetPlayerPinMapID`, nil inside instances) when `GHP_SavedVars.stableMasterPins ~= false`. World map pins also show on the continent and world maps (`HBD_PINS_WORLDMAP_SHOW_WORLD`). The pin icon is `Interface\Icons\INV_Misc_Horseshoe_01`.

Stable master pins use these independent HBD-Pins keys:

- `GiuiceHunterPetsStableMasterIcons` for world map pins
- `GiuiceHunterPetsStableMasterMinimapIcons` for minimap pins

This separation is important because pet pins use their own keys and should not be removed or refreshed when stable master pins are toggled.

## Data And Map Placement

Records follow the same `zoneID` convention as pets: a positive `zoneID` is a uiMapID; `zoneID = 0` means no world map, with `zone_name` holding an instance name or empty for an unknown location, and such records never get pins.

The data refresh used to leave 26 records with an empty `zone_name` and a Wowhead area ID in `zoneID`; none of them pinned anywhere, because none of those area IDs is also a uiMapID. On 2026-11-10 the area resolver output was promoted (`python -m scrapper.area_map_resolver apply --kind stable-masters`, report `scrapper/generated/stable-master-area-resolution.md`): 17 now have a uiMap (for example the Lunarfall and Frostwall garrisons, Stormshield, Warspear, Thunder Totem and Exile's Reach), 4 are named after their instance and 5 are unknown. Three of the resolved records are doubtful until checked in game, because the chosen map may not be the one their coordinates belong to: Beastkeeper Krista (Bastion), Darwishi (Uldum, orphan uiMap 1571) and Klystere (Spires of Ascension, orphan uiMap 2017). `build-stable-masters` now runs the same resolver (see [[data-refresh-pipeline]]).

## Filtering And Tooltip

Faction filtering compares each record's `faction` field to `UnitFactionGroup("player")`. Opposing-faction stable masters are hidden. Neutral records are visible to both factions by the v1 decision in [[stable-master-neutral-faction]].

Pin tooltips show the stable master's name, the client's `MINIMAP_TRACKING_STABLEMASTER` text, the zone name and a faction line built from the client's `FACTION` and `FACTION_<NAME>` strings. Automated tests cover this tooltip contract using a Lua WoW API stub.

## Verification

Automated coverage:

- `tests/stable_master_index_test.lua` checks zone grouping, ignored records without `zoneID`, and cache invalidation when `GHP.stable_masters` changes.
- `tests/stable_master_pins_settings_test.lua` checks immediate toggle refresh, independent HBD-Pins keys, pet setting isolation, faction filtering, the pin icon and tooltip content.

Manual in-game checks remain required before release because HBD-Pins rendering, minimap behavior, WoW frame APIs, and texture availability cannot be fully validated by the local Lua tests. `docs/in-game-test-script.md` steps A4.3 and A4.4 cover the toggle, the tooltip and the newly placed stable masters.

## Open Questions

- Confirm in-game that `Interface\Icons\INV_Misc_Horseshoe_01` renders acceptably as the stable master pin icon.
- Confirm Horde and Alliance manual checks pass in zones that contain faction-specific and Neutral stable master records.
- Confirm or correct the map placement of Beastkeeper Krista, Darwishi and Klystere.

## Related Pages

- [[data-refresh-pipeline]] — stable master source collection, area resolution, validation, and release checks
- [[hunter-only-runtime-initialization]] — class guard behavior for `.toc`-loaded modules
- [[pet-map-pins]] — separate map pin system for tameable beasts
