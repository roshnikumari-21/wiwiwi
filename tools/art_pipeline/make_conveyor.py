"""CONVEYOR GROUND (a twist from World 6 on), from the owners' "Wooden Paw Conveyor Tiles" (navy background
keyed out): a wooden belt with paw arrows on little rollers — left end, middle (repeats), right end — on
one scale (the belt HEIGHT px tall), lined up on their bottoms.
Writes assets/art/objects/conveyor_left.png, conveyor_mid.png, conveyor_right.png
Run: python tools/art_pipeline/make_conveyor.py   (prints the sizes the game uses)
"""
import numpy as np
from PIL import Image
from scipy import ndimage

from make_background import crossfade_wrap
from make_night_ground import key_bg, rgba
from pipeline import ART, cut, find_sprites

HEIGHT = 64


def main():
    sheet = key_bg(rgba("Wooden Paw Conveyor Tiles.png"), 30)
    boxes = sorted(find_sprites(sheet, min_area=5000), key=lambda b: b[0])
    assert len(boxes) == 3, boxes
    parts = [cut(sheet, b) for b in boxes]
    s = HEIGHT / max(p.shape[0] for p in parts)
    for name, p in zip(["conveyor_left", "conveyor_mid", "conveyor_right"], parts):
        if name == "conveyor_mid":   # it repeats: trim its rounded ends and blend its edges
            w = p.shape[1]
            p = crossfade_wrap(p[:, int(w * 0.08): int(w * 0.92)].copy(), 30)
        im = Image.fromarray(np.clip(p, 0, 255).astype(np.uint8))
        im = im.resize((round(im.width * s), round(im.height * s)), Image.LANCZOS)
        im.save(ART / "objects" / f"{name}.png", optimize=True)
        print(name, im.size)


if __name__ == "__main__":
    main()
