"""World 7's ember hopper and fire vent, cut from the owners' ChatGPT sheet (real transparency, 7 poses in a
row): hopper leaping up, falling down, splashing into lava; vent closed, puffing smoke (the warning),
fire, fire flickering. Each pose = its shapes grouped by x (the hopper's little motion marks and the
smoke join their pose), trimmed. The hopper scaled to HOPPER_WIDTH; the four vent poses on one scale and
one canvas each, lined up on the crack's bottom middle (so switching poses never moves the vent).
Writes assets/art/enemies/ember/hopper_up.png, hopper_down.png, hopper_splash.png and
assets/art/objects/vent_closed.png, vent_smoke.png, vent_fire_0.png, vent_fire_1.png
Run:  python tools/art_pipeline/make_ember.py   (prints the sizes the game uses)
"""
import numpy as np
from PIL import Image

from make_sand import groups_by_x, union
from pipeline import ART, RAW, find_sprites

SHEET = RAW / "Ember Hopper and Lava Vent Sprite Sheet.png"
HOPPERS = ["hopper_up", "hopper_down", "hopper_splash"]
VENTS = ["vent_closed", "vent_smoke", "vent_fire_0", "vent_fire_1"]
HOPPER_WIDTH = 78     # px: about a slime's width
VENT_WIDTH = 150      # px: the crack's rock mound


def main():
    sheet = np.asarray(Image.open(SHEET).convert("RGBA")).astype(np.float32)
    found = find_sprites(sheet, min_area=40)
    pieces = [union(sheet, g)[0] for g in groups_by_x(found, 7)]
    out_h = ART / "enemies" / "ember"
    out_h.mkdir(parents=True, exist_ok=True)
    hs = HOPPER_WIDTH / pieces[0].shape[1]
    for name, p in zip(HOPPERS, pieces[:3]):
        im = Image.fromarray(np.clip(p, 0, 255).astype(np.uint8))
        im = im.resize((round(im.width * hs), round(im.height * hs)), Image.LANCZOS)
        im.save(out_h / f"{name}.png", optimize=True)
        print(name, im.size)
    vents = pieces[3:]
    vs = VENT_WIDTH / vents[0].shape[1]           # the closed vent sets the scale
    w = max(p.shape[1] for p in vents)
    h = max(p.shape[0] for p in vents)
    for name, p in zip(VENTS, vents):
        canvas = np.zeros((h, w, 4), np.float32)   # bottom middle on the canvas's bottom middle
        x = (w - p.shape[1]) // 2
        canvas[h - p.shape[0]:, x:x + p.shape[1]] = p
        im = Image.fromarray(np.clip(canvas, 0, 255).astype(np.uint8))
        im = im.resize((round(w * vs), round(h * vs)), Image.LANCZOS)
        im.save(ART / "objects" / f"{name}.png", optimize=True)
        print(name, im.size)


if __name__ == "__main__":
    main()
