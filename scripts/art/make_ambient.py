#!/usr/bin/env python3
"""Writes the five ambient loops of assets/audio/ambient (one per stratum).

Each loop is 8 seconds, 22050 Hz, 16-bit mono. Every sine has a whole number of cycles in the
loop and the noise is low-passed around the loop (two passes over a circular buffer), so the
end joins the start without a click. Deterministic: the same file every run.
Run: python3 scripts/art/make_ambient.py
"""
import math
import os
import random
import struct
import wave

RATE = 22050
SECONDS = 8
N = RATE * SECONDS
OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "audio", "ambient")

# name: (drone Hz, fifth Hz, noise cutoff 0..1, noise level, swell cycles per loop)
LOOPS = {
    "ambient_shallows": (110.0, 165.0, 0.10, 0.10, 2),
    "ambient_streets": (98.0, 147.0, 0.07, 0.11, 3),
    "ambient_tunnels": (73.5, 110.25, 0.05, 0.13, 2),
    "ambient_foundations": (55.0, 82.5, 0.035, 0.15, 3),
    "ambient_vault": (41.25, 61.875, 0.025, 0.16, 1),
}


def make(drone, fifth, cutoff, noise_level, swells, seed):
    rng = random.Random(seed)
    white = [rng.uniform(-1.0, 1.0) for _ in range(N)]
    y = 0.0
    low = [0.0] * N
    for _ in range(2):
        for i in range(N):
            y += cutoff * (white[i] - y)
            low[i] = y
    peak = max(abs(v) for v in low) or 1.0
    out = []
    for i in range(N):
        t = i / RATE
        swell = 0.75 + 0.25 * math.sin(2 * math.pi * swells * t / SECONDS)
        tone = 0.5 * math.sin(2 * math.pi * drone * t) + 0.25 * math.sin(2 * math.pi * fifth * t)
        value = (tone * 0.35 + (low[i] / peak) * noise_level * 2.0) * swell
        out.append(max(-1.0, min(1.0, value)))
    return out


def main():
    os.makedirs(OUT, exist_ok=True)
    for seed, (name, params) in enumerate(LOOPS.items(), start=1):
        samples = make(*params, seed)
        with wave.open(os.path.join(OUT, name + ".wav"), "wb") as f:
            f.setnchannels(1)
            f.setsampwidth(2)
            f.setframerate(RATE)
            f.writeframes(b"".join(struct.pack("<h", int(v * 30000)) for v in samples))
        print("wrote", name + ".wav")


if __name__ == "__main__":
    main()
