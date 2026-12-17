Gathering Guide Forever adds a Gathering page to the world map's quest log in WoW: Forever. It ranks the zones that raise your Mining, Herbalism and Skinning fastest, then walks you round a loop of their nodes. Fishing zones are listed separately, with no tour. With Mining and Herbalism both learned, one loop takes in veins and herbs together.

Herb and ore tours need [GatherMate2](https://www.curseforge.com/wow/addons/gathermate2) for node locations, and starting any tour needs [Shortest Path Forever](https://www.curseforge.com/wow/addons/shortest-path-forever). Skinning has its own creature locations. GatherMate2 starts empty: to fill it at once, install [GatherMate2_Data](https://www.curseforge.com/wow/addons/gathermate2_data), type `/gathermate`, open Import, tick Herbalism and Mining and click Import GatherMate2Data.

![A Mining tour of Dun Morogh on the world map, with the route Shortest Path Forever draws and the Gathering page beside it](https://raw.githubusercontent.com/cjber/gathering-guide-forever/main/docs/screenshots/gathering-lead.png)

Generated preview: a Mining tour of Dun Morogh, the route Shortest Path Forever draws through every vein, and the pace on the Gathering page.

![The Gathering page beside the world map, listing the best zones for your skills](https://raw.githubusercontent.com/cjber/gathering-guide-forever/main/docs/screenshots/gathering-overview.png)

Continue picks up a tour or farm list you left. Under it, each zone card shows the skill range on its loop, the travel time and the skill-ups to expect in ten minutes.

![A zone page with its ore nodes on the map, the loop length and the next zones](https://raw.githubusercontent.com/cjber/gathering-guide-forever/main/docs/screenshots/gathering-zone.png)

The card gives the time to your next skill cap and the loop's length. Each node type on the loop shows the skill at which it turns green, and the next zones sit underneath.

![A tour running, with its route and node pins on the world map](https://raw.githubusercontent.com/cjber/gathering-guide-forever/main/docs/screenshots/gathering-tour.png)

The route line leads to the next node, and the Gathering Tour section in the tracker follows along.

![A farm list with how many of each item you carry and need](https://raw.githubusercontent.com/cjber/gathering-guide-forever/main/docs/screenshots/gathering-list.png)

Each row shows how many you carry against how many you need, and the page names the best zone for the rest. Items above your skill turn red with the skill they need.

![The Gathering page for a Skinning character, listing the best zones for skinning](https://raw.githubusercontent.com/cjber/gathering-guide-forever/main/docs/screenshots/gathering-skinning.png)

With Skinning learned, the best zones rank creature groups by skill-ups per ten minutes, with the skill range of their creatures on each card.

The first image is a generated preview of the Gathering Guide UI. The others are captures from the game client.

## Features

- **Best zones for you.** One ranking across Mining, Herbalism and Skinning, by skill-ups per ten minutes at your skill, with a search by zone name.
- **Zone page.** The time to your trained maximum, each node coloured by its chance to raise your skill, and the next zones for when you outgrow this one.
- **Gathering tours.** Picking a zone starts its tour. Shortest Path Forever takes you there, ships and flights included, then round the loop from the node nearest you. The loop is reordered by walking distance in the background so it stops detouring round hills.
- **Map pins and tracker.** Pins for the nodes still to visit, and a tracker section with the next node, your place in the loop, skill-ups, your haul and gold per hour.
- **Farm for a list.** Herbs, ores, leather, hides and fish with how many you need, and the zone that gets you the rest soonest.
- **Skinning.** Zones ranked by your Skinning skill, and tours through groups of skinnable creatures with where to pull.
- **Fishing.** Fishable zones by how close their level is to your skill, with catch odds and travel time. Fishing has no tour.

Skinning and Fishing use Classic creature locations, loot and catch odds, which Forever may change. No source gives node respawn times on Forever, so a lap is never counted as shorter than the respawn time you pick in the settings: 5, 10, 15, 20 or 30 minutes, 10 by default.

## Usage

Open the world map and pick the Gathering Guide tab, or type `/gathering` or `/ggf`. The menu at the top of the page holds the settings.

For a bug report, paste `/ggf report`.

Translated into German, French, Spanish, Brazilian Portuguese, Russian, Korean and Chinese (machine translated; corrections welcome through the [translation form](https://github.com/cjber/gathering-guide-forever/issues/new?template=translation.yml)).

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

Thanks to .enel and everyone who reported a bug or asked for a feature.

<!-- forever-credits:end -->

Free, with nothing locked behind it. If it saves you time, you can [sponsor me on GitHub](https://github.com/sponsors/cjber), which takes no fees, or [buy me a coffee on Ko-fi](https://ko-fi.com/cjber). For help and each day's release notes, [join me on Discord](https://discord.gg/FpHugGxRJY).

[![Join me on Discord](https://raw.githubusercontent.com/cjber/gathering-guide-forever/main/docs/discord-button.png)](https://discord.gg/FpHugGxRJY) [![Sponsor me on GitHub](https://raw.githubusercontent.com/cjber/gathering-guide-forever/main/docs/github-sponsors-button.png)](https://github.com/sponsors/cjber) [![Support me on Ko-fi](https://raw.githubusercontent.com/cjber/gathering-guide-forever/main/docs/kofi-button.png)](https://ko-fi.com/cjber)

Source code and issues: [github.com/cjber/gathering-guide-forever](https://github.com/cjber/gathering-guide-forever). Licence: GPL-3.0-or-later.

Built with AI assistance.
