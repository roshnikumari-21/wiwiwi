"""World 10 level map: the owners' "Cozy Haunted Mansion Adventure Map" (1672 x 941, the map size every
world uses). Its see-through sky came out black: it's filled with the evening sky of the garden levels'
background, and the little black corners at the bottom with the colour next to them. 11 pads in path order,
from the garden gate up through the mansion; the girl / boy waits on the 11th, at the ballroom door.
Run:  python tools/art_pipeline/make_map_manor.py
"""
import numpy as np
from PIL import Image
from scipy import ndimage

from make_map_sand import SIZE
from pipeline import ART, RAW


def main():
    src = Image.open(RAW / "Cozy Haunted Mansion Adventure Map.png").convert("RGB")
    assert src.size == SIZE
    a = np.asarray(src).astype(float)
    labels, _ = ndimage.label(a.max(axis=2) < 26)   # black areas...
    edge = np.concatenate([labels[0], labels[-1], labels[:, 0], labels[:, -1]])
    out = np.isin(labels, np.unique(edge[edge > 0]))   # ...that touch the picture's edge
    out = ndimage.binary_dilation(out, iterations=2)   # and their dark, half see-through rim
    # the sky: smooth colours of the garden background's sky, from its top down to the hills' glow
    sky = np.asarray(Image.open(RAW / "Twilight Manor and Lantern Hills.png").convert("RGB")).astype(float)
    column = np.median(sky[:360, 500:1300], axis=1)
    rows = np.interp(np.linspace(0, 359, SIZE[1]), np.arange(360), np.arange(360))
    column = ndimage.gaussian_filter1d(column, 25, axis=0)[rows.astype(int)]
    fill = np.repeat(column[:, None, :], SIZE[0], axis=1)
    near = ndimage.distance_transform_edt(out, return_distances=False, return_indices=True)
    low = np.zeros_like(out)
    low[880:] = True
    fill = np.where(low[..., None], a[near[0], near[1]], fill)
    soft = ndimage.gaussian_filter(out.astype(float), 0.8)[..., None]
    img = Image.fromarray(np.clip(a * (1 - soft) + fill * soft, 0, 255).astype(np.uint8))
    img.save(ART / "backgrounds" / "map" / "map_w10.png", optimize=True)
    # the pads: big flat cream ovals
    r, g, b = (a[..., i] for i in range(3))
    cream = ndimage.binary_opening((r > 240) & (g > 205) & (b > 150) & (b < 235), iterations=6)
    labels, n = ndimage.label(cream)
    for i in range(1, n + 1):
        ys, xs = np.nonzero(labels == i)
        if np.ptp(xs) > 70 and np.ptp(ys) > 40:
            print("  pad", (round((xs.min() + xs.max()) / 2), round((ys.min() + ys.max()) / 2) + 6))


if __name__ == "__main__":
    main()
