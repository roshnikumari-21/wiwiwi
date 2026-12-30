"""World 10's haunted book, from "Kawaii Monster Sticker Grid" (30 Dec 2026, real transparency), its bottom
row: asleep, rattling (pages flapping), flying on its page wings. All on one canvas, centred, the sleeping
one 104 px tall. Writes assets/art/enemies/book/book_<sleep|rattle|fly>.png
Run: python tools/art_pipeline/make_book.py
"""
from PIL import Image

from make_manor import clean
from make_night_ground import rgba
from pipeline import ART, cut, find_sprites, to_image

HEIGHT = 104


def main():
    sheet = clean(rgba("Kawaii Monster Sticker Grid.png"))
    third = sheet.shape[0] / 3
    row = sorted([b for b in find_sprites(sheet, min_area=4000) if (b[1] + b[3]) / 2 > 2 * third], key=lambda b: b[0])
    assert len(row) == 3, row
    s = HEIGHT / (row[0][3] - row[0][1])
    poses = [to_image(cut(sheet, b)) for b in row]
    poses = [p.resize((round(p.width * s), round(p.height * s)), Image.LANCZOS) for p in poses]
    w, h = max(p.width for p in poses) + 4, max(p.height for p in poses) + 4
    out = ART / "enemies" / "book"
    out.mkdir(parents=True, exist_ok=True)
    for name, p in zip(("sleep", "rattle", "fly"), poses):
        img = Image.new("RGBA", (w, h))
        img.alpha_composite(p, ((w - p.width) // 2, h - p.height - 2))
        img.save(out / f"book_{name}.png", optimize=True)
        print(name, p.size, "on", img.size)


if __name__ == "__main__":
    main()
