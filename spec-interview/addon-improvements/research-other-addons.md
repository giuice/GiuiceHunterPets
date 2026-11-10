# Research: other hunter addons, Blizzard APIs and data sources

Date: 2026-11-09. Scope: everything except RareScanner (covered in `research-rarescanner.md`).
Legend: **[V]** verified on the cited page or by a measurement, **[I]** inferred or from memory, not checked.
CurseForge comment threads require sign-in and could not be read, so "what players ask for" relies on addon pages and forum threads.

## 1. Addon landscape

### Retail hunter addons (12.x)

| Addon | Last file / client | Downloads | Licence | What it does | Data source |
|---|---|---|---|---|---|
| [Hunter Pet Stable Management](https://www.curseforge.com/wow/addons/hunter-pet-stable-management) (Ginutty) | 2026-09-14, 12.1.5 | 24.7k | All Rights Reserved | Owned-pets panel (list/grid/grouped, ability filters, account stats, export, teams, roulette, favourites synced with Blizzard's). Models Browser with filters for **Owned**, favourites, rares, name keepers, **nearby**, family, expansion and location. Special-tames panel checks the player's unlocks. TomTom, Broker, ElvUI, localisation, remote stable view. | Bundled curated data, "Petopia notes", a user correction form [V]. How "owned" is matched is not stated [I: displayID]. |
| [Tame Helper](https://www.curseforge.com/wow/addons/tame-helper) | 2026-10-13, 12.1.5 | 10.6k | ARR (GitHub source) | `/tamehelp`: which families you can tame given tomes, race and spec. Missing unlocks shown as item links. | Static unlock table plus race/spec detection [V] |
| [Hunter Tame Tracker](https://www.curseforge.com/wow/addons/hunter-tame-tracker) | 2026-04-18, 12.0.5 | 3.3k | MIT | 11 taming unlocks, All/Missing/Unlocked filter, TomTom `/way` output, Wowhead link copy. | Static, checks learned spells [V] |
| [HandyNotes: Hunter Tamer](https://www.curseforge.com/wow/addons/handynotes-hunter-tamer) (BadCase) | 2025-06-02, 11.1.7 | 15.8k | ARR | HandyNotes pins on world map and minimap, model popup, search by name/family/type/continent/rare, click pin to set waypoint, TomTom routing across continents, **cycles through spawn points until found**, raid marker and alert on sighting, `/htinfo` to report wrong coordinates or map IDs. | Static (6,200 creatures, 237 without coordinates), user corrections [V] |
| [HandyNotes: Hunter Tamer Resurrected](https://www.curseforge.com/wow/addons/handynotes-hunter-tamer-resurrected) | 2026-08-11, 12.1.0 | 4.3k | ARR | API port of the above. No Midnight beasts, maintainer has stopped [V]. | Same static data |
| [Shiny Hunter](https://www.curseforge.com/wow/addons/shiny-hunter) | 2026-08-22, 12.1.0 | 0.9k | ARR | Tameable **rares** only (632 rares, 5,400+ spawn points). Map marks still-needed in red and done in turquoise, spawn routing, auto-detection of rares passed nearby, journal filled only by real tames or kills, zone completion trophies, 6 locales including ptBR, no network. | Static catalogue plus runtime recording, `/shiny share` export [V] |
| [Hunter Pet Tooltip](https://www.curseforge.com/wow/addons/hunter-pet-tooltip) | 2026-08-05, 12.1.0 | 0.6k | GPLv3 | Family and taming requirement in unit tooltips. Author says a tamed pet loses its source NPC ID. | Not stated [V] |

### Retired retail addons (no longer updated; their downloads show the demand)

| Addon | Last update | Downloads | Licence | Notable features |
|---|---|---|---|---|
| [Hunter Pets](https://www.curseforge.com/wow/addons/hunter-pets) | 2017 (7.1.5) | 335.5k | ARR | Tameable browser in a **Collections journal tab**, filters by rarity, exotic, type, expansion, buff. Stable of alts viewable anywhere. Data learned from stable visits [V]. |
| [Improved Stable Frame](https://www.curseforge.com/wow/addons/improved-stable-frame) | 2023 (10.1.7) | 157.8k | GPLv3 | One-page stable, search by name/family/talent [V]. Blizzard's 10.2.7 stable rework made it redundant [I]. |
| [Aspect Of The Hunter](https://www.curseforge.com/wow/addons/aspect-of-the-hunter) | 2023 (10.1.7) | 110.9k | ARR | Custom stable with sorting, pet logging, rare/elite pins, **rare pet alerts** [V]. |
| [The Hunter's Menagerie](https://www.curseforge.com/wow/addons/hunterpets-bugfix-fork) | 2020 (8.3) | 40.9k | ARR | Fork of Hunter Pets; map hidden after 8.0 broke it [V]. |
| [iStableMaster](https://www.curseforge.com/wow/addons/istablemaster) | 2024 (10.2.5) | 8.7k | Ace3 BSD | View-only stable anywhere, favourites, sorting, "Beast Squads". Planned (never built): look gallery, family multi-filter, map tracking with alerts, tameable tooltip [V]. |

### WoW Forever flavour (client 1.60.1, not retail; useful as feature ideas)

| Addon | Downloads | Licence | Ideas worth noting |
|---|---|---|---|
| [TrueshotLodge](https://www.curseforge.com/wow/addons/trueshotlodge) (updated 2026-11-08) | 40.1k | MIT | Opt-in **Collect Mode** records tames and sightings for upload, a "bounties" list of most-needed data, a "verified tame" marker, cached stable [V]. |
| [Hunter Pet Atlas](https://www.curseforge.com/wow/addons/hunter-pet-atlas) | 5.5k | ARR | Colour-variant gallery per family, rares with approximate respawn and last seen, **Discoveries** (records beasts missing from its DB), opens from the **addon compartment**. Data from Petopia Forever and Wowhead [V]. |
| [Hunter Field Guide](https://www.curseforge.com/wow/addons/hunter-field-guide) | 0.7k | ARR | Bestiary filter by **collection status**, auto-records new tames, "Field Plans" shortlist [V]. |
| [Blackthornes Pets](https://www.curseforge.com/wow/addons/blackthornes-pets) | 24.5k | ARR | Tooltip shows what a beast would teach; learns it from real tames [V]. |

### General map and rare addons hunters use

| Addon | Last file / client | Downloads | Relevance |
|---|---|---|---|
| [HandyNotes](https://www.curseforge.com/wow/addons/handynotes) | 2026-11-03, 12.1.0 | 61.7M | Plugin framework that draws notes on the map being viewed. Hunter Tamer is a plugin [V]. |
| [SilverDragon](https://www.curseforge.com/wow/addons/silver-dragon) ([GitHub](https://github.com/kemayo/wow-silverdragon)) | 2026-10-24, 12.1.5 | 31.7M | Detects rares through vignettes, nameplates, mouseover/target and chat yells, with party/guild sync [V]. Midnight data is hand-curated in the author's HandyNotes plugin and copied in verbatim (`Data/Midnight/sync.files`). `tools/dataminer.py` pulls NPC data from Wowhead and wowdb [V, repo]. |
| [NPCScan](https://www.curseforge.com/wow/addons/npcscan) | 2026-08-15, 12.1.0 | 59.4M | Nameplate, vignette and mouseover detection, target button after combat [V]. |
| [TomTom](https://www.curseforge.com/wow/addons/tomtom) | 2026-11-07, 12.1.5 | 92.9M | Arrow plus `/way` [V]. Other addons call `TomTom:AddWaypoint(mapID, x, y, opts)` [I]. |
| [All The Things](https://www.curseforge.com/wow/addons/all-the-things) | 2026-11-08, 12.1.7 | 62.3M | Its page lists battle pets, mounts and so on; hunter tames are not mentioned [V], so not covered [I]. |

**Gap:** no maintained retail addon combines tameable pins for all beasts (not only rares) with Midnight data, owned/missing awareness and a family filter. HandyNotes Hunter Tamer had most of this but stopped at 11.1.7. HPSM has owned/missing in a browser, but its page does not mention map pins [V].

## 2. Blizzard APIs (retail 12.1.5)

Sources: Blizzard's generated API docs mirrored at Gethe/wow-ui-source (`live` branch), plus warcraft.wiki.gg pages.

| API | What it gives | Restrictions | Source |
|---|---|---|---|
| `C_StableInfo` | 14 functions: `GetStabledPetList`, `GetActivePetList`, `GetStablePetInfo`, `GetNumStablePets`, `GetNumActivePets`, `GetAvailablePetSpecInfos`, **`GetStablePetFoodTypes(index)`** (diet), `IsPetFavorite`/`SetPetFavorite`, `IsAtStableMaster`, `IsBonusPetSlotAvailable`, `PickupStablePet`, `SetPetSlot`, `ClosePetStables`. Events: `PET_STABLE_SHOW/UPDATE/CLOSED`, `PET_STABLE_FAVORITES_UPDATED`, `PET_INFO_UPDATE`. `PetInfo` has slotID, icon, name, level, familyName, specialization, type, **petAbilities, specAbilities** (11.1.0), **displayID**, isFavorite, isExotic, uiModelSceneID (default 718), petNumber, **creatureID**, **specID** (11.1.0). | `SecretArguments = AllowedWhenUntainted` on 6 functions only. No secret returns. | [V] [StableInfoDocumentation.lua](https://raw.githubusercontent.com/Gethe/wow-ui-source/live/Interface/AddOns/Blizzard_APIDocumentationGenerated/StableInfoDocumentation.lua), [wiki GetStablePetInfo](https://warcraft.wiki.gg/wiki/API_C_StableInfo.GetStablePetInfo) |
| `C_CreatureInfo.GetCreatureFamilyIDs` / `GetCreatureFamilyInfo(id)` | All family IDs, **localised family name**, icon fileID | AllowedWhenUntainted | [V] [wiki](https://warcraft.wiki.gg/wiki/API_C_CreatureInfo.GetCreatureFamilyInfo) |
| `UnitCreatureFamily(unit)` | Localised name and (since 11.1.5) family **id**. Works on almost all beasts, **including untameable ones**; nil when no creature of that family is tameable. | **SecretWhenUnitIdentityRestricted** | [V] [wiki](https://warcraft.wiki.gg/wiki/API_UnitCreatureFamily) |
| `UnitCreatureType`, `UnitGUID` | Type name/id, GUID | **SecretWhenUnitIdentityRestricted** | [V] UnitDocumentation.lua |
| `UnitCreatureID(unit)`, `C_CreatureInfo.GetCreatureID(guid)` | Creature ID without parsing the GUID (listed in the 12.0.0 API changes) | UnitCreatureID: **RequiresUnitIdentityAccess, SecretWhenUnitIdentityRestricted** | [V] [wiki](https://warcraft.wiki.gg/wiki/API_UnitCreatureID), [12.0.0 changes](https://warcraft.wiki.gg/wiki/Patch_12.0.0/API_changes) |
| `C_Secrets.ShouldUnitIdentityBeSecret(unit)` | Pre-check before reading identity | AllowedWhenUntainted | [V] [wiki](https://warcraft.wiki.gg/wiki/API_C_Secrets.ShouldUnitIdentityBeSecret) |
| `C_RestrictedActions.IsAddOnRestrictionActive`, `ADDON_RESTRICTION_STATE_CHANGED` | Ask whether addon restrictions (restricted maps, combat) are active | not checked | [V] names only, 12.0.0 changes page |
| **Is this creature tameable?** | **No such API.** A search of Blizzard's API docs for "Tame" finds only `Enum.PetTameResult` (Ok, InvalidCreature, CreatureAlreadyOwned, **NotTameable**, CantControlExotic, TooHighLevel, ...), the outcome of a tame attempt, plus battle-pet tamer APIs. No API says which looks the player owns, except `PetInfo.displayID` for stabled pets. | | [V] gh code search, [PetConstantsDocumentation.lua](https://raw.githubusercontent.com/Gethe/wow-ui-source/live/Interface/AddOns/Blizzard_APIDocumentationGenerated/PetConstantsDocumentation.lua) |
| `C_VignetteInfo` | `GetVignettes()`, `GetVignetteInfo(guid)` (objectGUID, name, vignetteID, onMinimap, onWorldMap, isDead, atlasName, type...), `GetVignettePosition(guid, uiMapID)`. Events `VIGNETTE_MINIMAP_UPDATED(guid, onMinimap)`, `VIGNETTES_UPDATED`. Only rares and events have vignettes, ordinary beasts do not [I]. | AllowedWhenUntainted on 5 functions, **no secret flags in the docs** [V]. Behaviour in instances not checked [I]. | [V] [VignetteInfoDocumentation.lua](https://raw.githubusercontent.com/Gethe/wow-ui-source/live/Interface/AddOns/Blizzard_APIDocumentationGenerated/VignetteInfoDocumentation.lua) |
| `TooltipDataProcessor.AddTooltipPostCall`, `C_TooltipInfo.*` | Structured tooltip data (`TooltipUtil.SurfaceArgs` fills guid and lines). Already used by the addon. | Secret handling of `tooltipData.guid` is not documented on the wiki pages read; keep the `issecretvalue` guard [I] | [V] [10.0.2 API changes](https://warcraft.wiki.gg/wiki/Patch_10.0.2/API_changes) |
| `C_Map.SetUserWaypoint(UiMapPoint)`, `C_Map.CanSetUserWaypointOnMap`, `C_SuperTrack.SetSuperTrackedUserWaypoint(true)` | Native waypoint and arrow, no TomTom needed (since 9.0.1) | AllowedWhenUntainted | [V] [SetUserWaypoint](https://warcraft.wiki.gg/wiki/API_C_Map.SetUserWaypoint), [SuperTrack](https://warcraft.wiki.gg/wiki/API_C_SuperTrack.SetSuperTrackedUserWaypoint) |
| Map canvas: `WorldMapFrame:AddDataProvider`, `MapCanvasDataProviderMixin` (`RefreshAllData`, **`OnMapChanged`**, `RemoveAllData`), `MapCanvasPinMixin` (pooled via `AcquirePin`, `SetPosition`, scale and alpha limits) | Draws pins for **whatever map is being viewed** | none | [V] [MapCanvas_DataProviderBase.lua](https://raw.githubusercontent.com/Gethe/wow-ui-source/live/Interface/AddOns/Blizzard_MapCanvas/MapCanvas_DataProviderBase.lua) |
| HereBeDragons-Pins (vendored) | Already a world-map data provider. `AddWorldMapIconMap(ref, icon, uiMapID, x, y, showFlag)` with `HBD_PINS_WORLDMAP_SHOW_PARENT/CONTINENT/WORLD`. Pins registered per uiMapID show when that map (or its parent) is viewed. | none | [V] `Libs/HereBeDragons/HereBeDragons-Pins-2.0.lua` |
| Addon compartment | TOC `## AddonCompartmentFunc`, `...FuncOnEnter`, `...FuncOnLeave` (10.1.0), or `AddonCompartmentFrame:RegisterAddon`. The vendored LibDBIcon already supports `db.showInCompartment` / `AddButtonToCompartment`. The TOC has `IconTexture` but no compartment entry yet. | none | [V] [wiki](https://warcraft.wiki.gg/wiki/Addon_compartment), [TOC format](https://warcraft.wiki.gg/wiki/TOC_format) |
| TOC `Title-ptBR` / `Notes-esES`, `## Category` (11.1.0) | Localised addon-list entry and grouping | none | [V] TOC format page |
| `C_PetJournal` | Battle pets only, out of scope | | |

Secret values, per the [wiki](https://warcraft.wiki.gg/wiki/Secret_Values) [V]: "Guarded APIs ... produce secret values when the unit isn't player-controlled or in the party/raid." `SecretOnRestrictedMaps` covers dungeons and raids. The page does not state whether open-world mobs out of combat are affected, so every identity read needs the `issecretvalue` guard.

## 3. Data sources

**wago.tools DB2 exports** (CSV at `https://wago.tools/db2/<Table>/csv`; the HTML pages return 403 to scripts). Measured 2026-11-09 [V]:
- `Creature`: ID, Name, Classification, CreatureType, **CreatureFamily**, **DisplayID_0..3**. It has 23,378 rows, but only **198 of the 7,275 NPC IDs in Data.lua** appear. The client table is a subset, so it cannot fill the missing displayIds.
- `UiMapAssignment` (AreaID to UiMapID, with region bounds) plus `AreaTable.ParentAreaID`. The 341 records with an area ID instead of a uiMapID use 128 distinct area IDs. Of those, **75 areas (204 records) map directly**, 5 more (9 records) map through a parent area, and **48 areas (128 records) stay unresolved**. The unresolved ones are mostly dungeons and raids (Blackrock Spire, Ahn'Qiraj, Throne of Thunder, Ulduar...) and phased copies (Exile's Reach 10424 with 33 records, Arathi warfront 9439, Dalaran 15177). 15 areas have several candidate uiMaps, so pick the zone-type map (`UiMap.Type`) [I].
- `CreatureFamily` and `CreatureDisplayInfo` hold family metadata and model info [I: not inspected].
- Tameability is a server-side creature flag, not in DB2 [I].
- Terms: the data is mined from Blizzard's client and is Blizzard IP. Addon authors use it widely. No licence text was seen on wago.tools [I].

**Wowhead** is the current pipeline's source for locations, level, class and NPC IDs, and its model viewer holds display IDs [I]. Its `robots.txt` disallows many AI and scraper user agents, including `Scrapy`, `ClaudeBot` and `GPTBot` [V]. The ToS page (`/tos`) renders through JavaScript and its clauses could not be read [unverified]. Risk: moderate. Scraping is common practice (SilverDragon's `dataminer.py` does it [V]), but it can break without notice or be blocked.

**Petopia** ([site](https://www.wow-petopia.com/index.php)) [V]: per-patch "looks" pages (Midnight, 12.0.5, 12.1), a tameable-looks gallery, unavailable looks and models, rare and special tames, pets with special names, family abilities and specialisations, a diet chart and a stable master list. It is the reference for looks within a family. Its [About page](https://www.wow-petopia.com/about.php) says original work "may not be copied or reprinted without our express written approval" [V]. So any use of Petopia data (looks, notes) needs written permission. Linking to it is fine [I].

**Family abilities and diets:** for owned pets they now come from the API (`petAbilities`, `specAbilities`, `GetStablePetFoodTypes`) [V]. For families the player does not own, a small static table is still needed. It can be built from DB2 or Wowhead, or from Petopia with permission [I].

## 4. What players ask for

| Wish | Evidence | Who serves it today |
|---|---|---|
| Know which **looks** I already have within a family ("look-alike" boars) | [Blizzard forum, 2026-01-25](https://us.forums.blizzard.com/en/wow/t/hunter-taming-addon/2237329): only answer is a tentative pointer to HPSM and Petopia | Partly HPSM (Owned toggle). Nobody does it on the map. |
| Hide already tamed / show only missing | GiuiceHunterPets comments, Shiny Hunter colours, Hunter Field Guide filter | HPSM (browser), Shiny Hunter (rares only) |
| Family selection, more filters | GiuiceHunterPets comments; HT, HPSM, Hunter Pets all filter by family/rarity/expansion | HPSM, Hunter Tamer (dead) |
| Search pets not yet owned, then go there | HT search plus routing, Shiny Hunter routing | HT (dead on Midnight), Shiny Hunter (rares) |
| Alert when a tameable rare is near | AOTH, HT, Shiny Hunter, Hunter Pet Atlas | Shiny Hunter. SilverDragon and RareScanner are general rare tools. |
| Taming unlocks (tomes, race, spec) | 3 dedicated addons | Tame Helper, Hunter Tame Tracker, HPSM |
| Easy entry point | Compartment (Hunter Pet Atlas, Pet Watch), Collections tab (Hunter Pets) | Several |
| A way to correct bad data | `/htinfo`, HPSM correction form, TrueshotLodge Collect Mode, `/shiny share` | Several, none on retail with Midnight pins |
| Own language | Shiny Hunter 6 locales incl. ptBR, Blackthornes 6 locales | Few on retail |

## 5. Candidate improvements for GiuiceHunterPets (ranked)

| # | Improvement | User benefit | Depends on | Effort | Risk | Competitor doing it |
|---|---|---|---|---|---|---|
| 1 | **Owned awareness**: whenever stable data loads, store each stabled and active pet's `creatureID`, `displayID` and family in SavedVariables (per character). Pin and tooltip filter "hide already tamed", plus a tooltip line "In your stable". | Top request; stops the user chasing beasts they already have | `C_StableInfo` [V]. Matching by `creatureID` works with today's Data.lua; matching by look needs displayIds (#10). | M | `creatureID` meaning unverified: Hunter Pet Tooltip's author says a tamed pet loses its NPC ID. Check in game with `/dump C_StableInfo.GetActivePetList()` before relying on it. The data refreshes only when stable data is available. | HPSM (browser), Shiny Hunter (rares) |
| 2 | **Family multi-select filter** (and class filter beyond the current dropdown) for map, minimap and list | Asked for in comments; less map clutter | Data.lua family IDs; `C_CreatureInfo.GetCreatureFamilyInfo` for names and icons | S | Low | HPSM, Hunter Tamer (dead) |
| 3 | **Easy entry point**: addon-compartment entry (LibDBIcon `showInCompartment` or TOC `AddonCompartmentFunc`), keep minimap button optional, localised TOC title | Asked for in comments; minimap buttons are often hidden | TOC directives, vendored LibDBIcon [V] | S | Low | Hunter Pet Atlas, Pet Watch |
| 4 | **Fix bad zone IDs in the pipeline** using UiMapAssignment plus the AreaTable parent walk. Drop or flag the ~128 instance and phased records instead of placing them wrongly. | Pins appear where the beast really is | wago.tools DB2 CSV [V] | S-M | Low. Run once at build time, no runtime cost. | Nobody (HT relied on user reports) |
| 5 | **Pins for the map being viewed**, not just the player's zone (register per uiMapID or use a map-canvas data provider keyed on `OnMapChanged`) | Plan a route before travelling, browse other zones | HBD-Pins / MapCanvas API [V] | M | Pin count on big zones. Needs pooling and the existing filters, maybe a zoom threshold. | HandyNotes: Hunter Tamer |
| 6 | **Click a pin to set a waypoint**: native `C_Map.SetUserWaypoint` plus SuperTrack, TomTom when installed | One-click navigation | APIs [V], TomTom API [I] | S | Low | HT, HPSM, Shiny Hunter, Hunter Tame Tracker |
| 7 | **Tameable bestiary search** in the main window: name/family/zone/class/owned/exotic filters, model preview, "show on map" and waypoint | "Search for pets not yet owned" | Data.lua, #1, #6 | M-L | UI size; frames must be pooled | HPSM Models Browser, HT search |
| 8 | **Localisation**: family names from `GetCreatureFamilyInfo`, UI strings through the already-vendored AceLocale, ptBR and esES first | Non-English users (the owner's own audience) | API [V], AceLocale | M | Low. Beast names from Wowhead stay English unless the pipeline fetches locales. | Shiny Hunter |
| 9 | **Replace the undefined `GHP.FAMILY_DATA`**: show diet and abilities in the pin tooltip from a small generated per-family table. For owned pets use `GetStablePetFoodTypes` and `petAbilities`. | The pin tooltip finally shows diet and abilities | API [V] plus a static family table (DB2 or Wowhead; Petopia only with permission) | M | Data sourcing and licence | HPSM, TrueshotLodge (Forever) |
| 10 | **Fill displayIds** in the pipeline (6,847 are 0) so models render and looks can be grouped | Model in pin tooltip, "missing looks" per family | Wowhead model data (Creature DB2 covers only 198 of 7,275 [V]) | L | Wowhead ToS unverified, scraping fragility | HPSM (bundled), Petopia (site) |
| 11 | **Tameable-rare nearby alert** from vignettes: `VIGNETTE_MINIMAP_UPDATED` gives objectGUID, then creature ID; if it is in the tameable index and not owned, show a toast and pin | Catch rare tames while questing | `C_VignetteInfo` [V], tameable index | M | Secret GUIDs (guard and skip), overlap with RareScanner/SilverDragon (could offer to defer to them) | Shiny Hunter, AOTH (dead) |
| 12 | **Runtime learning and corrections**: on a successful Tame Beast cast, record target creatureID, map and position; record unknown beasts seen; offer `/hunterpets export` so users can send corrections | Data improves between scrapes; fixes coords and maps | Unit APIs (secret guard), SavedVariables | M | Data must be reviewed by hand before shipping; privacy (no automatic upload) | TrueshotLodge, Shiny Hunter, Hunter Pet Atlas, HT `/htinfo` |
| 13 | Taming-unlock check (tomes, race, spec) shown on pins and tooltip ("you cannot tame Mechanicals yet") | Avoids wasted trips | Spell and quest checks, static unlock list | S-M | Unlock IDs change per patch | Tame Helper, Hunter Tame Tracker, HPSM |
| 14 | Stable management extras (teams, roulette, export) | Niche | `C_StableInfo` | L | Scope creep | HPSM (keep out of scope) |

Suggested first slice: #3, #2, #4 and #1 (cheap, map straight to comment requests, no new data source). Then #5 and #6, then #7 and #8.
