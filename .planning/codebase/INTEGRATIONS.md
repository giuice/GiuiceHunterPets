<!-- refreshed: 2026-11-10 -->
# External Integrations

**Analysis Date:** 2026-11-10

## World of Warcraft Client APIs (runtime)

All runtime code runs inside the game client session; there are no addon-managed credentials.

- **Stable:** `C_StableInfo` (`GetStabledPetList`, `GetActivePetList`, `GetStablePetInfo`, `GetStablePetFoodTypes`, `IsPetFavorite`, `IsAtStableMaster`, `IsBonusPetSlotAvailable`) in `GiuiceHunterPets.lua` and `GiuiceHunterPetListItemMixin.lua`.
- **Map and waypoints:** `C_Map` (`GetBestMapForUnit`, `GetMapInfo`, `OpenWorldMap`, `SetUserWaypoint`, `CanSetUserWaypointOnMap`), `C_SuperTrack.SetSuperTrackedUserWaypoint`, `IsInInstance`, `WorldMapFrame`, `Minimap` in `GiuiceWorldMapButton.lua`, `MapPetIndex.lua` (`GHP.GetPlayerPinMapID`) and `StableMasterPins.lua`.
- **Spells and specialization:** `C_Spell` (`GetSpellName`, `GetSpellTexture`, `GetSpellInfo`), `C_SpellBook.IsSpellInSpellBook`, `C_SpecializationInfo.GetSpecialization`.
- **Tooltips and secrets:** `TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Unit, ...)`, `UnitCreatureType`, `UnitCreatureFamily`, `UnitGUID`, `issecretvalue`, `C_Secrets.ShouldUnitIdentityBeSecret` in `GiuiceTooltipEnhancement.lua`.
- **UI:** `CreateFrame` (including `ModelScene`, `PlayerModel`, `WowScrollBoxList` with `CreateScrollBoxListLinearView`), `Settings.RegisterVerticalLayoutCategory` / `RegisterProxySetting`, `C_Timer`, slash command `/hunterpets`.

## Vendored Addon Libraries

Loaded by `GiuiceHunterPets.toc` from `Libs/` (update procedure in `important-readme.md`):

- `LibStub`, `CallbackHandler-1.0`, `AceLocale-3.0` (all UI strings, namespace `"GiuiceHunterPets"`).
- `LibDataBroker-1.1` and `LibDBIcon-1.0`: launcher object, minimap button and addon compartment entry (`LibDBIcon:AddButtonToCompartment`) in `GiuiceHunterPets.lua`.
- `HereBeDragons-2.0` and `HereBeDragons-Pins-2.0`: world map and minimap pins. Owner keys: `GiuiceHunterPetsIcons`, `GiuiceHunterPetsHoverMarkers`, `GiuiceHunterPetsFinderIcons`, `GiuiceHunterPetsMinimapIcons` (`GiuiceWorldMapButton.lua`); `GiuiceHunterPetsStableMasterIcons`, `GiuiceHunterPetsStableMasterMinimapIcons` (`StableMasterPins.lua`).

## External Data Sources (offline pipeline)

- **Wowhead** pages: `https://www.wowhead.com/hunter-pets` (families), `https://www.wowhead.com/pet=<family-id>` (tameable NPCs), `https://www.wowhead.com/npc=<npc-id>` (`g_mapperData` coordinates), `https://www.wowhead.com/search?q=stable%20master` (stable masters). Fetched by:
  - `scrapper/refresh_data_v_fast.py` with `FastFetcher` from `scrapper/wowhead_source_v_fast.py` (urllib, gzip, optional `brotli`, keep-alive, referer chain, jitter); the recommended backend;
  - `scrapper/refresh_data.py` with `--backend agent-browser` (default; `AgentBrowserFetcher` runs the `agent-browser` CLI through `subprocess`) or `--backend python` (`fetch_text` in `scrapper/wowhead_source.py`).
  - No authentication.
- **Blizzard client tables** (UiMap, UiMapAssignment, AreaTable, Map) exported as CSV from wago.tools, trimmed and stored in `scrapper/reference/blizzard/` (build 12.1.5.70783, source URLs in `manifest.json`). Refreshed with `python -m scrapper.area_map_resolver prepare-tables --source <dir> --build <build>`; read offline by `scrapper/area_map_resolver.py`.

## Data Storage

- **Saved variables:** `GHP_SavedVars` (account-wide, declared in the TOC, defaults in `Settings.lua`).
- **Shipped data:** `Data.lua`, `FamilyData.lua`, `StableMastersData.lua`.
- **Pipeline cache:** `scrapper/generated/cache/` (HTML, file names from a SHA-256 of the URL) and `scrapper/generated/refresh-manifest.json` (per-URL `status` `ok` / `error` / `parse_error`); both git-ignored.
- **Pipeline outputs:** candidates and markdown reports in `scrapper/generated/` (`pet-fallback.md`, `pet-skipped.md`, `pet-scraper-vs-baseline-diff.md`, `pet-area-resolution.md`, `stable-master-skipped.md`, `stable-master-area-resolution.md`, `area-resolution-report.md`, blocker and validation-error files when a build fails).
- **Legacy:** `scrapper/wow_pets.db` (SQLite) and `scrapper/hunterpets.py` (Playwright + SQLite scraper that also exports `scrapper/families_data.lua`); comparison only, not used by the current pipeline.

## CI/CD and Distribution

- No CI configuration.
- Distribution is a WoW addon folder; `scripts/stage-addon.ps1` (Windows) and `scripts/stage-addon.sh` (bash + rsync) copy only runtime files; `--stage` in the bash script builds a clean copy for packaging. `GiuiceHunterPets.zip` is an old tracked package.
- CurseForge description: `docs/desc-curse.md`. Repository: `https://github.com/giuice/GiuiceHunterPets`.

## Environment

- No environment variables or secrets are required.

---

*Integration audit: 2026-11-10*
