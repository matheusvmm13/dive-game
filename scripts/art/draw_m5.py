"""Draw the M5 small art that the UI needs and that the kit lacks. Standard library only."""

import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import draw_kit  # noqa: E402

AMBER = draw_kit.AMBER
OXBLOOD = draw_kit.OXBLOOD


def lip_fatal():
    """Amber stripes on oxblood, the lip of a tile that ends the dive (ART_BIBLE 4.5)."""
    img = draw_kit.Img(8, 8)
    for y in range(8):
        for x in range(8):
            img.put(x, y, AMBER if (x + y) % 4 < 2 else OXBLOOD)
    img.save("assets/sprites/ui/ui_lip_fatal_8.png")




def _star_mask(size):
    import math
    cx = cy = (size - 1) / 2.0
    pts = []
    for i in range(10):
        r = 7.6 if i % 2 == 0 else 3.4
        a = -math.pi / 2 + i * math.pi / 5
        pts.append((cx + r * math.cos(a), cy + 0.6 + r * math.sin(a)))
    mask = set()
    for y in range(size):
        for x in range(size):
            inside = False
            j = len(pts) - 1
            for i in range(len(pts)):
                xi, yi = pts[i]
                xj, yj = pts[j]
                if (yi > y) != (yj > y) and x < (xj - xi) * (y - yi) / (yj - yi) + xi:
                    inside = not inside
                j = i
            if inside:
                mask.add((x, y))
    return mask


def bubble():
    """A 6 px bubble ring with one highlight pixel (ART_BIBLE 12: every action bursts bubbles)."""
    img = draw_kit.Img(6, 6)
    ring = ((2, 0), (3, 0), (1, 1), (4, 1), (0, 2), (5, 2), (0, 3), (5, 3), (1, 4), (4, 4), (2, 5), (3, 5))
    for x, y in ring:
        img.put(x, y, draw_kit.NAMED["parchment"])
    img.put(2, 2, draw_kit.NAMED["current"])
    img.save("assets/sprites/fx/fx_bubble_6.png")


def _cartridge(main, high, low, rim, window, rivet, plate, name):
    """80x80 cartridge: brass frame, 4 rivets, a dark window for the 48 px card art at (16, 6), a slot plate bottom left."""
    n = draw_kit.NAMED
    ink = n["ink"]
    img = draw_kit.Img(80, 80)
    img.rect(1, 1, 78, 78, n[main])
    img.rect(2, 1, 76, 2, n[high])
    img.rect(1, 2, 1, 76, n[high])
    img.rect(2, 77, 76, 2, n[low])
    img.rect(78, 2, 1, 76, n[low])
    img.frame(0, 0, 80, 80, ink)
    for x, y in ((0, 0), (79, 0), (0, 79), (79, 79)):
        img.px[(y * 80 + x) * 4 + 3] = 0
    img.rect(14, 4, 52, 54, ink)
    img.rect(15, 5, 50, 52, n[rim])
    img.rect(16, 6, 48, 50, n[window])
    img.rect(16, 54, 48, 2, n["ink"])
    for x, y in ((6, 6), (71, 6), (6, 50), (71, 50)):
        img.rect(x, y, 3, 3, n[rivet])
        img.put(x + 2, y + 2, n[low])
        img.put(x, y, n[high])
    img.rect(6, 62, 30, 14, ink)
    img.rect(7, 63, 28, 12, n[plate])
    img.rect(7, 74, 28, 1, n[low])
    for y in (64, 68, 72):
        img.rect(44, y, 28, 2, n[low])
        img.rect(44, y - 1 if y > 64 else y, 28, 1, n[high])
    img.save("assets/sprites/ui/ui_cartridge_%s_80.png" % name)


def cartridges():
    _cartridge("brass", "amber", "bronze", "sea", "deep", "gold", "parchment", "idle")
    _cartridge("brass", "gold", "bronze", "current", "deep", "gold", "parchment", "hover")
    _cartridge("gold", "parchment", "brass", "parchment", "deep", "parchment", "parchment", "selected")
    _cartridge("trench", "sea", "ink", "trench", "ink", "sea", "sea", "dim")


def deck():
    """The belt deck: 128x32 and seamless across x, chevrons every 16 px."""
    n = draw_kit.NAMED
    ink = n["ink"]
    img = draw_kit.Img(128, 32)
    img.rect(0, 0, 128, 32, n["trench"])
    img.rect(0, 0, 128, 2, n["current"])
    img.rect(0, 2, 128, 2, n["sea"])
    img.rect(0, 28, 128, 4, ink)
    img.rect(0, 26, 128, 2, n["sea"])
    img.rect(0, 8, 128, 16, n["deep"])
    img.rect(0, 7, 128, 1, ink)
    img.rect(0, 24, 128, 1, ink)
    for base in range(0, 128, 16):
        for k in range(5):
            img.put(base + 4 + k, 16 - 4 + k, n["current"])
            img.put(base + 4 + k, 16 + 3 - k, n["current"])
            img.put(base + 5 + k, 16 - 4 + k, n["sea"])
            img.put(base + 5 + k, 16 + 3 - k, n["sea"])
        img.put(base + 8, 5, n["gold"])
        img.put(base + 8, 26, n["brass"])
    img.save("assets/sprites/ui/ui_deck_128x32.png")


def hatches():
    """Deck hatches (ART_BIBLE 7.3): closed door, open cavity, and the lamp that sits over the Slot 5 hatch."""
    n = draw_kit.NAMED
    ink = n["ink"]

    def base():
        img = draw_kit.Img(32, 32)
        img.rect(0, 0, 32, 32, ink)
        img.rect(1, 1, 30, 30, n["brass"])
        img.rect(2, 1, 28, 1, n["amber"])
        img.rect(1, 29, 30, 2, n["bronze"])
        img.rect(3, 3, 26, 26, ink)
        img.rect(4, 4, 24, 24, n["trench"])
        for x, y in ((0, 0), (31, 0), (0, 31), (31, 31)):
            img.px[(y * 32 + x) * 4 + 3] = 0
        return img

    closed = base()
    closed.rect(6, 6, 20, 20, ink)
    closed.rect(7, 7, 18, 18, n["bronze"])
    closed.rect(7, 7, 18, 1, n["amber"])
    closed.rect(7, 7, 1, 18, n["brass"])
    closed.rect(10, 14, 12, 4, ink)
    closed.rect(11, 15, 10, 2, n["gold"])
    for x, y in ((8, 8), (22, 8), (8, 22), (22, 22)):
        closed.rect(x, y, 2, 2, n["sage"])
    closed.save("assets/sprites/ui/ui_hatch_closed_32.png")
    opened = base()
    opened.rect(6, 6, 20, 20, ink)
    opened.rect(7, 7, 18, 18, n["deep"])
    opened.rect(7, 7, 18, 2, n["sea"])
    opened.rect(7, 24, 18, 1, n["current"])
    opened.rect(6, 6, 3, 20, n["bronze"])
    opened.rect(6, 6, 1, 20, ink)
    opened.save("assets/sprites/ui/ui_hatch_open_32.png")
    lamp = draw_kit.Img(32, 32)
    lamp.rect(11, 0, 10, 5, ink)
    lamp.rect(12, 1, 8, 3, n["gold"])
    lamp.rect(13, 1, 3, 1, n["parchment"])
    lamp.rect(14, 4, 4, 1, n["brass"])
    lamp.save("assets/sprites/ui/ui_hatch_lamp_32.png")


def tier_badges():
    """The five tier shapes of ART_BIBLE 6.1 in the tier colours, outlined in `ink`. The numeral is drawn over it."""
    size = 16
    named = draw_kit.NAMED
    ink = named["ink"]
    cx = cy = (size - 1) / 2.0
    masks = {}
    masks["circle"] = {(x, y) for y in range(size) for x in range(size) if (x - cx) ** 2 + (y - cy) ** 2 <= 7.2 ** 2}
    masks["diamond"] = {(x, y) for y in range(size) for x in range(size) if abs(x - cx) + abs(y - cy) <= 7.6}
    masks["triangle"] = {(x, y) for y in range(size) for x in range(size)
                         if 1 <= y <= 14 and abs(x - cx) <= (y - 0.5) * 0.52 + 0.5}
    masks["square"] = {(x, y) for y in range(1, 15) for x in range(1, 15)}
    masks["star"] = _star_mask(size)
    colours = {"circle": "current", "diamond": "sage", "triangle": "amber", "square": "gold", "star": "parchment"}
    for shape, mask in masks.items():
        img = draw_kit.Img(size, size)
        for (x, y) in mask:
            edge = any((x + dx, y + dy) not in mask for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)))
            img.put(x, y, ink if edge else named[colours[shape]])
        img.save("assets/sprites/ui/ui_badge_%s_16.png" % shape)


STRATA = ("shallows", "streets", "tunnels", "foundations", "vault")
D_PROPS = "assets/sprites/underwater-diving-files/PNG/environment/props.png"
G_PROPS = "assets/sprites/Super Grotto Escape Files/Assets/Props/Sprites"
# name -> (source, crop rect in the source or None for the whole file)
WALL_PROP_SOURCES = {
    "kelp": (D_PROPS, (608, 310, 64, 80)),
    "coral": (D_PROPS, (508, 320, 62, 66)),
    "bush": (D_PROPS, (428, 326, 66, 62)),
    "crate": (G_PROPS + "/crate.png", None),
    "bigcrate": (G_PROPS + "/big-crate.png", None),
    "pipes": (G_PROPS + "/pipes.png", None),
    "ventpipes": (G_PROPS + "/vent-pipes.png", None),
    "column": (G_PROPS + "/metal-column.png", None),
    "support": (G_PROPS + "/support.png", None),
    "platform": (G_PROPS + "/floating-platform.png", None),
    "terminal": (G_PROPS + "/terminal.png", None),
}
WALL_PROP_SETS = {
    "shallows": ("kelp", "coral", "bush"),
    "streets": ("kelp", "crate", "bigcrate"),
    "tunnels": ("pipes", "column", "support", "crate"),
    "foundations": ("pipes", "ventpipes", "column", "bigcrate"),
    "vault": ("support", "platform", "terminal", "column"),
}


def hud_plates():
    """The brass plate (9-slice, 8 px corners) and the glass well (9-slice, 5 px corners) that the HUD objects sit on."""
    n = draw_kit.NAMED
    ink, deep, brass, gold, bronze, trench, sea = n["ink"], n["deep"], n["brass"], n["gold"], n["bronze"], n["trench"], n["sea"]
    plate = draw_kit.Img(24, 24)
    plate.rect(0, 0, 24, 24, ink)
    plate.rect(1, 1, 22, 22, brass)
    plate.rect(2, 2, 20, 1, gold)
    plate.rect(2, 21, 20, 1, bronze)
    plate.rect(3, 3, 18, 18, ink)
    plate.rect(4, 4, 16, 16, deep)
    plate.rect(4, 19, 16, 1, trench)
    for cx, cy in ((2, 3), (21, 3), (2, 20), (21, 20)):
        plate.put(cx, cy, gold)
    plate.save("assets/sprites/ui/ui_hudplate_24.png")
    well = draw_kit.Img(16, 16)
    well.rect(0, 0, 16, 16, ink)
    well.rect(1, 1, 14, 14, trench)
    well.rect(2, 2, 12, 12, ink)
    well.rect(2, 13, 12, 1, deep)
    well.rect(1, 14, 14, 1, sea)
    well.save("assets/sprites/ui/ui_well_16.png")


def power_cells():
    """A 16x24 power cell: terminal cap, body and a bolt. Charged is gold on ink, empty is a dark outline."""
    n = draw_kit.NAMED
    ink, gold, amber, trench, brass, deep, sea = n["ink"], n["gold"], n["amber"], n["trench"], n["brass"], n["deep"], n["sea"]
    rows = ((9, 10), (8, 9), (7, 8), (6, 7, 8, 9, 10), (8, 9), (7, 8), (6, 7), (5, 6))
    bolt = [(x, 8 + dy) for dy, xs in enumerate(rows) for x in xs]
    for name, body, rim, mark in (("charged", amber, gold, ink), ("empty", deep, trench, sea)):
        img = draw_kit.Img(16, 24)
        img.rect(5, 0, 6, 3, ink)
        img.rect(6, 1, 4, 1, rim)
        img.rect(2, 2, 12, 22, ink)
        img.rect(3, 3, 10, 20, body)
        img.rect(3, 3, 10, 1, rim)
        img.rect(3, 22, 10, 1, brass if name == "charged" else ink)
        for x, y in bolt:
            img.put(x, y, mark)
        img.save("assets/sprites/ui/ui_cell_%s_16x24.png" % name)


def gem():
    """A 16 px gold gem: the marker of the depth track and the icon of the ledger plaque."""
    n = draw_kit.NAMED
    ink, gold, amber, parchment, brass = n["ink"], n["gold"], n["amber"], n["parchment"], n["brass"]
    img = draw_kit.Img(16, 16)
    for y in range(16):
        half = 7 - abs(y - 7) if y <= 7 else 7 - abs(y - 8)
        for x in range(8 - half - 1, 8 + half + 1):
            img.put(x, y, ink)
    for y in range(16):
        half = 6 - abs(y - 7) if y <= 7 else 6 - abs(y - 8)
        if half < 0:
            continue
        for x in range(8 - half - 1, 8 + half + 1):
            colour = gold if x < 8 else amber
            if y > 8:
                colour = amber if x < 8 else brass
            img.put(x, y, colour)
    img.put(5, 6, parchment)
    img.put(6, 5, parchment)
    img.put(6, 6, parchment)
    img.save("assets/sprites/ui/ui_gem_16.png")


def chevron():
    """A 16 px down chevron in parchment; the HUD tints it (drain, depth)."""
    parchment = draw_kit.NAMED["parchment"]
    img = draw_kit.Img(16, 16)
    for i in range(6):
        for x in (2 + i, 3 + i, 13 - i, 12 - i):
            img.put(x, 4 + i, parchment)
            img.put(x, 5 + i, parchment)
    img.save("assets/sprites/ui/ui_chevron_16.png")


def _hash(x, y, salt):
    n = (x * 374761393 + y * 668265263 + salt * 2147483647) & 0xFFFFFFFF
    n = ((n ^ (n >> 13)) * 1274126177) & 0xFFFFFFFF
    return (n ^ (n >> 16)) & 0xFFFFFFFF


def wall_face(stratum):
    """A seamless 64x64 rock face: stones with ink cracks and a lit top-left edge (ART_BIBLE 4.1)."""
    import png_io
    ramps = png_io.read_ramps()
    named = {name: (r, g, b) for name, r, g, b in png_io.read_palette()}
    ramp = [named[name] for name in ramps[stratum]]
    size, cell = 64, 16
    points = []
    for gy in range(size // cell):
        for gx in range(size // cell):
            jx = _hash(gx, gy, 1) % 9 - 4
            jy = _hash(gx, gy, 2) % 9 - 4
            points.append((gx * cell + cell // 2 + jx, gy * cell + cell // 2 + jy))
    img = draw_kit.Img(size, size)
    for y in range(size):
        for x in range(size):
            best, second, which = 1e9, 1e9, 0
            for index, (px, py) in enumerate(points):
                dx = min(abs(x - px), size - abs(x - px))
                dy = min(abs(y - py), size - abs(y - py))
                dist = (dx * dx + dy * dy) ** 0.5
                if dist < best:
                    second, best, which = best, dist, index
                elif dist < second:
                    second = dist
            if second - best < 1.6:
                colour = png_io_ink(named)
            else:
                body = ramp[1] if _hash(which, 7, 3) % 3 else ramp[0]
                px, py = points[which]
                lit = (x - px) + (y - py) < -6 and second - best < 4.2
                colour = ramp[2] if lit else body
            img.put(x, y, colour)
    img.save("assets/sprites/walls/wall_face_%s_64.png" % stratum)


def png_io_ink(named):
    return named["ink"]


def wall_props():
    import subprocess
    import tempfile
    import png_io
    root = draw_kit.ROOT
    here = os.path.dirname(os.path.abspath(__file__))
    written = []
    for name, (src, rect) in WALL_PROP_SOURCES.items():
        width, height, rgba = png_io.read_png(os.path.join(root, src))
        x0, y0, rw, rh = rect if rect else (0, 0, width, height)
        min_x, min_y, max_x, max_y = width, height, -1, -1
        for y in range(y0, min(y0 + rh, height)):
            for x in range(x0, min(x0 + rw, width)):
                if rgba[(y * width + x) * 4 + 3] > 0:
                    min_x, min_y = min(min_x, x), min(min_y, y)
                    max_x, max_y = max(max_x, x), max(max_y, y)
        cw, ch = max_x - min_x + 1, max_y - min_y + 1
        crop = bytearray(cw * ch * 4)
        for y in range(ch):
            row = ((min_y + y) * width + min_x) * 4
            crop[y * cw * 4:(y + 1) * cw * 4] = rgba[row:row + cw * 4]
        tmp = os.path.join(tempfile.gettempdir(), "wallprop_%s.png" % name)
        png_io.write_png(tmp, cw, ch, bytes(crop))
        for stratum in STRATA:
            if name not in WALL_PROP_SETS[stratum]:
                continue
            dest = "assets/sprites/props/prop_wall_%s_%s_%dx%d.png" % (name, stratum, cw, ch)
            subprocess.run([sys.executable, "-I", os.path.join(here, "ramp_swap.py"), tmp,
                            os.path.join(root, dest), stratum], check=True, cwd=root)
            written.append(dest)
    return written

def kit():
    """The menu kit: a 9-slice button in four states (6 px corners), a parchment card, a check box in two states, a slider grabber."""
    n = draw_kit.NAMED
    ink, deep, brass, gold, bronze, trench, sea = n["ink"], n["deep"], n["brass"], n["gold"], n["bronze"], n["trench"], n["sea"]
    amber, parchment, oxblood, sage = n["amber"], n["parchment"], n["oxblood"], n["sage"]

    def button(name, face, light, dark, edge):
        img = draw_kit.Img(24, 24)
        img.rect(0, 0, 24, 24, edge)
        img.rect(1, 1, 22, 22, face)
        img.rect(1, 1, 22, 1, light)
        img.rect(1, 1, 1, 22, light)
        img.rect(1, 21, 22, 2, dark)
        img.rect(22, 1, 1, 22, dark)
        img.save("assets/sprites/ui/ui_btn_%s_24.png" % name)

    button("idle", brass, amber, bronze, ink)
    button("hot", gold, parchment, amber, ink)
    button("down", bronze, brass, oxblood, ink)
    button("dim", trench, sea, deep, ink)

    card = draw_kit.Img(24, 24)
    card.rect(0, 0, 24, 24, ink)
    card.rect(1, 1, 22, 22, parchment)
    card.rect(1, 20, 22, 3, amber)
    card.rect(1, 21, 22, 2, brass)
    card.rect(2, 2, 20, 1, gold)
    card.save("assets/sprites/ui/ui_card_24.png")

    def box(name, on):
        img = draw_kit.Img(16, 16)
        img.rect(0, 0, 16, 16, ink)
        img.rect(1, 1, 14, 14, brass)
        img.rect(2, 2, 12, 12, ink)
        img.rect(3, 3, 10, 10, deep)
        img.rect(3, 12, 10, 1, trench)
        if on:
            img.rect(4, 4, 8, 8, gold)
            img.rect(4, 4, 8, 1, parchment)
            img.rect(4, 11, 8, 1, amber)
        img.save("assets/sprites/ui/ui_check_%s_16.png" % name)

    box("off", False)
    box("on", True)
    grab = draw_kit.Img(12, 20)
    grab.rect(0, 0, 12, 20, ink)
    grab.rect(1, 1, 10, 18, brass)
    grab.rect(1, 1, 10, 1, gold)
    grab.rect(1, 17, 10, 2, bronze)
    grab.rect(5, 5, 2, 10, ink)
    grab.save("assets/sprites/ui/ui_grabber_12x20.png")



if __name__ == "__main__" and len(sys.argv) > 1:
    if sys.argv[1] == "walls":
        for s in STRATA:
            wall_face(s)
    elif sys.argv[1] == "hatches":
        hatches()
    elif sys.argv[1] == "cartridges":
        cartridges()
        deck()
    elif sys.argv[1] == "hud":
        hud_plates()
        power_cells()
        gem()
        chevron()
    elif sys.argv[1] == "kit":
        kit()
    elif sys.argv[1] == "bubble":
        bubble()
    elif sys.argv[1] == "badges":
        tier_badges()
    elif sys.argv[1] == "props":
        for path in wall_props():
            print(path)


if __name__ == "__main__" and len(sys.argv) == 1:
    lip_fatal()
