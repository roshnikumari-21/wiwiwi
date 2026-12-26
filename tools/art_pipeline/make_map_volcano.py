"""World 7 level map: the owners' "Eleven-Pad Volcanic Hot-Spring Map" (1686 x 933, no frame) scaled to the
map size every world uses (1672 x 941). Its 11 pads (cream stepping stones, found by colour, 26 Dec 2026)
in path order: along the bottom, up and over past the volcano, down again, to the hot-spring cottage.
Prints where they land for level_map.gd (pads 1-10 = levels, the girl / boy waits on pad 11).
Run:  python tools/art_pipeline/make_map_volcano.py
"""
from PIL import Image

from make_map_sand import SIZE
from pipeline import ART, RAW

PADS = [(180, 628), (354, 600), (521, 553), (541, 422), (663, 342), (813, 316), (967, 363), (961, 485),
        (1061, 614), (1281, 586), (1484, 464)]   # in the original picture, in path order


def main():
    src = Image.open(RAW / "Eleven-Pad Volcanic Hot-Spring Map.png").convert("RGB")
    sx, sy = SIZE[0] / src.width, SIZE[1] / src.height
    img = src.resize(SIZE, Image.LANCZOS)
    img.save(ART / "backgrounds" / "map" / "map_w7.png", optimize=True)
    print("  map_w7.png:", img.width, "x", img.height)
    for x, y in PADS:
        print("  pad", (round(x * sx), round(y * sy)))


if __name__ == "__main__":
    main()
