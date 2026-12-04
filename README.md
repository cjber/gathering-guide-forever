<p align="center"><img src="media/icon-400.png" width="96" alt="Gathering Guide Forever icon"></p>

<h1 align="center">Gathering Guide Forever</h1>

<p align="center">
Find zones for Mining, Herbalism, Skinning and Fishing in WoW: Forever, and walk a gathering tour for your farm list.<br>
<a href="https://github.com/cjber/gathering-guide-forever/actions/workflows/ci.yml"><img src="https://github.com/cjber/gathering-guide-forever/actions/workflows/ci.yml/badge.svg" alt="CI"></a>
<a href="https://github.com/cjber/gathering-guide-forever/releases"><img src="https://img.shields.io/github/v/release/cjber/gathering-guide-forever?include_prereleases" alt="Latest release"></a>
<br><br><a href="https://github.com/sponsors/cjber"><img src="docs/github-sponsors-button.png" alt="Sponsor me on GitHub"></a> <a href="https://ko-fi.com/cjber"><img src="https://ko-fi.com/img/githubbutton_sm.svg" alt="Support me on Ko-fi"></a>
</p>

Gathering Guide Forever adds a Gathering page to the world map's quest log. It reads the nodes in your GatherMate2 database, works out which zones will raise your skill fastest, and hands a walking loop through the nodes to [Shortest Path Forever](https://www.curseforge.com/wow/addons/shortest-path-forever), which guides you from node to node. With Mining and Herbalism both learned, one loop takes in veins and herbs together.

All images are real captures from the game client.

<p align="center"><img src="docs/screenshots/gathering-overview.png" width="960" alt="The Gathering page with the best zones for your skills"></p>

Each zone card shows the skill range of the nodes on its loop, the travel time and the skill-ups you can expect per ten minutes.

<p align="center"><img src="docs/screenshots/gathering-zone.png" width="960" alt="A zone with its nodes and the next zones to move on to"></p>

A zone shows how long it takes to reach your trained maximum, the chance each node has to raise your skill and the next zones to move on to.

<p align="center"><img src="docs/screenshots/gathering-tour.png" width="960" alt="A tour running in Dun Morogh, with its route drawn on the world map"></p>

A tour starts at the node nearest you. Shortest Path Forever draws the way through the stops.

<p align="center"><img src="docs/screenshots/gathering-map-pins.png" width="640" alt="The world map during a tour: small pins for the nodes still to visit and the journey line"></p>

Only the nodes still to visit get a pin, showing the herb or ore (with this addon's icons, the default, Poor Copper Vein, Wilted Peacebloom and Stunted Silverleaf have pictures of their own), and the next one is clearer. Nearby nodes share one pin until you zoom in.

<p align="center"><img src="docs/screenshots/gathering-tracker.png" width="300" alt="The Gathering Tour section of the objective tracker"></p>

The objective tracker shows the next node and its distance, your place in the loop, each skill against the next node colour change, your skill-ups, what you gathered, your gold per hour and the zone to move on to.

<p align="center"><img src="docs/screenshots/gathering-map-setting-off.png" width="960" alt="The same map with Only show Gathering pins on the map turned off, showing every GatherMate2 icon"></p>

With Only show Gathering pins on the map turned off, GatherMate2's pins come back.

<p align="center"><img src="docs/screenshots/gathering-map-setting-on.png" width="960" alt="The same map with the setting turned on again"></p>

Turned on again, the map shows only this addon's pins.

<p align="center"><img src="docs/screenshots/gathering-tour-stopped.png" width="960" alt="The Gathering page after stopping the tour"></p>

Stopping the tour ends its route line and removes its tracker section. The page keeps pinning the zone you are viewing.

<p align="center"><img src="docs/screenshots/gathering-list.png" width="960" alt="A farming list with how many of each item you carry and the best zone to farm it"></p>

Farm for a list instead: add herbs, ores, leather, hides and fish, type how many you need of each, and the page finds the zone that gets you what is still missing and gatherable at your skill soonest, the trip there included. Items above your skill show the skill they need.

## Install

Download the zip from [Releases](https://github.com/cjber/gathering-guide-forever/releases) and extract it into the WoW: Forever client's `Interface/AddOns/` folder (`_forever_` on the live client), so you end up with `AddOns/GatheringGuideForever/GatheringGuideForever.toc`. The zip includes ForeverCore, so there is nothing else to install.

[GatherMate2](https://www.curseforge.com/wow/addons/gathermate2) supplies herbs, ore and pool locations. Skinning has its own creature locations. [Shortest Path Forever](https://www.curseforge.com/wow/addons/shortest-path-forever) guides the walking tours. Without Shortest Path Forever you can still plan.

GatherMate2 starts with no node locations and records each node you gather. To fill it at once:

1. Install [GatherMate2_Data](https://www.curseforge.com/wow/addons/gathermate2_data) and enable it.
2. Type `/gathermate` and open Import.
3. Under Databases to Import, tick Herbalism and Mining.
4. Click Import GatherMate2Data.

## Quickstart

1. Open the world map and pick the Gathering tab, or type `/gathering`.
2. Choose a zone from Best zones for you, or type its name in Search zones.
3. The zone's tour starts by itself when nothing else is guiding you. It begins at the node nearest you and follows
   the loop. Stop tour ends it, and Start tour begins it again. A reload keeps it running.

## Features

- **Best zones for you.** One ranking for Mining, Herbalism and Skinning: the zones whose loop gives the most skill-ups per ten minutes at your skill, with each skill range, travel time and rate. The top two show and a click brings up the rest. Search zones finds a zone by name.
- **Skinning.** Find zones for your Skinning skill and follow a tour through groups of skinnable creatures. The tracker shows where to pull and the creature levels. Add leather and hides to the farm list to find groups that drop them.
- **Fishing.** See fishable zones ordered by the level closest to your Fishing skill, with estimated catch odds and travel time. Choose your own spot to fish. Add fish to the farm list to tour the matching pools you have recorded in GatherMate2.
- **Zone view.** Picking a zone turns the world map to it and pins its loop. The page shows the time to your trained maximum, every node coloured by its chance to raise its profession's skill, and Next zones for when your skill rises. "Skip nodes with no skill-up" leaves out nodes that can no longer help.
- **Gathering tours.** From another zone the tour first takes you there by Shortest Path Forever's usual route, ships and flights included. The loop starts at the node nearest you. The nodes on the loop get small pins on the world map, each herb and ore in its own picture (nearby nodes share one until you zoom in, a visited node is dropped, the next one clearer) and a Gathering Tour section in the objective tracker follows your progress. The way between the stops is Shortest Path Forever's own journey line, drawn for the batch it is walking (up to 64 stops, then the next batch); the walking route between stops is Shortest Path Forever's. From Shortest Path Forever 1.49.0 the line is solid with softly rounded corners and shows the leg you are on and the next four, the later ones faded. 1.47 and 1.48 draw the whole batch dotted at full strength; older versions draw the legs past the next stop faintly. Hovering a node pin names it and says where it comes in the loop.
- **A loop ordered by walking.** A zone's loop starts out ordered by straight-line distance. Once its tour starts, Shortest Path Forever measures the walks between nearby nodes in the background, and the loop is ordered again so it stops detouring round hills and walls. The tour takes the new order at the next node you reach, and later tours of the zone start with it. This takes about half a minute in a zone with a couple of hundred nodes, longer in larger ones; what is measured is kept until Shortest Path Forever's walking data changes.
- **A calm world map.** "Only show Gathering pins on the map" (on by default, in the settings menu at the top of the Gathering page) hides GatherMate2's world map icons while the addon is loaded, so the map shows only this addon's small pins: the loop's nodes on a tour, or the zone you are viewing in the panel. While the Gathering page is up or a tour runs it also hides the game's quest markers and sets aside the map pins of Shortest Path Forever, Adventure Guide Forever and Legacy Forever, and a tour's route leaves out numbered stop markers (the route line stays). These three addons need versions that allow it; older ones keep showing their pins. The markers come back when you leave the page and no tour is running; GatherMate2's world map pins come back when you turn the option off, log out or disable the addon.
- **One icon style for the map and minimap.** "Node icons" in the same menu draws this addon's pins and GatherMate2's herb and ore pins with this addon's pictures (the default), the game's herb and ore item icons, or GatherMate2's own. With the first two, GatherMate2's minimap icons are see-through and nodes close to you keep its hollow ring, so the game's tracking dot shows under them.
- **Farm for a list.** A shopping list with how many you carry and need, the skill each item above yours needs, and the best zone for what you can gather now.
- **Live tally and gold per hour.** The tracker counts what you loot on a tour, shows what a list item still needs with a progress bar and your gold per hour from Auctionator or the vendor price. It lasts as long as the tour.

| Command | What it does |
|---|---|
| `/gathering`, `/ggf` | Open the Gathering page on the world map |
| `/ggf report` | Open the bug report window |

The Gathering page settings let you choose a node respawn time of 5, 10, 15, 20 or 30 minutes. "Shorter loops when each node respawns on its own" can favour a run of nearby nodes that yields more per minute.

Saved farming settings from Shortest Path Forever are read once and never changed.

## Known limitations

- Skinning uses Classic creature locations and loot. WoW: Forever may differ. Estimates allow 30 seconds per creature to kill, loot and skin, adjustable in the Gathering settings. Other players can reduce the number of creatures available.

- Fishing catch odds, skill-up rates and pool yields use Classic data and are unverified on Forever. Estimates assume 15 seconds per cast. Pool times count successful casts. Fishing zone trips use the map centre because water positions are unavailable. GatherMate2_Data supplies no Forever pools, so farm tours use your own records.

- Skill-up chances follow Classic's rule: a node gives a skill point for certain while your skill is under 25 above its requirement, then 75%, 25% and never from 100 above. WoW: Forever may differ.
- The rate assumes a walking pace of 7 yards a second and 5 seconds at each herb or ore node. The loop is a close approximation of the shortest one, not the exact shortest. The zone page's times and rates use the loop's straight-line length. Each walk is measured in one direction, so where a drop makes the way back longer the loop can still take you that way.
- The estimated lap time has an assumed respawn floor of ten minutes by default. You can change it in settings. No source gives Forever's actual respawn time or says whether each spawn point has its own timer, so shorter loops are off by default. A zone's rate also counts the trip there from where you stand when it is planned.
- The time to a skill assumes the same loop every lap. It is left off when the loop's nodes cannot take you that far.
- Herb, ore and fishing pool locations come from your GatherMate2 database.
- Node and item names are in English in every client language.
- The farm list uses the average amount each node gives. Wilted Peacebloom and Stunted Silverleaf give one herb each. A Poor Copper Vein gives one Copper Ore in 96% of gathers. How many times it can be mined is unknown, so the list assumes one gather.
- Smaller starting-zone nodes use their own skill requirement of 1 from Wowhead. The addon identifies them by where they spawn: a GatherMate2 record away from those spots is the ordinary node. So are Zephras Isle's poor copper veins, most of which spawn where ordinary veins do.

## Credits

Built on [GatherMate2](https://www.curseforge.com/wow/addons/gathermate2) node data, the farming tour from [Shortest Path Forever](https://github.com/cjber/shortest-path-forever) and the node skill table from [SkillUp Forever](https://github.com/cjber/skillup-forever). See [THIRD_PARTY.md](THIRD_PARTY.md) for sources and licences.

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

<!-- forever-credits:start -->

Thanks to everyone who reports a bug or asks for a feature.

<!-- forever-credits:end -->

## For addon authors

From a click handler, check for `GatheringGuideForever and GatheringGuideForever.API`. The API's integer
`version` is `1`.

- `API.Farm(items)` takes a table of English item names or item IDs to positive whole counts, such as
  `{ ["Copper Ore"] = 20 }` or `{ [2770] = 20 }`. It opens the character's farm list, adds known items and
  raises existing counts when needed. It returns the number of entries added or raised and the unknown keys
  as the caller passed them, sorted: item IDs first in ascending order, then names alphabetically.
- `API.Rank(profession, targetSkill)` takes `"Mining"`, `"Herbalism"` or `"Skinning"` and a whole skill goal
  from 1 to 300. It opens that profession's zone ranking at the player's current skill and shows the goal and available
  time estimates. It returns `true` on success.

Both calls return `false, "combat"` during combat or `false, "not-ready"` before character data is ready.
Invalid arguments return `false` and the argument name (`"items"`, `"profession"` or `"targetSkill"`).

## Development

```sh
stylua --check . && luacheck .
python3 -m tools.forever_tools.specs      # the specs (set FOREVER_CORE to a forever-core checkout)
python3 tools/repo_rules.py
```

[AGENTS.md](AGENTS.md) lists the full gate.

**Releasing:** `python3 tools/changelog.py release X.Y.Z` writes that version's `CHANGELOG.md` section from the notes in `changes/`. Merge it, then `git tag -s vX.Y.Z && git push origin vX.Y.Z`.

See [CONTRIBUTING](https://github.com/cjber/.github/blob/main/CONTRIBUTING.md) and [SECURITY](https://github.com/cjber/.github/blob/main/SECURITY.md).
