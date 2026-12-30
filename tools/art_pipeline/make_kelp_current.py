"""World 9's Kelp Forest (9-6): the TALL KELP (cut large from the owners' "Pastel Seaside Decoration
Collection") and the WATER CURRENT's strip (drawn here: soft streaks and little bubbles, tiles both ways,
flows to the right). Run: python tools/art_pipeline/make_kelp_current.py"""
import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets" / "art" / "objects"

im = Image.open(ROOT / "assets/raw_assets_idea/Pastel Seaside Decoration Collection.png").convert("RGBA")
kelp = im.crop((900, 150, 1160, 560))
a = np.array(kelp)
a[a[..., 3] < 90] = 0                                  # (faint coloured specks round the cut-out)
from scipy import ndimage
lab, n = ndimage.label(a[..., 3] > 0)
sizes = ndimage.sum(a[..., 3] > 0, lab, range(1, n + 1))
a[lab != 1 + int(np.argmax(sizes))] = 0
kelp = Image.fromarray(a)
kelp = kelp.crop(kelp.getbbox())
kelp.save(OUT / "kelp_tall.png", optimize=True)

W, H, S = 512, 160, 2
strip = Image.new("RGBA", (W * S, H * S), (255, 255, 255, 0))
d = ImageDraw.Draw(strip)
def streak(x0, y, length, amp, w, alpha):
    for i in range(length):                            # thin at its tail, thick at its head: it reads as moving
        k = i / length
        r = max(w * math.sin(min(k * 1.15, 1.0) * math.pi * 0.5) * (1 if k < 0.94 else (1 - k) / 0.06), 0.4)
        yy = y + math.sin((x0 + i) * 2 * math.pi / W) * amp
        for ox in (0, -W):
            X = (x0 + i + ox) * S
            d.ellipse((X - r * S, (yy - r) * S, X + r * S, (yy + r) * S), fill=(255, 255, 255, int(alpha * k)))
for args in ((20, 26, 230, 6, 5.0, 240), (300, 58, 190, 5, 4.0, 215), (110, 92, 250, 6, 5.2, 240), (400, 124, 170, 5, 4.0, 215), (0, 142, 130, 4, 3.4, 200)):
    streak(*args)
for x, y, r in ((270, 34, 6), (60, 70, 5), (385, 90, 7), (200, 122, 5), (470, 24, 4)):
    d.ellipse(((x - r) * S, (y - r) * S, (x + r) * S, (y + r) * S), outline=(255, 255, 255, 230), width=2 * S)
strip.filter(ImageFilter.GaussianBlur(0.8)).resize((W, H), Image.LANCZOS).save(OUT / "current.png", optimize=True)
print(kelp.size)
