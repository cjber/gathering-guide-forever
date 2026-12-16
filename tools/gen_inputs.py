"""The pinned sources the data generators read, fetched into tools/.cache and checked against their sha256.

Every pin is a named constant here: the classic-db commit, the GatherMate2 commit and the wago.tools builds, with the
sha256 of each file they name. A source that differs from its pin is rejected before it is cached, so a generator
never reads data its pin does not describe. `offline` uses the cache only.
"""

import gzip
import hashlib
from pathlib import Path

from forever_tools import wago

ROOT = Path(__file__).resolve().parents[1]
CACHE = ROOT / "tools" / ".cache"
USER_AGENT = "gathering-guide-forever generators (+https://github.com/cjber/gathering-guide-forever)"

CLASSIC_DB = "22b51464f1625f6ef6275771de1f5466c6f5d19e"
CLASSIC_DB_URL = (
    f"https://raw.githubusercontent.com/cmangos/classic-db/{CLASSIC_DB}/Full_DB/ClassicDB_1_12_1_z2815.sql.gz"
)
CLASSIC_DB_FILE = f"classicdb-{CLASSIC_DB[:7]}.sql.gz"

# GatherMate2 1.52.7 (tag 1.52.7), the release whose Constants.lua names the node and fishing-pool IDs.
GATHERMATE2 = "b8a6ff4dc6f39bdf39f7f1fb619cc9c67886e831"
GATHERMATE2_URL = f"https://raw.githubusercontent.com/Nevcairiel/GatherMate2/{GATHERMATE2}/Constants.lua"
GATHERMATE2_FILE = "GatherMate2-1.52.7-Constants.lua"

SHA256 = {
    CLASSIC_DB_FILE: "4f92db520868ab4e566726f68b5b2e380ae781209beaf22237b4f7f04600d0c0",
    GATHERMATE2_FILE: "61b04d9c4f95713a597d1711fe92d0f540da240c946bb0210522edea866ab738",
    "UiMap-1.60.1.70425.csv": "1f4aac70eaac015b1d2d0ea0faf6e3d7fb2cf7afdf45e5bb6772d9b80a72346b",
    "UiMapAssignment-1.60.1.70425.csv": "79267e8be8034e47daab14350411b3acc0b1f64e86efc9d821a217497254ca0a",
    "AreaTable-1.60.1.70425.csv": "0dd594a9b4f6eb80ddcf793f40b4d1d74b332363b76dfd06f73b0515a20830e8",
    "ItemSparse-1.60.1.70425.csv": "99e6d1df9055591cb39b42d3c352728591ee60ea99a32428136d7121eef436bc",
    "Item-1.60.1.71139.csv": "0f3a75bdd765a2138181e771f68a93be8a0f5124468164c40615b1e664582744",
    "ItemSparse-1.60.1.71139.csv": "04ef3ef49aed8f98b0ffe357f980b08afd6e32b62ef592afe03e620ab95e6648",
}


def pinned(url: str, name: str, offline: bool, validate=None) -> Path:
    """The cached file `name`, downloaded from `url` first unless `offline`; it must match SHA256[name]."""

    def check(data: bytes) -> None:
        digest = hashlib.sha256(data).hexdigest()
        if digest != SHA256[name]:
            raise ValueError(f"{name}: sha256 {digest} is not the pinned {SHA256[name]}")
        if validate:
            validate(data)

    wago.fetch(url, CACHE / name, user_agent=USER_AGENT, offline=offline, timeout=120, validate=check)
    return CACHE / name


def classic_db(offline: bool = False) -> Path:
    return pinned(CLASSIC_DB_URL, CLASSIC_DB_FILE, offline, gzip.decompress)


def gathermate2_constants(offline: bool = False) -> Path:
    return pinned(GATHERMATE2_URL, GATHERMATE2_FILE, offline)


def wago_csv(table: str, build: str, offline: bool = False) -> Path:
    """One wago.tools DB2 table at one build, whose sha256 is pinned in SHA256 under `<table>-<build>.csv`."""
    return pinned(wago.DB2_URL.format(name=table, build=build), f"{table}-{build}.csv", offline)
