# Current capabilities of GiuiceHunterPets (code audit)

Date: 2026-11-09. Read-only audit of the working tree (addon files are identical to HEAD `b381999`, only `spec-interview/` is untracked). Target: retail 12.1.5 (`GiuiceHunterPets.toc:1`).
Status legend: **Works** (code path complete), **Partial** (what is missing is stated), **Dead** (code present, never reached or never rendered), **Check** (needs an in-game check).
All features run for Hunters only (class guard at the top of every runtime file, e.g. `GiuiceHunterPets.lua:8`, `Settings.lua:3`).

## 1. Feature inventory

### 1.1 Stable viewer window (`/hunterpets`, minimap button left click)

| Feature | What the user sees | Evidence | Status |
|---|---|---|---|
| Window | 1200x700 portrait frame, title "Giuice's hunter pets viewer", draggable, position saved (old saved format migrated), closes with Escape, scales down to fit small screens | `GiuiceHunterPets.lua:78-109`, `58-76`, `85`, `200-204` | Works |
| Pet list | One row per **stabled** pet: flipped portrait from `displayID`, name, family + "(Exotic)", background by pet specialisation, favourite star (Blizzard favourite), highlight + tooltip (name, family) on hover, click selects | `GiuiceHunterPetListItemMixin.lua:86-145`, `GiuiceHunterPets.xml:3-105` | Works |
| List source | `C_StableInfo.GetStabledPetList()`; refreshes on window show and on `PET_STABLE_SHOW`/`PET_STABLE_UPDATE` | `GiuiceHunterPets.lua:241-249`, `511-520` | Works. Whether the list loads away from a stable master in 12.x: Check |
| Active pets in list | Not in the left list; active pets appear only in the slot bar (see below), so they are not searchable | `GiuiceHunterPets.lua:245-249` (only stabled pets filtered) | Works as coded; Check that `GetStabledPetList` excludes active pets |
| Search box | Case-insensitive substring search, live as you type | `GiuiceHunterPets.lua:135-143`, `StablePetList.lua:41-65` | Works |
| Dropdown next to search | Title "Search Options", 3 items: **Name**, **Family**, **Level**. It only chooses which single field the search text matches (`pet.name`, `pet.familyName`, `pet.level`). Not a filter by itself, one family at a time, owned pets only, not persisted (resets to Name on reload). "Level" is a substring match ("7" matches 7, 17, 70) and the level is never displayed anywhere | `GiuiceHunterPets.lua:145-169`, `182`, `StablePetList.lua:50-57` | Works (limited) |
| Empty states | Unloaded: "Stable data is not available right now..." (+ hint that active pets are in the right panel); stable empty at a stable master: "No stable pets were returned..."; search miss: "No pets match your search."; detail panel with no pet: "No pet to show yet..." | `StablePetList.lua:10-35`, `GiuiceHunterPets.lua:252-266`, `314` | Works (English only) |
| Selection | Keeps the selected pet across searches; default = first filtered, first stabled or first active pet | `GiuiceHunterPets.lua:293-297` | Works |
| Detail panel: 3D model | `ModelScene` with the pet's `uiModelSceneID` (default 718), drag to rotate/pan, control buttons, mouse-wheel zoom, ground shadow, spec background art | `GiuiceHunterPets.lua:316-387`, `481-501` | Works |
| Detail panel: abilities | Blizzard "Abilities" header, icon + name per ability (`abilities`, else `petAbilities` + `specAbilities`), spell tooltip on hover | `GiuiceHunterPets.lua:327-329`, `398-465`, `StablePetList.lua:89-105` | Works |
| Detail panel: info | Family, Specialization, **Diet** (`C_StableInfo.GetStablePetFoodTypes(slotID)`, "Unknown" on failure), Status (Exotic/Normal) | `GiuiceHunterPets.lua:339-359`, `471-479` | Works (labels English) |
| Active slots bar | 5 call-pet slots (locked with padlock until the matching Call Pet spell is known), portrait, tooltip, click shows details; bonus (Animal Companion) slot shown only when `C_StableInfo.IsBonusPetSlotAvailable()` | `GiuiceHunterPetListItemMixin.lua:12-18`, `45-62`, `148-308`, `GiuiceHunterPets.xml:210-315` | Works |
| Stable actions | None: view only (no swap, rename, favourite toggle, sort) | whole file | n/a |

### 1.2 World-map pet pins

| Feature | What the user sees | Evidence | Status |
|---|---|---|---|
| Pins | One 24px family icon **per coordinate** of every pet whose `zoneID` equals the **player's current zone** (walks up from caves/buildings to the zone). Shown when viewing that zone or a parent zone-type map; not on continent/world maps; **nothing when viewing any other zone** | `GiuiceWorldMapButton.lua:524-567`, `MapPetIndex.lua:84-103`, HBD rule `Libs/HereBeDragons/HereBeDragons-Pins-2.0.lua:418-450` | Works (player zone only) |
| Icons | Family `.blp` from `icons/PetIcons/32x32/` for 63 whitelisted families, else `Ability_Hunter_BeastTaming` (Waterfowl, Hopper, Camel, Mammoth, Lesser Dragonkin use it) | `GiuiceWorldMapButton.lua:245-279` | Works |
| Filter | Settings dropdown: All / Rare / Elite / Rare and Elite / Disabled. "Rare" excludes "Rare Elite", "Elite" excludes "Rare Elite" | `MapPetIndex.lua:10-64`, `Settings.lua:79-119` | Works |
| Refresh | On map open and `ZONE_CHANGED_NEW_AREA` while open; cached per map+setting | `GiuiceWorldMapButton.lua:541-547`, `570-595` | Works |
| Click | Pins are Buttons with only OnEnter/OnLeave: **clicking does nothing** | `GiuiceWorldMapButton.lua:411-427` | n/a |
| Instances | No pins placed (map ID nil), but pins of the last zone are not cleared | `MapPetIndex.lua:85-87`, `GiuiceWorldMapButton.lua:536-539` | Works; stale-pin visibility: Check |

### 1.3 Minimap pet pins

| Feature | What the user sees | Evidence | Status |
|---|---|---|---|
| Pins | 16px family icon for each coordinate within 500 yd of the player, max 300, rebuilt after moving 150 yd (2 s ticker) or changing zone; visible in caves | `GiuiceWorldMapButton.lua:264-268`, `463-520`, `612-642` | Works |
| Filter | Uses the **world-map** dropdown value; "Disable Pet Pins" also hides minimap pet pins. Own on/off checkbox | `GiuiceWorldMapButton.lua:484`, `499`, `608-609`, `645-652` | Works (coupling not labelled in UI) |
| Tooltip | Pet name only | `GiuiceWorldMapButton.lua:357-362` | Works (minimal) |
| Click / instances | No click handler; cleared inside instances | `429-448`, `474-482` | n/a / Works |

### 1.4 World-map pin tooltip (wild pet)

| Feature | What the user sees | Evidence | Status |
|---|---|---|---|
| Header | "Name (Family)" (gold for Elite/Rare Elite, white otherwise), "Level min-max", class text. Names and family are the English Wowhead strings from `Data.lua` | `GiuiceWorldMapButton.lua:364-377` | Works |
| Type / diet / exotic / abilities block | Reads `GHP.FAMILY_DATA`, which is never defined at runtime | `GiuiceWorldMapButton.lua:380-402`; no definition in any TOC file | **Dead** |
| 3D model | 130px `ModelScene` (`GHPTooltipModel`) only when `displayId ~= 0`: 428 of 7,275 records (5.9%); 6,847 are 0 | `GiuiceWorldMapButton.lua:305-337`, `407`; grep count in `Data.lua` | Partial |
| Taming requirements | None (exotic line only inside the dead block) | `GiuiceWorldMapButton.lua:387-389` | Missing |
| Cleanup | Model and min width reset when GameTooltip clears/hides | `GiuiceWorldMapButton.lua:287-303` | Works |

### 1.5 Unit tooltip (mouseover a live beast)

| Feature | What the user sees | Evidence | Status |
|---|---|---|---|
| Lines | "Hunter Pet Information:", "Family: <client-localised family>", "Classification: <raw token: normal/rare/elite/rareelite...>", "Tamable: Yes / Yes (Exotic) / Yes - Requires Beast Mastery / No", "Creature ID: N" | `GiuiceTooltipEnhancement.lua:79-104` | Works |
| Tameable test | NPC ID present in `Data.lua` (`NpcId` set). A tameable beast missing from the data shows "No" | `GiuiceTooltipEnhancement.lua:33-40`, `73`, `MapPetIndex.lua:66-77` | Works (data-bound) |
| Exotic test | Family name compared with `GHP.exoticFamilies` (English + client locale); BM = spec index 1 | `GiuiceTooltipEnhancement.lua:16-27`, `Localization.lua:8-69` | Partial (locale gaps, see 5) |
| Midnight safety | Skips secret unit / GUID / type / family and units with restricted identity | `GiuiceTooltipEnhancement.lua:12-14`, `46-70` | Works; instance behaviour: Check |
| Owned awareness | None: never consults `C_StableInfo` | grep `C_StableInfo` | Missing |
| Toggle | None (`tooltips` saved var unused) | `Settings.lua:11` only | Missing |

### 1.6 Stable master pins

| Feature | What the user sees | Evidence | Status |
|---|---|---|---|
| Pins | Horseshoe icon on world map (24px, also visible on continent and world map) and minimap (16px, edge-floating) for stable masters of the **player's current zone** only; 401 records | `StableMasterPins.lua:143-217`, `StableMastersData.lua` | Works |
| Faction filter | Own faction + Neutral | `StableMasterPins.lua:52-61` | Works |
| Tooltip | Name, "Stable Master", zone name, "Faction: X" (English) | `StableMasterPins.lua:75-89` | Works |
| Toggle | One checkbox for both maps | `Settings.lua:46-77`, `StableMasterPins.lua:248-258` | Works |
| Click | Nothing | `StableMasterPins.lua:99-119` | n/a |

### 1.7 Settings panel ("Giuice Hunter Pets" in Options > AddOns)

| Control | Effect | Evidence | Status |
|---|---|---|---|
| Show Stable Master Pins (checkbox) | World map + minimap stable masters | `Settings.lua:46-77` | Works |
| Show Pet Pins on World Map (dropdown) | Class filter for world map **and** minimap pet pins | `Settings.lua:79-119` | Works |
| Show Pet Pins on Minimap (checkbox) | Minimap pet pins on/off | `Settings.lua:123-166` | Works |
| Not exposed | Minimap button hide (`minimap.hide`), tooltip on/off (`tooltips`), reset window position | `Settings.lua:8-15`, `GiuiceHunterPets.lua:54` | Missing |

### 1.8 Minimap button, slash commands, entry points

| Feature | Evidence | Status |
|---|---|---|
| LibDBIcon minimap button, left click toggles window, right click opens settings, English tooltip | `GiuiceHunterPets.lua:34-56` | Works |
| `/hunterpets` toggles window | `GiuiceHunterPets.lua:522-524` | Works |
| `/petlist` battle-pet window | `GiuiceBattlePets.lua:66-73` | Works |
| Addon compartment | TOC has no `AddonCompartmentFunc` (`GiuiceHunterPets.toc:1-7`); LibDBIcon registered without `showInCompartment` (`GiuiceHunterPets.lua:54-55`); vendored LibDBIcon supports it (`Libs/LibDBIcon-1.0/LibDBIcon-1.0.lua:312-314`, `637-658`) | Missing |
| Chat line "GiuiceHunterPets loaded successfully!" on every login/reload | `GiuiceHunterPets.lua:533` | Works (noise) |

### 1.9 Battle pets window (`/petlist`)

300x400 frame "Your Pets", text lines "Name (Level N)" for owned battle pets from `C_PetJournal`; not movable, no Escape close, unrelated to hunter pets (`GiuiceBattlePets.lua:7-73`). Status: Works (minimal). Whether the Pet Journal filters affect the list: Check.

### 1.10 Localisation

| Item | Evidence | Status |
|---|---|---|
| Exotic family names enUS + ptBR + esES | `Localization.lua:8-69` | Partial (ptBR lacks Clefthoof and Whiptail, esES lacks Whiptail, every other locale incl. esMX/deDE/frFR has English names only) |
| AceLocale tables `locales/ghp-*.lua` (per-pet notes for ~11 Arathi/Vash'jir rares, class names, family names, Aspect of the Hunter "PetLog" strings) | Loaded via `locales/locales.xml`; no `LibStub("AceLocale-3.0"):GetLocale("ghp")` anywhere in runtime code (grep) | **Dead** |
| UI strings | All addon-authored strings are hard-coded English (list in section 5); Blizzard globals used only for the abilities header and active-slot labels (`GiuiceHunterPets.lua:329`, `GiuiceHunterPets.xml:231`, `GiuiceHunterPetListItemMixin.lua:188-190`, `284`, `303`) | Partial |
| Data strings | Pet names, family names and zone names in `Data.lua`/`StableMastersData.lua` are English | `Data.lua:9-15` | English only |

### 1.11 Dead code confirmed

| Code | Evidence |
|---|---|
| `CreateFamilyInfoWindow`, `SetModelViewer`, `ShowFamilyInfoWindow` (a popup with diet, exotic, abilities and model) | Defined `GiuiceWorldMapButton.lua:24-240`; only call each other; nothing calls `ShowFamilyInfoWindow` |
| `GetTooltipPaddingForDiet` | Only used in the dead `FAMILY_DATA` branch `GiuiceWorldMapButton.lua:339-344`, `385` |
| `GHP.FAMILY_DATA` | Never assigned. A candidate table exists as `local FAMILY_DATA` in `scrapper/families_data.lua:1` (61 families: exotic, diet, abilities with spell IDs, legacy fixed `pet_type`), not in the TOC |
| `tooltips` saved var | `Settings.lua:11`, `SavedVars.lua:4`; never read |
| AceLocale `ghp` tables | see 1.10 |
| `variableKey`, `variableTbl` locals | `Settings.lua:82`, `127-128` |
| `SavedVars.lua` | not in TOC |

## 2. Disagreements between docs and code

| Source claim | Code reality |
|---|---|
| AGENTS.md: pin icons fall back to `Interface\Icons\Ability_Hunter_Pet_<FamilyName>` | Whitelist + `Ability_Hunter_BeastTaming` (`GiuiceWorldMapButton.lua:247-279`) |
| AGENTS.md: world-map dropdown described as world-map setting | Also filters and can disable minimap pet pins (`GiuiceWorldMapButton.lua:484-499`, `MapPetIndex.lua:46`) |
| AGENTS.md: `GHP.FAMILY_DATA` not defined anywhere | True at runtime; a source table exists in `scrapper/families_data.lua` |
| AGENTS.md: map pin and tooltip code do nothing inside instances | Pins: early return without clearing old pins (`GiuiceWorldMapButton.lua:537-539`, `StableMasterPins.lua:153-156`). Tooltip: no `IsInInstance`, relies on secret checks |
| CurseForge page (`docs/desc-curse.md:33-35`): "browse your stable from anywhere, no need to visit a Stable Master"; list shows "level" | Code itself warns data may be unavailable away from a stable master (`StablePetList.lua:10`); level is never shown |
| `docs/desc-curse.md:37`: "family-based filtering" | Search-mode substring on owned pets only (`StablePetList.lua:51-52`) |
| `docs/desc-curse.md:48`: pin tooltip "includes the pet's family icon and 3D model" | No icon in tooltip; model for 5.9% of records |
| `docs/desc-curse.md:46`: filter "All, Rare only, Elite only, Disabled" | Also "Rare and Elite" (`Settings.lua:92`) |
| `docs/desc-curse.md:64-65`: tameable "by your current spec", family "with the right icon" | Only exotic-vs-BM check; no icon line (`GiuiceTooltipEnhancement.lua:80-104`) |
| `docs/desc-curse.md:79`: settings include "minimap visibility" | Only minimap **pins**; the minimap **button** cannot be hidden from the UI |
| `readme.md:5-10`: list shows level and active status; battle pets "not implemented" | Level not shown; `/petlist` exists |

## 3. Verdict on candidate improvements

| # | Candidate | Verdict | Evidence / exactly what is missing |
|---|---|---|---|
| A | Pins for the map being viewed | **Missing** | Pet and stable-master pins are registered only for `GetPlayerPinMapID` (`GiuiceWorldMapButton.lua:536-563`, `StableMasterPins.lua:153-178`). Viewing another zone shows none |
| B | Click pin to set native waypoint | **Missing** | No OnClick on any pin; no `C_Map.SetUserWaypoint`, `C_SuperTrack` or TomTom call anywhere (grep) |
| C | One pin per pet / clustering | **Missing** | One frame per coordinate (`GiuiceWorldMapButton.lua:554-563`); e.g. Dire Mottled Boar has ~190 coordinates (`Data.lua:18`) |
| D | "Already tamed" filter + "In your stable" line | **Missing** | Nothing stores or compares stable pets with `Data.lua`; tooltip never reads `C_StableInfo`; no saved snapshot (`GHP_SavedVars` keys only settings/position) |
| E | Multi-family filter (map and list) | **Missing** | Map: class filter only (`MapPetIndex.lua:45-64`). List: single-field text search where "Family" mode matches one family substring, owned pets only (`StablePetList.lua:41-65`) |
| F | Fix wrong-map records in pipeline | **Missing** | 341 records with `zone_name = ""`; pipeline falls back to the Wowhead location ID when the mapper has no uiMapId (`scrapper/data_records.py:110-111`, `139-140`); runtime indexes them under that ID (`MapPetIndex.lua:36-38`) |
| G | Addon compartment entry | **Missing** | See 1.8; library support already vendored |
| H | Nearby rare/elite tameable alert (vignettes) | **Missing** | No vignette API or event in addon code (grep) |
| I | Learn sightings into SavedVariables | **Missing** | No recording code |
| J | Export learned corrections | **Missing** | No export UI or slash |
| K | Bestiary search for pets NOT owned | **Missing** | Main window lists only `GetStabledPetList`; `GHP.pet_by_zones` is used only by pins and the tameable check |
| L | Family diet/abilities in pin tooltip | **Partially exists (dead)** | Rendering code exists (`GiuiceWorldMapButton.lua:380-402`) but `GHP.FAMILY_DATA` is undefined; data candidate in `scrapper/families_data.lua` (diet strings English, `pet_type` legacy). Diet/abilities DO work for owned pets in the stable detail panel (`GiuiceHunterPets.lua:451-479`) |
| M | Fill displayId for pin-tooltip models | **Partially exists** | Model rendering works (`GiuiceWorldMapButton.lua:305-337`) but only 428/7,275 records have a displayId. Owned pets' models in the stable are complete (API `displayID`) |
| N | Taming requirements on the pin | **Partially exists (tooltip only)** | Unit tooltip on a live beast: exotic + "Requires Beast Mastery" (`GiuiceTooltipEnhancement.lua:85-98`). Pin tooltip: nothing. Tomes/quests/race unlocks: nowhere (unused string `FEATHERMANE_CHECK` in `locales/ghp-enUS.lua:37`) |

## 4. CurseForge requests vs current code

`research-other-addons.md:5` states the CurseForge comment threads could not be read (sign-in required). So every "requested in comments" claim in the research and in round 1 is **unverified**; the owner should confirm which comments are current.

| Request as quoted in research | Source | Current code |
|---|---|---|
| Hide already tamed / show only missing | `research-other-addons.md:97`, `research-rarescanner.md:89` | Open (candidate D) |
| Per-family selection, more filters | `research-other-addons.md:98` | Open on map; list has a single-field family text search only (E) |
| Easy entry point | `research-other-addons.md:102`, `112` | Minimap button + `/hunterpets` exist; compartment open (G) |
| Search pets not yet owned, then go there | `research-other-addons.md:99` | Open (K, B) |
| Alert when tameable rare is near | `research-other-addons.md:100` | Open (H) |
| Taming unlocks | `research-other-addons.md:101` | Open on pins; exotic/BM only on unit tooltip (N) |
| Way to correct bad data | `research-other-addons.md:103` | Open (I, J) |
| Own language | `research-other-addons.md:104` | Open (section 5) |
| Addon broken on Midnight (implied by round 1 q17) | `round-1.html` q17 | Addressed in code: secret-value guards (`GiuiceTooltipEnhancement.lua:46-70`), instance guard (`MapPetIndex.lua:85-92`), 12.x bonus slot API (`GiuiceHunterPetListItemMixin.lua:58-62`), pooled pins, TOC 120105, Midnight zones in data (Harandar 183, Zul'Aman 171, Eversong 147, Voidstorm 72 records). Whether 1.1 is published: ask the owner |
| Known issue "tooltip disable not implemented" | `docs/desc-curse.md:117` | Still open (`tooltips` unused) |
| Known issue "settings need /reload" | `docs/desc-curse.md:118` | Setting callbacks apply immediately in code (`GiuiceWorldMapButton.lua:598-610`, `645-652`, `StableMasterPins.lua:248-258`); Check |
| Known issue "dungeon/raid pets not on map" | `docs/desc-curse.md:116` | By design (`MapPetIndex.lua:85-87`) |

## 5. Real gaps and rough edges (not in A-N)

| Gap | Evidence |
|---|---|
| Hard-coded English in the stable window: title, "Search Options", "Name"/"Family"/"Level", "Family:", "Specialization:", "Diet:", "Status:", "Unknown", "Exotic"/"Normal", "(Exotic)", all empty-state texts | `GiuiceHunterPets.lua:101`, `147-168`, `258`, `261`, `314`, `339`, `478-479`; `GiuiceHunterPetListItemMixin.lua:92`, `131`; `StablePetList.lua:10-11` |
| Hard-coded English elsewhere: minimap button tooltip, pin tooltip "Level", unit tooltip labels, stable-master tooltip, all Settings names/tooltips/options, `/petlist` title, TOC Title/Notes | `GiuiceHunterPets.lua:46-48`; `GiuiceWorldMapButton.lua:376`; `GiuiceTooltipEnhancement.lua:81-103`; `StableMasterPins.lua:77-85`; `Settings.lua:42-160`; `GiuiceBattlePets.lua:14`, `48`; `GiuiceHunterPets.toc:2-5` |
| Unit tooltip shows the raw classification token ("rareelite", "worldboss", "normal") | `GiuiceTooltipEnhancement.lua:76`, `83` |
| Unit tooltip on a hunter's own (or another player's) pet: GUID type is "Pet", so creature ID is nil and it prints "Tamable: No" | `GiuiceTooltipEnhancement.lua:57-62`, `73`, `96-97`; Check |
| "Tamable: No" also for tameable beasts missing from `Data.lua`; no "unknown" state | `GiuiceTooltipEnhancement.lua:33-40` |
| Exotic detection fails on ptBR for Clefthoof/Whiptail and on all non-enUS/ptBR/esES clients; the family ID from `UnitCreatureFamily` (second return, 11.1.5+) is not used | `Localization.lua:26-53`, `GiuiceTooltipEnhancement.lua:69` |
| Level search mode with no level display; search mode not persisted | `GiuiceHunterPets.lua:150`, `StablePetList.lua:53-54` |
| "Rare" and "Elite" filters both hide the 90 "Rare Elite" records | `MapPetIndex.lua:18-24` |
| World-map dropdown silently controls minimap pet pins too (label says "World Map") | `Settings.lua:80`, `GiuiceWorldMapButton.lua:484-499` |
| No UI to hide the minimap button or reset the window position | `Settings.lua` (absent), `GiuiceHunterPets.lua:54` |
| Minimap pet pin tooltip shows only the name (no family, level, class) | `GiuiceWorldMapButton.lua:357-362` |
| Minimap pins stop silently at 300 | `GiuiceWorldMapButton.lua:508-510` |
| Login chat message every load | `GiuiceHunterPets.lua:533` |
| `/petlist` window not movable, no Escape close, not hunter-related | `GiuiceBattlePets.lua:8-25` |
| Pin-tooltip model (130px) anchored inside a 3-line tooltip may overflow its bottom edge | `GiuiceWorldMapButton.lua:316-321`, `406`; Check |
| No Lua interpreter on PATH here (`lua`, `lua5.1`, `luajit` not found), so `tests/*_test.lua` cannot run locally | `Get-Command` check during audit |
