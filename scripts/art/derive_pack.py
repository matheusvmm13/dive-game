"""Derive the S4-02 sprites from the packs. Uses the other scripts in this folder."""

import os
import subprocess
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import png_io  # noqa: E402

ROOT = os.path.normpath(os.path.join(os.path.dirname(__file__), "..", ".."))
HERE = os.path.dirname(os.path.abspath(__file__))
G = os.path.join(ROOT, "assets/sprites/Super Grotto Escape Files/Assets")
D = os.path.join(ROOT, "assets/sprites/underwater-diving-files/PNG")
F = os.path.join(ROOT, "assets/sprites/underwater-fantasy-files/Assets/PNG/layers")
OUT = os.path.join(ROOT, "assets/sprites")
STRATA = ("shallows", "streets", "tunnels", "foundations", "vault")
PY = [sys.executable, "-I"]


def run(args):
    result = subprocess.run(PY + args, cwd=ROOT)
    if result.returncode != 0:
        raise SystemExit(result.returncode)


def main():
    player = os.path.join(G, "Characters/Player")
    states = (
        ("Idle", "idle", 6),
        ("Jump", "hop", 1),
        ("Duck", "land", 4),
        ("Shoot", "tool", 4),
        ("Hurt", "hurt", 3),
        ("Spin", "spin", 8),
        ("Run Shoot", "smash", 6),
    )
    char_map = os.path.join(HERE, "char_diver.map")
    for folder, state, count in states:
        for index in range(1, count + 1):
            src = os.path.join(player, folder, "sprites", "f-%02d.png" % index)
            dest = os.path.join(OUT, "characters", "char_diver_%s_f%02d_32x38.png" % (state, index))
            run([os.path.join(HERE, "recolour.py"), src, dest, char_map])
    fall = os.path.join(player, "Jump/sprites/f-02.png")
    run([os.path.join(HERE, "recolour.py"), fall, os.path.join(OUT, "characters/char_diver_fall_f01_32x38.png"), char_map])

    sheets = (
        (os.path.join(D, "FX/bubbles.png"), "fx/fx_bubbles_92x40.png"),
        (os.path.join(D, "FX/explosion-small.png"), "fx/fx_coral_chips_484x53.png"),
        (os.path.join(D, "FX/enemy-death.png"), "fx/fx_blackout_flare_312x53.png"),
    )
    for src, dest in sheets:
        run([os.path.join(HERE, "palette_remap.py"), src, os.path.join(OUT, dest)])
    for index in range(1, 5):
        src = os.path.join(G, "Fx/Sprites/Explosion/explosion%d.png" % index)
        dest = os.path.join(OUT, "fx/fx_explosion_f%02d_32.png" % index)
        run([os.path.join(HERE, "palette_remap.py"), src, dest])

    pick_map_path = os.path.join(HERE, "pick_burst.map")
    colours = set()
    pick_sources = []
    for folder, prefix, size in (
        ("Pick Feedback", "fx_pick_burst", None),
        ("Pick Feedback 2", "fx_relic_pop", None),
    ):
        src_dir = os.path.join(G, "Fx/Sprites", folder)
        frames = [name for name in sorted(os.listdir(src_dir)) if name.endswith(".png")]
        written = 0
        for name in frames:
            src = os.path.join(src_dir, name)
            width, height, rgba = png_io.read_png(src)
            if all(rgba[i] == 0 for i in range(3, len(rgba), 4)):
                continue
            for i in range(0, len(rgba), 4):
                if rgba[i + 3]:
                    colours.add((rgba[i], rgba[i + 1], rgba[i + 2]))
            written += 1
            dest = os.path.join(OUT, "fx/%s_f%02d_%dx%d.png" % (prefix, written, width, height))
            pick_sources.append((src, dest))
    with open(pick_map_path, "w", encoding="utf-8") as handle:
        handle.write("; Bright pack pixels become parchment. The other spark colours become gold.\n")
        for colour in sorted(colours):
            target = "parchment" if colour == (255, 255, 255) else "gold"
            handle.write("#%02x%02x%02x %s\n" % (colour[0], colour[1], colour[2], target))
    for src, dest in pick_sources:
        run([os.path.join(HERE, "recolour.py"), src, dest, pick_map_path])

    fish = (
        (os.path.join(D, "enemies/fish.png"), "fish_school", 128, 32),
        (os.path.join(D, "enemies/fish-dart.png"), "fish_dart", 156, 20),
        (os.path.join(D, "enemies/fish-big.png"), "fish_big", 216, 49),
    )
    for src, name, width, height in fish:
        for stratum in STRATA:
            dest = os.path.join(OUT, "fish/%s_%s_%dx%d.png" % (name, stratum, width, height))
            run([os.path.join(HERE, "ramp_swap.py"), src, dest, stratum])

    walls = (
        (os.path.join(D, "environment/tiles.png"), "wall_rock", 480, 656),
        (os.path.join(G, "Environment/Layers/tileset-2.png"), "wall_grotto", 208, 224),
    )
    for src, name, width, height in walls:
        for stratum in STRATA:
            dest = os.path.join(OUT, "walls/%s_%s_%dx%d.png" % (name, stratum, width, height))
            run([os.path.join(HERE, "ramp_swap.py"), src, dest, stratum])

    layers = (
        (os.path.join(F, "far.png"), "shallows", "far", 256, 192),
        (os.path.join(F, "sand.png"), "shallows", "mid", 256, 192),
        (os.path.join(F, "foreground-1.png"), "shallows", "edge", 256, 192),
        (os.path.join(D, "environment/background.png"), "streets", "far", 288, 256),
        (os.path.join(D, "environment/midground.png"), "streets", "mid", 960, 512),
        (os.path.join(G, "Environment/Layers/back.png"), "tunnels", "far", 304, 240),
        (os.path.join(G, "Environment/Layers/far.png"), "tunnels", "mid", 352, 240),
        (os.path.join(G, "Environment/Layers/middle.png"), "tunnels", "edge", 368, 240),
        (os.path.join(G, "Environment/Layers/far.png"), "foundations", "far", 352, 240),
        (os.path.join(G, "Environment/Layers/middle.png"), "foundations", "mid", 368, 240),
        (os.path.join(D, "environment/midground.png"), "vault", "far", 960, 512),
        (os.path.join(D, "environment/background.png"), "vault", "mid", 288, 256),
    )
    for src, stratum, layer, width, height in layers:
        dest = os.path.join(OUT, "backdrops/backdrop_%s_%s_%dx%d.png" % (stratum, layer, width, height))
        run([os.path.join(HERE, "ramp_swap.py"), src, dest, stratum, "dark"])
    print("derived")


if __name__ == "__main__":
    main()
