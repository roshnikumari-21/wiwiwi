"""World 9 objects from the owners' sheet "Pastel Underwater Chibi Sticker Set" (29 Dec 2026, real
transparency): a jellyfish x2 (tentacles moving), a sea urchin, an air bubble, a bubble stream. Each item =
its big body plus the small bubbles / sparkles nearest it. The two jellyfish on one canvas (centred).
Writes assets/art/objects/jelly_0.png, jelly_1.png, urchin.png, air_bubble.png, bubble_stream.png
Run: python tools/art_pipeline/make_sea_objects.py
"""
import numpy as np
from PIL import Image

from make_sand import union
from pipeline import ART, RAW, find_sprites

SIZES = {"jelly": 150, "urchin": 90, "air_bubble": 70, "bubble_stream": 260}   # px tall in the game


def main():
    sheet = np.asarray(Image.open(RAW / "Pastel Underwater Chibi Sticker Set.png").convert("RGBA")).astype(np.float32)
    found = find_sprites(sheet, min_area=40)
    xs = [(b[0] + b[2]) / 2 for b in found]
    # five items in a row: split by the widest empty columns between them
    order = sorted(found, key=lambda b: b[0])
    cols = (sheet[..., 3] > 40).any(axis=0)
    runs, start = [], None
    for x, c in enumerate(cols):
        if c and start is None:
            start = x
        elif not c and start is not None:
            runs.append((start, x)); start = None
    if start is not None:
        runs.append((start, len(cols)))
    gaps = sorted([(runs[i + 1][0] - runs[i][1], runs[i][1], runs[i + 1][0]) for i in range(len(runs) - 1)], reverse=True)[:4]
    cuts = sorted((a + b) // 2 for _, a, b in gaps)
    bounds = [0] + cuts + [sheet.shape[1]]
    groups = [[b for b in order if bounds[i] <= (b[0] + b[2]) / 2 < bounds[i + 1]] for i in range(5)]
    names = ["jelly_0", "jelly_1", "urchin", "air_bubble", "bubble_stream"]
    out = ART / "objects"
    jelly = []
    for name, group in zip(names, groups):
        piece, box = union(sheet, group)
        kind = "jelly" if name.startswith("jelly") else name
        s = SIZES[kind] / piece.shape[0]
        im = Image.fromarray(np.clip(piece, 0, 255).astype(np.uint8))
        im = im.resize((max(1, round(im.width * s)), SIZES[kind]), Image.LANCZOS)
        if kind == "jelly":
            jelly.append((name, im))
            continue
        im.save(out / f"{name}.png", optimize=True)
        print(name, im.size)
    w = max(im.width for _, im in jelly)
    for name, im in jelly:   # both jellyfish frames on one canvas, centred
        canvas = Image.new("RGBA", (w, SIZES["jelly"]), (0, 0, 0, 0))
        canvas.alpha_composite(im, ((w - im.width) // 2, 0))
        canvas.save(out / f"{name}.png", optimize=True)
        print(name, canvas.size)


if __name__ == "__main__":
    main()
