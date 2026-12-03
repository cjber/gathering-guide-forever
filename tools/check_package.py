#!/usr/bin/env python3
"""Check the packager's output before an upload (forever_tools.package): every file the TOC and XML load ships,
nothing from development does, a licence file and THIRD_PARTY.md do (with README's `## Credits` and THIRD_PARTY's
`## Players`, WFA-10 and WFA-31), every spec that runs the addon passes on the packaged files, and the skinning data
addon ships beside the main folder, where the client finds it, never inside it.

    printf 'Package check\\n' > .release-notes.md
    <BigWigs packager release.sh> -d -z    # CI: the package job, with the release workflow's pinned packager
    python3 tools/check_package.py
"""

import argparse
import sys
from pathlib import Path

try:
    from tools.forever_tools import package
except ModuleNotFoundError:
    from forever_tools import package

ROOT = Path(__file__).resolve().parent.parent
POLICY = package.Policy(
    addons=("GatheringGuideForever", "GatheringGuideForever_Skinning"),
    specs=tuple(sorted(p.relative_to(ROOT).as_posix() for p in ROOT.glob("tests/*_spec.lua")))
    + ("tests/sim/exercise_scenario.lua", "tests/embedded_scenario.lua"),
    support=("tests", "tools/forever_sim"),
)


def nested(release: Path) -> list[str]:
    """A data addon left inside the main folder: the client lists only top-level AddOns folders, so it never loads."""
    main = POLICY.addons[0]
    return [
        f"{main}/{child}: the data addon is inside {main}; move-folders in .pkgmeta must put it beside it"
        for child in POLICY.addons[1:]
        if (release / main / child).exists()
    ]


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(add_help=False)
    parser.add_argument("--release-dir", type=Path, default=ROOT / ".release")
    release = parser.parse_known_args(argv)[0].release_dir
    problems = nested(release)
    for problem in problems:
        print(problem, file=sys.stderr)
    return package.main(ROOT, POLICY, argv) or (1 if problems else 0)


if __name__ == "__main__":
    sys.exit(main())
