"""World 9's pufferfish, from the owners' sheet "Kawaii Pufferfish Sprite Collection" (29 Dec 2026, real
transparency): 4 poses in a row, facing left — swimming x2, puffed up into a spiky ball, bonked (dizzy).
Each pose = its body plus the small bits nearest it, all on one canvas lined up on the body's middle; the
small fish ~110 px long (the puffed ball comes out bigger, as drawn).
Writes assets/art/enemies/puffer/puffer_<swim_0|swim_1|puffed|bonk>.png
Run: python tools/art_pipeline/make_puffer.py
"""
import numpy as np
from PIL import Image

from make_sand import union
from pipeline import ART, RAW, find_sprites

LENGTH = 110
NAMES = ["puffer_swim_0", "puffer_swim_1", "puffer_puffed", "puffer_bonk"]


def main():
    sheet = np.asarray(Image.open(RAW / "Kawaii Pufferfish Sprite Collection.png").convert("RGBA")).astype(np.float32)
    sheet[..., 3] = np.where(sheet[..., 3] < 40, 0, sheet[..., 3])
    found = find_sprites(sheet, min_area=40)
    bodies = sorted(sorted(found, key=lambda b: -(b[2] - b[0]) * (b[3] - b[1]))[:4], key=lambda b: b[0])
    groups = [[b] for b in bodies]
    for b in found:
        if b in bodies:
            continue
        cx = (b[0] + b[2]) / 2
        groups[min(range(4), key=lambda i: abs(cx - (bodies[i][0] + bodies[i][2]) / 2))].append(b)
    parts = [union(sheet, g) for g in groups]
    s = LENGTH / (bodies[0][2] - bodies[0][0])
    centres = [((b[0] + b[2]) / 2 - box[0], (b[1] + b[3]) / 2 - box[1]) for b, (p, box) in zip(bodies, parts)]
    half_w = max(max(c[0], p.shape[1] - c[0]) for (p, _), c in zip(parts, centres))
    half_h = max(max(c[1], p.shape[0] - c[1]) for (p, _), c in zip(parts, centres))
    out = ART / "enemies" / "puffer"
    out.mkdir(parents=True, exist_ok=True)
    for name, (p, _), c in zip(NAMES, parts, centres):
        canvas = np.zeros((int(half_h * 2) + 2, int(half_w * 2) + 2, 4), np.float32)
        ox, oy = int(half_w - c[0]), int(half_h - c[1])
        canvas[oy:oy + p.shape[0], ox:ox + p.shape[1]] = p
        im = Image.fromarray(np.clip(canvas, 0, 255).astype(np.uint8))
        im = im.resize((round(im.width * s), round(im.height * s)), Image.LANCZOS)
        im.save(out / f"{name}.png", optimize=True)
        print(name, im.size)


if __name__ == "__main__":
    main()
