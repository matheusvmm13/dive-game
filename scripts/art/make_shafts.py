"""Draw the light shafts of ART_BIBLE 4.6: dither bands in `current`, from the top left, fading with depth.
Standard library only. Two strengths (first and second third of a trench); the last third has none.
Each pixel is `current` or fully clear, so the palette lock passes (no partial alpha).
Run from the repository root: python3 scripts/art/make_shafts.py
"""

import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import draw_kit  # noqa: E402

W, H = 312, 249
SLOPE = 0.55
BAYER = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]
SHAFTS = [(34.0, 13.0), (120.0, 8.0), (200.0, 16.0), (262.0, 7.0)]


def band(strength, name):
    img = draw_kit.Img(W, H)
    for y in range(H):
        fade = max(0.0, 1.0 - 0.9 * y / H)
        for x in range(W):
            u = x - SLOPE * y
            best = 0.0
            for centre, half in SHAFTS:
                reach = half * (1.0 + 0.5 * y / H)
                d = abs(u - centre) / reach
                if d < 1.0:
                    best = max(best, 1.0 - d * d)
            density = best * fade * strength
            if density * 16.0 > BAYER[y % 4][x % 4] + 0.5:
                img.put(x, y, draw_kit.CURRENT)
    img.save("assets/sprites/fx/%s" % name)


if __name__ == "__main__":
    band(0.36, "fx_shafts_1_312x249.png")
    band(0.19, "fx_shafts_2_312x249.png")
