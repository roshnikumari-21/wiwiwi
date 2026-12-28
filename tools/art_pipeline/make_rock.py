"""World 7's falling volcanic rock, from the owners' ChatGPT sheet (real transparency, 3 poses in a row):
a rock resting on a rocky ledge (it hangs there), the rock falling (speed lines left off), the rock cracked
on the ground with a puff of dust. Each pose = its shapes grouped by x; the falling one = just the rock
(its largest shape). All on one scale: the rock ROCK_WIDTH px wide; the hanging picture padded so its rock is in its middle.
Writes assets/art/objects/rock_hanging.png, rock_falling.png, rock_landed.png (Pinecone look = "rock")
Run:  python tools/art_pipeline/make_rock.py
"""
import numpy as np
from PIL import Image
from scipy import ndimage

from make_sand import groups_by_x, union
from pipeline import ART, RAW, find_sprites

ROCK_WIDTH = 72


def symmetric_ledge(piece: np.ndarray) -> np.ndarray:
    """Owners, 28 Dec 2026: the ledge looked cut off on one side (in the sheet it runs off the left edge,
    straight down). Give it a rounded left end like its right one: the left third is replaced by the
    right third mirrored (its rounded rim and pillar side) — except where that would bring a mirrored
    rock along (above the rock's bottom, past the rim's tip): there the original crust and flower stay.
    Numbers measured on the sheet's ledge piece (694 x 666): the rock spans x 51-96 %, its bottom at 44.5 %."""
    h, w = piece.shape[:2]
    n = int(w * 0.33)
    mirrored = piece[:, w - n:][:, ::-1]                 # the right end, mirrored
    tip = w - int(w * 0.96)                              # its rim's tip, beyond the rock
    rock_bottom = int(h * 0.445)
    left = piece[:, :n].copy()
    band = 12
    for r in range(h):
        if r < rock_bottom - band:
            if r >= int(h * 0.385):                      # (the rim's tip, rounded; above the crust: nothing)
                left[r, :tip] = mirrored[r, :tip]
            continue
        k = min(max((r - (rock_bottom - band)) / band, 0.0), 1.0)   # blend down into the mirrored end
        left[r] = left[r] * (1 - k) + mirrored[r] * k
    seam = 24   # blend the join sideways too
    t = np.linspace(0.0, 1.0, seam)[None, :, None]
    left[:, n - seam:] = left[:, n - seam:] * (1 - t) + piece[:, n - seam:n] * t
    return np.concatenate([left, piece[:, n:]], axis=1)


def main():
    sheet = np.asarray(Image.open(RAW / "Chibi Lava Rock Rolling Sequence.png").convert("RGBA")).astype(np.float32)
    groups = groups_by_x(find_sprites(sheet, min_area=40), 3)
    hanging = union(sheet, groups[0])[0]
    hanging = symmetric_ledge(hanging)
    # centre the hanging picture on its rock (so the rock sits right above where it lands): the rock is
    # the round shape top-right; find it as the biggest shape in the top half
    lab, n = ndimage.label(hanging[: hanging.shape[0] // 2, :, 3] > 40)
    big = max(range(1, n + 1), key=lambda i: (lab == i).sum())
    ys, xs = np.nonzero(lab == big)
    cx, cy = (xs.min() + xs.max()) / 2, (ys.min() + ys.max()) / 2
    w = int(2 * max(cx, hanging.shape[1] - cx)) + 2
    h = int(2 * max(cy, hanging.shape[0] - cy)) + 2
    canvas = np.zeros((h, w, 4), np.float32)
    ox, oy = int(w / 2 - cx), int(h / 2 - cy)
    canvas[oy:oy + hanging.shape[0], ox:ox + hanging.shape[1]] = hanging
    hanging = canvas
    falling_box = max(groups[1], key=lambda b: (b[2] - b[0]) * (b[3] - b[1]))
    falling = union(sheet, [falling_box])[0]
    landed = union(sheet, groups[2])[0]
    s = ROCK_WIDTH / falling.shape[1]
    for name, p in [("rock_hanging", hanging), ("rock_falling", falling), ("rock_landed", landed)]:
        im = Image.fromarray(np.clip(p, 0, 255).astype(np.uint8))
        im = im.resize((round(im.width * s), round(im.height * s)), Image.LANCZOS)
        im.save(ART / "objects" / f"{name}.png", optimize=True)
        print(name, im.size)


if __name__ == "__main__":
    main()
