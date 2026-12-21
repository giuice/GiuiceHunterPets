# Giuice Hunter Pets

![](https://media.forgecdn.net/attachments/description/null/description_0cd90773-4390-4077-a177-277c9884468a.png)

A pet companion for Hunters: see your own pets with a 3D model viewer, find any wild tameable beast and send the world map straight to it, see tameable beasts on the world map and minimap, and get tooltip info that tells you at a glance whether a beast is tameable.

**Built for WoW Midnight (retail 12.x), with a pet database of 7,275 tameable beasts across more than 190 zones, including the Midnight zones (Eversong Woods, Zul'Aman, Harandar, Voidstorm, Isle of Quel'Danas).**

---

## What's New

- 🆕 **Pet finder**: a new "Pet finder" tab searches every wild tameable beast in the database by name, family or zone, with a classification filter (Rare and Elite by default). Pick a pet and press **Show on map**: the world map opens on its zone and marks every spawn point, even when you are on the other side of the world.
- 🆕 The pet finder shows a **large 3D model** you can rotate by dragging and zoom with the mouse wheel, framed like the one in "My pets".
- 🆕 **One pin per pet** on the world map. Hover it to see that pet's other spawn points.
- 🆕 **Click a pin to set a waypoint** — the game's own map pin and navigation arrow, no other addon needed.
- 🆕 Map pin tooltips now show the **family's diet and abilities**, the number of spawn points, the exotic label, and a 3D model for more pets (the game is asked to load the model even when the database has no model ID for it).
- 🆕 **My pets**: active pets are now part of the list (marked as active), every row shows the pet's **level**, a new **family filter** lets you pick one or more of your families, and the search mode (Name / Family / Level) is remembered.
- 🆕 Beast tooltips show a readable classification ("Rare Elite" instead of "rareelite"), detect exotic families in every client language, and can be **turned off** in the settings.
- 🆕 **Português (Brasil)** and **简体中文** translations, plus a **Database Name Language** setting to show pet, family and zone names in English, Simplified Chinese, Portuguese (Brazil), or Chinese/Portuguese + English (bilingual); Chinese and Portuguese clients default to bilingual names.
- 🆕 Entry in the minimap **addon compartment**.
- 🔧 The "Rare" and "Elite" map filters now also include Rare Elite pets.
- 🔧 **Better pet locations**: 138 pets whose Wowhead entry named an area instead of a map now sit on the right map (some used to show up on an unrelated zone), and 158 pets that live only inside a dungeon, raid or scenario now carry the instance's name in the pet finder.
- 🔧 17 Stable Masters that had no usable map location now appear on the map, for example in the Draenor garrisons, Stormshield and Warspear, Thunder Totem and Exile's Reach.
- 🧹 Removed the unrelated `/petlist` battle-pet window.

### Earlier in 1.1

- 🛡️ Hunter-only loading: on other classes the addon creates no settings, pins, tooltip lines, windows or pet data.
- 🆕 +204 tameable pets with Midnight zone coverage.
- 🆕 Stable Master pins on the world map and minimap, with a dedicated settings toggle.
- 🛡️ More resilient data pipeline — known-good pet locations are preserved when Wowhead has parsing issues.

## Features

### My Pets

See the pets of your hunter in one window.

- Active pets first (marked as active), then your stabled pets, each with portrait, name, family, exotic tag and level
- 3D model viewer with rotation and zoom, abilities, specialization, diet and exotic status
- Search by name, family or level, plus a family filter built from the families you own
- Call-pet slots bar, including the Beast Mastery secondary-pet slot when the game reports it as available

The full stable list comes from the game. When it has not been loaded yet (for example away from a stable master, or inside an instance), the window tells you so and lists your active pets; visiting a stable master loads the rest.

![](https://media.forgecdn.net/attachments/description/null/description_0def4d86-6179-4aeb-914a-067e018f37a7.png)

### Pet Finder

Looking for a specific pet you don't have yet?

- Search all 7,275 wild tameable beasts in the database by name, family or zone
- Filter: All, Rare, Elite, or Rare and Elite (your choice is remembered)
- See family, level, zone, exotic status, diet, abilities and a large 3D model, shown the same way as in "My pets" (drag to rotate, mouse wheel to zoom)
- **Show on map** opens the world map on the pet's zone with that pet's spawn points highlighted; click one to set a waypoint (not available during combat)
- Pets that live only inside a dungeon, raid or scenario show the instance's name (search for it to list them all) and a note that there is no map for them

![Pet finder](https://raw.githubusercontent.com/giuice/GiuiceHunterPets/main/docs/images/pet-finder.webp)

### Map Pins

Tameable beasts of the zone you are in show up as pins on the world map **and** the minimap.

- One pin per pet; hover it to see its other spawn points
- Click a pin to set a waypoint with the game's own navigation arrow
- Tooltip with family, level range, classification, number of spawn points, exotic label, the family's diet and abilities, and a 3D model when available
- Filter pins by classification: **All**, **Rare**, **Elite**, **Rare and Elite**, or **Disabled** (the same filter applies to minimap pet pins)
- Minimap pins show the spawn points near you and follow you as you move

### Stable Master Pins

Stable Masters also appear on the world map and minimap.

- Faction filtering hides opposing-faction Stable Masters
- Neutral Stable Masters are shown to both factions
- A dedicated settings checkbox turns Stable Master pins on or off immediately

![](https://media.forgecdn.net/attachments/description/null/description_d904454c-b934-4a68-9e51-ea73b8ef7072.png)

### Tooltip Enhancement

Hover any beast in the world to see, at a glance:

- Whether the beast is **tameable** (according to the addon's database)
- Exotic beasts marked "Requires Beast Mastery" unless you are Beast Mastery
- Family and a readable classification
- Creature ID for advanced users

You can turn these lines off in the settings.

![](https://media.forgecdn.net/attachments/description/null/description_55668c6b-bfa6-4077-8b74-26f49e5200bd.png)

### Minimap Button and Addon Compartment

A minimap button and an addon compartment entry: left click opens and closes the pet window, right click opens the settings. `/hunterpets` does the same as the left click.

![](https://media.forgecdn.net/attachments/description/1144809/description_24084beb-ec8d-4b6a-81f2-a8a2a94ab97b.png)

### Settings Panel

Native WoW settings panel (Options > AddOns > Giuice Hunter Pets):

- Show Stable Master Pins
- Show Pet Pins on World Map (All / Rare / Elite / Rare and Elite / Disabled)
- Show Pet Pins on Minimap
- Show Pet Info in Beast Tooltips
- Database Name Language (Follow Client / Chinese + English (Bilingual) / Portuguese (Brazil) + English (Bilingual) / English / Chinese (Simplified) / Portuguese (Brazil))

### Languages

English, Português (Brasil) and 简体中文. Pet, family and zone names from the database can be shown in English, Simplified Chinese, Portuguese (Brazil), or Chinese/Portuguese + English (bilingual) through the Database Name Language setting; Simplified Chinese and Portuguese (Brazil) clients default to bilingual names.

---

## Installation Notes

If you're upgrading from an older version and the addon doesn't appear to load:

1. Uninstall the previous version through the CurseForge app, **or** delete the `GiuiceHunterPets` folder from `World of Warcraft/_retail_/Interface/AddOns/`.
2. Reinstall via the CurseForge app, **or** download the zip and extract it directly into the AddOns folder.
3. `/reload` in-game.

The folder structure must be `Interface/AddOns/GiuiceHunterPets/` — extra nested folders will prevent loading.

---

## How the Pet Database Stays Current

The pet location data is generated by a Python pipeline that scrapes Wowhead, validates every record, and falls back to the previously shipped dataset whenever Wowhead returns malformed or incomplete data. This means:

- New zones get covered as soon as Wowhead maps them.
- Known-good locations from prior releases never get lost.
- Pets and Stable Masters whose Wowhead entry names an area instead of a map are matched to the right map with Blizzard's own map tables. Those that live only inside an instance are labelled with the instance's name, and the few that cannot be placed are marked "Unknown location"; neither is pinned on a wrong map.
- Every build writes reports of what changed, and a new dataset is only shipped after review.

Scripts and the SQLite database live at: [github.com/giuice/GiuiceHunterPets/tree/main/scrapper](https://github.com/giuice/GiuiceHunterPets/tree/main/scrapper)

---

## Acknowledgments

- **[Aspect of the Hunter](https://www.curseforge.com/wow/addons/aspect-of-the-hunter)** — inspiration and reference for several features. Big thanks to the author for their contributions to the Hunter community.
- **Wowhead** — primary data source for tameable pet locations.

---

## Known Issues

- Pets that exist only inside dungeons, raids or scenarios are not shown on any map (the addon places no pins inside instances); the pet finder shows the instance's name instead.
- 45 pets and 5 Stable Masters have no known location; the pet finder lists those pets as "Unknown location", and none of them gets a pin.
- Three Stable Masters placed by the new map matching may sit on the wrong map and are still to be checked in game: Beastkeeper Krista (Bastion), Darwishi (Uldum) and Klystere (Spires of Ascension).
- 3D models in map tooltips and in the pet finder depend on what the game client can load; some pets show no model.
- Pet and zone names are in English, also on translated clients.
- Beasts missing from the database show "Tamable: No" in their tooltip.

If you find a bug or want to suggest a feature, please leave a comment here on CurseForge — that's the fastest way to reach me.

---

## Help Wanted

I'd appreciate help getting this addon properly listed in the **CurseForge desktop app** — if you have experience with that process, drop a comment.

WoW addon developers: if you spot improvements in the code, contributions and suggestions are very welcome. The repository is open on [GitHub](https://github.com/giuice/GiuiceHunterPets).

---

## Donations

If this addon makes your Hunter life easier, consider supporting development:

[**Pay me a Donut! 🍩**](https://www.paypal.com/donate/?hosted_button_id=9HWWVZPE8EKLU)
