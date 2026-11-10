# SPEC: GiuiceHunterPets improvements (pet finder, map, tooltips, polish)

Goal: make GiuiceHunterPets good at finding wild tameable pets (a searchable pet finder, usable map pins, a useful pin tooltip) and fix the rough edges found by the 2026-11-09 code audit.

## 1. Summary

GiuiceHunterPets is a World of Warcraft retail (Midnight 12.1.5) addon for hunters: a stable viewer window, map and minimap pins for tameable pets and stable masters, and extra lines on beast tooltips. Version 1.1 made it work on Midnight. This cycle adds a pet finder for wild pets, makes map pins actionable and readable, fills the wild-pet pin tooltip, improves search in the stable window, fixes the unit tooltip, translates the interface to Brazilian Portuguese, fixes wrong-map data and removes dead code.

## 2. Problem statement

A hunter who wants a specific wild pet cannot search for it in the addon: the main window lists only pets already in the stable, and pins exist only for the zone the character is standing in. Pins cannot be clicked, a single pet can produce about 190 icons, and the pin tooltip shows almost nothing because its family table is never loaded and only 428 of 7,275 records carry a model ID. All addon text is hard-coded English on any client. 341 records point to the wrong map. The CurseForge description promises behaviour the code does not have.

## 3. Goals and success metrics

### Goals
- A hunter can find any wild pet in the data by name, family or zone and be taken to it on the map.
- Map pins are readable (one per pet) and actionable (click sets a waypoint).
- The wild-pet pin tooltip shows family diet and abilities, and a 3D model whenever the client can render one.
- The stable window can be filtered by family and searches active pets too.
- The addon's own interface text appears in Portuguese on a ptBR client.

### Success metrics
- Every acceptance criterion in section 14 passes: automated tests for pure logic, in-game checks by the owner for the rest.
- Zero Lua errors in the in-game script, including inside a dungeon and on a level 1 hunter.
- Wrong-map records drop from 341 to at most 128.

## 4. Users and stakeholders

### Primary users
- Retail hunters of any level, including new low-level characters with no specialization.

### Secondary users
- None.

### Stakeholders
- The addon owner (Giuliano Lemes): decides scope, tests in game, publishes to CurseForge.

## 5. Scope

### In scope
- Pet finder in the main window (FR-001 to FR-004).
- Map pins: click for waypoint, one pin per pet, filter fix (FR-005 to FR-007).
- Wild-pet pin tooltip: family diet and abilities, more 3D models (FR-008, FR-009).
- Stable window: family filter, remembered search mode, active pets in list and search, pet level (FR-010 to FR-013).
- Unit tooltip: readable classification, locale-independent exotic detection, on/off setting (FR-014 to FR-016).
- ptBR translation with English base (FR-017).
- Addon compartment entry (FR-018).
- Data pipeline fix for wrong-map records (FR-019).
- Clean-up and documentation (FR-020, FR-021).

### Out of scope
- Marking or hiding pets already tamed; any comparison between the stable and wild-pet data.
- Pins on maps the character is not in, except through the pet finder.
- Family filter on the map; a separate filter for minimap pins; richer minimap pin tooltip.
- Taming requirements (exotic, tome, race) on pins.
- Changing "Tamable: No" for beasts missing from the data; hiding the minimap button from the UI; removing the login chat line; a reset-position button.
- Nearby-rare alerts, learning sightings in game, exporting corrections.
- Stable actions (swap, rename, organise, teams); Classic support; sharing data between players; requiring other addons (TomTom, HandyNotes).
- Localised wild-pet names; languages other than English and ptBR.
- Publishing to CurseForge (done by the owner).

## 6. User journeys

- Find a pet: the hunter opens the main window, switches to the finder, types part of a name, family or zone, sees matching wild pets (rares and elites by default), clicks one; the world map opens on that pet's zone showing only that pet's pins; the hunter clicks a pin and gets the game's waypoint arrow.
- Browse a zone: the hunter opens the map of the zone they are in and sees one icon per pet; hovering an icon shows the tooltip (name, family, level, diet, abilities, model when available) and that pet's other spawn points; clicking sets a waypoint.
- Check the stable: the hunter opens the main window, picks one or more families from a list, and sees matching stabled and active pets with their levels.
- Inspect a beast: the hunter mouses over a beast in the world and reads a localised classification and tamable/exotic line, or turns these lines off in settings.

## 7. Functional requirements

| ID | Requirement | Priority | Acceptance signal |
|---|---|---|---|
| FR-001 | The main window offers a pet finder view listing wild pets from the shipped data, searchable by name, family and zone (case-insensitive substring). Rows are pooled or virtualised. | Must | AC-001, AC-002 |
| FR-002 | The finder has a classification filter (All, Rare, Elite, Rare and Elite) that defaults to Rare and Elite. | Must | AC-003 |
| FR-003 | Clicking a finder result opens the world map on that pet's zone and shows only that pet's pins there, even when the character is in another zone. | Must | AC-004, AC-005 |
| FR-004 | Wild-pet names in the finder and on pins are shown as stored in the data (English). | Must | AC-006 |
| FR-005 | Clicking a pet pin on the world map sets the game's native user waypoint at that position and tracks it, with no dependency on other addons. | Must | AC-007 |
| FR-006 | On the world map each pet is represented by one pin; hovering it shows that pet's other spawn points on the map, and they disappear when the hover ends. Minimap pins keep today's nearby-spawn-point behaviour. | Must | AC-008, AC-009 |
| FR-007 | The "Rare" filter and the "Elite" filter each also include records classed "Rare Elite". | Must | AC-010 |
| FR-008 | The wild-pet pin tooltip shows the family's diet and abilities for every family present in the family table. | Must | AC-011 |
| FR-009 | The wild-pet pin tooltip shows a 3D model for records with a model ID and, when the client can render a model from the NPC ID, for records without one. No new scraping. If the client cannot, behaviour stays as in 1.1 and the finding is recorded. | Must | AC-012 |
| FR-010 | The stable window has a family filter chosen from a list of the families present among the hunter's pets; one or several can be selected; it combines with the text search. | Must | AC-013 |
| FR-011 | The stable window remembers the selected search mode across reloads and sessions. | Must | AC-014 |
| FR-012 | Active (call-pet) pets appear in the stable list and are matched by search and family filter, without being listed twice. | Must | AC-015 |
| FR-013 | Each row of the stable list shows the pet's level. | Must | AC-016 |
| FR-014 | The unit tooltip shows a readable, localised classification (for example "Rare Elite") instead of the raw token. | Must | AC-017 |
| FR-015 | Exotic detection in the unit tooltip does not depend on the client language (Clefthoof and Whiptail are detected on ptBR). | Must | AC-018 |
| FR-016 | A setting turns the addon's unit-tooltip lines on or off, default on, applied without reload. | Must | AC-019 |
| FR-017 | Every string authored by the addon (stable window, finder, pin and unit tooltips, stable-master tooltip, settings, minimap button tooltip) comes from a locale table with English as base and a complete ptBR translation; adding a locale needs only a new table. | Must | AC-020 |
| FR-018 | The addon appears in the minimap addon compartment; clicking the entry toggles the main window. | Must | AC-021 |
| FR-019 | The data pipeline resolves Wowhead area IDs to uiMapIDs using Blizzard's area-to-map data; records it cannot resolve get no pin. The regenerated `Data.lua` is promoted after review. | Must | AC-022 |
| FR-020 | Remove the `/petlist` battle-pet window, the unreachable family-popup code in the map file and `SavedVars.lua`. | Must | AC-023 |
| FR-021 | `docs/desc-curse.md`, `readme.md` and `AGENTS.md` describe what the addon actually does after this cycle. | Must | AC-024 |

## 8. Business rules

| ID | Rule | Rationale |
|---|---|---|
| BR-001 | Inside instances the addon places no pins and adds no tooltip lines, and raises no Lua error. | Midnight secret-value restrictions |
| BR-002 | Pins appear on a map the character is not in only as the result of a finder click, and only for the clicked pet. | Owner sees no use for general remote pins |
| BR-003 | The finder lists every wild pet in the data whether the hunter owns one or not. | "Already tamed" is out of scope |
| BR-004 | Only the libraries already in `Libs/` and Blizzard APIs are used. | Owner decision |
| BR-005 | Other addons and community sources are reference material: practices and solutions that work should be adopted. (Corrected by the owner on 2026-11-10: the earlier wording that forbade copying from other addons and using Petopia was the orchestrator's, never the owner's requirement.) | Owner |
| BR-006 | Existing saved settings and window position survive the upgrade. | No user loses configuration |
| BR-007 | The addon stays inert for non-hunters. | Existing behaviour |
| BR-008 | Frames are pooled and reused; no refresh path creates frames without bound. | Frames are never garbage collected |
| BR-009 | Delivery is in small versions after 1.1: map and tooltips first, the finder last. | Owner decision |

## 9. Data and integrations

### Data inputs
- `Data.lua` (`GHP.pet_by_zones`, 7,275 records), `StableMastersData.lua`.
- Family table from `scrapper/families_data.lua` (61 families: exotic flag, diet, abilities), to be shipped at runtime.
- Blizzard area-to-map table (wago.tools) for FR-019.
- `C_StableInfo` for owned pets.

### Data outputs
- New `GHP_SavedVars` keys: stable search mode, tooltip on/off. No stable snapshot is stored.
- Regenerated `Data.lua` candidate under `scrapper/generated/`.

### Integrations
- Game APIs only: world map, `C_Map` user waypoint and super-tracking, HereBeDragons pins, Settings, addon compartment through the vendored LibDBIcon or TOC fields.

## 10. Constraints and assumptions

### Constraints
- WoW Midnight retail 12.x only; plain Lua 5.1 + XML, no build step.
- Must work on a level 1 hunter with no specialization and on Beast Mastery.
- `Data.lua` is generated: fixed through the pipeline, never reformatted.
- Repository documents in English; conversation with the owner in Portuguese.
- The orchestrating model delegates implementation to Opus subagents and inspects the result.

### Assumptions
- Users are retail hunters of any level (confirmed).
- If the client cannot render a model from an NPC ID, the 1.1 model behaviour is acceptable (confirmed).
- The owner publishes each version to CurseForge (confirmed).

## 11. Edge cases and failure modes

| Case | Expected behavior |
|---|---|
| Inside a dungeon or raid | No pins, no tooltip lines, no errors; the finder still opens and lists pets; clicking a result opens the map as outside |
| In combat | Finder click and pin click must not raise blocked-action errors; if the map cannot be opened in combat, a chat message says so |
| Finder result whose record has no resolvable map | Listed with its zone text; clicking does not open the map and says the location is unknown |
| Finder search with no match | Empty-state text, no error |
| Finder pins showing, then the map changes or closes | The finder pins are removed; the normal zone pins return for the character's zone |
| Pet with a single spawn point | One pin, hover shows no extra points |
| Family missing from the family table | Tooltip omits diet and abilities, no error |
| Model cannot be rendered | Tooltip without model, no empty box |
| Stable data not loaded (away from a stable master) | Existing empty state; family filter list built from whatever pets are available (active pets) |
| Hunter with no specialization (level 1) | Unit tooltip treats the hunter as not Beast Mastery; no error |
| Saved variables from 1.1 or older | New keys get defaults; existing values kept |
| Non-hunter character | Nothing loads, as today |

## 12. Security, privacy, compliance, and abuse considerations

- No network access, no data shared between players, nothing stored beyond addon settings.

## 13. Accessibility, localization, and usability considerations

- English base plus ptBR for every addon-authored string; family and spell names come from the client where the API provides them; wild-pet and zone names from data stay English.
- The main window keeps closing with Escape, clamping to the screen and scaling to small screens.

## 14. Acceptance criteria

- AC-001 (FR-001): Given the pure finder filter and the fixture records, when searching "boar", "Blackrock" and a family name, then the returned records are exactly those whose name, zone or family contains the text, case-insensitively (automated).
- AC-002 (FR-001, BR-008): Given the finder open in game with filter All, when scrolling the whole list and searching repeatedly, then the list scrolls smoothly, shows no Lua error and the frame count does not grow with each search (in game).
- AC-003 (FR-002): Given a fresh install, when the finder is opened, then the classification filter is Rare and Elite and the list contains only Rare, Elite and Rare Elite records (automated for the filter, in game for the default).
- AC-004 (FR-003, BR-002): Given the character in zone X, when a finder result located in zone Y is clicked, then the world map opens on zone Y showing pins for that pet only (in game).
- AC-005 (FR-003, BR-002): Given finder pins shown on zone Y, when the map is closed and reopened or another zone is viewed, then no pet pins show on zones other than the character's (in game).
- AC-006 (FR-004): Given a ptBR client, when a finder row or pin tooltip is shown, then the pet name equals the `name` field of the record (in game).
- AC-007 (FR-005): Given a pet pin on the world map and no other addons enabled, when it is clicked, then the game's waypoint marker appears at the pin and the navigation arrow tracks it (in game).
- AC-008 (FR-006): Given the pure pin-grouping function and a record with N coordinates, when the pin list for a map is built, then it has one entry for that pet carrying all N coordinates (automated).
- AC-009 (FR-006): Given a pet with several spawn points on the world map, when its pin is hovered, then the other spawn points appear, and they disappear when the cursor leaves (in game).
- AC-010 (FR-007): Given the map filter function, when the setting is Rare, then Rare and Rare Elite records are returned, and when it is Elite, then Elite and Rare Elite records are returned (automated).
- AC-011 (FR-008): Given a wild-pet pin of a family present in the family table, when hovered, then the tooltip shows that family's diet and abilities (in game; table lookup automated).
- AC-012 (FR-009): Given a rare whose record has model ID 0, when its pin is hovered in game, then either a model is shown, or the execution record documents that the client cannot render a model from the NPC ID and records with a model ID still show theirs (in game).
- AC-013 (FR-010): Given the pure stable filter and fixture pets of three families, when two families are selected, then only pets of those two are returned, and combined with a search text only those also matching the text (automated); in game the list of choices contains only families the hunter has.
- AC-014 (FR-011): Given search mode Family selected, when the UI is reloaded, then the mode is still Family (in game; default handling automated).
- AC-015 (FR-012): Given a hunter with active and stabled pets, when the stable window opens, then active pets appear in the list once each and are found by search (automated for merging, in game for display).
- AC-016 (FR-013): Given any pet row in the stable list, then its level is visible (in game).
- AC-017 (FR-014): Given the classification tokens `normal`, `rare`, `elite`, `rareelite`, `worldboss`, when formatted, then each yields a readable label in the client language and never the raw token (automated; in game on a rare elite beast).
- AC-018 (FR-015): Given a ptBR client, when mousing over a Clefthoof or Whiptail beast as non-Beast-Mastery, then the tooltip shows the Beast Mastery requirement (in game; family-ID lookup automated).
- AC-019 (FR-016): Given the tooltip setting turned off, when mousing over a beast, then no addon lines are added, and turning it on restores them without reload (in game).
- AC-020 (FR-017): Given the enUS and ptBR locale tables, then every key of the base table exists in ptBR (automated), and on a ptBR client the stable window, finder, tooltips and settings show no English addon-authored label (in game).
- AC-021 (FR-018): Given the addon loaded, when the minimap addon compartment is opened, then "Giuice Hunter Pets" is listed and clicking it toggles the main window (in game).
- AC-022 (FR-019): Given the pipeline run on the cached data, then the Python tests for the area-to-map resolution pass and the candidate `Data.lua` has at most 128 records with an empty `zone_name`, with no other record changed (automated).
- AC-023 (FR-020): Given the repository, then `GiuiceBattlePets.lua` is not in the TOC, `/petlist` does nothing, `ShowFamilyInfoWindow`, `SetModelViewer` and `CreateFamilyInfoWindow` no longer exist, `SavedVars.lua` is deleted, and all Lua files pass the syntax check (automated).
- AC-024 (FR-021): Given `docs/desc-curse.md`, `readme.md` and `AGENTS.md`, then no statement in them contradicts the capability audit as updated by this cycle (review).
- AC-025 (BR-001): Given a hunter inside a dungeon, when opening the map, mousing over beasts and opening the main window, then there are no pins, no addon tooltip lines and no Lua errors (in game).
- AC-026 (BR-006): Given saved variables written by 1.1, when the new version loads, then the pin settings and window position are unchanged and new keys have defaults (automated for defaults, in game for the rest).
- AC-027 (BR-004): Given the final tree, then `Libs/` contains no library that 1.1 did not ship (review).
- AC-028 (BR-003, BR-007): Given the finder, then its results do not change with the contents of the stable (automated); on a non-hunter the addon creates no window, pin or tooltip line (in game or code review of the class guards).

## 15. Test strategy

- Unit tests (Lua 5.1, plain interpreter, no WoW API): pure helpers for finder search and filter, pin grouping, map filter, stable filter and merging, classification labels, exotic lookup by family ID, saved-variable defaults, locale key parity. Tests are written from the acceptance criteria before or with the implementation. A Lua 5.1 interpreter is installed on the development machine; the existing `tests/*_test.lua` must also run and pass.
- Python `unittest` for the pipeline change (FR-019).
- Syntax check of every Lua file (luaparse) after each change.
- In-game script run by the owner per version on: a new low-level hunter, a high-level hunter with a full stable, a Beast Mastery hunter, and inside a dungeon. Each "in game" criterion above is one script step with its expected result.
- No CI.

## 16. Validation and launch checklist

- All automated tests and syntax checks pass.
- `scripts/stage-addon.ps1` run; owner completes the in-game script with zero Lua errors.
- Regenerated `Data.lua` reviewed before promotion.
- Version bumped and changelog written per released version; the owner publishes.

## 17. Open questions

- Can the client render a model in the pin tooltip from an NPC ID alone? Answered in game during execution; the approved fallback is in FR-009.
