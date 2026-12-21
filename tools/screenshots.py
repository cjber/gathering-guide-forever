"""Render docs/screenshots/gathering-lead.png: the Gathering Guide page of a running tour on the world map, drawn with
the WoW: Forever client's own art through forever-core's wowmock.

    FOREVER_CORE=/path/to/forever-core python3 tools/screenshots.py

The nodes are GatherMate2_Data's own Forever copper veins for Dun Morogh (tools/screenshot_data/MiningData.lua). The
loop, its length, its time, the skill-ups and the time to the goal come from the addon's own Journey/Order.lua and
Core/Planner.lua, run by tools/scenes.lua under LuaJIT. The route between the nodes is Shortest Path Forever's own
Path.FindSync, run by LuaJIT on its pinned sources, and drawn as its Route.lua draws a walk. The map is the client's art
with every overlay drawn, the pins are media/Nodes' own art and the page's rows follow UI/Panel.lua's measurements. The
saved lead is scaled to LEAD_WIDTH so the PNG sits under CurseForge's 2 MB gallery limit. The game client is never
started or read. The character is a chosen one, Mining 47 standing in Kharanos.
"""

import io
import json
import math
import os
import re
import subprocess
import sys
import tarfile
import tempfile
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
FOREVER_CORE = Path(os.environ.get("FOREVER_CORE", ROOT.parent / "forever-core")).expanduser()
OUT = ROOT / "docs/screenshots"
UI_ART_BUILD = "1.60.1.70124"
MAP_ID = 1426  # Dun Morogh
MINING = 47
PLAYER = (0.46, 0.53)  # Kharanos
QUEST_LOG_WIDTH = 333  # QuestLogOwnerMixin: the side panel's width
MAP_NAV = ("World", "Eastern Kingdoms", "Dun Morogh")
# Shortest Path Forever's sources, fetched at this commit into tools/.cache. Its geometry is its own Path.FindSync.
SPF_SHA = "8b50b841a06d49e629c642bd25e1bb5c77e6a335"
SPF_TARBALL = f"https://codeload.github.com/cjber/shortest-path-forever/tar.gz/{SPF_SHA}"
SPF_CACHE = ROOT / "tools/.cache" / f"spf-{SPF_SHA}"
# Route.lua: a walk is DOT 4 breadcrumbs every SPACING 9, each over a dark rim one unit wider at alpha 0.5.
SPF_DOT, SPF_RIM, SPF_SPACING = 4, 1, 9
SPF_PROGRAM = """
local ns = {}
for _, name in ipairs({
    "Data/Routes", "Data/Transports", "Data/Portals", "Data/Taxi", "Data/RoadCells", "Data/RoadEdges",
    "Transport/Model", "Routing/PathGrid", "Routing/Path", "Routing/Planner",
}) do
    assert(loadfile(name .. ".lua"))("ShortestPathForever", ns)
end
-- Journey/Hazards.lua's profile for the default settings: "Follow roads" at a 50% detour, no zone or town charged.
local function plain() return 1 end
local function never() return false end
local hazards = { key = "roads", roads = true, roadFactor = 1.5 }
hazards.Point, hazards.Chord, hazards.Near, hazards.Charged = plain, plain, never, never
assert(loadfile("tools/load_nav.lua"))(MAP)
local walks = {}
for index, leg in ipairs(LEGS) do
    local points, why = ns.Path.FindSync(MAP, leg[1], leg[2], false, hazards)
    assert(points, tostring(why))
    local out = {}
    for i, point in ipairs(points) do out[i] = string.format("[%.3f,%.3f]", point.x, point.y) end
    walks[index] = "[" .. table.concat(out, ",") .. "]"
end
print("[" .. table.concat(walks, ",") .. "]")
"""
PLAYER_ARROW = 27
PIN, NEXT_PIN = 14, 16  # UI/Loop.lua's PIN_SIZE and NEXT_SIZE
GOLD = (1.0, 0.82, 0.0)
MUTED = (0.6, 0.6, 0.6)
PANEL_PAD = 12  # UI/Panel.lua's PAD
FOOTER = 40
# The 2x render is dense enough to be 3.25 MB; this width keeps the lead at 1.86 MB, under CurseForge's 2 MB limit.
LEAD_WIDTH = 1440


def load_wowmock():
    sys.path.insert(0, str(FOREVER_CORE / "tools" / "wowmock"))
    import wowmock  # ty: ignore[import-not-found]  # found through FOREVER_CORE at run time

    for name, font in {
        "GameFontNormalMed3": wowmock.Font(wowmock.FRIZQT, 14, wowmock.NORMAL, (1, -1)),
        "GameFontNormalLarge2": wowmock.Font(wowmock.FRIZQT, 18, wowmock.NORMAL, (1, -1)),
    }.items():
        wowmock.FONTS.setdefault(name, font)
    return wowmock


def projections(wm, ui, path):
    """tools/scenes.lua's C_Map: each whole-zone UiMapAssignment's world box, as UiMapAssignment holds it."""
    names = ui.table("UiMap")
    rows = []
    for row in ui.table("UiMapAssignment").values():
        if (row["UiMin_0"], row["UiMin_1"], row["UiMax_0"], row["UiMax_1"]) == ("0", "0", "1", "1"):
            name = names.get(row["UiMapID"], {}).get("Name_lang", "?")
            box = (row["Region_0"], row["Region_1"], row["Region_3"], row["Region_4"])
            rows.append(f"[{row['UiMapID']}]={{{json.dumps(name)},{row['MapID']},{','.join(box)}}}")
    path.write_text("return {" + ",".join(rows) + "}")


def plan(wm, ui):
    """The addon's own tour plan for the scene's character, from tools/scenes.lua."""
    data = ROOT / "tools/screenshot_data/MiningData.lua"
    with tempfile.TemporaryDirectory() as folder:
        table = Path(folder) / "projections.lua"
        projections(wm, ui, table)
        env = {
            **os.environ,
            "ZONE": str(MAP_ID),
            "MINING": str(MINING),
            "PLAYER_X": str(PLAYER[0]),
            "PLAYER_Y": str(PLAYER[1]),
        }
        run = subprocess.run(
            ["luajit", str(ROOT / "tools/scenes.lua"), str(data), str(table)],
            cwd=ROOT,
            env=env,
            capture_output=True,
            text=True,
            check=True,
        )
    return json.loads(run.stdout)


def node_art():
    """Data/NodeArt.lua's picture of each node name, a file under media/Nodes."""
    text = (ROOT / "Data/NodeArt.lua").read_text()
    return {
        name: ROOT / "media/Nodes" / file
        for name, file in re.findall(
            r'\["([^"]+)"\] = "Interface\\\\AddOns\\\\GatheringGuideForever\\\\media\\\\Nodes\\\\([^"]+)"', text
        )
    }


def explored_art(wm, ui):
    """A uiMap's base art with every overlay drawn, as a character who has explored the whole zone sees it."""
    art = wm.map_art(ui, MAP_ID)
    for overlay in wm.map_overlays(ui, MAP_ID):
        wm.draw_overlay(ui, art, overlay.offset_x, overlay.offset_y, overlay.width, overlay.height, overlay.tiles)
    return art


def map_frame(wm, ui, map_image, on_map):
    """WorldMapFrame minimized as wowmock.world_map_frame draws it with the quest log shown, which is
    QUEST_LOG_WIDTH wider; on_map draws on the map before the chrome, clipped to the canvas container. Returns the
    canvas and its rects in UI units."""
    m = wm.WORLD_MAP_MARGIN
    w, h = wm.WORLD_MAP_WIDTH + QUEST_LOG_WIDTH, wm.WORLD_MAP_HEIGHT
    canvas = ui.canvas(w + 2 * m + 64, h + 2 * m)
    rock = ui.texture("interface/framegeneral/ui-background-rock.blp")
    wm.tiled(canvas, rock, m + 2, m + 21, w - 4, h - 23, rock.width / ui.scale, rock.height / ui.scale)
    container = (m + 2, m + wm.WORLD_MAP_SPACER, wm.WORLD_MAP_WIDTH - 5, h - 2 - wm.WORLD_MAP_SPACER)
    cx, cy, cw, ch = container
    scale = min(cw / map_image.width, ch / map_image.height)
    mw, mh = map_image.width * scale, map_image.height * scale
    mx, my = cx + (cw - mw) / 2, cy + (ch - mh) / 2
    rects = {"frame": (m, m, w, h), "container": container, "map": (mx, my, mw, mh)}
    rects["quests"] = (m + w - 3 - 330, m + 25, 330, h - 25 - 3)
    art = ui.canvas(canvas.width, canvas.height)
    art.draw(map_image, mx, my, mw, mh)
    on_map(art, rects)
    keep = wm.Image.new("L", art.image.size, 0)
    keep.paste(255, tuple(canvas.px(v) for v in (cx, cy, cx + cw, cy + ch)))
    art.image.putalpha(wm.ImageChops.multiply(art.image.getchannel("A"), keep))
    canvas.paste(art, 0, 0)
    canvas.draw(ui.atlas("_UI-Frame-InnerTopTile"), m + 2, m + 63, cw, 3)
    nav_x, nav_y = m + 2 + 64, m + 25
    nav_w = (m + wm.WORLD_MAP_WIDTH - 3 + wm.WORLD_MAP_NAVBAR_X_OFFSET) - nav_x
    nav_h = (m + wm.WORLD_MAP_SPACER - 9) - nav_y
    wm.nav_bar(canvas, nav_x, nav_y, nav_w, nav_h, MAP_NAV, MAP_NAV[1:])
    options_x, options_y = nav_x + nav_w + 10, nav_y + nav_h / 2 - 16 + 2
    canvas.draw(ui.atlas("common-dropdown-a-button"), options_x + 4, options_y + 6)
    toggle_x, toggle_y = cx + cw - 2 - 32, cy + ch - 1 - 32
    corner = ui.atlas("MapCornerShadow-Right")
    canvas.draw(corner, toggle_x + 32 + 2 - corner.width, toggle_y + 32 + 1 - corner.height)
    canvas.draw(ui.atlas("QuestCollapse-Hide-Up"), toggle_x, toggle_y, 32, 32)
    canvas.nine_slice(wm.camelot_layout(wm.PORTRAIT_FRAME_LAYOUT), m, m, w, h)
    portrait = ui.canvas(canvas.width, canvas.height)
    portrait.draw(ui.texture("interface/questframe/ui-questlog-bookicon.blp"), m - 5, m - 7, 62, 62)
    portrait.mask(ui.texture("interface/characterframe/tempportraitalphamask.blp"), m - 3, m - 7, 58, 58)
    canvas.paste(portrait, 0, 0)
    canvas.text(m + 58, m + 6, "Map & Quest Log", wm.FONTS["GameFontNormal"], justify="CENTER", width=w - 58 - 24)
    close_x = m + w + 1 - 24
    canvas.draw(ui.atlas("RedButton-Exit"), close_x, m, 24, 24)
    canvas.draw(ui.atlas("RedButton-Expand"), close_x - 1 - 24, m, 24, 24)
    return canvas, rects


def map_point(rects, x, y):
    mx, my, mw, mh = rects["map"]
    return mx + x * mw, my + y * mh


def spf_sources():
    """SPF_CACHE: the pinned Shortest Path Forever tarball, extracted on first use."""
    if (SPF_CACHE / "Routing/Path.lua").is_file():
        return SPF_CACHE
    with urllib.request.urlopen(SPF_TARBALL, timeout=300) as response:
        archive = response.read()
    staging = SPF_CACHE.with_name(SPF_CACHE.name + ".tmp")
    with tarfile.open(fileobj=io.BytesIO(archive)) as tar:
        members = []
        for member in tar.getmembers():
            parts = Path(member.name).parts[1:]
            if parts:
                member.name = str(Path(*parts))
                members.append(member)
        tar.extractall(staging, members, filter="data")
    staging.rename(SPF_CACHE)
    return SPF_CACHE


def whole_zone(ui):
    """The UiMapAssignment row placing MAP_ID's whole map on its continent, as SPF's own screenshots.py picks it."""
    (row,) = (r for r in ui.table("UiMapAssignment").values() if r["UiMapID"] == str(MAP_ID) and r["UiMin_0"] == "0")
    return row


def spf_walks(ui, points):
    """Path.FindSync's walk from each point to the next, the last back to the first, as map fractions."""
    row = whole_zone(ui)
    north_edge, south_edge, west_edge, east_edge = (float(row[f"Region_{i}"]) for i in (3, 0, 4, 1))

    def world(point):
        x, y = point
        return north_edge - y * (north_edge - south_edge), west_edge - x * (west_edge - east_edge)

    legs = []
    for start, goal in zip(points, points[1:] + points[:1], strict=True):
        (ax, ay), (bx, by) = world(start), world(goal)
        legs.append(f"{{ {{ x = {ax:.4f}, y = {ay:.4f} }}, {{ x = {bx:.4f}, y = {by:.4f} }} }}")
    program = f"local MAP = {row['MapID']}\nlocal LEGS = {{ {', '.join(legs)} }}\n{SPF_PROGRAM}"
    run = subprocess.run(["luajit", "-"], input=program, text=True, cwd=spf_sources(), capture_output=True)
    if run.returncode:
        raise SystemExit("Shortest Path's Path.FindSync failed:\n" + run.stderr)
    return [
        [((west_edge - w) / (west_edge - east_edge), (north_edge - n) / (north_edge - south_edge)) for n, w in walk]
        for walk in json.loads(run.stdout)
    ]


def route(wm, canvas, rects, walks, marks):
    """Route.lua's walk: breadcrumbs every SPF_SPACING along each walk, the distance carried across its bends, each
    dot over a larger dark rim, every rim beneath every dot. No crumb sits within a pin's radius of a stop."""
    dots = []
    for line in walks:
        pixels = [map_point(rects, x, y) for x, y in line]
        walked = 0.0
        for (ax, ay), (bx, by) in zip(pixels, pixels[1:], strict=False):
            length = math.hypot(bx - ax, by - ay)
            at = math.ceil(walked / SPF_SPACING) * SPF_SPACING - walked
            while length and at <= length:
                x, y = ax + (bx - ax) * at / length, ay + (by - ay) * at / length
                if all(math.hypot(x - mx, y - my) >= radius for mx, my, radius in marks):
                    dots.append((x, y))
                at += SPF_SPACING
            walked += length
    scale = canvas.ui.scale
    for radius, colour in ((SPF_DOT / 2 + SPF_RIM, (10, 10, 10, 128)), (SPF_DOT / 2, (*wm.rgba255(GOLD)[:3], 255))):
        layer = wm.Image.new("RGBA", canvas.image.size)
        draw = wm.ImageDraw.Draw(layer)
        for x, y in dots:
            draw.ellipse(
                ((x - radius) * scale, (y - radius) * scale, (x + radius) * scale, (y + radius) * scale), fill=colour
            )
        canvas.image = wm.Image.alpha_composite(canvas.image, layer)


def nine_slice(wm, canvas, atlas, x, y, w, h, margin):
    """An atlas stretched between four fixed corners, as Panel.lua's nine-slice textures are."""
    art = wm.Atlas(atlas.name, atlas.image, atlas.width, atlas.height, False, False)
    art.slice = (margin, margin, margin, margin)
    canvas.draw(art, x, y, w, h)


def panel_row_header(wm, canvas, x, y, w, title, trailing):
    """Panel.lua's section header: the expanded list-header art, its title at 8 and a muted note before the toggle."""
    ui = canvas.ui
    canvas.draw(ui.atlas("options_listexpand_left"), x, y, 12, 26)
    canvas.draw(ui.atlas("_options_listexpand_middle"), x + 12, y, w - 12 - 28, 26)
    canvas.draw(ui.atlas("options_listexpand_right_expanded"), x + w - 28, y, 28, 26)
    canvas.text(x + 8, y, title, wm.FONTS["GameFontNormalMed3"], box_height=26)
    canvas.text(x, y, trailing, wm.FONTS["GameFontHighlightSmall"], MUTED, box_height=26, justify="RIGHT", width=w - 26)


def fitted(canvas, names, font, room):
    """Panel.lua's one-line names row: the colour-coded names that fit the room, the one that does not cut short."""
    out, used = [], 0
    for entry in names.split("  "):
        plain = re.sub(r"\|c[0-9a-f]{8}|\|r", "", entry)
        gap = canvas.text_width("  ", font) if out else 0
        width = canvas.text_width(plain, font)
        if used + gap + width <= room:
            out.append(entry)
            used += gap + width
            continue
        colour = entry[:10]
        for end in range(len(plain), 0, -1):
            if used + gap + canvas.text_width(plain[:end] + "...", font) <= room:
                out.append(f"{colour}{plain[:end]}...|r")
                break
        break
    return "  ".join(out)


def panel(wm, ui, canvas, rect, scene, art):
    """The Gathering Guide page in the quest log pane, laid out to UI/Panel.lua's measurements."""
    px, py, pw, ph = rect
    fonts = wm.FONTS
    canvas.fill(px, py, pw, ph, (0.055, 0.05, 0.045, 1))
    for fx, fy, fw, fh in ((px, py, pw, 1), (px, py + ph - 1, pw, 1), (px, py, 1, ph), (px + pw - 1, py, 1, ph)):
        canvas.fill(fx, fy, fw, fh, (0.32, 0.27, 0.18, 1))
    left, width = px + PANEL_PAD, pw - 2 * PANEL_PAD - 8
    # The heading: a back arrow and the title over the skill line.
    canvas.draw(ui.atlas("common-icon-backarrow"), px + 14, py + 8, 30, 30)
    canvas.text(px + 40, py + 6, "Gathering Guide", fonts["GameFontNormalLarge2"], justify="CENTER", width=pw - 80)
    canvas.text(
        px + 40,
        py + 28,
        f"Mining {MINING} · Fishing 1",
        fonts["GameFontHighlightSmall"],
        justify="CENTER",
        width=pw - 80,
    )
    y = py + 47
    # The zone card.
    card_h = 88
    nine_slice(wm, canvas, ui.atlas("ui-journeys-renown-button"), left - 6, y - 6, width + 12, card_h + 12, 12)
    ring = 58
    cx, cy = left + 40, y + card_h / 2
    canvas.draw(ui.atlas("ui-journeys-renown-radial-bar"), cx - ring / 2 - 4, cy - ring / 2 - 4, ring + 8, ring + 8)
    icon = ui.texture(134566)
    inner = canvas.ui.canvas(canvas.width, canvas.height)
    inner.draw(icon, cx - ring * 0.32, cy - ring * 0.32, ring * 0.64, ring * 0.64)
    mask = ui.atlas("CircleMaskScalable")
    inner.mask(mask.image, cx - ring * 0.32, cy - ring * 0.32, ring * 0.64, ring * 0.64)
    canvas.paste(inner, 0, 0)
    canvas.text(left + 76, y + 14, "Dun Morogh", fonts["GameFontNormalMed3"])
    canvas.text(left + 76, y + 34, f"{scene['rate']:.1f} skill-ups per 10 min", fonts["GameFontHighlightSmall"])
    goal = scene["goal"]
    minutes = max(1, round(goal["seconds"] / 60))
    canvas.text(
        left + 76, y + 50, f"Mining to {goal['to']} in about {minutes} min", fonts["GameFontHighlightSmall"], MUTED
    )
    loop = max(1, round(scene["seconds"] / 60))
    canvas.text(left + 76, y + 64, f"{scene['count']} nodes · {loop} min loop", fonts["GameFontHighlightSmall"], MUTED)
    bar_w, bar_h = 70, 6
    bx, by = left + width - 10 - bar_w, y + card_h - 8 - bar_h
    canvas.fill(bx, by, bar_w, bar_h, (0.03, 0.03, 0.03, 0.9))
    canvas.fill(bx, by, bar_w * MINING / goal["to"], bar_h, (1, 0.8, 0.1, 1))
    y += card_h + 14
    # The nodes on the tour.
    panel_row_header(wm, canvas, left, y, width, "On this tour", "skill")
    y += 26
    canvas.draw(ui.atlas("common-button-list-large"), left, y, width, 20)
    canvas.draw(icon.crop((4, 4, icon.width - 4, icon.height - 4)), left + 6, y + 1, 18, 18)
    canvas.text(left + 30, y, f"|cffffff00{scene['node']}|r", fonts["GameFontNormal"], box_height=20)
    canvas.text(
        left,
        y,
        str(scene["count"]),
        fonts["GameFontHighlightSmall"],
        box_height=20,
        justify="RIGHT",
        width=width - 113 + 0,
    )
    canvas.text(
        left + width - 101,
        y,
        f"{scene['after']} at {scene['at']}",
        fonts["GameFontHighlightSmall"],
        MUTED,
        box_height=20,
        width=68,
    )
    canvas.text(left, y, "1", fonts["GameFontHighlightSmall"], box_height=20, justify="RIGHT", width=width - 10)
    y += 20
    wm.minimal_checkbox(canvas, left, y, "Skip nodes with no skill-up", size=22, checked=True)
    y += 28
    # The zones to move on to as the skills rise.
    panel_row_header(wm, canvas, left, y, width, "Next zones", f"per 10 min at {scene['later']}")
    y += 30
    for zone in scene["next"]:
        canvas.draw(ui.atlas("common-button-list-large"), left, y, width, 46)
        canvas.text(left + 12, y + 7, zone["name"], fonts["GameFontNormalMed3"])
        canvas.text(
            left, y + 8, f"{zone['rate']:.1f}", fonts["GameFontHighlightLarge"], justify="RIGHT", width=width - 12
        )
        canvas.text(
            left + 12,
            y + 26,
            fitted(canvas, zone["names"], fonts["GameFontHighlightSmall"], width - 24),
            fonts["GameFontHighlightSmall"],
        )
        y += 50
    return y


def stop_button(wm, canvas, rect):
    px, py, pw, ph = rect
    wm.three_slice_button(canvas, px + (pw - 130) / 2, py + ph - FOOTER + 8, 130, 24, "Stop tour")


def crop(canvas, x, y, w, h):
    out = canvas.ui.canvas(w, h)
    out.paste(canvas, -x, -y)
    return out


def render():
    wm = load_wowmock()
    ui = wm.Ui(build=UI_ART_BUILD, scale=2)
    scene = plan(wm, ui)
    art = node_art()
    points = [(node["x"], node["y"]) for node in scene["order"]]
    walks = spf_walks(ui, points)
    arrow = ui.atlas("UI-WorldMapArrow")

    def on_map(canvas, rects):
        for index, node in reversed(list(enumerate(scene["order"]))):
            size = NEXT_PIN if index == 0 else PIN
            x, y = map_point(rects, node["x"], node["y"])
            picture = wm.Image.open(art[node["name"]]).convert("RGBA")
            canvas.draw(picture, x - size / 2, y - size / 2, size, size, color=(1, 1, 1, 0.95 if index == 0 else 0.8))
        # Route.lua leaves a gap around the current stop only: a 10-unit stop radius, a 2-unit gap and the crumb.
        marks = [(*map_point(rects, scene["order"][0]["x"], scene["order"][0]["y"]), 12 + SPF_DOT / 2 + SPF_RIM)]
        route(wm, canvas, rects, walks, marks)
        x, y = map_point(rects, *PLAYER)
        canvas.draw(arrow, x - PLAYER_ARROW / 2, y - PLAYER_ARROW / 2, PLAYER_ARROW, PLAYER_ARROW)

    canvas, rects = map_frame(wm, ui, explored_art(wm, ui), on_map)
    panel(wm, ui, canvas, rects["quests"], scene, art)
    stop_button(wm, canvas, rects["quests"])
    return canvas, rects


def main():
    canvas, rects = render()
    frame_x, frame_y, frame_w, frame_h = rects["frame"]
    # The portrait's book overhangs the frame's top left; the other edges are the frame's own.
    lead = crop(canvas, frame_x - 8, frame_y - 8, frame_w + 8 + 2, frame_h + 8 + 2)
    wm = load_wowmock()
    height = round(lead.image.height * LEAD_WIDTH / lead.image.width)
    lead.image = lead.image.resize((LEAD_WIDTH, height), wm.Image.Resampling.LANCZOS)
    lead.save(OUT / "gathering-lead.png")


if __name__ == "__main__":
    main()
