<p align="center"><img src="media/icon-400.png" width="96" alt=""></p>

<h1 align="center">Gathering Guide Forever</h1>

<p align="center">
The best zones for your Mining, Herbalism, Skinning and Fishing in WoW: Forever, and a walking tour of the nodes.<br>
<a href="https://github.com/cjber/gathering-guide-forever/actions/workflows/ci.yml"><img src="https://github.com/cjber/gathering-guide-forever/actions/workflows/ci.yml/badge.svg" alt="CI"></a>
<a href="https://github.com/cjber/gathering-guide-forever/releases/latest"><img src="https://img.shields.io/github/v/release/cjber/gathering-guide-forever" alt="Latest release"></a>
<a href="https://www.curseforge.com/wow/addons/gathering-guide-forever"><img src="https://img.shields.io/curseforge/dt/1861408?label=CurseForge%20downloads" alt="CurseForge downloads"></a>
<br><br><a href="https://github.com/sponsors/cjber"><img src="docs/github-sponsors-button.png" alt="Sponsor me on GitHub"></a> <a href="https://ko-fi.com/cjber"><img src="https://ko-fi.com/img/githubbutton_sm.svg" alt="Support me on Ko-fi"></a>
</p>

Gathering Guide Forever adds a Gathering page to the world map's quest log. It ranks the zones that raise your gathering skills fastest, then walks you round a loop of their nodes with [Shortest Path Forever](https://www.curseforge.com/wow/addons/shortest-path-forever). With Mining and Herbalism both learned, one loop takes in veins and herbs together.

<p align="center"><img src="docs/screenshots/gathering-lead.png" width="960" alt="A Mining tour of Dun Morogh on the world map, with the route Shortest Path Forever draws and the Gathering page beside it"></p>

<p align="center"><em>A generated preview of a Mining tour, drawn with the game's own art. The route is Shortest Path Forever's own.</em></p>

<p align="center"><img src="docs/screenshots/gathering-overview.png" width="960" alt="The Gathering page beside the world map, listing the best zones for your skills"></p>

Continue picks up a tour or farm list you left. Under it, each zone card shows the skill range on its loop, the travel time and the skill-ups to expect in ten minutes.

## Features

- **Best zones for you.** One ranking across Mining, Herbalism and Skinning, by skill-ups per ten minutes at your skill. The top two show; a click brings up the rest. Search zones finds one by name.
- **Zone page.** Picking a zone turns the map to it. The page shows the time to your trained maximum, each node coloured by its chance to raise your skill, and the next zones for when you outgrow this one. "Skip nodes with no skill-up" leaves out nodes that can no longer help.

<p align="center"><img src="docs/screenshots/gathering-zone.png" width="960" alt="A zone page with its ore nodes on the map, the loop length and the next zones"></p>

The card gives the time to your next skill cap and the loop's length. Each node type on the loop shows the skill at which it turns green, and the next zones sit underneath.

- **Gathering tours.** Picking a zone starts its tour when nothing else is guiding you. From another zone, Shortest Path Forever takes you there first, ships and flights included. The loop starts at the node nearest you, and a reload keeps it running.
- **Map pins.** Only the nodes still to visit get a pin, each herb and ore with its own picture, and the next one stands out. Hover a pin to see its name and place in the loop. Nearby nodes share a pin until you zoom in.
- **A loop ordered by walking.** Once a tour starts, Shortest Path Forever measures the walks between nearby nodes in the background and the loop is reordered, so it stops detouring round hills and walls.

<p align="center"><img src="docs/screenshots/gathering-tour.png" width="960" alt="A tour running, with its route and node pins on the world map and the tracker on the right"></p>

The route line leads to the next node, and the Gathering Tour section in the tracker follows along.

- **Tracker.** A Gathering Tour section above your quests shows the next node and its distance, your place in the loop, each skill against the next colour change, skill-ups so far, what you have gathered and your gold per hour.

<p align="center"><img src="docs/screenshots/gathering-tracker.png" width="300" alt="The Gathering Tour section of the objective tracker"></p>

The tracker names the zone, your place in the loop and the next node to gather.

- **Farm for a list.** Add herbs, ores, leather, hides and fish with how many you need. The page finds the zone that gets you what is still missing soonest, the trip there included. Items above your skill show the skill they need.

<p align="center"><img src="docs/screenshots/gathering-list.png" width="960" alt="A farm list with how many of each item you carry and need, and the best zone for it"></p>

Each row shows how many you carry against how many you need. Items above your skill turn red with the skill they need.

- **Skinning.** Zones ranked by your Skinning skill, and a tour through groups of skinnable creatures. The tracker says where to pull and the creature levels.

<p align="center"><img src="docs/screenshots/gathering-skinning.png" width="960" alt="The Gathering page for a Skinning character, listing the best zones for skinning"></p>

With Skinning learned, the best zones rank creature groups by skill-ups per ten minutes, with the skill range of their creatures on each card.
- **Fishing.** Fishable zones ordered by how close their level is to your skill, with catch odds and travel time. Add fish to the farm list to tour the pools you have recorded.
- **A clear map.** While the Gathering page is up or a tour runs, other map markers are hidden so the route and pins stand out. Turn off "Only show Gathering pins on the map" to keep them.

## Install

Install from [CurseForge](https://www.curseforge.com/wow/addons/gathering-guide-forever), or download the zip from [Releases](https://github.com/cjber/gathering-guide-forever/releases) and extract it into the client's `Interface/AddOns/` folder (`_forever_` on the live client). The zip includes ForeverCore.

[GatherMate2](https://www.curseforge.com/wow/addons/gathermate2) supplies the herb, ore and pool locations, and [Shortest Path Forever](https://www.curseforge.com/wow/addons/shortest-path-forever) walks the tours. Skinning has its own creature locations. Without Shortest Path Forever you can still plan.

GatherMate2 starts empty and records each node you gather. To fill it at once, install [GatherMate2_Data](https://www.curseforge.com/wow/addons/gathermate2_data), type `/gathermate`, open Import, tick Herbalism and Mining and click Import GatherMate2Data.

## Usage

Open the world map and pick the Gathering tab, or type `/gathering` or `/ggf`. Choose a zone from Best zones for you, or search for one. Stop tour ends a tour and Start tour begins it again.

| Command | What it does |
|---|---|
| `/gathering`, `/ggf` | Open the Gathering page |
| `/ggf report` | Open the bug report window |

The menu at the top of the Gathering page holds the settings: node icons, the map pins option, the node respawn time and the seconds allowed per creature for Skinning.

The addon is in English, German, French, Spanish, Brazilian Portuguese, Russian, Korean and Chinese, machine translated. Node and item names stay in English. Corrections are welcome through the [translation form](https://github.com/cjber/gathering-guide-forever/issues/new?template=translation.yml).

Other addons can open the farm list or a zone ranking: see [docs/api.md](docs/api.md).

## How the numbers work

- A zone's rate assumes a walk of 7 yards a second, 5 seconds at each node and the trip there from where you stand. Skill-up chances follow Classic's rule: certain until you are 25 points above a node, then 75%, 25%, and none from 100 above.
- A lap is never counted as shorter than the node respawn time, 10 minutes unless you change it. No source gives the respawn time on Forever, or says whether each spawn point has its own timer, so "Shorter loops when each node respawns on its own" is off until that is known.
- The farm list uses the average amount each node gives.

## Known limitations

- Skinning and Fishing use Classic creature locations, loot and catch odds, which Forever may change. Skinning allows 30 seconds a creature, and other players can thin the creatures out. Fishing assumes 15 seconds a cast and uses each zone's map centre for the trip.
- GatherMate2_Data has no Forever fishing pools, so fishing tours use the pools you recorded.
- Starting-zone nodes with a skill requirement of 1 are told apart by where they spawn. Poor Copper Veins on Zephras Isle count as ordinary veins.

## Works alongside

[GatherMate2](https://www.curseforge.com/wow/addons/gathermate2) records the nodes, and this addon can draw its map and minimap icons in the same style. Gold per hour uses Auctionator prices when it is installed, otherwise the vendor price.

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

## Development

```sh
stylua --check . && luacheck .
FOREVER_CORE=../forever-core python3 -m tools.forever_tools.specs
python3 tools/repo_rules.py
```

[AGENTS.md](AGENTS.md) lists the full gate. To release, run `python3 tools/changelog.py release X.Y.Z`, merge it, then push a signed `vX.Y.Z` tag. See [CONTRIBUTING](https://github.com/cjber/.github/blob/main/CONTRIBUTING.md) and [SECURITY](https://github.com/cjber/.github/blob/main/SECURITY.md).

## Credits

Node locations come from [GatherMate2](https://www.curseforge.com/wow/addons/gathermate2), the walking tours from [Shortest Path Forever](https://github.com/cjber/shortest-path-forever) and the node skill table from [SkillUp Forever](https://github.com/cjber/skillup-forever). Skinning spawns and loot, and fishing levels and catches, come from [CMaNGOS classic-db](https://github.com/cmangos/classic-db).

<!-- forever-credits:start -->

Thanks to .enel and everyone who reported a bug or asked for a feature.

<!-- forever-credits:end -->

## Licence

GPL-3.0-or-later. Every input and its licence: [THIRD_PARTY.md](THIRD_PARTY.md).

Built with AI assistance.
