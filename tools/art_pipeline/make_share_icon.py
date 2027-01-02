"""The "share" icon (owners, 2 Jan 2027): three dots joined by two lines, in the look of the other menu icons
(cream, glossy, a thick brown outline). Used on the Share button of the Level complete card.
Writes assets/art/ui/menu/icon_share.png   Run: python tools/art_pipeline/make_share_icon.py
"""
from PIL import Image, ImageDraw

from pipeline import ART

K = 4                       # drawn big, then shrunk: smooth edges
W, H = 204, 212
BROWN, CREAM, SHADE, WHITE = (110, 55, 22), (255, 244, 220), (236, 205, 165), (255, 255, 255)
DOTS = [(48, 106), (154, 48), (154, 164)]      # the sender, and the two friends
R = 34


def main():
    im = Image.new("RGBA", (W * K, H * K))
    d = ImageDraw.Draw(im)

    def dot(x, y, r, colour):
        d.ellipse([(x - r) * K, (y - r) * K, (x + r) * K, (y + r) * K], fill=colour)

    def lines(width, colour):
        for to in DOTS[1:]:
            d.line([(DOTS[0][0] * K, DOTS[0][1] * K), (to[0] * K, to[1] * K)], fill=colour, width=width * K)

    lines(42, BROWN)
    for x, y in DOTS:
        dot(x, y, R + 13, BROWN)
    lines(17, CREAM)
    for x, y in DOTS:
        dot(x, y, R, SHADE)
        dot(x, y - 3, R - 3, CREAM)
        dot(x - 11, y - 14, 7, WHITE)
    im.resize((W, H), Image.LANCZOS).save(ART / "ui" / "menu" / "icon_share.png", optimize=True)


if __name__ == "__main__":
    main()
