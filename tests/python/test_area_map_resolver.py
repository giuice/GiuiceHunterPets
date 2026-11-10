import re
import unittest
from pathlib import Path

from scrapper.area_map_resolver import (
    INSTANCE_NAME_RULE,
    AreaRow,
    AssignmentRow,
    BlizzardTables,
    MapRow,
    UNRESOLVED_ZONE_ID,
    UiMapRow,
    apply_to_data_lua,
    apply_to_stable_masters_lua,
    choose_zone_map,
    instance_map,
    is_unresolved,
    load_blizzard_tables,
    prepare_tables,
    resolve_pet_records,
    resolve_stable_master_records,
    unexpected_changes,
    write_report,
)
from scrapper.data_records import PetRecord, StableMasterRecord

REPO_ROOT = Path(__file__).resolve().parents[2]
FIXTURES = Path(__file__).resolve().parent / "fixtures"
# Pre-resolution records extracted from commit b381999, before the resolved candidates were promoted.
PET_AREA_FIXTURE = FIXTURES / "pet_area_records_b381999.lua"
STABLE_MASTER_AREA_FIXTURE = FIXTURES / "stable_master_area_records_b381999.lua"
_ENTRY = re.compile(r"^[ \t]*\{\n.*?^[ \t]*\},\n", re.M | re.S)


def _read_lua(path):
    return path.read_bytes().decode("utf-8")


def _entries(text):
    """Top-level record entries of a generated data file, with line endings normalised."""
    return _ENTRY.findall(text.replace("\r\n", "\n"))

ZONE, CONTINENT, DUNGEON, MICRO, ORPHAN = 3, 2, 4, 5, 6
WORLD_SYSTEM, ADVENTURE_SYSTEM, MINIMAP_SYSTEM = 0, 2, 3
OPEN_WORLD, PARTY, RAID, SCENARIO = 0, 1, 2, 5
NO_WORLD_POSITIONS = 0x80


def _tables(ui_maps, assignments, areas, maps=()):
    """Every MapID referenced by an assignment or area is an open-world map unless ``maps`` says otherwise."""
    by_area = {}
    for row in assignments:
        by_area.setdefault(row.area_id, []).append(row)
    map_rows = {row.id: row for row in maps}
    for map_id in {row.map_id for row in assignments} | {row.continent_id for row in areas}:
        map_rows.setdefault(map_id, MapRow(id=map_id, name=f"Map {map_id}", instance_type=OPEN_WORLD))
    return BlizzardTables(
        ui_maps={row.id: row for row in ui_maps},
        assignments_by_area=by_area,
        areas={row.id: row for row in areas},
        build="test",
        maps=map_rows,
    )


def _ui(map_id, name, map_type=ZONE, system=WORLD_SYSTEM, parent=0, flags=0):
    return UiMapRow(id=map_id, name=name, parent_id=parent, system=system, type=map_type, flags=flags)


def _map(map_id, instance_type, name=None):
    return MapRow(id=map_id, name=name or f"Map {map_id}", instance_type=instance_type)


def _assign(area_id, ui_map_id, order_index=0, map_id=0):
    return AssignmentRow(ui_map_id=ui_map_id, order_index=order_index, map_id=map_id, area_id=area_id)


def _area(area_id, name, parent=0, continent=0):
    return AreaRow(id=area_id, name=name, continent_id=continent, parent_area_id=parent)


def _pet(npc_id, zone_name, zone_id, family_id=3, coords=((50.0, 50.0),), name=None):
    return PetRecord(
        zone_name=zone_name,
        zone_id=zone_id,
        name=name or f"Pet {npc_id}",
        maxlevel=10,
        minlevel=1,
        pet_class="Normal",
        family=(family_id, "Spider"),
        display_id=0,
        npc_id=npc_id,
        coords=coords,
    )


class ChooseZoneMapTest(unittest.TestCase):
    def test_single_zone_assignment_is_used(self):
        tables = _tables([_ui(37, "Elwynn Forest")], [_assign(12, 37)], [_area(12, "Elwynn Forest")])

        choice, reason = choose_zone_map(12, tables)

        self.assertEqual((choice.ui_map_id, choice.name, choice.rule), (37, "Elwynn Forest", "area-assignment"))
        self.assertIsNone(reason)

    def test_lowest_order_index_wins_among_zone_maps(self):
        tables = _tables(
            [_ui(10, "Zone A"), _ui(20, "Zone B")],
            [_assign(5, 10, order_index=1), _assign(5, 20, order_index=0)],
            [_area(5, "Area")],
        )

        choice, _ = choose_zone_map(5, tables)

        self.assertEqual(choice.ui_map_id, 20)

    def test_lowest_ui_map_id_breaks_order_index_tie(self):
        tables = _tables(
            [_ui(30, "Zone B"), _ui(10, "Zone A")],
            [_assign(5, 30), _assign(5, 10)],
            [_area(5, "Area")],
        )

        choice, _ = choose_zone_map(5, tables)

        self.assertEqual(choice.ui_map_id, 10)

    def test_zone_map_preferred_over_lower_order_non_zone_maps(self):
        tables = _tables(
            [_ui(179, "Gilneas", ORPHAN), _ui(202, "Gilneas City", ZONE)],
            [_assign(5, 179, order_index=0), _assign(5, 202, order_index=3)],
            [_area(5, "Gilneas")],
        )

        choice, _ = choose_zone_map(5, tables)

        self.assertEqual(choice.ui_map_id, 202)

    def test_continent_dungeon_and_micro_maps_are_never_picked(self):
        for map_type, label in ((CONTINENT, "Continent"), (DUNGEON, "Dungeon"), (MICRO, "Micro")):
            with self.subTest(map_type=label):
                tables = _tables([_ui(99, "Map", map_type)], [_assign(5, 99)], [_area(5, "Area")])

                choice, reason = choose_zone_map(5, tables)

                self.assertIsNone(choice)
                self.assertEqual(reason, f"no-zone-map ({label})")

    def test_zone_maps_outside_the_world_system_are_never_picked(self):
        # System 2 maps (adventure/mission-table copies such as uiMap 1256) are not player maps.
        tables = _tables(
            [_ui(1271, "Gilneas", ZONE, ADVENTURE_SYSTEM)],
            [_assign(5, 1271)],
            [_area(5, "Gilneas")],
        )

        choice, reason = choose_zone_map(5, tables)

        self.assertIsNone(choice)
        self.assertEqual(reason, "no-zone-map (Zone/adventure)")

    def test_area_without_assignment_walks_up_to_parent_area(self):
        tables = _tables(
            [_ui(2025, "Thaldraszus")],
            [_assign(13647, 2025)],
            [_area(13802, "Tyrhold Reservoir", parent=13647), _area(13647, "Thaldraszus")],
        )

        choice, _ = choose_zone_map(13802, tables)

        self.assertEqual((choice.ui_map_id, choice.rule), (2025, "parent-area-assignment"))

    def test_area_with_own_non_zone_map_does_not_walk_up(self):
        # Frostwall has its own orphan map; its coordinates belong to that map, not the parent zone.
        tables = _tables(
            [_ui(590, "Frostwall", ORPHAN, flags=0x8 | 0x4 | 0x1), _ui(525, "Frostfire Ridge")],
            [_assign(7004, 590, map_id=1116), _assign(6720, 525, map_id=1116)],
            [_area(7004, "Frostwall", parent=6720, continent=1116), _area(6720, "Frostfire Ridge", continent=1116)],
        )

        choice, reason = choose_zone_map(7004, tables)

        self.assertEqual((choice.ui_map_id, choice.name, choice.rule), (590, "Frostwall", "orphan-area-assignment"))
        self.assertIsNone(reason)

    def test_area_with_only_unplayable_maps_does_not_walk_up(self):
        # Zul'Aman's own orphan map is a dungeon instance; the parent zone must not be used instead.
        tables = _tables(
            [_ui(333, "Zul'Aman", ORPHAN), _ui(95, "Ghostlands")],
            [_assign(3805, 333, map_id=568), _assign(3433, 95, map_id=530)],
            [_area(3805, "Zul'Aman", parent=3433, continent=568), _area(3433, "Ghostlands", continent=530)],
            maps=[_map(568, PARTY)],
        )

        choice, reason = choose_zone_map(3805, tables)

        self.assertIsNone(choice)
        self.assertEqual(reason, "no-zone-map (Orphan in party)")


class OrphanMapRuleTest(unittest.TestCase):
    def test_world_orphan_on_open_world_map_is_used(self):
        tables = _tables(
            [_ui(338, "Molten Front", ORPHAN)],
            [_assign(5733, 338, map_id=861)],
            [_area(5733, "Molten Front", continent=861)],
        )

        choice, reason = choose_zone_map(5733, tables)

        self.assertEqual((choice.ui_map_id, choice.name, choice.rule), (338, "Molten Front", "orphan-area-assignment"))
        self.assertIsNone(reason)
        self.assertIn("uiMap 338", choice.evidence)
        self.assertIn("Map 861", choice.evidence)

    def test_orphan_on_instance_maps_is_rejected(self):
        for instance_type, label in ((PARTY, "party"), (RAID, "raid"), (SCENARIO, "scenario")):
            with self.subTest(instance=label):
                tables = _tables(
                    [_ui(99, "Instance", ORPHAN)],
                    [_assign(5, 99, map_id=700)],
                    [_area(5, "Area", continent=700)],
                    maps=[_map(700, instance_type)],
                )

                choice, reason = choose_zone_map(5, tables)

                self.assertIsNone(choice)
                self.assertEqual(reason, f"no-zone-map (Orphan in {label})")

    def test_zone_on_instance_map_is_rejected(self):
        tables = _tables(
            [_ui(99, "Scenario zone")],
            [_assign(5, 99, map_id=700)],
            [_area(5, "Area", continent=700)],
            maps=[_map(700, SCENARIO)],
        )

        choice, reason = choose_zone_map(5, tables)

        self.assertIsNone(choice)
        self.assertEqual(reason, "no-zone-map (Zone in scenario)")

    def test_assignment_to_unknown_map_row_is_rejected(self):
        tables = _tables([_ui(99, "Orphan", ORPHAN)], [_assign(5, 99, map_id=700)], [_area(5, "Area", continent=700)])
        del tables.maps[700]

        choice, reason = choose_zone_map(5, tables)

        self.assertIsNone(choice)
        self.assertEqual(reason, "no-zone-map (Orphan in unknown-map)")

    def test_orphan_without_world_positions_is_rejected(self):
        # UIMapFlag 0x80 NoWorldPositions: the map cannot show where a character stands (e.g. The North Sea 1726).
        tables = _tables(
            [_ui(1726, "The North Sea", ORPHAN, flags=NO_WORLD_POSITIONS)],
            [_assign(5, 1726, map_id=2175)],
            [_area(5, "Area", continent=2175)],
        )

        choice, reason = choose_zone_map(5, tables)

        self.assertIsNone(choice)
        self.assertEqual(reason, "no-zone-map (Orphan no-world-positions)")

    def test_orphan_outside_world_system_is_rejected(self):
        # System 3 (Minimap) orphan copies, such as the Torghast floor maps, are not world maps.
        tables = _tables(
            [_ui(1716, "Torghast - Map Floor 22", ORPHAN, MINIMAP_SYSTEM)],
            [_assign(5, 1716)],
            [_area(5, "Area")],
        )

        choice, reason = choose_zone_map(5, tables)

        self.assertIsNone(choice)
        self.assertEqual(reason, "no-zone-map (Orphan/minimap)")

    def test_world_orphan_beats_adventure_zone(self):
        # Gilneas area 4714: orphan 179 (world) and adventure-map zone 1271; only 179 is a player map.
        tables = _tables(
            [_ui(179, "Gilneas", ORPHAN, flags=6), _ui(1271, "Gilneas", ZONE, ADVENTURE_SYSTEM)],
            [_assign(4714, 1271, order_index=0, map_id=654), _assign(4714, 179, order_index=1, map_id=654)],
            [_area(4714, "Gilneas", continent=654)],
        )

        choice, _ = choose_zone_map(4714, tables)

        self.assertEqual((choice.ui_map_id, choice.rule), (179, "orphan-area-assignment"))

    def test_zone_preferred_over_orphan_even_with_higher_order_index(self):
        tables = _tables(
            [_ui(10, "Orphan", ORPHAN), _ui(20, "Zone")],
            [_assign(5, 10, order_index=0), _assign(5, 20, order_index=9)],
            [_area(5, "Area")],
        )

        choice, _ = choose_zone_map(5, tables)

        self.assertEqual((choice.ui_map_id, choice.rule), (20, "area-assignment"))

    def test_orphans_ordered_by_order_index_then_ui_map_id(self):
        tables = _tables(
            [_ui(30, "Orphan C", ORPHAN), _ui(20, "Orphan B", ORPHAN), _ui(10, "Orphan A", ORPHAN)],
            [_assign(5, 30, order_index=0), _assign(5, 20, order_index=1), _assign(5, 10, order_index=1)],
            [_area(5, "Area")],
        )
        self.assertEqual(choose_zone_map(5, tables)[0].ui_map_id, 30)

        tied = _tables(
            [_ui(20, "Orphan B", ORPHAN), _ui(10, "Orphan A", ORPHAN)],
            [_assign(5, 20), _assign(5, 10)],
            [_area(5, "Area")],
        )
        self.assertEqual(choose_zone_map(5, tied)[0].ui_map_id, 10)

    def test_parent_area_with_orphan_map_is_used(self):
        tables = _tables(
            [_ui(378, "The Wandering Isle", ORPHAN)],
            [_assign(5736, 378, map_id=860)],
            [_area(5826, "Subzone", parent=5736, continent=860), _area(5736, "The Wandering Isle", continent=860)],
        )

        choice, _ = choose_zone_map(5826, tables)

        self.assertEqual((choice.ui_map_id, choice.rule), (378, "orphan-parent-area-assignment"))


class MapLevelFallbackTest(unittest.TestCase):
    def _exiles_reach(self, extra_maps=(), extra_assignments=(), instance_type=OPEN_WORLD):
        return _tables(
            [
                _ui(1409, "Exile's Reach", ORPHAN),
                _ui(1726, "The North Sea", ORPHAN, flags=NO_WORLD_POSITIONS),
                _ui(1727, "The North Sea", ORPHAN, flags=NO_WORLD_POSITIONS),
                *extra_maps,
            ],
            [
                _assign(0, 1409, map_id=2175),
                _assign(0, 1726, map_id=2175),
                _assign(0, 1727, map_id=2175),
                *extra_assignments,
            ],
            [_area(10424, "Exile's Reach", continent=2175)],
            maps=[_map(2175, instance_type)],
        )

    def test_single_playable_map_of_the_area_map_is_used(self):
        choice, reason = choose_zone_map(10424, self._exiles_reach())

        self.assertEqual((choice.ui_map_id, choice.name, choice.rule), (1409, "Exile's Reach", "map-level-assignment"))
        self.assertIsNone(reason)
        self.assertIn("Map 2175", choice.evidence)
        self.assertIn("1726", choice.evidence)  # excluded maps are named

    def test_several_playable_maps_leave_the_record_unresolved(self):
        tables = self._exiles_reach(
            extra_maps=[_ui(1609, "Darkmaul Citadel", ORPHAN)], extra_assignments=[_assign(0, 1609, map_id=2175)]
        )

        choice, reason = choose_zone_map(10424, tables)

        self.assertIsNone(choice)
        self.assertEqual(reason, "map-level-ambiguous")

    def test_instance_map_is_never_used(self):
        # Arathi warfront: a single orphan map, but Map 1876 is a scenario instance.
        choice, reason = choose_zone_map(10424, self._exiles_reach(instance_type=SCENARIO))

        self.assertIsNone(choice)
        self.assertEqual(reason, "no-assignment")

    def test_area_rows_on_the_same_map_also_count(self):
        tables = self._exiles_reach(
            extra_maps=[_ui(1610, "Other", ORPHAN)], extra_assignments=[_assign(777, 1610, map_id=2175)]
        )

        self.assertEqual(choose_zone_map(10424, tables)[1], "map-level-ambiguous")

    def test_parent_area_assignment_wins_over_map_level(self):
        tables = self._exiles_reach(
            extra_maps=[_ui(1500, "Parent zone")], extra_assignments=[_assign(10423, 1500, map_id=2175)]
        )
        tables.areas[10424] = _area(10424, "Exile's Reach", parent=10423, continent=2175)
        tables.areas[10423] = _area(10423, "Parent", continent=2175)

        choice, _ = choose_zone_map(10424, tables)

        self.assertEqual((choice.ui_map_id, choice.rule), (1500, "parent-area-assignment"))

    def test_area_with_own_rows_never_falls_back_to_map_level(self):
        tables = self._exiles_reach(
            extra_maps=[_ui(16, "Dungeon map", DUNGEON)], extra_assignments=[_assign(10424, 16, map_id=2175)]
        )

        choice, reason = choose_zone_map(10424, tables)

        self.assertIsNone(choice)
        self.assertEqual(reason, "no-zone-map (Dungeon)")

    def test_area_without_any_assignment_in_chain_is_unresolved(self):
        tables = _tables([], [], [_area(1583, "Blackrock Spire")])

        choice, reason = choose_zone_map(1583, tables)

        self.assertIsNone(choice)
        self.assertEqual(reason, "no-assignment")

    def test_unknown_area_is_unresolved(self):
        tables = _tables([], [], [])

        choice, reason = choose_zone_map(424242, tables)

        self.assertIsNone(choice)
        self.assertEqual(reason, "unknown-area")


class ResolvePetRecordsTest(unittest.TestCase):
    def setUp(self):
        self.tables = _tables(
            [_ui(37, "Elwynn Forest"), _ui(590, "Frostwall", ORPHAN), _ui(333, "Zul'Aman", ORPHAN)],
            [_assign(12, 37), _assign(7004, 590, map_id=1116), _assign(3805, 333, map_id=568)],
            [
                _area(12, "Elwynn Forest"),
                _area(7004, "Frostwall", continent=1116),
                _area(3805, "Zul'Aman", continent=568),
                _area(1583, "Blackrock Spire", continent=229),
                _area(9439, "Arathi Highlands", continent=1876),
                _area(5555, "Open world area without map", continent=999),
            ],
            maps=[
                _map(568, PARTY, "Zul'Aman"),
                _map(229, PARTY, "Lower Blackrock Spire"),
                _map(1876, SCENARIO, "Warfronts Arathi - Horde"),
            ],
        )

    def test_resolved_record_takes_map_id_and_english_map_name(self):
        neighbour = _pet(1, "Elwynn Forest", 37, coords=((40.0, 20.5),))
        orphan = _pet(2, "", 12, coords=((40.0, 20.0),))

        records, outcomes = resolve_pet_records([neighbour, orphan], self.tables)

        resolved = next(r for r in records if r.npc_id == 2)
        self.assertEqual((resolved.zone_name, resolved.zone_id), ("Elwynn Forest", 37))
        self.assertEqual(outcomes[0].rule, "area-assignment")
        self.assertEqual(outcomes[0].old_zone_id, 12)

    def test_uncorroborated_coordinates_leave_record_unresolved(self):
        # Same family exists on the map but nowhere near: the coordinates may belong to a cave floor.
        neighbour = _pet(1, "Elwynn Forest", 37, coords=((60.0, 50.0),))
        orphan = _pet(2, "", 12, coords=((40.0, 20.0),))

        records, outcomes = resolve_pet_records([neighbour, orphan], self.tables)

        unresolved = next(r for r in records if r.npc_id == 2)
        self.assertTrue(is_unresolved(unresolved))
        self.assertEqual(outcomes[0].reason, "coords-uncorroborated")

    def test_other_family_nearby_does_not_corroborate(self):
        neighbour = _pet(1, "Elwynn Forest", 37, family_id=5, coords=((40.0, 20.0),))
        orphan = _pet(2, "", 12, family_id=3, coords=((40.0, 20.0),))

        _, outcomes = resolve_pet_records([neighbour, orphan], self.tables)

        self.assertEqual(outcomes[0].reason, "coords-uncorroborated")

    def test_same_family_check_applies_on_zone_map_without_that_family(self):
        # The zone already has records, so the check runs; no record of the family means no corroboration.
        neighbour = _pet(1, "Elwynn Forest", 37, family_id=5, coords=((60.0, 50.0),))
        orphan = _pet(2, "", 12, family_id=3, coords=((60.0, 50.0),))

        _, outcomes = resolve_pet_records([neighbour, orphan], self.tables)

        self.assertEqual(outcomes[0].reason, "coords-uncorroborated")
        self.assertIn("no placed record of family 3", outcomes[0].coords_check)

    def test_corroboration_not_applicable_on_map_without_placed_records(self):
        record = _pet(2, "", 7004, coords=((10.0, 10.0),))

        records, outcomes = resolve_pet_records([record], self.tables)

        self.assertEqual((records[0].zone_name, records[0].zone_id), ("Frostwall", 590))
        self.assertEqual(outcomes[0].rule, "orphan-area-assignment")
        self.assertTrue(outcomes[0].coords_check.startswith("not applicable"))

    def test_records_resolved_in_the_same_run_do_not_enable_the_check(self):
        first = _pet(2, "", 7004, coords=((10.0, 10.0),))
        second = _pet(3, "", 7004, coords=((90.0, 90.0),))

        records, outcomes = resolve_pet_records([first, second], self.tables)

        self.assertEqual([r.zone_id for r in records], [590, 590])
        self.assertTrue(all(o.coords_check.startswith("not applicable") for o in outcomes))

    def test_orphan_map_with_placed_records_applies_the_check(self):
        neighbour = _pet(1, "Frostwall", 590, coords=((30.0, 30.0),))
        near = _pet(2, "", 7004, coords=((30.5, 30.5),))
        far = _pet(3, "", 7004, coords=((80.0, 80.0),))

        _, outcomes = resolve_pet_records([neighbour, near, far], self.tables)

        self.assertEqual(outcomes[0].rule, "orphan-area-assignment")
        self.assertTrue(outcomes[0].coords_check.startswith("passed"))
        self.assertEqual(outcomes[1].reason, "coords-uncorroborated")
        self.assertTrue(outcomes[1].coords_check.startswith("failed"))

    def test_instance_area_gets_the_instance_map_name_and_no_map(self):
        orphan = _pet(2, "", 3805)

        records, outcomes = resolve_pet_records([orphan], self.tables)

        self.assertEqual((records[0].zone_name, records[0].zone_id), ("Zul'Aman", UNRESOLVED_ZONE_ID))
        self.assertFalse(is_unresolved(records[0]))
        self.assertEqual((outcomes[0].rule, outcomes[0].kind), (INSTANCE_NAME_RULE, "instance"))
        self.assertEqual(outcomes[0].reason, "no-zone-map (Orphan in party)")  # why there is no map
        self.assertEqual(outcomes[0].old_zone_id, 3805)
        self.assertIn("Map 568", outcomes[0].evidence)

    def test_instance_name_comes_from_the_map_row_not_the_area(self):
        # Area 1583 "Blackrock Spire" has no assignment row; its Map 229 is the instance.
        # A scenario area named after an open-world zone also takes its Map name.
        records, outcomes = resolve_pet_records([_pet(2, "", 1583), _pet(3, "", 9439)], self.tables)

        self.assertEqual([(r.zone_name, r.zone_id) for r in records],
                         [("Lower Blackrock Spire", 0), ("Warfronts Arathi - Horde", 0)])
        self.assertEqual([o.reason for o in outcomes], ["no-assignment", "no-assignment"])
        self.assertTrue(all(o.kind == "instance" for o in outcomes))

    def test_open_world_area_without_map_stays_unknown(self):
        records, outcomes = resolve_pet_records([_pet(2, "", 5555)], self.tables)

        self.assertEqual((records[0].zone_name, records[0].zone_id), ("", UNRESOLVED_ZONE_ID))
        self.assertTrue(is_unresolved(records[0]))
        self.assertEqual((outcomes[0].rule, outcomes[0].kind), (None, "unknown"))

    def test_unknown_area_stays_unknown(self):
        records, outcomes = resolve_pet_records([_pet(2, "", 424242)], self.tables)

        self.assertTrue(is_unresolved(records[0]))
        self.assertEqual((outcomes[0].reason, outcomes[0].kind), ("unknown-area", "unknown"))

    def test_instance_named_record_is_stable_and_never_placed(self):
        # A record already named after its instance (zoneID 0) is left alone and does not count as
        # placed on a map for the coordinate check.
        named = _pet(1, "Zul'Aman", UNRESOLVED_ZONE_ID, coords=((40.0, 20.0),))
        orphan = _pet(2, "", 12, coords=((40.0, 20.0),))

        records, outcomes = resolve_pet_records([named, orphan], self.tables)

        self.assertEqual(records[0], named)
        self.assertEqual([o.npc_id for o in outcomes], [2])
        self.assertTrue(outcomes[0].coords_check.startswith("not applicable"))

    def test_instance_map_helper(self):
        self.assertEqual(instance_map(3805, self.tables).name, "Zul'Aman")
        self.assertIsNone(instance_map(12, self.tables))  # open world
        self.assertIsNone(instance_map(424242, self.tables))  # unknown area

    def test_records_with_zone_name_are_untouched(self):
        record = _pet(1, "Elwynn Forest", 37)

        records, outcomes = resolve_pet_records([record], self.tables)

        self.assertEqual(records, [record])
        self.assertEqual(outcomes, [])

    def test_already_unresolved_record_is_stable(self):
        record = _pet(2, "", UNRESOLVED_ZONE_ID)

        records, outcomes = resolve_pet_records([record], self.tables)

        self.assertEqual(records, [record])
        self.assertEqual(outcomes, [])

    def test_is_unresolved_requires_both_markers(self):
        self.assertTrue(is_unresolved(_pet(1, "", 0)))
        self.assertFalse(is_unresolved(_pet(1, "", 12)))
        self.assertFalse(is_unresolved(_pet(1, "Elwynn Forest", 37)))


SAMPLE_LUA = (
    "GHP.pet_by_zones = {\r\n"
    "    {\r\n"
    '        ["zone_name"] = "Elwynn Forest",\r\n'
    '        ["zoneID"] = 37,\r\n'
    '        ["name"] = "Neighbour",\r\n'
    '        ["maxlevel"] = 10,\r\n'
    '        ["minlevel"] = 1,\r\n'
    '        ["class"] = "Normal",\r\n'
    '        ["family"] = { 3, "Spider" },\r\n'
    '        ["displayId"] = 0,\r\n'
    '        ["NpcId"] = 1,\r\n'
    '        ["coords"] = { { 40.2, 20.2 } },\r\n'
    "    },\r\n"
    "    {\r\n"
    '        ["zone_name"] = "",\r\n'
    '        ["zoneID"] = 12,\r\n'
    '        ["name"] = "Fixable",\r\n'
    '        ["maxlevel"] = 10,\r\n'
    '        ["minlevel"] = 1,\r\n'
    '        ["class"] = "Rare",\r\n'
    '        ["family"] = { 3, "Spider" },\r\n'
    '        ["displayId"] = 0,\r\n'
    '        ["NpcId"] = 2,\r\n'
    '        ["coords"] = { { 40, 20 }, { 41, 21 } },\r\n'
    "    },\r\n"
    "    {\r\n"
    '        ["zone_name"] = "",\r\n'
    '        ["zoneID"] = 3805,\r\n'
    '        ["name"] = "Amani \\"Pet\\"",\r\n'
    '        ["maxlevel"] = 10,\r\n'
    '        ["minlevel"] = 1,\r\n'
    '        ["class"] = "Normal",\r\n'
    '        ["family"] = { 3, "Spider" },\r\n'
    '        ["displayId"] = 0,\r\n'
    '        ["NpcId"] = 3,\r\n'
    '        ["coords"] = { { 10, 10 } },\r\n'
    "    },\r\n"
    "}\r\n"
)


class ApplyToDataLuaTest(unittest.TestCase):
    def setUp(self):
        self.tables = _tables(
            [_ui(37, "Elwynn Forest"), _ui(333, "Zul'Aman", ORPHAN)],
            [_assign(12, 37), _assign(3805, 333, map_id=568)],
            [_area(12, "Elwynn Forest"), _area(3805, "Zul'Aman", continent=568), _area(5555, "Nowhere", continent=999)],
            maps=[_map(568, PARTY, "Zul'Aman")],
        )

    def test_rewrites_only_zone_lines_of_area_records(self):
        candidate, outcomes = apply_to_data_lua(SAMPLE_LUA, self.tables)

        self.assertIn('        ["zone_name"] = "Elwynn Forest",\r\n        ["zoneID"] = 37,\r\n        ["name"] = "Fixable"', candidate)
        self.assertIn('        ["zone_name"] = "Zul\'Aman",\r\n        ["zoneID"] = 0,\r\n        ["name"] = "Amani', candidate)
        self.assertEqual([(o.npc_id, o.new_zone_id, o.kind) for o in outcomes], [(2, 37, "map"), (3, 0, "instance")])
        self.assertEqual(unexpected_changes(SAMPLE_LUA, candidate), [])
        self.assertEqual(candidate.count("\r\n"), SAMPLE_LUA.count("\r\n"))

    def test_unknown_open_world_record_keeps_an_empty_zone_name(self):
        lua = SAMPLE_LUA.replace('["zoneID"] = 3805,', '["zoneID"] = 5555,')

        candidate, outcomes = apply_to_data_lua(lua, self.tables)

        self.assertIn('        ["zone_name"] = "",\r\n        ["zoneID"] = 0,\r\n        ["name"] = "Amani', candidate)
        self.assertEqual(outcomes[1].kind, "unknown")
        self.assertEqual(unexpected_changes(lua, candidate), [])

    def test_instance_name_with_quotes_is_escaped(self):
        tables = _tables(
            [], [], [_area(3805, "Area", continent=568)], maps=[_map(568, RAID, 'The "Quoted" Vault')]
        )

        candidate, _ = apply_to_data_lua(SAMPLE_LUA, tables)

        self.assertIn('["zone_name"] = "The \\"Quoted\\" Vault",', candidate)
        self.assertEqual(unexpected_changes(SAMPLE_LUA, candidate), [])

    def test_unexpected_changes_flags_edits_outside_area_records(self):
        tampered = SAMPLE_LUA.replace('["zoneID"] = 37,', '["zoneID"] = 38,', 1)

        problems = unexpected_changes(SAMPLE_LUA, tampered)

        self.assertEqual(len(problems), 1)

    def test_unexpected_changes_flags_non_zone_fields(self):
        tampered = SAMPLE_LUA.replace('["name"] = "Fixable"', '["name"] = "Fixed"')

        self.assertEqual(len(unexpected_changes(SAMPLE_LUA, tampered)), 1)

    def test_apply_is_idempotent(self):
        candidate, _ = apply_to_data_lua(SAMPLE_LUA, self.tables)

        again, outcomes = apply_to_data_lua(candidate, self.tables)

        self.assertEqual(again, candidate)
        self.assertEqual(outcomes, [])


class BuildIntegrationTest(unittest.TestCase):
    def test_validator_accepts_no_map_records_with_or_without_instance_name(self):
        from scrapper.lua_export import validate_pet_records, validate_stable_master_records

        self.assertEqual(validate_pet_records([_pet(1, "", UNRESOLVED_ZONE_ID)]), [])
        self.assertEqual(validate_pet_records([_pet(1, "Zul'Aman", UNRESOLVED_ZONE_ID)]), [])
        self.assertEqual(
            validate_stable_master_records(
                [StableMasterRecord(1, "Stable", "", UNRESOLVED_ZONE_ID, ((1.0, 1.0),), "Neutral"),
                 StableMasterRecord(2, "Stable", "Karazhan", UNRESOLVED_ZONE_ID, ((1.0, 1.0),), "Neutral")]
            ),
            [],
        )

    def test_baseline_loader_keeps_no_map_records(self):
        import tempfile

        from scrapper.existing_pet_data import load_existing_pet_records

        lua = (
            SAMPLE_LUA.replace('["zone_name"] = "",\r\n        ["zoneID"] = 3805,', '["zone_name"] = "Zul\'Aman",\r\n        ["zoneID"] = 0,')
            .replace('["zoneID"] = 12,', '["zoneID"] = 0,')
            .replace('        ["zoneID"] = 37,\r\n', "")
        )
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "Data.lua"
            path.write_text(lua, encoding="utf-8")

            records, summary = load_existing_pet_records(path)

        self.assertTrue(is_unresolved(records[2]))  # location unknown
        self.assertEqual((records[3].zone_name, records[3].zone_id), ("Zul'Aman", 0))  # named instance
        self.assertNotIn(1, records)  # an entry without zoneID is dropped
        self.assertEqual(summary.dropped_no_zone, 1)

    def test_stable_master_build_step_resolves_area_records_and_writes_report(self):
        import tempfile
        from unittest.mock import patch

        from scrapper import refresh_data

        tables = _tables(
            [_ui(37, "Elwynn Forest")],
            [_assign(12, 37)],
            [_area(12, "Elwynn Forest"), _area(3457, "Karazhan", continent=532)],
            maps=[_map(532, RAID, "Karazhan")],
        )
        records = [
            StableMasterRecord(1, "Placed", "Elwynn Forest", 37, ((10.0, 10.0),), "Alliance"),
            StableMasterRecord(2, "Area", "", 12, ((90.0, 90.0),), "Alliance"),
            StableMasterRecord(3, "Raid", "", 3457, ((5.0, 5.0),), "Neutral"),
        ]
        with tempfile.TemporaryDirectory() as directory, patch.object(
            refresh_data, "load_blizzard_tables", return_value=tables
        ):
            resolved = refresh_data._resolve_stable_master_area_ids(records, Path(directory))
            report = (Path(directory) / "stable-master-area-resolution.md").read_text(encoding="utf-8")

        self.assertEqual([(r.zone_name, r.zone_id) for r in resolved], [("Elwynn Forest", 37), ("Elwynn Forest", 37), ("Karazhan", 0)])
        self.assertIn("# Stable master area ID resolution report", report)
        self.assertIn("Named instance, no map (`zone_name` = instance Map name, `zoneID = 0`): 1", report)

    def test_build_step_resolves_area_records_and_writes_report(self):
        import tempfile
        from unittest.mock import patch

        from scrapper import refresh_data

        tables = _tables([_ui(37, "Elwynn Forest")], [_assign(12, 37)], [_area(12, "Elwynn Forest")])
        records = [_pet(1, "Elwynn Forest", 37, coords=((40.0, 20.0),)), _pet(2, "", 12), _pet(3, "", 1583)]
        records[1] = PetRecord(**{**records[1].__dict__, "coords": ((40.5, 20.5),)})
        with tempfile.TemporaryDirectory() as directory, patch.object(
            refresh_data, "load_blizzard_tables", return_value=tables
        ):
            resolved = refresh_data._resolve_area_ids(records, Path(directory))
            report = (Path(directory) / "pet-area-resolution.md").read_text(encoding="utf-8")

        self.assertEqual([(r.zone_name, r.zone_id) for r in resolved], [("Elwynn Forest", 37), ("Elwynn Forest", 37), ("", 0)])
        self.assertIn("Resolved to a zone uiMap: 1", report)
        self.assertIn("unknown-area", report)


class ReportAndTablesTest(unittest.TestCase):
    def test_report_lists_rule_evidence_and_coords_check_per_record(self):
        import tempfile

        tables = _tables(
            [_ui(338, "Molten Front", ORPHAN), _ui(333, "Zul'Aman", ORPHAN)],
            [_assign(5733, 338, map_id=861), _assign(3805, 333, map_id=568)],
            [_area(5733, "Molten Front", continent=861), _area(3805, "Zul'Aman", continent=568)],
            maps=[_map(568, PARTY, "Zul'Aman")],
        )
        _, outcomes = resolve_pet_records([_pet(1, "", 5733), _pet(2, "", 3805)], tables)
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "report.md"
            write_report(path, outcomes, tables, 2)
            report = path.read_text(encoding="utf-8")

        resolved_row = next(line for line in report.splitlines() if line.startswith("| 1 |"))
        self.assertIn("orphan-area-assignment", resolved_row)
        self.assertIn("uiMap 338", resolved_row)
        self.assertIn("not applicable", resolved_row)
        instance_row = next(line for line in report.splitlines() if line.startswith("| 2 |"))
        self.assertIn("| Zul'Aman | 1 party | no-zone-map (Orphan in party) |", instance_row)
        self.assertIn("party", report.split("## Records without a map, by instance type")[1])
        self.assertIn("- Named instance, no map (`zone_name` = instance Map name, `zoneID = 0`): 1", report)
        self.assertIn("- Still unknown, now `zone_name = \"\"`, `zoneID = 0`: 0", report)
        self.assertIn("## Named instance records (no map)", report)
        self.assertIn("## Still-unknown records", report)

    def test_report_lists_still_unknown_records_with_area_names(self):
        import tempfile

        tables = _tables([], [], [_area(9698, "Saltstone Mine", continent=0)])
        _, outcomes = resolve_pet_records([_pet(7, "", 9698, name="Mine Beast")], tables)
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "report.md"
            write_report(path, outcomes, tables, 1)
            report = path.read_text(encoding="utf-8")

        unknown_section = report.split("## Still-unknown records")[1]
        self.assertIn("| 7 | Mine Beast | 9698 (Saltstone Mine) | 0 open world | no-assignment |", unknown_section)

    def test_prepare_tables_keeps_map_level_rows_flags_and_instance_types(self):
        import csv
        import tempfile

        with tempfile.TemporaryDirectory() as directory:
            source, target = Path(directory) / "src", Path(directory) / "out"
            source.mkdir()
            (source / "UiMap.csv").write_text(
                "Name_lang,ID,ParentUiMapID,Flags,System,Type,Extra\nExile's Reach,1409,0,0,0,6,x\n", encoding="utf-8"
            )
            (source / "UiMapAssignment.csv").write_text(
                "Region_0,ID,UiMapID,OrderIndex,MapID,AreaID\n1,7,1409,0,2175,0\n1,8,1409,0,2175,10424\n",
                encoding="utf-8",
            )
            (source / "AreaTable.csv").write_text(
                "ID,ZoneName,AreaName_lang,ContinentID,ParentAreaID\n10424,x,Exile's Reach,2175,0\n", encoding="utf-8"
            )
            (source / "Map.csv").write_text(
                "ID,Directory,MapName_lang,InstanceType,Other\n2175,d,Exile's Reach,0,z\n", encoding="utf-8"
            )

            prepare_tables(source, "1.2.3.4", target)
            tables = load_blizzard_tables(target)
            with (target / "UiMapAssignment.csv").open(encoding="utf-8", newline="") as handle:
                rows = list(csv.DictReader(handle))

        self.assertEqual(len(rows), 2)
        self.assertEqual(tables.maps[2175].instance_type, 0)
        self.assertEqual(tables.ui_maps[1409].flags, 0)
        self.assertEqual(choose_zone_map(10424, tables)[0].rule, "orphan-area-assignment")


class PreResolutionDataTest(unittest.TestCase):
    """Runs the transformation over the pre-resolution fixture and the stored Blizzard tables.

    The fixture holds the 341 area-ID records of Data.lua at b381999 and the placed records the
    coordinate check reads, so the outcomes match a run over that whole file.
    """

    @classmethod
    def setUpClass(cls):
        cls.baseline = _read_lua(PET_AREA_FIXTURE)
        cls.tables = load_blizzard_tables()
        cls.candidate, cls.outcomes = apply_to_data_lua(cls.baseline, cls.tables)

    def test_fixture_resolution_totals(self):
        self.assertEqual(len(self.outcomes), 341)
        kinds = [o.kind for o in self.outcomes]
        self.assertEqual(
            (kinds.count("map"), kinds.count("instance"), kinds.count("unknown")), (138, 158, 45)
        )

    def test_shipped_data_lua_carries_the_resolved_records(self):
        shipped = set(_entries(_read_lua(REPO_ROOT / "Data.lua")))
        resolved = _entries(self.candidate)
        self.assertEqual(len(resolved), 574)
        self.assertEqual([entry for entry in resolved if entry not in shipped], [])

    def test_stored_tables_record_their_build(self):
        self.assertRegex(self.tables.build, r"^\d+\.\d+\.\d+\.\d+$")

    def test_candidate_changes_only_zone_fields_of_area_records(self):
        self.assertEqual(unexpected_changes(self.baseline, self.candidate), [])
        self.assertEqual(len(self.candidate.splitlines(True)), len(self.baseline.splitlines(True)))

    def test_every_area_record_is_resolved_or_marked_no_map(self):
        baseline_area_records = len(re.findall(r'\["zone_name"\] = "",', self.baseline))
        self.assertEqual(len(self.outcomes), baseline_area_records)
        leftovers = re.findall(r'\["zone_name"\] = "",\r?\n\s*\["zoneID"\] = (\d+),', self.candidate)
        self.assertTrue(all(value == "0" for value in leftovers))

    def test_known_cave_floor_record_is_not_pinned_on_the_zone(self):
        # Mother Fang lives in Jasperlode Mine; her Wowhead coords are on the mine floor map, not Elwynn.
        outcome = next(o for o in self.outcomes if o.npc_id == 471)
        self.assertEqual(outcome.reason, "coords-uncorroborated")

    def _shipped_outcome(self, npc_id):
        return next(o for o in self.outcomes if o.npc_id == npc_id)

    def test_stored_tables_include_map_instance_types_and_map_level_rows(self):
        self.assertEqual(self.tables.maps[0].instance_type, 0)  # Eastern Kingdoms
        self.assertEqual(self.tables.maps[409].instance_type, 2)  # Molten Core
        self.assertTrue(any(row.ui_map_id == 1409 for row in self.tables.assignments_by_area.get(0, [])))

    def test_open_world_orphan_maps_are_used(self):
        cases = {
            36512: (179, "Gilneas"),  # Gilneas starting zone, not the adventure-map copy 1271
            50815: (338, "Molten Front"),
            53704: (378, "The Wandering Isle"),
            72934: (590, "Frostwall"),
        }
        for npc_id, expected in cases.items():
            with self.subTest(npc_id=npc_id):
                outcome = self._shipped_outcome(npc_id)
                self.assertEqual((outcome.new_zone_id, outcome.new_zone_name), expected)
                self.assertEqual(outcome.rule, "orphan-area-assignment")

    def test_exiles_reach_uses_the_single_playable_map_of_its_map(self):
        outcome = self._shipped_outcome(152998)
        self.assertEqual((outcome.new_zone_id, outcome.rule), (1409, "map-level-assignment"))

    def test_instance_content_is_named_after_its_instance_without_a_map(self):
        cases = {
            23584: "Zul'Aman",
            15348: "Ruins of Ahn'Qiraj",
            124316: "Warfronts Arathi - Horde",
            166933: "Torghast, Tower of the Damned",
            9416: "Lower Blackrock Spire",
            22884: "Black Temple",
        }
        for npc_id, name in cases.items():
            with self.subTest(npc_id=npc_id):
                outcome = self._shipped_outcome(npc_id)
                self.assertEqual((outcome.kind, outcome.new_zone_name, outcome.new_zone_id), ("instance", name, 0))

    def test_every_named_instance_comes_from_an_instance_map_and_open_world_never_does(self):
        for outcome in self.outcomes:
            instance = instance_map(outcome.old_zone_id, self.tables)
            with self.subTest(npc_id=outcome.npc_id):
                if outcome.kind == "instance":
                    self.assertEqual(outcome.new_zone_name, instance.name)
                elif outcome.kind == "unknown":
                    self.assertIsNone(instance)

    def test_candidate_records_without_map_have_zone_id_zero(self):
        named = {o.npc_id for o in self.outcomes if o.kind == "instance"}
        pairs = re.findall(
            r'\["zone_name"\] = "((?:[^"\\]|\\.)*)",\r?\n\s*\["zoneID"\] = (\d+),.*?\["NpcId"\] = (\d+),',
            self.candidate, re.S,
        )
        self.assertEqual(len(pairs), 574)
        for zone_name, zone_id, npc_id in pairs:
            if int(npc_id) in named:
                self.assertEqual((zone_id, zone_name != ""), ("0", True))

    def test_apply_is_idempotent_on_the_candidate(self):
        again, outcomes = apply_to_data_lua(self.candidate, self.tables)
        self.assertEqual(outcomes, [])
        self.assertEqual(again, self.candidate)

    def test_first_attempt_resolutions_are_unchanged(self):
        expected = {3633: 10, 142361: 14, 1994: 57, 163364: 1533, 196609: 2025, 212499: 2239, 257933: 2413}
        for npc_id, zone_id in expected.items():
            with self.subTest(npc_id=npc_id):
                self.assertEqual(self._shipped_outcome(npc_id).new_zone_id, zone_id)


class ShippedDataTest(unittest.TestCase):
    """The shipped Data.lua carries the promoted resolution: no Wowhead area ID is left."""

    @classmethod
    def setUpClass(cls):
        cls.text = _read_lua(REPO_ROOT / "Data.lua")

    def test_record_count(self):
        self.assertEqual(len(re.findall(r'\["NpcId"\] = \d+,', self.text)), 7275)

    def test_no_area_id_left(self):
        empty = re.findall(r'\["zone_name"\] = "",\r?\n\s*\["zoneID"\] = (-?\d+),', self.text)
        self.assertEqual(len(empty), 45)
        self.assertTrue(all(value == "0" for value in empty))
        self.assertEqual(len(re.findall(r'\["zoneID"\] = 0,', self.text)), 203)

    def test_apply_is_a_no_op(self):
        candidate, outcomes = apply_to_data_lua(self.text, load_blizzard_tables())
        self.assertEqual(outcomes, [])
        self.assertEqual(candidate, self.text)


STABLE_SAMPLE_LUA = (
    "-- StableMastersData.lua\n"
    "local addonName, GHP = ...\n"
    "\n"
    "GHP.stable_masters = {\n"
    "    {\n"
    '        ["npcID"] = 10,\n'
    '        ["name"] = "Placed Master",\n'
    '        ["zone_name"] = "Elwynn Forest",\n'
    '        ["zoneID"] = 37,\n'
    '        ["coords"] = { { 42, 65.8 } },\n'
    '        ["faction"] = "Alliance",\n'
    "    },\n"
    "    {\n"
    '        ["npcID"] = 11,\n'
    '        ["name"] = "Area Master",\n'
    '        ["zone_name"] = "",\n'
    '        ["zoneID"] = 12,\n'
    '        ["coords"] = { { 90, 90 } },\n'
    '        ["faction"] = "Neutral",\n'
    "    },\n"
    "    {\n"
    '        ["npcID"] = 12,\n'
    '        ["name"] = "Raid Master",\n'
    '        ["zone_name"] = "",\n'
    '        ["zoneID"] = 3457,\n'
    '        ["coords"] = { { 5, 5 } },\n'
    '        ["faction"] = "Neutral",\n'
    "    },\n"
    "    {\n"
    '        ["npcID"] = 13,\n'
    '        ["name"] = "Lost Master",\n'
    '        ["zone_name"] = "",\n'
    '        ["zoneID"] = 424242,\n'
    '        ["coords"] = { { 1, 1 } },\n'
    '        ["faction"] = "Horde",\n'
    "    },\n"
    "}\n"
)


class StableMasterTest(unittest.TestCase):
    def setUp(self):
        self.tables = _tables(
            [_ui(37, "Elwynn Forest")],
            [_assign(12, 37)],
            [_area(12, "Elwynn Forest"), _area(3457, "Karazhan", continent=532)],
            maps=[_map(532, RAID, "Karazhan")],
        )

    def test_resolves_names_or_marks_unknown_without_coordinate_check(self):
        records = [
            StableMasterRecord(10, "Placed Master", "Elwynn Forest", 37, ((42.0, 65.8),), "Alliance"),
            StableMasterRecord(11, "Area Master", "", 12, ((90.0, 90.0),), "Neutral"),
            StableMasterRecord(12, "Raid Master", "", 3457, ((5.0, 5.0),), "Neutral"),
            StableMasterRecord(13, "Lost Master", "", 424242, ((1.0, 1.0),), "Horde"),
        ]

        resolved, outcomes = resolve_stable_master_records(records, self.tables)

        self.assertEqual(
            [(r.zone_name, r.zone_id) for r in resolved],
            [("Elwynn Forest", 37), ("Elwynn Forest", 37), ("Karazhan", 0), ("", 0)],
        )
        self.assertEqual([r.faction for r in resolved], ["Alliance", "Neutral", "Neutral", "Horde"])
        self.assertEqual([o.kind for o in outcomes], ["map", "instance", "unknown"])
        self.assertEqual(outcomes[0].coords_check, "not applied (stable master)")

    def test_apply_rewrites_only_zone_lines_and_reads_fields_before_the_header(self):
        candidate, outcomes = apply_to_stable_masters_lua(STABLE_SAMPLE_LUA, self.tables)

        self.assertEqual(
            [(o.npc_id, o.name, o.new_zone_id, o.new_zone_name) for o in outcomes],
            [(11, "Area Master", 37, "Elwynn Forest"), (12, "Raid Master", 0, "Karazhan"), (13, "Lost Master", 0, "")],
        )
        self.assertIn('["name"] = "Raid Master",\n        ["zone_name"] = "Karazhan",\n        ["zoneID"] = 0,', candidate)
        self.assertEqual(unexpected_changes(STABLE_SAMPLE_LUA, candidate), [])
        changed = [
            (old, new)
            for old, new in zip(STABLE_SAMPLE_LUA.splitlines(), candidate.splitlines())
            if old != new
        ]
        self.assertEqual(len(changed), 5)  # zone_name + zoneID of 11 and 12, zoneID of 13

        again, outcomes = apply_to_stable_masters_lua(candidate, self.tables)
        self.assertEqual((again, outcomes), (candidate, []))


class PreResolutionStableMastersTest(unittest.TestCase):
    """Runs the transformation over the 26 area-ID records of StableMastersData.lua at b381999."""

    @classmethod
    def setUpClass(cls):
        cls.baseline = _read_lua(STABLE_MASTER_AREA_FIXTURE)
        cls.tables = load_blizzard_tables()
        cls.candidate, cls.outcomes = apply_to_stable_masters_lua(cls.baseline, cls.tables)

    def test_fixture_resolution_totals(self):
        self.assertEqual(len(self.outcomes), 26)
        kinds = [o.kind for o in self.outcomes]
        self.assertEqual((kinds.count("map"), kinds.count("instance"), kinds.count("unknown")), (17, 4, 5))

    def test_shipped_file_carries_the_resolved_records(self):
        shipped = set(_entries(_read_lua(REPO_ROOT / "StableMastersData.lua")))
        resolved = _entries(self.candidate)
        self.assertEqual(len(resolved), 26)
        self.assertEqual([entry for entry in resolved if entry not in shipped], [])

    def test_candidate_changes_only_zone_fields_of_the_area_records(self):
        self.assertEqual(unexpected_changes(self.baseline, self.candidate), [])
        self.assertEqual(len(self.outcomes), len(re.findall(r'\["zone_name"\] = "",', self.baseline)))
        self.assertEqual(self.candidate.count('["npcID"]'), self.baseline.count('["npcID"]'))

    def test_no_area_id_left_and_no_map_records_have_zone_id_zero(self):
        leftovers = re.findall(r'\["zone_name"\] = "",\r?\n\s*\["zoneID"\] = (\d+),', self.candidate)
        self.assertTrue(all(value == "0" for value in leftovers))
        for outcome in self.outcomes:
            with self.subTest(npc_id=outcome.npc_id):
                self.assertEqual(outcome.kind == "map", outcome.new_zone_id != 0)
                self.assertTrue(outcome.name)


class ShippedStableMastersTest(unittest.TestCase):
    """The shipped StableMastersData.lua carries the promoted resolution."""

    @classmethod
    def setUpClass(cls):
        cls.text = _read_lua(REPO_ROOT / "StableMastersData.lua")

    def test_record_count(self):
        self.assertEqual(len(re.findall(r'\["npcID"\] = \d+,', self.text)), 401)

    def test_no_area_id_left(self):
        empty = re.findall(r'\["zone_name"\] = "",\r?\n\s*\["zoneID"\] = (-?\d+),', self.text)
        self.assertEqual(len(empty), 5)
        self.assertTrue(all(value == "0" for value in empty))
        self.assertEqual(len(re.findall(r'\["zoneID"\] = 0,', self.text)), 9)

    def test_apply_is_a_no_op(self):
        candidate, outcomes = apply_to_stable_masters_lua(self.text, load_blizzard_tables())
        self.assertEqual(outcomes, [])
        self.assertEqual(candidate, self.text)


if __name__ == "__main__":
    unittest.main()
