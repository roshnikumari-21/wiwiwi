"""World 8 objects from the owners' sheet "Galaxy Vortex and Golden Boost Icons" (28 Dec 2026, real
transparency): the black hole swirl x2 and the boost ring (plain, glowing). Each item = its big body plus
the small sparkles nearest it; the two swirls on one canvas (centred), the two rings on one canvas.
Writes assets/art/objects/black_hole_<0|1>.png, boost_ring.png, boost_ring_glow.png
Run: python tools/art_pipeline/make_space_objects.py
"""
import numpy as np
from PIL import Image

from make_sand import union
from pipeline import ART, RAW, find_sprites

HOLE_SIZE = 170     # px across, in the game
RING_HEIGHT = 170


def main():
    sheet = np.asarray(Image.open(RAW / "Galaxy Vortex and Golden Boost Icons.png").convert("RGBA")).astype(np.float32)
    found = find_sprites(sheet, min_area=40)
    bodies = sorted(sorted(found, key=lambda b: -(b[2] - b[0]) * (b[3] - b[1]))[:4], key=lambda b: b[0])
    groups = [[b] for b in bodies]
    for b in found:
        if b in bodies:
            continue
        cx = (b[0] + b[2]) / 2
        groups[min(range(4), key=lambda i: abs(cx - (bodies[i][0] + bodies[i][2]) / 2))].append(b)
    out = ART / "objects"
    for pair, names, size_of in [((0, 1), ("black_hole_0", "black_hole_1"), "w"), ((2, 3), ("boost_ring", "boost_ring_glow"), "h")]:
        parts = [union(sheet, groups[i]) for i in pair]
        centres = [((bodies[i][0] + bodies[i][2]) / 2 - box[0], (bodies[i][1] + bodies[i][3]) / 2 - box[1]) for i, (p, box) in zip(pair, parts)]
        half_w = max(max(c[0], p.shape[1] - c[0]) for (p, _), c in zip(parts, centres))
        half_h = max(max(c[1], p.shape[0] - c[1]) for (p, _), c in zip(parts, centres))
        b0 = bodies[pair[0]]
        scale = (HOLE_SIZE / (b0[2] - b0[0])) if size_of == "w" else (RING_HEIGHT / (b0[3] - b0[1]))
        for name, (p, _), c in zip(names, parts, centres):
            canvas = np.zeros((int(half_h * 2) + 2, int(half_w * 2) + 2, 4), np.float32)
            ox, oy = int(half_w - c[0]), int(half_h - c[1])
            canvas[oy:oy + p.shape[0], ox:ox + p.shape[1]] = p
            im = Image.fromarray(np.clip(canvas, 0, 255).astype(np.uint8))
            im = im.resize((round(im.width * scale), round(im.height * scale)), Image.LANCZOS)
            im.save(out / f"{name}.png", optimize=True)
            print(name, im.size)


if __name__ == "__main__":
    main()
