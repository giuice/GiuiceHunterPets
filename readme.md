# GiuiceHunterPets

## Overview

GiuiceHunterPets is a World of Warcraft addon for hunters (retail, Midnight 12.x). It shows your own pets in a window with a 3D model viewer, includes a pet finder for wild tameable beasts, places tameable-pet and stable master pins on the world map and minimap, and adds tameability information to beast tooltips.

The addon only runs on Hunter characters. On other classes it stays listed in the AddOns list but creates no window, settings, pins or tooltip lines.

## Features

### My pets (stable window)

- Lists your active pets first, marked as active, followed by your stabled pets; each row shows portrait, name, family (with the exotic tag) and level.
- Search box with a search mode of Name, Family or Level; the chosen mode is remembered across sessions.
- Family filter: pick one or more of the families among your pets (the selection lasts for the session).
- Detail panel with a rotatable, zoomable 3D model, abilities, family, specialization, diet and exotic status, plus the call-pet slots bar (the secondary-pet slot appears when the game reports it as available, for example with Animal Companion).
- The stable list comes from the game's `C_StableInfo` API. If the game has not loaded your stable data (it may be unavailable away from a stable master or inside an instance), the window says so and lists your active pets only. Visiting a stable master loads the data and the window refreshes.

### Pet finder

- A second tab in the same window lists every wild tameable beast in the addon's database, whether you own one or not.
- Search by name, family or zone; filter by classification (All, Rare, Elite, Rare and Elite; default Rare and Elite, remembered).
- Selecting a pet shows family, classification, level, zone, exotic status, diet, abilities and a 3D model when the game client can load one; drag the model with the left mouse button to rotate it and use the mouse wheel to zoom.
- Database names (pet, family and zone names) can be shown in English, Simplified Chinese, Portuguese (Brazil), or Chinese/Portuguese + English (bilingual) with the **Database Name Language** setting; the default follows the client (bilingual on Simplified Chinese and Portuguese clients, English elsewhere), and the search matches both English and localized names.
- "Show on map" opens the world map on the pet's zone and highlights each of its spawn points, even when you are in another zone (the window closes to make room for the map). Click a marked spawn point to set a waypoint. The markers disappear when the map closes or shows another map. The map is not opened during combat.
- Pets that live only inside a dungeon, raid or scenario show the instance's name as their zone (searching that name lists them) and "Inside an instance - no map" instead of the button, because the addon has no map for them. Pets whose location is not known show "Unknown location" instead.

### Map pins

- World map: one pin per tameable pet in the zone you are in (not on continent maps). Hovering a pin shows the pet's other spawn points and a tooltip with family, level range, classification, number of spawn points, exotic status, the family's diet and abilities, and a 3D model when available.
- Click a pet pin to set the game's own map waypoint there, tracked by the navigation arrow (no other addon needed).
- Minimap: pins for the pet spawn points near you.
- Stable master pins on the world map and minimap for the zone you are in, filtered by your faction (neutral ones are shown to both factions).
- No pins are placed inside dungeons, raids or other instances.

### Beast tooltips

Mouse over a beast to see the family, a readable classification (for example "Rare Elite"), whether it is tameable according to the addon's database (exotic beasts show "Requires Beast Mastery" unless you are Beast Mastery) and its creature ID. A setting turns these lines off. A beast that is missing from the database shows "Tamable: No".

### Language

English, Portuguese (Brazil) and Simplified Chinese. Other clients use English. Pet, family and zone names that come from the addon's database can be shown in English, Simplified Chinese, Portuguese (Brazil), or Chinese/Portuguese + English (bilingual), chosen by the **Database Name Language** setting. The default follows the client: bilingual on Simplified Chinese and Portuguese (Brazil) clients, English elsewhere.

## Usage

- `/hunterpets` toggles the main window.
- Minimap button and addon compartment entry ("GiuiceHunterPets"): left click toggles the main window, right click opens the settings.
- Settings (Options > AddOns > Giuice Hunter Pets):
  - Show Stable Master Pins.
  - Show Pet Pins on World Map: All, Rare, Elite, Rare and Elite, or Disabled. Rare and Elite each include Rare Elite pets. This filter also applies to minimap pet pins, and Disabled hides them too.
  - Show Pet Pins on Minimap.
  - Show Pet Info in Beast Tooltips.
  - Database Name Language: Follow Client (bilingual on zhCN and ptBR clients), Chinese + English (Bilingual), Portuguese (Brazil) + English (Bilingual), English, Chinese (Simplified), or Portuguese (Brazil).

## Installation

1. Download the addon files.
2. Extract them so the folder is `World of Warcraft/_retail_/Interface/AddOns/GiuiceHunterPets/` (no extra nested folder).
3. Restart World of Warcraft or `/reload`.

## Development

- No build step: the client loads the Lua and XML files listed in `GiuiceHunterPets.toc`.
- Copy only the runtime files into the game and `/reload`:
  - Windows: `powershell -ExecutionPolicy Bypass -File scripts\stage-addon.ps1 [-AddOnsDir <AddOns folder>]`
  - Linux/macOS: `scripts/stage-addon.sh [AddOns folder]` (needs bash and rsync)
- Lua unit tests (need a Lua 5.1 interpreter, for example LuaJIT: `winget install DEVCOM.LuaJIT`): `powershell -ExecutionPolicy Bypass -File scripts\run-lua-tests.ps1`, or run a single file from the repository root, e.g. `luajit tests/pet_finder_test.lua`.
- Python tests for the data pipeline: `python -m unittest discover -s tests/python -p "test_*.py"` (known failures: `test_refresh_data_cache.py`; see `AGENTS.md`).
- In-game checks: `docs/in-game-test-script.md`.
- The pet data (`Data.lua`) and stable master data (`StableMastersData.lua`) are generated by the Python pipeline in `scrapper/`; Wowhead area IDs are mapped to game maps with Blizzard's map tables (`scrapper/area_map_resolver.py`). See `docs/research/data-refresh-runbook.md` (Portuguese).
- Guidance for coding agents and an architecture overview: `AGENTS.md`.

## Files

- `GiuiceHunterPets.toc`: load order and metadata.
- `GiuiceHunterPets.lua`: main window, minimap button, addon compartment entry, `/hunterpets`, stable view and detail panel.
- `GiuiceHunterPets.xml`, `GiuiceHunterPetListItemMixin.lua`: list row, active-pet slot and finder row templates.
- `StablePetList.lua`: stable list helpers (state, search, family filter, active/stabled merge).
- `PetFinder.lua`, `PetFinderView.lua`: pet finder search logic and tab.
- `GiuiceWorldMapButton.lua`, `MapPetIndex.lua`: pet pins, pin tooltip, waypoints, "Show on map".
- `StableMastersData.lua`, `StableMasterIndex.lua`, `StableMasterPins.lua`: stable master pins.
- `LocalizedNames.lua`, `LocalizedNamesData.lua`: database name language selection and generated zhCN names for pets, families, zones and instances.
- `GiuiceTooltipEnhancement.lua`: beast tooltip lines.
- `Settings.lua`: saved-variable defaults and the settings panel.
- `Data.lua`: wild tameable pet records. `FamilyData.lua`: pet family diet, abilities and exotic flag.
- `locales/`: English, Portuguese (Brazil), Simplified Chinese and an empty Spanish table.
- `Libs/`: vendored libraries.

## Acknowledgments

- **Aspect of the Hunter Addon**: Some data and functionalities are inspired by the [Aspect of the Hunter](https://www.curseforge.com/wow/addons/aspect-of-the-hunter) addon. Special thanks for their valuable contributions to the community.

## Donations

If you find this addon helpful, consider supporting its development:

[![Pay me a Donut!](https://img.shields.io/badge/PayPal-Donate-yellow.svg)](https://www.paypal.com/donate/?hosted_button_id=9HWWVZPE8EKLU)


## Dependencies

Vendored in `Libs/`, nothing to install separately: LibStub, CallbackHandler-1.0, AceLocale-3.0, LibDataBroker-1.1, LibDBIcon-1.0, HereBeDragons-2.0 (with HereBeDragons-Pins-2.0).


## License

This project is licensed under the MIT License.

## Author

Giuliano Lemes @giuice@gmail.com

## Notes

[GitHub](https://github.com/giuice/GiuiceHunterPets)
