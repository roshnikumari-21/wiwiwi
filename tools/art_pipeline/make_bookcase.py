"""World 10's re-dressed switch gates: a BOOKCASE DOOR, from "Kawaii Magical Library Icon Collection" (closed:
full of books; open: the shelves have slid away, only the frame stands there to walk through), and its
switch: our stack of books with the switch box's round button on top (red / green).
Writes assets/art/objects/bookcase_closed.png, bookcase_open.png, book_switch_off.png, book_switch_on.png
Run: python tools/art_pipeline/make_bookcase.py
"""
import numpy as np
from PIL import Image, ImageDraw

from make_manor import clean
from make_night_ground import rgba
from pipeline import ART, cut, find_sprites, to_image

HEIGHT = 330        # px, like the gate
SWITCH_WIDTH = 130  # px, its lid 96 px up (gate_switch.gd: TOP)
OBJ = ART / "objects"


def main():
    sheet = clean(rgba("Kawaii Magical Library Icon Collection.png"))
    boxes = find_sprites(sheet, min_area=4000)
    # the bookcase: bottom row, the middle one (pictures 1536 x 1024)
    best = min(boxes, key=lambda b: abs((b[0] + b[2]) / 2 - 768) + abs((b[1] + b[3]) / 2 - 740))
    p = to_image(cut(sheet, best))
    print("bookcase raw", p.size, best)
    w, h = p.size
    # the way through: between the posts, from under the arch down to the floor, with a round top
    x0, x1 = round(w * 0.178), round(w * 0.826)
    top, spring = round(h * 0.165), round(h * 0.29)
    big = Image.new("L", (w * 4, h * 4), 0)
    d = ImageDraw.Draw(big)
    d.rectangle([x0 * 4, spring * 4, x1 * 4, h * 4], fill=255)
    d.ellipse([x0 * 4, top * 4, x1 * 4, (2 * spring - top) * 4], fill=255)
    hole = np.asarray(big.resize((w, h), Image.LANCZOS)).astype(float) / 255
    rim = np.asarray(big.resize((w, h), Image.LANCZOS).filter(__import__("PIL.ImageFilter", fromlist=["x"]).MaxFilter(11))).astype(float) / 255
    a = np.asarray(p).astype(float)
    line = np.array([64, 30, 66.0])   # the art's dark plum outline, round the opening
    edge = np.clip(rim - hole, 0, 1)[..., None]
    a[..., :3] = a[..., :3] * (1 - edge) + line * edge
    a[..., 3] *= 1 - hole
    s = HEIGHT / h
    size = (round(w * s), HEIGHT)
    p.resize(size, Image.LANCZOS).save(OBJ / "bookcase_closed.png", optimize=True)
    Image.fromarray(a.astype(np.uint8)).resize(size, Image.LANCZOS).save(OBJ / "bookcase_open.png", optimize=True)
    print("bookcase", size)

    books = Image.open(OBJ / "book_stack.png").convert("RGBA")
    k = SWITCH_WIDTH / books.width
    books = books.resize((SWITCH_WIDTH, round(books.height * k)), Image.LANCZOS)
    for state in ("off", "on"):
        box = Image.open(OBJ / f"switch_{state}.png").convert("RGBA")
        button = box.crop((0, 0, box.width, box.height - 74))   # the button (and its glow marks), without the crate
        canvas = Image.new("RGBA", (SWITCH_WIDTH, box.height + 20), (0, 0, 0, 0))
        canvas.alpha_composite(books, (0, canvas.height - books.height))
        canvas.alpha_composite(button, ((SWITCH_WIDTH - button.width) // 2, canvas.height - books.height + 14 - button.height))
        canvas.save(OBJ / f"book_switch_{state}.png", optimize=True)
        print("switch", state, canvas.size, "books", books.size, "box", box.size)


if __name__ == "__main__":
    main()
