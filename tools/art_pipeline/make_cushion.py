"""World 10's bouncy cushion (instead of the mushroom; owners, 30 Dec 2026), from "Plush Cushion Rest and
Press States" (made in the owners' ChatGPT project): at rest and squashed, on the same stool. Both at one
scale on a canvas as high as the mushroom's (294 px), stool on the bottom line, so mushroom.gd can use either.
Writes assets/art/objects/cushion.png, cushion_squash.png
Run: python tools/art_pipeline/make_cushion.py
"""
from PIL import Image

from make_manor import clean
from make_night_ground import rgba
from pipeline import ART, cut, find_sprites, to_image

HEIGHT, WIDTH = 294, 430


def main():
    sheet = clean(rgba("Plush Cushion Rest and Press States.png"))
    boxes = sorted(sorted(find_sprites(sheet, min_area=4000), key=lambda b: -(b[2] - b[0]) * (b[3] - b[1]))[:2], key=lambda b: b[0])
    pictures = [to_image(cut(sheet, b)) for b in boxes]
    s = HEIGHT / pictures[0].height
    for name, p in zip(("cushion", "cushion_squash"), pictures):
        p = p.resize((round(p.width * s), round(p.height * s)), Image.LANCZOS)
        out = Image.new("RGBA", (WIDTH, HEIGHT))
        assert p.width <= WIDTH, p.size
        out.paste(p, ((WIDTH - p.width) // 2, HEIGHT - p.height))
        out.save(ART / "objects" / f"{name}.png", optimize=True)
        print(name, p.size)


if __name__ == "__main__":
    main()
