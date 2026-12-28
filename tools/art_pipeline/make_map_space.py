"""World 8 level map: the owners' "Chibi Pastel Space Adventure Map" (1672 x 941, the map size every world
uses). Its 11 pads (cream stepping stones, found by colour, 28 Dec 2026) in path order: up from the moon at
the bottom left, over the pink planet, down across the blue and peach moons, up to the observatory.
Prints where they land for level_map.gd (pads 1-10 = levels, the girl / boy waits on pad 11).
Run:  python tools/art_pipeline/make_map_space.py
"""
from PIL import Image

from make_map_sand import SIZE
from pipeline import ART, RAW

PADS = [(162, 739), (317, 706), (440, 620), (403, 454), (549, 312), (723, 382), (812, 513), (1008, 501),
        (1158, 598), (1305, 460), (1416, 310)]   # in the original picture, in path order


def main():
    src = Image.open(RAW / "Chibi Pastel Space Adventure Map.png").convert("RGB")
    sx, sy = SIZE[0] / src.width, SIZE[1] / src.height
    img = src.resize(SIZE, Image.LANCZOS)
    img.save(ART / "backgrounds" / "map" / "map_w8.png", optimize=True)
    print("  map_w8.png:", img.width, "x", img.height)
    for x, y in PADS:
        print("  pad", (round(x * sx), round(y * sy)))


if __name__ == "__main__":
    main()
