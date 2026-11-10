# Research: how RareScanner works (and what GiuiceHunterPets could adopt)

Date: 2026-11-09. Source studied: the installed copy at `E:\Games\World of Warcraft\_retail_\Interface\AddOns\RareScanner` (paths below are relative to it). Legend: **[V]** verified in source, **[I]** inferred (not proven by the code read).

## 0. Identity, licence, libraries

- TOC: `## Version: 12.1.5.5`, `## Interface: 120105`, `## X-Date: Nov. 3, 2026`, authors maqjav and Maciza-Tyrande, `## SavedVariables: RareScannerDB`, addon-compartment hooks, 11 locales. [V]
- **Licence: `## X-License: All Rights Reserved` (RareScanner.toc).** No LICENSE or changelog file for the addon itself (only `ExternalLibs/LibQTip-1.0/LICENSE.txt`). So: ideas only; do not copy code or data tables into this repo. [V]
- Libraries (`ExternalLibs/Libs.xml`): Ace3 (Addon, Locale, Console, GUI, Config, DB, DBOptions, Serializer, Comm), LibSharedMedia, LibQTip, HereBeDragons (+Pins), LibDialog, Krowi_WorldMapButtons, LibDBIcon, LibTime, LibAboutPanel. [V]
- Release cadence: `RSConstants.CURRENT_DB_VERSION = 233` (`Core/Libs/RSConstants.lua:36`) is bumped per data release and triggers a migration pass; ".5" on a 12.1.5 build dated 3 Nov suggests several releases per patch. [V for values, I for cadence]

## 1. Detection

All events are registered in `RSEventHandler.RegisterEvents` (`Core/Service/RSEventHandler.lua:1058`) on the alert button. [V]

| Source | Event / API | Function |
|---|---|---|
| Minimap vignettes (main source) | `VIGNETTE_MINIMAP_UPDATED` -> `C_VignetteInfo.GetVignetteInfo(id)` | `OnVignetteMinimapUpdated` |
| World-map vignettes (optional, throttled to 1 per 10 s) | `VIGNETTES_UPDATED` -> `C_VignetteInfo.GetVignettes()` filtered by `onWorldMap` | `OnVignettesUpdated` |
| Nameplates | `NAME_PLATE_UNIT_ADDED` | `OnNamePlateUnitAdded` -> `HandleEntityWithoutVignette` |
| Mouseover / target / soft-target | `UPDATE_MOUSEOVER_UNIT`, `PLAYER_TARGET_CHANGED`, `PLAYER_SOFT_INTERACT_CHANGED` (it even sets `softTargetInteract` CVars, restoring the originals later) | same handler |
| NPC yells/emotes | `CHAT_MSG_MONSTER_YELL/EMOTE/SAY`: GUID -> name lookup -> per-zone message table `private.MONSTER_EMOTE` | `OnChatMsgMonster` |
| Player auras / delve toasts | `UNIT_AURA` (spellID -> entity table), `DISPLAY_EVENT_TOASTS` | `OnUnitAura`, `OnDisplayEventToasts` |
| Tracking blips (Hunter tracking, Find Treasure...) | Every 1 s, probes a grid of minimap points with `Minimap:UpdateMouseoverAtPoint` + `C_TooltipInfo.GetMinimapMouseover()`, matches tooltip names against the zone's known names, clusters hits and converts minimap pixels to map coords (`C_Minimap.GetViewRadius`, `C_Map.GetMapWorldSize`, `GetPlayerFacing`) | `Core/Service/RSMinimapTracking.lua` (`StartScan`, `Probe`, `FinishScan`) |
| Kills / loot | `PARTY_KILL`, `UNIT_DIED`, `LOOT_OPENED` (`GetLootSourceInfo`) | `OnPartyKill`, `OnLootOpened` |
| Completion | `QUEST_TURNED_IN`, `CRITERIA_EARNED`, `ACHIEVEMENT_EARNED`, `NEW_MOUNT/PET/TOY_ADDED`, `TRANSMOG_COLLECTION_UPDATED` | various |

Entity IDs come from `strsplit("-", guid)` (`FixVignetteInfo`, `RSButtonHandler.lua:59`) or `C_CreatureInfo.GetCreatureID(guid)`. [V]

**On detection** (`RSButtonHandler.AddAlert` -> `ShowAlert`): de-duplicates the same entity seen by two systems within 5 s (`preFoundAlerts`) and re-alerts only after a rescan timer (`RSNotificationTracker`); applies filters (zone, entity, instance, taxi, pet battle, cinematic); then `FlashClientIcon()`, `PlaySoundFile` (custom sounds folder supported, `RSAudioAlerts.lua`), chat/raid messages, and shows a **`SecureActionButtonTemplate` button** (`RareScanner.lua:53`) whose `macrotext` is `/cleartarget /targetexact <name>` + optional raid marker and `/ping`, with a 3D `PlayerModel:SetDisplayInfo(displayID)` preview and a loot bar. Queue with prev/next navigation arrows. Also auto waypoint, "recently seen" pin animation on the map, and an optional account/char macro `RS_MACRO` rebuilt while moving with `/targetexact` lines for nearby non-vignette rares (`RSMacro.lua`, kept under 255 chars). [V]

**Midnight handling** [V]:
- `issecretvalue()` checks before every comparison of GUIDs, names, `UnitIsUnit`/`UnitIsDead`/`UnitExists` results, chat message text, spell IDs (`RSEventHandler.lua:45,63,150,163,230,262,369,650`; tooltip scanners; telemetry).
- `scrubsecretvalues(updateInfo)` for `UNIT_AURA` payloads (`RSEventHandler.lua:1034`).
- `InCombatLockdown()` defers secure button Show/Hide to `PLAYER_REGEN_ENABLED` (`pendingToShow`), and blocks `EditMacro`/`CreateMacro`.
- `IsInInstance()`: alerts suppressed in instances unless opted in; minimap-blip scanner, routes, player pin all stop in instances.
- No use of `C_Secrets` (GiuiceHunterPets already uses `C_Secrets.ShouldUnitIdentityBeSecret`). `FixVignetteInfo` splits `vignetteInfo.objectGUID` without a secret check; it relies on vignettes not being secret in the open world. [V code, I safety]

## 2. Data and "always up to date"

**Static tables** (`Tables/*.lua`, plain Lua assigned into the private namespace, ~4.1k NPCs, ~2.5k containers) [V]:
- `NPC_INFO[npcID] = { zoneID = <uiMapID> | { [uiMapID] = {x,y,artID,overlay} }, artID = {...}, x = 6640, y = 5680, overlay = {"3830-6240", ...}, displayID, questID = {...}, achievementID, reset, questReset, warbandQuestID, friendly = {"A"}, factionID, minieventID, zoneQuestId, noVignette, worldmap, prof, renown }` with a trailing `--Name` comment. Coordinates are integers x10000 (`RSUtils.FixCoord` divides by 10000); `x,y` is one representative spot, `overlay` the other spawn spots.
- `artID` (`C_Map.GetMapArtID`) separates phased versions of the same uiMapID.
- `MAP_ENTITIES[uiMapID][artID][1|2|3] = { ids }` is a prebuilt per-map index (NPC / container / event), so no index building at load time.
- Separate `NpcLootTables` (item lists) and `NpcLootChanceTables` (`[itemID] = dropPercent`), `NpcSpawnInfoTables` (respawn min/max/exact/onTime, hand-maintained with a documented schema), `ZoneTables`, `AchievementTables`, `Pets.lua` (battle-pet drops, not hunter pets), `Guide/Guide.lua` (entrance/path markers).
- **NPC names are not shipped.** They are resolved per client locale with `C_TooltipInfo.GetHyperlink("unit:Creature-0-0-0-0-<id>-0")`, retried every 1 s until the server answers, and cached in `RareScannerDB.global.rare_names[locale]` (`Core/Libs/RSTooltipScanners.lua`). Same for quest names.
- No generator, URL or build stamp inside the tables; the uniform formatting, trailing name comments, drop-chance percentages and the precomputed `MAP_ENTITIES` index point to an offline generation pipeline (likely Wowhead/wago-based; the custom-NPC help text links wago.tools UiMap and Wowhead). [I]

**Runtime learning, persisted in `RareScannerDB` (AceDB global/char)** [V]:
- `global.rares_found / containers_found / events_found[id] = { mapID, artID = {...}, coordX, coordY, atlasName, foundTime }`, written on every detection (`RSGeneralDB.AddAlreadyFoundEntity` / `UpdateAlreadyFoundEntity`) and refreshed with the player's own position when targeting or looting a rare close by (`UpdateAlreadyFoundEntityPlayerPosition`, `CheckInteractDistance`). Pins are drawn from this too, so a moved spawn self-corrects locally.
- `global.entities_nodb[mapID][artID]`: entities seen that are missing from the shipped DB; drawn on the map; pruned at load once a release adds them (`RefreshAlreadyFoundEntitiesNoDB`).
- Learned loot per NPC/container (`LOOT_OPENED`), container names, "resettable container" flags, killed/opened state with respawn times.
- `CURRENT_DB_VERSION` change triggers `UpdateRareNamesDB` + `RefreshDatabaseData`: re-sync names, de-dupe learned loot, re-derive killed state from quests, clean stale entries, then a forced vignette scan. All heavy loops run through time-budgeted routines (`Core/Libs/RSRoutines.lua`, `debugprofilestop()` deadline + `C_Timer.After(0, ...)`).
- **Telemetry (opt-in)**: records sightings/deaths/shard, shares respawn samples over AceComm (GUILD, PARTY/RAID, WHISPER) and exports a deflate+Base64 string for upload to `https://rarescanner-telemetry.pages.dev/` (`Core/Plugins/TelemetryPlugin/*`, `RSConstants.TELEMETRY_PORTAL_URL`). Hooks run under `pcall` with an error cap.
- **Author tooling behind `DEBUG_MODE`**: `RSQuestTracker.FindCompletedHiddenQuestID` diffs `C_QuestLog.GetAllCompletedQuestIDs()` after a kill to discover hidden "already killed" quest IDs; `multitiple_spawns` logs new coordinates. This is how new data is harvested in game. [V code, I purpose]

So "always up to date" = frequent data releases + reading live game state (vignettes are server-driven, so a rare is detected even if the DB lacks it) + local self-correction + crowd telemetry for respawns. [V/I]

**Already killed / collected**: `C_QuestLog.IsQuestFlaggedCompleted(questID)` (and `...OnAccount` for warband-only entries) on the hidden tracking quests in `questID`, achievement criteria (`GetAchievementCriteriaInfo`), killed DB with respawn timers (`RSRespawnTracker`), and "if detected alive, un-kill it" (`ShowAlert`). Collections (`RSCollectionsDB`) scan mount/pet/toy/transmog/decor journals to filter loot. [V]

## 3. Map display

- **World map: its own canvas, not `WorldMapFrame:AddDataProvider` and not HBD.** `RSWorldMap:GetMapFrame` creates a child frame on `WorldMapFrame.ScrollContainer.Child`, listens to `EventRegistry` `"MapCanvas.MapSet"` for the **viewed** map, and reimplements the provider API (`AddDataProvider`, `AcquirePin` with one `CreateFramePool` per template, `RemoveAllPinsByTemplate`, `EnumeratePinsByTemplate`). Pins rescale on `OnCanvasScaleChanged` via `Lerp(startScale,endScale, zoomPercent)` (`MapCanvas/RSWorldMap.lua`, `RSPinMixin.lua`). [V] Avoiding Blizzard's data-provider list is probably about taint on the Midnight world map. [I]
- Pins for any map: `RSMap.GetMapPOIs(mapID)` uses `MAP_ENTITIES` for that map + learned + recently seen entries, then filters per entity (zone filter, killed, quest-completed, achievement done, faction, renown, profession, world quest already showing it, a Blizzard vignette/AreaPOI already showing it, "not seen for N minutes"). [V]
- **Density**: one pin per entity at its representative spot; clicking shows the `overlay` spawn spots as small pins (`RSEntityPinMixin:ShowOverlay`). Entities closer than `MINIMUM_DISTANCE_PINS_WORLD_MAP = 0.005` (normalized) merge into a `RSGroupPinTemplate` (`CreateGroups`, `RSMap.lua:41`). Shift/Alt/Ctrl click = waypoint / filter / overlay. [V]
- Minimap: `HereBeDragons-Pins` `AddMinimapIconMap` from a `CreateFramePool` of `RSMinimapPinTemplate`, rebuilt only on zone change or state change (`RSMinimap.RefreshAllData`). HBD is also used for route lines. [V]
- World-map button (Krowi_WorldMapButtons) opens a `rootDescription:CreateCheckbox` menu with per-type toggles (dead, not discovered, friendly, achievement, profession, custom groups) and a search box (`SearchBar/RSSearchMixin.lua`) that filters pins by name and pings matches. [V]

## 4. UX and options

AceConfig option tables registered into the Settings panel (`Options/RSOptions.lua`): General, Sound, Display, Custom NPCs, NPC/Container/Event filters, Zone filters, Loot, Map. Per-entity filter modes (all / alerts only / world map only), per-zone filters, "ignore completed entities", "show dead", rescan timer, instance/taxi/pet-battle scanning toggles, sounds and volume. Custom NPCs import a one-line text format `NPCID MAPID:XXXX-YYYY,... LOOT DISPLAYID GROUP` (help text in `Locales/RareScanner-enUS.lua`). Explorer window (`ExplorerPlugin`, 2.8k lines) browses all entities with search and collectible filters. Waypoints: `C_Map.SetUserWaypoint(UiMapPoint.CreateFromCoordinates(...))` + `C_SuperTrack.SetSuperTrackedUserWaypoint(true)`, plus TomTom and WaypointUI if present (`Core/Service/RSWaypoints.lua`). Localisation: AceLocale for UI text and per-entity notes (`NOTE_<id>`), live tooltip lookup for entity names. [V]

## 5. Hunter-relevant knowledge

No tameable flags, pet families or `UnitCreatureFamily` use anywhere in Core/Tables. [V] Reusable *techniques* only: minimap-blip scanning works with Hunter tracking (the option text names "Hunter trackings"); `displayID` per NPC for model previews; the non-vignette detection path. Its data cannot be reused (licence).

## What GiuiceHunterPets could adopt

Effort: S (< 1 day), M (a few days), L (a week+). All Midnight work must keep the existing rules: `issecretvalue` before any use, no work inside instances, pooled frames.

| # | Improvement | What the user gets | APIs | Effort | Risks |
|---|---|---|---|---|---|
| 1 | **Pins for the viewed map**, not only the player's zone | Plan a taming trip from the world map | `EventRegistry` `"MapCanvas.MapSet"` or `WorldMapFrame:GetMapID()` on map change; HBD `AddWorldMapIconMap` keyed by viewed map | S-M | Pin count per refresh (pairs with #2); keep the no-pins-inside-instances rule |
| 2 | **One pin per NPC + spawn spots on click/hover** (representative point + overlay), plus distance-based grouping | Readable maps despite 163k coordinates; much fewer frames | Pure Lua clustering in `MapPetIndex.lua` (testable); pooled overlay pins | M | Choosing the representative spot; data has no centroid today (compute in pipeline) |
| 3 | **Rare/elite tameable alert** when a vignette or nameplate of an NPC in the tameable index appears (sound, flash, chat line, optional target button) | The "RareScanner moment" for hunters (spirit beasts, rare skins) | `VIGNETTE_MINIMAP_UPDATED`, `C_VignetteInfo.GetVignetteInfo`/`GetVignettePosition`, `NAME_PLATE_UNIT_ADDED`, `UnitGUID`, `PlaySound`, `FlashClientIcon`; secure button + `/targetexact` only out of combat | M | Secret GUIDs (check every value), `InCombatLockdown` for secure frames, spam control (dedupe + rescan timer) |
| 4 | **Learn positions at runtime** into `GHP_SavedVars` (npcID -> uiMapID, x, y, lastSeen) from vignettes/nameplates/target/mouseover of indexed NPCs, and draw them | Self-fixes the 341 records with a Wowhead area ID instead of a uiMapID | `C_Map.GetBestMapForUnit("player")`, `C_Map.GetPlayerMapPosition` (unit positions are not available, so player position near the NPC, or `GetVignettePosition`) | M | SavedVariables growth (cap entries); approximate coords |
| 5 | **Export learned corrections** as a copyable string (like RS telemetry export) and an importer in the `scrapper/` pipeline | Closes the loop: players' sightings feed the next `Data.lua` | EditBox copy frame; optional `C_EncodingUtil` compress/Base64 if available in 12.x (verify) | M | Manual step for users; validation in the pipeline |
| 6 | **Localized NPC names** via tooltip hyperlink lookup, cached per locale | Non-English clients see their own names; search by local name | `C_TooltipInfo.GetHyperlink("unit:Creature-0-0-0-0-<id>-0")`, retry with `C_Timer` | S | Server throttling (do lazily, only for visible pins); verify not secret |
| 7 | **"Hide already tamed / owned look"** using a cached stable snapshot | Requested on CurseForge | `C_StableInfo.GetStabledPetList()` on `PET_STABLE_SHOW/UPDATE`, saved to `GHP_SavedVars`; compare creature or display IDs (fields to verify on warcraft.wiki.gg) | M | Stable data only at a stable master; `displayId` is 0 for 6.8k records, so match by creatureID |
| 8 | **Learn displayIDs / tameability from the player's own stable** (each stabled pet confirms a tameable creature and its look) | Fills model previews over time | Same as #7 | S | Same field verification |
| 9 | **Per-family / per-class filters and a search box on the map** | Requested per-family filter; quick find | Blizzard `Menu` API (`rootDescription:CreateCheckbox`) from a map button; Settings for persistence | M | UI work; keep filtering pure and testable |
| 10 | **Waypoint on pin click** | Navigate to a tameable | `C_Map.SetUserWaypoint`, `UiMapPoint.CreateFromCoordinates`, `C_SuperTrack.SetSuperTrackedUserWaypoint`; TomTom if loaded | S | None notable |
| 11 | **Track Beasts blip scanning** (find tameables on the minimap when the hunter tracking is active) | Detects tameables with no vignette or nameplate | `C_Minimap.GetTrackingInfo`, `Minimap:UpdateMouseoverAtPoint`, `C_TooltipInfo.GetMinimapMouseover` | L | Name matching (needs localized names, #6), CPU (time budget), fragile coordinate math; experimental in RS |
| 12 | **Time-budgeted index builds** and a data-version key that triggers one-off migrations of saved data | No load hitch from 7.3k records; safe evolution of `GHP_SavedVars` | `debugprofilestop`, `C_Timer.After(0)` | S | Lazy access order (Data.lua loads late) |
| 13 | **Pre-built per-map index in the generated data** (like `MAP_ENTITIES`) and integer coordinates | Smaller `Data.lua`, faster load | Pipeline change only | M | Regenerate and re-test; keep `GHP.pet_by_zones` contract or migrate callers |

Suggested first slice: #1, #10, #3 (vignette path only), #4. They give visible value, reuse existing HBD pools and tests, and start the self-correcting data loop that is the real reason RareScanner "stays up to date".
