"""World 10's magic mirror, from "Kawaii Magical Library Icon Collection" (30 Dec 2026, real transparency),
its second picture, in four colours (a pair shares one): gold with a purple swirl as drawn, then the hues
turned: green / pink, blue / green, rose / blue. The dark outline stays. 230 px tall.
Writes assets/art/objects/mirror_<0..3>.png
Run: python tools/art_pipeline/make_mirror.py
"""
import numpy as np
from matplotlib.colors import hsv_to_rgb, rgb_to_hsv
from PIL import Image

from make_manor import clean
from make_night_ground import rgba
from pipeline import ART, cut, find_sprites, to_image

HEIGHT = 230
TURNS = [0.0, 0.27, 0.46, 0.83]


def main():
    sheet = clean(rgba("Kawaii Magical Library Icon Collection.png"))
    top = sorted([b for b in find_sprites(sheet, min_area=4000) if b[3] < sheet.shape[0] / 2], key=lambda b: b[0])
    p = to_image(cut(sheet, top[1]))
    p = p.resize((round(p.width * HEIGHT / p.height), HEIGHT), Image.LANCZOS)
    a = np.asarray(p).astype(np.float32) / 255
    for i, turn in enumerate(TURNS):
        hsv = rgb_to_hsv(a[..., :3])
        keep = np.clip((hsv[..., 2] - 0.3) / 0.15, 0, 1)[..., None]   # the outline is dark
        hsv[..., 0] = (hsv[..., 0] + turn) % 1.0
        if turn:   # (the gold's strong colour turns neon in green and blue: softer)
            hsv[..., 1] *= 0.66
            hsv[..., 2] *= 0.93
        rgb = a[..., :3] * (1 - keep) + hsv_to_rgb(hsv) * keep
        out = np.dstack([rgb, a[..., 3]])
        Image.fromarray((out * 255).round().astype(np.uint8)).save(ART / "objects" / f"mirror_{i}.png", optimize=True)
    print("mirror", p.size, "x", len(TURNS))


if __name__ == "__main__":
    main()
