#!/usr/bin/env python3
"""Generates the placeholder trench tile atlas (assets/tiles/trench_tiles.png).

Layout and IDs are fixed (see assets/tiles/README.md), so hand-authored art can
replace the PNG without touching code. Needs only numpy.

    python3 scripts/gen_trench_tiles.py
"""
import os
import struct
import zlib

import numpy as np

TILE = 64
COLS = 4
ROWS = 4
INSET = 2.0
RADIUS = 12.0

YY, XX = np.mgrid[0:TILE, 0:TILE].astype(np.float64)
CX = CY = (TILE - 1) / 2.0


def rgb(hex_str):
    h = hex_str.lstrip("#")
    return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], dtype=np.float64)


def inside_depth():
    half = TILE / 2.0 - INSET
    qx = np.abs(XX - CX) - (half - RADIUS)
    qy = np.abs(YY - CY) - (half - RADIUS)
    outside = np.hypot(np.maximum(qx, 0.0), np.maximum(qy, 0.0))
    inner = np.minimum(np.maximum(qx, qy), 0.0)
    return RADIUS - (outside + inner)


DEPTH = inside_depth()
MASK = DEPTH > 0.0


def value_noise(rng, cell, amp):
    grid = rng.rand(TILE // cell + 2, TILE // cell + 2)
    big = np.kron(grid, np.ones((cell, cell)))[:TILE, :TILE]
    return (big - 0.5) * amp


def textured(base, seed, grain=14.0, blotch=18.0):
    rng = np.random.RandomState(seed)
    n = value_noise(rng, 8, blotch) + value_noise(rng, 4, blotch * 0.5)
    n += value_noise(rng, 2, grain)
    n = np.round(n / 7.0) * 7.0
    img = np.zeros((TILE, TILE, 3))
    for c in range(3):
        img[:, :, c] = base[c] + n
    return img


def new_canvas(base, seed, **kw):
    return textured(rgb(base), seed, **kw)


def fill(img, mask, colour, strength=1.0):
    m = (mask & MASK)[:, :, None]
    c = np.asarray(colour, dtype=np.float64)
    img[:] = np.where(m, img * (1.0 - strength) + c * strength, img)


def disc(cx, cy, r):
    return (XX - cx) ** 2 + (YY - cy) ** 2 <= r * r


def line(x0, y0, x1, y1, width=1.5):
    dx, dy = x1 - x0, y1 - y0
    ln = max(dx * dx + dy * dy, 1e-9)
    t = np.clip(((XX - x0) * dx + (YY - y0) * dy) / ln, 0.0, 1.0)
    px, py = x0 + t * dx, y0 + t * dy
    return np.hypot(XX - px, YY - py) <= width / 2.0


def diamond(cx, cy, rx, ry):
    return (np.abs(XX - cx) / rx + np.abs(YY - cy) / ry) <= 1.0


OUTLINE = np.array([7.0, 12.0, 24.0])
OUTLINE_PX = 3.0


def finish(img):
    out = np.zeros((TILE, TILE, 4), dtype=np.uint8)
    d = DEPTH
    top_left = (XX + YY) < (TILE - 1)
    rim = (d >= OUTLINE_PX) & (d < OUTLINE_PX + 3.0)
    shade = np.ones_like(d)
    shade = np.where(rim & top_left, 1.35, shade)
    shade = np.where(rim & ~top_left, 0.72, shade)
    lit = img * shade[:, :, None]
    lit = np.where((d < OUTLINE_PX)[:, :, None], OUTLINE, lit)
    out[:, :, :3] = np.clip(lit, 0, 255).astype(np.uint8)
    out[:, :, 3] = np.where(MASK, 255, 0).astype(np.uint8)
    return out


def tile_sand(seed=1):
    img = new_canvas("#E0B45A", seed, grain=16.0, blotch=20.0)
    rng = np.random.RandomState(seed + 50)
    for _ in range(26):
        x, y = rng.randint(6, 58), rng.randint(6, 58)
        fill(img, disc(x, y, 1.0), rgb("#7A5A28"), 0.95)
    for _ in range(14):
        x, y = rng.randint(6, 58), rng.randint(6, 58)
        fill(img, disc(x, y, 1.0), rgb("#FFE9A8"), 0.95)
    for y in (22, 40):
        fill(img, line(10, y, 54, y + 3, 1.2), rgb("#A88A52"), 0.55)
    return img


def tile_water(seed=2):
    img = new_canvas("#123E6E", seed, grain=8.0, blotch=12.0)
    for y, x0 in ((16, 10), (30, 22), (44, 12)):
        fill(img, line(x0, y, x0 + 24, y, 2.0), rgb("#7FD0F0"), 0.7)
    return img


def tile_stone(seed=3):
    img = new_canvas("#7C8296", seed, grain=14.0, blotch=22.0)
    joint = rgb("#242A3A")
    fill(img, line(6, 32, 58, 32, 2.6), joint, 1.0)
    fill(img, line(24, 8, 24, 32, 2.6), joint, 1.0)
    fill(img, line(42, 32, 42, 56, 2.6), joint, 1.0)
    for x, y in ((14, 18), (38, 20), (14, 44), (30, 46), (50, 20)):
        fill(img, line(x - 3, y, x + 3, y, 1.4), rgb("#B4BAD0"), 0.8)
    return img


def tile_sub(seed=4):
    img = new_canvas("#B58B3A", seed, grain=10.0, blotch=14.0)
    fill(img, disc(32, 32, 15), rgb("#6E4E1C"), 1.0)
    fill(img, disc(32, 32, 12), rgb("#2B4A5E"), 1.0)
    fill(img, disc(28, 28, 4), rgb("#8CC8E0"), 0.7)
    for x, y in ((12, 12), (51, 12), (12, 51), (51, 51)):
        fill(img, disc(x, y, 2.6), rgb("#3A2810"), 1.0)
        fill(img, disc(x - 0.6, y - 0.6, 1.2), rgb("#E2C36B"), 1.0)
    fill(img, line(8, 32, 15, 32, 3), rgb("#6E4E1C"), 1.0)
    fill(img, line(49, 32, 56, 32, 3), rgb("#6E4E1C"), 1.0)
    return img


GEM = {1: "#2FE0F5", 2: "#FFD23F", 3: "#FF5CC8"}


def gem(img, cx, cy, size, colour):
    base = rgb(colour)
    fill(img, disc(cx, cy, size * 1.1), base, 0.22)
    fill(img, diamond(cx, cy + 1.5, size + 1.5, size + 1.5), rgb("#10161C"), 0.55)
    fill(img, diamond(cx, cy, size, size * 1.15), base * 0.8, 1.0)
    fill(img, diamond(cx, cy, size * 0.62, size * 0.75), np.minimum(base * 1.18, 255.0), 1.0)
    fill(img, diamond(cx - size * 0.2, cy - size * 0.28, size * 0.24, size * 0.3), np.array([255.0, 255.0, 255.0]), 0.95)


def tile_relic(level, seed):
    img = new_canvas("#2F5FA8", seed, grain=10.0, blotch=14.0)
    fill(img, disc(32, 32, 26), rgb("#4F86D0"), 0.6)
    fill(img, disc(32, 32, 20), rgb("#7FB4F0"), 0.35)
    colour = GEM[level]
    if level == 1:
        gem(img, 32, 33, 14, colour)
    elif level == 2:
        gem(img, 20, 33, 11, colour)
        gem(img, 44, 33, 11, colour)
    else:
        gem(img, 32, 20, 10, colour)
        gem(img, 20, 43, 10, colour)
        gem(img, 44, 43, 10, colour)
    return img


def tile_stack(seed=8):
    img = new_canvas("#7A5E22", seed, grain=12.0, blotch=16.0)
    for cx, cy in ((22, 40), (36, 42), (28, 30), (42, 30), (32, 20)):
        fill(img, disc(cx, cy + 1.5, 9.5), rgb("#3A2810"), 0.8)
        fill(img, disc(cx, cy, 9), rgb("#C79A2B"), 1.0)
        fill(img, disc(cx, cy, 6.5), rgb("#F2C14E"), 1.0)
        fill(img, disc(cx - 2, cy - 2, 2), rgb("#FFF1B0"), 0.9)
    return img


def tile_coral(seed=9):
    img = new_canvas("#1B4A66", seed, grain=8.0, blotch=12.0)

    def branch(x, y, dx, dy, depth, w):
        if depth == 0:
            return
        nx, ny = x + dx * 11, y + dy * 11
        fill(img, line(x, y, nx, ny, w), rgb("#E0527A"), 1.0)
        fill(img, disc(nx, ny, w * 0.9), rgb("#FF9AB4"), 1.0)
        branch(nx, ny, dx * 0.82 - dy * 0.55, dy * 0.82 + dx * 0.55 - 0.2, depth - 1, w * 0.8)
        branch(nx, ny, dx * 0.82 + dy * 0.55, dy * 0.82 - dx * 0.55 - 0.2, depth - 1, w * 0.8)

    branch(32, 54, 0.0, -1.0, 3, 4.0)
    return img


def tile_vent(seed=10):
    img = new_canvas("#3A2A2A", seed, grain=14.0, blotch=18.0)
    fill(img, disc(32, 36, 17), rgb("#7A2E14"), 1.0)
    fill(img, disc(32, 36, 12), rgb("#E8642A"), 1.0)
    fill(img, disc(32, 36, 7), rgb("#FFC25A"), 1.0)
    for x, y, r in ((24, 16, 2.5), (36, 11, 3.2), (42, 20, 2.0)):
        fill(img, disc(x, y, r), rgb("#9FD2E8"), 0.7)
    return img


def chevrons(img, down):
    col = rgb("#A8E6F8")
    sign = 1 if down else -1
    for off in (-14, 0, 14):
        y = 32 + off * sign
        tip = y + 7 * sign
        fill(img, line(18, y - 7 * sign, 32, tip, 3.2), col, 0.95)
        fill(img, line(46, y - 7 * sign, 32, tip, 3.2), col, 0.95)


def tile_current(down, seed):
    img = new_canvas("#164F78", seed, grain=8.0, blotch=12.0)
    chevrons(img, down)
    return img


ROCK = "#2B3A5E"


def rock_base(seed, base=ROCK, mortar=False):
    """Chunky lit boulders on a dark ground: reads as a rock mass at any tile size."""
    img = new_canvas(base, seed, grain=8.0, blotch=14.0)
    rng = np.random.RandomState(seed + 90)
    base_c = rgb(base)
    for _ in range(6):
        cx, cy = rng.randint(6, 58), rng.randint(6, 58)
        r = rng.randint(8, 14)
        body = disc(cx, cy, r)
        lit = body & ~disc(cx + 3, cy + 3, r - 1)
        shade = body & ~disc(cx - 3, cy - 3, r - 1)
        fill_all(img, body, base_c * 1.1, 0.9)
        fill_all(img, lit, base_c * 1.32, 0.8)
        fill_all(img, shade, base_c * 0.74, 0.8)
    for _ in range(3):
        x0, y0 = rng.randint(4, 60), rng.randint(4, 60)
        x1, y1 = x0 + rng.randint(-14, 14), y0 + rng.randint(6, 16)
        fill_all(img, line(x0, y0, x1, y1, 1.6), base_c * 0.5, 0.8)
    if mortar:
        joint = rgb("#0E1428")
        fill_all(img, line(0, 31, 64, 31, 2.4), joint, 0.8)
        fill_all(img, line(20, 0, 20, 31, 2.4), joint, 0.8)
        fill_all(img, line(44, 31, 44, 64, 2.4), joint, 0.8)
    return img


def blob_mask(rng, cx, cy, r):
    mask = np.zeros((TILE, TILE), dtype=bool)
    for _ in range(5):
        mask |= disc(cx + rng.randint(-r // 2, r // 2 + 1), cy + rng.randint(-r // 3, r // 3 + 1), rng.randint(max(r // 2, 3), r))
    return mask


def tile_rock(seed=21):
    return rock_base(seed)


def tile_moss(seed=22):
    img = rock_base(seed)
    rng = np.random.RandomState(seed + 7)
    for cx, cy, r in ((14, 12, 12), (50, 40, 11), (30, 56, 9)):
        m = blob_mask(rng, cx, cy, r)
        top = m & ~np.roll(m, 3, axis=0)
        fill_all(img, m, rgb("#2A5C4C"), 0.9)
        fill_all(img, top, rgb("#4FA878"), 0.85)
        for _ in range(6):
            fill_all(img, disc(cx + rng.randint(-r, r), cy + rng.randint(-r, r), 1.2), rgb("#7CCB96"), 0.8)
    return img


def tile_sandy(seed=23):
    img = rock_base(seed)
    rng = np.random.RandomState(seed + 7)
    for cx, cy, r in ((46, 14, 12), (12, 46, 12)):
        m = blob_mask(rng, cx, cy, r)
        top = m & ~np.roll(m, 3, axis=0)
        fill_all(img, m, rgb("#8C7447"), 0.95)
        fill_all(img, top, rgb("#CDAF72"), 0.9)
        for _ in range(8):
            fill_all(img, disc(cx + rng.randint(-r, r), cy + rng.randint(-r, r), 1.0), rgb("#E8D49A"), 0.8)
    return img


def tile_deep(seed=24):
    return rock_base(seed, base="#1D2744", mortar=True)


def fill_all(img, mask, colour, strength=1.0):
    m = mask[:, :, None]
    c = np.asarray(colour, dtype=np.float64)
    img[:] = np.where(m, img * (1.0 - strength) + c * strength, img)


def finish_flat(img):
    out = np.zeros((TILE, TILE, 4), dtype=np.uint8)
    out[:, :, :3] = np.clip(img, 0, 255).astype(np.uint8)
    out[:, :, 3] = 255
    return out


# (column, row) -> painter. Keep in sync with src/ui/presenters/TrenchTileset.gd.
LAYOUT = {
    (0, 0): lambda: tile_sand(),
    (1, 0): lambda: tile_water(),
    (2, 0): lambda: tile_stone(),
    (3, 0): lambda: tile_sub(),
    (0, 1): lambda: tile_relic(1, 5),
    (1, 1): lambda: tile_relic(2, 6),
    (2, 1): lambda: tile_relic(3, 7),
    (3, 1): lambda: tile_stack(),
    (0, 2): lambda: tile_coral(),
    (1, 2): lambda: tile_vent(),
    (2, 2): lambda: tile_current(True, 11),
    (3, 2): lambda: tile_current(False, 12),
    (0, 3): lambda: tile_rock(),
    (1, 3): lambda: tile_moss(),
    (2, 3): lambda: tile_sandy(),
    (3, 3): lambda: tile_deep(),
}


def write_png(path, rgba):
    h, w, _ = rgba.shape
    raw = b"".join(b"\x00" + rgba[y].tobytes() for y in range(h))

    def chunk(tag, data):
        body = tag + data
        return struct.pack(">I", len(data)) + body + struct.pack(">I", zlib.crc32(body) & 0xFFFFFFFF)

    png = b"\x89PNG\r\n\x1a\n"
    png += chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0))
    png += chunk(b"IDAT", zlib.compress(raw, 9))
    png += chunk(b"IEND", b"")
    with open(path, "wb") as f:
        f.write(png)


def main():
    atlas = np.zeros((TILE * ROWS, TILE * COLS, 4), dtype=np.uint8)
    for (col, row), painter in LAYOUT.items():
        art = painter()
        atlas[row * TILE:(row + 1) * TILE, col * TILE:(col + 1) * TILE] = finish_flat(art) if row == 3 else finish(art)
    out = os.path.join(os.path.dirname(__file__), "..", "assets", "tiles", "trench_tiles.png")
    os.makedirs(os.path.dirname(out), exist_ok=True)
    write_png(out, atlas)
    print("wrote", os.path.normpath(out))


if __name__ == "__main__":
    main()
