"""World 7's CRUMBLING BASALT: the crumbling tile with a volcano look, made from the basalt ledge already
cut by make_volcano.py (assets/art/tiles/volcano/thin_*.png) so it matches — but ASHY (greyer, paler) so it
never looks like the safe ledges: whole (hairline cracks), cracked (bold cracks glowing orange, embers
trickling), and 4 chunks. Same steps as make_crumble_sand.py.
Writes assets/art/objects/crumble_basalt_whole.png, crumble_basalt_cracked.png, crumble_basalt_chunk_0..3.png
Run:  python tools/art_pipeline/make_crumble_volcano.py
"""
import random
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
TILES = ROOT / "assets" / "art" / "tiles" / "volcano"
OUT = ROOT / "assets" / "art" / "objects"
W = 306
CUTS = [0, 78, 160, 232, W]
SURFACE = 15   # the basalt ledge's walkable top (make_volcano.py: thin surface 14-16)


def body() -> Image.Image:
    left = Image.open(TILES / "thin_left.png").convert("RGBA")
    mid = Image.open(TILES / "thin_mid.png").convert("RGBA")
    right = Image.open(TILES / "thin_right.png").convert("RGBA")
    h = max(left.height, mid.height, right.height)
    mid = mid.resize((W - left.width - right.width, mid.height), Image.LANCZOS)
    out = Image.new("RGBA", (W, h))
    out.alpha_composite(left, (0, 0))
    out.alpha_composite(mid, (left.width, 0))
    out.alpha_composite(right, (W - right.width, 0))
    r, g, b, a = out.split()
    rgb = Image.merge("RGB", (r, g, b))
    grey = rgb.convert("L")
    ash = Image.blend(rgb, Image.merge("RGB", (grey, grey, grey)), 0.55)   # ashy grey: dried-out, crumbly
    ash = Image.eval(ash, lambda v: min(255, int(v * 0.85 + 50)))
    ash.putalpha(a)
    return ash


def cracks(img: Image.Image, bold: bool, seed: int) -> Image.Image:
    rnd = random.Random(seed)
    d = ImageDraw.Draw(img)
    h = img.height
    for sx in ([78, 160, 232] if bold else [110, 205]):
        x, y = sx + rnd.randint(-5, 5), SURFACE + 8
        pts = [(x, y)]
        while y < h - 10:
            x += rnd.randint(-6, 6)
            y += rnd.randint(5, 8)
            pts.append((x, y))
        if bold:   # glowing cracks: it's about to give way
            d.line(pts, fill=(60, 20, 20, 255), width=4)
            d.line(pts, fill=(255, 150, 40, 255), width=2)
        else:
            d.line(pts, fill=(70, 50, 55, 230), width=2)
    if bold:   # embers trickling from the cracks
        for sx in [78, 160, 232]:
            for k in range(3):
                ex = sx + rnd.randint(-4, 4)
                d.ellipse((ex - 2, h - 5 - k * 3, ex + 2, h - 1 - k * 3), fill=(255, 170, 60, 220))
    return img


def main():
    whole = cracks(body(), False, 3)
    whole.save(OUT / "crumble_basalt_whole.png")
    cracked = cracks(body(), True, 5)
    cracked.save(OUT / "crumble_basalt_cracked.png")
    at = []
    for i in range(4):
        piece = cracked.crop((CUTS[i], 0, CUTS[i + 1], cracked.height))
        box = piece.getbbox()
        piece.crop(box).save(OUT / f"crumble_basalt_chunk_{i}.png")
        at.append((CUTS[i] + box[0], box[1]))
    print("size", whole.size, "SURFACE", SURFACE, "CHUNK_AT", at)


if __name__ == "__main__":
    main()
