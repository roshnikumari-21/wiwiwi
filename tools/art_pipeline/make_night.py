"""World 6 "Moonlight Night": the far background, from the owners' ChatGPT painting (moon, stars, lit
clouds, rolling hills, a hilltop village with lit windows). Scaled to the meadow far layer's height (so it
sits exactly where the meadow's does: World 6 reuses the meadow / forest / town ground and middle layer
with a night tint) and its left and right edges cross-faded so it repeats sideways without a seam.

Reads assets/raw_assets_idea/Moonlit Hillside Village.png
Writes assets/art/backgrounds/night/bg_far.png   (imported lossy, like every big painting)
Run:  python tools/art_pipeline/make_night.py
"""
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / "assets" / "raw_assets_idea" / "Moonlit Hillside Village.png"
OUT = ROOT / "assets" / "art" / "backgrounds" / "night" / "bg_far.png"
DAY = ROOT / "assets" / "art" / "backgrounds" / "meadow" / "bg_far.png"
BLEND = 220     # px (after scaling) over which the right edge fades into the left one


def main():
    img = Image.open(SRC).convert("RGB")
    height = Image.open(DAY).height
    width = round(img.width * height / img.height)
    a = np.array(img.resize((width, height), Image.LANCZOS)).astype(float)
    t = np.linspace(0.0, 1.0, BLEND)[None, :, None]
    start = a[:, :BLEND] * t + a[:, width - BLEND:] * (1.0 - t)
    out = np.concatenate([start, a[:, BLEND:width - BLEND]], axis=1)
    OUT.parent.mkdir(parents=True, exist_ok=True)
    Image.fromarray(out.round().clip(0, 255).astype(np.uint8)).save(OUT)
    print("night bg_far", out.shape[1], "x", out.shape[0], "seam diff", round(float(np.abs(out[:, 0] - out[:, -1]).mean()), 2))


if __name__ == "__main__":
    main()
