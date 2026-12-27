"""The throwable YARN BALL (owners, 27 Dec 2026) and its touch button, made from art the game already has
(no new pictures): the Golden Yarn recoloured pink (so it never looks like the collectible yarn), small;
and the throw button = the paw jump button with the paw covered by the bubble's own colour and a pink
yarn ball on top.
Writes assets/art/objects/yarn_ball.png and assets/art/ui/touch/btn_throw.png, btn_throw_pressed.png
Run:  python tools/art_pipeline/make_yarn_ball.py
"""
import numpy as np
from PIL import Image, ImageDraw

from pipeline import ART

BALL = 56          # px: the thrown ball / the pickup
HUE_SHIFT = 0.83   # golden -> pink


def pink(img: Image.Image) -> Image.Image:
    a = np.asarray(img.convert("RGBA")).astype(np.float32) / 255.0
    rgb, alpha = a[..., :3], a[..., 3:]
    hsv = np.asarray(Image.fromarray((rgb * 255).astype(np.uint8)).convert("HSV")).astype(np.float32) / 255.0
    hsv[..., 0] = (hsv[..., 0] + HUE_SHIFT) % 1.0
    out = np.asarray(Image.fromarray((hsv * 255).astype(np.uint8), "HSV").convert("RGB")).astype(np.float32) / 255.0
    return Image.fromarray((np.concatenate([out, alpha], axis=2) * 255).astype(np.uint8))


def main():
    yarn = pink(Image.open(ART / "objects" / "yarn.png"))
    yarn = yarn.crop(yarn.getbbox())
    ball = yarn.resize((BALL, round(yarn.height * BALL / yarn.width)), Image.LANCZOS)
    ball.save(ART / "objects" / "yarn_ball.png", optimize=True)
    print("yarn_ball", ball.size)
    for src, out in [("btn_jump.png", "btn_throw.png"), ("btn_jump_pressed.png", "btn_throw_pressed.png")]:
        btn = Image.open(ART / "ui" / "touch" / src).convert("RGBA")
        w, h = btn.size
        cx, cy = w // 2, int(h * 0.46)
        fill = btn.getpixel((cx, int(h * 0.12)))   # the bubble's colour just inside its top
        d = ImageDraw.Draw(btn)
        r = int(w * 0.31)
        d.ellipse((cx - r, cy - r, cx + r, cy + r), fill=fill)
        big = yarn.resize((int(w * 0.5), int(yarn.height * w * 0.5 / yarn.width)), Image.LANCZOS)
        btn.alpha_composite(big, (cx - big.width // 2, cy - big.height // 2))
        btn.save(ART / "ui" / "touch" / out, optimize=True)
        print(out, btn.size)


if __name__ == "__main__":
    main()
