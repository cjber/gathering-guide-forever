#!/usr/bin/env python3
"""Draw media/icon.svg: a 32 x 32 pixel-art pickaxe and seedling on a plain background.

Run `python3 tools/draw_icon.py` from the repository root, then the pack's render_icon.py for the PNG and TGA.
"""

from pathlib import Path

N = 32
PAL = {
    "k": "#1b1410",  # outline
    "s": "#aeb7c0",  # steel
    "S": "#e8edf1",  # steel light
    "d": "#6c7681",  # steel dark
    "w": "#9a6a34",  # wood
    "W": "#c79552",  # wood light
    "g": "#58a832",  # leaf
    "G": "#8fd35a",  # leaf light
    "h": "#2f6d22",  # leaf dark
}
BG = "#2a1f17"

grid = [["." for _ in range(N)] for _ in range(N)]


def put(x, y, c):
    if 0 <= x < N and 0 <= y < N:
        grid[y][x] = c


def line(x0, y0, x1, y1, c, w=1):
    steps = max(abs(x1 - x0), abs(y1 - y0))
    for i in range(steps + 1):
        x = round(x0 + (x1 - x0) * i / steps)
        y = round(y0 + (y1 - y0) * i / steps)
        for dx in range(w):
            for dy in range(w):
                put(x + dx, y + dy, c)


def outline(skip=()):
    out = []
    for y in range(N):
        for x in range(N):
            if grid[y][x] != ".":
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < N and 0 <= ny < N and grid[ny][nx] not in (".", "k"):
                    out.append((x, y))
                    break
    for x, y in out:
        grid[y][x] = "k"


leaf = [
    "...GG.",
    "..GGgg",
    ".GGggg",
    "GGgggh",
    ".gggh.",
    "..hh..",
]


def stamp(ox, oy, shape, flip=False):
    for j, row in enumerate(shape):
        r = row[::-1] if flip else row
        for i, ch in enumerate(r):
            if ch != ".":
                put(ox + i, oy + j, ch)


# Pickaxe: a haft running up to the right, and a curved steel head across its tip.
line(4, 27, 21, 10, "w", 2)
line(5, 26, 21, 10, "W")
cx, cy = 20, 11
for t in range(-7, 8):
    bow = round(2 * (1 - (t / 7) ** 2))
    x = cx + t + bow
    y = cy + t - bow
    for k in range(3):
        put(x - k, y, "s")
    put(x, y - 1, "S")
    put(x + 1, y - 1, "S")
    put(x - 2, y + 1, "d")
# One herb sprig at the foot of the haft: a stem with two leaves.
line(21, 30, 21, 25, "h", 1)
stamp(15, 21, leaf)
stamp(22, 22, leaf, flip=True)
outline()

rects = []
for y in range(N):
    for x in range(N):
        c = grid[y][x]
        if c != ".":
            rects.append(f'<rect x="{x * 8}" y="{y * 8}" width="8" height="8" fill="{PAL[c]}"/>')
svg = (
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 256 256" width="256" height="256"'
    ' shape-rendering="crispEdges">\n'
    "  <title>Gathering Guide Forever</title>\n"
    f'  <rect width="256" height="256" fill="{BG}"/>\n  ' + "\n  ".join(rects) + "\n</svg>\n"
)
Path("media/icon.svg").write_text(svg)
