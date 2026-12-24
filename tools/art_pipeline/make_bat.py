"""World 6's new enemy, the BAT, cut from the owners' ChatGPT sheet (real transparency, 5 poses in a row):
asleep hanging, waking (glowing eyes + little alert marks), flying wings up, flying wings down, bonked
(swirl eyes + stars). Each bat = one connected shape; the little alert marks and stars join the nearest bat; trimmed, then scaled so the flying bat is about BAT_WIDTH wide.

Writes assets/art/enemies/bat/bat_sleep.png, bat_wake.png, bat_fly_0.png, bat_fly_1.png, bat_bonk.png
Run:  python tools/art_pipeline/make_bat.py
"""
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / "assets" / "raw_assets_idea" / "Cute Chibi Bat Expression Sprite Sheet.png"
OUT = ROOT / "assets" / "art" / "enemies" / "bat"
NAMES = ["bat_sleep", "bat_wake", "bat_fly_0", "bat_fly_1", "bat_bonk"]
BAT_WIDTH = 170   # px: the flying bat (wings open) in the game, about a slime and a half


def main():
    img = Image.open(SRC).convert("RGBA")
    a = np.asarray(img)[..., 3] > 20
    labels, n = ndimage.label(a)
    sizes = ndimage.sum(a, labels, range(1, n + 1))
    boxes = ndimage.find_objects(labels)
    big = [k for k in range(n) if sizes[k] > 20000]          # the 5 bats
    small = [k for k in range(n) if 60 < sizes[k] <= 20000]  # alert marks, stars
    if len(big) != len(NAMES):
        raise SystemExit(f"found {len(big)} bats, expected {len(NAMES)}")
    big.sort(key=lambda k: boxes[k][1].start)
    groups = {k: [k] for k in big}
    for k in small:   # each little piece belongs to the bat whose box is nearest
        cx = (boxes[k][1].start + boxes[k][1].stop) / 2
        near = min(big, key=lambda b: 0 if boxes[b][1].start <= cx <= boxes[b][1].stop
                   else min(abs(cx - boxes[b][1].start), abs(cx - boxes[b][1].stop)))
        groups[near].append(k)
    rgba = np.asarray(img)
    pieces = []
    for b in big:
        mask = np.isin(labels, [g + 1 for g in groups[b]])
        mask = ndimage.binary_dilation(mask, iterations=2) & (rgba[..., 3] > 0)   # keep soft edges
        out = rgba.copy()
        out[~mask, 3] = 0
        piece = Image.fromarray(out)
        pieces.append(piece.crop(piece.getbbox()))
    scale = BAT_WIDTH / pieces[2].width
    OUT.mkdir(parents=True, exist_ok=True)
    for name, piece in zip(NAMES, pieces):
        small_img = piece.resize((round(piece.width * scale), round(piece.height * scale)), Image.LANCZOS)
        small_img.save(OUT / f"{name}.png", optimize=True)
        print(name, small_img.size)


if __name__ == "__main__":
    main()
