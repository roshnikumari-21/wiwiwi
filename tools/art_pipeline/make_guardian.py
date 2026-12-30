"""The world GUARDIANS (a twist at every level 9), from the owners' ChatGPT sheets (real transparency, a
faint haze in it dropped): 5 poses in a row — standing, crouching (about to jump), in the air, landed (a
squash and a ring of dust / embers), dizzy (swirl eyes, stars / embers circling). Each pose = the big body
plus the small bits nearest it; all on one scale (the standing body BODY_WIDTH px wide) and one canvas per
guardian, lined up on the body's bottom middle.
Writes assets/art/enemies/guardian/<moon|magma>_<stand|crouch|air|land|dizzy>.png
Run: python tools/art_pipeline/make_guardian.py   (prints the sizes and the bottom row the game uses)
"""
import numpy as np
from PIL import Image
from scipy import ndimage

from make_sand import union
from pipeline import ART, RAW, find_sprites

BODY_WIDTH = 260
POSES = ["stand", "crouch", "air", "land", "dizzy"]
SHEETS = {"moon": "Pastel Moon Slime Animation Sequence.png", "magma": "Chibi Lava Slime Boss Sprite Sheet.png",
          "star": "Galactic Slime Boss Sprite Sheet.png",   # World 8's Star Slime (28 Dec 2026)
          "pearl": "Kawaii Sea Slime Animation Frames.png",   # World 9's Pearl Slime (30 Dec 2026)
          # Worlds 1-5's guardians, for the tough finales (owners, 29 Dec 2026)
          "meadow": "Chibi Slime Jump Sticker Sheet.png", "town": "Chibi House Slime Animation Set.png",
          "forest": "Forest Moss Slime Animation Poses.png", "snow": "Five Snow Slime Animation Poses.png",
          "desert": "Desert Cactus Slime Boss Sprite Sheet.png"}


def main():
    out = ART / "enemies" / "guardian"
    out.mkdir(parents=True, exist_ok=True)
    for name, file in SHEETS.items():
        sheet = np.asarray(Image.open(RAW / file).convert("RGBA")).astype(np.float32)
        cut_at = 200 if name == "moon" else 130   # the moon sheet's background is a see-through white (alpha ~170)
        sheet[..., 3] = np.where(sheet[..., 3] < cut_at, 0, sheet[..., 3])
        found = find_sprites(sheet, min_area=40)
        bodies = sorted(sorted(found, key=lambda b: -(b[2] - b[0]) * (b[3] - b[1]))[:5], key=lambda b: b[0])
        groups = [[b] for b in bodies]
        for b in found:
            if b in bodies:
                continue
            cx = (b[0] + b[2]) / 2
            groups[min(range(5), key=lambda i: abs(cx - (bodies[i][0] + bodies[i][2]) / 2))].append(b)
        parts = [union(sheet, g) for g in groups]   # (piece, box)
        s = BODY_WIDTH / (bodies[0][2] - bodies[0][0])
        # one canvas: each pose placed so its BODY's bottom middle lands on the same spot
        anchors = [((b[0] + b[2]) / 2 - box[0], b[3] - box[1]) for b, (p, box) in zip(bodies, parts)]
        left = max(a[0] for a in anchors)
        right = max(p.shape[1] - a[0] for (p, _), a in zip(parts, anchors))
        top = max(a[1] for a in anchors)
        bottom = max(p.shape[0] - a[1] for (p, _), a in zip(parts, anchors))
        w, h = int(left + right) + 2, int(top + bottom) + 2
        for pose, (p, _), a in zip(POSES, parts, anchors):
            canvas = np.zeros((h, w, 4), np.float32)
            ox, oy = int(left - a[0]), int(top - a[1])
            canvas[oy:oy + p.shape[0], ox:ox + p.shape[1]] = p
            im = Image.fromarray(np.clip(canvas, 0, 255).astype(np.uint8))
            im = im.resize((round(w * s), round(h * s)), Image.LANCZOS)
            im.save(out / f"{name}_{pose}.png", optimize=True)
        print(name, "canvas", im.size, "body bottom row", round(top * s), "centre x", round(left * s))


if __name__ == "__main__":
    main()
