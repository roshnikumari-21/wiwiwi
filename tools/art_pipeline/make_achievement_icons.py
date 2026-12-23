"""Achievement icons for Google Play Games (512 x 512 PNG), made from the game's own art so they match it
and cost nothing: each world's map picture as the background, softly blurred and framed, with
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
    """A cream ring and a brown line round the edge, like the game's UI."""
    d = ImageDraw.Draw(img)
    d.rounded_rectangle((6, 6, SIZE - 7, SIZE - 7), radius=70, outline=CREAM, width=14)
    d.rounded_rectangle((18, 18, SIZE - 19, SIZE - 19), radius=60, outline=BROWN, width=5)
    return img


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
    cat = shadowed(fit(Image.open(CAT).convert("RGBA"), 400))
    img.alpha_composite(cat, ((SIZE - cat.width) // 2, SIZE - cat.height - 22))
    return frame(img)


def stars_icon(world: int) -> Image.Image:
    img = background(world)
    star = Image.open(STAR).convert("RGBA")
    for x, y, w in [(46, 120, 160), (306, 120, 160), (146, 50, 220)]:   # sides first, big middle on top
        s = shadowed(fit(star, w))
        img.alpha_composite(s, (x - 24, y - 24))
    cat = shadowed(fit(Image.open(CAT).convert("RGBA"), 230))
    img.alpha_composite(cat, ((SIZE - cat.width) // 2, SIZE - cat.height - 18))
    return frame(img)


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for w in WORLDS:
        finish_icon(w).convert("RGB").save(OUT / f"w{w}_finish.png", optimize=True)
        stars_icon(w).convert("RGB").save(OUT / f"w{w}_stars.png", optimize=True)
        print("world", w, "done")


if __name__ == "__main__":
    main()
