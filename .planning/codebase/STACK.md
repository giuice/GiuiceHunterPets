<!-- refreshed: 2026-11-10 -->
# Technology Stack

**Analysis Date:** 2026-11-10

## Languages

**Primary:**
- Lua 5.1 (WoW client) - addon runtime: `Settings.lua`, `StablePetList.lua`, `MapPetIndex.lua`, `PetFinder.lua`, `FamilyData.lua`, `StableMastersData.lua`, `StableMasterIndex.lua`, `StableMasterPins.lua`, `GiuiceHunterPetListItemMixin.lua`, `GiuiceWorldMapButton.lua`, `Data.lua`, `PetFinderView.lua`, `GiuiceHunterPets.lua`, `GiuiceTooltipEnhancement.lua`, `locales/*.lua`.
- Python 3 (3.14 on the owner's machine) - offline data pipeline under `scrapper/`.

**Secondary:**
- XML - `GiuiceHunterPets.xml` (templates) and `locales/locales.xml`.
- PowerShell 5.1 / bash - `scripts/run-lua-tests.ps1`, `scripts/stage-addon.ps1`, `scripts/stage-addon.sh`.
- CSV / JSON - Blizzard reference tables and `manifest.json` in `scrapper/reference/blizzard/`; legacy `scrapper/zones.json`, `scrapper/pet_families.json`.
- Markdown - docs, runbooks, generated reports, `wiki/`, `.planning/`.

## Runtime

- **World of Warcraft retail, Midnight (12.x)** only. The `## Interface:` line of `GiuiceHunterPets.toc` holds the exact number (currently a single 12.x value); do not repeat it elsewhere.
- No build step: the client loads the files listed in the TOC.
- Local Lua tests need a Lua 5.1 interpreter (LuaJIT, `winget install DEVCOM.LuaJIT`); `scripts/run-lua-tests.ps1` looks for `luajit`, `lua5.1`, `lua` and the default LuaJIT install path.

## Frameworks and APIs

- WoW AddOn API: frames, events, XML templates and mixins, `ModelScene` / `PlayerModel`, `WowScrollBoxList`, Blizzard Settings API, `TooltipDataProcessor`, `C_StableInfo`, `C_Map`, `C_SuperTrack`, `C_Spell`, `C_SpellBook`, `C_SpecializationInfo`, `C_Secrets`.
- Testing: plain-Lua assertion scripts (`tests/*_test.lua`); Python `unittest` (`tests/python/`).

## Key Dependencies (vendored in `Libs/`)

- LibStub (minor 2), CallbackHandler-1.0 (minor 8), AceLocale-3.0 (minor 6), LibDataBroker-1.1, LibDBIcon-1.0 (minor 56), HereBeDragons-2.0 (minor 33), HereBeDragons-Pins-2.0 (minor 16).
- Only libraries already in `Libs/` may be used; folder structure must match the TOC paths (`important-readme.md`).

## Pipeline Dependencies

- Python standard library (`argparse`, `csv`, `json`, `hashlib`, `re`, `urllib`, `http.client`, `ssl`, `gzip`, `zlib`, `subprocess`, `dataclasses`, `pathlib`).
- Optional: `brotli` (decompression in `scrapper/wowhead_source_v_fast.py`), `agent-browser` CLI (backend of `scrapper/refresh_data.py`).
- Legacy only: Playwright and SQLite in `scrapper/hunterpets.py`.
- No `requirements.txt` or `pyproject.toml`. `package-lock.json` exists with no packages.

## Configuration

- `GiuiceHunterPets.toc`: interface number, title, version, `## Notes` / `## Notes-ptBR`, `## SavedVariables: GHP_SavedVars`, `## IconTexture`, load order.
- `GHP_SavedVars` defaults in `Settings.lua`: `worldMapPins` (1), `stableMasterPins` (true), `tooltips` (true), `minimapPins` (true), `position`, `minimap` ({ hide = false }), `searchMode` ("name"), `finderClass` ("rareelite").
- `.vscode/settings.json`: Lua language server settings (known WoW globals and a `Lua.workspace.library` path for WoW API annotations).
- `.gitignore`: `scrapper/generated/cache/`, `scrapper/generated/refresh-manifest.json`, `.worktrees/` and two Blizzard UI reference docs.
- No lint, formatter or CI configuration.

## Platform Requirements

**Development:** Windows with PowerShell 5.1 (default staging target `E:\Games\World of Warcraft\_retail_\Interface\AddOns\GiuiceHunterPets`) or Linux with bash and rsync (`scripts/stage-addon.sh`, default target the owner's Linux AddOns path).

**Production:** the addon folder `Interface/AddOns/GiuiceHunterPets/` with the TOC, root Lua/XML files, `locales/`, `icons/`, `Libs/` and `huntericon.blp`. Runtime features run only for Hunter characters.

---

*Stack analysis: 2026-11-10*
