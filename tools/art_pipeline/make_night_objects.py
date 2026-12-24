"""World 6's small night objects, cut from the owners' ChatGPT sheet (real transparency, 4 items in a row):
firefly glow on / glow off (a blinking pair) and the paper lantern on its post, unlit / lit (the night
checkpoint, in place of the paw flag). Each item = one shape after joining its nearby parts (antennae,
the soft halo), trimmed, then scaled: the lantern as tall as the paw flag's picture (so the checkpoint's
sprite scale and placement stay the same), the firefly small.

Writes assets/art/objects/firefly_on.png, firefly_off.png, lantern_off.png, lantern_on.png
Run:  python tools/art_pipeline/make_night_objects.py
"""
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / "assets" / "raw_assets_idea" / "Chibi Fireflies and Lanterns Sprite Sheet.png"
OUT = ROOT / "assets" / "art" / "objects"
NAMES = ["firefly_on", "firefly_off", "lantern_off", "lantern_on"]
FLAG = OUT / "flag_off.png"      # the lantern gets the paw flag's height
FIREFLY_WIDTH = 90               # px in the picture (the game draws it at about a third of that)


def main():
    img = Image.open(SRC).convert("RGBA")
    rgba = np.asarray(img)
    a = rgba[..., 3] > 12
    joined = ndimage.binary_dilation(a, iterations=14)   # antennae, halo and body become one shape
    labels, n = ndimage.label(joined)
    sizes = ndimage.sum(joined, labels, range(1, n + 1))
    keep = sorted(range(n), key=lambda k: -sizes[k])[:len(NAMES)]
    boxes = ndimage.find_objects(labels)
    keep.sort(key=lambda k: boxes[k][1].start)
    pieces = []
    for k in keep:
        out = rgba.copy()
        out[labels != k + 1, 3] = 0
        piece = Image.fromarray(out)
        pieces.append(piece.crop(piece.getbbox()))
    flag_h = Image.open(FLAG).height
    scaled = {}
    for name, piece in zip(NAMES, pieces):
        if name.startswith("lantern"):
            s = flag_h / pieces[2].height     # both lanterns the same scale (the unlit one sets it)
        else:
            s = FIREFLY_WIDTH / pieces[1].width
        scaled[name] = piece.resize((round(piece.width * s), round(piece.height * s)), Image.LANCZOS)
    # the two lanterns on one canvas, lined up on the solid drawing (not the soft halo), so swapping
    # unlit -> lit doesn't move the post
    def solid_box(im):
        return Image.fromarray(((np.asarray(im)[..., 3] > 200) * 255).astype(np.uint8)).getbbox()
    off, on = scaled["lantern_off"], scaled["lantern_on"]
    bo, bn = solid_box(off), solid_box(on)
    left = max(bo[0], bn[0])
    w = max(off.width - bo[0], on.width - bn[0]) + left
    h = max(off.height, on.height)
    for name, im, b in [("lantern_off", off, bo), ("lantern_on", on, bn)]:
        canvas = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        canvas.alpha_composite(im, (left - b[0], h - im.height - (h - im.height)))
        scaled[name] = canvas
    for name, im in scaled.items():
        im.save(OUT / f"{name}.png", optimize=True)
        print(name, im.size)


if __name__ == "__main__":
    main()
