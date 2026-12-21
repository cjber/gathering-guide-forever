"""Check that each README screenshot still matches its scene inputs and fits CurseForge's gallery size limit."""

import sys
from pathlib import Path

from forever_tools.screens import files
from forever_tools.screens import main as screens_main

ROOT = Path(__file__).resolve().parents[1]
SHOTS = ROOT / "docs" / "screenshots"
GALLERY_LIMIT = 2_000_000  # bytes; CurseForge refuses gallery files of 2 MB or more
IMAGES = ("*.png", "*.gif")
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


def size_problems(folder: Path) -> list[str]:
    """Images at or over CurseForge's gallery limit."""
    return [
        f"{path.name}: {path.stat().st_size} bytes, at or over CurseForge's {GALLERY_LIMIT} byte gallery limit"
        for pattern in IMAGES
        for path in sorted(folder.glob(pattern))
        if path.is_file() and path.stat().st_size >= GALLERY_LIMIT
    ]


def main(argv: list[str] | None = None) -> int:
    problems = size_problems(SHOTS)
    if problems:
        for problem in problems:
            print(problem, file=sys.stderr)
        return 1
    return screens_main(SHOTS, SCENES, argv)


if __name__ == "__main__":
    raise SystemExit(main())
