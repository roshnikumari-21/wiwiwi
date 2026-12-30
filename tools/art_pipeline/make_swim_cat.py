"""World 9's swimming cat, from the owners' sheet "Kawaii Space Kittens in Three Poses" (29 Dec 2026, real
transparency; the kitten in a round bubble helmet): two swim strokes and a float. Each pose = its body plus
the little bubbles nearest it, on the cat frames' own canvas (354 x 274, like cat_I0.png), lined up on the
body's middle, sized like the walking cat (about 300 px long, helmet to tail).
Writes assets/art/characters/cat/cat_W0.png, cat_W1.png (strokes), cat_W2.png (float)  (cat_S0-S2 are her SLEEPY poses: never write those)
Then: godot --headless --path . --script res://tools/add_swim_frames.gd  (adds "swim" / "float" to cat_frames.tres)
Run:  python tools/art_pipeline/make_swim_cat.py
"""
import numpy as np
from PIL import Image

from make_sand import union
from pipeline import ART, RAW, find_sprites

CANVAS = (354, 274)
LENGTH = 300   # px, the swimming cat from helmet to tail


def main():
    sheet = np.asarray(Image.open(RAW / "Kawaii Space Kittens in Three Poses.png").convert("RGBA")).astype(np.float32)
    found = find_sprites(sheet, min_area=40)
    bodies = sorted(sorted(found, key=lambda b: -(b[2] - b[0]) * (b[3] - b[1]))[:3], key=lambda b: b[0])
    groups = [[b] for b in bodies]
    for b in found:
        if b in bodies:
            continue
        cx = (b[0] + b[2]) / 2
        groups[min(range(3), key=lambda i: abs(cx - (bodies[i][0] + bodies[i][2]) / 2))].append(b)
    s = LENGTH / (bodies[0][2] - bodies[0][0])
    out = ART / "characters" / "cat"
    for i, (body, group) in enumerate(zip(bodies, groups)):
        piece, box = union(sheet, group)
        si = min(s, CANVAS[1] * 0.96 / piece.shape[0])   # (the float, with its bubbles, kept inside the canvas)
        im = Image.fromarray(np.clip(piece, 0, 255).astype(np.uint8))
        im = im.resize((round(im.width * si), round(im.height * si)), Image.LANCZOS)
        cx = ((body[0] + body[2]) / 2 - box[0]) * si
        cy = ((body[1] + body[3]) / 2 - box[1]) * si
        canvas = Image.new("RGBA", CANVAS, (0, 0, 0, 0))
        # the body's middle at the canvas's middle, a little lower (her feet line is the canvas bottom)
        y = min(max(round(CANVAS[1] * 0.58 - cy), 0), CANVAS[1] - im.height)
        canvas.alpha_composite(im, (round(CANVAS[0] / 2 - cx), y))
        canvas.save(out / f"cat_W{i}.png", optimize=True)
        print(f"cat_W{i}", im.size)


if __name__ == "__main__":
    main()
