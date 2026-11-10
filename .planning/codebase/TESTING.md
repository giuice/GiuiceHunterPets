<!-- refreshed: 2026-11-10 -->
# Testing Patterns

**Analysis Date:** 2026-11-10

## Test Framework

**Runners:**
- Lua: plain Lua 5.1 scripts under `tests/`, run from the repository root. `scripts/run-lua-tests.ps1` runs every `tests/*_test.lua` with the first Lua 5.1 interpreter it finds (`luajit`, `lua5.1`, `lua`, or the default LuaJIT install path), prints `PASS` / `FAIL` per file and exits 1 on any failure (2 when no interpreter is found). No Busted or LuaUnit.
- Python: standard-library `unittest` under `tests/python/`. No pytest or coverage configuration.

**Run commands:**
```bash
powershell -ExecutionPolicy Bypass -File scripts\run-lua-tests.ps1           # all Lua tests
luajit tests/pet_finder_test.lua                                              # one Lua file
python -m unittest discover -s tests/python -p "test_*.py"                    # all Python tests
python -m unittest tests.python.test_area_map_resolver                       # one Python module
```

**Manual in-game testing:** `docs/in-game-test-script.md` (Hunter only; low-level hunter with no specialization, Beast Mastery with Animal Companion, inside an instance, ptBR client).

## Status on 2026-11-10

- Lua: all 9 files pass.
- Python: 150 tests, `FAILED (failures=37, errors=1)`:
  - `test_area_map_resolver.py`: 82 tests, all pass. `PreResolutionDataTest` and `PreResolutionStableMastersTest` run the resolver over fixtures in `tests/python/fixtures/` (the area-ID records of `Data.lua` / `StableMastersData.lua` at commit b381999, before the resolved candidates were promoted); `ShippedDataTest` and `ShippedStableMastersTest` check the root files (no area ID left, resolver is a no-op).
  - `test_refresh_data_cache.py`: 45 tests, 37 failures and 1 error; its expectations lag behind `scrapper/refresh_data.py` (manifest status `"parse_error"` vs expected `"error"`, report wording, a mocked `generate_pets` without the `from_cache` keyword).
  - `test_data_records.py` (7), `test_lua_export.py` (5), `test_source_cache.py` (6), `test_wowhead_source.py` (5) pass.

## Test Files

**Lua (`tests/`):**

| File | Covers |
|---|---|
| `map_pet_index_test.lua` | `MapPetIndex.lua`: map index, pin filter (all / rare / elite / rare and elite / disabled), one-pin-per-pet grouping and representative point |
| `pet_finder_test.lua` | `PetFinder.lua`: index, search, classification filter, `GHP.PetHasKnownMap`, `GHP.PetIsInInstance`, independence from the stable, query timing |
| `stable_list_state_test.lua` | `StablePetList.lua`: list state, search and family filter, active/stabled merge, search mode |
| `family_data_test.lua` | `FamilyData.lua`, exotic IDs, classification and diet labels; text scan of `Data.lua` |
| `unit_tooltip_test.lua` | `GiuiceTooltipEnhancement.lua` with stubbed API: lines, exotic by family ID, secret values, the tooltip setting |
| `settings_defaults_test.lua` | `Settings.lua` with stubbed Settings API: defaults and upgrade from tables saved by 1.1 |
| `locale_parity_test.lua` | ptBR has every enUS key with the same format specifiers; no audited hard-coded labels in runtime files |
| `stable_master_index_test.lua` | `StableMasterIndex.lua`: index by `zoneID`, cache invalidation |
| `stable_master_pins_settings_test.lua` | `StableMasterPins.lua` with stubbed HereBeDragons: toggle refresh, independent pin keys, faction filter, tooltip |

**Python (`tests/python/`):** `test_area_map_resolver.py` (rules, orphan and map-level fallbacks, instance naming, coordinate check, byte-preserving apply, baseline loader with `zoneID = 0`, reports, stable masters, pre-resolution fixture runs, shipped-data invariants), `test_refresh_data_cache.py` (collect/build flow over a temp cache), `test_source_cache.py`, `test_wowhead_source.py`, `test_data_records.py`, `test_lua_export.py`.

## Patterns

**Lua:**
- Each file sets `package.path = "./?.lua;" .. package.path`, builds a minimal `GHP` (and `_G.GHP`), stubs only the WoW globals it needs (`LibStub` returning a small AceLocale stub, `UnitClass` returning Hunter, `CopyTable`, Settings or HereBeDragons stubs), then loads the file under test with `dofile` or `loadfile(path)(addonName, GHP)`.
- Locale strings come from loading `locales/ghp-enUS.lua` (and `ghp-ptBR.lua` where checked) through the stub.
- Local assertion helpers (`assertEqual`, `assertTableLength`) call `error(..., 2)`; scripts print `PASS ...` lines.
- LuaJIT cannot load `Data.lua` (too many constants): use inline fixtures, or scan the file as text with `io.open`.

**Python:**
- `unittest.TestCase` classes; `tempfile.TemporaryDirectory()` for cache, manifest and output files.
- Network access is injected: `SourceCache(cache_dir, manifest_path, fetcher=...)`; fetch failures are simulated by raising `HTTPError` from the fetcher. No live Wowhead requests.
- Resolver tests build small `BlizzardTables` fixtures in code; the pre-resolution classes read `scrapper/reference/blizzard/` and `tests/python/fixtures/*_b381999.lua`, the shipped-data classes the root data files.

## Gaps

- No automated test of frame layout, model loading, map rendering, waypoints or "Show on map"; these are manual (`docs/in-game-test-script.md`).
- No coverage tooling or CI.

---

*Testing analysis: 2026-11-10*
