<!-- refreshed: 2026-11-10 -->
# Codebase Structure

**Analysis Date:** 2026-11-10

## Directory Layout

```text
GiuiceHunterPets/
├── GiuiceHunterPets.toc            # Manifest and load order (only listed files load)
├── Settings.lua                    # Saved-variable defaults and the settings panel
├── GiuiceHunterPets.xml            # Row, active-pet, call-pet bar and finder row templates
├── StablePetList.lua               # Pure stable-list helpers (GHP.utils)
├── MapPetIndex.lua                 # Pure map index, pin filter, labels, player pin map
├── PetFinder.lua                   # Pure finder index, query, known-map / instance checks
├── FamilyData.lua                  # GHP.FAMILY_DATA (hand copy of scrapper/families_data.lua)
├── StableMastersData.lua           # GHP.stable_masters (generated, 401 records)
├── StableMasterIndex.lua           # Stable master index by zoneID
├── StableMasterPins.lua            # Stable master world map and minimap pins
├── GiuiceHunterPetListItemMixin.lua# Mixins for the XML templates
├── GiuiceWorldMapButton.lua        # Pet pins, pin tooltip, waypoints, "Show on map"
├── Data.lua                        # GHP.pet_by_zones (generated, 7,275 records)
├── PetFinderView.lua               # Tabs and the pet finder view
├── GiuiceHunterPets.lua            # Main window, launcher, /hunterpets, stable view
├── GiuiceTooltipEnhancement.lua    # Beast unit tooltip lines
├── huntericon.blp                  # TOC icon
├── locales/                        # AceLocale tables + locales.xml
├── Libs/                           # Vendored libraries
├── icons/                          # Pin icons (PetIcons/32x32); petFamilies/ is unused
├── scrapper/                       # Python data pipeline, reference tables, generated outputs
├── scripts/                        # Staging and Lua test runner
├── tests/                          # Lua tests; tests/python/ for the pipeline
├── docs/                           # Runbook, in-game test script, CurseForge text, research, plans
├── spec-interview/                 # Spec, plan and record of the 2026-11 improvement cycle
├── wiki/                           # CodeWiki knowledge base (raw/ is immutable)
└── .planning/                      # GSD planning artifacts and this codebase map
```

Root documents: `AGENTS.md` (agent guidance; `CLAUDE.md` imports it), `RTK.md`, `readme.md`, `important-readme.md` (library update procedure), `REVIEW.md` and `research.md` (older review and research notes).

Leftovers not loaded by the TOC: `Data.lua.bak`, `GiuiceHunterPets.zip`, `scrapper/Data.lua`, `docs/outdated.tar.gz`, `package-lock.json`.

## Directory Purposes

**`locales/`:** `ghp-enUS.lua` (base), `ghp-ptBR.lua` (complete), `ghp-esES.lua` (empty stub, falls back to English), loaded through `locales.xml`.

**`Libs/`:** LibStub, CallbackHandler-1.0, AceLocale-3.0, LibDataBroker-1.1, LibDBIcon-1.0, HereBeDragons (2.0 + Pins). Paths must match the TOC.

**`icons/`:** `icons/PetIcons/32x32/<FamilyName>.blp` and `HighLight.blp`. Only families listed in `PET_ICON_FAMILIES` (`GiuiceWorldMapButton.lua`) use their file; others use `Interface\Icons\Ability_Hunter_BeastTaming`.

**`scrapper/`:**
- Current pipeline: `refresh_data.py` (CLI, `agent-browser` or python backend), `refresh_data_v_fast.py` (CLI with `FastFetcher`; recommended), `wowhead_source.py` / `wowhead_source_v_fast.py` (URLs, fetchers, Listview and `g_mapperData` extraction), `source_cache.py` (HTML cache and manifest), `data_records.py` (record dataclasses), `existing_pet_data.py` (loads the shipped `Data.lua` as fallback), `area_map_resolver.py` (area ID to uiMapID, instance names), `lua_export.py` (export and validation).
- `reference/blizzard/`: trimmed UiMap, UiMapAssignment, AreaTable and Map CSVs plus `manifest.json` (build 12.1.5.70783).
- `families_data.lua`: source of `FamilyData.lua`.
- Legacy, not used by the current pipeline: `hunterpets.py`, `hunterpets.ipynb`, `wow_pets.db`, `hunter_pets.lua`, `zones.json`, `zones.lua`, `pet_families.json`, `Data.lua`.

**`scrapper/generated/`:** candidates (`Data.candidate.lua`, `Data.area-resolved.candidate.lua`, `StableMastersData.lua`, `StableMastersData.area-resolved.candidate.lua`, `Data.sample.lua`) and reports (`pet-fallback.md`, `pet-skipped.md`, `pet-scraper-vs-baseline-diff.md`, `stable-master-skipped.md`, `area-resolution-report.md`, `stable-master-area-resolution.md`; `pet-area-resolution.md` and blocker / validation-error files appear after the corresponding build). `cache/` and `refresh-manifest.json` are git-ignored. The two area-resolved candidates are the files promoted to the root `Data.lua` and `StableMastersData.lua`.

**`scripts/`:** `stage-addon.ps1` (Windows, mirrors runtime files into the AddOns folder), `stage-addon.sh` (bash + rsync; `--stage` for a clean copy), `run-lua-tests.ps1`.

**`tests/`:** `family_data_test.lua`, `locale_parity_test.lua`, `map_pet_index_test.lua`, `pet_finder_test.lua`, `settings_defaults_test.lua`, `stable_list_state_test.lua`, `stable_master_index_test.lua`, `stable_master_pins_settings_test.lua`, `unit_tooltip_test.lua`; `tests/python/`: `test_area_map_resolver.py`, `test_data_records.py`, `test_lua_export.py`, `test_refresh_data_cache.py`, `test_source_cache.py`, `test_wowhead_source.py`; `tests/python/fixtures/`: `pet_area_records_b381999.lua`, `stable_master_area_records_b381999.lua` (pre-resolution records for the resolver tests).

**`docs/`:** `research/data-refresh-runbook.md` (pipeline runbook, Portuguese), `in-game-test-script.md`, `desc-curse.md`, `research/` and `plans/` notes, dated `superpowers/` plans and specs (historical).

## Key File Locations

**Entry points:** `GiuiceHunterPets.toc`; `GiuiceHunterPets.lua` (`ADDON_LOADED`, `/hunterpets`); `GiuiceWorldMapButton.lua` and `StableMasterPins.lua` (map hooks and zone events); `GiuiceTooltipEnhancement.lua` (`PLAYER_LOGIN`); `python -m scrapper.refresh_data_v_fast` / `scrapper.refresh_data` / `scrapper.area_map_resolver`.

**Configuration:** `GiuiceHunterPets.toc`, `Settings.lua`, `.vscode/settings.json`.

## Where to Add New Code

- **Stable list behaviour:** pure logic in `StablePetList.lua` (test in `tests/stable_list_state_test.lua`); frames and WoW calls in `GiuiceHunterPets.lua`.
- **Rows and active-pet UI:** layout in `GiuiceHunterPets.xml`, behaviour in `GiuiceHunterPetListItemMixin.lua`.
- **Pet finder:** search logic in `PetFinder.lua` (`tests/pet_finder_test.lua`); UI in `PetFinderView.lua`; map opening in `GHP.ShowPetOnMap` (`GiuiceWorldMapButton.lua`).
- **Pet pins:** pure filtering/grouping in `MapPetIndex.lua` (`tests/map_pet_index_test.lua`); rendering in `GiuiceWorldMapButton.lua`.
- **Stable master pins:** `StableMasterIndex.lua`, `StableMasterPins.lua` (`tests/stable_master_*_test.lua`).
- **Tooltip lines:** `GiuiceTooltipEnhancement.lua` (`tests/unit_tooltip_test.lua`).
- **Settings:** `Settings.lua` defaults and controls (`tests/settings_defaults_test.lua`); the owning module exposes the callback.
- **Strings:** keys in `locales/ghp-enUS.lua` and `locales/ghp-ptBR.lua` (`tests/locale_parity_test.lua`).
- **New runtime file:** add it to `GiuiceHunterPets.toc` in the right position.
- **Generated data fields:** `scrapper/data_records.py`, `scrapper/wowhead_source.py`, `scrapper/lua_export.py`, `scrapper/existing_pet_data.py`; tests under `tests/python/`.
- **Area resolution rules:** `scrapper/area_map_resolver.py` (`tests/python/test_area_map_resolver.py`).

## Special Directories

| Directory | Generated | Committed |
|---|---|---|
| `Libs/` | No (vendored) | Yes |
| `icons/` | No | Yes |
| `scrapper/reference/blizzard/` | Trimmed exports | Not yet (untracked on 2026-11-10) |
| `scrapper/generated/` | Yes | Partly (cache and manifest ignored) |
| `scrapper/__pycache__/`, `tests/python/__pycache__/` | Yes | Some `.pyc` files are tracked |
| `wiki/raw/` | No | Yes; immutable sources |
| `.planning/` | Mapper output and GSD state | Yes |

---

*Structure analysis: 2026-11-10*
