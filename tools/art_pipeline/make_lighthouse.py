"""World 9's lighthouse cottage for the end of 9-10, cut out of the owners' map painting
("Chibi Underwater Lighthouse Adventure Map": the tower and cottage at the top right) and enlarged.
Writes assets/art/objects/lighthouse.png   Run: python tools/art_pipeline/make_lighthouse.py
"""
import cv2
import numpy as np
from PIL import Image

from pipeline import ART, RAW

# the outline of the tower and the cottage in the painting (px of the 1400 px wide preview)
SHAPE = [(1221, 12), (1234, 22), (1232, 32), (1258, 44), (1274, 72), (1264, 80), (1264, 102), (1272, 110), (1268, 128),
         (1262, 134), (1270, 128), (1285, 126), (1306, 128), (1306, 100), (1330, 96), (1352, 100), (1352, 126), (1366, 142), (1390, 190),
         (1384, 198), (1380, 204), (1380, 252), (1330, 268), (1290, 270), (1236, 266), (1236, 254), (1160, 254), (1158, 232), (1168, 226),
         (1176, 170), (1180, 132), (1168, 124), (1168, 106), (1178, 100), (1178, 78), (1166, 72), (1182, 44), (1210, 30), (1208, 20)]


def main():
    im = np.asarray(Image.open(RAW / "Chibi Underwater Lighthouse Adventure Map.png").convert("RGB"))
    k = im.shape[1] / 1400
    poly = (np.array(SHAPE) * k).astype(np.int32)
    x0, y0 = poly.min(0) - 14
    x0, y0 = max(x0, 0), max(y0, 0)
    x1, y1 = poly.max(0) + 14
    x1 = min(x1, im.shape[1])
    crop, poly = im[y0:y1, x0:x1].copy(), poly - [x0, y0]
    inside = np.zeros(crop.shape[:2], np.uint8)
    cv2.fillPoly(inside, [poly], 1)
    near = cv2.dilate(inside, np.ones((9, 9), np.uint8))
    sure = cv2.erode(inside, np.ones((13, 13), np.uint8))
    mask = np.where(sure > 0, cv2.GC_FGD, np.where(inside > 0, cv2.GC_PR_FGD, np.where(near > 0, cv2.GC_PR_BGD, cv2.GC_BGD))).astype(np.uint8)
    cv2.grabCut(cv2.cvtColor(crop, cv2.COLOR_RGB2BGR), mask, None, np.zeros((1, 65)), np.zeros((1, 65)), 6, cv2.GC_INIT_WITH_MASK)
    a = np.isin(mask, (cv2.GC_FGD, cv2.GC_PR_FGD)).astype(np.uint8)
    n, lab, st, _ = cv2.connectedComponentsWithStats(a)
    a = (lab == 1 + np.argmax(st[1:, 4])).astype(np.float32)
    s = 2.0
    size = (round(crop.shape[1] * s), round(crop.shape[0] * s))
    big = cv2.resize(crop, size, interpolation=cv2.INTER_CUBIC)
    soft = cv2.GaussianBlur(big, (0, 0), 2.0)
    big = np.clip(big.astype(np.float32) * 1.7 - soft.astype(np.float32) * 0.7, 0, 255).astype(np.uint8)   # crisper again
    alpha = cv2.GaussianBlur(cv2.resize(a, size, interpolation=cv2.INTER_CUBIC), (0, 0), 2.2)
    alpha = np.clip((alpha - 0.45) * 4, 0, 1)
    out = Image.fromarray(np.dstack([big, (alpha * 255).astype(np.uint8)]))
    out = out.crop(out.getbbox())
    out.save(ART / "objects" / "lighthouse.png", optimize=True)
    print("lighthouse", out.size)


if __name__ == "__main__":
    main()
