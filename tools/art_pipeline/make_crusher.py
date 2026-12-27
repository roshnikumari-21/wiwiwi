"""The CRUSHER blocks (a twist from World 6 on), from the owners' ChatGPT strip (real transparency, 6 poses
in a row): moonstone (World 6) waiting / angry / slammed, then basalt (World 7) the same. Each pose = its
shapes grouped by x (the angry marks and the dust join their pose); all on one scale (the block's body
BLOCK_WIDTH px wide) and one canvas per world, lined up on the block's bottom middle — so switching poses
never moves it.
Writes assets/art/objects/crusher_<moon|basalt>_<wait|angry|slam>.png   Run: python tools/art_pipeline/make_crusher.py
"""
import numpy as np
from PIL import Image
from scipy import ndimage

from make_sand import union
from pipeline import ART, RAW, find_sprites

BLOCK_WIDTH = 170
NAMES = ["wait", "angry", "slam"]


def body_box(piece: np.ndarray):
    """The block itself (with its chain): the biggest shape in the pose."""
    lab, n = ndimage.label(piece[..., 3] > 60)
    big = max(range(1, n + 1), key=lambda i: (lab == i).sum())
    ys, xs = np.nonzero(lab == big)
    return xs.min(), ys.min(), xs.max(), ys.max()


def main():
    sheet = np.asarray(Image.open(RAW / "Chibi Ice and Lava Block Sprite Strip.png").convert("RGBA")).astype(np.float32)
    sheet[..., 3] = np.where(sheet[..., 3] < 120, 0, sheet[..., 3])   # the picture has a faint haze around: drop it
    found = find_sprites(sheet, min_area=40)
    bodies = sorted([b for b in found if (b[2] - b[0]) * (b[3] - b[1]) > 40000], key=lambda b: b[0])
    assert len(bodies) == 6, len(bodies)
    groups = [[b] for b in bodies]
    for b in found:   # marks and dust: with the nearest block
        if b in bodies:
            continue
        cx = (b[0] + b[2]) / 2
        near = min(range(6), key=lambda i: abs(cx - (bodies[i][0] + bodies[i][2]) / 2))
        groups[near].append(b)
    poses = [union(sheet, g)[0] for g in groups]
    for world, part in (("moon", poses[:3]), ("basalt", poses[3:])):
        boxes = [body_box(p) for p in part]
        # the block's body width: the lower half of the biggest shape (the chain is narrow)
        p0, b0 = part[0], boxes[0]
        h0 = b0[3] - b0[1]   # a band across the block's middle (not its base, where rubble sticks out)
        lower = p0[b0[1] + int(h0 * 0.55): b0[1] + int(h0 * 0.7), b0[0]:b0[2] + 1, 3] > 60
        cols = np.flatnonzero(lower.any(axis=0))
        s = BLOCK_WIDTH / (cols.max() - cols.min() + 1)
        # one canvas: each pose placed so its body's bottom middle lands on the same spot
        left = max((b[0] + b[2]) / 2 for b in boxes)
        right = max(p.shape[1] - (b[0] + b[2]) / 2 for p, b in zip(part, boxes))
        top = max(b[3] for b in boxes)
        bottom = max(p.shape[0] - b[3] for p, b in zip(part, boxes))
        w, h = int(left + right) + 2, int(top + bottom) + 2
        for name, p, b in zip(NAMES, part, boxes):
            canvas = np.zeros((h, w, 4), np.float32)
            ox, oy = int(left - (b[0] + b[2]) / 2), int(top - b[3])
            canvas[oy:oy + p.shape[0], ox:ox + p.shape[1]] = p
            im = Image.fromarray(np.clip(canvas, 0, 255).astype(np.uint8))
            im = im.resize((round(w * s), round(h * s)), Image.LANCZOS)
            im.save(ART / "objects" / f"crusher_{world}_{name}.png", optimize=True)
        print(world, "canvas", im.size, "bottom row", round(top * s), "scale", round(s, 3))


if __name__ == "__main__":
    main()
