"""Resolve Wowhead area IDs left in pet records to Blizzard uiMap IDs.

When Wowhead's ``g_mapperData`` entry has no ``uiMapId``, the build falls back to the
Wowhead location (an AreaTable ID) and leaves ``zone_name`` empty. Those IDs are not
uiMapIDs, so the runtime pins them on an unrelated map or on none. This module maps
them through Blizzard's client tables (UiMapAssignment, UiMap, AreaTable), stored
offline under ``scrapper/reference/blizzard/``.

A uiMap is *playable* (a place a character can stand in, with pins) when, for the
UiMapAssignment row that links it to the area:

- its UiMap System is World (0). Enum.UIMapSystem (warcraft.wiki.gg): 1 Taxi,
  2 Adventure (mission-table copies such as uiMap 1256 "Elwynn Forest"), 3 Minimap
  (e.g. the Torghast floor copies) are never playable;
- its UiMap Type is Zone (3) or Orphan (6). Cosmic, World, Continent, Dungeon and
  Micro maps are never picked (Dungeon/Micro are caves, buildings and instances);
- its UiMap Flags lack 0x80 NoWorldPositions (Enum.UIMapFlag, warcraft.wiki.gg): such
  a map cannot show where a character stands (e.g. uiMap 1726 "The North Sea");
- the assignment's MapID is a Map row with InstanceType 0, the open world. Values
  observed in Map.db2 for this build: 1 party dungeons, 2 raids, 3 battlegrounds,
  4 arenas, 5 scenarios (warfronts, Torghast, class-hall and campaign scenarios).
  The addon never shows pins inside instances (``IsInInstance``), so an instanced
  map is useless as a target.

Resolution rules (``choose_zone_map``):

1. ``area-assignment`` / ``orphan-area-assignment``: the area has UiMapAssignment
   rows. Among the playable maps, prefer Zone over Orphan, then the lowest
   OrderIndex, then the lowest uiMapID. The table cannot tell which map contains the
   record's coordinates: its Region bounds are world coordinates, while Wowhead
   coordinates are 0-100 on an unknown map, so no region test is attempted.
2. ``parent-area-assignment`` / ``orphan-parent-area-assignment``: the area has no
   UiMapAssignment row at all (typical for subzones). Walk ParentAreaID up to the
   first area that has rows and apply rule 1 to it. An area that has rows, even only
   unplayable ones, never walks up and never uses rule 3: its coordinates belong to
   its own map (caves, scenario copies, instances).
3. ``map-level-assignment``: neither the area nor any parent has a row. Take the
   area's ContinentID (a Map ID) and collect the playable maps of every assignment
   row on that MapID (map-level rows have AreaID 0). Exactly one playable map is
   used (Exile's Reach: Map 2175 has 1409, plus 1726/1727 with NoWorldPositions);
   several leave the record unresolved (``map-level-ambiguous``). Never by name.
4. Otherwise the record is unresolved (``no-zone-map (...)``, ``no-assignment`` or
   ``unknown-area``).

Coordinate check (``coords-uncorroborated``): Wowhead omits ``uiMapId`` when the
coordinates sit on a floor or cave map it cannot name; Mother Fang (NPC 471, area 12
Elwynn Forest) has Jasperlode Mine floor coordinates, which land in the north of
Elwynn when read as zone coordinates. The check runs when the chosen map already
holds records placed in the input (only those; records resolved in the same run do
not count, so the result does not depend on record order). Then a record is only
accepted when at least one of its points lies within ``CORROBORATION_RADIUS`` map
units of a point of another pet of the same family on that map; a map with records
but none of the family does not corroborate. A map with no placed record (most
orphan maps) cannot run the check, so it is not applied there; the report states
per record whether it was applied and passed, or not applicable.

Records left without a map get ``zoneID = 0`` (no uiMap has ID 0), so the runtime
indexes them under a key no player map ever asks for and never pins them:

- ``instance-name``: the area's ContinentID is a Map row with a non-zero InstanceType
  (dungeon, raid, battleground, arena, scenario). ``zone_name`` becomes that Map row's
  English ``MapName_lang``: the instance's own name (what the client shows on the loading
  screen and in the group finder, e.g. Map 229 "Lower Blackrock Spire" for area 1583
  "Blackrock Spire", Map 531 "Ahn'Qiraj Temple" for area 3428 "Ahn'Qiraj"). The area
  name is not used: inside instances it is often a subzone, or for scenarios the name of
  the open-world zone they copy ("Arathi Highlands" for the warfront), which would read
  as a place on a world map.
- otherwise ``zone_name`` stays ``""`` (location unknown).

Stable masters (``StableMastersData.lua``) go through the same rules, without the
coordinate check (it compares pets of one family; stable masters have no such peers).
"""

from __future__ import annotations

import argparse
import csv
import json
import re
from collections import Counter
from dataclasses import dataclass, field, replace
from pathlib import Path

from scrapper.data_records import PetRecord, StableMasterRecord


REFERENCE_DIR = Path(__file__).resolve().parent / "reference" / "blizzard"
# Default input, output and report per record kind (``apply --kind``).
KIND_DEFAULTS = {
    "pets": (
        Path("Data.lua"),
        Path("scrapper/generated/Data.area-resolved.candidate.lua"),
        Path("scrapper/generated/area-resolution-report.md"),
    ),
    "stable-masters": (
        Path("StableMastersData.lua"),
        Path("scrapper/generated/StableMastersData.area-resolved.candidate.lua"),
        Path("scrapper/generated/stable-master-area-resolution.md"),
    ),
}
DEFAULT_INPUT, DEFAULT_OUTPUT, DEFAULT_REPORT = KIND_DEFAULTS["pets"]

UNRESOLVED_ZONE_ID = 0
INSTANCE_NAME_RULE = "instance-name"
CORROBORATION_RADIUS = 2.0

UI_MAP_TYPE_ZONE = 3
UI_MAP_TYPE_ORPHAN = 6
UI_MAP_SYSTEM_WORLD = 0
UI_MAP_FLAG_NO_WORLD_POSITIONS = 0x80
MAP_INSTANCE_TYPE_OPEN_WORLD = 0
UI_MAP_TYPE_NAMES = {0: "Cosmic", 1: "World", 2: "Continent", 3: "Zone", 4: "Dungeon", 5: "Micro", 6: "Orphan"}
UI_MAP_SYSTEM_NAMES = {0: "world", 1: "taxi", 2: "adventure", 3: "minimap"}
MAP_INSTANCE_TYPE_NAMES = {0: "open world", 1: "party", 2: "raid", 3: "pvp", 4: "arena", 5: "scenario"}

# Columns kept from the wago.tools CSV exports by ``prepare_tables`` (every row is kept).
TABLE_COLUMNS = {
    "UiMap": ["ID", "Name_lang", "ParentUiMapID", "System", "Type", "Flags"],
    "UiMapAssignment": ["ID", "UiMapID", "OrderIndex", "MapID", "AreaID"],
    "AreaTable": ["ID", "AreaName_lang", "ContinentID", "ParentAreaID"],
    "Map": ["ID", "MapName_lang", "InstanceType"],
}


@dataclass(frozen=True)
class UiMapRow:
    id: int
    name: str
    parent_id: int
    system: int
    type: int
    flags: int = 0


@dataclass(frozen=True)
class MapRow:
    id: int
    name: str
    instance_type: int


@dataclass(frozen=True)
class AssignmentRow:
    ui_map_id: int
    order_index: int
    map_id: int
    area_id: int


@dataclass(frozen=True)
class AreaRow:
    id: int
    name: str
    continent_id: int
    parent_area_id: int


@dataclass(frozen=True)
class BlizzardTables:
    ui_maps: dict[int, UiMapRow]
    assignments_by_area: dict[int, list[AssignmentRow]]
    areas: dict[int, AreaRow]
    build: str
    maps: dict[int, MapRow] = field(default_factory=dict)
    assignments_by_map: dict[int, list[AssignmentRow]] = field(init=False, repr=False, compare=False)

    def __post_init__(self) -> None:
        by_map: dict[int, list[AssignmentRow]] = {}
        for rows in self.assignments_by_area.values():
            for row in rows:
                by_map.setdefault(row.map_id, []).append(row)
        object.__setattr__(self, "assignments_by_map", by_map)


@dataclass(frozen=True)
class MapChoice:
    ui_map_id: int
    name: str
    rule: str
    evidence: str = ""


@dataclass(frozen=True)
class AreaResolution:
    npc_id: int
    name: str
    old_zone_id: int
    new_zone_id: int
    new_zone_name: str
    rule: str | None
    reason: str | None
    evidence: str = ""
    coords_check: str = ""

    @property
    def kind(self) -> str:
        """``map`` (resolved to a uiMap), ``instance`` (named instance, no map) or ``unknown``."""
        if self.new_zone_id != UNRESOLVED_ZONE_ID:
            return "map"
        return "instance" if self.new_zone_name else "unknown"


def load_blizzard_tables(directory: Path = REFERENCE_DIR) -> BlizzardTables:
    ui_maps = {
        int(row["ID"]): UiMapRow(
            id=int(row["ID"]),
            name=row["Name_lang"],
            parent_id=int(row["ParentUiMapID"]),
            system=int(row["System"]),
            type=int(row["Type"]),
            flags=int(row["Flags"]),
        )
        for row in _read_csv(directory / "UiMap.csv")
    }
    assignments: dict[int, list[AssignmentRow]] = {}
    for row in _read_csv(directory / "UiMapAssignment.csv"):
        assignment = AssignmentRow(
            ui_map_id=int(row["UiMapID"]),
            order_index=int(row["OrderIndex"]),
            map_id=int(row["MapID"]),
            area_id=int(row["AreaID"]),
        )
        assignments.setdefault(assignment.area_id, []).append(assignment)
    areas = {
        int(row["ID"]): AreaRow(
            id=int(row["ID"]),
            name=row["AreaName_lang"],
            continent_id=int(row["ContinentID"]),
            parent_area_id=int(row["ParentAreaID"]),
        )
        for row in _read_csv(directory / "AreaTable.csv")
    }
    maps = {
        int(row["ID"]): MapRow(id=int(row["ID"]), name=row["MapName_lang"], instance_type=int(row["InstanceType"]))
        for row in _read_csv(directory / "Map.csv")
    }
    manifest = json.loads((directory / "manifest.json").read_text(encoding="utf-8"))
    return BlizzardTables(
        ui_maps=ui_maps, assignments_by_area=assignments, areas=areas, build=manifest["build"], maps=maps
    )


def choose_zone_map(area_id: int, tables: BlizzardTables) -> tuple[MapChoice | None, str | None]:
    if not area_id or (area_id not in tables.areas and area_id not in tables.assignments_by_area):
        return None, "unknown-area"
    walked = False
    current = area_id
    seen: set[int] = set()
    # Rule 2: only an area with no assignment row at all walks up to its parent.
    while not tables.assignments_by_area.get(current):
        area = tables.areas.get(current)
        if area is None or not area.parent_area_id or current in seen:
            return _choose_map_level(area_id, tables)
        seen.add(current)
        current = area.parent_area_id
        walked = True

    # Rule 1: playable maps; Zone before Orphan, then lowest OrderIndex, then lowest uiMapID.
    assignments = tables.assignments_by_area[current]
    playable = [row for row in assignments if _is_playable(row, tables)]
    if not playable:
        return None, f"no-zone-map ({_describe_maps(assignments, tables)})"
    best = min(
        playable,
        key=lambda row: (tables.ui_maps[row.ui_map_id].type != UI_MAP_TYPE_ZONE, row.order_index, row.ui_map_id),
    )
    ui_map = tables.ui_maps[best.ui_map_id]
    rule = ("orphan-" if ui_map.type == UI_MAP_TYPE_ORPHAN else "") + (
        "parent-area-assignment" if walked else "area-assignment"
    )
    source = f"area {current} (parent of area {area_id})" if walked else f"area {area_id}"
    evidence = (
        f"{source} assigned to uiMap {ui_map.id} ({_label(ui_map)}, OrderIndex {best.order_index}) "
        f"on Map {best.map_id} ({_map_label(best.map_id, tables)})"
    )
    others = sorted({row.ui_map_id for row in playable} - {ui_map.id})
    if others:
        evidence += f"; other playable maps not preferred: {', '.join(map(str, others))}"
    return MapChoice(ui_map_id=ui_map.id, name=ui_map.name, rule=rule, evidence=evidence), None


def _choose_map_level(area_id: int, tables: BlizzardTables) -> tuple[MapChoice | None, str | None]:
    """Rule 3: the area's ContinentID map has exactly one playable uiMap."""
    area = tables.areas.get(area_id)
    if area is None:
        return None, "no-assignment"
    rows = tables.assignments_by_map.get(area.continent_id, [])
    playable = sorted({row.ui_map_id for row in rows if _is_playable(row, tables)})
    if not playable:
        return None, "no-assignment"
    if len(playable) > 1:
        return None, "map-level-ambiguous"
    ui_map = tables.ui_maps[playable[0]]
    evidence = (
        f"area {area_id} and its parents have no assignment; its Map {area.continent_id} "
        f"({_map_label(area.continent_id, tables)}) has one playable uiMap {ui_map.id} ({_label(ui_map)})"
    )
    excluded = sorted({row.ui_map_id for row in rows} - {ui_map.id})
    if excluded:
        details = ", ".join(
            f"{i} ({_label(tables.ui_maps[i]) if i in tables.ui_maps else 'missing'})" for i in excluded
        )
        evidence += f"; not playable: {details}"
    return MapChoice(ui_map_id=ui_map.id, name=ui_map.name, rule="map-level-assignment", evidence=evidence), None


def instance_map(area_id: int, tables: BlizzardTables) -> MapRow | None:
    """The instance Map row (non-zero InstanceType) named by the area's ContinentID, or None."""
    area = tables.areas.get(area_id)
    map_row = tables.maps.get(area.continent_id) if area else None
    if map_row is None or map_row.instance_type == MAP_INSTANCE_TYPE_OPEN_WORLD or not map_row.name:
        return None
    return map_row


def is_unresolved(record: PetRecord | StableMasterRecord) -> bool:
    return record.zone_name == "" and record.zone_id == UNRESOLVED_ZONE_ID


def resolve_pet_records(
    records: list[PetRecord],
    tables: BlizzardTables,
) -> tuple[list[PetRecord], list[AreaResolution]]:
    """Resolve every record whose zone_name is empty; returns records in input order."""
    return _resolve_records(records, tables, corroborate=True)


def resolve_stable_master_records(
    records: list[StableMasterRecord],
    tables: BlizzardTables,
) -> tuple[list[StableMasterRecord], list[AreaResolution]]:
    """Same rules as ``resolve_pet_records``, without the same-family coordinate check."""
    return _resolve_records(records, tables, corroborate=False)


def _resolve_records(records, tables: BlizzardTables, corroborate: bool):
    placed: dict[int, list[PetRecord]] = {}
    for record in records:
        if record.zone_name and record.zone_id != UNRESOLVED_ZONE_ID:
            placed.setdefault(record.zone_id, []).append(record)

    result = []
    outcomes: list[AreaResolution] = []
    for record in records:
        if record.zone_name or is_unresolved(record):
            result.append(record)
            continue
        choice, reason = choose_zone_map(record.zone_id, tables)
        evidence, coords_check = (choice.evidence if choice else ""), ""
        if choice is not None:
            if corroborate:
                passed, coords_check = _coords_check(record, choice.ui_map_id, placed)
            else:
                passed, coords_check = True, "not applied (stable master)"
            if not passed:
                choice, reason = None, "coords-uncorroborated"
        if choice is None:
            # No map: name the instance when the area lies inside one, otherwise location unknown.
            instance = instance_map(record.zone_id, tables)
            zone_name, rule = (instance.name, INSTANCE_NAME_RULE) if instance else ("", None)
            if instance:
                evidence = "; ".join(
                    part for part in (
                        f"area {record.zone_id} is on Map {instance.id} ({_map_label(instance.id, tables)})",
                        evidence,
                    ) if part
                )
            updated = replace(record, zone_name=zone_name, zone_id=UNRESOLVED_ZONE_ID)
            outcome = AreaResolution(
                record.npc_id, record.name, record.zone_id, UNRESOLVED_ZONE_ID, zone_name, rule, reason,
                evidence, coords_check,
            )
        else:
            updated = replace(record, zone_name=choice.name, zone_id=choice.ui_map_id)
            outcome = AreaResolution(
                record.npc_id, record.name, record.zone_id, choice.ui_map_id, choice.name, choice.rule, None,
                evidence, coords_check,
            )
        result.append(updated)
        outcomes.append(outcome)
    return result, outcomes


_ZONE_HEADER = re.compile(
    r'\["zone_name"\] = "(?P<zone_name>(?:[^"\\\r\n]|\\.)*)",(?P<newline>\r?\n)'
    r'(?P<indent>[ \t]*)\["zoneID"\] = (?P<zone_id>-?\d+),'
)
_NAME = re.compile(r'\["name"\] = "((?:[^"\\\r\n]|\\.)*)",')
_FAMILY = re.compile(r'\["family"\] = \{\s*(\d+)\s*,\s*"((?:[^"\\\r\n]|\\.)*)"\s*\}')
_NPC_ID = re.compile(r'\["(?:NpcId|npcID)"\] = (\d+),')
_COORDS_LINE = re.compile(r'\["coords"\] = (\{.*\}),')
_COORD = re.compile(r"\{\s*(-?\d+(?:\.\d+)?)\s*,\s*(-?\d+(?:\.\d+)?)\s*\}")


def apply_to_data_lua(text: str, tables: BlizzardTables) -> tuple[str, list[AreaResolution]]:
    """Rewrite only the zone_name/zoneID values of area-ID records; every other byte is kept."""
    return _apply_to_lua(text, tables, "pets")


def apply_to_stable_masters_lua(text: str, tables: BlizzardTables) -> tuple[str, list[AreaResolution]]:
    """``apply_to_data_lua`` for StableMastersData.lua (``npcID``, ``name`` precede ``zone_name``)."""
    return _apply_to_lua(text, tables, "stable-masters")


def _apply_to_lua(text: str, tables: BlizzardTables, kind: str) -> tuple[str, list[AreaResolution]]:
    headers = list(_ZONE_HEADER.finditer(text))
    records = []
    for index, header in enumerate(headers):
        # The entry runs from its opening brace (the last "{" before zone_name: zone_name is the
        # first field of a pet entry, the third of a stable master entry) to the next entry's header.
        start = text.rfind("{", 0, header.start())
        end = headers[index + 1].start() if index + 1 < len(headers) else len(text)
        records.append(_record_from_entry(header, text[start:end], kind))

    resolve = resolve_pet_records if kind == "pets" else resolve_stable_master_records
    resolved, outcomes = resolve(records, tables)

    pieces: list[str] = []
    cursor = 0
    for header, before, after in zip(headers, records, resolved):
        if before == after:
            continue
        pieces.append(text[cursor:header.start("zone_name")])
        pieces.append(_lua_escape(after.zone_name))
        pieces.append(text[header.end("zone_name"):header.start("zone_id")])
        pieces.append(str(after.zone_id))
        cursor = header.end("zone_id")
    pieces.append(text[cursor:])
    return "".join(pieces), outcomes


_ZONE_NAME_LINE = re.compile(r'^(?P<indent>[ \t]*)\["zone_name"\] = "(?P<value>(?:[^"\\]|\\.)*)",(?P<eol>\r?\n?)$')
_ZONE_ID_LINE = re.compile(r'^(?P<indent>[ \t]*)\["zoneID"\] = (?P<value>-?\d+),(?P<eol>\r?\n?)$')


def unexpected_changes(baseline: str, candidate: str) -> list[str]:
    """List line changes other than zone_name/zoneID values of records whose baseline zone_name is empty."""
    base_lines = baseline.splitlines(True)
    cand_lines = candidate.splitlines(True)
    if len(base_lines) != len(cand_lines):
        return [f"line count differs: baseline={len(base_lines)} candidate={len(cand_lines)}"]
    problems = []
    for index, (old, new) in enumerate(zip(base_lines, cand_lines)):
        if old == new:
            continue
        if _allowed_zone_change(base_lines, index, old, new):
            continue
        problems.append(f"line {index + 1}: {old.rstrip()!r} -> {new.rstrip()!r}")
    return problems


def write_report(
    path: Path,
    outcomes: list[AreaResolution],
    tables: BlizzardTables,
    baseline_empty: int,
    title: str = "Area ID resolution report",
) -> None:
    resolved = [o for o in outcomes if o.kind == "map"]
    instanced = [o for o in outcomes if o.kind == "instance"]
    unresolved = [o for o in outcomes if o.kind == "unknown"]
    collisions = sorted({o.old_zone_id for o in outcomes if o.old_zone_id in tables.ui_maps})
    lines = [
        f"# {title}",
        "",
        f"Blizzard tables: build {tables.build} (`scrapper/reference/blizzard/`). Rules: `scrapper/area_map_resolver.py`.",
        "",
        "## Totals",
        "",
        f"- Records with empty `zone_name` in the input: {baseline_empty}",
        f"- Resolved to a zone uiMap: {len(resolved)} (a playable Zone or Orphan uiMap)",
    ]
    for rule, count in sorted(Counter(o.rule for o in resolved).items()):
        lines.append(f"  - {rule}: {count}")
    lines.append(
        f"- Named instance, no map (`zone_name` = instance Map name, `zoneID = {UNRESOLVED_ZONE_ID}`): {len(instanced)}"
    )
    for label, count in sorted(Counter(_area_instance_label(o.old_zone_id, tables) for o in instanced).items()):
        lines.append(f"  - {label}: {count}")
    lines.append(f"- Still unknown, now `zone_name = \"\"`, `zoneID = {UNRESOLVED_ZONE_ID}`: {len(unresolved)}")
    for reason, count in sorted(Counter(o.reason for o in unresolved).items()):
        lines.append(f"  - {reason}: {count}")
    lines.append(f"- Records with empty `zone_name` in the output: {len(unresolved)}")
    lines.append(
        f"- Baseline area IDs that are also real uiMapIDs (pins currently shown on the wrong map): "
        f"{len(collisions)} IDs, {sum(1 for o in outcomes if o.old_zone_id in tables.ui_maps)} records"
    )
    for area_id in collisions:
        lines.append(f"  - {area_id}: area \"{_area_name(area_id, tables)}\" vs uiMap \"{tables.ui_maps[area_id].name}\"")
    lines += [
        "",
        "## Records without a map, by instance type of the area's map",
        "",
        "InstanceType of the Map row named by the area's ContinentID (0 open world, 1 party, 2 raid, 3 pvp,",
        "4 arena, 5 scenario). The addon never shows pins inside instances. Non-zero types are named",
        "instance records; type 0 and unknown areas stay unknown.",
        "",
        "| Map instance type | Records | Areas (records) |",
        "|---|---|---|",
    ]
    by_instance: dict[str, list[AreaResolution]] = {}
    for o in instanced + unresolved:
        by_instance.setdefault(_area_instance_label(o.old_zone_id, tables), []).append(o)
    for label, items in sorted(by_instance.items(), key=lambda kv: (-len(kv[1]), kv[0])):
        areas = Counter(o.old_zone_id for o in items)
        area_text = ", ".join(f"{a} {_md(_area_name(a, tables))} ({n})" for a, n in sorted(areas.items()))
        lines.append(f"| {label} | {len(items)} | {area_text} |")
    lines += [
        "",
        "## Resolved records",
        "",
        "| NpcId | Name | Old zoneID (area) | New zoneID | New zone_name | Rule | Evidence | Coordinate check |",
        "|---|---|---|---|---|---|---|---|",
    ]
    for o in sorted(resolved, key=lambda item: (item.new_zone_id, item.npc_id)):
        lines.append(
            f"| {o.npc_id} | {_md(o.name)} | {o.old_zone_id} ({_md(_area_name(o.old_zone_id, tables))}) "
            f"| {o.new_zone_id} | {_md(o.new_zone_name)} | {o.rule} | {_md(o.evidence)} | {_md(o.coords_check)} |"
        )
    lines += [
        "",
        "## Named instance records (no map)",
        "",
        "| NpcId | Name | Old zoneID (area) | New zone_name (instance Map) | Map instance type | Why no map | Evidence |",
        "|---|---|---|---|---|---|---|",
    ]
    for o in sorted(instanced, key=lambda item: (item.new_zone_name, item.old_zone_id, item.npc_id)):
        lines.append(
            f"| {o.npc_id} | {_md(o.name)} | {o.old_zone_id} ({_md(_area_name(o.old_zone_id, tables))}) "
            f"| {_md(o.new_zone_name)} | {_area_instance_label(o.old_zone_id, tables)} | {o.reason} | {_md(o.evidence)} |"
        )
    lines += [
        "",
        "## Still-unknown records",
        "",
        "| NpcId | Name | Old zoneID (area) | Map instance type | Reason | Detail |",
        "|---|---|---|---|---|---|",
    ]
    for o in sorted(unresolved, key=lambda item: (item.reason or "", item.old_zone_id, item.npc_id)):
        detail = "; ".join(part for part in (o.evidence, o.coords_check) if part)
        lines.append(
            f"| {o.npc_id} | {_md(o.name)} | {o.old_zone_id} ({_md(_area_name(o.old_zone_id, tables))}) "
            f"| {_area_instance_label(o.old_zone_id, tables)} | {o.reason} | {_md(detail)} |"
        )
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text("\n".join(lines) + "\n", encoding="utf-8")


def prepare_tables(source_dir: Path, build: str, directory: Path = REFERENCE_DIR) -> None:
    """Trim full wago.tools CSV exports into the stored offline copies and record the build."""
    directory.mkdir(parents=True, exist_ok=True)
    for table, columns in TABLE_COLUMNS.items():
        rows = _read_csv(source_dir / f"{table}.csv")
        with (directory / f"{table}.csv").open("w", encoding="utf-8", newline="") as handle:
            writer = csv.writer(handle, lineterminator="\n")
            writer.writerow(columns)
            for row in rows:
                writer.writerow([row[column] for column in columns])
    manifest = {
        "build": build,
        "source": {table: f"https://wago.tools/db2/{table}/csv?build={build}" for table in TABLE_COLUMNS},
        "columns": TABLE_COLUMNS,
        "filters": {},
    }
    (directory / "manifest.json").write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")


def main() -> int:
    parser = argparse.ArgumentParser(description="Resolve Wowhead area IDs in Data.lua to Blizzard uiMap IDs.")
    subparsers = parser.add_subparsers(dest="command", required=True)
    apply_parser = subparsers.add_parser("apply", help="write a candidate data file and a report")
    apply_parser.add_argument(
        "--kind", choices=sorted(KIND_DEFAULTS), default="pets",
        help="pets (Data.lua, default) or stable-masters (StableMastersData.lua); sets the default paths",
    )
    apply_parser.add_argument("--input", type=Path)
    apply_parser.add_argument("--output", type=Path)
    apply_parser.add_argument("--report", type=Path)
    apply_parser.add_argument("--tables", type=Path, default=REFERENCE_DIR)
    prepare_parser = subparsers.add_parser("prepare-tables", help="store trimmed copies of wago.tools CSV exports")
    prepare_parser.add_argument("--source", type=Path, required=True)
    prepare_parser.add_argument("--build", required=True)
    prepare_parser.add_argument("--tables", type=Path, default=REFERENCE_DIR)
    args = parser.parse_args()

    if args.command == "prepare-tables":
        prepare_tables(args.source, args.build, args.tables)
        print(f"Stored trimmed tables for build {args.build} in {args.tables}")
        return 0

    default_input, default_output, default_report = KIND_DEFAULTS[args.kind]
    input_path, output_path = args.input or default_input, args.output or default_output
    report_path = args.report or default_report
    if output_path.resolve() == input_path.resolve():
        parser.error("--output must differ from --input; promote the candidate by hand after review")
    tables = load_blizzard_tables(args.tables)
    baseline = input_path.read_bytes().decode("utf-8")
    if args.kind == "stable-masters":
        candidate, outcomes = apply_to_stable_masters_lua(baseline, tables)
        title = "Stable master area ID resolution report"
    else:
        candidate, outcomes = apply_to_data_lua(baseline, tables)
        title = "Area ID resolution report"
    problems = unexpected_changes(baseline, candidate)
    if problems:
        print("Refusing to write candidate; unexpected changes:\n" + "\n".join(problems[:20]))
        return 1
    output_path.parent.mkdir(parents=True, exist_ok=True)
    output_path.write_bytes(candidate.encode("utf-8"))
    baseline_empty = len(re.findall(r'\["zone_name"\] = "",', baseline))
    write_report(report_path, outcomes, tables, baseline_empty, title)
    kinds = Counter(o.kind for o in outcomes)
    print(
        f"Wrote {output_path}: {kinds['map']} resolved to a map, {kinds['instance']} named instance "
        f"(zoneID {UNRESOLVED_ZONE_ID}), {kinds['unknown']} unknown (zoneID {UNRESOLVED_ZONE_ID}); report {report_path}"
    )
    return 0


def _read_csv(path: Path) -> list[dict[str, str]]:
    with path.open(encoding="utf-8", newline="") as handle:
        return list(csv.DictReader(handle))


def _is_playable(assignment: AssignmentRow, tables: BlizzardTables) -> bool:
    ui_map = tables.ui_maps.get(assignment.ui_map_id)
    map_row = tables.maps.get(assignment.map_id)
    return (
        ui_map is not None
        and ui_map.system == UI_MAP_SYSTEM_WORLD
        and ui_map.type in (UI_MAP_TYPE_ZONE, UI_MAP_TYPE_ORPHAN)
        and not ui_map.flags & UI_MAP_FLAG_NO_WORLD_POSITIONS
        and map_row is not None
        and map_row.instance_type == MAP_INSTANCE_TYPE_OPEN_WORLD
    )


def _describe_maps(assignments: list[AssignmentRow], tables: BlizzardTables) -> str:
    labels = set()
    for assignment in assignments:
        ui_map = tables.ui_maps.get(assignment.ui_map_id)
        if ui_map is None:
            labels.add("missing")
            continue
        label = UI_MAP_TYPE_NAMES.get(ui_map.type, str(ui_map.type))
        if ui_map.system != UI_MAP_SYSTEM_WORLD:
            label += "/" + UI_MAP_SYSTEM_NAMES.get(ui_map.system, str(ui_map.system))
        elif ui_map.type in (UI_MAP_TYPE_ZONE, UI_MAP_TYPE_ORPHAN):
            # A world Zone/Orphan map was still rejected: say why.
            map_row = tables.maps.get(assignment.map_id)
            if map_row is None:
                label += " in unknown-map"
            elif map_row.instance_type != MAP_INSTANCE_TYPE_OPEN_WORLD:
                label += " in " + _instance_name(map_row.instance_type)
            elif ui_map.flags & UI_MAP_FLAG_NO_WORLD_POSITIONS:
                label += " no-world-positions"
        labels.add(label)
    return ", ".join(sorted(labels))


def _coords_check(record: PetRecord, ui_map_id: int, placed: dict[int, list[PetRecord]]) -> tuple[bool, str]:
    """Same-family proximity check; only applied when the chosen map already holds input records."""
    on_map = [other for other in placed.get(ui_map_id, []) if other.npc_id != record.npc_id]
    if not on_map:
        return True, f"not applicable (no record placed on uiMap {ui_map_id} in the input)"
    family = [other for other in on_map if other.family[0] == record.family[0]]
    if not family:
        return False, (
            f"failed: uiMap {ui_map_id} has {len(on_map)} placed records but no placed record of family "
            f"{record.family[0]}"
        )
    distances = [
        ((x - nx) ** 2 + (y - ny) ** 2) ** 0.5
        for other in family
        for x, y in record.coords
        for nx, ny in other.coords
    ]
    if not distances:
        return False, "failed: no coordinates to compare"
    best = min(distances)
    verdict = "passed" if best <= CORROBORATION_RADIUS else "failed"
    return verdict == "passed", (
        f"{verdict}: nearest same-family point {best:.1f} map units away (radius {CORROBORATION_RADIUS})"
    )


def _instance_name(instance_type: int) -> str:
    return MAP_INSTANCE_TYPE_NAMES.get(instance_type, f"instance-type-{instance_type}")


def _label(ui_map: UiMapRow) -> str:
    label = f"{ui_map.name}, {UI_MAP_TYPE_NAMES.get(ui_map.type, str(ui_map.type))}"
    if ui_map.system != UI_MAP_SYSTEM_WORLD:
        label += "/" + UI_MAP_SYSTEM_NAMES.get(ui_map.system, str(ui_map.system))
    if ui_map.flags & UI_MAP_FLAG_NO_WORLD_POSITIONS:
        label += ", NoWorldPositions"
    return label


def _map_label(map_id: int, tables: BlizzardTables) -> str:
    map_row = tables.maps.get(map_id)
    if map_row is None:
        return "no Map row"
    return f"{map_row.name}, InstanceType {map_row.instance_type} {_instance_name(map_row.instance_type)}"


def _area_instance_label(area_id: int, tables: BlizzardTables) -> str:
    area = tables.areas.get(area_id)
    if area is None:
        return "unknown area"
    map_row = tables.maps.get(area.continent_id)
    if map_row is None:
        return "no Map row"
    return f"{map_row.instance_type} {_instance_name(map_row.instance_type)}"


def _record_from_entry(header: re.Match, body: str, kind: str = "pets") -> PetRecord | StableMasterRecord:
    name = _NAME.search(body)
    family = _FAMILY.search(body)
    npc_id = _NPC_ID.search(body)
    coords_line = _COORDS_LINE.search(body)
    coords = tuple((float(x), float(y)) for x, y in _COORD.findall(coords_line.group(1))) if coords_line else ()
    if kind == "stable-masters":
        return StableMasterRecord(
            npc_id=int(npc_id.group(1)) if npc_id else 0,
            name=_lua_unescape(name.group(1)) if name else "",
            zone_name=_lua_unescape(header.group("zone_name")),
            zone_id=int(header.group("zone_id")),
            coords=coords,
            faction="",
        )
    return PetRecord(
        zone_name=_lua_unescape(header.group("zone_name")),
        zone_id=int(header.group("zone_id")),
        name=_lua_unescape(name.group(1)) if name else "",
        maxlevel=0,
        minlevel=0,
        pet_class="",
        family=(int(family.group(1)), _lua_unescape(family.group(2))) if family else (0, ""),
        display_id=0,
        npc_id=int(npc_id.group(1)) if npc_id else 0,
        coords=coords,
    )


def _allowed_zone_change(base_lines: list[str], index: int, old: str, new: str) -> bool:
    old_name, new_name = _ZONE_NAME_LINE.match(old), _ZONE_NAME_LINE.match(new)
    if old_name and new_name:
        return (
            old_name.group("value") == ""
            and old_name.group("indent") == new_name.group("indent")
            and old_name.group("eol") == new_name.group("eol")
        )
    old_id, new_id = _ZONE_ID_LINE.match(old), _ZONE_ID_LINE.match(new)
    if old_id and new_id and index > 0:
        previous = _ZONE_NAME_LINE.match(base_lines[index - 1])
        return (
            previous is not None
            and previous.group("value") == ""
            and old_id.group("indent") == new_id.group("indent")
            and old_id.group("eol") == new_id.group("eol")
        )
    return False


def _lua_unescape(value: str) -> str:
    return re.sub(r"\\(.)", r"\1", value)


def _lua_escape(value: str) -> str:
    return value.replace("\\", "\\\\").replace('"', '\\"')


def _area_name(area_id: int, tables: BlizzardTables) -> str:
    area = tables.areas.get(area_id)
    return area.name if area else "?"


def _md(value: str) -> str:
    return value.replace("|", "\\|")


if __name__ == "__main__":
    raise SystemExit(main())
