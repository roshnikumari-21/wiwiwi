"""World 10's crushers are GRANDFATHER CLOCKS, from "Kawaii Magical Library Icon Collection": asleep while
they hang on their chain, angry when they're about to thump down. Its plinth is 156 px wide.
Writes assets/art/objects/crusher_clock_wait.png, crusher_clock_angry.png   Run: python tools/art_pipeline/make_clock.py
"""
from PIL import Image

from make_manor import clean
from make_night_ground import rgba
from pipeline import ART, cut, find_sprites, to_image

PLINTH_PX, PLINTH = 238, 156


def main():
    sheet = clean(rgba("Kawaii Magical Library Icon Collection.png"))
    boxes = find_sprites(sheet, min_area=4000)
    for name, cx, cy in (("wait", 1270, 235), ("angry", 280, 740)):
        box = min(boxes, key=lambda b: abs((b[0] + b[2]) / 2 - cx) + abs((b[1] + b[3]) / 2 - cy))
        p = to_image(cut(sheet, box))
        p = p.resize((round(p.width * PLINTH / PLINTH_PX), 316), Image.LANCZOS)
        p.save(ART / "objects" / f"crusher_clock_{name}.png", optimize=True)
        print(name, p.size)


if __name__ == "__main__":
    main()
