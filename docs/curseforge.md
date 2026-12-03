Gathering Guide Forever finds zones for Mining, Herbalism, Skinning and Fishing in WoW: Forever. It reads the nodes in your GatherMate2 database, finds the zones that raise your skill fastest, and has Shortest Path Forever walk you through a loop of them. With Mining and Herbalism, one loop takes in veins and herbs together.

[GatherMate2](https://www.curseforge.com/wow/addons/gathermate2) supplies herbs, ore and pool locations. Skinning has its own creature locations. [Shortest Path Forever](https://www.curseforge.com/wow/addons/shortest-path-forever) guides the walking tours.

GatherMate2 starts with no node locations and records each node you gather. To fill it at once, install [GatherMate2_Data](https://www.curseforge.com/wow/addons/gathermate2_data), type `/gathermate`, open Import, tick Herbalism and Mining and click Import GatherMate2Data.

Free, with nothing locked behind it. If it saves you time, you can [sponsor me on GitHub](https://github.com/sponsors/cjber), which takes no fees, or [buy me a coffee on Ko-fi](https://ko-fi.com/cjber). For help and each day's release notes, [join me on Discord](https://discord.gg/FpHugGxRJY).

[![Join me on Discord](https://raw.githubusercontent.com/cjber/gathering-guide-forever/main/docs/discord-button.png)](https://discord.gg/FpHugGxRJY) [![Sponsor me on GitHub](https://raw.githubusercontent.com/cjber/gathering-guide-forever/main/docs/github-sponsors-button.png)](https://github.com/sponsors/cjber) [![Support me on Ko-fi](https://raw.githubusercontent.com/cjber/gathering-guide-forever/main/docs/kofi-button.png)](https://ko-fi.com/cjber)

![The best zones for your skills](https://raw.githubusercontent.com/cjber/gathering-guide-forever/main/docs/screenshots/gathering-overview.png)

The Gathering page ranks the best zones for your skills, with their skill ranges, travel time and rate.

![A zone with its nodes and the next zones to move on to](https://raw.githubusercontent.com/cjber/gathering-guide-forever/main/docs/screenshots/gathering-zone.png)

A zone shows the time to your trained maximum, the chance each node has to raise your skill and the next zones to move on to.

![A tour running in Dun Morogh](https://raw.githubusercontent.com/cjber/gathering-guide-forever/main/docs/screenshots/gathering-tour.png)

A tour starts at the node nearest you, with Shortest Path Forever drawing the way.

![Small pins for the nodes still to visit](https://raw.githubusercontent.com/cjber/gathering-guide-forever/main/docs/screenshots/gathering-map-pins.png)

Only the nodes still to visit get a pin on the world map, showing the herb or ore. Nearby nodes share one pin until you zoom in.

![The Gathering Tour section of the objective tracker](https://raw.githubusercontent.com/cjber/gathering-guide-forever/main/docs/screenshots/gathering-tracker.png)

The objective tracker shows the next node and its distance, your place in the loop, each skill against the next node colour change, your skill-ups, what you gathered, your gold per hour and the zone to move on to.

![A farming list and the best zone to farm it](https://raw.githubusercontent.com/cjber/gathering-guide-forever/main/docs/screenshots/gathering-list.png)

Farm for a list: how many herbs, ores, hides, leather and fish you carry, and the best zone for what you can gather now.

These images are captures from the game client.

## Features

- **Best zones for you.** One ranking for Mining, Herbalism and Skinning by skill-ups per ten minutes, with a click for more zones and a zone search by name.
- **Skinning.** Find zones for your Skinning skill and follow a tour through groups of skinnable creatures. The tracker shows where to pull and the creature levels. Add leather and hides to the farm list to find groups that drop them.
- **Fishing.** See fishable zones ordered by the level closest to your Fishing skill, with estimated catch odds and travel time. Choose your own spot to fish. Add fish to the farm list to tour the matching pools you have recorded in GatherMate2.
- **Zone view.** Picking a zone turns the world map to it and pins its loop. The page shows the time to your trained maximum, every node coloured by its chance to raise your skill, and Next zones for when it rises.
- **Gathering tours.** Opening a zone starts its tour when nothing else is guiding you. From another zone the tour first takes you there by Shortest Path Forever's usual route, ships and flights included. The loop starts at the node nearest you, with Shortest Path Forever's journey line on the world map, node pins that name themselves on hover, and a Gathering Tour section in the objective tracker. The loop is then reordered by walking distance in the background, so it stops detouring round hills and walls.
- **Farm for a list.** A shopping list with how many you carry and need, the skill each item above yours needs, and the best zone for what you can gather now.
- **A calm world map.** While the Gathering page is up or a tour runs, other map markers are cleared so the route and the node pins stand out. Other addons need versions that allow it, and one setting turns this off.

## Known limitations

Skinning uses Classic creature locations and loot. WoW: Forever may differ. Estimates allow 30 seconds per creature to kill, loot and skin, adjustable in the Gathering settings. Other players can reduce the number of creatures available.

Fishing catch odds, skill-up rates and pool yields use Classic data and are unverified on Forever. Estimates assume 15 seconds per cast. Pool times count successful casts. Fishing zone trips use the map centre because water positions are unavailable. GatherMate2_Data supplies no Forever pools, so farm tours use your own records.

Skill-up chances follow Classic's rule: certain while your skill is under 25 above a node's requirement, then 75%, 25% and never from 100 above. WoW: Forever may differ.

Node and item names are in English in every client language. The farm list uses the average amount each node gives. Wilted Peacebloom and Stunted Silverleaf give one herb each. A Poor Copper Vein gives one Copper Ore in 96% of gathers. How many times it can be mined is unknown, so the list assumes one gather. The addon identifies smaller nodes by where they spawn and treats Poor Copper Veins on Zephras Isle as ordinary veins.

The estimated lap time has an assumed respawn floor of ten minutes by default. You can change it in settings. No source gives Forever's actual respawn time or says whether each spawn point has its own timer, so shorter loops are off by default. A zone's rate also counts the trip there from where you stand when it is planned. The time to a skill is left off when a loop's nodes cannot take you that far.

## Usage

Open the world map and pick the Gathering tab, or type `/gathering` or `/ggf`.

Other addons can open the farm list or zone ranking directly.

For a bug report, paste `/ggf report`.

<!-- forever-family:start -->

## The Forever addons

Each one works on its own, and they work together when you install more than one.

| Addon | What it does | Issues |
|---|---|---|
| [Shortest Path Forever](https://www.curseforge.com/wow/addons/shortest-path-forever) | Plans journeys on foot, by air, by sea and through portals, with directions in the tracker. | [Issues](https://github.com/cjber/shortest-path-forever/issues) |
| [Adventure Guide Forever](https://www.curseforge.com/wow/addons/adventure-guide-forever) | Suggests quests for your level and routes you from one to the next. | [Issues](https://github.com/cjber/adventure-guide-forever/issues) |
| [SkillUp Forever](https://www.curseforge.com/wow/addons/skillup-forever) | Shows skill-up chances, recipe costs and levelling routes in the Professions window. | [Issues](https://github.com/cjber/skillup-forever/issues) |
| [Legacy Forever](https://www.curseforge.com/wow/addons/legacy-forever) | Shows your unfinished Legacy challenges on the world map and tracks the ones you choose. | [Issues](https://github.com/cjber/legacy-forever/issues) |
| [Tweaks Forever](https://www.curseforge.com/wow/addons/tweaks-forever) | Adds quest automation, rare alerts and merchant options to the game's settings. | [Issues](https://github.com/cjber/tweaks-forever/issues) |
| [Field Guide Forever](https://www.curseforge.com/wow/addons/field-guide-forever) | Keeps a cosmetic journal of the creatures you kill, zone by zone. | [Issues](https://github.com/cjber/field-guide-forever/issues) |
| [Commissions Forever](https://www.curseforge.com/wow/addons/commissions-forever) | Lists your commission turn-ins, the materials in your bags and the next NPC to visit. | [Issues](https://github.com/cjber/commissions-forever/issues) |
| [Macro Assist Forever](https://www.curseforge.com/wow/addons/macro-assist-forever) | Adds a macro window with every macro in one list, a mono editor with live checks, and history. | [Issues](https://github.com/cjber/macro-assist-forever/issues) |

Bug reports, feature requests and pull requests are welcome on each addon's GitHub. Everyone whose report or idea ships is thanked by name on the Thanks page in game, in the store page and in the changelog, unless they ask not to be.

For help, ideas and each day's release notes, join [cjber's Workshop on Discord](https://discord.gg/FpHugGxRJY).

<!-- forever-family:end -->

Source code and issues: [github.com/cjber/gathering-guide-forever](https://github.com/cjber/gathering-guide-forever). Licence: GPL-3.0-or-later.

Built with AI assistance.
