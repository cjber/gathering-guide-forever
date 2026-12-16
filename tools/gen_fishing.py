"""Generate fishing levels and recorded-pool yields from pinned Classic and Forever data."""

import argparse
import csv
import gzip
import json
import re
from collections import defaultdict
from pathlib import Path

from gen_inputs import CLASSIC_DB, ROOT, classic_db, gathermate2_constants, wago_csv
from gen_node_yields import SQL_ROW, dump_rows

BUILD = "1.60.1.70425"
# Fish in the Classic pool loot tables. ItemSparse supplies names, but has no fish
# classification that distinguishes these from other cooking ingredients or pool loot.
FISH = {6358, 6359, 6522, 13422, 19803, 19805, 19806, 19807, 19975, 21071, 21153}


def records(path):
    with path.open(newline="", encoding="utf-8-sig") as file:
        yield from csv.DictReader(file)


def fishing_levels(dump, maps, assignments, areas):
    with gzip.open(dump, "rt", encoding="utf-8") as file:
        prefix = "INSERT INTO `skill_fishing_base_level` VALUES "
        levels: dict[int, int] = {}
        for line in file:
            if line.startswith(prefix):
                for row in SQL_ROW.finditer(line[len(prefix) :]):
                    area, level = map(int, row[0][1:-1].split(","))
                    levels[area] = level
    if not levels:
        raise ValueError("Missing fishing levels in the SQL dump")
    zones = {int(row["ID"]) for row in records(maps) if row["Type"] == "3"}
    parents = {int(row["ID"]): int(row["ParentAreaID"]) for row in records(areas)}
    zone_by_area = defaultdict(set)
    for row in records(assignments):
        area, zone = int(row["AreaID"]), int(row["UiMapID"])
        if area and zone in zones:
            zone_by_area[area].add(zone)
    result = defaultdict(dict)
    for area, level in sorted(levels.items()):
        root = area
        while root and root not in zone_by_area:
            root = parents[root]
        for zone in zone_by_area.get(root, ()):
            result[zone][area if area != root else 0] = level
    return result


# AreaTable FactionGroupMask: the faction whose territory a zone is. Zones with neither are contested.
FACTIONS = {2: "Alliance", 4: "Horde"}


def zone_factions(maps, assignments, areas):
    """Each zone's faction, from the top-level area its UiMap draws."""
    zones = {int(row["ID"]) for row in records(maps) if row["Type"] == "3"}
    rows = {int(row["ID"]): row for row in records(areas)}
    result = {}
    for row in records(assignments):
        zone, area = int(row["UiMapID"]), rows.get(int(row["AreaID"]))
        if zone in zones and area and area["ParentAreaID"] == "0":
            faction = FACTIONS.get(int(area["FactionGroupMask"]))
            if faction:
                result[zone] = faction
    return result


def successful_opens(low, high):
    # Loot::Release rolls a fresh threshold after every catch.
    remaining, mean = 1.0, 0.0
    for catches in range(high):
        mean += remaining
        remaining *= min(1, (high - catches - 1) / (high - low + 1))
    return mean


def expected_fish(rows, references):
    counts = defaultdict(float)
    group_chance, equal_rows = defaultdict(float), defaultdict(int)
    for _, chance, group, low, _, _ in rows:
        if group and low > 0:
            if chance == 0:
                equal_rows[group] += 1
            else:
                group_chance[group] += chance
    for item, chance, group, low, high, condition in rows:
        if low < 0:
            if group or condition:
                raise ValueError(f"Unsupported fishing loot reference {-low}")
            for fish, amount in expected_fish(references[-low], references).items():
                counts[fish] += chance / 100 * high * amount
        elif item in FISH and chance >= 0 and not condition:
            if chance == 0:
                chance = (100 - group_chance[group]) / equal_rows[group]
            counts[item] += chance / 100 * (low + high) / 2
    return counts


def fishing_pools(dump, constants):
    fishing = constants.read_text().split('["Fishing"] = {', 1)[1].split("\n\t},", 1)[0]
    ids = dict((name, int(node)) for name, node in re.findall(r'^\s*\["([^"]+)"\]\s*=\s*(\d+)', fishing, re.M))
    objects, loot, references = defaultdict(set), defaultdict(list), defaultdict(list)
    for table, row in dump_rows(dump):
        if table == "gameobject_template":
            name = row[3][1:-1].replace(r"\'", "'").replace("''", "'")
            if row[1] == "25" and name in ids and int(row[9]):
                objects[name].add(tuple(map(int, row[9:12])))
        else:
            entry, item, chance, group, low, high, condition = row[:7]
            target = loot if table == "gameobject_loot_template" else references
            target[int(entry)].append((int(item), float(chance), int(group), int(low), int(high), int(condition)))
    for name, variants in sorted(objects.items()):
        outcomes = [
            (successful_opens(low, high), expected_fish(loot[entry], references))
            for entry, low, high in sorted(variants)
        ]
        # GatherMate2 merges same-name variants. Use the smallest supported yield per fish
        # and the longest mean depletion time because the record cannot identify the variant.
        items = {item for _, fish in outcomes for item in fish}
        fish = {item: min(catches * counts.get(item, 0) for catches, counts in outcomes) for item in items}
        fish = {item: amount for item, amount in fish.items() if amount > 0}
        if fish:
            yield ids[name], name, max(catches for catches, _ in outcomes), fish


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    # Each input defaults to its pinned download (gen_inputs.py); a path overrides it.
    parser.add_argument("dump", type=Path, nargs="?", help=f"gzipped classic-db {CLASSIC_DB} dump")
    parser.add_argument("maps", type=Path, nargs="?", help=f"UiMap CSV from Forever {BUILD}")
    parser.add_argument("assignments", type=Path, nargs="?", help=f"UiMapAssignment CSV from Forever {BUILD}")
    parser.add_argument("areas", type=Path, nargs="?", help=f"AreaTable CSV from Forever {BUILD}")
    parser.add_argument("items", type=Path, nargs="?", help=f"ItemSparse CSV from Forever {BUILD}")
    parser.add_argument("constants", type=Path, nargs="?", help="GatherMate2 1.52.7 Constants.lua")
    parser.add_argument("--check", action="store_true")
    parser.add_argument("--offline", action="store_true", help="use cached sources only")
    args = parser.parse_args()
    args.dump = args.dump or classic_db(args.offline)
    for name, table in (
        ("maps", "UiMap"),
        ("assignments", "UiMapAssignment"),
        ("areas", "AreaTable"),
        ("items", "ItemSparse"),
    ):
        setattr(args, name, getattr(args, name) or wago_csv(table, BUILD, args.offline))
    args.constants = args.constants or gathermate2_constants(args.offline)
    header = f"""-- Generated by tools/gen_fishing.py.
-- CMaNGOS classic-db {CLASSIC_DB}, GPL-3.0."""
    namespace = "\n---@type string, GGNamespace\nlocal _, ns = ...\n"
    levels = fishing_levels(args.dump, args.maps, args.assignments, args.areas)
    level_lua = [
        header,
        f"-- skill_fishing_base_level joined to wago.tools Forever {BUILD} AreaTable, UiMap and UiMapAssignment.",
        "-- Area 0 is the zone base. Other keys are AreaTable IDs for subzones with their own level.",
        namespace,
        "ns.FishingLevels = {",
    ]
    for zone, areas in sorted(levels.items()):
        values = ", ".join(f"[{area}] = {level}" for area, level in sorted(areas.items()))
        level_lua.append(f"\t[{zone}] = {{ {values} }},")
    level_lua.append("}")
    level_lua += [
        "",
        "-- AreaTable FactionGroupMask of each zone's top-level area: whose territory it is.",
        "ns.ZoneFactions = {",
    ]
    factions = zone_factions(args.maps, args.assignments, args.areas)
    level_lua += [f"\t[{zone}] = {json.dumps(factions[zone])}," for zone in sorted(factions) if zone in levels]
    level_lua.append("}")
    names = {int(row["ID"]): row["Display_lang"] for row in records(args.items) if int(row["ID"]) in FISH}
    pools = list(fishing_pools(args.dump, args.constants))
    pool_lua = [
        header,
        "-- Fishing-hole templates and loot, GatherMate2 1.52.7 Constants.lua (GPL-2.0-or-later),",
        f"-- and wago.tools Forever {BUILD} ItemSparse.",
        "-- Expected fish per pool: mean stack times loot chance times mean successful opens.",
        "-- Same-name variants use the smallest fish yield and longest mean depletion time.",
        "-- CMaNGOS mangos-classic Loot::Release (0b07a92) rerolls the depletion threshold after each catch.",
        namespace,
        "ns.FishingPools = {",
    ]
    for node, name, catches, fish in sorted(pools):
        pool_lua.extend(
            (f"\t[{node}] = {{", f"\t\tname = {json.dumps(name)},", f"\t\tcatches = {catches:.8g},", "\t\tfish = {")
        )
        for item, amount in sorted(fish.items(), key=lambda row: names[row[0]]):
            pool_lua.append(f"\t\t\t[{json.dumps(names[item])}] = {amount:.8g},")
        pool_lua.extend(("\t\t},", "\t},"))
    pool_lua.extend(("}", "", "ns.FishItemIDs = {"))
    for item in sorted({item for _, _, _, fish in pools for item in fish}, key=names.__getitem__):
        pool_lua.append(f"\t[{json.dumps(names[item])}] = {item},")
    pool_lua.append("}")
    for name, lines in (("FishingLevels", level_lua), ("FishingPools", pool_lua)):
        path = ROOT / "Data" / f"{name}.lua"
        source = "\n".join(lines) + "\n"
        if args.check:
            if not path.exists() or path.read_text() != source:
                parser.exit(1, f"{path.relative_to(ROOT)} differs from fresh generation\n")
        else:
            path.write_text(source)


if __name__ == "__main__":
    main()
