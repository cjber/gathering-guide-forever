"""Generate the bundled skinning spawns: skinnable creature clusters per zone, from pinned classic-db.

    python3 tools/gen_skinning.py            # rewrite GatheringGuideForever_Skinning/SkinningSpawns.lua
    python3 tools/gen_skinning.py --check    # verify the file is current, and self-check the conversion

Reads the CMaNGOS classic-db dump (the same commit Data/NodeSkills.lua pins) and the client's UiMap and
UiMapAssignment tables from wago.tools at the build forever_sim/fetch.py pins, both fetched by gen_inputs.py into
tools/.cache and never committed. --offline uses the cache only.
"""

import argparse
import csv
import gzip
import re
import time
from collections import defaultdict
from collections.abc import Iterator
from dataclasses import dataclass
from pathlib import Path

from forever_sim.fetch import BUILD
from gen_inputs import CLASSIC_DB, ROOT, classic_db, wago_csv
from gen_node_yields import FIELD, SQL_ROW

OUTPUT = ROOT / "GatheringGuideForever_Skinning/SkinningSpawns.lua"
# Map 0 is Eastern Kingdoms and 1 is Kalimdor; every other map is an instance or a battleground.
CONTINENTS = (0, 1)
# Yards: inside the client's longest attack range (41 with a hunter's Hawk Eye), so two spawns this close can be
# pulled from one spot. Single linkage: a chain of spawns each this close to the next is one place to clear.
PULL_RADIUS = 40.0


@dataclass(frozen=True)
class Zone:
    """One zone-level UiMapAssignment: a world rectangle and the part of its map it draws."""

    ui_map: int
    min_north: float
    min_west: float
    max_north: float
    max_west: float
    ui_min_x: float
    ui_min_y: float
    ui_max_x: float
    ui_max_y: float


@dataclass(frozen=True)
class Creature:
    name: str
    min_level: int
    max_level: int


@dataclass(frozen=True)
class Spawn:
    """One spawn point. entries: each skinnable creature it can hold, with the chance it holds that one."""

    zone: int
    entries: tuple[tuple[int, float], ...]
    north: float
    west: float
    min_level: int
    max_level: int


@dataclass(frozen=True)
class Cluster:
    """count: expected skinnable creatures. creatures: each entry with its expected creatures."""

    x: float
    y: float
    count: float
    min_level: int
    max_level: int
    creatures: tuple[tuple[int, float], ...]


def table_rows(table: str, dump: Path) -> Iterator[list[str]]:
    """Every row of one table in the dump, split into its fields. SQL_ROW and FIELD come from gen_node_yields."""
    prefix = f"INSERT INTO `{table}` VALUES "
    with gzip.open(dump, "rt", encoding="utf-8") as stream:
        for line in stream:
            if line.startswith(prefix):
                for row in SQL_ROW.finditer(line[len(prefix) :]):
                    yield FIELD.findall(row[0][1:-1])


def zones(maps: list[dict[str, str]], assignments: list[dict[str, str]]) -> dict[int, list[Zone]]:
    """Zone-level assignments by continent, without WMO-local rows (those are instance interiors)."""
    zone_ids = {int(row["ID"]) for row in maps if row["Type"] == "3"}
    result: dict[int, list[Zone]] = defaultdict(list)
    for row in assignments:
        ui_map = int(row["UiMapID"])
        map_id = int(row["MapID"])
        if ui_map not in zone_ids or map_id not in CONTINENTS:
            continue
        if int(row["WMODoodadPlacementID"]) or int(row["WMOGroupID"]):
            continue
        result[map_id].append(
            Zone(
                ui_map=ui_map,
                min_north=float(row["Region_0"]),
                min_west=float(row["Region_1"]),
                max_north=float(row["Region_3"]),
                max_west=float(row["Region_4"]),
                ui_min_x=float(row["UiMin_0"]),
                ui_min_y=float(row["UiMin_1"]),
                ui_max_x=float(row["UiMax_0"]),
                ui_max_y=float(row["UiMax_1"]),
            )
        )
    return result


def zone_by_id(assignments: dict[int, list[Zone]]) -> dict[int, Zone]:
    """Each zone's assignment, for projecting a spawn without searching its continent's rectangles again."""
    result: dict[int, Zone] = {}
    for zone_list in assignments.values():
        for zone in zone_list:
            result.setdefault(zone.ui_map, zone)
    return result


def zone_at(assignments: dict[int, list[Zone]], map_id: int, north: float, west: float) -> Zone | None:
    """The zone whose world rectangle holds the point, nearest its centre when rectangles overlap.

    A zone's rectangle is the map art's world box, which spills into its neighbours (Durotar's covers the
    eastern Barrens), so containment alone is ambiguous. The point lies nearest the centre of the zone it is
    really in: this places 43 of the game's 45 zone and town teleport points in their own zone, against 37 for
    the smallest rectangle. A tie keeps the lower uiMapID.
    """
    best: Zone | None = None
    best_key: tuple[float, int] | None = None
    for zone in assignments.get(map_id, ()):
        if not (zone.min_north <= north <= zone.max_north and zone.min_west <= west <= zone.max_west):
            continue
        centre_north = (zone.min_north + zone.max_north) / 2
        centre_west = (zone.min_west + zone.max_west) / 2
        key = ((north - centre_north) ** 2 + (west - centre_west) ** 2, zone.ui_map)
        if best_key is None or key < best_key:
            best, best_key = zone, key
    return best


def map_position(zone: Zone, north: float, west: float) -> tuple[float, float]:
    """Normalised UI x and y for a world point.

    World +north is up and +west is left, while UI x grows east and UI y grows south: ui x comes from the
    west axis and ui y from the north axis, both reversed.
    """
    x = zone.ui_min_x + (zone.max_west - west) / (zone.max_west - zone.min_west) * (zone.ui_max_x - zone.ui_min_x)
    y = zone.ui_min_y + (zone.max_north - north) / (zone.max_north - zone.min_north) * (zone.ui_max_y - zone.ui_min_y)
    return x, y


def skinning_band(level: int) -> int:
    """The skinning requirement of a creature at a level: 1 to 10 need 1, 11 to 20 need
    (level - 10) * 10, and 21 and up need level * 5."""
    if level <= 10:
        return 1
    if level <= 20:
        return (level - 10) * 10
    return level * 5


def band_parts(
    entries: tuple[tuple[int, float], ...], creatures: dict[int, Creature]
) -> list[tuple[tuple[tuple[int, float], ...], int, int]]:
    """A spawn point split by the skill its creature needs. A creature takes a level from its range at random
    (CMaNGOS mangos-classic 0b07a92, Creature::SelectLevel, urand(minlevel, maxlevel)), so each level holds an
    even share of its entry's chance. Each part is (entries with their chance, lowest level, highest level)."""
    bands: dict[int, dict[int, float]] = defaultdict(lambda: defaultdict(float))
    levels: dict[int, list[int]] = defaultdict(list)
    for entry, chance in entries:
        creature = creatures[entry]
        share = chance / (creature.max_level - creature.min_level + 1)
        for level in range(creature.min_level, creature.max_level + 1):
            band = skinning_band(level)
            bands[band][entry] += share
            levels[band].append(level)
    return [
        (
            tuple((entry, round(chance, 6)) for entry, chance in sorted(bands[band].items())),
            min(levels[band]),
            max(levels[band]),
        )
        for band in sorted(bands)
    ]


def sql_text(field: str) -> str:
    """A quoted SQL string field as its text: the dump escapes a character with a backslash, a quote also as ''."""
    return re.sub(r"\\(.)|''", lambda match: match[1] or "'", field[1:-1])


def lua_text(text: str) -> str:
    return '"' + text.replace("\\", "\\\\").replace('"', '\\"') + '"'


def skinning_spawns(dump: Path, assignments: dict[int, list[Zone]]) -> tuple[list[Spawn], int, dict[int, Creature]]:
    """Every skinnable creature spawn on a continent, with its zone and level range, the count left out, and the
    skinnable creatures by entry.

    The dump's creature_template columns are Entry, Name, SubName, MinLevel, MaxLevel, then SkinningLootId at 58;
    creature's are guid, id, map, spawnMask, position_x, position_y, then position_z. Both were read from the
    dump's CREATE TABLE statements. A creature row with id 0 spawns one of its creature_spawn_entry entries at
    random (CMaNGOS mangos-classic 0b07a92, ObjectMgr::GetRandomCreatureEntry), so each skinnable entry there
    counts with the chance 1 / (its number of entries).
    """
    creatures = {
        int(row[0]): Creature(sql_text(row[1]), int(row[3]), int(row[4]))
        for row in table_rows("creature_template", dump)
        if int(row[58])
    }
    random_entries: dict[int, list[int]] = defaultdict(list)
    for row in table_rows("creature_spawn_entry", dump):
        random_entries[int(row[0])].append(int(row[1]))
    spawns: list[Spawn] = []
    unmapped = 0
    for row in table_rows("creature", dump):
        guid, entry, map_id = int(row[0]), int(row[1]), int(row[2])
        if map_id not in CONTINENTS:
            continue
        candidates = random_entries.get(guid, []) if entry == 0 else [entry]
        entries = tuple((candidate, 1 / len(candidates)) for candidate in sorted(candidates) if candidate in creatures)
        if not entries:
            continue
        north, west = float(row[4]), float(row[5])
        zone = zone_at(assignments, map_id, north, west)
        if zone is None:
            unmapped += 1
            continue
        spawns.extend(
            Spawn(zone.ui_map, part_entries, north, west, low, high)
            for part_entries, low, high in band_parts(entries, creatures)
        )
    return spawns, unmapped, creatures


def find_root(parent: list[int], index: int) -> int:
    while parent[index] != index:
        parent[index] = parent[parent[index]]
        index = parent[index]
    return index


def cluster_spawns(spawns: list[Spawn], zones_by_id: dict[int, Zone], radius: float) -> list[tuple[int, Cluster]]:
    """Single-linkage clusters of one zone and skinning band, within radius yards of each other."""
    groups: dict[tuple[int, int], list[Spawn]] = defaultdict(list)
    for spawn in spawns:
        groups[spawn.zone, skinning_band(spawn.max_level)].append(spawn)

    result: list[tuple[int, Cluster]] = []
    for (zone, _), group in sorted(groups.items()):
        group.sort(key=lambda spawn: (spawn.north, spawn.west, spawn.entries))
        parent = list(range(len(group)))
        cells: dict[tuple[int, int], list[int]] = defaultdict(list)
        for index, spawn in enumerate(group):
            cells[int(spawn.north // radius), int(spawn.west // radius)].append(index)
        limit = radius * radius
        for (cell_north, cell_west), indices in cells.items():
            for offset_north in (-1, 0, 1):
                for offset_west in (-1, 0, 1):
                    for other in cells.get((cell_north + offset_north, cell_west + offset_west), ()):
                        for index in indices:
                            if index >= other:
                                continue
                            a, b = group[index], group[other]
                            if (a.north - b.north) ** 2 + (a.west - b.west) ** 2 <= limit:
                                root_a, root_b = find_root(parent, index), find_root(parent, other)
                                if root_a != root_b:
                                    parent[root_b] = root_a

        members: dict[int, list[Spawn]] = defaultdict(list)
        for index, spawn in enumerate(group):
            members[find_root(parent, index)].append(spawn)
        for group_spawns in members.values():
            points = [map_position(zones_by_id[zone], spawn.north, spawn.west) for spawn in group_spawns]
            expected: dict[int, float] = defaultdict(float)
            for spawn in group_spawns:
                for entry, chance in spawn.entries:
                    expected[entry] += chance
            result.append(
                (
                    zone,
                    Cluster(
                        x=sum(point[0] for point in points) / len(points),
                        y=sum(point[1] for point in points) / len(points),
                        count=round(sum(expected.values()), 4),
                        min_level=min(spawn.min_level for spawn in group_spawns),
                        max_level=max(spawn.max_level for spawn in group_spawns),
                        creatures=tuple((entry, round(expected[entry], 4)) for entry in sorted(expected)),
                    ),
                )
            )
    return result


def render(clusters: list[tuple[int, Cluster]], unmapped: int, creatures: dict[int, Creature]) -> str:
    lines = [
        "-- Generated by tools/gen_skinning.py. Do not edit.",
        f"-- Skinnable creature spawns from CMaNGOS classic-db {CLASSIC_DB} (GPL-3.0): creature and",
        "-- creature_template, SkinningLootId non-zero. Positions and zones from wago.tools UiMap and",
        f"-- UiMapAssignment at Forever {BUILD}.",
        "-- A zone's world rectangle spills into its neighbours, so a spawn takes the containing zone nearest",
        "-- that rectangle's centre: 43 of the game's 45 zone and town teleport points land in their own zone,",
        f"-- against 37 for the smallest rectangle. {unmapped} spawns fall in no rectangle and are left out.",
        f"-- Clusters: single linkage within {PULL_RADIUS:g} yards (inside the client's longest attack range, 41,",
        "-- so two spawns this close can be pulled from one spot) and one level band per skinning requirement",
        "-- from MaxLevel: 1 to level 10, (level - 10) x 10 to 20, then level x 5.",
        "-- Each row, positional to keep about 12,000 rows small in memory: x and y (cluster centre in normalised",
        "-- map coordinates), expected skinnable creatures, lowest and highest template level, then each creature",
        "-- entry followed by its expected creatures (a random spawn point counts each of its entries by chance).",
        "",
        "-- Loaded on demand. GatheringGuideForever publishes the receiver; without it there is nothing to feed.",
        "local receive = GatheringGuideForever and GatheringGuideForever.ReceiveData",
        "if not receive then",
        "\treturn",
        "end",
        "",
        "-- stylua: ignore",
        'receive("SkinningSpawns", {',
    ]
    by_zone: dict[int, list[Cluster]] = defaultdict(list)
    for zone, cluster in clusters:
        by_zone[zone].append(cluster)
    for zone, zone_clusters in sorted(by_zone.items()):
        lines.append(f"\t[{zone}] = {{")
        zone_clusters.sort(key=lambda c: (c.min_level, c.max_level, c.x, c.y, c.count, c.creatures))
        for cluster in zone_clusters:
            line = (
                f"\t\t{{ {cluster.x:.4f}, {cluster.y:.4f}, {cluster.count:g}, {cluster.min_level}, {cluster.max_level},"
            )
            # The closing " }," costs three characters; keep every line inside the 120-column limit luacheck checks.
            for entry, expected in cluster.creatures:
                piece = f" {entry}, {expected:g},"
                if len(line) + len(piece) > 117:
                    lines.append(line)
                    line = "\t\t\t" + piece.lstrip()
                else:
                    line += piece
            lines.append(line + " },")
        lines.append("\t},")
    lines.append("})")
    # Each creature's name, for the rows and the tracker: the client has no lookup from a creature entry to its name.
    lines += ["", "-- stylua: ignore", 'receive("SkinningNames", {']
    entries = sorted({entry for _, cluster in clusters for entry, _ in cluster.creatures})
    lines += [f"\t[{entry}] = {lua_text(creatures[entry].name)}," for entry in entries]
    lines.append("})")
    return "\n".join(lines) + "\n"


def rows(path: Path) -> list[dict[str, str]]:
    with path.open(newline="", encoding="utf-8-sig") as file:
        return list(csv.DictReader(file))


def build(dump: Path, offline: bool) -> tuple[str, int, int, int, int]:
    maps = rows(wago_csv("UiMap", BUILD, offline))
    assignments = zones(maps, rows(wago_csv("UiMapAssignment", BUILD, offline)))
    spawns, unmapped, creatures = skinning_spawns(dump, assignments)
    clusters = cluster_spawns(spawns, zone_by_id(assignments), PULL_RADIUS)
    return (
        render(clusters, unmapped, creatures),
        len({zone for zone, _ in clusters}),
        len(clusters),
        len(spawns),
        unmapped,
    )


def expect(actual, wanted, what: str) -> None:
    if actual != wanted:
        raise SystemExit(f"self-check: {what}: expected {wanted!r}, got {actual!r}")


def self_check() -> None:
    """The conversion and clustering contracts, on hand-made rows. Runs with --check, where CI can see it."""
    zone = Zone(1429, -1000, -1000, 1000, 1000, 0, 0, 1, 1)
    expect(map_position(zone, 1000, 0), (0.5, 0.0), "north maps to UI y 0")
    expect(map_position(zone, 0, 1000), (0.0, 0.5), "west maps to UI x 0")
    expect(map_position(zone, -1000, -1000), (1.0, 1.0), "south-east maps to UI 1, 1")
    expect(map_position(zone, 0, 0), (0.5, 0.5), "the centre maps to 0.5, 0.5")

    near = Zone(1429, -1000, -1000, 1000, 1000, 0, 0, 1, 1)
    far = Zone(1431, -800, -800, 1200, 1200, 0, 0, 1, 1)
    expect(zone_at({0: [far, near]}, 0, 0, 0), near, "the nearer rectangle centre wins")
    expect(zone_at({0: [near]}, 0, 2000, 0), None, "a point in no rectangle has no zone")

    for level, skill in ((1, 1), (10, 1), (11, 10), (15, 50), (20, 100), (21, 105), (60, 300), (63, 315)):
        expect(skinning_band(level), skill, f"skinning band for level {level}")

    def make(north: float, west: float, entry: int = 1, low: int = 1, high: int = 2) -> Spawn:
        return Spawn(1429, ((entry, 1.0),), north, west, low, high)

    clusters = [cluster for _, cluster in cluster_spawns([make(0, 0), make(30, 0), make(100, 0)], {1429: zone}, 40)]
    expect(len(clusters), 2, "single linkage: 30 yards joins, 70 does not")
    joined = next(cluster for cluster in clusters if cluster.count > 1)
    single = next(cluster for cluster in clusters if cluster.count == 1)
    expect(joined.count, 2, "the joined cluster counts both spawns")
    expect((joined.min_level, joined.max_level), (1, 2), "the cluster keeps the level range")
    expect(single.count, 1, "the distant spawn stands alone")
    chained = cluster_spawns([make(0, 0), make(30, 0), make(60, 0)], {1429: zone}, 40)
    expect(len(chained), 1, "single linkage chains 30 + 30 into one cluster")
    bands = cluster_spawns([make(0, 0, 1, 1, 5), make(0, 0, 2, 11, 11)], {1429: zone}, 40)
    expect(len(bands), 2, "different skinning bands stay apart")
    entries = cluster_spawns([make(0, 0, 7), make(10, 0, 7), make(20, 0, 3)], {1429: zone}, 40)
    expect(len(entries), 1, "one cluster holds several entries")
    expect(entries[0][1].creatures, ((3, 1.0), (7, 2.0)), "creature entries are sorted with their counts")
    crossing = band_parts(((5, 1.0),), {5: Creature("Boar", 9, 12)})
    expect(
        crossing,
        [(((5, 0.5),), 9, 10), (((5, 0.25),), 11, 11), (((5, 0.25),), 12, 12)],
        "a level range across skinning bands splits by its even level chances",
    )
    random = Spawn(1429, ((3, 0.5),), 0, 0, 1, 2)
    mixed = cluster_spawns([make(0, 0, 3), random], {1429: zone}, 40)[0][1]
    expect((mixed.count, mixed.creatures), (1.5, ((3, 1.5),)), "a random spawn counts by its chance")
    expect(sql_text("'Gnoll\\'s ''Pet'''"), "Gnoll's 'Pet'", "SQL strings unescape both quote styles")
    expect(lua_text('A "B" \\ C'), '"A \\"B\\" \\\\ C"', "Lua strings escape quotes and backslashes")


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--dump", type=Path, help=f"gzipped classic-db {CLASSIC_DB} dump (default: the pinned download)"
    )
    parser.add_argument("--offline", action="store_true", help="use cached sources only")
    parser.add_argument("--check", action="store_true", help="verify the bundled spawn file is current")
    args = parser.parse_args()
    started = time.perf_counter()
    source, zone_count, cluster_count, spawn_count, unmapped = build(
        args.dump or classic_db(args.offline), args.offline
    )
    elapsed = time.perf_counter() - started
    summary = (
        f"{zone_count} zones, {cluster_count} clusters, {spawn_count} spawn band parts, {unmapped} unmapped"
        f" in {elapsed:.2f}s"
    )
    if args.check:
        self_check()
        if not OUTPUT.exists() or OUTPUT.read_text(encoding="utf-8") != source:
            parser.exit(
                1, f"{OUTPUT.relative_to(ROOT)} differs from fresh generation; run python3 tools/gen_skinning.py\n"
            )
    else:
        OUTPUT.write_text(source, encoding="utf-8")
    print(f"{OUTPUT.relative_to(ROOT)}: {summary}")


if __name__ == "__main__":
    main()
