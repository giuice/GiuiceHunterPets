# TRACK: addon-improvements

## T1 — Lua 5.1 tests run on this machine  [done]
Plan version: 1
Covers: AC-010
Root: T1
State delta:
- A Lua 5.1-compatible interpreter (LuaJIT 2.1, `_VERSION` "Lua 5.1") is installed for the user through winget package `DEVCOM.LuaJIT`; the user PATH gained its `bin` folder. Automated Lua tests can now run on this machine.
- `scripts/run-lua-tests.ps1` runs every `tests/*_test.lua` from the repo root, prints PASS/FAIL per file and exits non-zero on failure; `AGENTS.md` names the command.
- `tests/stable_master_pins_settings_test.lua` line 195 now reads `_G.unpack = unpack or table.unpack`; all four existing test files pass.
Evidence:
- Orchestrator ran `powershell -NoProfile -ExecutionPolicy Bypass -File scripts\run-lua-tests.ps1` → interpreter `C:\Users\giuic\AppData\Local\Programs\LuaJIT\bin\luajit.exe`, PASS x4, exit 0.
- Before the one-line test fix the performer's run showed 3 PASS and `stable_master_pins_settings_test.lua` FAIL with `StableMasterPins.lua:169: attempt to call global 'unpack' (a nil value)`.
- `git status --short` → `M AGENTS.md`, `M tests/stable_master_pins_settings_test.lua`, `?? scripts/run-lua-tests.ps1`, `?? spec-interview/`.
Verification: verified
Discovered:
- [verified] Test command from the repo root: `powershell -ExecutionPolicy Bypass -File scripts\run-lua-tests.ps1`. Consequence: every later task with a Lua test uses it (T2-T4, T6, T8-T12, T16, T17).
- [verified] The interpreter is LuaJIT, not PUC Lua 5.1; `unpack` is global and `table.unpack` is nil, as in the WoW client.
- [reported, unconfirmed] The package also installed `luarocks.exe` and added `%APPDATA%\luarocks\bin` to the user PATH.
Risk:
- LuaJIT may differ from PUC Lua 5.1 in small ways; acceptable for pure-logic tests.
Deviation: The failing test was caused by the test itself assuming Lua 5.2+ (`table.unpack`); the orchestrator fixed that one line so that the existing suite passes, which SPEC section 15 requires. The install was not a strict user-scope winget install (the package has none) but landed in the user profile without elevation.
Highest task ID reserved: T20
Gate: plan holds

## T2 — Addon text comes from locale tables, complete in ptBR  [done]
Plan version: 1
Covers: FR-017, AC-020
Root: T2
State delta:
- Addon-authored text in the stable window, minimap-button tooltip, pin tooltip level line, unit tooltip, stable-master tooltip, settings panel and login line now comes from the AceLocale namespace "GiuiceHunterPets" (`locales/ghp-enUS.lua` base, 37 keys; `locales/ghp-ptBR.lua` complete) or from Blizzard global strings; a ptBR client shows Portuguese there.
- The unused per-pet note tables (old namespace "ghp") are gone; `locales/ghp-esES.lua` is an empty stub that falls back to English.
- `tests/locale_parity_test.lua` fails when a base key is missing from ptBR, when ptBR has an extra key, when format specifiers differ, or when an audited English literal returns to a runtime file.
- TOC gained `## Notes-ptBR`; load order and interface numbers unchanged. Runtime files synced to the game folder.
Evidence:
- Orchestrator ran `scripts\run-lua-tests.ps1` → 5/5 PASS, exit 0.
- Orchestrator ran the luaparse check on all root and locale Lua files → all OK.
- Orchestrator grep for the audited labels in `*.lua` → remaining hits only in unreachable code of `GiuiceWorldMapButton.lua` (lines 170, 341-342, 387), in the locale tables and in the parity test.
- Performer: `scripts\stage-addon.ps1` → 162 runtime files, 11 copied, 0 removed. Performer's negative check of the parity test on a scratch copy reported all four seeded problems.
Verification: verified
Discovered:
- [verified] New string: add `L["UPPER_SNAKE_KEY"]` to `locales/ghp-enUS.lua` and `locales/ghp-ptBR.lua`; read with `LibStub("AceLocale-3.0"):GetLocale("GiuiceHunterPets")`. Strings with values are whole-line format strings. Consequence: T4-T17 add their strings this way; plain-Lua tests of files that read `L` stub AceLocale and `dofile` the enUS table as `tests/stable_list_state_test.lua` does.
- [verified] English literals remain in the unreachable `GHP.FAMILY_DATA` tooltip branch and family-popup code of `GiuiceWorldMapButton.lua`. Consequence: T6 must localise the branch it revives; T14 deletes the popup.
- [reported, unconfirmed] Blizzard globals used (`NAME`, `LEVEL`, `SPECIALIZATION`, `STATUS`, `UNKNOWN`, `STABLE_EXOTIC_TYPE_LABEL`, `STABLE_PET_INFO_FAMILY_LABEL`, `YES`, `NO`, `MINIMAP_TRACKING_STABLEMASTER`, `FACTION*`) exist in 12.1.5 enUS and ptBR per Ketho/BlizzardInterfaceResources; the ptBR client calls a hunter pet "ajudante".
- [verified] The unit tooltip still prints the raw classification token and the pin tooltip the English class from data. Consequence: T8 covers the unit tooltip; the pin class text is addressed with T6.
- [verified] AGENTS.md statement that the locale tables hold per-pet notes is now false. Consequence: T18.
Unresolved:
- Not checked in game on enUS or ptBR; ptBR wording awaits the owner's review (T19).
Risk:
- Longer ptBR text may wrap or truncate; layout code unchanged.
- A locale missing a key raises an AceLocale "Missing entry" error; the parity test guards ptBR only.
Deviation: `StablePetList.lua` reads the locale table instead of carrying an English fallback; its test loads the enUS table through a stub.
Highest task ID reserved: T20
Gate: plan holds

## T3 — Rare and Elite map filters include Rare Elite  [done]
Plan version: 1
Covers: FR-007, AC-010
Root: T3
State delta:
- The pin filter setting Rare now returns Rare and Rare Elite records, and Elite returns Elite and Rare Elite records, on world map and minimap; settings All, Rare and Elite, Disabled and the stored values are unchanged.
Evidence:
- Orchestrator ran `scripts\run-lua-tests.ps1` → 5/5 PASS; `git diff MapPetIndex.lua` → two lines changed (`IsRareClassification`, `IsEliteClassification`); test asserts 2 records for settings 2 and 3 with the Rare Elite record second.
- Performer saw the extended test fail before the change (`rarePets: expected length 2, got 1`).
Verification: verified
Discovered:
- [reported, unconfirmed] `GiuiceWorldMapButton.lua` calls `GHP.GetPetsForMap` fresh on each refresh (around lines 500 and 550); no cache keyed by map and setting. Consequence: T4 can change pin building without a cache to invalidate.
- [verified] AGENTS.md "Settings" still says only "Rare and Elite" includes Rare Elite. Consequence: T18.
Unresolved:
- Not checked in game (T19).
Highest task ID reserved: T20
Gate: plan holds

## T4 — One world-map pin per pet with spawn points on hover  [done]
Plan version: 1
Covers: FR-006, AC-008, AC-009
Root: T4
State delta:
- The world map now places one pooled pin per pet (records sharing an NpcId on a map merge) on the spawn point closest to the centroid of its coordinates, instead of one pin per coordinate.
- Hovering a pin places that pet's other spawn points as small non-interactive pooled markers under a separate HereBeDragons owner key; they are removed on leave, on pin refresh or removal, when the map hides, and one frame after the hovered pin is hidden.
- The pin tooltip shows a spawn-point count line when the pet has more than one (new locale key `PIN_SPAWN_POINTS`, enUS and ptBR). Minimap pins unchanged.
Evidence:
- Orchestrator ran `scripts\run-lua-tests.ps1` → 5/5 PASS (grouping tests in `map_pet_index_test.lua`: N coordinates → one entry with all N, single coordinate, duplicates, merged NpcId, deterministic representative, no coordinates, nil input).
- Orchestrator luaparse check of `GiuiceWorldMapButton.lua`, `MapPetIndex.lua` → OK.
- Orchestrator read `git diff GiuiceWorldMapButton.lua`: `DisplayPetIcons` iterates `GHP.BuildMapPinEntries(filteredPets)` and acquires one pin per entry; markers come from `hoverMarkerPool` with a counter reset on every clear, and a hover clears before acquiring; no click handler added; instance guard and setting handling untouched.
Verification: verified (AC-008 and the code path of AC-009; the in-game observation of AC-009 belongs to T19)
Discovered:
- [verified] `GHP.BuildMapPinEntries(pets)` returns `{ petData, coords, x, y, representativeIndex }` per pet and uses no WoW API. Consequence: T17 can place a single pet's pins on any map with it.
- [verified] World-map pins carry `pin.petData`, `pin.pinEntry`, `pin.mapID`, `pin.texturePath`; scripts are set in `AcquireWorldMapPin`. Consequence: T5 attaches `OnClick` there and uses `pin.mapID`, `pin.pinEntry.x/y`.
- [verified] Owner keys: `GiuiceHunterPetsIcons` (pins), `GiuiceHunterPetsHoverMarkers`, `GiuiceHunterPetsMinimapIcons`.
- [reported, unconfirmed] HereBeDragons releases and re-acquires all registered pins on refresh and hides frames while doing so; an icon that must vanish has to be removed from the registry, and removal from inside an OnHide fired by that release re-enters the pool (hence the deferred clear). Consequence: T17 must remove finder pins through the registry.
- [reported, unconfirmed] LuaJIT cannot load `Data.lua` ("more than 65536 constants"). Consequence: T6 and T16 tests use fixtures or a text scan of `Data.lua`, not `dofile`.
Unresolved:
- AC-009 not observed in game (T19).
Risk:
- After a map refresh under a still cursor the markers may stay cleared until the cursor moves.
- Merged records show the first record's class and level in the tooltip.
Highest task ID reserved: T20
Gate: plan holds

## T5 — Clicking a pet pin sets a native waypoint  [done]
Plan version: 1
Covers: FR-005, AC-007
Root: T5
State delta:
- Left-clicking a world-map pet pin sets the game's user waypoint at the pin position and super-tracks it through `GHP.SetPetWaypoint(mapID, x, y)` (0-100 units, returns true/false); a map that refuses waypoints shows one red UI error line and nothing else. Other buttons, hover markers and minimap pins do nothing on click.
- The pin tooltip ends with a "Click to set a waypoint" hint (locale keys `PIN_CLICK_WAYPOINT`, `PIN_WAYPOINT_INVALID_MAP`, enUS and ptBR).
Evidence:
- Orchestrator: `scripts\run-lua-tests.ps1` → all pass; luaparse `GiuiceWorldMapButton.lua` → OK; code lines 492-525 read: `C_Map.CanSetUserWaypointOnMap` guard, `C_Map.SetUserWaypoint(UiMapPoint.CreateFromCoordinates(mapID, x/100, y/100))`, `C_SuperTrack.SetSuperTrackedUserWaypoint(true)`, `OnClick` set in `AcquireWorldMapPin`.
- Performer cited warcraft.wiki.gg pages for `C_Map.SetUserWaypoint`, `C_Map.CanSetUserWaypointOnMap`, `C_SuperTrack.SetSuperTrackedUserWaypoint`, `UiMapPoint`, `Button:RegisterForClicks` (default LeftButtonUp) and Blizzard's `WaypointLocationDataProvider.lua` using the same call sequence; none listed as combat- or instance-restricted.
Verification: verified (code against documentation; the in-game observation of AC-007 belongs to T19)
Discovered:
- [verified] `GHP.SetPetWaypoint(mapID, x, y)` is defined at load time in `GiuiceWorldMapButton.lua`. Consequence: T17 reuses it for finder pins.
- [reported, unconfirmed] HereBeDragons wraps each icon in a non-mouse frame at `PIN_FRAME_LEVEL_AREA_POI`; the icon Button takes the click, so the map canvas does not navigate. Blizzard's own waypoint pin draws at a higher level and may cover the pet pin after a click.
Unresolved:
- AC-007 not observed in game (T19).
Risk:
- Blizzard's waypoint pin may sit over the pet pin after the click, hiding its tooltip at that spot.
Deviation: No toggle on second click; a second click sets the waypoint again (the task allowed this fallback). Blizzard's own pin removes the waypoint with Ctrl-click.
Highest task ID reserved: T20
Gate: plan holds

## T6 — Pin tooltip shows family diet and abilities  [done]
Plan version: 1
Covers: FR-008, AC-011
Root: T6
State delta:
- `FamilyData.lua` (new runtime file, in the TOC after `MapPetIndex.lua`, staged to the game) defines `GHP.FAMILY_DATA` for all 60 family IDs present in `Data.lua`; the world-map pin tooltip now shows the exotic label, the diet (client template, localised food names) and each ability with the client's spell name and icon, and omits the section for a family without data.
- The pin tooltip's class line is a localised label from the new pure `GHP.GetClassificationLabel`; the legacy pet-type line is gone; the tooltip no longer forces a 350px width and pads only when a model is shown.
- New pure helpers `GHP.GetClassificationLabel` and `GHP.GetDietLabel` in `MapPetIndex.lua`; `tests/family_data_test.lua` added; locale tables now hold 45 keys each.
Evidence:
- Orchestrator: `scripts\run-lua-tests.ps1` → 6/6 PASS; luaparse `FamilyData.lua`, `MapPetIndex.lua`, `GiuiceWorldMapButton.lua` → OK; `GiuiceHunterPets.toc:29` lists `FamilyData.lua`; enUS and ptBR each have 45 keys; diff of the tooltip branch read (diet through `PET_DIET_TEMPLATE`, abilities through `C_Spell.GetSpellName`/`GetSpellTexture` with slug fallback, hint line last, padding only when the model is set up).
- Performer: test output "7275 Data.lua records, 60 distinct families resolved, 60 table entries checked"; stage script → 163 runtime files.
Verification: verified (table lookup and code path of AC-011; the in-game observation belongs to T19)
Discovered:
- [verified] `GHP.GetClassificationLabel(classification)` in `MapPetIndex.lua` accepts the data classes and the unit tokens normal, rare, elite, rareelite, worldboss, trivial, minus, and returns `UNKNOWN` for anything else, including secret values. Consequence: T8 only has to use it in the unit tooltip.
- [verified] `GHP.FAMILY_DATA[familyID].exotic` is 0 or 1 for every family in the data. [reported, unconfirmed] exotic IDs: 38, 39, 41, 42, 45, 46, 55, 126, 128, 290, 292. Consequence: T9 can decide exotic status from the family ID with this table, after confirming the list against the client.
- [verified] Family 154 (Mechanical) has an empty diet; the tooltip omits the line.
- [verified] The unreachable popup functions still hold English literals, so the parity audit checks tooltip-form literals only. Consequence: T14 deletes them and can tighten the audit.
- [verified] AGENTS.md statements that `GHP.FAMILY_DATA` is undefined are now false; the test list gained `family_data_test.lua` and `locale_parity_test.lua`. Consequence: T18.
Unresolved:
- Tooltip appearance, model layout with `SetPadding`, spell names on first hover: not checked in game (T19).
Risk:
- The model layout relies on the tooltip height being current right after `Show()`; only records with a model ID are affected.
- An ability whose spell no longer exists shows an English prettified slug.
Deviation: The forced minimum width and `GetTooltipPaddingForDiet` were replaced by model-only padding; the Mechanical family is allowed an empty diet in the test.
Highest task ID reserved: T20
Gate: plan holds

## T7 — Pin tooltip model from the NPC ID  [done]
Plan version: 1
Covers: FR-009, AC-012
Root: T7
State delta:
- For a record with model ID 0 and a numeric NpcId, hovering its world-map pin now asks the client for the creature model with `PlayerModel:SetCreature(NpcId)` on one reused frame; the frame stays invisible and the tooltip unpadded until `GetModelFileID()` is non-zero (checked at once, on `OnModelLoaded`, and after a 1 s retry). When no model loads the tooltip keeps its natural size. Records with a model ID keep the ModelScene path.
- Tooltip clear/hide cancels a pending request and hides the creature model.
Evidence:
- Orchestrator: `scripts\run-lua-tests.ps1` → all pass; luaparse `GiuiceWorldMapButton.lua` → OK; code lines 310-423 and 559 read (`CreateFrame("PlayerModel", nil, GameTooltip)` once, `pcall(...SetCreature...)`, `GetModelFileID` guard, `OnModelLoaded` script, reset clears `pendingCreatureID`).
- Performer cited Gethe/wow-ui-source live 12.1.5 `FrameAPICharacterModelBaseDocumentation.lua` (`SetCreature(creatureID, displayID = 0)`, AllowedWhenUntainted, no unit-identity requirement), `FrameAPIModelSceneFrameActorBaseDocumentation.lua` (no NPC-ID setter on ModelScene actors) and Blizzard's own `SetCreature` use in `TutorialFrame.lua`.
Verification: verified (code path and API documentation, as the task's Verify by states; whether the client actually renders unseen NPCs is the in-game half of AC-012, T19)
Discovered:
- [reported, unconfirmed] RareScanner does not resolve models from NPC IDs: it ships display IDs in its own tables and uses `SetDisplayInfo`. The premise given by the orchestrator to the owner was wrong; that data is off-limits (BR-005).
- [verified] The NPC-ID model helper `SetupCreatureTooltipModel` is local to `GiuiceWorldMapButton.lua`. Consequence: T16 promotes or mirrors it if the finder detail shows a model.
Unresolved:
- In game: whether `SetCreature` renders an NPC the client has not seen, whether `GetModelFileID` and `OnModelLoaded` behave as assumed, and the default camera framing in a 130px box (T19). If it does not render, FR-009's approved fallback applies and is recorded then.
Risk:
- If `ClearModel()` does not reset the file ID, a failed request could reveal the previous pet's model.
- The tooltip may grow up to about 1 s after hover when the model arrives late.
Deviation: The performer returned `partial` because rendering cannot be proven without the client; the orchestrator records `done` because the task's postcondition is the code path plus API evidence, and the in-game proof is T19's.
Highest task ID reserved: T20
Gate: plan holds

## T8 — Unit tooltip shows a readable classification  [done]
Plan version: 1
Covers: FR-014, AC-017
Root: T8
State delta:
- The unit tooltip's classification line now shows the localised label from `GHP.GetClassificationLabel` ("Rare Elite" / "Elite Raro") instead of the raw token; unknown or secret values show the client's "Unknown".
Evidence:
- Orchestrator: `scripts\run-lua-tests.ps1` → 8/8 PASS (`unit_tooltip_test.lua` drives the real tooltip file with stubbed APIs; `family_data_test.lua` covers the formatter for all tokens in enUS and ptBR); luaparse OK; diff read (`L["UNIT_CLASSIFICATION"]:format(classificationLabel)`).
Verification: verified (in-game look on a rare elite belongs to T19)
Unresolved:
- Not observed in game (T19).
Highest task ID reserved: T20
Gate: plan holds

## T9 — Exotic detection independent of client language  [done]
Plan version: 1
Covers: FR-015, AC-018
Root: T9
State delta:
- The unit tooltip decides exotic status from the creature family ID through the pure `GHP.IsExoticFamily(familyID)` (flag in `GHP.FAMILY_DATA`), with no name comparison; a secret family ID or name stops the handler.
- `FamilyData.lua` and `scrapper/families_data.lua`: Clefthoof (43) is now exotic and a Whiptail (315) entry exists, exotic. Exotic IDs: 38, 39, 41, 42, 43, 45, 46, 55, 126, 128, 290, 292, 315. The pin tooltip therefore also labels Clefthoof pins as exotic.
- `Localization.lua` (name tables `GHP.exoticFamilies`) is deleted and removed from the TOC and from the game folder.
Evidence:
- Orchestrator: 8/8 tests PASS (`family_data_test.lua` asserts the 13 exotic IDs, false for non-exotic, nil, unknown, string and secret input; `unit_tooltip_test.lua` asserts the ptBR Beast Mastery lines for Clefthoof, Whiptail and Spirit Beast with no spec and with spec 1, and zero lines for each secret case); grep of root Lua, TOC and XML for `exoticFamilies|Localization.lua` → no hit; diff shows `local family, familyID = UnitCreatureFamily(unit)` with `IsSecret` on both.
- Performer cited warcraft.wiki.gg `API_UnitCreatureFamily` (second return is the family ID since 11.1.5, SecretWhenUnitIdentityRestricted) and wago.tools CreatureFamily / SkillLine / SkillLineAbility tables for 43 and 315.
Verification: verified (in-game look on a ptBR client belongs to T19)
Discovered:
- [reported, unconfirmed] Water Strider (126) and Stone Hound (128) lack the client's exotic marker spell but are exotic per the wiki; their flags were left as they were (1).
- [reported, unconfirmed] The performer also read warcraft.wiki.gg and Petopia family pages to corroborate which families are exotic; the Whiptail entry's values come from wago.tools (Blizzard tables) and the Wowhead tooltip API. No Petopia data was copied. Consequence: T18's review of AC-027 notes this.
- [reported, unconfirmed] `scrapper/hunterpets.py` `export_families_to_lua` regenerates `scrapper/families_data.lua` and could undo the two manual fixes. Consequence: T18 documents it.
- [verified] AGENTS.md still lists `Localization.lua` and `GHP.exoticFamilies`. Consequence: T18.
Unresolved:
- Not observed in game on ptBR (T19). Whiptail ability spell IDs not seen in game.
Risk:
- Regenerating the family table from the scraper could drop the Clefthoof and Whiptail fixes.
Deviation: A Whiptail entry was added to the family table (the family is not in `Data.lua`) so that ID 315 can be classified; `IsExoticFamily` lives in `MapPetIndex.lua` with the other pure helpers.
Highest task ID reserved: T20
Gate: plan holds

## T10 — Setting to turn the unit tooltip lines off  [done]
Plan version: 1
Covers: FR-016, AC-019, AC-026
Root: T10
State delta:
- The settings panel has a fourth control, a checkbox (default on) stored in `GHP_SavedVars.tooltips`; when it is off the unit tooltip handler returns before reading any unit API, and the change applies without reload. Anything other than `false` counts as on.
Evidence:
- Orchestrator: 8/8 tests PASS (`settings_defaults_test.lua` loads the real `Settings.lua`: new install defaults, a 1.1 table keeps pin settings, position and minimap state, missing keys get defaults, legacy non-boolean reads as on; `unit_tooltip_test.lua`: off → 0 lines, on again → 6 lines); diff shows the guard `if GHP_SavedVars and GHP_SavedVars.tooltips == false then return end` right after the tooltip check; luaparse `Settings.lua` OK.
Verification: verified (panel toggle and a real 1.1 upgrade belong to T19)
Unresolved:
- AC-019 and the in-game half of AC-026 not observed in game (T19).
Highest task ID reserved: T20
Gate: plan holds

## T11 — Stable list includes active pets and shows level  [done]
Plan version: 1
Covers: FR-012, FR-013, AC-015, AC-016
Root: T11
State delta:
- The stable list is built from `GHP.utils.MergeActiveAndStabledPets(activePets, stabledPets)`: active pets first by slot, marked `isActive`, each pet once (de-duplicated by `petNumber`, then `slotID`), so active pets are listed and found by search.
- Every row shows "Level N" (client global `UNIT_LEVEL_TEMPLATE`) and an "Active" label for active pets.
- When stable data is unavailable, the active pets are listed under the stable message; `ACTIVE_PETS_HINT` was reworded in enUS and ptBR.
Evidence:
- Orchestrator: `scripts\run-lua-tests.ps1` → all pass (merge tests in `stable_list_state_test.lua`); luaparse of the four edited Lua files → OK; `GiuiceHunterPets.xml` parses as XML; `GiuiceHunterPets.lua:287` uses the merge; `GiuiceHunterPetListItemMixin.lua:94` sets the level.
- Performer cited `Blizzard_StableUI.lua` (stabled list and active bar are separate sources) and `StableInfoDocumentation.lua` for the PetInfo fields.
Verification: verified (display in game belongs to T19)
Discovered:
- [reported, unconfirmed] 12.x `PetInfo` has no family ID field; fields: slotID, icon, name, level, familyName, specialization, type, petAbilities, specAbilities, displayID, isFavorite, isExotic, uiModelSceneID, petNumber, creatureID, specID.
- [verified] Rows are pooled in `frame.rows`; left column widgets are `frame.searchContainer`, `frame.scrollChild`, `frame.emptyState`; right column is `frame.detailPanel`. Consequence: T16 adds the finder as a sibling view toggled against them.
Unresolved:
- Row layout and the unloaded-stable layout not observed in game (T19).
Risk:
- The secondary (bonus slot) pet is assumed to come from the stabled list.
Highest task ID reserved: T20
Gate: plan holds

## T12 — Stable family filter and remembered search mode  [done]
Plan version: 1
Covers: FR-010, FR-011, AC-013, AC-014
Root: T12
State delta:
- A family dropdown under the search box lists the families among the hunter's available pets with multi-select checkboxes and an "All families" entry; it filters together with the text search; stale selections are dropped when the list is rebuilt; the selection lasts for the session.
- The search mode is saved in `GHP_SavedVars.searchMode` (default "name", unknown values fall back to "name") and restored when the window is created.
Evidence:
- Orchestrator: all tests pass (`stable_list_state_test.lua`: two of three families, family plus text, empty selection, sorted distinct choices, pruning, mode fallback; `settings_defaults_test.lua`: new key default and survival of a saved "family"); `Settings.lua:16` has the default; `GiuiceHunterPets.lua:153-169` reads and writes the mode; `:202` uses `CreateCheckbox`; `:291` prunes.
Verification: verified (in-game halves of AC-013 and AC-014 belong to T19)
Discovered:
- [verified] Saved key `GHP_SavedVars.searchMode`; frame fields `frame.selectedFamilies`, `frame.familyChoices`, `frame.familyDropdown`; the search area is now 60px tall. Consequence: T16 lays the finder out against this.
Unresolved:
- Dropdown placement and behaviour not observed in game (T19).
Risk:
- The filter keys on the localised family name because PetInfo has no family ID.
Highest task ID reserved: T20
Gate: plan holds

## T13 — Addon compartment entry  [done]
Plan version: 1
Covers: FR-018, AC-021
Root: T13
State delta:
- The launcher is registered in the minimap addon compartment through `LibDBIcon:AddButtonToCompartment("GiuiceHunterPets")`; its click runs the same handler as the minimap button (left click toggles the main window). Only this mechanism is used; non-hunters get no entry.
Evidence:
- Orchestrator: `GiuiceHunterPets.lua:59` holds the call after `Register`; tests pass; luaparse OK.
- Performer cited `Libs/LibDBIcon-1.0/LibDBIcon-1.0.lua` lines 312-313 and 637-658 and Blizzard's `AddonCompartment.lua` for why the TOC mechanism would error on non-hunters.
Verification: verified (code; in-game proof belongs to T19)
Unresolved:
- AC-021 names the entry "Giuice Hunter Pets"; the compartment shows "GiuiceHunterPets", the registered launcher name and TOC title. To be settled with the owner at T19: accept the existing name or rename the title.
Deviation: Entry text is "GiuiceHunterPets".
Highest task ID reserved: T20
Gate: plan holds

## T14 — Dead code and battle-pet window removed  [done]
Plan version: 1
Covers: FR-020, AC-023
Root: T14
State delta:
- `GiuiceBattlePets.lua` and `SavedVars.lua` are deleted from the working tree (unstaged, recoverable from git) and the TOC no longer lists the battle-pet file, so `/petlist` is not registered; the game folder no longer has the file.
- `CreateFamilyInfoWindow`, `SetModelViewer`, `ShowFamilyInfoWindow` and the frame only they used are gone from `GiuiceWorldMapButton.lua`.
- The locale parity audit now checks the plain literals for the map file.
Evidence:
- Orchestrator: case-sensitive grep of root `*.lua`, `*.toc`, `*.xml`, `scripts/*` for `GiuiceBattlePets|/petlist|PETLIST|CreateFamilyInfoWindow|SetModelViewer|ShowFamilyInfoWindow|SavedVars\.lua|familyInfoFrame` → only `SLASH_HUNTERPETLIST1 = "/hunterpets"` and its `SlashCmdList` line; `Test-Path` both files → False; luaparse of the 11 remaining root Lua files → all OK; `scripts\run-lua-tests.ps1` → all pass.
- Performer: `scripts\stage-addon.ps1` → 161 runtime files, 2 copied, 1 removed.
Verification: verified
Discovered:
- [reported, unconfirmed] Stale statements: AGENTS.md lines about `SavedVars.lua`, `Localization.lua`, `GiuiceBattlePets.lua`, `/petlist`, missing `FamilyData.lua`, undefined `FAMILY_DATA`; `readme.md` lines 12, 28, 37; `.planning/codebase/*`, `wiki/entities/stable-master-pins.md` and `docs/research/hunter-pet-and-stable-master-data-sources.md` also describe removed files. Consequence: T18 updates AGENTS.md, readme and the CurseForge text; `wiki/` needs the owner's approval per the repository rule and `.planning/` is a dated map, so those are reported, not edited.
Deviation: An intermediate edit changed line endings to LF and was restored to CRLF by the performer.
Highest task ID reserved: T20
Gate: plan holds

## T15 — Pipeline resolves area IDs to map IDs  [partial]
Plan version: 1
Covers: FR-019, AC-022
Root: T15
State delta:
- `scrapper/area_map_resolver.py` resolves records with an empty `zone_name` from stored Blizzard tables (`scrapper/reference/blizzard/`, build 12.1.5.70783) and marks unresolvable ones `zone_name = ""`, `zoneID = 0`; `build-pets` now applies it and keeps such records; validator and baseline loader accept `zoneID = 0` only with an empty `zone_name`.
- Candidate `scrapper/generated/Data.area-resolved.candidate.lua` and report `scrapper/generated/area-resolution-report.md` exist: 20 records resolved, 321 unresolved. Root `Data.lua` is untouched.
Evidence:
- Orchestrator: `python -m unittest tests.python.test_area_map_resolver` → 28 tests OK; candidate has 321 lines `["zone_name"] = "",` and 321 `["zoneID"] = 0,`; shipped `Data.lua` has 341 empty zone names and is unmodified in git; report totals read (128 no-assignment, 123 + 9 + 15 Orphan variants, 21 Dungeon only, 25 coords-uncorroborated).
- Performer: full Python suite before 68 tests / 37 failures / 1 error, after 96 / 37 / 1 with the same failing names; diff guard reports only `zoneID` and `zone_name` lines changed (361).
Verification: verified (what exists); the AC-022 bound is not met
Discovered:
- [verified] Unresolved representation is `zoneID = 0` with `zone_name = ""`. Consequence: T16's `GHP.PetHasKnownMap` and T17 treat it as "no map"; `MapPetIndex.lua` indexes them under 0, which no player map uses.
- [verified] In the shipped data 15 area IDs equal real uiMapIDs (25 records), so those pets show pins on unrelated maps today; none remain in the candidate.
- [reported, unconfirmed] 147 unresolved records are assigned only to uiMaps of type Orphan (or adventure copies); the orchestrator's brief had forbidden Orphan maps outright. Orphan-type maps include standalone zones a player can stand in, so that rule was too strict. 33 Exile's Reach and 7 Arathi warfront records have no area assignment and would need a map-level fallback. 86 are dungeon or raid areas.
- [reported, unconfirmed] Wowhead answered with a bot challenge, so no coordinate ground truth was fetched; a same-family proximity check was added instead and rejected 25 records.
- [reported, unconfirmed] `StableMastersData.lua` has 26 records with an empty `zone_name` from the same fallback. Out of this cycle's scope; reported to the owner.
- [verified] The runbook rule "drop rows with zoneID=0" changed and new commands exist. Consequence: T18.
Unresolved:
- 321 records still have an empty `zone_name`; AC-022 requires at most 128.
Risk:
- The proximity check is a heuristic in both directions.
- The reference tables and candidate are untracked; builds need the tables committed.
Deviation: Excluded non-World-system maps and added a coordinate corroboration check, neither in the task text.
Highest task ID reserved: T20
Gate: replan required

### Replan checkpoint — T15
Previous plan version: 1
New plan version: 2
Highest task ID reserved: T21
root_attempts: 1, continuation_attempts: 1, continuation_limit: 2, total_lineage_attempts: 2, total_lineage_limit: 3
Gate: replan done (plan version 2)

## T16 — Pet finder list in the main window  [done]
Plan version: 2
Covers: FR-001, FR-002, FR-004, AC-001, AC-002, AC-003, AC-006, AC-028
Root: T16
State delta:
- The main window has two tabs, "My pets" (default, the stable view) and "Pet finder". The finder lists wild-pet records from the shipped data in a virtualised Blizzard ScrollBox (fixed 44px rows from one XML template), with a debounced text search over name, family and zone, a classification dropdown saved in `GHP_SavedVars.finderClass` (default Rare and Elite), a result count, an empty state and a right-column detail (name, family, classification, level, zone or "Unknown location", exotic label, diet, abilities, model by display ID or NPC ID). It never reads the stable. Names are the data's English names.
- Pure logic is in the new `PetFinder.lua` (TOC: after `MapPetIndex.lua`); the UI is in the new `PetFinderView.lua` (TOC: after `Data.lua`, before `GiuiceHunterPets.lua`). The stable view lost 32px of height to the tab bar.
- A "Show on map" button exists in the finder detail for records with a known map; it calls `GHP.ShowPetOnMap(record)` when that function exists, which it does not yet.
Evidence:
- Orchestrator: `scripts\run-lua-tests.ps1` → 9/9 PASS (`pet_finder_test.lua`: AC-001 searches with exact ordered sets, AC-003 filter values and default, AC-028 identical results under different `C_StableInfo` stubs plus a source scan, `PetHasKnownMap`); luaparse of the 13 root Lua files → all OK; `GiuiceHunterPets.xml` parses; TOC order read; `PetFinderView.lua` frame creation points read (list rows only through `SetElementInitializer("GiuiceHunterPetFinderRowTemplate", ...)`, detail and controls created once, ability rows pooled; no `C_StableInfo` use).
- Performer: stage script → 163 runtime files; cited the ScrollBox, DataProvider and tab-template sources in wow-ui-source live.
Verification: verified (automated criteria and list-reuse inspection; AC-002, the in-game half of AC-003 and AC-006 belong to T20)
Discovered:
- [verified] Public API: `GHP.PetHasKnownMap(record)` (non-empty `zone_name` and `zoneID` > 0), `GHP.BuildPetFinderIndex`, `GHP.QueryPetFinder(index, text, classFilter)`, `GHP.GetPetFinderIndex`, `GHP.NormalizePetFinderClass`, `GHP.GetPetIconTexture(familyName)`, `GHP.PrettifyAbilitySlug`. Consequence: T17 implements `GHP.ShowPetOnMap(record)`; the button and its visibility rule already exist.
- [reported, unconfirmed] View switching through `frame:SetPetView("finder"|"stable")`; selection through `frame:SelectFinderRecord(record)`; `frame.finderDetail.record` holds the selected record; the active slot bar hides in finder mode.
- [verified] New saved key `finderClass`; new test `pet_finder_test.lua`; two new runtime files. Consequence: T18 documents them.
Unresolved:
- Not run in game: tab fit beside the portrait, scrolling and frame count with filter All (AC-002), model framing, long zone names in the 170px column (T20).
Risk:
- Each debounced search allocates a result array and a data provider of up to 7,275 references (garbage-collected tables, not frames).
- A stable refresh while the finder is showing updates hidden widgets; the stable model may need a reselect when switching back.
Deviation: The data provider is recreated per search instead of reused.
Highest task ID reserved: T21
Gate: plan holds

## T21 — Remaining area IDs resolved through standalone and map-level assignments  [partial]
Plan version: 2
Covers: FR-019, AC-022
Root: T15
Continues: T15
State delta:
- The resolver now accepts playable World-system maps of type Zone or Orphan (no NoWorldPositions flag, underlying Map open world) and a map-level fallback when the area's continent map has exactly one playable uiMap. Regenerated candidate `scrapper/generated/Data.area-resolved.candidate.lua`: 138 records resolved (15 area, 5 parent area, 85 orphan area, 33 map level), 203 unresolved with `zoneID = 0`. Root `Data.lua` is untouched.
- Reference tables gained `Map.csv`, the `UiMap` Flags column and the unfiltered `UiMapAssignment.csv`; the report gained evidence, coordinate-check and instance-type columns and a breakdown by instance type.
Evidence:
- Orchestrator: `python -m unittest tests.python.test_area_map_resolver` → 56 tests OK; candidate has 203 lines `["zone_name"] = "",` and 203 `["zoneID"] = 0,`; `git status --short Data.lua` → clean; report section "Unresolved by instance type of the area's map" read: party 61, scenario 57, raid 40, open world 45.
- Performer: full Python suite 124 tests / 37 failures / 1 error, all in the already failing module; diff check shows only `zone_name` / `zoneID` lines changed (479).
Verification: verified (what exists); the AC-022 bound is not met
Discovered:
- [verified] 158 of the 203 unresolved records belong to areas whose map is an instance (party, raid, scenario). The addon never shows pins inside instances, so no honest rule can place them. 158 alone exceeds the bound of 128. Consequence: AC-022's bound cannot be reached without a contract change; the hypothesis "the remaining records can be placed with Blizzard's tables alone" is refuted for the bound.
- [reported, unconfirmed] Of the 45 open-world leftovers: 25 failed the coordinate check on maps that already hold records (coordinates look like cave or floor sub-map coordinates), 9 sit only on Dungeon-type uiMaps of open-world maps (Dalaran, Deeprun Tram, Heart of the Forest), 2 are Oribos with no assignment and several candidate maps, the rest are similar edge cases.
- [reported, unconfirmed] The 118 orphan and map-level resolutions could not be coordinate-checked (no neighbouring records on those maps).
Unresolved:
- AC-022: 203 records with an empty `zone_name` against a bound of at most 128. The bound came from an earlier estimate that did not account for instance-only content.
- The candidate is not promoted; promotion is the owner's after review.
Risk:
- Pins on orphan and map-level resolutions may be offset if Wowhead drew those areas on another map (spot-check Molten Front, Wandering Isle, Gilneas, Exile's Reach).
User action:
- Decide AC-022: restate the bound so that instance-only records do not count (for example "at most 45 open-world records unresolved", which the candidate meets, or "at most 203"), or accept this requirement as partially met. Then review the report and promote the candidate.
Deviation: The bound was not forced; no instanced or Dungeon-type map is accepted and no coordinate rejection was relaxed.
Highest task ID reserved: T21
Gate: replan required

### Replan checkpoint — T21
Previous plan version: 2
New plan version: 3
Highest task ID reserved: T22
Root: T15
root_attempts: 1, continuation_attempts: 2, continuation_limit: 2, total_lineage_attempts: 3, total_lineage_limit: 3
Gate: replan done (plan version 3)

## T17 — Finder result opens the pet's zone map with its pins  [done]
Plan version: 3
Covers: FR-003, AC-004, AC-005
Root: T17
State delta:
- `GHP.ShowPetOnMap(record)` exists and the finder's "Show on map" button calls it: outside combat it opens the world map on the record's zone with `C_Map.OpenWorldMap`, hides the main window, and places one pooled pin per spawn point of that pet (same NpcId on that map) under the separate HereBeDragons key `GiuiceHunterPetsFinderIcons`, visible only on that exact map, larger and glowing, with the normal tooltip and waypoint click.
- Finder pins are removed through the registry when the map closes or shows another map (deferred one frame), when zone pins rebuild or the pin setting changes, and when another result is shown. An unknown or unresolvable map prints the localised "Unknown location" and returns false; in combat a localised chat line is printed and the map is not opened.
- Normal zone pins are unchanged; the finder path never places them.
Evidence:
- Orchestrator: `scripts\run-lua-tests.ps1` → all pass (`pet_finder_test.lua` covers the map decision: known map, empty zone name, zoneID 0, nil record, map unknown to the client, no predicate, same-NpcId grouping); luaparse of the three touched runtime files → OK; code lines read: `InCombatLockdown()` guard at 502 before `C_Map.OpenWorldMap(mapID)` at 516, `ClearFinderPins` in the removal paths (88-99, 457, 462, 507), `hooksecurefunc(WorldMapFrame, "OnMapChanged", ...)` at 473, `GetPlayerPinMapID` used only by the two pre-existing zone and minimap paths.
- Performer: a stubbed-API smoke harness in the scratchpad passed 19 checks (open, exact pins, removal on change/close/setting, async open, timeout); cited warcraft.wiki.gg `C_Map.OpenWorldMap` (no-combat restriction, opens without taint) and the vendored HereBeDragons flag semantics (nil flag = exact map only).
Verification: verified (code and automated decision test, as the task's Verify by states; AC-004 and AC-005 in game belong to T20)
Discovered:
- [verified] New owner key, entry point and helpers (`GHP.ShowPetOnMap`, `GHP.ResolvePetFinderMapID`, `GHP.GetPetFinderMapRecords`); new locale key `FINDER_MAP_IN_COMBAT`. Consequence: T18 documents them.
- [reported, unconfirmed] When the pet is in the character's own zone the zone pins stay and the finder pins are drawn on top.
Unresolved:
- Not exercised in game (T20).
Risk:
- If the map takes more than 2 s to open on the zone, the request expires without pins.
- A restricted state other than combat could block opening the map with a blocked-action notice.
Highest task ID reserved: T22
Gate: plan holds

## T18 — Documentation matches the code  [done]
Plan version: 3
Covers: FR-021, AC-024, AC-027
Root: T18
State delta:
- `AGENTS.md` (everything above "Behavioural Guidelines"), `readme.md`, `docs/desc-curse.md` and the Portuguese runbook were rewritten from the code: load order, saved-variable keys, four settings, tabs, stable view, pet finder, pins, tooltips, data, resolver commands, test runner and file list, localisation rule; removed files and false claims are gone.
- New `docs/in-game-test-script.md`: sync command, a 1.1 baseline step, Part A (A1-A9) and Part B (B1-B12) with expected results and a table mapping every in-game acceptance criterion to its steps.
Evidence:
- Orchestrator: `git diff --stat HEAD -- Libs/` and `git status --short Libs/` → empty; grep of `AGENTS.md`, `readme.md`, `docs/desc-curse.md` for `petlist|Localization.lua|SavedVars.lua|GiuiceBattlePets|from anywhere|exoticFamilies` → only the changelog line "Removed the unrelated `/petlist` battle-pet window" and unrelated identifiers; `docs/in-game-test-script.md` exists (161 lines); `git status` shows only the four documents modified and the script added under docs.
- Performer: `AGENTS.md` tail from "## Behavioural Guidelines" diffed identical to HEAD; Lua runner 9/9 PASS; Python suite 124 tests, 37 failures, 1 error, all in `test_refresh_data_cache`; no licence or author headers in new or changed files; mentions of RareScanner only in research notes; one test comment cites "warcraft.wiki.gg/petopia" as corroboration of two exotic flags, with no Petopia data copied.
Verification: verified (AC-027 by the Libs diff and the reported grep; AC-024 by review against the code, since the audit file predates this cycle)
Discovered:
- [verified] AC-018 cannot hold for Whiptail in game: `GiuiceTooltipEnhancement.lua:74-88` checks exotic status only when the NPC ID is in the tameable list built from `Data.lua`, and `Data.lua` has no record of family 315 (orchestrator count 0). A Whiptail beast therefore shows "Tamable: No"; the automated test passes because it stubs a tameable NPC. Clefthoof is unaffected. Consequence: AC-018 needs Whiptail records in the data (a data refresh) or the owner's decision; no remaining task covers it.
- [reported, unconfirmed] When the pet is in the character's own zone, "Show on map" shows the normal zone pins too, so AC-004's "that pet only" holds from another zone; there is no instance check in `GHP.ShowPetOnMap` and behaviour inside an instance is unverified (script step B10).
- [reported, unconfirmed] Stale documents not edited: `wiki/entities/pet-map-pins.md`, `wiki/entities/stable-master-pins.md`, `wiki/lessons/data-refresh-pipeline.md`, `wiki/raw/specs/data-refresh-runbook.md`, `.planning/codebase/*`, `docs/research/hunter-pet-and-stable-master-data-sources.md`, `docs/superpowers/plans/2026-04-29-pet-stable-data-refresh-pipeline.md`. The wiki needs the owner's approval.
- [reported, unconfirmed] The repository has no LICENSE file although the readme states MIT.
- [verified] If the data candidate is promoted, statements in `AGENTS.md`, the runbook and the CurseForge known issues about 341 wrong-map records become stale. Consequence: T22 updates those lines when it promotes.
Unresolved:
- The in-game script has not been run (T19, T20).
Deviation: Reviewed against the code instead of an updated `current-capabilities.md`, which does not exist for this cycle.
Highest task ID reserved: T22
Gate: replan required

### Replan checkpoint — T18
Previous plan version: 3
New plan version: 4
Highest task ID reserved: T23
Gate: replan done (plan version 4)

## T22 — Owner's decision on the wrong-map bound applied and the data promoted  [done]
Plan version: 4
Covers: FR-019, AC-022
Root: T22
State delta:
- Owner's decision (2026-11-10, in conversation): a record with no possible map must not be shown on any map; beasts that live only in a dungeon or raid should say which one; fix the 26 stable masters the same way; update all documentation and leave nothing outdated. This replaces the numeric bound of AC-022 with: no record is pinned on a map it does not belong to; instance records carry the instance name with `zoneID = 0`; open-world records that cannot be placed carry `zone_name = ""`, `zoneID = 0`.
- Resolver names instance records (Map-table name, `zoneID = 0`) and has a stable-master mode (`apply --kind stable-masters`); `build-stable-masters` runs it; validators and the baseline loader accept `zoneID = 0` with a `zone_name`.
- Runtime: `GHP.PetIsInInstance`, locale key `FINDER_INSTANCE_NO_MAP` (enUS, ptBR); the finder shows the instance name and the note in place of "Show on map".
- Root `Data.lua` promoted: of 341 records, 138 on a map, 158 instance-named, 45 unknown. Root `StableMastersData.lua` promoted: of 26, 17 on a map, 4 instance-named, 5 unknown. Game folder staged.
- Documentation brought in line: `AGENTS.md`, `readme.md`, `docs/desc-curse.md`, runbook, `docs/in-game-test-script.md` (A0 reworded, A4.4, B13-B15), six wiki pages plus index and log, `.planning/codebase/*`; historical notes on four dated documents.
- Resolver tests moved to pre-resolution fixtures in `tests/python/fixtures/`; shipped-data tests assert the promoted state.
Evidence:
- Orchestrator: `git diff --no-index --shortstat` candidate vs root before promotion → 637/637 lines (pets: 341 zoneID + 296 zone_name) and 47/47 (stable masters); candidate counts empty zone_name 45 and 5, `zoneID = 0` 203 and 9; after promotion file hashes equal the candidates; staged game files hash-equal for `Data.lua`, `StableMastersData.lua`, `PetFinder.lua`, `PetFinderView.lua`, `locales/ghp-ptBR.lua`; Lua runner 9/9 PASS; Python `Ran 150 tests`, `FAILED (failures=37, errors=1)`; resolver module `Ran 82 tests`, `OK`; `git status --short Libs/` empty.
- Performers: none of the 26 stable-master area IDs was a uiMapID, so before promotion they pinned nowhere; 15 pet area IDs (25 records) collided with real uiMapIDs; `AGENTS.md` tail from "## Behavioural Guidelines" identical to HEAD; grep for the stale terms clean.
Verification: verified (data, tests, staging); the finder's instance display is unverified in game (script B13-B15)
Discovered:
- [reported, unconfirmed] Three resolved stable masters are doubtful: Beastkeeper Krista, Klystere, Darwishi (script A4.4).
- [reported, unconfirmed] Some scenario names from the Map table read as internal names ("9.1 Battle of Ardenweald", "Warfronts Arathi - Horde"); listed in `scrapper/generated/area-resolution-report.md`.
- [verified] Chromehound was not among the 341 records; it was already on Blackrock Mountain (uiMap 33). The CurseForge comment about it is not explained by this defect.
- [verified] The shipped-data tests hold fixed counts (7,275 / 45 / 203; 401 / 5 / 9) and need new numbers after a data refresh.
Unresolved:
- T23 (Whiptail), T19, T20 (in-game validation) are the owner's.
Deviation: The scope grew by the owner's instruction (instance names, stable masters, wiki and planning pages); wiki edits were made under the owner's "edit the documentation, leave nothing outdated".
Highest task ID reserved: T23
Gate: continue
