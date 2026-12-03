"""Map each pixel of a PNG to the nearest colour of the 16-colour palette."""

import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import png_io  # noqa: E402


def nearest(r, g, b, colours):
    best = colours[0]
    best_d = 1 << 30
    for colour in colours:
        dr = r - colour[0]
        dg = g - colour[1]
        db = b - colour[2]
        distance = dr * dr + dg * dg + db * db
        if distance < best_d:
            best = colour
            best_d = distance
    return best


def remap(rgba, colours):
    out = bytearray(len(rgba))
    for i in range(0, len(rgba), 4):
        a = rgba[i + 3]
        if a == 0:
            continue
        r, g, b = nearest(rgba[i], rgba[i + 1], rgba[i + 2], colours)
        out[i] = r
        out[i + 1] = g
        out[i + 2] = b
        out[i + 3] = 255
    return bytes(out)


def main(argv):
    if len(argv) != 3:
        print("usage: palette_remap.py <in> <out>", file=sys.stderr)
        return 2
    width, height, rgba = png_io.read_png(argv[1])
    colours = [(r, g, b) for _name, r, g, b in png_io.read_palette()]
    png_io.write_png(argv[2], width, height, remap(rgba, colours))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
