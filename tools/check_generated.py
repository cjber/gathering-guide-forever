#!/usr/bin/env python3
"""Regenerate committed data twice and require fresh, byte-stable results."""

import argparse
import subprocess
import sys
from pathlib import Path

from forever_tools import generated

ROOT = Path(__file__).resolve().parent.parent
OUTPUTS = [
    "Data/FishingLevels.lua",
    "Data/FishingPools.lua",
    "Data/NodeYields.lua",
    "Data/SkinningItems.lua",
    "GatheringGuideForever_Skinning/SkinningSpawns.lua",
    "GatheringGuideForever_Skinning/SkinningYields.lua",
]
GENERATORS = ["gen_fishing.py", "gen_node_yields.py", "gen_skinning.py", "gen_skinning_yields.py"]


def outputs(root: Path) -> dict[str, bytes]:
    return {name: (root / name).read_bytes() for name in OUTPUTS}


def regenerate(scratch: Path, offline: bool) -> None:
    for name in OUTPUTS:
        (scratch / name).unlink()
    for generator in GENERATORS:
        subprocess.run(
            [sys.executable, f"tools/{generator}", *(["--offline"] if offline else [])], cwd=scratch, check=True
        )


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--offline", action="store_true")
    generated.check_generated(
        ROOT,
        outputs=outputs,
        regenerate=regenerate,
        offline=parser.parse_args().offline,
        success="Generated data is fresh and byte-stable.",
    )


if __name__ == "__main__":
    main()
