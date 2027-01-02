# Changelog

What changed in each release, in the terms a player would notice. Dates are UTC.

The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and the versions follow
[Semantic Versioning](https://semver.org/spec/v2.0.0.html). The entries are prose rather than bare
Added/Fixed lists.

Each version's entry is also its release notes on GitHub and CurseForge.

## [1.0.1] - 2027-01-02

### Changed

- Ships with the same shared code as your other Forever addons, so they keep working together.

### Fixed

- Opening a skill goal for a gathering profession you have not learned asks you to learn that profession instead of listing all four.

## [1.0.0] - 2026-12-25

<!-- discord-image: docs/screenshots/gathering-overview.png -->

### Added

- **Patch notes in Addon Gazette.** With Addon Gazette installed, Gathering Guide Forever's release notes show in game after each update. Without it nothing changes.

### Changed

- Ships with the same shared code as your other Forever addons, so they keep working together.
- The description in the AddOns list now says that guided tours cover Mining, Herbalism and Skinning. Fishing zones are ranked without a tour.

### Fixed

- A zone card names each skinning creature once.
- Farm for a list says when what you typed matches no item, or is on your list already.
- When there is little room under the quest tracker, sections higher up stay and lower ones are hidden first.

## [0.5.0] - 2026-12-17

<!-- discord-image: docs/screenshots/gathering-overview.png -->

### Added

- The addon is translated into German, French, Spanish, Brazilian Portuguese, Russian, Korean and Chinese. The translations are machine made, and corrections are welcome through the translation form.

### Changed

- A new icon: a pickaxe crossed by a herb sprig.

## [0.4.12] - 2026-12-16

<!-- forever-core-sync -->

- Ships with the same shared code as your other Forever addons, so they keep working together.

## [0.4.11] - 2026-12-15

<!-- forever-core-sync -->

- Ships with the same shared code as your other Forever addons, so they keep working together.

## [0.4.10] - 2026-12-13

<!-- forever-core-sync -->

- Ships with the same shared code as your other Forever addons, so they keep working together.

## [0.4.9] - 2026-12-11

### Changed

- **A new icon pairs the pickaxe with a leaf.** The addon list, the store page and the Gathering pages show a gold pickaxe with a leaf beside it, so the icon speaks for both mining and herbs.

## [0.4.8] - 2026-12-11

<!-- forever-core-sync -->

- Ships with the same shared code as your other Forever addons, so they keep working together.

## [0.4.7] - 2026-12-09

<!-- forever-core-sync -->

- Ships with the same shared code as your other Forever addons, so they keep working together.

## [0.4.6] - 2026-12-09

<!-- forever-core-sync -->

- Ships with the same shared code as your other Forever addons, so they keep working together.

## [0.4.5] - 2026-12-09

<!-- forever-core-sync -->

- Ships with the same shared code as your other Forever addons, so they keep working together.

## [0.4.4] - 2026-12-09

### Fixed

- **GatherMate2 world map nodes stay visible when you are not gathering.** With "Only show Gathering pins on the map" enabled, GatherMate2's world map icons are now hidden only while the Gathering page is open or a tour is running, instead of from login, thanks to .enel for the report.

## [0.4.3] - 2026-12-08

### Changed

- Gathering Guide Forever is on CurseForge now, so its updates arrive the same way as your other Forever addons.

## [0.4.2] - 2026-12-05

### Fixed

- The Best zones and Next zones lists fill several times faster: they plan far fewer loops before showing a zone, so "Planning loops..." clears much sooner.

## [0.4.1] - 2026-12-04

<!-- forever-core-sync -->

- Ships with the same shared code as your other Forever addons, so they keep working together.

## [0.4.0] - 2026-12-04

<!-- discord-image: docs/screenshots/gathering-zone.png -->

### Added

- The zone card shows a progress bar: your skill against the tour's goal, or how much of your farm list you carry.

### For addon authors

- `API.Farm` takes item IDs as well as English item names, so addons on any client language can send items to the
  farm list. Unknown keys come back as they were passed.

## [0.3.1] - 2026-12-04

<!-- forever-core-sync -->

- Ships with the same shared code as your other Forever addons, so they keep working together.

## [0.3.0] - 2026-12-03

<!-- discord-image: docs/screenshots/gathering-zone.png -->

### Added

- Choose the assumed node respawn time in the Gathering settings. If nodes come back on their own timers, you can also turn on shorter loops that gather more per minute.
- **Find fishing zones and farm recorded pools.** See which zones are closest to your Fishing skill, with estimated catch odds and travel time. Add fish to the farm list to tour pools you have recorded in GatherMate2.
- **Skinning zones and tours.** Find zones for your Skinning skill, follow a walking tour to places to pull creatures,
  or add leather and hides to your farm list. Set the time you expect to spend killing and skinning each creature.
- **Open Gathering Guide from other addons.** Compatible addons can send items to your farm list or open the zone ranking for a skill goal.

### Changed

- Mining and herbalism loops take less walking: the loop search tries more moves and starts again from each better loop.
- **The farm list estimates how much each node gives.** A route through Wilted Peacebloom, Stunted Silverleaf or Poor Copper Veins now accounts for their smaller yields.
- Skinning's creature spawn data ships as its own load-on-demand addon, Gathering Guide Forever - Skinning data, which
  loads the first time you plan skinning. Characters that never plan skinning skip its memory and load time.
- Gathering Guide Forever has its own icon, a gold pickaxe, in the addon list and on its pages.

### Fixed

- Skinning stops and the tracker name the creatures to skin, such as Stonetusk Boar, instead of a level, and the
  creature counts are whole numbers.
- The fishing ranking puts your own faction's waters first and orders starting waters by their own fishing level, so
  Alliance characters no longer see Durotar and Mulgore at the top.
- A tour of a zone across the sea starts with the trip there, by ship, flight or portal, then walks the loop once you
  arrive, instead of saying there is no way there.
- The zone ranking shows in a fraction of the time and no longer makes the game collect hundreds of megabytes of
  memory: it skips zones that cannot make the list and its loop search reuses its working memory.
- A skinning ranking no longer keeps every zone's spawns in memory, and makes half the garbage it did.
- The first open after an update no longer shows the previous version's zone rows, such as "Level 15" in place of creature names.
- Fishing cards show the catch chance at your skill and each zone's fishing skill range, such as 1-75 for Loch Modan.

## [0.2.5] - 2026-11-30

### Changed

- Mining and herbalism loops take less walking between gathering spots.
- **The starting zones' smaller nodes are planned as nodes of their own.** Poor Copper Vein, Wilted Peacebloom and Stunted Silverleaf have their own requirement row, show apart in zone pages, tours and the farming list, and a tour drops them under the same skill-up rule as any node.

### Fixed

- **Marefoil is gathered and planned.** Its Herbalism 300 requirement, item and map picture are in, so tours, zone ranking and the farming list include it. Demonsage and Heavy Thorium Vein already were.

## [0.2.4] - 2026-11-29

### Added

- **A gathering round is drawn as the whole loop.** With Shortest Path Forever 1.50.4 or newer, the world map shows the loop smoothly, with arrows showing the way round, instead of only the next stops.

## [0.2.3] - 2026-11-29

<!-- forever-core-sync -->

- Ships with the same shared code as your other Forever addons, so they keep working together.

## [0.2.2] - 2026-11-28

### Changed

- The starting zones' smaller nodes look different on the map. With this addon's own node icons (the default), Poor Copper Vein, Wilted Peacebloom and Stunted Silverleaf each wear their own picture, one nodule, petal or leaf short of the ordinary one, on the loop and on the minimap. Hovering a loop pin names them.

## [0.2.1] - 2026-11-27

### Fixed

- **The shopping list ranks its zones over several frames.** With Shortest Path Forever installed it could ask for a travel time to every zone in one frame, which could freeze the game.

## [0.2.0] - 2026-11-27

<!-- discord-image: docs/screenshots/gathering-tour.png -->

### Added

- **Hover a node pin.** It names its herbs and ores and, on a tour, where each comes in the loop.
- Choose the herb and ore icons under "Node icons" in the settings menu: this addon's pictures (the default), the game's item icons or GatherMate2's own. The choice covers the loop on the world map and GatherMate2's pins on the minimap and world map. On the minimap this addon's pictures and the item icons are see-through, and nodes close to you keep GatherMate2's hollow ring, so the game's tracking dot shows under them.

### Changed

- **Opening a zone starts its tour.** It starts when no tour or other journey is guiding you; a tour you stop stays stopped.
- **A calmer route line.** With Shortest Path Forever 1.49.0 or later, a tour draws a solid line with softly rounded corners over the leg you are on and the next four, the later ones faded.

### Fixed

- **A reload keeps your tour.** It carries on from the same node, with the same skill-up and loot counts.
- Tours no longer take long jumps across a zone or double back over it: the loop through the nodes is much shorter.
- A loop is ordered by walking distance, so it no longer detours round hills and walls to reach the next node. Shortest Path Forever measures the walks in the background once a zone's tour starts, which takes about half a minute for a couple of hundred nodes, longer in larger zones; the tour takes the new order at the next node you reach, and later tours in that zone start with it.

## [0.1.1] - 2026-11-27

### Added

- **Demonsage and Heavy Thorium Veins.** Both now show on the zone pages and in the farming list, at skill 300, with Demonsage and Heavy Thorium Ore as list items. They give no skill-up at the skill cap, so farming list tours visit them, and zone tours do with **Skip nodes with no skill-up** turned off.

### Changed

- **An empty GatherMate2 database says what to do.** With no nodes for your professions, the Gathering page explains how to import them with GatherMate2_Data, and the README lists the steps.

### Fixed

- **The tracker counts to the next colour change.** Each skill line shows your skill against the rank at which a node on the loop next changes colour, such as Mining 38 / 51 on a Copper loop, in place of your trained cap.
- **A closed Gathering page stays off the map.** A tour update no longer brings back the pins of the zone you were viewing after you close the page.
- **The last tracker line is drawn in full.** Letters such as g and y, and commas, keep their lower parts.

## [0.1.0] - 2026-11-26

<!-- discord-image: docs/screenshots/gathering-tour.png -->

### Added

- **A Gathering page in the world map's quest log.** It ranks the best zones for your mining and herbalism skills with their skill ranges, travel time and skill-ups per ten minutes (a lap counts at least a node's respawn time and the trip to the zone). With both professions, one loop takes in veins and herbs together. The top zones show first with the rest a click away, and Search zones finds a zone by name.
- **A page for each zone.** Picking a zone turns the world map to it and pins its loop. See how long it takes to reach your trained maximum, every node coloured by its chance to raise your skill, and the next zones to move on to.
- **Gathering tours.** Start a tour and Shortest Path Forever walks you through the zone's nodes in a loop, beginning at the node nearest you. Its journey line shows the way (at full strength through the whole batch from Shortest Path Forever 1.47.0), the world map draws a small pin on each of the loop's nodes, with its own picture for every herb and ore (nearby nodes share a pin until you zoom in, a visited node is dropped, the next one clearer), and a Gathering Tour section in the objective tracker shows the next node and its distance, your place in the loop, each skill, your skill-ups and the zone to move on to. "Skip nodes with no skill-up" leaves out nodes that can no longer raise your skill.
- **A calm world map.** "Only show Gathering pins on the map" is on by default: GatherMate2's world map icons are hidden, and while the Gathering page is up or a tour runs the game's quest markers and the map pins of Shortest Path Forever, Adventure Guide Forever and Legacy Forever are hidden too. A tour's route also leaves out numbered stop markers. Those addons need a version that allows it. Markers come back when you leave the page and no tour is running. GatherMate2's icons come back when you turn the option off, log out or disable the addon.
- **A live tally while you farm.** The Gathering Tour section counts what you loot on a tour, shows how many a list item still needs with a progress bar, and shows your gold per hour from Auctionator prices or the vendor price, once every item has one. The tally lasts as long as its tour and restarts with a new one.
- **Farm for a list.** Add herbs and ores to a shopping list with how many you need, see how many you carry, and start farming in the best zone for the missing items you can gather now: the one that gets you them soonest, the trip there included. Items above your skill show the skill they need.
