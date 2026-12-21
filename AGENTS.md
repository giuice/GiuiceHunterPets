# AGENTS.md

Guidance for coding agents (Codex, Claude Code, and others) working in this repository. `CLAUDE.md` only imports this file.

**User-facing conversation may be Portuguese; repository documentation and planning artifacts must be written in English.**

## Project Overview

GiuiceHunterPets is a World of Warcraft addon for hunters. It:

- shows the hunter's own pets (active and stabled) in a main window with search, a family filter, a 3D model detail panel and the active call-pet slots;
- has a "Pet finder" tab in the same window that searches the wild tameable beasts of the shipped data and can open the world map on a pet's zone with that pet's spawn points;
- shows tameable-pet pins (one per pet, click for the game's own waypoint) and stable master pins on the world map and minimap;
- adds tameability lines to beast unit tooltips (a setting turns them off);
- is localised in English (base), Portuguese (Brazil) and Simplified Chinese; database names (pet, family, zone) can be shown in English, Simplified Chinese, Portuguese (Brazil), or Chinese/Portuguese + English (bilingual) through a setting (zhCN and ptBR clients default to bilingual).

Target: **WoW Midnight retail (12.x)** only. Check the `## Interface:` line in `GiuiceHunterPets.toc` for the exact interface numbers; do not hard-code them elsewhere.

The addon is plain Lua 5.1 + XML loaded directly by the client, with no build step. A separate Python pipeline under `scrapper/` regenerates the static data files.

## Repository Layout

| Path | Purpose |
|---|---|
| `GiuiceHunterPets.toc` | Load order, interface number, `## SavedVariables: GHP_SavedVars`, `## Notes-ptBR`, `## Notes-zhCN` |
| `*.lua`, `GiuiceHunterPets.xml` (root) | Addon runtime; only files listed in the TOC load (see Architecture) |
| `Data.lua`, `StableMastersData.lua` | Generated data tables. Never reformat them; edit records surgically or regenerate |
| `FamilyData.lua` | `GHP.FAMILY_DATA`, copied by hand from `scrapper/families_data.lua` (see Data) |
| `LocalizedNames.lua`, `LocalizedNamesData.lua` | Database name language helpers and generated zhCN names for pets, families, zones and instances |
| `Libs/` | Vendored libraries: LibStub, CallbackHandler, AceLocale, LibDataBroker, LibDBIcon, HereBeDragons (+Pins) |
| `locales/` | AceLocale tables loaded via `locales/locales.xml`: `ghp-enUS.lua` (base), `ghp-ptBR.lua` (complete), `ghp-zhCN.lua` (complete), `ghp-esES.lua` (empty stub, falls back to English) |
| `icons/` | Pet pin icons `icons/PetIcons/32x32/<FamilyName>.blp` and `HighLight.blp`; `icons/petFamilies/` is not referenced by any code |
| `huntericon.blp` | TOC `## IconTexture` |
| `scrapper/` | Python data-refresh pipeline (Wowhead to Lua), `area_map_resolver.py` and `localized_names.py` (zhCN name data generator); Blizzard reference tables in `scrapper/reference/blizzard/`; candidates and reports in `scrapper/generated/` |
| `tests/*_test.lua` | Plain-Lua unit tests (see Workflow and Testing) |
| `tests/python/` | `unittest` suite for the pipeline; `fixtures/` holds the pre-resolution area-ID records used by the resolver tests |
| `scripts/` | `stage-addon.sh` / `stage-addon.ps1` copy only the runtime files into a WoW `AddOns` folder; `run-lua-tests.ps1` runs the Lua tests |
| `docs/` | Research, runbooks, plans and specs. `docs/research/data-refresh-runbook.md` is the pipeline runbook (Portuguese), `docs/in-game-test-script.md` the manual in-game checklist, `docs/desc-curse.md` the CurseForge description |
| `spec-interview/addon-improvements/` | Spec, plan and execution record of the 2026-11 improvement cycle |
| `.planning/` | GSD planning artifacts; `.planning/codebase/*.md` is a codebase map refreshed on 2026-11-10; verify against code before relying on it |
| `wiki/` | CodeWiki knowledge base (see the CodeWiki section) |
| `important-readme.md` | Safe procedure for updating vendored libraries |
| `Data.lua.bak`, `GiuiceHunterPets.zip`, `scrapper/Data.lua`, `docs/outdated.tar.gz`, `package-lock.json` (empty) | Leftovers, not loaded by the TOC |
| `REVIEW.md`, `research.md` | Historical notes from 2026-04 (a pipeline code review and WoW API migration research), not current guidance |

## Architecture

### Load order

`GiuiceHunterPets.toc` defines the exact load order; a file not listed there is never loaded. Current order:

1. Libraries (`Libs/...`)
2. `locales\locales.xml`
3. `Settings.lua` (saved-variable defaults and the Settings panel)
4. Templates and helpers: `GiuiceHunterPets.xml`, `StablePetList.lua`, `MapPetIndex.lua`, `LocalizedNames.lua`, `PetFinder.lua`, `FamilyData.lua`, `StableMastersData.lua`, `StableMasterIndex.lua`, `StableMasterPins.lua`, `GiuiceHunterPetListItemMixin.lua`, `GiuiceWorldMapButton.lua`
5. Core: `Data.lua`, `LocalizedNamesData.lua`, `PetFinderView.lua`, `GiuiceHunterPets.lua`, `GiuiceTooltipEnhancement.lua`

`Data.lua` loads after the map and finder helpers, so code reads `GHP.pet_by_zones` lazily: the map through `EnsurePetIndexes`, the finder through `GHP.GetPetFinderIndex` (built the first time the finder is shown), the unit tooltip through `GHP.tameableCreatureIndex` on first use.

### Namespace, class guard, saved variables

- Files receive the addon table with `local addonName, GHP = ...`. `MapPetIndex.lua`, `PetFinder.lua`, `FamilyData.lua`, `StableMasterIndex.lua` and `StableMasterPins.lua` also expose it as the global `GHP`; the plain-Lua tests rely on `_G.GHP`.
- Every runtime file returns early unless the player is a Hunter: `select(3, UnitClass("player")) ~= 3`. Code paths are unreachable on other classes.
- `GHP_SavedVars` defaults live in the `defaults` table of `Settings.lua`: `worldMapPins` (`1`), `minimapPins` (`true`), `stableMasterPins` (`true`), `tooltips` (`true`; only `false` turns the unit-tooltip lines off), `position` (`{ point, relativePoint, x, y }`; the older array format is still read), `minimap` (LibDBIcon state, `{ hide = false }`; LibDBIcon also writes `showInCompartment` there), `searchMode` (`"name"`, `"family"` or `"level"`), `finderClass` (`"all"`, `"rare"`, `"elite"` or `"rareelite"`, default `"rareelite"`). The stable family-filter selection is not saved. The client restores saved variables after the addon files run, before `ADDON_LOADED`; tables saved by older versions can lack newer keys, so `Settings.lua` re-applies the defaults on `ADDON_LOADED` and getters must still handle `nil` (`tests/settings_defaults_test.lua`).

### Settings (`Settings.lua`)

A vertical-layout category "Giuice Hunter Pets" built with `Settings.RegisterProxySetting`, in this order:

- **Show Stable Master Pins** (checkbox) calls `GHP.OnStableMasterPinsSettingChanged`.
- **Show Pet Pins on World Map** (dropdown): `1` All, `2` Rare, `3` Elite, `5` Rare and Elite, `4` Disabled. Calls `GHP.OnWorldMapPinsSettingChanged`. Filtering lives in `GHP.GetPetsForMap` (`MapPetIndex.lua`); Rare, Elite and Rare and Elite all include `Rare Elite`. The same value filters the minimap pet pins, and Disabled removes them too.
- **Show Pet Pins on Minimap** (checkbox) calls `GHP.OnMinimapPinsSettingChanged`.
- **Show Pet Info in Beast Tooltips** (checkbox) writes `GHP_SavedVars.tooltips`; the tooltip handler reads it on every call, so there is no callback.
- **Database Name Language** (dropdown): `auto` Follow Client (bilingual on zhCN and ptBR clients, English elsewhere), `bilingual` Chinese + English, `bilingualPtBR` Portuguese (Brazil) + English, `enUS` English, `zhCN` Chinese (Simplified), `ptBR` Portuguese (Brazil), stored in `GHP_SavedVars.nameLanguage` (default `auto`); calls `GHP.OnNameLanguageSettingChanged` to refresh the finder and minimap pins.

`GHP.category_id` is used by the launcher's right click to open this panel.

### Main window (`GiuiceHunterPets.lua`)

On `ADDON_LOADED` it creates `GiuiceHunterPetsFrame` (1200x700, draggable, position saved, closes with Escape, scaled down on small screens), the LibDataBroker launcher "GiuiceHunterPets" with its LibDBIcon minimap button and addon compartment entry (`LibDBIcon:AddButtonToCompartment`; left click toggles the window, right click opens settings), `/hunterpets` (toggles the window) and prints a "loaded" chat line. `GHP.CreatePetFinderView(frame)` (`PetFinderView.lua`) adds two tabs above the left column, "My pets" and "Pet finder"; `frame.activeView` is `"stable"` or `"finder"`.

### Stable view

- `GHP.utils.UpdatePetList(frame, searchText)`: reads `C_StableInfo.GetStabledPetList()` and `GetActivePetList()`, merged by `GHP.utils.MergeActiveAndStabledPets` (active pets first by slot, marked `isActive`, each pet once). Refreshed on window show and on `PET_STABLE_SHOW` / `PET_STABLE_UPDATE`. When stable data is not loaded (state `unloaded`; it may be unavailable away from a stable master or inside instances) a message is shown and only the active pets are listed. Rows (`GiuiceHunterPetListItemTemplate`) are reused from `frame.rows`; each shows portrait, name, family (+ exotic), level and, for active pets, Blizzard's `STABLE_ACTIVE_PET_LIST_LABEL`.
- Filters: search box; search-mode dropdown Name / Family / Level (saved in `searchMode`); family multi-select dropdown whose choices are the families among the listed pets (`GHP.utils.GetPetFamilies`; nothing selected means all).
- `GHP.utils.ShowPetDetails(detailPanel, petInfo)`: widgets created once and updated in place: `ModelScene` (pet's `uiModelSceneID`, default 718), abilities, family, specialization, diet (`C_StableInfo.GetStablePetFoodTypes`), exotic/normal, and `GiuiceHunterActivePetListTemplate` (the 5 call-pet slots, unlocked by the matching Call Pet spell being in the spellbook, plus the secondary-pet slot shown only when `C_StableInfo.IsBonusPetSlotAvailable()` is true).
- `StablePetList.lua`: pure, testable helpers on `GHP.utils` (list state, `FilterStablePets`, `NormalizeSearchMode`, `MergeActiveAndStabledPets`, `GetPetFamilies`, `PruneFamilySelection`, `IndexActivePetsBySlot`, `GetPetDisplayAbilities`).

### Pet finder (`PetFinder.lua`, `PetFinderView.lua`)

- `PetFinder.lua` is pure and reads only static data, never the stable: `GHP.BuildPetFinderIndex` (records sorted by displayed name, then displayed zone; one lower-cased key per record covering both the English data names and the displayed localized names), `GHP.QueryPetFinder(index, text, classFilter)` (plain substring; `all` / `rare` / `elite` / `rareelite` with the map filter's semantics), `GHP.GetPetFinderIndex` (rebuilt when `GHP.pet_by_zones` or the active database name language changes), `GHP.PetHasKnownMap` (non-empty `zone_name` and `zoneID > 0`), `GHP.PetIsInInstance` (non-empty `zone_name` and `zoneID == 0`: an instance-only pet, see Data), `GHP.ResolvePetFinderMapID`, `GHP.GetPetFinderMapRecords`. The zone part of the search key is the `zone_name` (and its localized form), so searching an instance name lists that instance's pets; records with an empty `zone_name` are keyed by the "Unknown location" label.
- `PetFinderView.lua`: search box (filters after a 0.2 s typing pause), classification dropdown (saved in `finderClass`), result count, a virtualised `WowScrollBoxList` of `GiuiceHunterPetFinderRowTemplate` rows (icon, name, level, family and classification, `zone_name` (a zone or an instance name) or "Unknown location"), and a detail panel: family, classification, level, zone, exotic, diet and abilities from `GHP.FAMILY_DATA`, a model and a "Show on map" button. The detail content is a `ModelScene` (scene 718) filling the panel like the stable view's, with the same backdrop (`hunter-stable-bg-art_cunning`, the stable view's no-specialization art) and floor shadow; the text is its regions and the ability rows and button its child frames, so the pet is drawn behind them and they keep their mouse input. Every pet is shown by the scene's `pet` actor (`SetModelByCreatureDisplayID`): the record's `displayId`, else the display ID resolved from `NpcId` by an invisible `PlayerModel` (`SetCreature`, then `GetDisplayInfo` right away, on `OnModelLoaded` or after a 1 s retry; nothing is shown when it stays 0). The scene's orbit camera rotates on left-drag and zooms on the wheel, reset on each selection. When `GHP.PetHasKnownMap` is false the button is replaced by a note: "Inside an instance - no map" (`FINDER_INSTANCE_NO_MAP`) when `GHP.PetIsInInstance` is true, otherwise "Unknown location" (`UNKNOWN_LOCATION`).
- "Show on map" calls `GHP.ShowPetOnMap(record)` (`GiuiceWorldMapButton.lua`): with a chat message it refuses when the location is unknown or `InCombatLockdown()` is true; otherwise it calls `C_Map.OpenWorldMap(mapID)`, hides the main window and places one glowing pin per spawn point of that pet (every record with its `NpcId` on that map), on that map only. Finder pins are removed when the map closes or shows another map; a request the map does not fulfil within 2 s is dropped. Clicking a finder pin sets a waypoint on that spawn point.

### Map pins

Both pin systems use HereBeDragons (`HereBeDragons-2.0`, `HereBeDragons-Pins-2.0`), place pins for the player's current zone (`GHP.GetPlayerPinMapID` in `MapPetIndex.lua`, which returns nil inside instances and walks up from caves and buildings to the zone), take pin frames from pools, and refresh on zone-change events plus `WorldMapFrame` / `Minimap` show hooks. The only pins placed on another map are the finder pins above.

- **Pet pins** (`GiuiceWorldMapButton.lua`; pure logic in `MapPetIndex.lua`: `GHP.BuildMapPetIndex` by `zoneID`, `GHP.GetPetsForMap`, `GHP.BuildMapPinEntries`, `GHP.BuildTameableCreatureIndex`, `GHP.GetClassificationLabel`, `GHP.GetDietLabel`, `GHP.IsExoticFamily`).
  - World map: one pin per pet (`GHP.BuildMapPinEntries` groups records by `NpcId`; the pin sits on the spawn point nearest the centroid), shown on the zone map and parent zone maps, not on continent or world maps (`HBD_PINS_WORLDMAP_SHOW_PARENT`). Hovering adds small markers on the pet's other spawn points, removed on leave or hide. Left click calls `GHP.SetPetWaypoint(mapID, x, y)` (`C_Map.SetUserWaypoint` + `C_SuperTrack.SetSuperTrackedUserWaypoint`; an error message where `C_Map.CanSetUserWaypointOnMap` is false).
  - Pin tooltip: name (family), level range, classification, spawn-point count, exotic label, diet and abilities from `GHP.FAMILY_DATA`, click hint, and a 130px model: `ModelScene` `GHPTooltipModel` when `displayId > 0`, else `PlayerModel:SetCreature(NpcId)`, shown (and the tooltip padded for it) only once a model file loads.
  - Minimap: one 16px pin per spawn point within 500 yards of the player, at most 300, rebuilt after the player moves 150 yards (2 s ticker) or changes zone; tooltip shows the name only; no click action.
  - HereBeDragons owner keys: `GiuiceHunterPetsIcons`, `GiuiceHunterPetsHoverMarkers`, `GiuiceHunterPetsFinderIcons`, `GiuiceHunterPetsMinimapIcons`.
- **Stable master pins**: `StableMastersData.lua` (`GHP.stable_masters`, generated, 401 records), `StableMasterIndex.lua` (index by `zoneID`) and `StableMasterPins.lua` (keys `GiuiceHunterPetsStableMasterIcons` / `GiuiceHunterPetsStableMasterMinimapIcons`, faction filter where `Neutral` is visible to both factions, tooltip labels from client strings, pins also shown on continent and world maps, entry point `GHP.OnStableMasterPinsSettingChanged`). 9 records have `zoneID = 0` (4 named after their instance, 5 with an empty `zone_name`) and never get pins; see Data.

### Tooltip enhancement (`GiuiceTooltipEnhancement.lua`)

On `PLAYER_LOGIN` it registers `TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Unit, ...)` for `GameTooltip`. It adds nothing when `GHP_SavedVars.tooltips == false`, when the unit, GUID, creature type or family is a secret value, or when `C_Secrets.ShouldUnitIdentityBeSecret(unit)` is true. For beasts (creature type ID 1) it appends a header, the family (client name), the classification (`GHP.GetClassificationLabel`), "Tamable" and the creature ID parsed from the GUID. "Tamable" is Yes when the NPC ID is in `GHP.pet_by_zones`, otherwise No; for exotic families (`GHP.IsExoticFamily(familyID)`, by the family ID from `UnitCreatureFamily`'s second return) it reads "Yes (Exotic)" in specialization 1 (Beast Mastery) and "Yes - Requires Beast Mastery" otherwise, including with no specialization.

### Data

- `Data.lua` defines only `GHP.pet_by_zones`, 7,275 generated records: `zone_name`, `zoneID` (a uiMapID, or `0` for no world map), `name`, `minlevel`, `maxlevel`, `class` (`Normal`, `Rare`, `Elite`, `Rare Elite`), `family = { id, name }`, `displayId` (0 for 6,847 records), `NpcId`, `coords = { { x, y }, ... }` in 0-100 map units. Names are English in the data; zhCN display names live in `LocalizedNamesData.lua`.
- `zoneID = 0` means the record has no world map. With a non-empty `zone_name` it is an instance-only record and `zone_name` is the English name of the instance (dungeon, raid or scenario Map name, e.g. "Blackwing Lair"); with an empty `zone_name` the location is unknown. No uiMap has ID 0, so the map indexes file these records under a key no map asks for and they never get pins; the finder shows the instance name or "Unknown location" and offers no "Show on map". The same convention applies to `StableMastersData.lua`.
- Area-ID history: Wowhead gives an AreaTable ID instead of a uiMapID when its `g_mapperData` has no `uiMapId`; the build then wrote that ID into `zoneID` with an empty `zone_name`, which pinned some pets on unrelated maps. `scrapper/area_map_resolver.py` fixes those records from Blizzard's tables. Its candidates were promoted to the root data files on 2026-11-10 (reports: `scrapper/generated/area-resolution-report.md`, `scrapper/generated/stable-master-area-resolution.md`):
  - `Data.lua`: of the 341 area-ID records, 138 now have a uiMap, 158 are instance-named (61 dungeon, 40 raid, 57 scenario) and 45 are unknown, so 203 records have `zoneID = 0`.
  - `StableMastersData.lua`: of 26 area-ID records (none of which pinned anywhere before, since their area IDs matched no uiMapID), 17 now have a uiMap, 4 are instance-named and 5 are unknown.
  - Known caveat: three resolved stable masters are doubtful and not yet checked in game, because the chosen map may not be the one their coordinates belong to: Beastkeeper Krista (area Elysian Hold, resolved to Bastion through its parent area), Darwishi (area Vision of the Twisting Sands, resolved to the orphan Uldum uiMap 1571) and Klystere (area Seat of the Archon, resolved to the orphan Spires of Ascension uiMap 2017).
- `FamilyData.lua` defines `GHP.FAMILY_DATA`, 61 families keyed by creature family ID: `exotic` (0/1), `diet` (English tokens, localised by `GHP.GetDietLabel`), `pet_type` (legacy, not shown) and `abilities` (`{ name = slug, spell_id }`, displayed with the client's spell name and icon). It mirrors `scrapper/families_data.lua`, which carries two manual fixes: Clefthoof (43) exotic and a Whiptail (315) entry. `export_families_to_lua` in `scrapper/hunterpets.py` regenerates that file and would undo them. No `Data.lua` record has family 315, so a Whiptail beast's unit tooltip reads "Tamable: No".
- `LocalizedNamesData.lua` (generated by `python -m scrapper.localized_names`) holds `GHP.localized_names.zhCN` and `.ptBR`: `npcNames` (pet and stable master names by NPC ID), `familyNames` (by creature family ID), `zoneNames` (by uiMapID) and `instanceNames` (English Map name to localized name). `LocalizedNames.lua` resolves the displayed name from the `nameLanguage` setting (`auto` is bilingual on zhCN/ptBR clients and English elsewhere; `bilingual`/`bilingualPtBR` format both as `localized / English`, once when equal) and falls back to the English data name for missing entries.
- `locales/` holds only addon UI strings; there are no per-pet notes.

## Workflow and Testing

- **No build step.** Sync the runtime files into the client and `/reload`: `scripts/stage-addon.sh [AddOns-dir]` rsyncs only the TOC, root `*.lua`/`*.xml`, `locales/`, `icons/`, `Libs/` and the icon (default target is the owner's Linux retail AddOns path); `scripts/stage-addon.sh --stage [dir]` builds a clean copy for packaging. Requires bash and rsync.
  On Windows (PowerShell 5.1): `powershell -ExecutionPolicy Bypass -File scripts\stage-addon.ps1 [-AddOnsDir <AddOns-dir>]` mirrors the same runtime set (root files taken from the TOC, no `*.psd`) into `E:\Games\World of Warcraft\_retail_\Interface\AddOns\GiuiceHunterPets` by default, removing stale files.
- **In-game testing is manual, on a Hunter**, following `docs/in-game-test-script.md`. Watch for Lua errors (`/console scriptErrors 1` or BugSack). The addon must work on a low-level hunter with no specialization and no talents (code that reads specialization or talent state must handle having none), as well as on Beast Mastery with Animal Companion. Also check inside an instance.
- **Lua unit tests** (pure helpers and stubbed WoW API): `powershell -ExecutionPolicy Bypass -File scripts\run-lua-tests.ps1` runs every `tests/*_test.lua` from the repo root with a Lua 5.1 interpreter (LuaJIT via `winget install DEVCOM.LuaJIT`), prints PASS/FAIL per file and exits non-zero on any failure. A single file: `luajit tests/map_pet_index_test.lua`. LuaJIT cannot load `Data.lua` (too many constants), so tests use fixtures or text scans. Files:
  - `map_pet_index_test.lua`: map index, pin filter, one-pin-per-pet grouping.
  - `pet_finder_test.lua`: finder index, search, classification filter, known-map and instance checks.
  - `stable_list_state_test.lua`: stable list state, search and family filter, active/stabled merge, search mode.
  - `family_data_test.lua`: `GHP.FAMILY_DATA`, exotic IDs, classification and diet labels.
  - `unit_tooltip_test.lua`: unit tooltip lines, exotic by family ID, secret values, the tooltip setting.
  - `settings_defaults_test.lua`: saved-variable defaults and upgrade from older tables.
  - `locale_parity_test.lua`: namespace, ptBR and zhCN have every enUS key with the same format specifiers, no hard-coded English labels left in runtime files.
  - `localized_names_test.lua`: database name language selection, zhCN lookups, localized finder search and the setting callback.
  - `stable_master_index_test.lua`, `stable_master_pins_settings_test.lua`: stable master index and pin setting.
- **Python tests**: `python -m unittest discover -s tests/python -p "test_*.py"` (150 tests). As of 2026-11-10 the run reports 37 failures and 1 error, all in `test_refresh_data_cache.py` (45 tests; its expectations lag behind `scrapper/refresh_data.py`). The other five modules pass, including `test_area_map_resolver.py` (82 tests): its pre-resolution checks (138/158/45 pets, 17/4/5 stable masters) run over fixtures in `tests/python/fixtures/` holding the area-ID records of `Data.lua` / `StableMastersData.lua` at commit b381999, and its shipped-data checks assert that the root files hold no area ID and that the resolver leaves them unchanged.
- **Localized names refresh**: `python -m scrapper.localized_names` regenerates `LocalizedNamesData.lua` for `zhCN` and `ptBR` from Blizzard's `CreatureFamily`, `UiMap` and `Map` tables (wago.tools) and Wowhead NPC names, cached under `scrapper/generated/cache/localized_names/`; `scrapper/localized_name_overrides.json` is keyed by locale and supplies names for Wowhead placeholders such as `[Elusive Lavafang]` (zhCN names come from Wowhead zhTW converted to Simplified Chinese; ptBR placeholders fall back to English until translated). Run it after a data refresh adds new NPCs, families or maps.
- **Data refresh**: `python -m scrapper.refresh_data_v_fast` (default, urllib) or `python -m scrapper.refresh_data` (agent-browser backend) with subcommands `collect-pets`, `build-pets --from-cache`, `collect-stable-masters`, `build-stable-masters --from-cache`. Collection is resumable and cached in `scrapper/generated/cache/` (git-ignored). Builds write candidates and reports to `scrapper/generated/`, and are promoted to the repo root by hand after review. `build-pets` uses the shipped `Data.lua` as the fallback baseline (its loader keeps `zoneID = 0` records and drops only entries without an `NpcId`, a `zoneID` or coordinates); stable masters have no baseline. Both builds run the area resolver on records with an empty `zone_name` and a non-zero `zoneID` (reports `scrapper/generated/pet-area-resolution.md` and `scrapper/generated/stable-master-area-resolution.md`), and the validators accept `zoneID = 0`. Follow `docs/research/data-refresh-runbook.md`.
- **Area resolver**: `python -m scrapper.area_map_resolver apply [--kind pets|stable-masters] [--input ...] [--output ...] [--report ...]` rewrites only `zone_name`/`zoneID` of records whose `zone_name` is empty and `zoneID` is not 0, using Blizzard's UiMap, UiMapAssignment, AreaTable and Map tables stored in `scrapper/reference/blizzard/` (build and source URLs in `manifest.json`). A record gets a playable Zone or Orphan uiMap; failing that, `zoneID = 0` with the instance's Map name when its area lies in an instance, otherwise `zoneID = 0` with an empty `zone_name`. Rules are in the module docstring. `--kind pets` (default) reads `Data.lua` and writes `scrapper/generated/Data.area-resolved.candidate.lua` and `area-resolution-report.md`; `--kind stable-masters` reads `StableMastersData.lua` and writes `scrapper/generated/StableMastersData.area-resolved.candidate.lua` and `stable-master-area-resolution.md` (the same report path `build-stable-masters` writes). It refuses to overwrite its input or to change any other line. Both root files are already resolved, so running it on them now changes nothing. `python -m scrapper.area_map_resolver prepare-tables --source <dir of wago.tools CSV exports> --build <build>` refreshes those tables.
- **Editor**: `.vscode/settings.json` points `Lua.workspace.library` at the Ketho wow-api extension annotations.

## Midnight Constraints

- **Secret values.** Since 12.0, inside instances creature identity is returned as "secret values": `UnitGUID`, `UnitName`, `UnitCreatureType`, `UnitCreatureFamily` and similar are tagged `SecretWhenUnitIdentityRestricted` on warcraft.wiki.gg. In addon code, comparing a secret, doing arithmetic on it, indexing a table with it, or passing it to `tonumber`/`strsplit` raises a Lua error. Test with `issecretvalue(v)` and bail out; the unit tooltip also checks `C_Secrets.ShouldUnitIdentityBeSecret(unit)` first.
- **Instances.** Map pin and tooltip code must do nothing inside instances.
- **Frames are never garbage collected.** Pins, list rows and detail widgets must be pooled and reused, never re-created on every refresh. The finder list relies on the ScrollBox's own row pool.
- **Locale-independent logic.** Decide by IDs (creature family ID, NPC ID, classification token), never by localised names.
- **API reference**: warcraft.wiki.gg, the per-function pages and the "Patch 12.x/API changes" pages. Do not rely on memory of older API.

## Other Constraints

- **Libraries**: follow `important-readme.md`. Folder structure inside `Libs/` must match the TOC paths exactly; do not add nested duplicate libraries. Use only the libraries already in `Libs/`.
- **Generated data**: `Data.lua` is about 87k lines. Search it, never read it whole, never reformat it. Prefer fixing data through the pipeline; hand edits must touch only the affected record. `LocalizedNamesData.lua` is generated by `scrapper/localized_names.py`; do not edit it by hand.
- **Localisation**: every user-facing string goes through AceLocale namespace `"GiuiceHunterPets"`: add the key to `locales/ghp-enUS.lua` (base) and to every complete locale (`locales/ghp-ptBR.lua`, `locales/ghp-zhCN.lua`; hunter pets are "ajudantes" in the ptBR client and "猎人宠物" in zhCN), read it with `LibStub("AceLocale-3.0"):GetLocale("GiuiceHunterPets")`, or use a Blizzard global string when its wording is exact. `tests/locale_parity_test.lua` enforces key parity and rejects known hard-coded labels. Pet, family and zone names from the data use `LocalizedNames.lua` (`GHP.GetLocalized*`) so the Database Name Language setting applies; the raw English names stay in `Data.lua`/`StableMastersData.lua`.
- **Icons**: pet pins and finder rows use `icons/PetIcons/32x32/<FamilyName>.blp` only for families in the `PET_ICON_FAMILIES` list in `GiuiceWorldMapButton.lua` (`SetTexture` cannot report a missing file); every other family uses `Interface\Icons\Ability_Hunter_BeastTaming`. A new icon file needs an entry in that list.
- **Learn from other addons**: study how established addons solve a problem and adopt the practices and solutions that work.

## Behavioural Guidelines

These guidelines bias toward caution over speed. For trivial tasks, use judgment.

### 1. Think Before Coding

**Don't assume. Don't hide confusion. Surface tradeoffs.**

Before implementing:
- State your assumptions explicitly. If uncertain, ask.
- If multiple interpretations exist, present them - don't pick silently.
- If a simpler approach exists, say so. Push back when warranted.
- If something is unclear, stop. Name what's confusing. Ask.

### 2. Simplicity First

**Minimum code that solves the problem. Nothing speculative.**

- No features beyond what was asked.
- No abstractions for single-use code.
- No "flexibility" or "configurability" that wasn't requested.
- No error handling for impossible scenarios.
- If you write 200 lines and it could be 50, rewrite it.

Ask yourself: "Would a senior engineer say this is overcomplicated?" If yes, simplify.

### 3. Surgical Changes

**Touch only what you must. Clean up only your own mess.**

When editing existing code:
- Don't "improve" adjacent code, comments, or formatting.
- Don't refactor things that aren't broken.
- Match existing style, even if you'd do it differently.
- If you notice unrelated dead code, mention it - don't delete it.

When your changes create orphans:
- Remove imports/variables/functions that YOUR changes made unused.
- Don't remove pre-existing dead code unless asked.

The test: Every changed line should trace directly to the user's request.

### 4. Goal-Driven Execution

**Define success criteria. Loop until verified.**

Transform tasks into verifiable goals:
- "Add validation" → "Write tests for invalid inputs, then make them pass"
- "Fix the bug" → "Write a test that reproduces it, then make it pass"
- "Refactor X" → "Ensure tests pass before and after"

For multi-step tasks, state a brief plan:
```
1. [Step] → verify: [check]
2. [Step] → verify: [check]
3. [Step] → verify: [check]
```

Strong success criteria let you loop independently. Weak criteria ("make it work") require constant clarification.

<!-- codewiki:start -->
## CodeWiki

Codex uses the shared `.agents/skills/codewiki-<name>/SKILL.md` tree for CodeWiki skills, plus Codex-owned hooks and agents under `.codex/`.

CodeWiki is not query-time RAG. It maintains a persistent, human-reviewed markdown wiki that compounds project knowledge across sessions. Use it as durable project memory: read/query the wiki before answering questions that depend on project history, and keep the wiki current when sources or substantial code changes add durable knowledge.

### Operating Flow

- At session start for wiki work: read `.codewiki/config.yml`, `wiki/SCHEMA.md`, `wiki/index.md`, and recent `wiki/log.md` before ingest/query/lint/absorb.
- New external source in `wiki/raw/` or user asks to process docs: use `codewiki-ingest`. Raw sources are immutable; wiki edits are proposed for review.
- User asks how the project works, why a decision was made, or where knowledge lives: use `codewiki-query` and cite wiki pages rather than inventing answers.
- User asks what to do next, resumes a session, starts a feature, or needs routing across CodeWiki workflows: use `codewiki-flow` to choose the next focused skill.
- New feature or larger change: use `codewiki-prd`, then `codewiki-tasks`, then `codewiki-process` to work one task at a time inside the generated phases.
- After a substantial coding session: run `codewiki-absorb` deliberately to capture durable lessons, entities, decisions, and issues from recent changes.
- Periodically or when drift is suspected: run `codewiki-lint` and `codewiki-breakdown` to find contradictions, stale claims, orphan pages, and missing high-signal pages.
- When setting up or auditing Obsidian usage: use `codewiki-obsidian` to keep vault structure, attachments, wikilinks, Dataview-ready frontmatter, and graph navigation compatible with CodeWiki.
- When `.codewiki/state/pending-absorb.jsonl` exists, treat it as a pending follow-up signal: invoke `codewiki-wiki-updater` for durable wiki-relevant changes, or explicitly defer the same work to `codewiki-absorb` at the next completed phase or explicit user request.
- After `codewiki-wiki-updater` proposes a non-trivial wiki change, invoke `codewiki-verifier` for read-only contradiction, reference, frontmatter, index, log, and backlink review before applying approved wiki edits.
- Hooks provide optional context and persistent change signals; they do not replace deliberate ingest/query/absorb/lint work or human approval of wiki writes.

### Schema Discipline

- Treat `wiki/SCHEMA.md` as the routing contract for page types, frontmatter, tag taxonomy, page thresholds, archive policy, index metadata, and log format.
- Raw markdown sources should preserve provenance fields such as `source_url`, `ingested`, and `sha256`; use `codewiki-ingest`/`codewiki-lint` to detect unchanged sources or source drift.
- Wiki pages should make uncertainty visible with `confidence`, `contested`, `contradictions`, and `sources` frontmatter instead of presenting weak claims as settled facts.
- New tags must be added to the schema taxonomy before use. Do not create pages for passing mentions; prefer updating existing pages unless the schema thresholds justify a new page.
- Substantial query answers can be proposed as durable pages under `wiki/queries/` or `wiki/comparisons/`; trivial lookups should stay in chat.
- Use the verifier agent for read-only review of proposed wiki changes that touch frontmatter, tags, confidence, contradictions, archive moves, index/log updates, or backlinks.

### Skills

- `codewiki-ingest`, `codewiki-query`, `codewiki-lint`
- `codewiki-absorb`, `codewiki-breakdown`, `codewiki-obsidian`
- `codewiki-prd`, `codewiki-tasks`, `codewiki-process`, `codewiki-flow`

### Approval Boundary

- Treat `wiki/` as human-reviewed knowledge.
- Propose wiki edits first and wait for approval before writing them.
- Use the verifier agent as a read-only check when a wiki change needs contradiction, reference, or index review.

### Codex Hooks

- `.codex/config.toml` enables `[features] codex_hooks = true`
- `.codex/hooks.json` wires `UserPromptSubmit`, `PostToolUse`, and loop-safe `Stop`
- `UserPromptSubmit` may load short prompt-level wiki context from `.codewiki/hooks/pre-wiki-context.sh` when the prompt is wiki-relevant
- Prompt context is filtered by explicit CodeWiki/wiki workflow terms and deduped per emitted context fingerprint under `.codewiki/state/`
- `PreToolUse` is not wired by default; `.codex/hooks/pre-tool-use.sh` remains packaged for future opt-in blocking guardrails
- `PostToolUse` records deduped pending absorb state through `.codewiki/hooks/post-verify.sh`; visible hook context is debug-only
- `Stop` wraps `.codewiki/hooks/session-end.sh` without blocking by default, records deduped lifecycle state, and respects `stop_hook_active` to avoid continuation loops
- `CODEWIKI_HOOK_DEBUG=1` writes hook diagnostics to state logs; `CODEWIKI_HOOK_CONTEXT_BYPASS=1` bypasses prompt-context dedupe only for diagnostics

### Important Paths

- Hooks: `.codex/hooks.json`, `.codex/config.toml`
- Agents: `.codex/agents/`
- Wiki: `wiki/`
- Schema: `wiki/SCHEMA.md`
- Raw sources: `wiki/raw/`
- PRD/task workflow: `.codewiki/tasks/`
- Config: `.codewiki/config.yml`
- Pending absorb state: `.codewiki/state/pending-absorb.jsonl`
- Backlinks index: `wiki/_backlinks.json`
<!-- codewiki:end -->

@RTK.md
