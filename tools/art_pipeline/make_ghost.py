"""World 10's shy ghost, from "Chibi Ghost Sticker Collection" (30 Dec 2026, real transparency): floating x2,
hiding its face, giggling (facing left). Only the ghosts, without the little motion marks round them; all on
one canvas, 150 px wide. (The last two, waving and in a party hat, are for the ending.)
Writes assets/art/enemies/ghost/ghost_<float_0|float_1|hide|giggle>.png
and the GIANT ghost of the chase, the same drawings at their full size: big_<run|hide|wave>.png
Run: python tools/art_pipeline/make_ghost.py
"""
from PIL import Image

from make_manor import clean
from make_night_ground import rgba
from pipeline import ART, cut, find_sprites, to_image

WIDTH = 150
NAMES = ["float_0", "float_1", "hide", "giggle"]


def main():
    sheet = clean(rgba("Chibi Ghost Sticker Collection.png"))
    half = sheet.shape[0] / 2
    big = [b for b in find_sprites(sheet, min_area=40) if (b[2] - b[0]) * (b[3] - b[1]) > 50000]
    assert len(big) == 6
    big.sort(key=lambda b: ((b[1] + b[3]) / 2 > half, b[0]))
    s = WIDTH / (big[0][2] - big[0][0])
    poses = [to_image(cut(sheet, b)) for b in big[:4]]
    poses = [p.resize((round(p.width * s), round(p.height * s)), Image.LANCZOS) for p in poses]
    w, h = max(p.width for p in poses) + 4, max(p.height for p in poses) + 4
    out = ART / "enemies" / "ghost"
    out.mkdir(parents=True, exist_ok=True)
    for name, p in zip(NAMES, poses):   # lined up on their tails (right) and bottoms
        img = Image.new("RGBA", (w, h))
        img.alpha_composite(p, (w - p.width - 2, h - p.height - 2))
        img.save(out / f"ghost_{name}.png", optimize=True)
        print(name, p.size, "on", img.size)
    full = [to_image(cut(sheet, big[i])) for i in (0, 2, 4)]
    w, h = max(p.width for p in full) + 4, max(p.height for p in full) + 4
    for name, p in zip(["run", "hide", "wave"], full):
        img = Image.new("RGBA", (w, h))
        img.alpha_composite(p, (w - p.width - 2, h - p.height - 2))
        img.save(out / f"big_{name}.png", optimize=True)
        print("big", name, p.size, "on", img.size)


if __name__ == "__main__":
    main()
