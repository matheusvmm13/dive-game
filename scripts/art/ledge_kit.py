"""S4-07: compose the 12 ledges (64x64) and their stratum variants. Standard library only.

The base ledge is drawn by script in the look of the approved anchor (sandy top, sea-blue front,
ink outline). The seven `compose` ledges add script art. Silt, Toxic Pocket, Sealed Case and Lost
Loot place a 32 px Sprite Fusion piece. Cable Snag is the anchor with a glyph. Run:

  python3 -I scripts/art/ledge_kit.py

Costs no credits. Writes assets/sprites/ledges and assets/sprites/relics/relic_hidden_orb_32.png.
"""

import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import png_io  # noqa: E402
from draw_kit import Img, NAMED, ROOT  # noqa: E402

INK = NAMED["ink"]
DEEP = NAMED["deep"]
TRENCH = NAMED["trench"]
KELP_TEAL = NAMED["kelp-teal"]
MOSS = NAMED["moss"]
SEA = NAMED["sea"]
CURRENT = NAMED["current"]
SAGE = NAMED["sage"]
PARCHMENT = NAMED["parchment"]
GOLD = NAMED["gold"]
AMBER = NAMED["amber"]
BRASS = NAMED["brass"]
BRONZE = NAMED["bronze"]
OXBLOOD = NAMED["oxblood"]

LEDGES = os.path.join(ROOT, "assets/sprites/ledges")
GLYPHS = os.path.join(ROOT, "assets/sprites/glyphs")
RELICS = os.path.join(ROOT, "assets/sprites/relics")
STRATA = ("shallows", "streets", "tunnels", "foundations", "vault")
BODY_KEYS = (DEEP, TRENCH, SEA, CURRENT)


class Rng:
    def __init__(self, seed):
        self.state = (seed * 2654435761 + 12345) & 0xFFFFFFFF

    def below(self, n):
        self.state = (self.state * 1664525 + 1013904223) & 0xFFFFFFFF
        return (self.state >> 8) % n


def load(path):
    w, h, rgba = png_io.read_png(path)
    img = Img(w, h)
    img.px = bytearray(rgba)
    return img


def opaque(img, x, y):
    return 0 <= x < img.w and 0 <= y < img.h and img.px[(y * img.w + x) * 4 + 3] > 0


def get(img, x, y):
    i = (y * img.w + x) * 4
    return tuple(img.px[i:i + 3])


def paste(dst, src, ox, oy, clip=None):
    for y in range(src.h):
        for x in range(src.w):
            if opaque(src, x, y) and (clip is None or opaque(clip, ox + x, oy + y)):
                dst.put(ox + x, oy + y, get(src, x, y))


def bbox(img):
    xs, ys = [], []
    for y in range(img.h):
        for x in range(img.w):
            if opaque(img, x, y):
                xs.append(x)
                ys.append(y)
    return min(xs), min(ys), max(xs), max(ys)


def base(img, x0=3, x1=58, yt=14, face=11, bottom=59, slope=0.5, seed=1, jag=3, top=AMBER, lip=GOLD, edge=BRASS):
    rng = Rng(seed)
    body_y0 = yt + face
    profile = []
    value = rng.below(jag + 1)
    for _x in range(x0, x1 + 1):
        value = max(0, min(jag * 2, value + rng.below(3) - 1))
        profile.append(value)
    streaks = {}
    for x in range(x0, x1 + 1):
        streaks[x] = (body_y0 + rng.below(20), 4 + rng.below(12), rng.below(4) == 0)

    def bottom_of(x):
        taper = max(0, (x - (x0 + (x1 - x0) * 0.55))) * 0.35
        return int(bottom - profile[min(x - x0, len(profile) - 1)] - taper)

    for y in range(yt, bottom + 1):
        if y < body_y0:
            left, right = x0, x1
        else:
            left = x0 + (1 if (y // 4) % 3 == 0 else 0)
            right = int(x1 - (y - body_y0) * slope)
        for x in range(left, right + 1):
            if y > bottom_of(x):
                continue
            if y < body_y0:
                row = y - yt
                if row < 2:
                    colour = lip
                elif row >= face - 2:
                    colour = edge
                else:
                    colour = top
                    pick = rng.below(25)
                    if pick == 0:
                        colour = edge
                    elif pick == 1:
                        colour = lip
            else:
                colour = SEA
                depth = y - body_y0
                start, length, light = streaks[min(x, x1)]
                if y == body_y0:
                    colour = TRENCH
                elif x - left <= 2:
                    colour = CURRENT
                elif right - x <= 2:
                    colour = TRENCH
                elif start <= y < start + length:
                    colour = CURRENT if light else TRENCH
                elif depth > 22 and (x + y) % 3 == 0:
                    colour = TRENCH
                elif rng.below(40) == 0:
                    colour = CURRENT
                if y > bottom_of(x) - 3 and colour == SEA:
                    colour = TRENCH
                if depth > 28 and rng.below(7) == 0:
                    colour = DEEP
            img.put(x, y, colour)


def outline(img):
    marked = []
    for y in range(img.h):
        for x in range(img.w):
            if not opaque(img, x, y):
                continue
            if any(not opaque(img, x + dx, y + dy) for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                marked.append((x, y))
    for x, y in marked:
        img.put(x, y, INK)


def glyph_for(img, name, x=6, y=30):
    paste(img, load(os.path.join(GLYPHS, "glyph_tile_%s_16.png" % name)), x, y)


def piece_on_top(img, piece, yt, drop, cx=32):
    src = load(os.path.join(LEDGES, piece))
    bx0, _by0, bx1, by1 = bbox(src)
    ox = cx - (bx0 + bx1) // 2
    oy = yt + drop - by1
    paste(img, src, ox, oy)


def cut_hidden_relic():
    """The Sprite Fusion hidden relic has a dark square behind the orb. Keep the circle only."""
    src = load(os.path.join(ROOT, "scripts/art/src/relic_hidden_raw_64.png"))
    out = Img(64, 64)
    for y in range(64):
        for x in range(64):
            if (x - 31.5) ** 2 + (y - 31.5) ** 2 <= 29.5 ** 2 and opaque(src, x, y):
                out.put(x, y, get(src, x, y))
    out.save("assets/sprites/relics/relic_hidden_64.png")


def make_orb():
    cut_hidden_relic()
    src = load(os.path.join(ROOT, "scripts/art/src/relic_hidden_raw_64.png"))
    orb = Img(32, 32)
    cx, cy, radius = 31.5, 31.5, 27.5
    for y in range(32):
        for x in range(32):
            sx = int(x * 52 / 32 + 6)
            sy = int(y * 52 / 32 + 6)
            if (sx - cx) ** 2 + (sy - cy) ** 2 <= radius ** 2 and opaque(src, sx, sy):
                orb.put(x, y, get(src, sx, sy))
    return orb


def orb_frame(orb, phase):
    out = Img(24, 24)
    for y in range(24):
        for x in range(24):
            sx, sy = int(x * 32 / 24), int(y * 32 / 24)
            if opaque(orb, sx, sy):
                out.put(x, y, get(orb, sx, sy))
    cx = cy = 11.5
    ring = (0, 1, 2, 1)[phase]
    if ring:
        for y in range(24):
            for x in range(24):
                d2 = (x - cx) ** 2 + (y - cy) ** 2
                if not opaque(out, x, y) and (11.0 ** 2 - 14 * ring) <= d2 <= (11.5 ** 2) and (x + y + phase) % 2 == 0:
                    out.put(x, y, GOLD)
    if phase == 2:
        for x, y in ((3, 4), (19, 3), (20, 17), (4, 19)):
            out.put(x, y, PARCHMENT)
    return out


def flow_lines(img, y, x_start, x_end, colour):
    for x in range(x_start, x_end):
        if (x - x_start) % 6 < 4:
            img.put(x, y, colour)
    for k in range(3):
        img.put(x_end + k - 2, y - 2 + k, colour)
        img.put(x_end + k - 2, y + 2 - k, colour)


def steam(img, cx, y_from, y_to):
    puffs = ((y_to - 2, 3), (y_to - 8, 4), (y_to - 14, 4), (y_to - 20, 3))
    for index, (cy, radius) in enumerate(puffs):
        if cy - radius < y_from - 4:
            continue
        sway = (-2, 1, -1, 2)[index]
        for y in range(cy - radius, cy + radius + 1):
            for x in range(cx + sway - radius, cx + sway + radius + 1):
                d2 = (x - cx - sway) ** 2 + (y - cy) ** 2
                if d2 <= radius * radius:
                    edge = d2 > (radius - 1) ** 2
                    img.put(x, y, SAGE if edge and (x + y) % 2 == 0 else PARCHMENT)


def thick_line(img, x0, y0, x1, y1, colours, width=2):
    steps = max(abs(x1 - x0), abs(y1 - y0), 1)
    for k in range(steps + 1):
        x = x0 + (x1 - x0) * k // steps
        y = y0 + (y1 - y0) * k // steps
        colour = colours[min(len(colours) - 1, k * len(colours) // (steps + 1))]
        for w in range(width):
            img.put(x + w, y, colour)


def draw_coral(img, x, y_base, seed, tall):
    rng = Rng(seed)
    for dx, h in ((-7, tall - 4), (-2, tall), (4, tall - 2), (9, tall - 6)):
        h += rng.below(2)
        for t in range(h):
            width = 4 if t < h - 4 else 3
            for k in range(width):
                colour = BRONZE if k == 0 else (BRASS if k < width - 1 else AMBER)
                img.put(x + dx - 1 + k, y_base - t, colour)
        top = y_base - h
        for k in (-1, 1, 3):
            img.put(x + dx + k - 1, top - 1, GOLD)
            img.put(x + dx + k - 1, top - 2 if k == 1 else top, AMBER)


def vent_hole(img, cx, y):
    for dx in range(-6, 7):
        img.put(cx + dx, y, OXBLOOD)
        img.put(cx + dx, y + 1, INK)
    for dx in range(-4, 5):
        img.put(cx + dx, y - 1, BRONZE)
        img.put(cx + dx, y + 2, OXBLOOD)


def fork_marker(img, cx, yt_left, yt_right):
    for y in range(yt_left - 6, yt_right + 8):
        img.put(cx, y, BRONZE)
        img.put(cx + 1, y, BRASS)
    for k in range(5):
        img.put(cx - k, yt_left - 6 - k, GOLD)
        img.put(cx + 1 + k, yt_left - 6 - k, GOLD)
    for k in range(5):
        img.put(cx - k, yt_left - 7 - k, INK)
        img.put(cx + 1 + k, yt_left - 7 - k, INK)


def finish(name, img, tile, stand):
    path = os.path.join(LEDGES, "ledge_%s_64.png" % name)
    img.save(os.path.relpath(path, ROOT))
    return {"tile": tile, "file": "ledge_%s_64.png" % name, "stand": stand}


def build():
    out = []
    # Empty Sand
    img = Img(64, 64)
    base(img, x0=2, x1=61, yt=30, face=11, slope=0.1, seed=11, bottom=60)
    for k, x in enumerate((9, 22, 38, 50)):
        img.put(x, 34 + (k % 2), GOLD)
    for x in range(8, 56, 6):
        img.put(x, 37, BRASS)
        img.put(x + 1, 37, BRASS)
    outline(img)
    glyph_for(img, "sand", y=44)
    out.append(finish("empty_sand", img, "empty_sand", (31, 34)))

    # Brittle Coral
    img = Img(64, 64)
    base(img, x0=4, x1=55, yt=34, face=11, slope=0.7, seed=12, jag=4, bottom=60)
    draw_coral(img, 17, 37, 3, 26)
    draw_coral(img, 44, 37, 4, 18)
    outline(img)
    glyph_for(img, "coral", y=46)
    out.append(finish("brittle_coral", img, "brittle_coral", (31, 38)))

    # Ocean Current
    img = Img(64, 64)
    base(img, x0=2, x1=40, yt=20, face=10, slope=-0.5, seed=13, jag=2)
    outline(img)
    for k, y in enumerate((38, 44, 50)):
        flow_lines(img, y, 26 + k * 2, 54 + k, PARCHMENT if k != 1 else CURRENT)
    for y in (17, 22, 27):
        for x in range(44, 63):
            if (x + y) % 3 != 0:
                img.put(x, y, CURRENT)
    glyph_for(img, "current", y=34)
    out.append(finish("ocean_current", img, "ocean_current", (20, 24)))

    # Thermal Vent
    img = Img(64, 64)
    base(img, x0=3, x1=53, yt=22, face=11, slope=0.85, seed=14, jag=4)
    outline(img)
    vent_hole(img, 30, 27)
    steam(img, 30, 2, 24)
    glyph_for(img, "vent", y=36)
    out.append(finish("thermal_vent", img, "thermal_vent", (14, 26)))

    # Cable Snag: the approved anchor with the tile glyph
    img = load(os.path.join(ROOT, "scripts/art/src/ledge_anchor_cable_snag_64.png"))
    glyph_for(img, "cable", x=7, y=36)
    out.append(finish("cable_snag", img, "cable_snag", (20, 8)))

    # Silt Cloud
    img = Img(64, 64)
    base(img, x0=3, x1=59, yt=22, face=10, slope=0.4, seed=15, jag=3)
    outline(img)
    piece_on_top(img, "ledge_piece_silt_32.png", 22, 5, 34)
    glyph_for(img, "silt", y=36)
    out.append(finish("silt_cloud", img, "silt_cloud", (34, 30)))

    # Toxic Pocket
    img = Img(64, 64)
    base(img, x0=3, x1=16, yt=3, face=7, slope=0.0, seed=22, jag=2, bottom=60)
    base(img, x0=17, x1=61, yt=24, face=9, slope=0.08, seed=16, jag=2, bottom=60)
    outline(img)
    src = load(os.path.join(LEDGES, "ledge_piece_toxic_32.png"))
    paste(img, src, 26, 29, clip=img)
    glyph_for(img, "toxic", x=2, y=42)
    out.append(finish("toxic_pocket", img, "toxic_pocket", (38, 28)))

    # Sealed Case
    img = Img(64, 64)
    base(img, x0=8, x1=56, yt=30, face=10, slope=0.5, seed=17, jag=3, bottom=60)
    outline(img)
    piece_on_top(img, "ledge_piece_case_32.png", 30, 6, 32)
    glyph_for(img, "case", x=24, y=43)
    out.append(finish("sealed_case", img, "sealed_case", (14, 34)))

    # Lost Loot
    img = Img(64, 64)
    base(img, x0=2, x1=62, yt=26, face=10, slope=0.6, seed=18, jag=3, bottom=60)
    outline(img)
    piece_on_top(img, "ledge_piece_loot_32.png", 26, 5, 32)
    glyph_for(img, "loot", y=40)
    out.append(finish("lost_loot", img, "lost_loot", (32, 34)))

    # Fork
    img = Img(64, 64)
    base(img, x0=2, x1=28, yt=14, face=9, slope=0.12, seed=19, jag=3, bottom=52)
    base(img, x0=35, x1=62, yt=26, face=9, slope=0.12, seed=20, jag=3, bottom=60)
    outline(img)
    fork_marker(img, 31, 14, 26)
    glyph_for(img, "fork", x=41, y=39)
    out.append(finish("fork", img, "fork", (14, 20)))

    # Hidden relic and its pulse frames, Revealed relic
    orb = make_orb()
    orb.save("assets/sprites/relics/relic_hidden_orb_32.png")
    def hidden_base(img):
        base(img, x0=1, x1=62, yt=32, face=8, slope=0.05, seed=21, jag=2, bottom=60)
        base(img, x0=18, x1=50, yt=22, face=8, slope=0.05, seed=23, jag=2, bottom=60)
        outline(img)

    for phase in range(4):
        img = Img(64, 64)
        hidden_base(img)
        paste(img, orb_frame(orb, phase), 22, 34)
        glyph_for(img, "hidden", x=1, y=44)
        name = "hidden_relic" if phase == 0 else "hidden_relic_f%02d" % (phase + 1)
        out.append(finish(name, img, "hidden_relic" if phase == 0 else None, (34, 26)))
    img = Img(64, 64)
    hidden_base(img)
    paste(img, orb_frame(orb, 2), 22, 34)
    for k in range(3):
        img.rect(26 + k * 6, 59 - 5, 4, 4, GOLD)
    glyph_for(img, "revealed", x=1, y=44)
    out.append(finish("revealed_relic", img, "revealed_relic", (34, 26)))
    return out


def stratum_variants(entries):
    ramps = png_io.read_ramps()
    out = []
    for entry in entries:
        if entry["tile"] is None:
            continue
        src = load(os.path.join(LEDGES, entry["file"]))
        for stratum in STRATA[1:]:
            ramp = [NAMED[name] for name in ramps[stratum]]
            mapping = {BODY_KEYS[i]: ramp[i] for i in range(4)}
            dst = Img(src.w, src.h)
            for y in range(src.h):
                for x in range(src.w):
                    if opaque(src, x, y):
                        colour = get(src, x, y)
                        dst.put(x, y, mapping.get(colour, colour))
            stem = entry["file"][:-len("_64.png")]
            dst.save("assets/sprites/ledges/%s_%s_64.png" % (stem, stratum))
            out.append("%s_%s_64.png" % (stem, stratum))
    return out


def main():
    entries = build()
    variants = stratum_variants(entries)
    manifest = {"ledges": entries, "variants": variants}
    os.makedirs(os.path.join(ROOT, ".build"), exist_ok=True)
    with open(os.path.join(ROOT, ".build", "ledges.json"), "w", encoding="utf-8") as handle:
        json.dump(manifest, handle, indent=1)
    stands = {}
    for entry in entries:
        stem = entry["file"][:-len("_64.png")]
        stands[entry["file"]] = list(entry["stand"])
        if entry["tile"] is None:
            continue
        for stratum in STRATA[1:]:
            stands["%s_%s_64.png" % (stem, stratum)] = list(entry["stand"])
    with open(os.path.join(ROOT, "scripts/art/ledge_stands.json"), "w", encoding="utf-8") as handle:
        json.dump(stands, handle, indent=1, sort_keys=True)
        handle.write("\n")
    print("ledges: %d, stratum variants: %d" % (len(entries), len(variants)))
    return 0


if __name__ == "__main__":
    sys.exit(main())
