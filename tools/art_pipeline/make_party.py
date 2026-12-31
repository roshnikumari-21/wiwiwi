"""The Ghosts' Party, the ending of the whole game (10-10): the ballroom ("Whimsical Sunrise Ballroom Feast",
its wall down to the floor line, sides and top fading out so it melts into the mansion's own wall), the party
ghost and the waving one, and all ten guardians as small guests, happy at last, wearing the party ghost's hat.
Writes assets/art/objects/party/ballroom.webp, ghost_party.png, ghost_wave.png, guest_<guardian>.png
Run: python tools/art_pipeline/make_party.py
"""
import cv2
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

from make_manor import clean
from make_night_ground import rgba
from pipeline import ART, RAW, cut, find_sprites, to_image

OUT = ART / "objects" / "party"
FLOOR = 672        # the raw picture's row where the back wall meets the floor
GUEST = 165        # px: a guest's width
# guardian: (hat's middle over the body's middle, px it sits down into the head, tilt)
HATS = {"meadow": (0, 24, 0), "town": (30, 36, -20), "forest": (4, 14, 0), "snow": (0, 14, 0), "desert": (38, 24, -20),
        "moon": (0, 20, 0), "magma": (38, 24, -20), "star": (42, 26, -24), "pearl": (0, 14, 0), "king": (40, 24, -24)}
INK = (62, 28, 48)


def hat_of(sheet):
    """The hat off the party ghost's head: a hand-drawn outline round it, minus the ghost's cream skin."""
    pts = [(806, 384), (816, 374), (836, 377), (884, 352), (877, 340), (884, 327), (904, 324), (926, 338), (925, 358),
           (912, 369), (919, 428), (914, 443), (896, 441), (868, 430), (838, 420), (806, 402)]
    mask = Image.new("L", (sheet.shape[1], sheet.shape[0]), 0)
    ImageDraw.Draw(mask).polygon([(x * 1.5, y * 1.5) for x, y in pts], fill=255)
    a = sheet.astype(float).copy()
    a[..., 3] *= np.asarray(mask) / 255.0
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    skin = (r > 225) & (g > 205) & (b > 185)
    a[ndimage.binary_dilation(skin, iterations=2), 3] = 0
    lab, n = ndimage.label(a[..., 3] > 60)
    big = 1 + int(np.argmax(ndimage.sum(np.ones_like(lab), lab, range(1, n + 1))))
    a[ndimage.binary_dilation(lab == big, iterations=1) == 0, 3] = 0
    ys, xs = np.nonzero(a[..., 3] > 20)
    p = Image.fromarray(a[ys.min():ys.max() + 1, xs.min():xs.max() + 1].astype(np.uint8))
    return p.rotate(19, Image.BICUBIC, expand=True)     # upright


def happy(g):
    """The angry face off, a happy one on: the two eyes (the biggest dark shapes in the face), with their
    brows, and the frown are filled with the skin round them; then smiling eyes and an open smile."""
    a = np.asarray(g).astype(np.uint8).copy()
    h, w = a.shape[:2]
    lum = a[..., :3].astype(float).max(axis=2)
    dark = (lum < 125) & (a[..., 3] > 200)
    yy, xx = np.mgrid[0:h, 0:w]
    face = (abs(xx - w * 0.55) < w * 0.27) & (yy > h * 0.36) & (yy < h * 0.8)
    lab, n = ndimage.label(dark & face)
    info = []
    for k in range(1, n + 1):
        ys, xs = np.nonzero(lab == k)
        if len(ys) > 30 and xs.max() - xs.min() < w * 0.2 and ys.max() - ys.min() < h * 0.22:
            info.append((len(ys), xs.mean(), ys.mean(), k, xs.min(), xs.max(), ys.min(), ys.max()))
    info.sort(reverse=True)
    best = max(((p, q) for p in info[:5] for q in info[:5] if w * 0.12 < q[1] - p[1] < w * 0.45 and abs(p[2] - q[2]) < h * 0.05),
               key=lambda e: e[0][0] + e[1][0])
    (l, r) = best
    ex, ey = (l[1] + r[1]) / 2, (l[2] + r[2]) / 2
    gap = r[1] - l[1]
    hide = np.zeros((h, w), bool)
    for e in info:     # the eyes with their brows, and the frown between and just under them
        if e[3] in (l[3], r[3]) or (abs(e[1] - ex) < gap * 0.3 and ey - 4 < e[2] < ey + gap * 0.6):
            hide |= lab == e[3]
            hide[e[6]:e[7] + 1, e[4]:e[5] + 1] |= e[3] in (l[3], r[3])      # (its white glint too)
    hide = ndimage.binary_dilation(hide, iterations=5)
    a[..., :3] = cv2.inpaint(a[..., :3].copy(), hide.astype(np.uint8) * 255, 7, cv2.INPAINT_TELEA)
    big = Image.fromarray(a).resize((w * 3, h * 3), Image.LANCZOS)
    d = ImageDraw.Draw(big)
    t = max(5, round(w * 0.022)) * 3
    for cx, cy in ((l[1], ey), (r[1], ey)):
        q = gap * 0.17
        d.arc([(cx - q) * 3, (cy - q * 0.75) * 3, (cx + q) * 3, (cy + q * 1.25) * 3], 195, 345, fill=INK, width=t)
    q, my = gap * 0.17, ey + gap * 0.16
    d.pieslice([(ex - q) * 3, (my - q) * 3, (ex + q) * 3, (my + q) * 3], 0, 180, fill=(226, 92, 104), outline=INK, width=round(t * 0.75))
    return big.resize((w, h), Image.LANCZOS)


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    room = Image.open(RAW / "Whimsical Sunrise Ballroom Feast.png").convert("RGB").crop((0, 0, 1774, FLOOR))
    w, h = room.size
    x, y = np.arange(w), np.arange(h)
    side = np.clip(np.minimum(x, w - 1 - x) / 70.0, 0, 1)
    top = np.clip(y / 60.0, 0, 1)
    fade = (side * side * (3 - 2 * side))[None, :] * (top * top * (3 - 2 * top))[:, None]
    room.putalpha(Image.fromarray((fade * 255).astype(np.uint8)))
    room.save(OUT / "ballroom.webp", quality=86)

    sheet = clean(rgba("Chibi Ghost Sticker Collection.png"))
    half = sheet.shape[0] / 2
    big = [b for b in find_sprites(sheet, min_area=40) if (b[2] - b[0]) * (b[3] - b[1]) > 50000]
    big.sort(key=lambda b: ((b[1] + b[3]) / 2 > half, b[0]))
    s = 150 / (big[0][2] - big[0][0])
    for i, name in ((4, "wave"), (5, "party")):
        p = to_image(cut(sheet, big[i]))
        p.resize((round(p.width * s), round(p.height * s)), Image.LANCZOS).save(OUT / f"ghost_{name}.png", optimize=True)

    hat = hat_of(sheet)
    for name, (dx, sink, tilt) in HATS.items():
        g = Image.open(ART / "enemies" / "guardian" / f"{name}_stand.png").convert("RGBA")
        if name == "moon":     # ragged light bits round its outline
            a = np.asarray(g).copy()
            solid = ndimage.binary_opening(a[..., 3] > 200, iterations=1)
            pale = solid & (a[..., :3].min(axis=2) > 170)
            lab, n = ndimage.label(np.pad(pale | ~solid, 1, constant_values=True))
            a[(lab == lab[0, 0])[1:-1, 1:-1], 3] = 0      # pale, and joined to the outside
            g = Image.fromarray(a)
        g = happy(g.crop(g.getbbox()))
        k = GUEST / g.width
        g = g.resize((GUEST, round(g.height * k)), Image.LANCZOS)
        ht = hat.rotate(tilt, Image.BICUBIC, expand=True)
        ht = ht.resize((62, round(ht.height * 62 / ht.width)), Image.LANCZOS)
        al = np.asarray(g)[..., 3]
        mid = GUEST // 2 + dx
        head = int(np.nonzero(al[:, mid] > 128)[0][0])     # the top of its head there
        img = Image.new("RGBA", (GUEST, g.height + 70))
        img.alpha_composite(g, (0, 70))
        img.alpha_composite(ht, (max(0, mid - 31), max(0, 70 + head + sink - ht.height)))
        img = img.crop((0, img.getbbox()[1], GUEST, img.height))
        img.save(OUT / f"guest_{name}.png", optimize=True)


if __name__ == "__main__":
    main()
