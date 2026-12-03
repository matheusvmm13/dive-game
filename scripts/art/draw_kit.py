"""Draw the S4-05 UI kit. Standard library only. Colours come from the bible table."""

import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import png_io  # noqa: E402

ROOT = os.path.normpath(os.path.join(os.path.dirname(__file__), "..", ".."))
NAMED = {name: (r, g, b) for name, r, g, b in png_io.read_palette()}
INK = NAMED["ink"]
DEEP = NAMED["deep"]
TRENCH = NAMED["trench"]
SEA = NAMED["sea"]
CURRENT = NAMED["current"]
SAGE = NAMED["sage"]
PARCHMENT = NAMED["parchment"]
GOLD = NAMED["gold"]
AMBER = NAMED["amber"]
BRASS = NAMED["brass"]
BRONZE = NAMED["bronze"]
OXBLOOD = NAMED["oxblood"]


class Img:
    def __init__(self, w, h):
        self.w = w
        self.h = h
        self.px = bytearray(w * h * 4)

    def put(self, x, y, colour):
        if 0 <= x < self.w and 0 <= y < self.h and colour is not None:
            i = (y * self.w + x) * 4
            self.px[i:i + 3] = bytes(colour)
            self.px[i + 3] = 255

    def rect(self, x, y, w, h, colour):
        for yy in range(y, y + h):
            for xx in range(x, x + w):
                self.put(xx, yy, colour)

    def frame(self, x, y, w, h, colour):
        self.rect(x, y, w, 1, colour)
        self.rect(x, y + h - 1, w, 1, colour)
        self.rect(x, y, 1, h, colour)
        self.rect(x + w - 1, y, 1, h, colour)

    def save(self, rel):
        png_io.write_png(os.path.join(ROOT, rel), self.w, self.h, bytes(self.px))


def plate(w, h, fill, edge, light):
    img = Img(w, h)
    img.rect(1, 1, w - 2, h - 2, fill)
    img.frame(0, 0, w, h, edge)
    img.rect(2, 2, w - 4, 1, light)
    img.rect(2, h - 3, w - 4, 1, BRONZE)
    return img


def cartridge(fill, edge):
    img = plate(80, 80, fill, INK, PARCHMENT)
    img.frame(4, 4, 72, 72, edge)
    img.rect(34, 8, 12, 6, BRONZE)
    img.rect(36, 10, 8, 2, GOLD)
    return img


def dither(step):
    img = Img(64, 64)
    for y in range(64):
        for x in range(64):
            if step == 1 and (x + y) % 4 == 0:
                img.put(x, y, INK)
            elif step == 2 and (x + y) % 2 == 0:
                img.put(x, y, INK)
            elif step == 3 and (x + y) % 4 != 0:
                img.put(x, y, INK)
    return img


def tunnel(step):
    img = Img(128, 128)
    band = 8 * step
    for y in range(128):
        for x in range(128):
            edge = min(x, y, 127 - x, 127 - y)
            if edge < band and (x + y) % 2 == 0:
                img.put(x, y, INK)
    return img


def glyph_box():
    return Img(16, 16)


def arrow(dx, dy):
    img = glyph_box()
    img.frame(1, 1, 14, 14, INK)
    cx, cy = 8, 8
    for i in range(5):
        img.put(cx + dx * i, cy + dy * i, PARCHMENT)
        img.put(cx + dx * i + dy, cy + dy * i + dx, PARCHMENT)
        img.put(cx + dx * i - dy, cy + dy * i - dx, PARCHMENT)
    return img


def main():
    ui = "assets/sprites/ui"
    glyphs = "assets/sprites/glyphs"
    fx = "assets/sprites/fx"
    cartridge(BRASS, SEA).save(ui + "/ui_cartridge_idle_80.png")
    cartridge(BRASS, CURRENT).save(ui + "/ui_cartridge_hover_80.png")
    cartridge(GOLD, GOLD).save(ui + "/ui_cartridge_selected_80.png")
    cartridge(TRENCH, TRENCH).save(ui + "/ui_cartridge_dim_80.png")
    deck = plate(128, 32, DEEP, BRASS, SEA)
    for x in (16, 48, 80, 112):
        deck.rect(x, 8, 8, 16, BRONZE)
        deck.rect(x + 2, 10, 4, 4, GOLD)
    deck.save(ui + "/ui_deck_128x32.png")
    for frame in range(4):
        roller = Img(16, 16)
        roller.frame(0, 0, 16, 16, INK)
        roller.rect(2, 2, 12, 12, BRONZE)
        roller.rect(4, 3 + frame * 2, 8, 2, GOLD)
        roller.save(fx + "/fx_roller_f%02d_16.png" % (frame + 1))
    for name, mark in (("closed", BRONZE), ("open", DEEP), ("lamp", GOLD)):
        hatch = plate(32, 32, TRENCH, BRASS, SAGE)
        hatch.rect(8, 8, 16, 16, mark)
        hatch.frame(8, 8, 16, 16, INK)
        hatch.save(ui + "/ui_hatch_%s_32.png" % name)
    lamp = glyph_box()
    lamp.rect(6, 2, 4, 6, GOLD)
    lamp.rect(4, 8, 8, 2, BRASS)
    lamp.rect(7, 10, 2, 4, BRONZE)
    lamp.save(glyphs + "/glyph_lamp_16.png")
    pipe = Img(16, 64)
    pipe.rect(4, 0, 8, 64, BRASS)
    pipe.rect(5, 0, 2, 64, GOLD)
    pipe.rect(10, 0, 2, 64, BRONZE)
    for y in (8, 28, 48):
        pipe.rect(2, y, 12, 4, INK)
    pipe.save(ui + "/ui_o2_pipe_16x64.png")
    plaque = plate(64, 24, PARCHMENT, OXBLOOD, PARCHMENT)
    plaque.rect(8, 8, 48, 8, OXBLOOD)
    plaque.save(ui + "/ui_plaque_64x24.png")
    rack = plate(48, 32, DEEP, BRASS, GOLD)
    for x in (6, 16, 26, 36):
        rack.rect(x, 8, 6, 16, AMBER)
        rack.rect(x, 8, 6, 3, GOLD)
    rack.save(ui + "/ui_rack_48x32.png")
    satchel = plate(32, 32, BRONZE, INK, BRASS)
    satchel.rect(8, 6, 16, 4, BRASS)
    satchel.rect(14, 4, 4, 8, GOLD)
    satchel.save(ui + "/ui_satchel_32.png")
    marks = Img(16, 32)
    for y in range(2, 30, 4):
        marks.rect(2, y, 12 if y % 8 == 2 else 7, 1, PARCHMENT)
    marks.save(ui + "/ui_depth_marks_16x32.png")
    plate(48, 48, PARCHMENT, OXBLOOD, PARCHMENT).save(ui + "/ui_tooltip_48.png")
    plate(48, 48, BRASS, INK, GOLD).save(ui + "/ui_button_48.png")
    plate(48, 48, DEEP, BRASS, SEA).save(ui + "/ui_panel_48.png")
    word = plate(128, 32, BRASS, INK, GOLD)
    word.rect(16, 8, 8, 16, PARCHMENT)
    word.rect(28, 8, 16, 4, PARCHMENT)
    word.rect(28, 14, 12, 4, PARCHMENT)
    word.rect(28, 20, 16, 4, PARCHMENT)
    word.rect(52, 8, 16, 16, PARCHMENT)
    word.frame(54, 10, 12, 12, BRASS)
    word.rect(76, 8, 4, 16, PARCHMENT)
    word.save(ui + "/ui_wordmark_128x32.png")
    xglyph = glyph_box()
    for i in range(10):
        xglyph.put(3 + i, 3 + i, PARCHMENT)
        xglyph.put(12 - i, 3 + i, PARCHMENT)
    xglyph.save(glyphs + "/glyph_x_16.png")
    arrow(0, -1).save(glyphs + "/glyph_arrow_up_16.png")
    arrow(0, 1).save(glyphs + "/glyph_arrow_down_16.png")
    arrow(-1, 0).save(glyphs + "/glyph_arrow_left_16.png")
    arrow(1, 0).save(glyphs + "/glyph_arrow_right_16.png")
    hatch_g = glyph_box()
    hatch_g.frame(2, 2, 12, 12, PARCHMENT)
    hatch_g.rect(4, 7, 8, 2, GOLD)
    hatch_g.save(glyphs + "/glyph_hatch_16.png")
    tiles = (
        "sand", "coral", "current", "vent", "cable", "silt",
        "toxic", "case", "loot", "fork", "hidden", "revealed",
    )
    marks_xy = ((3, 3), (8, 3), (12, 3), (3, 8), (8, 8), (12, 8), (3, 12), (8, 12), (12, 12), (5, 5), (10, 10), (6, 11))
    for index, name in enumerate(tiles):
        g = glyph_box()
        g.frame(1, 1, 14, 14, INK)
        x, y = marks_xy[index]
        g.rect(x, y, 3, 3, AMBER if index % 2 == 0 else CURRENT)
        if name == "fork":
            g.rect(7, 4, 2, 8, PARCHMENT)
        g.save(glyphs + "/glyph_tile_%s_16.png" % name)
    dither(1).save(fx + "/fx_dim_25_64.png")
    dither(2).save(fx + "/fx_dim_50_64.png")
    dither(3).save(fx + "/fx_dim_75_64.png")
    for step in (1, 2, 3):
        tunnel(step).save(fx + "/fx_tunnel_f%02d_128.png" % step)
    for frame, radius in enumerate((6, 8, 10, 12), start=1):
        ring = Img(32, 32)
        for y in range(32):
            for x in range(32):
                dist = (x - 15) * (x - 15) + (y - 15) * (y - 15)
                if abs(dist - radius * radius) <= radius and (x + y) % 2 == 0:
                    ring.put(x, y, GOLD)
        ring.save(fx + "/fx_scan_f%02d_32.png" % frame)
    badges = (
        ("circle", CURRENT),
        ("diamond", SAGE),
        ("triangle", AMBER),
        ("square", GOLD),
        ("star", PARCHMENT),
    )
    for name, colour in badges:
        badge = Img(16, 16)
        badge.rect(4, 4, 8, 8, colour)
        badge.frame(4, 4, 8, 8, INK)
        if name == "diamond":
            badge.rect(4, 4, 8, 8, None)
            for i in range(4):
                badge.rect(7 - i, 3 + i, 2 + i * 2, 1, colour)
                badge.rect(4 + i, 7 + i, 8 - i * 2, 1, colour)
        badge.put(7, 7, INK)
        badge.put(8, 7, INK)
        badge.save(ui + "/ui_badge_%s_16.png" % name)
    print("kit drawn")


if __name__ == "__main__":
    main()
