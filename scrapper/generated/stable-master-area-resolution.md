# Stable master area ID resolution report

Blizzard tables: build 12.1.5.70783 (`scrapper/reference/blizzard/`). Rules: `scrapper/area_map_resolver.py`.

## Totals

- Records with empty `zone_name` in the input: 26
- Resolved to a zone uiMap: 17 (a playable Zone or Orphan uiMap)
  - area-assignment: 1
  - map-level-assignment: 2
  - orphan-area-assignment: 13
  - parent-area-assignment: 1
- Named instance, no map (`zone_name` = instance Map name, `zoneID = 0`): 4
  - 1 party: 1
  - 5 scenario: 3
- Still unknown, now `zone_name = ""`, `zoneID = 0`: 5
  - map-level-ambiguous: 2
  - no-assignment: 2
  - no-zone-map (Orphan in scenario): 1
- Records with empty `zone_name` in the output: 5
- Baseline area IDs that are also real uiMapIDs (pins currently shown on the wrong map): 0 IDs, 0 records

## Records without a map, by instance type of the area's map

InstanceType of the Map row named by the area's ContinentID (0 open world, 1 party, 2 raid, 3 pvp,
4 arena, 5 scenario). The addon never shows pins inside instances. Non-zero types are named
instance records; type 0 and unknown areas stay unknown.

| Map instance type | Records | Areas (records) |
|---|---|---|
| 0 open world | 5 | 4395 Dalaran (1), 10565 Oribos (1), 10986 Sinfall (1), 15177 Dalaran (2) |
| 5 scenario | 3 | 6771 Celestial Tournament (1), 8161 Ulduar (1), 13619 Ardenweald (1) |
| 1 party | 1 | 1584 Blackrock Depths (1) |

## Resolved records

| NpcId | Name | Old zoneID (area) | New zoneID | New zone_name | Rule | Evidence | Coordinate check |
|---|---|---|---|---|---|---|---|
| 68993 | Fenegan Cobbler | 4714 (Gilneas) | 179 | Gilneas | orphan-area-assignment | area 4714 assigned to uiMap 179 (Gilneas, Orphan, OrderIndex 0) on Map 654 (Gilneas2, InstanceType 0 open world) | not applied (stable master) |
| 68986 | Li the Tamer | 5736 (The Wandering Isle) | 378 | The Wandering Isle | orphan-area-assignment | area 5736 assigned to uiMap 378 (The Wandering Isle, Orphan, OrderIndex 0) on Map 860 (The Wandering Isle, InstanceType 0 open world) | not applied (stable master) |
| 77381 | Raven | 7078 (Lunarfall) | 582 | Lunarfall | orphan-area-assignment | area 7078 assigned to uiMap 582 (Lunarfall, Orphan, OrderIndex 0) on Map 1116 (Draenor, InstanceType 0 open world) | not applied (stable master) |
| 86973 | Keegan Firebeard | 7078 (Lunarfall) | 582 | Lunarfall | orphan-area-assignment | area 7078 assigned to uiMap 582 (Lunarfall, Orphan, OrderIndex 0) on Map 1116 (Draenor, InstanceType 0 open world) | not applied (stable master) |
| 79816 | Drokil | 7004 (Frostwall) | 590 | Frostwall | orphan-area-assignment | area 7004 assigned to uiMap 590 (Frostwall, Orphan, OrderIndex 0) on Map 1116 (Draenor, InstanceType 0 open world) | not applied (stable master) |
| 79860 | Zagara | 7004 (Frostwall) | 590 | Frostwall | orphan-area-assignment | area 7004 assigned to uiMap 590 (Frostwall, Orphan, OrderIndex 0) on Map 1116 (Draenor, InstanceType 0 open world) | not applied (stable master) |
| 86979 | Tormak the Scarred | 7004 (Frostwall) | 590 | Frostwall | orphan-area-assignment | area 7004 assigned to uiMap 590 (Frostwall, Orphan, OrderIndex 0) on Map 1116 (Draenor, InstanceType 0 open world) | not applied (stable master) |
| 85963 | Orville Manfred | 7332 (Stormshield) | 622 | Stormshield | orphan-area-assignment | area 7332 assigned to uiMap 622 (Stormshield, Orphan, OrderIndex 0) on Map 1116 (Draenor, InstanceType 0 open world) | not applied (stable master) |
| 86052 | Ujia | 7333 (Warspear) | 624 | Warspear | orphan-area-assignment | area 7333 assigned to uiMap 624 (Warspear, Orphan, OrderIndex 0) on Map 1116 (Draenor, InstanceType 0 open world) | not applied (stable master) |
| 97854 | Liza Galestride | 7731 (Thunder Totem) | 750 | Thunder Totem | orphan-area-assignment | area 7731 assigned to uiMap 750 (Thunder Totem, Orphan, OrderIndex 0) on Map 1220 (Broken Isles, InstanceType 0 open world) | not applied (stable master) |
| 96507 | Tassia Whisperglen | 8574 (Krokuun) | 830 | Krokuun | area-assignment | area 8574 assigned to uiMap 830 (Krokuun, Zone, OrderIndex 0) on Map 1669 (Argus, InstanceType 0 open world) | not applied (stable master) |
| 161666 | Austin Huxworth | 10424 (Exile's Reach) | 1409 | Exile's Reach | map-level-assignment | area 10424 and its parents have no assignment; its Map 2175 (9.0 NPE (New Player Experience) - Exile's Reach, InstanceType 0 open world) has one playable uiMap 1409 (Exile's Reach, Orphan); not playable: 1726 (The North Sea, Orphan, NoWorldPositions), 1727 (The North Sea, Orphan, NoWorldPositions) | not applied (stable master) |
| 167215 | Mithdran Dawntracker | 10424 (Exile's Reach) | 1409 | Exile's Reach | map-level-assignment | area 10424 and its parents have no assignment; its Map 2175 (9.0 NPE (New Player Experience) - Exile's Reach, InstanceType 0 open world) has one playable uiMap 1409 (Exile's Reach, Orphan); not playable: 1726 (The North Sea, Orphan, NoWorldPositions), 1727 (The North Sea, Orphan, NoWorldPositions) | not applied (stable master) |
| 174580 | Beastkeeper Krista | 11012 (Elysian Hold) | 1533 | Bastion | parent-area-assignment | area 10534 (parent of area 11012) assigned to uiMap 1533 (Bastion, Zone, OrderIndex 0) on Map 2222 (The Shadowlands, InstanceType 0 open world) | not applied (stable master) |
| 161100 | Darwishi | 12766 (Vision of the Twisting Sands) | 1571 | Uldum | orphan-area-assignment | area 12766 assigned to uiMap 1571 (Uldum, Orphan, OrderIndex 0) on Map 2274 (Vision of the Twisting Sands, InstanceType 0 open world) | not applied (stable master) |
| 180291 | Klystere | 13699 (Seat of the Archon) | 2017 | Spires of Ascension | orphan-area-assignment | area 13699 assigned to uiMap 2017 (Spires of Ascension, Orphan, OrderIndex 0) on Map 2482 (Font of Fealty, InstanceType 0 open world) | not applied (stable master) |
| 194778 | Warden Krizzik | 13992 (The Primalist Future) | 2085 | The Primalist Future | orphan-area-assignment | area 13992 assigned to uiMap 2085 (The Primalist Future, Orphan, OrderIndex 0) on Map 2512 (Grand Time Adventure, InstanceType 0 open world) | not applied (stable master) |

## Named instance records (no map)

| NpcId | Name | Old zoneID (area) | New zone_name (instance Map) | Map instance type | Why no map | Evidence |
|---|---|---|---|---|---|---|
| 177489 | Timaeron | 13619 (Ardenweald) | 9.1 Battle of Ardenweald | 5 scenario | no-zone-map (Orphan in scenario) | area 13619 is on Map 2464 (9.1 Battle of Ardenweald, InstanceType 5 scenario) |
| 144119 | Kasea Angerforge | 1584 (Blackrock Depths) | Blackrock Depths | 1 party | no-assignment | area 1584 is on Map 230 (Blackrock Depths, InstanceType 1 party) |
| 73632 | Cowardly Zue | 6771 (Celestial Tournament) | Celestial Tournament | 5 scenario | no-zone-map (Orphan in scenario) | area 6771 is on Map 1161 (Celestial Tournament, InstanceType 5 scenario) |
| 151106 | YZ-85 Biorearrangement Unit | 8161 (Ulduar) | Ulduar | 5 scenario | no-assignment | area 8161 is on Map 1579 (Ulduar, InstanceType 5 scenario) |

## Still-unknown records

| NpcId | Name | Old zoneID (area) | Map instance type | Reason | Detail |
|---|---|---|---|---|---|
| 28690 | Tassia Whisperglen | 4395 (Dalaran) | 0 open world | map-level-ambiguous |  |
| 156791 | Keeper Ta'saran | 10565 (Oribos) | 0 open world | map-level-ambiguous |  |
| 222432 | Tassia Whisperglen | 15177 (Dalaran) | 0 open world | no-assignment |  |
| 223027 | Tassia Whisperglen | 15177 (Dalaran) | 0 open world | no-assignment |  |
| 159000 | Vasilica | 10986 (Sinfall) | 0 open world | no-zone-map (Orphan in scenario) |  |
