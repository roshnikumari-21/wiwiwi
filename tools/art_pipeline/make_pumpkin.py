"""World 10's pumpkin slime, from "Kawaii Monster Sticker Grid" (30 Dec 2026, real transparency), its top
row: resting, hopping, squashed. Turned to face right like the other slimes, all on one canvas standing on
its bottom edge, the resting one 132 px wide. Little ones are the same pictures, smaller.
Writes assets/art/enemies/pumpkin/pumpkin_<rest|hop|squash>.png
Run: python tools/art_pipeline/make_pumpkin.py
"""
import numpy as np
from PIL import Image

from make_manor import clean
from make_night_ground import rgba
from pipeline import ART, cut, find_sprites, to_image

WIDTH = 132


def main():
    sheet = clean(rgba("Kawaii Monster Sticker Grid.png"))
    third = sheet.shape[0] / 3
    row = sorted([b for b in find_sprites(sheet, min_area=4000) if (b[1] + b[3]) / 2 < third], key=lambda b: b[0])
    assert len(row) == 3
    s = WIDTH / (row[0][2] - row[0][0])
    poses = [to_image(cut(sheet, b)).transpose(Image.FLIP_LEFT_RIGHT) for b in row]
    poses = [p.resize((round(p.width * s), round(p.height * s)), Image.LANCZOS) for p in poses]
    w, h = max(p.width for p in poses) + 4, max(p.height for p in poses) + 2
    out = ART / "enemies" / "pumpkin"
    out.mkdir(parents=True, exist_ok=True)
    for name, p in zip(("rest", "hop", "squash"), poses):
        img = Image.new("RGBA", (w, h))
        img.alpha_composite(p, ((w - p.width) // 2, h - p.height))
        img.save(out / f"pumpkin_{name}.png", optimize=True)
        print(name, p.size, "on", img.size)


if __name__ == "__main__":
    main()
