"""Achievement icons for Google Play Games (512 x 512 PNG), made from the game's own art so they match it
and cost nothing: round golden medallions like World 1's icons, each world's map picture inside, softly blurred, with
  - "finish World N":     the kitten waving (cat_A13), big, in front of the world;
  - "all 30 stars in N":  three stars (the level-complete stars), the middle one bigger, the kitten small.

Writes store_assets/achievements/w<N>_finish.png and w<N>_stars.png (Worlds 2-5; add a world to WORLDS).
Run:  python tools/art_pipeline/make_achievement_icons.py
"""
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "store_assets" / "achievements"
MAPS = ROOT / "assets" / "art" / "backgrounds" / "map"
CAT = ROOT / "assets" / "art" / "characters" / "cat" / "cat_A13.png"
STAR = ROOT / "assets" / "art" / "ui" / "menu" / "level_star_full.png"
SIZE = 512
WORLDS = [2, 3, 4, 5]
BROWN = (92, 51, 26, 255)
CREAM = (255, 248, 226, 255)


def background(world: int) -> Image.Image:
    """A square from the middle of the world's map, gently blurred so the front stands out."""
    pic = Image.open(MAPS / f"map_w{world}.png").convert("RGBA")
    side = min(pic.width, pic.height)
    left = (pic.width - side) // 2
    square = pic.crop((left, 0, left + side, side)).resize((SIZE, SIZE), Image.LANCZOS)
    square = square.filter(ImageFilter.GaussianBlur(2.5))
    # a soft light glow in the middle, a little darker at the edges
    glow = Image.new("L", (SIZE, SIZE), 0)
    ImageDraw.Draw(glow).ellipse((60, 60, SIZE - 60, SIZE - 60), fill=120)
    glow = glow.filter(ImageFilter.GaussianBlur(70))
    square = Image.composite(Image.new("RGBA", (SIZE, SIZE), (255, 250, 230, 255)), square, glow)
    edge = Image.new("L", (SIZE, SIZE), 0)
    ImageDraw.Draw(edge).rectangle((0, 0, SIZE, SIZE), outline=110, width=60)
    edge = edge.filter(ImageFilter.GaussianBlur(40))
    return Image.composite(Image.new("RGBA", (SIZE, SIZE), (40, 25, 15, 255)), square, edge)


def frame(img: Image.Image) -> Image.Image:
    """A round golden medallion like World 1's icons: the picture inside a circle with a gold rim
    (light top, deeper bottom, a thin brown edge); outside the circle is see-through."""
    inner = 214
    c = SIZE // 2
    mask = Image.new("L", (SIZE, SIZE), 0)
    ImageDraw.Draw(mask).ellipse((c - inner, c - inner, c + inner, c + inner), fill=255)
    out = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    # gold rim: a vertical gradient disc behind the picture
    rim = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    grad = Image.new("RGBA", (SIZE, SIZE))
    gd = ImageDraw.Draw(grad)
    for y in range(SIZE):
        t = y / SIZE
        gd.line((0, y, SIZE, y), fill=(int(255 - 40 * t), int(222 - 70 * t), int(120 - 80 * t), 255))
    disc = Image.new("L", (SIZE, SIZE), 0)
    ImageDraw.Draw(disc).ellipse((6, 6, SIZE - 7, SIZE - 7), fill=255)
    rim.paste(grad, (0, 0), disc)
    out.alpha_composite(rim)
    d = ImageDraw.Draw(out)
    d.ellipse((6, 6, SIZE - 7, SIZE - 7), outline=BROWN, width=6)
    d.ellipse((c - inner - 14, c - inner - 14, c + inner + 14, c + inner + 14), outline=(255, 244, 200, 255), width=4)
    pic = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    pic.paste(img, (0, 0), mask)
    out.alpha_composite(pic)
    d.ellipse((c - inner, c - inner, c + inner, c + inner), outline=BROWN, width=5)
    return out


def shadowed(sprite: Image.Image) -> Image.Image:
    """The sprite with a soft dark shadow under it, so it lifts off the background."""
    pad = 24
    out = Image.new("RGBA", (sprite.width + pad * 2, sprite.height + pad * 2), (0, 0, 0, 0))
    shadow = Image.new("RGBA", out.size, (0, 0, 0, 0))
    a = sprite.getchannel("A").point(lambda v: int(v * 0.45))
    black = Image.new("RGBA", sprite.size, (30, 15, 5, 255))
    black.putalpha(a)
    shadow.alpha_composite(black, (pad + 4, pad + 8))
    out.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(9)))
    out.alpha_composite(sprite, (pad, pad))
    return out


def fit(sprite: Image.Image, width: int) -> Image.Image:
    box = sprite.getbbox()
    sprite = sprite.crop(box)
    return sprite.resize((width, round(sprite.height * width / sprite.width)), Image.LANCZOS)


def finish_icon(world: int) -> Image.Image:
    img = background(world)
    cat = shadowed(fit(Image.open(CAT).convert("RGBA"), 340))
    img.alpha_composite(cat, ((SIZE - cat.width) // 2, SIZE - cat.height - 50))
    return frame(img)


def stars_icon(world: int) -> Image.Image:
    img = background(world)
    star = Image.open(STAR).convert("RGBA")
    for x, y, w in [(86, 140, 130), (296, 140, 130), (171, 80, 170)]:   # sides first, big middle on top
        s = shadowed(fit(star, w))
        img.alpha_composite(s, (x - 24, y - 24))
    cat = shadowed(fit(Image.open(CAT).convert("RGBA"), 200))
    img.alpha_composite(cat, ((SIZE - cat.width) // 2, SIZE - cat.height - 52))
    return frame(img)


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for w in WORLDS:
        finish_icon(w).save(OUT / f"w{w}_finish.png", optimize=True)
        stars_icon(w).save(OUT / f"w{w}_stars.png", optimize=True)
        print("world", w, "done")


if __name__ == "__main__":
    main()
