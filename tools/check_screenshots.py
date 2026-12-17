"""Check that each README screenshot still matches its scene inputs."""

from pathlib import Path

from forever_tools.screens import files, main

ROOT = Path(__file__).resolve().parents[1]
LEAD_SOURCES = [
    "tools/screenshots.py",
    "tools/scenes.lua",
    "tools/screenshot_data/MiningData.lua",
    "UI/Panel.lua",
    "UI/Loop.lua",
    "Journey/Order.lua",
    "Core/Planner.lua",
    "Core/Skills.lua",
    "Core/GatherMate.lua",
    "Core/World.lua",
    "Data/NodeArt.lua",
    "Data/NodeNames.lua",
    "Data/NodeSkills.lua",
    "Data/SmallNodes.lua",
    "Locales/enUS.lua",
]
# The other images are captures of the game, not drawn here: each is its own scene and moves only when it is replaced.
CAPTURES = (
    "gathering-list.png",
    "gathering-overview.png",
    "gathering-skinning.png",
    "gathering-tour.png",
    "gathering-tracker.png",
    "gathering-zone.png",
)
SCENES = {
    "gathering-lead.png": lambda: files(ROOT, LEAD_SOURCES),
    **{name: (lambda name=name: files(ROOT, [f"docs/screenshots/{name}"])) for name in CAPTURES},
}

if __name__ == "__main__":
    raise SystemExit(main(ROOT / "docs" / "screenshots", SCENES))
