"""The "watch an ad" icon (owners, 2 Jan 2027): a piece of film with a play triangle, in the look of the other
menu icons (cream, glossy, a thick brown outline). Used on every button that plays an ad.
Writes assets/art/ui/menu/icon_ad.png   Run: python tools/art_pipeline/make_ad_icon.py
"""
from PIL import Image, ImageDraw

from pipeline import ART

K = 4                       # drawn big, then shrunk: smooth edges
W, H = 220, 196
BROWN, CREAM, SHADE, GREEN, LIGHT = (110, 55, 22), (255, 244, 220), (236, 205, 165), (92, 184, 48), (150, 224, 92)


def main():
    im = Image.new("RGBA", (W * K, H * K))
    d = ImageDraw.Draw(im)
    box = lambda x0, y0, x1, y1: [x0 * K, y0 * K, x1 * K, y1 * K]
    d.rounded_rectangle(box(0, 0, W, H), 34 * K, fill=BROWN)
    d.rounded_rectangle(box(13, 13, W - 13, H - 13), 22 * K, fill=SHADE)
    d.rounded_rectangle(box(13, 13, W - 13, H - 21), 22 * K, fill=CREAM)
    for x in (24, W - 24 - 24):             # the film's holes, down both sides
        for i in range(4):
            y = 26 + i * 38
            d.rounded_rectangle(box(x, y, x + 24, y + 24), 7 * K, fill=BROWN)
    tri = lambda g: [((80 - g) * K, (48 - g * 1.5) * K), ((80 - g) * K, (144 + g * 1.5) * K), ((158 + g * 1.5) * K, 96 * K)]
    d.polygon(tri(0), fill=BROWN)
    d.line(tri(0) + tri(0)[:2], fill=BROWN, width=24 * K, joint="curve")
    d.polygon(tri(-4), fill=GREEN)
    d.line(tri(-4) + tri(-4)[:2], fill=GREEN, width=8 * K, joint="curve")
    d.line([(90 * K, 66 * K), (90 * K, 92 * K)], fill=LIGHT, width=8 * K)
    im.resize((W, H), Image.LANCZOS).save(ART / "ui" / "menu" / "icon_ad.png", optimize=True)


if __name__ == "__main__":
    main()
