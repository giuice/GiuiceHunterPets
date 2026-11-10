<!-- refreshed: 2026-11-10 -->
# Coding Conventions

**Analysis Date:** 2026-11-10

## Naming Patterns

**Files:**
- Runtime Lua files sit at the repository root with PascalCase names: `GiuiceHunterPets.lua`, `GiuiceWorldMapButton.lua`, `StablePetList.lua`, `MapPetIndex.lua`, `PetFinder.lua`, `PetFinderView.lua`, `FamilyData.lua`, `StableMasterPins.lua`.
- XML and TOC follow the addon name: `GiuiceHunterPets.xml`, `GiuiceHunterPets.toc`.
- Locale files: `locales/ghp-<locale>.lua` (`ghp-enUS.lua`, `ghp-ptBR.lua`, `ghp-esES.lua`), loaded by `locales/locales.xml`.
- Python modules use snake_case under `scrapper/` (`refresh_data.py`, `area_map_resolver.py`, `existing_pet_data.py`); `_v_fast` suffix marks the urllib-based fast backend.
- Tests: `tests/<feature>_test.lua` and `tests/python/test_<module>.py`.

**Functions:**
- Public Lua functions live on `GHP` or `GHP.utils` with PascalCase names: `GHP.BuildMapPetIndex`, `GHP.QueryPetFinder`, `GHP.PetIsInInstance`, `GHP.utils.FilterStablePets`.
- Local helpers mostly use PascalCase (`EnsurePetIndexes`, `LowerText`, `ShowFinderDetail`); a few older ones keep lower camelCase (`getMinimapData` in `GiuiceWorldMapButton.lua`). Match the surrounding file.
- Mixin methods use colon syntax on global mixin tables named in the XML: `GiuiceHunterPetListItemMixin:SetPetInfo`, `GiuiceHunterActivePetListMixin:Refresh`.
- Python: snake_case functions, leading underscore for private helpers (`_resolve_records`, `_write_text_atomic`), PascalCase dataclasses (`PetRecord`, `StableMasterRecord`, `AreaResolution`, `UiMapRow`).

**Variables and constants:**
- Lua locals use lower camelCase; file constants use UPPER_SNAKE (`UNLOADED_MESSAGE`, `SEARCH_DELAY`, `WORLD_MAP_PIN_KEY`, `MINIMAP_PIN_RANGE`).
- Saved settings live only in `GHP_SavedVars`; other state goes on `GHP`.
- Generated data keys are fixed and must be preserved: `zone_name`, `zoneID`, `name`, `minlevel`, `maxlevel`, `class`, `family`, `displayId`, `NpcId`, `coords` (pets); `npcID`, `name`, `zone_name`, `zoneID`, `coords`, `faction` (stable masters).
- `zoneID = 0` means "no world map": with a `zone_name` it is an instance-only record, with an empty `zone_name` the location is unknown.

## Code Style

- No formatter or linter configuration exists (no `stylua.toml`, `.luacheckrc`, `pyproject.toml`, `ruff.toml`, `.editorconfig`).
- Lua: 4-space indentation in project files; `GiuiceHunterPets.lua` keeps some older style (e.g. the `backgroundForPetSpec` table). Do not reformat unrelated code.
- Python: 4-space indentation, type hints, `from __future__ import annotations` in pipeline modules; `scrapper/area_map_resolver.py` documents its rules in a module docstring.
- Never lint or reformat `Libs/`, `Data.lua` or `StableMastersData.lua`.
- Shell commands in agent instructions are prefixed with `rtk` (`RTK.md`).

## Imports and Load Order

- Lua has no import system: `GiuiceHunterPets.toc` decides order. A file that uses another file's `GHP` functions must load after it, or read them lazily.
- Every runtime file starts with `local addonName, GHP = ...` (or `addonTable` plus `_G.GHP` fallback in files the tests load) and a Hunter class guard.
- Python: future import, standard library, then local `scrapper.` imports. Tests import from the repository root (`from scrapper.area_map_resolver import ...`).

## Localisation

- Every user-facing string comes from AceLocale namespace `"GiuiceHunterPets"`: base keys in `locales/ghp-enUS.lua`, full translation in `locales/ghp-ptBR.lua` (hunter pets are "ajudantes"), or an exact Blizzard global string (e.g. `MINIMAP_TRACKING_STABLEMASTER`, `FACTION`).
- Pet, family and zone names from the data stay English.
- Logic never depends on localised names; it uses IDs.

## Error Handling

- `assert` for required libraries in `GiuiceHunterPets.lua` (LibStub, LibDataBroker-1.1, LibDBIcon-1.0).
- Pure helpers return safe empty values (`GHP.GetPetsForMap` returns `{}` with no map or with pins disabled).
- `pcall` around `C_StableInfo.GetStablePetFoodTypes` and around `PlayerModel:SetCreature` (pin tooltip and finder models).
- Secret values: test with `issecretvalue` and bail out before comparing, indexing or converting.
- Python: `SourceFetchError` wraps fetch failures; semantic shape problems raise `ValueError` and are recorded as manifest `parse_error` plus report files; validators return lists of error strings; CLIs return integer exit codes. The area resolver refuses to write when `--output` equals `--input` or when lines other than `zone_name`/`zoneID` would change.

## Logging

- Runtime: `print` only for the "loaded" line and the finder's refusal messages (unknown location, in combat).
- Python: progress with `print(..., flush=True)`; failures as markdown reports under `scrapper/generated/`.
- Lua tests print `PASS ...` lines and fail with `error`/`assert`.

## Comments

- Brief comments tied to WoW API behaviour, load order or data conventions (e.g. the zoneID-0 comments in `PetFinder.lua` and `scrapper/existing_pet_data.py`).
- Do not edit comments in `Libs/`.

---

*Convention analysis: 2026-11-10*
