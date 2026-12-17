# Third-party inputs

Everything Gathering Guide Forever is built from that it did not write itself: where each comes from, its licence, and
whether any of it reaches the zip players install. The addon itself is GPL-3.0-or-later ([LICENSE](LICENSE)).

## Ships in the zip

| Input | Used for | Pin | Licence |
|---|---|---|---|
| [Shortest Path Forever](https://github.com/cjber/shortest-path-forever) | The stop batching (`Journey/Tour.lua`) is ported from its farming tour, `Journey/FarmingCursor.lua` | Its `main` branch when ported | GPL-3.0-or-later |
| [SkillUp Forever](https://github.com/cjber/skillup-forever) `Data/Sources.lua`, from [CMaNGOS classic-db](https://github.com/cmangos/classic-db) and wago.tools | The skill each herb and ore node needs, in `Data/NodeSkills.lua`, except Demonsage, Heavy Thorium Vein and Marefoil | classic-db `22b51464f1625f6ef6275771de1f5466c6f5d19e`; wago.tools Lock, `wow_classic_beta 1.60.1.70959` | GPL-3.0 |
| [CMaNGOS classic-db](https://github.com/cmangos/classic-db) and [mangos-classic refill rules](https://github.com/cmangos/mangos-classic/blob/0b07a92baa4a7f06c3221ee06ab12f2d9c08a084/src/game/Loot/LootMgr.cpp#L1324-L1350) | Classic node yield estimates in `Data/NodeYields.lua`. The SQL dump and server code are used only to generate the estimates | `CLASSIC_DB` in `tools/gen_inputs.py` (sha256 pinned) and the source note in `tools/gen_node_yields.py` | GPL-3.0 (database), GPL-2.0-or-later (server code) |
| [CMaNGOS classic-db](https://github.com/cmangos/classic-db) | Area fishing bases and pool yields in `Data/FishingLevels.lua` and `Data/FishingPools.lua`, from `skill_fishing_base_level`, `gameobject_template` and the loot tables | `CLASSIC_DB` in `tools/gen_inputs.py`: `22b51464f1625f6ef6275771de1f5466c6f5d19e`, sha256 pinned | GPL-3.0 |
| [CMaNGOS mangos-classic](https://github.com/cmangos/mangos-classic/tree/0b07a92baa4a7f06c3221ee06ab12f2d9c08a084) | Catch odds, fishing skill steps and the Skinning requirement in `Core/Skills.lua`, and the pool depletion rule in `tools/gen_fishing.py` | `0b07a92baa4a7f06c3221ee06ab12f2d9c08a084` | GPL-2.0-or-later |
| [wago.tools](https://wago.tools/db2/UiMapAssignment) UiMap, UiMapAssignment, AreaTable and ItemSparse | Area-to-zone mapping, subzone ancestry and fish item IDs and names in the generated fishing data | Forever `1.60.1.70425`; each file's sha256 is pinned in `tools/gen_inputs.py` | Game data |
| Wowhead's Forever Contains tabs for [Poor Copper Vein](https://www.wowhead.com/forever/object=562111), [Wilted Peacebloom](https://www.wowhead.com/forever/object=656160), [Stunted Silverleaf](https://www.wowhead.com/forever/object=656161), cultivated [Demonsage](https://www.wowhead.com/forever/object=657410) and [Marefoil](https://www.wowhead.com/forever/object=657411) | Forever node yield estimates in `Data/NodeYields.lua` | Read 2 December 2026 | Game data |
| [GatherMate2](https://www.curseforge.com/wow/addons/gathermate2) by Kagaro, Xinhuan, Nevcairiel and Ammo | The node ID numbers and English names in `Data/NodeNames.lua` and `Data/FishingPools.lua`, from its `Constants.lua`. Node locations are read from the player's own database at runtime; `Core/GatherMate.lua` is a reader written for this addon | GatherMate2 1.52.7, `GATHERMATE2` commit and sha256 of `Constants.lua` pinned in `tools/gen_inputs.py` | GPL-2.0-or-later |
| [GatherMate2_Data](https://www.curseforge.com/wow/addons/gathermate2_data) `Forever/MiningData.lua` | The ore node locations `tools/screenshots.py` draws in `docs/screenshots/gathering-lead.png`, in `tools/screenshot_data/MiningData.lua`. Never in the zip | v2026-10-17 | GPL-2.0-or-later |
| [Shortest Path Forever](https://github.com/cjber/shortest-path-forever) `Routing/Path.lua` and its road data | The route `tools/screenshots.py` draws in that image, run offline from the commit pinned there. Never in the zip | `8b50b841a06d49e629c642bd25e1bb5c77e6a335` | GPL-3.0-or-later |
| [CMaNGOS classic-db](https://github.com/cmangos/classic-db) `creature` and `creature_template`, and [wago.tools](https://wago.tools/db2/UiMapAssignment) UiMap and UiMapAssignment | Skinnable creature spawn clusters per zone in `GatheringGuideForever_Skinning/SkinningSpawns.lua` | classic-db `22b51464f1625f6ef6275771de1f5466c6f5d19e`; wago.tools `1.60.1.70425` | GPL-3.0 (database), game data |
| [CMaNGOS classic-db](https://github.com/cmangos/classic-db) and [wago.tools](https://wago.tools/db2/ItemSparse) Item and ItemSparse | Skinning yields in `GatheringGuideForever_Skinning/SkinningYields.lua` and the leathers' IDs and skills in `Data/SkinningItems.lua`, from `creature_template`, `skinning_loot_template` and `reference_loot_template`, with Forever item IDs and names | classic-db `22b51464f1625f6ef6275771de1f5466c6f5d19e`; wago.tools `1.60.1.71139` | GPL-3.0 (database), game data |
| [wago.tools](https://wago.tools/db2/ItemSparse) ItemSparse | The item ID of each herb and ore, in `Data/Items.lua` | `1.60.1.71091`; Demonsage and Heavy Thorium Ore `1.60.1.71139` | Game data |
| Wowhead's Forever tooltips for objects [566786](https://nether.wowhead.com/forever/tooltip/object/566786) and [566779](https://nether.wowhead.com/forever/tooltip/object/566779) | The skill Demonsage and Heavy Thorium Vein need, in `Data/NodeSkills.lua` | Read 27 November 2026 | Game data |
| Wowhead's Forever [Marefoil tooltip](https://nether.wowhead.com/forever/tooltip/object/566788) and [item page](https://www.wowhead.com/forever/item=248823) | The skill Marefoil needs, in `Data/NodeSkills.lua`, and its item ID, in `Data/Items.lua` | Read 30 November 2026 | Game data |
| Wowhead's Forever pages for objects [562111](https://www.wowhead.com/forever/object=562111), [656160](https://www.wowhead.com/forever/object=656160), [657454](https://www.wowhead.com/forever/object=657454), [656161](https://www.wowhead.com/forever/object=656161) and [657455](https://www.wowhead.com/forever/object=657455) | Where Poor Copper Vein, Wilted Peacebloom and Stunted Silverleaf spawn, in `Data/SmallNodes.lua`, and what they require and give (`Data/NodeSkills.lua`, `Data/Items.lua`) | Read 28 and 30 November 2026 | Game data |

The map pins in `media/Nodes/`, one per herb and ore and one for each smaller starting-zone node, are original art made for this addon with AI assistance
(Google's `gemini-nano-banana-2.1`) and no Blizzard art. `tools/export_nodes.py` exports them from the originals in
`tools/pin_source/`.

## Read in game, never bundled

| Input | Used for | Licence |
|---|---|---|
| Shortest Path Forever | Walking the tour, through its public `ShortestPathForever.API` only | GPL-3.0-or-later |
| GatherMate2 | Node locations | GPL-2.0-or-later |

## Build and test only

| Input | Used for | Pin | Licence |
|---|---|---|---|
| [Ketho's WoW API annotations](https://github.com/Ketho/vscode-wow-api) | lua-language-server types in `tools/typecheck.sh` | `revision` in `tools/typecheck.sh` | MIT |
| [forever_tools](https://github.com/cjber/forever-core/tree/main/.agents/skills/wow-forever-addon/tooling/forever_tools) | Shared lints and release checks, vendored in `tools/forever_tools/` | `revision` in `tools/forever_tools/MANIFEST.json` | MIT |
| Ko-fi, GitHub Sponsors and Discord buttons | The support buttons in the README, in `docs/*-button.png` | None | Their brand assets, used to link to their pages |

## Players

| Who | What | Notes |
|---|---|---|
| .enel | Keep GatherMate2 world map pins outside tours | Discord, #130 |
