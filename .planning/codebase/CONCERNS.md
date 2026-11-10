<!-- refreshed: 2026-11-10 -->
# Codebase Concerns

**Analysis Date:** 2026-11-10

Only concerns that are still true on this date. Earlier concerns that were resolved (frame churn in the stable list and pins, stable master data not shipped, minimap setting reading `false` as `true`, locale path casing, the unused family-info window, tooltip beast detection by localised strings, multi-flavour interface list) are not repeated.

## Data

**Pets and stable masters with no world map:**
- `Data.lua`: 203 records have `zoneID = 0`. 158 are instance-only (`zone_name` is the instance's Map name: 61 party dungeon, 40 raid, 57 scenario); 45 have an empty `zone_name` (location unknown: 25 coords-uncorroborated, 8 orphan map inside a scenario, 6 no assignment, 4 dungeon-only map, 2 ambiguous map-level assignment). See `scrapper/generated/area-resolution-report.md`.
- `StableMastersData.lua`: 9 records have `zoneID = 0`, 4 instance-named and 5 unknown (`scrapper/generated/stable-master-area-resolution.md`).
- Impact: these records never get pins; the finder shows "Inside an instance - no map" or "Unknown location" instead of "Show on map".

**Doubtful stable master resolutions:**
- Three of the 17 stable masters resolved by `scrapper/area_map_resolver.py` are questionable: Beastkeeper Krista (area Elysian Hold resolved through its parent to Bastion, uiMap 1533), Darwishi (Vision of the Twisting Sands resolved to the orphan Uldum uiMap 1571) and Klystere (Seat of the Archon resolved to the orphan Spires of Ascension uiMap 2017). Stable masters skip the coordinate corroboration check, so these need an in-game check.

**Whiptail family missing from pet data:**
- `FamilyData.lua` and `scrapper/families_data.lua` have family 315 (Whiptail), but no `Data.lua` record has family 315, so a Whiptail beast's unit tooltip reads "Tamable: No".

**Manual fixes in family data can be overwritten:**
- `scrapper/families_data.lua` carries two hand fixes (Clefthoof 43 exotic, Whiptail 315 entry). `export_families_to_lua` in `scrapper/hunterpets.py` regenerates that file and would undo them; `FamilyData.lua` is a hand copy.

**Generated pet data is large:**
- `Data.lua` is about 4.9 MB and 87,308 lines, loaded on every Hunter login. LuaJIT cannot load it in tests (too many constants), so tests use fixtures or text scans.

## Pipeline

**Python tests are red (150 tests: 37 failures, 1 error):**
- `tests/python/test_refresh_data_cache.py` (45 tests: 37 failures, 1 error): expectations lag behind `scrapper/refresh_data.py` (manifest status `"parse_error"` vs expected `"error"`, report wording, a mocked `generate_pets` without the `from_cache` keyword).
- Impact: real regressions in the cache flow are hard to see. The other five modules pass.

**Two command shapes in `scrapper/refresh_data.py`:**
- Deprecated `pets` and `stable-masters` subcommands remain beside `collect-*` / `build-* --from-cache`; they build from cache only. `scrapper/refresh_data_v_fast.py` exposes only the four current subcommands.

**Wowhead scraping is fragile:**
- Collection depends on Wowhead HTML shape and can hit HTTP 403 (Cloudflare). The build falls back to the shipped `Data.lua` per pet; stable masters have no baseline, so a stable master build depends fully on the cache.

**Same report path from two commands:**
- `build-stable-masters` and `python -m scrapper.area_map_resolver apply --kind stable-masters` both write `scrapper/generated/stable-master-area-resolution.md`; the later run overwrites the earlier report.

## Repository hygiene

- Tracked artifacts that are not loaded by the TOC: `Data.lua.bak`, `GiuiceHunterPets.zip`, `scrapper/Data.lua`, `docs/outdated.tar.gz`, `package-lock.json` (empty `packages`), and `scrapper/__pycache__/*.pyc` / `tests/python/__pycache__/*.pyc`.
- `icons/petFamilies/` is not referenced by any code.
- No script checks that `GiuiceHunterPets.zip` matches the current tree; `scripts/stage-addon.sh --stage` builds a clean copy instead.

## Runtime and testing

**WoW UI behaviour is verified manually only:**
- The Lua tests cover pure helpers and stubbed modules (settings defaults, unit tooltip, stable master pins). Frame layout, model loading, world map and minimap rendering, waypoints and "Show on map" are covered only by `docs/in-game-test-script.md`.

**Pin and model details that need in-game confirmation:**
- The stable master icon `Interface\Icons\INV_Misc_Horseshoe_01`, tooltip models for records with `displayId = 0` (6,847 records; the model is requested by NPC ID and shown only once a file loads), and pins on orphan maps newly assigned by the resolver.

## Security

- `AgentBrowserFetcher` in `scrapper/refresh_data.py` runs the `agent-browser` CLI through `subprocess`; fetch targets are built from fixed Wowhead URL helpers. Keep URL input fixed and review generated Lua before promotion.
- No credentials or `.env` files are used.

---

*Concerns audit: 2026-11-10*
