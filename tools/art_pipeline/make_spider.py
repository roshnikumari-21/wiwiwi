"""World 10's fluffy spider, from "Kawaii Monster Sticker Grid" (30 Dec 2026, real transparency), its
middle row: asleep, awake, bonked. All on one canvas, centred, the awake one 150 px wide.
Writes assets/art/enemies/spider/spider_<sleep|awake|bonk>.png
Run: python tools/art_pipeline/make_spider.py
"""
from PIL import Image

from make_manor import clean
from make_night_ground import rgba
from pipeline import ART, cut, find_sprites, to_image

WIDTH = 150


def main():
    sheet = clean(rgba("Kawaii Monster Sticker Grid.png"))
    third = sheet.shape[0] / 3
    row = sorted([b for b in find_sprites(sheet, min_area=4000) if third < (b[1] + b[3]) / 2 < 2 * third - 20], key=lambda b: b[0])
    assert len(row) == 3, row
    s = WIDTH / (row[1][2] - row[1][0])
    poses = [to_image(cut(sheet, b)) for b in row]
    poses = [p.resize((round(p.width * s), round(p.height * s)), Image.LANCZOS) for p in poses]
    w, h = max(p.width for p in poses) + 4, max(p.height for p in poses) + 4
    out = ART / "enemies" / "spider"
    out.mkdir(parents=True, exist_ok=True)
    for name, p in zip(("sleep", "awake", "bonk"), poses):
        img = Image.new("RGBA", (w, h))
        img.alpha_composite(p, ((w - p.width) // 2, (h - p.height) // 2))
        img.save(out / f"spider_{name}.png", optimize=True)
        print(name, p.size, "on", img.size)


if __name__ == "__main__":
    main()
