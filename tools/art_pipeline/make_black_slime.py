"""World 10's black slimes (owners, 31 Dec 2026: "make the slime black in this world"): our slime's own
pictures repainted, the body soft black-violet with its shine kept, a lilac rim so it stands out on the
dark walls, and glowing yellow eyes (dark ones would vanish).
Writes assets/art/enemies/slime/black_idle.png, black_move_0.png, black_move_1.png, black_squash.png
Run: python tools/art_pipeline/make_black_slime.py
"""
import numpy as np
from PIL import Image
from scipy import ndimage

from pipeline import ART

SRC = {"idle": "slime_idle", "move_0": "slime_move_0", "move_1": "slime_move_1", "squash": "slime_squash"}
BODY_DARK, BODY_LIGHT = np.array([13, 11, 17.0]), np.array([50, 45, 62.0])
RIM = np.array([150, 122, 196.0])
EYES = np.array([255, 224, 96.0])


def main():
    d = ART / "enemies" / "slime"
    for out, src in SRC.items():
        a = np.asarray(Image.open(d / f"{src}.png").convert("RGBA")).astype(float)
        rgb, al = a[..., :3], a[..., 3]
        r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
        lum = rgb @ [0.3, 0.59, 0.11]
        solid = al > 100
        # how "ink" (dark brown line) and how "green" each pixel is
        ink = np.clip((125 - g) / 60, 0, 1) * np.clip((150 - r) / 40 + 0.3, 0, 1)
        green = np.clip((g - np.maximum(b * 1.25, r * 0.86)) / 30, 0, 1) * (g > 100)
        t = np.clip((lum - 120) / 110, 0, 1)[..., None]
        body = BODY_DARK * (1 - t) + BODY_LIGHT * t
        res = rgb * (1 - green[..., None]) + body * green[..., None]
        # white shine: a little softer on black
        shine = (np.minimum(np.minimum(r, g), b) > 175) & solid
        # ink that touches the outside = the outline; ink islands inside = the face
        lab, n = ndimage.label((ink > 0.4) & solid)
        edge = ndimage.binary_dilation(~solid, iterations=3)
        rim_ids = set(np.unique(lab[edge])) - {0}
        rim_mask = np.isin(lab, list(rim_ids))
        near = ndimage.binary_dilation(~solid, iterations=16) & solid   # lighter bits of the brown outline too
        rim_mask |= near & (r > g * 1.18) & (b < r * 0.62)
        face_mask = (lab > 0) & ~rim_mask
        for mask, colour in ((rim_mask, RIM), (face_mask, EYES)):
            m = ndimage.gaussian_filter(ndimage.binary_dilation(mask, iterations=1).astype(float), 0.8)[..., None]
            res = res * (1 - m) + colour * m
        res[shine & ~face_mask] = rgb[shine & ~face_mask] * 0.9
        im = np.dstack([np.clip(res, 0, 255), al]).astype(np.uint8)
        Image.fromarray(im).save(d / f"black_{out}.png", optimize=True)


if __name__ == "__main__":
    main()
