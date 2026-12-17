# AGENTS.md

Gathering Guide Forever is a WoW: Forever addon (Interface 16001) for Mining, Herbalism, Skinning and Fishing. It
picks the best zones for the player's skills, tours a zone's gathering nodes along a loop and farms for a shopping
list. It runs on ForeverCore and Shortest Path Forever (the pathing engine it drives through the public API), and reads GatherMate2's
node database when installed. Shortest Path Forever is the only addon this one asks for walking directions.

## Commands

```sh
python3 tools/doctor.py             # first on a new machine: every tool pin, with a fix for each problem
stylua --check .
luacheck .
FOREVER_CORE=../forever-core python3 -m tools.forever_tools.specs   # every tests/*_spec.lua in parallel
bash tools/typecheck.sh                                            # LuaLS: CI runs it, about 5 GB locally
uv run --project tools --frozen --group dev ruff check tools && uv run --project tools --frozen --group dev ruff format --check tools
python3 tools/deadcode.py --check
python3 tools/repo_rules.py            # spf-through-adapter: only Core/Navigation.lua names Shortest Path Forever
python3 tools/changelog.py --check
python3 tools/draw_icon.py            # redraws media/icon.svg; then run the pack's render_icon.py for the PNG and TGA
python3 tools/forever_tools/credits.py --check
python3 tools/check_family.py && python3 tools/check_store_page.py && python3 tools/check_copy.py docs/curseforge.md README.md
```

CI jobs: `deadcode`, `check`, `python`, `typecheck`, `generated`, `project-rules`, `workflows`, `secrets`, `package`; each is a
required check. `headless-smoke` is a commit status posted from the in-game agent, not a CI job. A release is a signed
`vX.Y.Z` tag after `python3 tools/changelog.py release X.Y.Z`; `release.yml` packages for GitHub and CurseForge.

## Layout and conventions

- `Core/` holds the namespace, GatherMate2 and skill data access, the planner and settings. `Journey/` holds the loop
  order and the tour. `UI/` holds the quest log panel, the tracker section and the map loop.
- `GatheringGuideForever_Skinning/` is a load-on-demand data addon holding the skinning spawns and yields (about 3 MB);
  `Core/Skinning.lua` loads it on the first skinning call. Data loaded at login stays inside the
  `tests/load_budget_spec.lua` budget, so bulky data for one profession goes in such an addon.
- Shortest Path Forever is reached only through `Core/Navigation.lua`, using its published `ShortestPathForever.API`
  (`NavigateRoute` with `{policy = "walking"}`, `ObserveStops`, `JourneyState`, `Cancel`, `Estimate`). Settings may read
  its saved farming options once, read-only. `tools/repo_rules.py` enforces this.
- Node skill requirements are `Data/NodeSkills.lua`, copied from SkillUp Forever's data; GatherMate2 does not hold
  them. A node new in WoW: Forever takes its row from a source named in that file and `THIRD_PARTY.md`.
- Never stretch art: draw at native aspect through `ns.Fit` (`Core/Core.lua`); `tools/lint_art.py` refuses a raw art
  setter elsewhere unless its line says `-- art-ok: reason` (WFA-27). A scalar `select(...)` in last position is
  parenthesized or carries `-- multi-value: reason`.
- Atlases from the client only, native aspect (`ns.Fit`), except the map pins, which are the addon's own art
  (`media/Nodes/`, `tools/export_nodes.py`). No minimap button, no chat messages. Vendored
  `tools/forever_tools` and `tools/forever_sim` refresh with
  `python3 tools/forever_tools/sync.py update --source ../forever-core`; never edit them here.
- `tools/forever-core.txt` pins the ForeverCore release and must equal the TOC's `X-Forever-Core`; the package
  carries that release under `Libs/ForeverCore`.

## Standards

- `wow-forever-addon`: https://github.com/cjber/forever-core/tree/main/.agents/skills/wow-forever-addon (the WFA-*
  requirements every WoW: Forever addon meets: UI look, assets, README and store page, CI and release)
- `repo-standards`: the RS-* requirements every cjber and agent-labs-dev repo meets; its `audit.py` checks this repo.

## Core flows

The flows players rely on, each walked by a scenario that must stay green (WFA-41). A change to
how one behaves ships as a CurseForge beta first.

- Open the Gathering page and see the best zones for your skills, with the rest a click away: `tests/sim/gathering_tour_scenario.lua`
- Search zones by name and open one to see its nodes and next zones: `tests/sim/gathering_tour_scenario.lua`
- Pick a zone and its tour starts, with the next node, your place in the loop and your skills in the tracker: `tests/sim/tour_reload_scenario.lua`
- A reload keeps a running tour on its node, and Stop tour ends it and clears the tracker: `tests/sim/tour_reload_scenario.lua`
- Farm for a list of herbs, ores, leather and fish and get the best zone for it: `tests/sim/farm_list_scenario.lua`
- Rank Skinning zones and walk a skinning tour with its pull instruction: `tests/sim/skinning_scenario.lua`
- See fishable zones when no pool is recorded: `tests/sim/fishing_scenario.lua`

## Waivers

- WFA-28: Fishing area levels and pool loot come from CMaNGOS classic-db, joined to Forever client tables and
  GatherMate2 pool IDs by `tools/gen_fishing.py`. Pool locations come only from GatherMate2 player records.
  Skinning uses Classic spawn positions and loot from CMaNGOS classic-db, joined to Forever maps and items by
  `tools/gen_skinning.py` and `tools/gen_skinning_yields.py`.
