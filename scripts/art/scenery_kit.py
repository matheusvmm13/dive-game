"""S4-09: story silhouettes, pack props on the stratum ramps and the three room backdrops. Standard library only.

  python3 -I scripts/art/scenery_kit.py

No credits. Silhouettes use only the 3 darkest colours of their stratum ramp (value rule).
Pack props go through the ramp swap of ramp_swap.py. The rooms join script walls, pack props and
the Sprite Fusion room pieces in assets/sprites/props.
"""

import math
import os
import subprocess
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import png_io  # noqa: E402
from draw_kit import Img, NAMED, ROOT  # noqa: E402

G = os.path.join(ROOT, "assets/sprites/Super Grotto Escape Files/Assets/Props/Sprites")
OUT = os.path.join(ROOT, "assets/sprites")
RAMPS = png_io.read_ramps()
STRATA = ("shallows", "streets", "tunnels", "foundations", "vault")


def ramp(stratum):
    return [NAMED[name] for name in RAMPS[stratum]]


def disk(img, cx, cy, r, colour):
    for y in range(int(cy - r), int(cy + r) + 1):
        for x in range(int(cx - r), int(cx + r) + 1):
            if (x - cx) ** 2 + (y - cy) ** 2 <= r * r:
                img.put(x, y, colour)


def ring(img, cx, cy, r_out, r_in, colour):
    for y in range(int(cy - r_out), int(cy + r_out) + 1):
        for x in range(int(cx - r_out), int(cx + r_out) + 1):
            d2 = (x - cx) ** 2 + (y - cy) ** 2
            if r_in * r_in <= d2 <= r_out * r_out:
                img.put(x, y, colour)


def roof(img, x, y_base, w, h, colour):
    for row in range(h):
        half = (w // 2) * (row + 1) // h
        cx = x + w // 2
        for xx in range(cx - half, cx + half + 1):
            img.put(xx, y_base - h + row, colour)


def line(img, x0, y0, x1, y1, colour, width=1):
    steps = max(abs(x1 - x0), abs(y1 - y0), 1)
    for k in range(steps + 1):
        x = x0 + (x1 - x0) * k // steps
        y = y0 + (y1 - y0) * k // steps
        for w in range(width):
            img.put(x + w, y, colour)


def silhouette_shallows():
    d, m, l = ramp("shallows")[:3]
    img = Img(256, 112)
    base = 111
    houses = ((4, 40, 38, 14), (50, 30, 54, 10), (86, 44, 30, 16), (200, 36, 46, 12), (232, 22, 34, 8))
    for x, w, h, rh in houses:
        img.rect(x, base - h, w, h, m)
        roof(img, x - 3, base - h, w + 6, rh, d)
        img.rect(x, base - h, w, 1, l)
        for wy in range(base - h + 8, base - 6, 12):
            for wx in range(x + 5, x + w - 7, 12):
                img.rect(wx, wy, 5, 6, d)
        img.rect(x + w - 8, base - h - rh - 6, 4, 8, m)
    line(img, 70, base - 54 - 10, 70, base - 54 - 26, l)
    line(img, 64, base - 54 - 22, 76, base - 54 - 22, l)
    for px in (150, 218 - 0):
        pass
    img.rect(138, base - 80, 3, 80, d)
    img.rect(178, base - 80, 3, 80, d)
    img.frame(132, base - 98, 56, 30, l)
    img.frame(133, base - 97, 54, 28, d)
    img.rect(0, base, 256, 1, d)
    return img


def silhouette_streets():
    d, m, l = ramp("streets")[:3]
    img = Img(256, 112)
    base = 111
    x = 2
    heights = (52, 44, 60, 48, 56)
    for i, h in enumerate(heights):
        w = 36 + (i % 2) * 8
        img.rect(x, base - h, w, h, m)
        img.rect(x, base - h, w, 1, l)
        for sx in range(x + 2, x + w - 2, 6):
            img.rect(sx, base - h + 14, 3, 4, l if (sx // 6) % 2 == 0 else m)
        img.rect(x + 4, base - h + 20, w - 8, h - 20, d)
        img.rect(x + w // 2 - 3, base - 14, 6, 14, m)
        x += w + 4
    pole_x = 236
    img.rect(pole_x, base - 76, 3, 76, d)
    line(img, pole_x, base - 76, pole_x - 14, base - 82, d, 3)
    img.rect(pole_x - 22, base - 84, 10, 24, m)
    for k in range(3):
        disk(img, pole_x - 17, base - 80 + k * 7, 2, d)
    return img


def silhouette_tunnels():
    d, l, m = ramp("tunnels")[:3]
    img = Img(256, 128)
    img.rect(24, 8, 208, 119, m)
    img.rect(24, 8, 208, 2, l)
    img.rect(40, 24, 176, 103, m)
    disk(img, 128, 74, 52, d)
    img.rect(76, 74, 104, 53, d)
    ring(img, 128, 74, 56, 52, l)
    for k in range(7):
        y = 127 - k * 8
        half = 40 - k * 4
        img.rect(128 - half, y, 2 * half + 1, 1, l if k % 3 == 0 else d)
    line(img, 100, 127, 122, 60, l)
    line(img, 156, 127, 134, 60, l)
    img.rect(104, 12, 48, 10, d)
    img.rect(106, 14, 44, 6, l)
    return img


def silhouette_foundations():
    d, m, l = ramp("foundations")[:3]
    img = Img(256, 128)
    base = 127
    for x, w, h in ((8, 18, 120), (34, 14, 96), (56, 20, 112), (84, 14, 70)):
        img.rect(x, base - h, w, h, m)
        img.rect(x, base - h, w, 1, l)
        for cy in range(base - h + 10, base, 18):
            line(img, x + 2, cy, x + w - 3, cy + 4, d)
    img.rect(8, base - 124, 76, 6, m)
    img.rect(110, base - 52, 138, 52, m)
    img.rect(110, base - 52, 138, 1, l)
    for wx in range(120, 240, 22):
        img.rect(wx, base - 38, 12, 20, d)
    img.rect(226, base - 84, 12, 32, m)
    img.rect(224, base - 86, 16, 3, l)
    for py in (base - 70, base - 64):
        img.rect(110, py, 118, 3, d)
    disk(img, 128, base - 20, 6, d)
    return img


def silhouette_vault():
    d, l, m = ramp("vault")[:3]
    img = Img(192, 192)
    cx, cy = 96, 96
    disk(img, cx, cy, 92, m)
    disk(img, cx, cy, 84, d)
    disk(img, cx + 22, cy, 78, m)
    ring(img, cx + 22, cy, 78, 74, l)
    ring(img, cx + 22, cy, 58, 52, d)
    for k in range(12):
        a = k * math.pi / 6
        disk(img, cx + 22 + 66 * math.cos(a), cy + 66 * math.sin(a), 3, l)
    for k in range(4):
        a = k * math.pi / 2 + 0.4
        line(img, cx + 22, cy, int(cx + 22 + 46 * math.cos(a)), int(cy + 46 * math.sin(a)), d, 4)
    disk(img, cx + 22, cy, 12, l)
    disk(img, cx + 22, cy, 7, d)
    return img


def pack_props():
    jobs = (
        ("tunnels", "ticket_gate", os.path.join(G, "gate.png")),
        ("tunnels", "escalator", os.path.join(G, "ladder-metal.png")),
        ("foundations", "pump_valve", os.path.join(G, "vent-pipes.png")),
        ("foundations", "generator", os.path.join(G, "Battery/battery1.png")),
        ("foundations", "server_rack", os.path.join(G, "console.png")),
        ("vault", "tape_shelf", os.path.join(G, "back-panels.png")),
        ("vault", "door_wheel", os.path.join(G, "Fan/fan1.png")),
        ("vault", "climate_display", os.path.join(G, "terminal.png")),
    )
    made = []
    for stratum, name, src in jobs:
        w, h, _rgba = png_io.read_png(src)
        dest = os.path.join(OUT, "props", "prop_%s_%s_%dx%d.png" % (stratum, name, w, h))
        result = subprocess.run([sys.executable, "-I", os.path.join(os.path.dirname(__file__), "ramp_swap.py"), src, dest, stratum], cwd=ROOT)
        if result.returncode != 0:
            raise SystemExit(result.returncode)
        made.append(os.path.relpath(dest, ROOT))
    return made


def load(path):
    w, h, rgba = png_io.read_png(path)
    img = Img(w, h)
    img.px = bytearray(rgba)
    return img


def paste(dst, src, ox, oy):
    for y in range(src.h):
        for x in range(src.w):
            i = (y * src.w + x) * 4
            if src.px[i + 3]:
                dst.put(ox + x, oy + y, tuple(src.px[i:i + 3]))


def room(variant, piece):
    deep, trench = NAMED["deep"], NAMED["trench"]
    ink, brass, bronze, sage = NAMED["ink"], NAMED["brass"], NAMED["bronze"], NAMED["sage"]
    img = Img(1280, 720)
    img.rect(0, 0, 1280, 720, deep)
    for x in range(0, 1280, 64):
        img.rect(x, 40, 1, 520, trench)
    for y in range(40, 560, 52):
        img.rect(0, y, 1280, 1, trench)
    for x in range(0, 1280, 64):
        for y in range(40, 560, 52):
            img.rect(x + 3, y + 3, 2, 2, NAMED["kelp-teal"])
    img.rect(0, 0, 1280, 40, trench)
    img.rect(0, 36, 1280, 4, ink)
    for x in range(0, 1280, 160):
        img.rect(x + 70, 0, 20, 36, bronze)
        img.rect(x + 70, 0, 4, 36, brass)
    img.rect(0, 12, 1280, 12, brass)
    img.rect(0, 12, 1280, 3, NAMED["gold"])
    img.rect(0, 22, 1280, 2, bronze)
    img.rect(0, 560, 1280, 8, bronze)
    img.rect(0, 560, 1280, 2, brass)
    img.rect(0, 568, 1280, 152, trench)
    for x in range(0, 1280, 96):
        img.rect(x, 568, 2, 152, ink)
    for y in range(600, 720, 40):
        img.rect(0, y, 1280, 1, ink)
    oxblood, gold = NAMED["oxblood"], NAMED["gold"]
    ports = (160, 640, 1120) if variant != "log" else (160, 640, 1120)
    for px in ports:
        ring(img, px, 190, 60, 50, brass)
        ring(img, px, 190, 50, 46, bronze)
        disk(img, px, 190, 46, NAMED["kelp-teal"])
        disk(img, px - 14, 176, 10, trench)
        for k in range(8):
            a = k * math.pi / 4
            disk(img, px + 55 * math.cos(a), 190 + 55 * math.sin(a), 2, gold)
        for k in range(4):
            img.rect(px - 36 + k * 18, 200 + (k % 2) * 6, 10, 2, sage)
    for x in (24, 1240):
        img.rect(x, 40, 14, 520, bronze)
        img.rect(x + 2, 40, 3, 520, brass)
        for y in range(80, 560, 90):
            img.rect(x - 3, y, 20, 8, brass)
    for x in range(400, 900, 250):
        img.rect(x, 40, 2, 70, ink)
        disk(img, x + 1, 120, 12, brass)
        disk(img, x + 1, 120, 7, gold)
    img.rect(480, 600, 320, 44, oxblood)
    for x in range(480, 800, 16):
        img.rect(x, 600, 8, 44, bronze)
    img.rect(480, 600, 320, 3, brass)
    img.rect(480, 641, 320, 3, brass)
    crate = load(os.path.join(G, "big-crate.png"))
    console = load(os.path.join(G, "console.png"))
    terminal = load(os.path.join(G, "terminal.png"))
    colours = [(r, g, b) for _n, r, g, b in png_io.read_palette()]
    import palette_remap  # noqa: E402

    def remapped(src):
        out = Img(src.w, src.h)
        out.px = bytearray(palette_remap.remap(bytes(src.px), colours))
        return out

    crate, console, terminal = remapped(crate), remapped(console), remapped(terminal)
    big = load(os.path.join(ROOT, "assets/sprites/props", piece))
    paste(img, big, (1280 - big.w) // 2, 560 - big.h + 8)
    for k in range(3):
        paste(img, crate, 40 + k * 40, 560 - crate.h + 6)
    paste(img, console, 1280 - 140, 560 - console.h + 6)
    paste(img, terminal, 1280 - 190, 560 - terminal.h + 6)
    return img


def main():
    designs = (
        ("shallows", silhouette_shallows()),
        ("streets", silhouette_streets()),
        ("tunnels", silhouette_tunnels()),
        ("foundations", silhouette_foundations()),
        ("vault", silhouette_vault()),
    )
    for stratum, img in designs:
        img.save("assets/sprites/backdrops/backdrop_%s_silhouette_%dx%d.png" % (stratum, img.w, img.h))
    pack_props()
    for variant, piece in (("bench", "prop_room_workbench_128.png"), ("cabinet", "prop_room_cabinet_128.png"), ("log", "prop_room_logdesk_128.png")):
        room(variant, piece).save("assets/sprites/backdrops/room_%s_1280x720.png" % variant)
    print("silhouettes 5, pack props 8, rooms 3")
    return 0


if __name__ == "__main__":
    sys.exit(main())
