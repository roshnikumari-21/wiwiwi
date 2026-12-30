"""The TIRED swimming cat (owners, 30 Dec 2026): World 9's swimming pictures (cat_W0-W2) wearing the sleepy
face of cat_S0, exactly like the tired walk (make_tired_walk.py): eyes and mouth painted out, the sleepy
eyes and little frown put in their place, and a small sweat drop beside her cheek.
Writes assets/art/characters/cat/cat_X0.png, cat_X1.png (strokes), cat_X2.png (float)
Run: python tools/art_pipeline/make_tired_swim.py, then tools/add_swim_frames.gd
"""
import cv2
import numpy as np
from PIL import Image, ImageDraw

from make_tired_walk import CAT, S_FAR_EYE, S_FROWN, S_NEAR_EYE, lum, place, sleepy_feature

# in each picture: middle of the near eye, the far eye, the mouth (measured)
FACES = {0: ((243, 150), (289, 141), (277, 170)), 1: ((241, 139), (286, 132), (273, 158)), 2: ((227, 136), (270, 129), (257, 146))}


def main():
    s = np.array(Image.open(CAT / "cat_S0.png").convert("RGBA"))
    near, far, frown = (sleepy_feature(s, f) for f in (S_NEAR_EYE, S_FAR_EYE, S_FROWN))
    for i, (ne, fe, mo) in FACES.items():
        a = np.array(Image.open(CAT / f"cat_W{i}.png").convert("RGBA"))
        yy, xx = np.mgrid[:a.shape[0], :a.shape[1]]
        ell = lambda c, rx, ry: ((xx - c[0]) / rx) ** 2 + ((yy - c[1]) / ry) ** 2 <= 1
        erase = ell(ne, 15, 17) | ell(fe, 8.5, 14.5) | ell(mo, 17, 18 if i < 2 else 9)
        erase &= ~((xx >= fe[0] + 6) & (yy < mo[1] + 2))      # (the cheek's outline beside the far eye stays as drawn)
        rgb = cv2.inpaint(np.ascontiguousarray(a[..., :3]), erase.astype(np.uint8) * 255, 5, cv2.INPAINT_TELEA)
        out = a.copy()
        out[..., :3] = rgb
        place(out, *near, (ne[0], ne[1] + 2))
        place(out, *far, (fe[0] - 5, fe[1] + 2))
        place(out, *frown, (mo[0], mo[1] - (6 if i < 2 else 0)))
        big = Image.new("RGBA", (80, 104), (0, 0, 0, 0))      # a sweat drop by her forehead, drawn 4x
        d = ImageDraw.Draw(big)
        d.polygon([(40, 8), (18, 56), (62, 56)], fill=(70, 120, 200, 255))
        d.ellipse((14, 40, 66, 94), fill=(70, 120, 200, 255))
        d.polygon([(40, 22), (25, 58), (55, 58)], fill=(150, 215, 255, 255))
        d.ellipse((22, 47, 58, 86), fill=(150, 215, 255, 255))
        d.ellipse((29, 58, 40, 72), fill=(255, 255, 255, 255))
        im = Image.fromarray(out)
        im.alpha_composite(big.resize((16, 21), Image.LANCZOS), (ne[0] - 32, ne[1] - 38))
        im.save(CAT / f"cat_X{i}.png", optimize=True)


if __name__ == "__main__":
    main()
