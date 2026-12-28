"""World 8's saucer alien, from the owners' sheet "Chibi Alien UFO Sticker Set" (28 Dec 2026, real
transparency): 5 poses in a row — flying, flying tilted (with speed lines), glowing underneath (about to
drop), the star blob alone, bonked (dizzy). Each pose = its big body plus the small bits nearest it.
The four saucer poses on one canvas, lined up on the bubble's middle; the blob on its own.
Writes assets/art/enemies/saucer/saucer_<fly_0|fly_1|glow|bonk>.png and star_blob.png
Run: python tools/art_pipeline/make_saucer.py
"""
import numpy as np
from PIL import Image

from make_sand import union
from pipeline import ART, RAW, find_sprites

SAUCER_WIDTH = 150   # px, the flying saucer's body in the game
NAMES = ["saucer_fly_0", "saucer_fly_1", "saucer_glow", "star_blob", "saucer_bonk"]


def main():
    sheet = np.asarray(Image.open(RAW / "Chibi Alien UFO Sticker Set.png").convert("RGBA")).astype(np.float32)
    sheet[..., 3] = np.where(sheet[..., 3] < 40, 0, sheet[..., 3])
    found = find_sprites(sheet, min_area=40)
    bodies = sorted(sorted(found, key=lambda b: -(b[2] - b[0]) * (b[3] - b[1]))[:5], key=lambda b: b[0])
    groups = [[b] for b in bodies]
    for b in found:
        if b in bodies:
            continue
        cx = (b[0] + b[2]) / 2
        groups[min(range(5), key=lambda i: abs(cx - (bodies[i][0] + bodies[i][2]) / 2))].append(b)
    parts = [union(sheet, g) for g in groups]
    s = SAUCER_WIDTH / (bodies[0][2] - bodies[0][0])
    out = ART / "enemies" / "saucer"
    out.mkdir(parents=True, exist_ok=True)
    saucers = [0, 1, 2, 4]
    centres = {i: ((bodies[i][0] + bodies[i][2]) / 2 - parts[i][1][0], (bodies[i][1] + bodies[i][3]) / 2 - parts[i][1][1]) for i in saucers}
    half_w = max(max(c[0], parts[i][0].shape[1] - c[0]) for i, c in centres.items())
    half_h = max(max(c[1], parts[i][0].shape[0] - c[1]) for i, c in centres.items())
    for i in saucers:
        p, c = parts[i][0], centres[i]
        canvas = np.zeros((int(half_h * 2) + 2, int(half_w * 2) + 2, 4), np.float32)
        ox, oy = int(half_w - c[0]), int(half_h - c[1])
        canvas[oy:oy + p.shape[0], ox:ox + p.shape[1]] = p
        im = Image.fromarray(np.clip(canvas, 0, 255).astype(np.uint8))
        im = im.resize((round(im.width * s), round(im.height * s)), Image.LANCZOS)
        im.save(out / f"{NAMES[i]}.png", optimize=True)
        print(NAMES[i], im.size)
    blob = Image.fromarray(np.clip(parts[3][0], 0, 255).astype(np.uint8))
    blob = blob.resize((round(blob.width * s), round(blob.height * s)), Image.LANCZOS)
    blob.save(out / "star_blob.png", optimize=True)
    print("star_blob", blob.size)


if __name__ == "__main__":
    main()
