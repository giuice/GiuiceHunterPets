# In-game test script

Manual checklist for the owner, run in the retail game client. It covers every acceptance criterion marked "in game" in `spec-interview/addon-improvements/SPEC.md` section 14, plus in-game checks of the area-resolved pet and stable master data promoted on 2026-11-10 (FR-019, whose AC-022 is automated only). None of these steps has been run yet.

Sync the addon into the client, then reload the UI in game:

```
powershell -ExecutionPolicy Bypass -File scripts\stage-addon.ps1
```

```
/reload
```

**Exception:** do step A0 with the game closed, before the first login with the new version. The AddOns folder already holds the new version, so 1.1 can no longer be run; A0 records what 1.1 last saved instead.

## Before you start

- **Lua errors.** Type `/console scriptErrors 1` once (Blizzard's error frame then pops up on any Lua error), or enable BugGrabber + BugSack. Every step below also expects **zero Lua errors** and no "Interface action failed because of an AddOn" message in chat. Write down every error with the step number.
- **Other addons.** Disable every other addon except BugGrabber/BugSack. For step A3.7 disable those too and rely on `scriptErrors`.
- **Characters and places** used below:
  - **LOW**: a low-level hunter with no specialization and no talents.
  - **HIGH**: a high-level hunter with a full stable (several families, active pets in the call-pet slots). If HIGH is Marksmanship or Survival it also serves as the non-Beast-Mastery hunter.
  - **BM**: a Beast Mastery hunter, ideally with the Animal Companion talent.
  - **DUNGEON**: any dungeon (follower dungeon or normal), entered with any of the hunters.
- **ptBR client.** Steps marked ptBR need the game text language set to Português (Brasil) (Battle.net launcher, game settings, text language). Switch back afterwards.
- **Frame counter** (for B3): `/run local n,f=0,EnumerateFrames() while f do n=n+1 f=EnumerateFrames(f) end print(n)`
- **Reference pets** from the shipped `Data.lua`:
  - The Rake, Mulgore, Rare Cat, level 9-30, NPC 5807, no model ID (`displayId` 0), 24 spawn points.
  - Mazzranache, Mulgore, Rare Tallstrider, level 8-30, NPC 3068, model ID 1961, 17 spawn points.
  - Slogtusk the Corpse-Eater, Frostfire Ridge, Rare, a single spawn point.
  - Mother Fang, Rare Spider, NPC 471: no known map in the shipped data (empty zone, `zoneID` 0).
  - Chromaggus, Elite Core Hound, NPC 14020: lives only in the Blackwing Lair raid (zone "Blackwing Lair", `zoneID` 0); the only Blackwing Lair record.
  - Ahn'Qiraj Temple raid: 7 records (Fankriss the Unyielding, Lord Kri, Princess Huhuran, Princess Yauj, Spawn of Fankriss, Vem, all Elite, and Vekniss Hatchling, Normal).
  - Deviate Slayer, Normal Raptor, NPC 3633, level 30: now in Northern Barrens (uiMap 10). Before the 2026-11-10 data it had an empty zone and the area ID 17, which is also the uiMapID of Blasted Lands, so it was pinned in Blasted Lands.
  - Wooly Clefthoof, Frostfire Ridge, Normal Clefthoof (exotic family).
  - Loque'nahak, Sholazar Basin, Rare Spirit Beast (exotic family).
  - Finder counts with the shipped data: All 7275, Rare 686, Elite 659, Rare and Elite 1255.
- **Reference stable masters** from the shipped `StableMastersData.lua`, placed by the 2026-11-10 data (before it none of them had a pin): Orville Manfred in Stormshield (Alliance, around 33.5, 65), Ujia in Warspear (Horde, around 77, 59), Raven and Keegan Firebeard in the Alliance garrison Lunarfall, Drokil, Zagara and Tormak the Scarred in the Horde garrison Frostwall (all five marked Neutral in the data), Liza Galestride in Thunder Totem (Neutral, around 53.5, 46).

Mark each step Pass / Fail and add a note when the result differs from "Expect".

## A0. Saved values before the first login with the new version

The game folder already holds the new version, so values can no longer be set in 1.1 and compared after the upgrade. What can still be checked is that the values 1.1 last saved survive the first load of the new version.

- [ ] **A0** — Who: nobody; the game is closed. Do: copy `E:\Games\World of Warcraft\_retail_\WTF\Account\<account>\SavedVariables\GiuiceHunterPets.lua` somewhere as a backup, open it and write down `worldMapPins` (1 All, 2 Rare, 3 Elite, 5 Rare and Elite, 4 Disabled), `minimapPins`, `stableMasterPins`, `tooltips`, `position` and, inside `minimap`, `hide` and `minimapPos`. Then look for the keys `searchMode` and `finderClass`.
  - Neither key present: the file was last written by 1.1, so A1.1 tests the real upgrade against the values you wrote down.
  - Either key present: the new version has already run once (1.1 never writes them), so the upgrade from 1.1 cannot be observed any more; A1.1 then only checks that the values persist.
  - No file: there is nothing to compare; A1.1 checks the defaults only.
  - Optional, for a full upgrade check with non-default values: with the game closed, edit the file to set `worldMapPins = 2`, `minimapPins = false`, `stableMasterPins = false` and delete the `searchMode` and `finderClass` lines. That is the shape 1.1 writes (same keys, same `position` format).
  Expect: a written record of the values. Proves: setup for AC-026. Cannot be compared: anything 1.1 did at run time (its window or pins), since it is no longer installed.

Now log in.

## Part A — map, tooltips, stable window, settings, localisation, clean-up

### A1. Upgrade and load

- [ ] **A1.1** — Who: HIGH, first login after A0. Do: open the settings panel, the main window and look at the minimap button.
  Expect: the world-map pin, minimap pin and stable master pin settings match the values written down in A0 (or the edited values: "Rare Pet Pins", minimap pins off, stable master pins off); "Show Pet Info in Beast Tooltips" matches `tooltips` (checked when it was `true` or absent); the window opens at the saved `position` (centred when there was none) and the minimap button sits at the saved `minimapPos`. When A0 found no `searchMode`, the stable search-mode dropdown reads "Name". Log out and check that the file now also holds `searchMode` and `finderClass` and that the other values are unchanged. Proves: AC-026 (in-game half; only the persistence half when A0 found the new keys already present).
- [ ] **A1.2** — Who: HIGH. Do: log in or `/reload` and watch chat.
  Expect: one line "GiuiceHunterPets loaded successfully!", no Lua error. Proves: zero Lua errors at load.
- [ ] **A1.3** — Who: HIGH. Do: restore your preferred settings (for the rest of Part A use world-map pins "All Pet Pins", minimap pins on, stable master pins on).

### A2. Clean-up

- [ ] **A2.1** — Who: any hunter. Do: type `/petlist`.
  Expect: no window opens (the game answers as for an unknown command). Proves: the battle-pet window is gone (AC-023, in-game check).
- [ ] **A2.2** — Do: look in `E:\Games\World of Warcraft\_retail_\Interface\AddOns\GiuiceHunterPets`.
  Expect: no `GiuiceBattlePets.lua`, `Localization.lua` or `SavedVars.lua`; `FamilyData.lua`, `PetFinder.lua` and `PetFinderView.lua` are present.
- [ ] **A2.3** (optional) — Who: any non-hunter character. Do: log in, try `/hunterpets`, look for the minimap button, the addon compartment entry and the settings category, mouse over a beast.
  Expect: none of them exist, no tooltip lines, no Lua error. Proves: AC-028 (non-hunter half).

### A3. World-map pet pins

- [ ] **A3.1** — Who: any hunter in Mulgore. Do: open the world map (M) on Mulgore.
  Expect: one family icon per pet (not a cluster of icons per spawn point). Zoom out to the Kalimdor continent map: no pet pins there.
- [ ] **A3.2** — Do: hover The Rake's pin (a cat icon).
  Expect: tooltip title "The Rake (Cat)", "Level 9-30", the classification line (the client's word for Rare), "24 spawn points (shown while hovering)"; 23 smaller cat icons appear at the other spawn points. Move the cursor away: the small icons disappear. Close the map while hovering: no small icons remain the next time the map opens. Proves: AC-009.
- [ ] **A3.3** — Do: hover Slogtusk the Corpse-Eater in Frostfire Ridge (or any pet with one spawn point).
  Expect: no spawn-point line and no extra markers.
- [ ] **A3.4** — Do: read the rest of The Rake's tooltip.
  Expect: a gap line, the diet line (client "Diet" label) "Meat, Fish", the header "Abilities:" and three abilities with icons: Claw, Catlike Reflexes, Prowl; then the green line "Click to set a waypoint". Mazzranache shows diet "Cheese, Bread, Fungus, Fruit" and abilities Claw, Dust Cloud. A Clefthoof pin (Frostfire Ridge) also shows the gold "Exotic" line. Proves: AC-011.
- [ ] **A3.5** — Do: hover The Rake (no model ID) and wait two seconds; then hover Mazzranache (model ID 1961).
  Expect: Mazzranache shows a 3D model at the tooltip's top right with the text beside it. For The Rake either a model appears (possibly after about a second) or none does; when none appears the tooltip keeps its normal size, with no empty box or blank padding. Note which happened, and try two or three other rares with `displayId` 0. Proves: AC-012.
- [ ] **A3.6** — Do: mouse over a unit, an item or a bag slot right after hovering a pin.
  Expect: those tooltips have no model and no extra padding.
- [ ] **A3.7** — Who: any hunter in Mulgore, with only this addon enabled. Do: left-click The Rake's pin.
  Expect: the game's waypoint marker appears at the pin and the navigation arrow / super-tracking points to it. Then check whether Blizzard's waypoint pin covers the pet pin: the pet pin should still be visible or reachable for hovering. Note what you see. Proves: AC-007.
- [ ] **A3.8** — Do: in the settings, set world-map pins to "Rare Pet Pins", then "Elite Pet Pins", then "Rare and Elite Pet Pins", then "Disable Pet Pins", with the map open in a zone that has a Rare Elite pet.
  Expect: the pins change at once without `/reload`; Rare and Elite each include Rare Elite pets; Disable removes all pet pins from the world map and from the minimap.

### A4. Minimap pins and stable master pins

- [ ] **A4.1** — Who: any hunter in a zone with pets. Do: look at the minimap while walking.
  Expect: small family icons at nearby spawn points (one per spawn point, as in 1.1); hovering one shows the pet's name. They update as you move.
- [ ] **A4.2** — Do: uncheck "Show Pet Pins on Minimap", then check it again.
  Expect: minimap pet pins vanish and return without `/reload`.
- [ ] **A4.3** — Do: in a town with a stable master, uncheck and re-check "Show Stable Master Pins".
  Expect: the horseshoe pins disappear and return on the world map and minimap; the pin tooltip shows the name, the client's "Stable Master" text, the zone and a localised faction line.
- [ ] **A4.4** — Who: an Alliance hunter in Stormshield or the Lunarfall garrison, or a Horde hunter in Warspear or the Frostwall garrison (Thunder Totem works for both factions). Stable master pins on. Do: open the world map on that map and look at the minimap; hover a horseshoe pin.
  Expect: horseshoe pins for the reference stable masters of that place (e.g. Orville Manfred in Stormshield, Ujia in Warspear); the tooltip zone line reads the place's name ("Stormshield", "Lunarfall", ...); the pin sits on or right next to the NPC. These records had no pin before the 2026-11-10 data. Note any pin that is clearly off the NPC. If you can, also visit Beastkeeper Krista (Bastion), Darwishi (Uldum) and Klystere (Spires of Ascension), whose map placement is doubtful, and note whether their pins appear and where.

### A5. Beast unit tooltip

- [ ] **A5.1** — Who: LOW (no specialization). Do: mouse over a normal beast that is in the data (e.g. a boar in Durotar or Mulgore) and a non-beast.
  Expect: for the beast, below the normal lines: "Hunter Pet Information:", the family line (client label and family name), "Classification: Normal", "Tamable: Yes" (green), "Creature ID: N". Nothing is added for the non-beast. No error with no specialization.
- [ ] **A5.2** — Who: any hunter. Do: mouse over a rare elite beast (any beast the finder lists as Rare Elite) and a rare beast.
  Expect: readable words such as "Classification: Rare Elite" and "Classification: Rare" (the client's own wording), never the raw tokens "rareelite" or "rare". Proves: AC-017 (in-game half).
- [ ] **A5.3** — Who: a hunter that is not Beast Mastery (LOW, or HIGH if Marksmanship/Survival), ptBR client. Do: mouse over a Wooly Clefthoof in Frostfire Ridge (or any Clefthoof listed by the finder).
  Expect: "Domável: Sim - Requer Domínio das Feras" in yellow. Proves: AC-018 (Clefthoof).
- [ ] **A5.4** — Same hunter, ptBR. Do: mouse over a Whiptail beast if you can find one.
  Expect per the current code and data: "Domável: Não" in red, because no Whiptail is in the shipped `Data.lua` (the exotic check only runs for beasts in the data). Record the result; AC-018 for Whiptail cannot pass until Whiptail records exist in the data.
- [ ] **A5.5** — Who: BM. Do: mouse over Loque'nahak or a Clefthoof.
  Expect: "Tamable: Yes (Exotic)" in green.
- [ ] **A5.6** — Who: any hunter. Do: uncheck "Show Pet Info in Beast Tooltips", mouse over a beast; check it again, mouse over the beast again.
  Expect: with the box unchecked no addon lines at all; after checking it the lines return at once, without `/reload`. Proves: AC-019.

### A6. Stable window (My pets)

- [ ] **A6.1** — Who: HIGH, right after login and away from a stable master. Do: `/hunterpets`.
  Expect: if the game has not loaded the stable, the message "Stable data is not available right now..." plus "Only your active pets are listed below." and the active pets under it; otherwise the full list. No error either way.
- [ ] **A6.2** — Who: HIGH at a stable master. Do: open the stable master, then the window.
  Expect: active pets first, each once, with the green active label; then the stabled pets. No active pet is listed twice. Proves: AC-015 (in-game half).
- [ ] **A6.3** — Do: look at several rows, including one with a long pet name.
  Expect: every row shows the level ("Level N", top right) and the active label sits under it on active rows; neither overlaps the name, the family line or the favourite star. Proves: AC-016, plus the label-fit spot-check.
- [ ] **A6.4** — Do: type part of an active pet's name in the search box.
  Expect: the active pet is found. Proves: AC-015 (search).
- [ ] **A6.5** — Do: open the family dropdown under the search box.
  Expect: the dropdown sits below the search box and does not cover the first row or the message text; its choices are exactly the families among your listed pets, sorted; selecting two families lists only pets of those two; adding search text narrows further; "All families" clears it; the button text reads "N families" with more than one selected. Proves: AC-013 (in-game half).
- [ ] **A6.6** — Do: set the search-mode dropdown to "Family", `/reload`, reopen the window.
  Expect: the dropdown still reads "Family". Proves: AC-014.
- [ ] **A6.7** — Do: click a row, rotate and zoom the model, hover an ability.
  Expect: model, abilities, family, specialization, diet and status update for the selected pet; the call-pet slot bar shows the active pets. On BM with Animal Companion the secondary-pet slot is shown.
- [ ] **A6.8** — Do: look at the tab bar above the left column.
  Expect: the "My pets" and "Pet finder" tabs fit between the portrait and the right panel, not truncated and not overlapping the title. Spot-check: tab bar fit.
- [ ] **A6.9** — Do: press Escape; drag the window and `/reload`.
  Expect: Escape closes it; the new position is kept.

### A7. Addon compartment

- [ ] **A7** — Who: any hunter. Do: open the addon compartment (the button at the top of the minimap).
  Expect: an entry "GiuiceHunterPets" with the devilsaur icon; left click toggles the main window, right click opens the settings. AC-021 names the entry "Giuice Hunter Pets"; the code registers "GiuiceHunterPets", so decide whether that is acceptable. Proves: AC-021.

### A8. Inside an instance

- [ ] **A8** — Who: any hunter in DUNGEON. Do: open the world map, mouse over beasts (and other mobs), open the main window, look at the minimap.
  Expect: no pet pins and no stable master pins on the instance map or minimap, no "Hunter Pet Information" lines on any tooltip, the main window opens (the stable list may show the "not available" message with active pets), zero Lua errors. Proves: AC-025.

### A9. Portuguese (Brazil)

- [ ] **A9** — Who: HIGH, ptBR client. Do: open the main window (both tabs), the search-mode and family dropdowns, the settings category, the minimap button tooltip, a pet pin tooltip, a stable master pin tooltip and a beast tooltip.
  Expect: every addon-authored text is Portuguese: window title "Visualizador de ajudantes de caçador do Giuice", tabs "Meus ajudantes" / "Localizador de ajudantes", "Opções de busca", "Todas as famílias", "Nível 9-30", "Habilidades:", "Clique para pôr um marcador no mapa", diet "Carne, Peixe", "Informações de ajudante de caçador:", "Classificação:", "Domável:", the four settings labels and their tooltips, "Clique esquerdo: ..." / "Clique direito: ...". Allowed in English: pet, family and zone names from the data (e.g. "The Rake (Cat)"), the settings category "Giuice Hunter Pets" and the name "GiuiceHunterPets". Read the wording: hunter pets must be called "ajudante(s)", as in the ptBR client; note any phrase that reads unnaturally. Proves: AC-020 (in-game half).

## Part B — pet finder

- [ ] **B1** — Who: HIGH, first time the finder is opened after the upgrade (no finder filter saved yet). Do: `/hunterpets`, click "Pet finder".
  Expect: the classification dropdown reads "Rare and Elite", the count reads "1255 pets found", and the rows' classification text is only Rare, Elite or Rare Elite. Proves: AC-003 (in-game half).
- [ ] **B2** — Do: search "rake", then "mulgore", then "tallstrider" (family); try upper case.
  Expect: matches by name, zone and family, case-insensitive; the list updates shortly after you stop typing; a search with no match shows "No wild pets match your search." with no error.
- [ ] **B3** — Do: set the filter to "All" (count 7275). Run the frame counter. Scroll the whole list top to bottom with the mouse wheel and by dragging the scroll bar. Then run ten different searches, clearing the box between them, and run the frame counter again.
  Expect: smooth scrolling, no Lua error, and the frame count does not grow with each search (a one-off increase the first time is fine; steady growth is a failure). Proves: AC-002.
- [ ] **B4** — Do: select The Rake.
  Expect: the right panel shows "The Rake", Family: Cat, Classification: Rare, Level 9-30, "Zone: Mulgore", the diet and abilities, a model on the stable backdrop (appears once loaded, or none if the client cannot load it) and a "Show on map" button. Selecting Mazzranache shows its model at once.
- [ ] **B5** — Who: a hunter **outside Mulgore** (e.g. in a capital city). Do: select The Rake and press "Show on map".
  Expect: the main window closes, the world map opens on Mulgore, and The Rake's 24 spawn points show as larger glowing cat icons; no other pet pins show on Mulgore. Hover one: the pet tooltip. Click one: the game's waypoint is set there. Proves: AC-004.
- [ ] **B6** — Do: with those pins showing, close the map and reopen it; then from Mulgore browse to another zone and back to Mulgore.
  Expect: after closing and reopening, the map shows your own zone with its normal pins and Mulgore has no pins at all; browsing away from Mulgore removes the glowing pins and they do not come back. No pet pins ever appear on a zone other than your own except right after "Show on map". Proves: AC-005, plus the "no leftover finder pins" spot-check.
- [ ] **B7** — Who: a hunter **in Mulgore**. Do: "Show on map" for The Rake.
  Expect: the map opens on Mulgore with the normal zone pins and The Rake's spawn points as glowing icons on top of them. Note whether the glowing icons are easy to tell apart.
- [ ] **B8** — Do: search "Mother Fang" (filter Rare and Elite or All) and select it.
  Expect: the row's zone reads "Unknown location"; the detail shows "Unknown location" instead of the "Show on map" button.
- [ ] **B9** — Who: any hunter in combat (attack a training dummy or a mob). Do: open the window, finder tab, select a pet, press "Show on map".
  Expect: chat line "The pet finder can't open the world map during combat."; the map does not open; no "Interface action failed" message and no Lua error. Out of combat the button works again. Also open the map with M during combat and click a pet pin: the waypoint is set with no blocked-action message.
- [ ] **B10** — Who: any hunter in DUNGEON. Do: open the finder, search, select The Rake, press "Show on map".
  Expect: the finder lists pets as outside; the map opens on Mulgore with The Rake's pins (expected behaviour per the spec). If the map does not open or shows no pins, note exactly what happened; in any case no Lua error.
- [ ] **B11** — Who: ptBR client. Do: open the finder, select The Rake, press "Mostrar no mapa", hover a pin.
  Expect: the row and the detail title read "The Rake" exactly as in the data, the pin tooltip title reads "The Rake (Cat)"; labels are Portuguese ("Classificação", "Raros e elite", "1255 ajudantes encontrados", "Zona: Mulgore", "Mostrar no mapa", "Local desconhecido" for Mother Fang). Proves: AC-006, AC-020 (finder part).
- [ ] **B12** — Do: switch between "Meus ajudantes"/"My pets" and the finder a few times, then close and reopen the window.
  Expect: each view keeps its search text and selection; the stable model reloads correctly when you return to "My pets".
- [ ] **B13** — Who: any hunter. Do: in the finder search "Chromaggus" (filter Rare and Elite or All) and select it.
  Expect: one row; its zone reads "Blackwing Lair"; the detail shows "Zone: Blackwing Lair" and, instead of the "Show on map" button, the note "Inside an instance - no map" (ptBR: "Dentro de uma instância - sem mapa"). No Lua error.
- [ ] **B14** — Do: set the filter to "All" and search "Blackwing Lair", then "Ahn'Qiraj Temple".
  Expect: "Blackwing Lair" lists only Chromaggus (count 1); "Ahn'Qiraj Temple" lists its 7 records (count 7; 6 with the "Rare and Elite" filter, since Vekniss Hatchling is Normal), every row with the zone "Ahn'Qiraj Temple" and the instance note in the detail. Searching "Mother Fang" still shows "Unknown location" (B8): the two notes must not be mixed up.
- [ ] **B15** — Who: a hunter outside Northern Barrens. Do: with the filter "All", search "Deviate Slayer", select it and press "Show on map". Then, in Blasted Lands with world-map pins set to "All Pet Pins", open the world map.
  Expect: the row reads "Northern Barrens" (it read "Unknown location" before the 2026-11-10 data); the map opens on Northern Barrens with Deviate Slayer's spawn points as glowing raptor icons. In Blasted Lands there is no Deviate Slayer pin (before, it was pinned there because its area ID 17 is also Blasted Lands' uiMapID).
- [ ] **B16** — Do: select Mazzranache (model ID 1961); hold the left mouse button on its model and drag left and right, then scroll the mouse wheel over it. Repeat with The Rake (no model ID; only if its model loaded in B4, otherwise another `displayId` 0 pet whose model loads). Then select another pet and come back; also start a drag and close the window with Escape while still holding the button, reopen it and move the mouse without clicking.
  Expect: for both pets the model turns while you drag and stops when you release; the wheel zooms in and out; the main window does not move. After selecting another pet the new model starts unrotated and unzoomed. After the Escape case the model does not keep turning with the mouse. No Lua error.
- [ ] **B17** — Do: open "My pets" and select a pet, then open the finder and select Mazzranache, The Rake and a large beast such as Ayanga (Scalehide, Ohn'ahran Plains); also select a pet and quickly click two or three other `displayId` 0 pets in a row. Hover an ability and press "Show on map".
  Expect: the finder detail looks like "My pets": the stable backdrop and floor shadow fill the panel and the pet stands centred on the shadow, behind the text, at a size similar to the stable view's, not clipped by the panel edges (Ayanga included). After the quick clicks only the last selected pet's model shows, never an earlier one. The ability tooltip appears and "Show on map" works; dragging over the text area rotates the pet, not the window. A pet whose model cannot load shows the backdrop with no model and no shadow. No Lua error.

## Coverage

| Criterion | Steps |
|---|---|
| AC-002 | B3 |
| AC-003 (in game) | B1 |
| AC-004 | B5 |
| AC-005 | B6 |
| AC-006 | B11 |
| AC-007 | A3.7, B5 |
| AC-009 | A3.2, A3.3 |
| AC-011 | A3.4 |
| AC-012 | A3.5 |
| AC-013 (in game) | A6.5 |
| AC-014 | A6.6 |
| AC-015 (in game) | A6.1, A6.2, A6.4 |
| AC-016 | A6.3 |
| AC-017 (in game) | A5.2 |
| AC-018 | A5.3, A5.4 |
| AC-019 | A5.6 |
| AC-020 (in game) | A9, B11 |
| AC-021 | A7 |
| AC-025 | A8 |
| AC-026 (in game) | A0, A1.1 |
| FR-019 area-resolved data (no in-game AC) | A4.4, B13, B14, B15 |
| Zero Lua errors | every step |
