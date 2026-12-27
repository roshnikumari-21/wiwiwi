"""SWITCH GATES (a twist from World 6 on), from the owners' ChatGPT sheet (real transparency): a stone arch
with a paw keystone and two lanterns, bars closed / open; a switch box (a crate with a round button), off
(red) / pressed (green, with little glow marks). The gate pair on one scale and one canvas (lined up on
their bottoms), the switch pair likewise.
Writes assets/art/objects/gate_closed.png, gate_open.png, switch_off.png, switch_on.png
Run: python tools/art_pipeline/make_gate.py   (prints the sizes the game uses)
"""
import numpy as np
from PIL import Image
from scipy import ndimage

from pipeline import ART, RAW

GATE_HEIGHT = 330   # px: taller than her jump... the solid part reaches higher still (gate.gd)
SWITCH_WIDTH = 130  # px: about a crate


def pieces(sheet):
    lab, n = ndimage.label(sheet[..., 3] > 120)
    boxes = ndimage.find_objects(lab)
    sizes = ndimage.sum(sheet[..., 3] > 120, lab, range(1, n + 1))
    big = sorted([i for i in range(n) if sizes[i] > 50000], key=lambda i: boxes[i][1].start)
    out = []
    for i in big:   # each item + the small marks above it (the pressed switch's glow)
        x0, x1 = boxes[i][1].start, boxes[i][1].stop
        keep = [i] + [j for j in range(n) if j not in big and sizes[j] > 200
                      and x0 <= (boxes[j][1].start + boxes[j][1].stop) / 2 <= x1]
        mask = np.isin(lab, [k + 1 for k in keep])
        mask = ndimage.binary_dilation(mask, iterations=2) & (sheet[..., 3] > 0)
        y0 = min(boxes[k][0].start for k in keep)
        y1 = max(boxes[k][0].stop for k in keep)
        part = sheet[y0:y1, x0:x1].copy()
        part[~mask[y0:y1, x0:x1], 3] = 0
        out.append(part)
    return out


def save_pair(parts, names, scale):
    w = max(p.shape[1] for p in parts)
    h = max(p.shape[0] for p in parts)
    for name, p in zip(names, parts):
        canvas = np.zeros((h, w, 4), np.uint8)
        x = (w - p.shape[1]) // 2
        canvas[h - p.shape[0]:, x:x + p.shape[1]] = p
        im = Image.fromarray(canvas).resize((round(w * scale), round(h * scale)), Image.LANCZOS)
        im.save(ART / "objects" / f"{name}.png", optimize=True)
        print(name, im.size)


def main():
    sheet = np.asarray(Image.open(RAW / "Chibi Gate and Switch Icon Set.png").convert("RGBA"))
    gate_c, gate_o, sw_off, sw_on = pieces(sheet)
    save_pair([gate_c, gate_o], ["gate_closed", "gate_open"], GATE_HEIGHT / gate_c.shape[0])
    save_pair([sw_off, sw_on], ["switch_off", "switch_on"], SWITCH_WIDTH / sw_off.shape[1])


if __name__ == "__main__":
    main()
