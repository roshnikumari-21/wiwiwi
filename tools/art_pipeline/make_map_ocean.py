"""World 9 level map: the owners' "Chibi Underwater Lighthouse Adventure Map" (1671 x 941, scaled to the map
size every world uses, 1672 x 941). Its 10 pads (cream stepping stones, in path order: from the beach at
the bottom left, up through the reef, to the lighthouse cottage at the top right); the girl / boy waits by
the cottage past the 10th (this map has no 11th pad).
Run:  python tools/art_pipeline/make_map_ocean.py
"""
from PIL import Image

from make_map_sand import SIZE
from pipeline import ART, RAW

PADS = [(165, 780), (325, 718), (440, 650), (558, 578), (703, 545), (832, 495), (962, 445), (1115, 425),
        (1265, 383), (1432, 340)]


def main():
    src = Image.open(RAW / "Chibi Underwater Lighthouse Adventure Map.png").convert("RGB")
    sx, sy = SIZE[0] / src.width, SIZE[1] / src.height
    img = src.resize(SIZE, Image.LANCZOS)
    img.save(ART / "backgrounds" / "map" / "map_w9.png", optimize=True)
    print("  map_w9.png:", img.width, "x", img.height)
    for x, y in PADS:
        print("  pad", (round(x * sx), round(y * sy)))


if __name__ == "__main__":
    main()
