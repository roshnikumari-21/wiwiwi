"""World 8's crystal alien (owners, 28 Dec 2026: "no hedgehogs in space"), from the owners' sheet "Chibi
Crystal Hedgehog Sprite Sheet" (real transparency): 4 poses in a row, facing left (mirrored here to face right, like the hedgehog's art) — walking x2, noticing,
grumpy with its crystals glowing. Each pose = its body plus the small bits nearest it, all on one canvas
lined up on the feet's bottom middle, the size of World 3's hedgehog (it uses the hedgehog's code).
Writes assets/art/enemies/crystal/crys_<walk_0|walk_1|alert|angry>.png
Run: python tools/art_pipeline/make_crystal_alien.py
"""
import numpy as np
from PIL import Image

from make_sand import union
from pipeline import ART, RAW, find_sprites

BODY_WIDTH = 124   # px, like hog_walk_0
NAMES = ["crys_walk_0", "crys_walk_1", "crys_alert", "crys_angry"]


def main():
    sheet = np.asarray(Image.open(RAW / "Chibi Crystal Hedgehog Sprite Sheet.png").convert("RGBA")).astype(np.float32)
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
    s = BODY_WIDTH / (bodies[0][2] - bodies[0][0])
    anchors = [((b[0] + b[2]) / 2 - box[0], b[3] - box[1]) for b, (p, box) in zip(bodies, parts)]
    left = max(a[0] for a in anchors)
    right = max(p.shape[1] - a[0] for (p, _), a in zip(parts, anchors))
    top = max(a[1] for a in anchors)
    bottom = max(p.shape[0] - a[1] for (p, _), a in zip(parts, anchors))
    w, h = int(left + right) + 2, int(top + bottom) + 2
    out = ART / "enemies" / "crystal"
    out.mkdir(parents=True, exist_ok=True)
    for name, (p, _), a in zip(NAMES, parts, anchors):
        canvas = np.zeros((h, w, 4), np.float32)
        ox, oy = int(left - a[0]), int(top - a[1])
        canvas[oy:oy + p.shape[0], ox:ox + p.shape[1]] = p
        im = Image.fromarray(np.clip(canvas, 0, 255).astype(np.uint8))
        im = im.resize((round(w * s), round(h * s)), Image.LANCZOS).transpose(Image.FLIP_LEFT_RIGHT)   # face right, like the hedgehog
        im.save(out / f"{name}.png", optimize=True)
    print("canvas", im.size, "feet row", round(top * s), "centre x (mirrored)", im.width - round(left * s))


if __name__ == "__main__":
    main()
