"""World 6 level map: the owners' "Moonlit Cottage Path Map" (1687 x 932, no frame to trim) scaled to
the map size every world uses (1672 x 941). Prints where its 11 pads land (measured on the original by
colour, 24 Dec 2026; the moon was the 12th bright blob) for level_map.gd.
Run:  python tools/art_pipeline/make_map_night.py
"""
from PIL import Image

from make_map_sand import SIZE
from pipeline import ART, RAW

PADS = [(117, 453), (269, 495), (397, 421), (519, 373), (616, 464), (754, 502), (856, 412), (996, 457),
        (1135, 431), (1302, 494), (1469, 431)]   # in the original picture


def main():
    src = Image.open(RAW / "Moonlit Cottage Path Map.png").convert("RGB")
    sx, sy = SIZE[0] / src.width, SIZE[1] / src.height
    img = src.resize(SIZE, Image.LANCZOS)
    path = ART / "backgrounds" / "map" / "map_w6.png"
    img.save(path, optimize=True)
    print("  map_w6.png:", img.width, "x", img.height)
    for x, y in PADS:
        print("  pad", (round(x * sx), round(y * sy)))


if __name__ == "__main__":
    main()
