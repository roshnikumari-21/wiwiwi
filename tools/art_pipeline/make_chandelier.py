"""World 10's swinging chandelier, from "Kawaii Magical Library Icon Collection" (30 Dec 2026, real
transparency), its first picture: a round wooden deck to stand on, candles under it, a ring on top.
The deck comes out 230 px wide (scenes/objects/chandelier.gd: DECK).
Writes assets/art/objects/chandelier.png
Run: python tools/art_pipeline/make_chandelier.py
"""
from PIL import Image

from make_manor import clean
from make_night_ground import rgba
from pipeline import ART, cut, find_sprites, to_image

DECK_PX = 408   # the deck's width in the raw picture
DECK = 230


def main():
    sheet = clean(rgba("Kawaii Magical Library Icon Collection.png"))
    box = min(find_sprites(sheet, min_area=4000), key=lambda b: b[0] + b[1])
    p = to_image(cut(sheet, box))
    s = DECK / DECK_PX
    p = p.resize((round(p.width * s), round(p.height * s)), Image.LANCZOS)
    p.save(ART / "objects" / "chandelier.png", optimize=True)
    print("chandelier", p.size, "scale %.3f" % s)


if __name__ == "__main__":
    main()
