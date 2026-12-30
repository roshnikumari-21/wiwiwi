"""World 10 level map: "Enchanted Mansion Level Map" (1672 x 941, the map size every world uses), made in
the owners' ChatGPT project. (Its first version, "Cozy Haunted Mansion Adventure Map", had its bottom pads
cut off on wide phones and one under the name sign.) 13 pads along its path, from the garden gate up
through the mansion; the levels use 10 of them (not the 9th and 12th), the girl / boy waits on the last.
Prints the centres of the pads (+6 px for their thickness), for level_map.gd.
Run:  python tools/art_pipeline/make_map_manor.py
"""
import numpy as np
from PIL import Image
from scipy import ndimage

from make_map_sand import SIZE
from pipeline import ART, RAW


def main():
    src = Image.open(RAW / "Enchanted Mansion Level Map.png").convert("RGB")
    assert src.size == SIZE
    src.save(ART / "backgrounds" / "map" / "map_w10.png", optimize=True)
    a = np.asarray(src).astype(int)
    r, g, b = (a[..., i] for i in range(3))
    cream = ndimage.binary_opening((r > 235) & (g > 195) & (b > 130) & (b < 235), iterations=11)
    labels, n = ndimage.label(cream)
    for i in range(1, n + 1):
        ys, xs = np.nonzero(labels == i)
        if 40 < np.ptp(xs) < 90:
            print("  pad", (round((xs.min() + xs.max()) / 2), round((ys.min() + ys.max()) / 2) + 6))


if __name__ == "__main__":
    main()
