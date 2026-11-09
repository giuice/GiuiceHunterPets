# AGENTS.md

Guidance for coding agents (Codex, Claude Code, and others) working in this repository. `CLAUDE.md` only imports this file.

**User-facing conversation may be Portuguese; repository documentation and planning artifacts must be written in English.**

## Project Overview

GiuiceHunterPets is a World of Warcraft addon for hunters. It:

- lists stabled pets in a custom window with search, a 3D model detail panel and the active call-pet slots;
- adds tameability information to beast unit tooltips;
- shows tameable-pet pins and stable master pins on the world map and minimap.

Target: **WoW Midnight retail (12.x)** only. Check the `## Interface:` line in `GiuiceHunterPets.toc` for the exact interface numbers; do not hard-code them elsewhere.

The addon is plain Lua 5.1 + XML loaded directly by the client, with no build step. A separate Python pipeline under `scrapper/` regenerates the static data files.

## Repository Layout

| Path | Purpose |
|---|---|
| `GiuiceHunterPets.toc` | Load order, interface numbers, `## SavedVariables: GHP_SavedVars` |
| `*.lua`, `GiuiceHunterPets.xml` (root) | Addon runtime (see Architecture) |
| `Data.lua`, `StableMastersData.lua` | Generated data tables. Never reformat them; edit records surgically or regenerate |
| `Libs/` | Vendored libraries: LibStub, CallbackHandler, AceLocale, LibDataBroker, LibDBIcon, HereBeDragons (+Pins) |
| `locales/` | AceLocale tables (`enUS`, `ptBR`, `esES`) loaded via `locales/locales.xml` |
| `icons/` | Pet family icons (`icons/PetIcons/32x32/<FamilyName>.blp`, `icons/petFamilies/`) |
| `scrapper/` | Python data-refresh pipeline (Wowhead to Lua); output and reports in `scrapper/generated/` |
| `tests/*_test.lua` | Plain-Lua unit tests for the pure helper modules |
| `tests/python/` | `unittest` suite for the pipeline |
| `scripts/stage-addon.sh` | Syncs only runtime files into a WoW `AddOns` folder or a staging folder |
| `docs/` | Research, runbooks, plans and specs (`docs/research/data-refresh-runbook.md` is the pipeline runbook, in Portuguese) |
| `.planning/` | GSD planning artifacts; `.planning/codebase/*.md` is a codebase map dated 2026-04-29, partly outdated, so verify against code |
| `wiki/` | CodeWiki knowledge base (see the CodeWiki section) |
| `important-readme.md` | Safe procedure for updating vendored libraries |
| `SavedVars.lua`, `Data.lua.bak`, `GiuiceHunterPets.zip`, `scrapper/Data.lua`, `docs/outdated.tar.gz` | Leftovers, not loaded by the TOC |

## Architecture

### Load order

`GiuiceHunterPets.toc` defines the exact load order; a file not listed there is never loaded. Current order:

1. Libraries (`Libs/...`)
2. `locales\locales.xml`
3. `Settings.lua` (saved-variable defaults and the Settings panel)
4. Templates and helpers: `GiuiceHunterPets.xml`, `StablePetList.lua`, `MapPetIndex.lua`, `StableMastersData.lua`, `StableMasterIndex.lua`, `StableMasterPins.lua`, `GiuiceHunterPetListItemMixin.lua`, `GiuiceWorldMapButton.lua`
5. Core: `Localization.lua`, `Data.lua`, `GiuiceHunterPets.lua`, `GiuiceBattlePets.lua`, `GiuiceTooltipEnhancement.lua`

`Data.lua` loads after `GiuiceWorldMapButton.lua`, so map code must read `GHP.pet_by_zones` lazily (it does, through `EnsurePetIndexes`).

### Namespace, class guard, saved variables

- Files receive the addon table with `local addonName, GHP = ...`. `MapPetIndex.lua`, `StableMasterIndex.lua` and `StableMasterPins.lua` also expose it as the global `GHP`; the plain-Lua tests rely on `_G.GHP`.
- Nearly every file returns early unless the player is a Hunter: `select(3, UnitClass("player")) ~= 3`. Code paths are unreachable on other classes.
- `GHP_SavedVars` defaults live in `Settings.lua` (`SavedVars.lua` is a duplicate that is not loaded). Keys: `worldMapPins`, `minimapPins`, `stableMasterPins`, `position`, `minimap` (LibDBIcon state), `tooltips` (currently unused). The client restores saved variables after the addon files run, before `ADDON_LOADED`; tables saved by older versions can lack newer keys, so `Settings.lua` re-applies the defaults on `ADDON_LOADED` and getters must still handle `nil`.

### Settings (`Settings.lua`)

A vertical-layout category "Giuice Hunter Pets" built with `Settings.RegisterProxySetting`:

- **Show Stable Master Pins** (checkbox) calls `GHP.OnStableMasterPinsSettingChanged`.
- **Show Pet Pins on World Map** (dropdown): `1` All, `2` Rare, `3` Elite, `5` Rare and Elite, `4` Disabled. Calls `GHP.OnWorldMapPinsSettingChanged`. Filtering lives in `GHP.GetPetsForMap` (`MapPetIndex.lua`); "Rare and Elite" also includes `Rare Elite`.
- **Show Pet Pins on Minimap** (checkbox) calls `GHP.OnMinimapPinsSettingChanged`.

`GHP.category_id` is used by the minimap button to open this panel.

### Stable viewer

- `GiuiceHunterPets.lua`: on `ADDON_LOADED` creates the main window (`GiuiceHunterPetsFrame`), the LibDataBroker launcher + LibDBIcon minimap button (left click toggles the window, right click opens settings) and `/hunterpets`. Entry points: `GHP.utils.UpdatePetList(frame, searchText)` (list from `C_StableInfo.GetStabledPetList()`, refreshed on `PET_STABLE_SHOW`/`PET_STABLE_UPDATE`) and `GHP.utils.ShowPetDetails(detailPanel, petInfo)` (`ModelScene` with abilities, family, specialization, diet, exotic flag).
- `StablePetList.lua`: pure, testable helpers on `GHP.utils`: list state (`loaded` / `empty` / `unloaded`; stable data may be unavailable away from a stable master or inside instances), search filtering by name/family/level, active-slot indexing, ability merging.
- `GiuiceHunterPets.xml` + `GiuiceHunterPetListItemMixin.lua`: list row template (`GiuiceHunterPetListItemTemplate`), active pet button, and `GiuiceHunterActivePetListTemplate` (the 5 call-pet slots, unlocked by the matching Call Pet spell being in the spellbook, plus the secondary-pet slot shown only when `C_StableInfo.IsBonusPetSlotAvailable()` is true, as Blizzard's 12.x stable UI does).

### Map pins

Both pin systems use HereBeDragons (`HereBeDragons-2.0`, `HereBeDragons-Pins-2.0`), place pins for the player's current zone (`GHP.GetPlayerPinMapID` in `MapPetIndex.lua`, which returns nil inside instances and walks up from caves and buildings to the zone), take pin frames from pools, and refresh on zone-change events plus `WorldMapFrame` / `Minimap` show hooks. Pet minimap pins are limited to those near the player and re-centred by a ticker as the player moves.

- **Pet pins**: `GiuiceWorldMapButton.lua` renders world-map and minimap pins and the pin tooltip (embedded `ModelScene` named `GHPTooltipModel`). `MapPetIndex.lua` holds the pure logic: `GHP.BuildMapPetIndex` (by `zoneID`), `GHP.GetPetsForMap` (setting filter) and `GHP.BuildTameableCreatureIndex` (set of `NpcId`).
- **Stable master pins**: `StableMastersData.lua` (`GHP.stable_masters`, generated), `StableMasterIndex.lua` (index by `zoneID`) and `StableMasterPins.lua` (separate HBD pin keys, faction filter where `Neutral` is visible to both factions, entry point `GHP.OnStableMasterPinsSettingChanged`).

### Tooltip enhancement (`GiuiceTooltipEnhancement.lua`)

On `PLAYER_LOGIN` it registers `TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Unit, ...)`. For beasts it appends family, classification, "Tamable" (the NPC ID is in `GHP.pet_by_zones`; exotic families from `Localization.lua` show "Requires Beast Mastery" unless the player is in spec 1) and the creature ID parsed from the GUID.

### Data

- `Data.lua` defines only `GHP.pet_by_zones`, about 7.3k generated records: `zone_name`, `zoneID` (a uiMapID), `name`, `minlevel`, `maxlevel`, `class` (`Normal`, `Rare`, `Elite`, `Rare Elite`), `family = { id, name }`, `displayId` (0 for most records), `NpcId`, `coords = { { x, y }, ... }` in 0-100 map units.
- Known data issue: records with an empty `zone_name` carry a Wowhead area ID in `zoneID` instead of a uiMapID, so their pins land on the wrong map or none.
- `GHP.FAMILY_DATA` is referenced by the pet-pin tooltip but is not defined anywhere, so the diet/abilities part of that tooltip never renders. There is no `specSkills` or `specColors` table.
- `Localization.lua` builds `GHP.exoticFamilies` (English plus client-locale names). The AceLocale tables in `locales/` hold per-pet notes that no addon code reads yet.
- `GiuiceBattlePets.lua` is a separate `/petlist` window listing owned battle pets (`C_PetJournal`), unrelated to the stable.

## Workflow and Testing

- **No build step.** Sync the runtime files into the client and `/reload`: `scripts/stage-addon.sh [AddOns-dir]` rsyncs only the TOC, root `*.lua`/`*.xml`, `locales/`, `icons/`, `Libs/` and the icon (default target is the owner's Linux retail AddOns path); `scripts/stage-addon.sh --stage [dir]` builds a clean copy for packaging. Requires bash and rsync.
  On Windows (PowerShell 5.1): `powershell -ExecutionPolicy Bypass -File scripts\stage-addon.ps1 [-AddOnsDir <AddOns-dir>]` mirrors the same runtime set (root files taken from the TOC, no `*.psd`) into `E:\Games\World of Warcraft\_retail_\Interface\AddOns\GiuiceHunterPets` by default, removing stale files.
- **In-game testing is manual, on a Hunter.** Watch for Lua errors (error frame or BugSack). The addon must work on a low-level hunter with no specialization and no talents (code that reads specialization or talent state must handle having none), as well as on Beast Mastery with Animal Companion. Also check inside an instance.
- **Lua unit tests** (pure helpers, no WoW API): run from the repo root with a Lua 5.1 interpreter, e.g. `lua tests/map_pet_index_test.lua`. Files: `map_pet_index_test.lua`, `stable_list_state_test.lua`, `stable_master_index_test.lua`, `stable_master_pins_settings_test.lua`.
- **Python tests**: `python -m unittest discover -s tests/python -p "test_*.py"`. As of 2026-11-09 `test_refresh_data_cache.py` fails (37 failures, 1 error; its expectations lag behind `scrapper/refresh_data.py`); the other four modules pass.
- **Data refresh**: `python -m scrapper.refresh_data_v_fast` (default, urllib) or `python -m scrapper.refresh_data` (agent-browser backend) with subcommands `collect-pets`, `build-pets --from-cache`, `collect-stable-masters`, `build-stable-masters --from-cache`. Collection is resumable and cached in `scrapper/generated/cache/` (git-ignored). Builds use the shipped `Data.lua` as the fallback baseline, write candidates and reports to `scrapper/generated/`, and are promoted to the repo root by hand after review. Follow `docs/research/data-refresh-runbook.md`.
- **Editor**: `.vscode/settings.json` points `Lua.workspace.library` at the Ketho wow-api extension annotations.

## Midnight Constraints

- **Secret values.** Since 12.0, inside instances creature identity is returned as "secret values": `UnitGUID`, `UnitName`, `UnitCreatureType`, `UnitCreatureFamily` and similar are tagged `SecretWhenUnitIdentityRestricted` on warcraft.wiki.gg. In addon code, comparing a secret, doing arithmetic on it, indexing a table with it, or passing it to `tonumber`/`strsplit` raises a Lua error. Test with `issecretvalue(v)` and bail out.
- **Instances.** Map pin and tooltip code must do nothing inside instances.
- **Frames are never garbage collected.** Pins, list rows and detail widgets must be pooled and reused, never re-created on every refresh.
- **API reference**: warcraft.wiki.gg, the per-function pages and the "Patch 12.x/API changes" pages. Do not rely on memory of older API.

## Other Constraints

- **Libraries**: follow `important-readme.md`. Folder structure inside `Libs/` must match the TOC paths exactly; do not add nested duplicate libraries.
- **Generated data**: `Data.lua` is about 87k lines. Search it, never read it whole, never reformat it. Prefer fixing data through the pipeline; hand edits must touch only the affected record.
- **Icons**: pet pins use `icons/PetIcons/32x32/<FamilyName>.blp` and fall back to `Interface\Icons\Ability_Hunter_Pet_<FamilyName>` when the texture is missing.

## Behavioural Guidelines

These guidelines bias toward caution over speed. For trivial tasks, use judgment.

### 1. Think Before Coding

**Don't assume. Don't hide confusion. Surface tradeoffs.**

Before implementing:
- State your assumptions explicitly. If uncertain, ask.
- If multiple interpretations exist, present them - don't pick silently.
- If a simpler approach exists, say so. Push back when warranted.
- If something is unclear, stop. Name what's confusing. Ask.

### 2. Simplicity First

**Minimum code that solves the problem. Nothing speculative.**

- No features beyond what was asked.
- No abstractions for single-use code.
- No "flexibility" or "configurability" that wasn't requested.
- No error handling for impossible scenarios.
- If you write 200 lines and it could be 50, rewrite it.

Ask yourself: "Would a senior engineer say this is overcomplicated?" If yes, simplify.

### 3. Surgical Changes

**Touch only what you must. Clean up only your own mess.**

When editing existing code:
- Don't "improve" adjacent code, comments, or formatting.
- Don't refactor things that aren't broken.
- Match existing style, even if you'd do it differently.
- If you notice unrelated dead code, mention it - don't delete it.

When your changes create orphans:
- Remove imports/variables/functions that YOUR changes made unused.
- Don't remove pre-existing dead code unless asked.

The test: Every changed line should trace directly to the user's request.

### 4. Goal-Driven Execution

**Define success criteria. Loop until verified.**

Transform tasks into verifiable goals:
- "Add validation" → "Write tests for invalid inputs, then make them pass"
- "Fix the bug" → "Write a test that reproduces it, then make it pass"
- "Refactor X" → "Ensure tests pass before and after"

For multi-step tasks, state a brief plan:
```
1. [Step] → verify: [check]
2. [Step] → verify: [check]
3. [Step] → verify: [check]
```

Strong success criteria let you loop independently. Weak criteria ("make it work") require constant clarification.

<!-- codewiki:start -->
## CodeWiki

Codex uses the shared `.agents/skills/codewiki-<name>/SKILL.md` tree for CodeWiki skills, plus Codex-owned hooks and agents under `.codex/`.

CodeWiki is not query-time RAG. It maintains a persistent, human-reviewed markdown wiki that compounds project knowledge across sessions. Use it as durable project memory: read/query the wiki before answering questions that depend on project history, and keep the wiki current when sources or substantial code changes add durable knowledge.

### Operating Flow

- At session start for wiki work: read `.codewiki/config.yml`, `wiki/SCHEMA.md`, `wiki/index.md`, and recent `wiki/log.md` before ingest/query/lint/absorb.
- New external source in `wiki/raw/` or user asks to process docs: use `codewiki-ingest`. Raw sources are immutable; wiki edits are proposed for review.
- User asks how the project works, why a decision was made, or where knowledge lives: use `codewiki-query` and cite wiki pages rather than inventing answers.
- User asks what to do next, resumes a session, starts a feature, or needs routing across CodeWiki workflows: use `codewiki-flow` to choose the next focused skill.
- New feature or larger change: use `codewiki-prd`, then `codewiki-tasks`, then `codewiki-process` to work one task at a time inside the generated phases.
- After a substantial coding session: run `codewiki-absorb` deliberately to capture durable lessons, entities, decisions, and issues from recent changes.
- Periodically or when drift is suspected: run `codewiki-lint` and `codewiki-breakdown` to find contradictions, stale claims, orphan pages, and missing high-signal pages.
- When setting up or auditing Obsidian usage: use `codewiki-obsidian` to keep vault structure, attachments, wikilinks, Dataview-ready frontmatter, and graph navigation compatible with CodeWiki.
- When `.codewiki/state/pending-absorb.jsonl` exists, treat it as a pending follow-up signal: invoke `codewiki-wiki-updater` for durable wiki-relevant changes, or explicitly defer the same work to `codewiki-absorb` at the next completed phase or explicit user request.
- After `codewiki-wiki-updater` proposes a non-trivial wiki change, invoke `codewiki-verifier` for read-only contradiction, reference, frontmatter, index, log, and backlink review before applying approved wiki edits.
- Hooks provide optional context and persistent change signals; they do not replace deliberate ingest/query/absorb/lint work or human approval of wiki writes.

### Schema Discipline

- Treat `wiki/SCHEMA.md` as the routing contract for page types, frontmatter, tag taxonomy, page thresholds, archive policy, index metadata, and log format.
- Raw markdown sources should preserve provenance fields such as `source_url`, `ingested`, and `sha256`; use `codewiki-ingest`/`codewiki-lint` to detect unchanged sources or source drift.
- Wiki pages should make uncertainty visible with `confidence`, `contested`, `contradictions`, and `sources` frontmatter instead of presenting weak claims as settled facts.
- New tags must be added to the schema taxonomy before use. Do not create pages for passing mentions; prefer updating existing pages unless the schema thresholds justify a new page.
- Substantial query answers can be proposed as durable pages under `wiki/queries/` or `wiki/comparisons/`; trivial lookups should stay in chat.
- Use the verifier agent for read-only review of proposed wiki changes that touch frontmatter, tags, confidence, contradictions, archive moves, index/log updates, or backlinks.

### Skills

- `codewiki-ingest`, `codewiki-query`, `codewiki-lint`
- `codewiki-absorb`, `codewiki-breakdown`, `codewiki-obsidian`
- `codewiki-prd`, `codewiki-tasks`, `codewiki-process`, `codewiki-flow`

### Approval Boundary

- Treat `wiki/` as human-reviewed knowledge.
- Propose wiki edits first and wait for approval before writing them.
- Use the verifier agent as a read-only check when a wiki change needs contradiction, reference, or index review.

### Codex Hooks

- `.codex/config.toml` enables `[features] codex_hooks = true`
- `.codex/hooks.json` wires `UserPromptSubmit`, `PostToolUse`, and loop-safe `Stop`
- `UserPromptSubmit` may load short prompt-level wiki context from `.codewiki/hooks/pre-wiki-context.sh` when the prompt is wiki-relevant
- Prompt context is filtered by explicit CodeWiki/wiki workflow terms and deduped per emitted context fingerprint under `.codewiki/state/`
- `PreToolUse` is not wired by default; `.codex/hooks/pre-tool-use.sh` remains packaged for future opt-in blocking guardrails
- `PostToolUse` records deduped pending absorb state through `.codewiki/hooks/post-verify.sh`; visible hook context is debug-only
- `Stop` wraps `.codewiki/hooks/session-end.sh` without blocking by default, records deduped lifecycle state, and respects `stop_hook_active` to avoid continuation loops
- `CODEWIKI_HOOK_DEBUG=1` writes hook diagnostics to state logs; `CODEWIKI_HOOK_CONTEXT_BYPASS=1` bypasses prompt-context dedupe only for diagnostics

### Important Paths

- Hooks: `.codex/hooks.json`, `.codex/config.toml`
- Agents: `.codex/agents/`
- Wiki: `wiki/`
- Schema: `wiki/SCHEMA.md`
- Raw sources: `wiki/raw/`
- PRD/task workflow: `.codewiki/tasks/`
- Config: `.codewiki/config.yml`
- Pending absorb state: `.codewiki/state/pending-absorb.jsonl`
- Backlinks index: `wiki/_backlinks.json`
<!-- codewiki:end -->

@RTK.md
