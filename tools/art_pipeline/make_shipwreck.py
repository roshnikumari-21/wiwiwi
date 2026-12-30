"""World 9's Shipwreck (9-7): the sunken ship, the falling anchor, the giant clam (shut / open), the
driftwood raft and the pearl (dull / glowing), cut from the owners' two pictures (30 Dec 2026).
Run: python tools/art_pipeline/make_shipwreck.py"""
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

ROOT = Path(__file__).resolve().parents[2]
RAW = ROOT / "assets/raw_assets_idea"
OUT = ROOT / "assets/art/objects"


def clean(im):   # drop the nearly invisible specks round the cut-outs
    a = np.array(im.convert("RGBA"))
    a[a[..., 3] < 12] = 0
    return Image.fromarray(a)


def save(im, name, scale):
    im = im.resize((round(im.width * scale), round(im.height * scale)), Image.LANCZOS)
    im.save(OUT / f"{name}.png", optimize=True)
    print(name, im.size)


ship = np.array(clean(Image.open(RAW / "Cute Pastel Shipwreck Sticker.png")))
lab, n = ndimage.label(ship[..., 3] > 40)
big = 1 + int(np.argmax(ndimage.sum(ship[..., 3] > 40, lab, range(1, n + 1))))
ship[~ndimage.binary_dilation(lab == big, iterations=2)] = 0
ship = Image.fromarray(ship)
save(ship.crop(ship.getbbox()), "shipwreck", 0.8)

sheet = clean(Image.open(RAW / "Pastel Ocean Treasure Icon Collection.png"))
# (each box's bottom is the item's own bottom row; the glowing pearl keeps its stand in the dull one's place)
save(sheet.crop((18, 150, 340, 563)), "sea_anchor", 0.55)
save(sheet.crop((370, 149, 734, 541)), "clam_shut", 0.8)
save(sheet.crop((763, 248, 1160, 541)), "clam_open", 0.8)
save(sheet.crop((1178, 318, 1608, 527)), "driftwood", 0.62)
save(sheet.crop((1620, 240, 1856, 527)), "pearl_off", 0.55)
save(sheet.crop((1898, 240, 2134, 527)), "pearl_on", 0.55)
