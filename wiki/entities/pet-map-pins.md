---
type: entity
id: ENTITY-002
title: Pet Map Pins
name: Pet Map Pins
created: 2026-05-07
updated: 2026-11-10
tags: [architecture, testing, release]
sources:
  - MapPetIndex.lua
  - GiuiceWorldMapButton.lua
  - PetFinder.lua
  - FamilyData.lua
  - Settings.lua
  - Data.lua
  - tests/map_pet_index_test.lua
status: active
key_files:
  - MapPetIndex.lua
  - GiuiceWorldMapButton.lua
  - FamilyData.lua
  - Settings.lua
  - Data.lua
  - tests/map_pet_index_test.lua
file_hashes: {}
linked_issues: []
linked_lessons:
  - lessons/data-refresh-pipeline.md
confidence: high
contested: false
contradictions: []
verified_by: human
approved: true
---

# ENTITY-002: Pet Map Pins

## Purpose

Pet Map Pins show tameable beast locations on the world map and minimap for Hunter characters. The feature is driven by the shipped `GHP.pet_by_zones` data and is separate from [[stable-master-pins]].

## Key Files

- `Data.lua` defines `GHP.pet_by_zones`, the shipped tameable pet dataset (7,275 records).
- `FamilyData.lua` defines `GHP.FAMILY_DATA` (exotic flag, diet and abilities per creature family ID), read by the pin tooltip.
- `MapPetIndex.lua` holds the pure logic: `GHP.BuildMapPetIndex` (records by `zoneID`), `GHP.GetPetsForMap` (classification filter), `GHP.BuildMapPinEntries` (one entry per `NpcId`), `GHP.BuildTameableCreatureIndex`, `GHP.GetPlayerPinMapID`, and the label helpers `GHP.GetClassificationLabel`, `GHP.GetDietLabel`, `GHP.IsExoticFamily`.
- `GiuiceWorldMapButton.lua` renders the world map pins, hover markers, minimap pins, the pin tooltip with its model, waypoints (`GHP.SetPetWaypoint`) and the pet finder's "Show on map" pins (`GHP.ShowPetOnMap`).
- `Settings.lua` exposes the world map pin filter and the minimap pin checkbox.
- `tests/map_pet_index_test.lua` verifies map indexing, classification filtering and one-pin-per-pet grouping.

## Current Behavior

`MapPetIndex.lua` maps setting values to these modes:

- `1`: all pet pins
- `2`: rare pet pins
- `3`: elite pet pins
- `4`: disabled
- `5`: rare and elite pet pins

`Rare`, `Elite` and `Rare and Elite` all include pets classified `Rare Elite`. The same setting filters minimap pet pins, and `4` removes them too.

Pins are placed for the player's current map only: `GHP.GetPlayerPinMapID` returns nil inside instances and walks up from caves and buildings to the zone. On the world map each pet gets one pin, on the spawn point nearest the centroid of its spawn points; hovering it adds small markers on the other spawn points, and a left click sets the game's own user waypoint. World map pins show on the zone map and its parent zone maps, not on continent or world maps. The minimap shows one pin per spawn point within 500 yards, at most 300. The only pins placed on a map other than the player's are the pet finder's "Show on map" pins.

The map index skips rows without a `zoneID`. Rows with `zoneID = 0` have no world map: a non-empty `zone_name` names the instance the pet lives in, an empty one means the location is unknown. They are filed under key 0, which no map asks for, so they never get pins. Since the 2026-11-10 data, 203 records are in that state (158 instance-named, 45 unknown); the Wowhead area IDs that used to sit in `zoneID`, some of which pinned pets on unrelated maps, are gone (see [[data-refresh-pipeline]]).

`GHP.BuildTameableCreatureIndex` indexes `NpcId` (or `id`) so the unit tooltip can tell whether a beast is tameable without scanning the full table; instance-only records count as tameable there too.

## Runtime Scope

Pet map pin modules are covered by [[hunter-only-runtime-initialization]]. Non-Hunter characters should not initialize the pet dataset, settings, map indexes, map pins, minimap pins, or tooltip hooks.

## Verification

Automated coverage:

- `tests/map_pet_index_test.lua` verifies all, rare, elite, rare-and-elite, disabled and missing-map filtering, and the grouping of spawn points into one pin per pet.
- `tests/pet_finder_test.lua` covers the finder's known-map and instance checks (`GHP.PetHasKnownMap`, `GHP.PetIsInInstance`).

Manual in-game checks (`docs/in-game-test-script.md`) remain required for world map and minimap rendering, tooltip models, waypoints, the finder pins and the settings panel.

## Related Pages

- [[hunter-only-runtime-initialization]] — class guard behavior for `.toc`-loaded modules
- [[stable-master-pins]] — separate map pin system for stable master NPCs
- [[data-refresh-pipeline]] — pet dataset refresh, area resolution and release checks
