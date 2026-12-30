"""World 10's wobbly stack of books (the falling platforms' look there, owners' plan §14.15), from "Kawaii
Magical Library Icon Collection" (30 Dec 2026), its last picture. 280 px wide.
Writes assets/art/objects/book_stack.png
Run: python tools/art_pipeline/make_books.py
"""
from PIL import Image

from make_manor import clean
from make_night_ground import rgba
from pipeline import ART, cut, find_sprites, to_image

WIDTH = 280


def main():
    sheet = clean(rgba("Kawaii Magical Library Icon Collection.png"))
    low = sorted([b for b in find_sprites(sheet, min_area=4000) if b[3] > sheet.shape[0] / 2], key=lambda b: b[0])
    p = to_image(cut(sheet, low[-1]))
    p = p.resize((WIDTH, round(p.height * WIDTH / p.width)), Image.LANCZOS)
    p.save(ART / "objects" / "book_stack.png", optimize=True)
    print("book_stack", p.size)


if __name__ == "__main__":
    main()
