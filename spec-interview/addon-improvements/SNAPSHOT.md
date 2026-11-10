# SNAPSHOT: addon-improvements
Updated after: TRACK.md "T22 — Owner's decision on the wrong-map bound applied and the data promoted" (plan version 4)

## Deliverables
- `scripts/run-lua-tests.ps1` — 5/5 test files pass — accepted
- Locale tables `locales/ghp-enUS.lua`, `locales/ghp-ptBR.lua` + parity test — in review (owner checks ptBR wording in game, T19)
- Rare/Elite pin filters include Rare Elite (MapPetIndex.lua) — accepted, in-game check pending (T19)
- One world-map pin per pet with hover spawn markers (`GiuiceWorldMapButton.lua`, `GHP.BuildMapPinEntries`) — accepted, in-game check pending (T19)
- Pin click sets a native waypoint (`GHP.SetPetWaypoint`) — accepted, in-game check pending (T19)
- Pin tooltip with family diet, abilities, localised class (`FamilyData.lua`) — accepted, in-game check pending (T19)
- Pin tooltip model by NPC ID (`PlayerModel:SetCreature`, defensive) — accepted as code, rendering unproven until T19
- Unit tooltip: localised classification, exotic by family ID, on/off setting — accepted, in-game check pending (T19)
- `Localization.lua` deleted; `FamilyData.lua` has Clefthoof exotic and a Whiptail entry — accepted
- Stable window: active pets in list, level, family filter, saved search mode; addon compartment entry — accepted, in-game check pending (T19)
- `/petlist`, family-popup code and `SavedVars.lua` removed — accepted
- Area resolver, reference tables, candidate `scrapper/generated/Data.area-resolved.candidate.lua` (138 resolved, 203 unresolved, 158 of those instance-only) — in review, waiting for the owner's decision and promotion (T22)
- Pet finder tab, list, search, filter, detail (`PetFinder.lua`, `PetFinderView.lua`) — accepted as code, in-game check pending (T20)
- Finder "Show on map" (`GHP.ShowPetOnMap`, finder pins) — accepted as code, in-game check pending (T20)
- `AGENTS.md`, `readme.md`, `docs/desc-curse.md`, runbook updated; `docs/in-game-test-script.md` written — accepted

## Open lineages
- Root T15: attempt 3/3 pending (T22, owner decision), last task T21 (partial), blocker reference none

## Constraints and decisions affecting remaining work
- Lua tests run through `scripts\run-lua-tests.ps1` on LuaJIT 2.1 — affects every task with a Lua test — source TRACK.md T1
- New strings go in both locale files, namespace "GiuiceHunterPets"; tests of files reading `L` stub AceLocale — affects T4-T17 — source TRACK.md T2
- Nothing is committed; the owner commits and publishes — affects all tasks — source SPEC section 10

- `GHP.BuildMapPinEntries` and pin fields `mapID`, `pinEntry` are the base for click and finder pins; finder pins must be removed through the HereBeDragons registry — affects T5, T17 — source TRACK.md T4
- LuaJIT cannot load `Data.lua`; tests use fixtures or text scans — affects T6, T16 — source TRACK.md T4

- `scrapper/hunterpets.py` can regenerate the family table and undo the Clefthoof/Whiptail fixes; AGENTS.md is stale about `Localization.lua` and `FAMILY_DATA` — affects T18 — source TRACK.md T9

- `wiki/` and `.planning/` still describe removed files; wiki edits need owner approval — affects T18 — source TRACK.md T14

- Unresolvable records are `zoneID = 0` with empty `zone_name`; the Lua side treats that as no map — affects T16, T17 — source TRACK.md T15
- Runbook and AGENTS.md need the resolver commands and the changed zoneID-0 rule — affects T18 — source TRACK.md T15

- `GHP.ShowPetOnMap(record)` is the hook the finder button calls; `GHP.PetHasKnownMap` decides its visibility — affects T17 — source TRACK.md T16

## Unresolved
- T22 done: `Data.lua` and `StableMastersData.lua` promoted (pets 138 map / 158 instance-named / 45 unknown; stable masters 17 / 4 / 5); earlier lines in this file about 203 unresolved records or an unpromoted candidate are superseded — source TRACK.md T22
- Three doubtful stable masters and internal-looking scenario names await the owner's review — source TRACK.md T22
- AC-018 cannot hold for Whiptail in game: no Whiptail record in `Data.lua`; owner decides (T23) — affects AC-018 — source TRACK.md T18
- Stale `wiki/` and `.planning/` pages listed for the owner; wiki edits need approval — source TRACK.md T18
- Remaining work is the owner's: decisions T22, T23 and in-game validation T19, T20 — source PLAN.md
- Finder not run in game (tabs, scrolling, frame count, model framing) — affects AC-002, AC-003, AC-006 — source TRACK.md T16
- AC-022 bound not met: 203 empty zone names vs 128; 158 are instance-only, so the bound needs the owner's decision — affects AC-022, T20 — source TRACK.md T21
- Orphan and map-level resolutions (118) not coordinate-checked; spot-check in game — affects AC-022 — source TRACK.md T21
- 26 stable-master records have the same area-ID problem; outside this cycle — source TRACK.md T15
- Compartment entry reads "GiuiceHunterPets", AC-021 words it "Giuice Hunter Pets": owner decides at T19 — affects AC-021 — source TRACK.md T13
- Stable window changes not observed in game — affects AC-013 to AC-016 — source TRACK.md T11, T12
- Unit tooltip changes and the settings checkbox not observed in game — affects AC-017, AC-018, AC-019, AC-026 — source TRACK.md T8-T10
- Pin tooltip layout and spell names not observed in game — affects AC-011 — source TRACK.md T6
- Waypoint click not observed in game; Blizzard waypoint pin may cover the pet pin — affects AC-007 — source TRACK.md T5
- Hover markers not observed in game — affects AC-009 — source TRACK.md T4
- ptBR wording and layout not checked in game — affects AC-020 — source TRACK.md T2
- Whether the client renders a model from an NPC ID (unseen NPCs, file-ID check, camera framing) — affects AC-012 — source TRACK.md T7

## Coverage pointers
- FR-021, AC-024, AC-027 — TRACK.md T18
- FR-003 (AC-004, AC-005 code and decision test) — TRACK.md T17
- FR-001, FR-002, FR-004, AC-001, AC-003, AC-028 (automated); AC-002, AC-006 code — TRACK.md T16
- FR-020, AC-023 — TRACK.md T14
- FR-010 to FR-013, AC-013 to AC-016 (automated parts); FR-018 (AC-021 code) — TRACK.md T11, T12, T13
- FR-014, AC-017; FR-015, AC-018; FR-016, AC-019, AC-026 (automated parts) — TRACK.md T8, T9, T10
- FR-009 (AC-012 code path) — TRACK.md T7
- FR-008 (AC-011 lookup and code path) — TRACK.md T6
- FR-005 (AC-007 code path) — TRACK.md T5
- FR-006, AC-008 (AC-009 code path) — TRACK.md T4
- FR-017, AC-020 (automated part) — TRACK.md T2
- FR-007, AC-010 — TRACK.md T3 (test infrastructure: T1)
