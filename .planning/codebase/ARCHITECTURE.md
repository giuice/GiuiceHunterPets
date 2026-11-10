<!-- refreshed: 2026-11-10 -->
# Architecture

**Analysis Date:** 2026-11-10

## System Overview

```text
┌──────────────────────────────────────────────────────────────────────────┐
│                    World of Warcraft AddOn runtime (Hunter only)         │
├──────────────────┬──────────────────┬─────────────────┬──────────────────┤
│ Main window      │ Pet finder tab   │ Map/minimap pins│ Unit tooltip     │
│ GiuiceHunterPets │ PetFinderView    │ GiuiceWorldMap- │ GiuiceTooltip-   │
│ .lua (My pets)   │ .lua             │ Button.lua,     │ Enhancement.lua  │
│                  │                  │ StableMasterPins│                  │
└────────┬─────────┴────────┬─────────┴────────┬────────┴────────┬─────────┘
         ▼                  ▼                  ▼                 ▼
┌──────────────────────────────────────────────────────────────────────────┐
│ Shared namespace `GHP` and pure helpers: StablePetList.lua, MapPetIndex.lua,│
│ PetFinder.lua, StableMasterIndex.lua; static data: Data.lua, FamilyData.lua,│
│ StableMastersData.lua; strings: locales/ (AceLocale)                       │
└──────────────────────────────────────────────────────────────────────────┘
         ▲ generated offline by
┌──────────────────────────────────────────────────────────────────────────┐
│ Python pipeline `scrapper/`: refresh_data(_v_fast).py, source_cache.py,   │
│ wowhead_source(_v_fast).py, data_records.py, existing_pet_data.py,         │
│ area_map_resolver.py (+ reference/blizzard/), lua_export.py                │
└──────────────────────────────────────────────────────────────────────────┘
```

## Component Responsibilities

| Component | Responsibility | File |
|-----------|----------------|------|
| Addon manifest | Interface number, `GHP_SavedVars`, load order | `GiuiceHunterPets.toc` |
| Settings panel | Saved-variable defaults (re-applied on `ADDON_LOADED`) and the "Giuice Hunter Pets" settings category | `Settings.lua` |
| XML templates | Stable list row, active-pet button, call-pet slot bar, finder row | `GiuiceHunterPets.xml` |
| Stable list logic | Pure helpers on `GHP.utils`: list state, search, family filter, active/stabled merge | `StablePetList.lua` |
| Map index logic | Pure helpers: map index by `zoneID`, pin filter, one-pin-per-pet grouping, tameable index, classification/diet labels, exotic check, player pin map | `MapPetIndex.lua` |
| Pet finder logic | Pure search index and query over `GHP.pet_by_zones`; known-map and instance checks | `PetFinder.lua` |
| Family data | `GHP.FAMILY_DATA` (exotic, diet, abilities per family ID) | `FamilyData.lua` |
| Stable master data and index | `GHP.stable_masters` (401 records); index by `zoneID` | `StableMastersData.lua`, `StableMasterIndex.lua` |
| Stable master pins | World map and minimap pins with faction filter | `StableMasterPins.lua` |
| UI mixins | List row, active-pet button and list, Beast Mastery secondary-pet slot | `GiuiceHunterPetListItemMixin.lua` |
| Pet pins | World map pins (one per pet, hover markers, waypoint on click), minimap pins, pin tooltip with model, "Show on map" finder pins | `GiuiceWorldMapButton.lua` |
| Pet data | `GHP.pet_by_zones` (7,275 records) | `Data.lua` |
| Finder view | "My pets" / "Pet finder" tabs, search, classification dropdown, ScrollBox list, detail panel | `PetFinderView.lua` |
| Main UI | Main frame, LibDataBroker launcher, LibDBIcon minimap button and addon compartment entry, `/hunterpets`, stable list, detail panel | `GiuiceHunterPets.lua` |
| Tooltip enhancer | Beast unit tooltip lines (family, classification, tamable, creature ID) | `GiuiceTooltipEnhancement.lua` |
| Refresh CLI | Collect Wowhead pages into a cache, build candidate Lua files and reports | `scrapper/refresh_data.py`, `scrapper/refresh_data_v_fast.py` |
| Baseline loader | Reads the shipped `Data.lua` as fallback records | `scrapper/existing_pet_data.py` |
| Area resolver | Maps Wowhead area IDs to uiMapIDs with Blizzard tables; names instance-only records | `scrapper/area_map_resolver.py` |
| Lua export | Serialises and validates records | `scrapper/lua_export.py` |

## Pattern Overview

**Overall:** TOC-ordered WoW addon files sharing one namespace, with pure helpers kept free of WoW API calls so plain-Lua tests can load them, and an offline Python generator feeding static Lua tables.

**Key characteristics:**
- Load order in `GiuiceHunterPets.toc` is part of the architecture: libraries, `locales\locales.xml`, `Settings.lua`, templates and helpers, then `Data.lua`, `PetFinderView.lua`, `GiuiceHunterPets.lua`, `GiuiceTooltipEnhancement.lua`.
- Files receive `local addonName, GHP = ...`; `MapPetIndex.lua`, `PetFinder.lua`, `FamilyData.lua`, `StableMasterIndex.lua` and `StableMasterPins.lua` also set `_G.GHP` so the Lua tests can reach it.
- Every runtime file returns early unless the player is a Hunter (`select(3, UnitClass("player")) ~= 3`).
- `Data.lua` loads after the map and finder helpers, so consumers read `GHP.pet_by_zones` lazily (`EnsurePetIndexes`, `GHP.GetPetFinderIndex`).
- Frames are pooled and reused: stable rows in `frame.rows`, detail widgets created once, pin pools in the pin files, the finder list on the ScrollBox's own pool.
- User-facing strings come from AceLocale namespace `"GiuiceHunterPets"` (`locales/`).

## Layers

**Pure helpers (testable outside WoW):** `StablePetList.lua`, `MapPetIndex.lua` (except `GHP.GetPlayerPinMapID`, which calls `IsInInstance` and `C_Map`), `PetFinder.lua`, `StableMasterIndex.lua`, `FamilyData.lua`.

**Static data:** `Data.lua`, `FamilyData.lua`, `StableMastersData.lua`. Generated or hand-copied; never reformatted.

**WoW UI runtime:** `GiuiceHunterPets.lua`, `PetFinderView.lua`, `GiuiceHunterPetListItemMixin.lua` + `GiuiceHunterPets.xml`, `GiuiceWorldMapButton.lua`, `StableMasterPins.lua`, `GiuiceTooltipEnhancement.lua`, `Settings.lua`.

**Data pipeline:** `scrapper/` (Python, standard library; optional `brotli` in the v-fast fetcher). Writes candidates and reports to `scrapper/generated/`; promotion to the repo root is manual.

## Data Flow

### Main window

1. `GiuiceHunterPets.lua` handles `ADDON_LOADED`, creates `GiuiceHunterPetsFrame`, the launcher and minimap/compartment button, `/hunterpets`, and calls `GHP.CreatePetFinderView(frame)`.
2. Showing the stable view calls `GHP.utils.UpdatePetList`, which reads `C_StableInfo.GetStabledPetList()` and `GetActivePetList()`, merges them with `GHP.utils.MergeActiveAndStabledPets`, filters, and fills pooled `GiuiceHunterPetListItemTemplate` rows.
3. Selecting a row calls `GHP.utils.ShowPetDetails`, which updates the reused detail widgets (model scene, abilities, diet, call-pet slots).

### Pet finder

1. The first time the finder is shown, `GHP.GetPetFinderIndex` builds the index from `GHP.pet_by_zones`.
2. `GHP.QueryPetFinder(index, text, classFilter)` returns matching records (substring of name, family or zone).
3. The detail panel shows "Show on map" when `GHP.PetHasKnownMap(record)`; otherwise a note: "Inside an instance - no map" when `GHP.PetIsInInstance(record)`, else "Unknown location".
4. "Show on map" calls `GHP.ShowPetOnMap(record)` in `GiuiceWorldMapButton.lua`, which opens `C_Map.OpenWorldMap(mapID)` and places one finder pin per spawn point of that pet on that map (refused in combat or with no known map).

### Map pins

1. `GHP.GetPlayerPinMapID` returns nil inside instances and walks up from caves and buildings to a map that has records.
2. Pet pins: `GHP.GetPetsForMap` filters by the world-map setting, `GHP.BuildMapPinEntries` groups by `NpcId`, pins go through HereBeDragons-Pins. Minimap pins cover spawn points within 500 yards (at most 300), rebuilt after 150 yards of movement (2 s ticker) or a zone change.
3. Stable master pins: `GHP.EnsureStableMasterIndex` then `GHP.GetStableMastersForMap`; faction filter (`Neutral` visible to both).
4. Records with `zoneID = 0` are indexed under key 0, which no player map requests, so they never get pins.

### Tooltip

`GiuiceTooltipEnhancement.lua` registers `TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Unit, ...)` on `PLAYER_LOGIN`. It bails out on secret values or when `C_Secrets.ShouldUnitIdentityBeSecret(unit)` is true, checks the beast creature type by ID (1), and looks the NPC ID up in `GHP.tameableCreatureIndex`.

### Data refresh

1. `collect-pets` / `collect-stable-masters` fill `scrapper/generated/cache/` and `refresh-manifest.json` (resumable).
2. `build-pets --from-cache` loads the shipped `Data.lua` as fallback (`existing_pet_data.py`), builds records from the cache, runs the area resolver (report `scrapper/generated/pet-area-resolution.md`), validates and exports.
3. `build-stable-masters --from-cache` builds stable masters (no baseline), runs the area resolver (report `scrapper/generated/stable-master-area-resolution.md`), validates and exports.
4. `python -m scrapper.area_map_resolver apply [--kind pets|stable-masters]` rewrites only `zone_name`/`zoneID` of records with an empty `zone_name` and a non-zero `zoneID` (an area ID) in an existing data file and writes a candidate plus a report.

**Location conventions in the data:** `zoneID > 0` with a `zone_name` is a uiMapID with pins; `zoneID = 0` with a `zone_name` is an instance-only record (the name is the instance's Map name); `zoneID = 0` with an empty `zone_name` is "location unknown".

## State

- Runtime state lives in `GHP` and live frames; persistent settings only in `GHP_SavedVars` (defaults in `Settings.lua`).
- Generated data is static Lua in `Data.lua`, `FamilyData.lua`, `StableMastersData.lua`.
- Pipeline state: `scrapper/generated/cache/`, `scrapper/generated/refresh-manifest.json` (both git-ignored) and report files under `scrapper/generated/`.

## Architectural Constraints

- **Load order:** `Settings.lua` before modules that read `GHP_SavedVars`; helpers before their consumers; `Data.lua` read lazily.
- **Midnight secret values:** unit identity inside instances is secret; tooltip code tests `issecretvalue` and `C_Secrets.ShouldUnitIdentityBeSecret` first. Pin code does nothing inside instances.
- **Locale independence:** decisions use IDs (family ID, NPC ID, creature type ID, classification token), never localised names.
- **WoW API boundary:** keep WoW calls out of `scrapper/` and out of the pure helpers.

## Anti-Patterns

- **Re-creating frames on refresh:** frames are never garbage collected; pool and reuse.
- **Editing generated data by hand beyond one record:** prefer the pipeline; `Data.lua` is about 87k lines and must not be reformatted.
- **Loading libraries outside the TOC:** library paths in `Libs/` must match the TOC (`important-readme.md`).
- **Hard-coded user-facing strings:** use the AceLocale tables; `tests/locale_parity_test.lua` rejects known literals.

---

*Architecture analysis: 2026-11-10*
