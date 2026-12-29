"""World 9 "Coral Reef" from the owners' ChatGPT pictures (29 Dec 2026), at in-game size:
  far    - "Pastel Coral Reef Adventure": the meadow far layer's height, edges cross-faded
           (assets/art/backgrounds/ocean/bg_far.png; the middle layer is fit_bg_mid.py ocean)
  ground - the same pieces as the other kits (assets/art/tiles/ocean): top (the sand with shells, its
           little corals sticking up, the black background above keyed out), fill (sandy rock), the two
           ends and the floating coral rock ("Pastel Underwater Platform Tileset", real transparency),
           decorations ("Pastel Seaside Decoration Collection": starfish, shells, coral, kelp, anchor,
           sandcastle; the shell signpost kept apart), the reef raft (moving platforms: the floating rock)
Run:  python tools/art_pipeline/make_ocean.py   (prints the numbers ground_block.gd uses)
"""
import numpy as np
from PIL import Image

from make_background import crossfade_wrap
from make_ground import fade, scaled, solid_top
from make_night_ground import key_bg, rgba
from make_sand import groups_by_x, union
from make_town import even_rows, save
from pipeline import ART, RAW, cut, find_sprites, to_image

TILES = ART / "tiles" / "ocean"
FAR = ART / "backgrounds" / "ocean" / "bg_far.png"
DAY_FAR = ART / "backgrounds" / "meadow" / "bg_far.png"
FAR_BLEND = 220
GROUND_SCALE = 0.22
TOP_CROP_BOTTOM = 330
FILL_ROWS = (300, 1254)
FILL_WRAP = 90
FADE_ROWS = 30
CAP_SCALE = 0.3
CAP_KEEP = 45
CAP_INNER_FADE = 24
THIN_SCALE = 0.3
DECO_SCALE = 0.3


def far():
    img = Image.open(RAW / "Pastel Coral Reef Adventure.png").convert("RGB")
    height = Image.open(DAY_FAR).height
    width = round(img.width * height / img.height)
    a = np.array(img.resize((width, height), Image.LANCZOS)).astype(float)
    t = np.linspace(0.0, 1.0, FAR_BLEND)[None, :, None]
    start = a[:, :FAR_BLEND] * t + a[:, width - FAR_BLEND:] * (1.0 - t)
    out = np.concatenate([start, a[:, FAR_BLEND:width - FAR_BLEND]], axis=1)
    FAR.parent.mkdir(parents=True, exist_ok=True)
    Image.fromarray(out.round().clip(0, 255).astype(np.uint8)).save(FAR)
    print("  bg_far", out.shape[1], "x", out.shape[0])


def main():
    far()
    TILES.mkdir(parents=True, exist_ok=True)
    numbers = {}

    raw = rgba("Pastel Underwater Sandy Coral Tile.png")
    strip = key_bg(raw[:TOP_CROP_BOTTOM], 40, from_top_only=True)   # the black above the sand
    surface = solid_top(strip)                                       # the sand line, under the little corals
    top = np.asarray(scaled(to_image(strip), GROUND_SCALE)).copy()
    top[-FADE_ROWS:, :, 3] = (top[-FADE_ROWS:, :, 3] * np.linspace(1.0, 0.0, FADE_ROWS)[:, None]).astype(np.uint8)
    top = crossfade_wrap(top.astype(np.float32), 24)
    numbers["top"] = save(top, TILES / "ground_top.png")
    numbers["top_surface"] = round(surface * GROUND_SCALE)
    numbers["fill_from"] = top.shape[0] - FADE_ROWS - round(surface * GROUND_SCALE)
    fill = even_rows(raw[FILL_ROWS[0]:FILL_ROWS[1]].copy())
    fill = crossfade_wrap(fill, FILL_WRAP)
    fill = crossfade_wrap(fill.transpose(1, 0, 2), FILL_WRAP).transpose(1, 0, 2)
    numbers["fill"] = save(scaled(to_image(fill), GROUND_SCALE), TILES / "ground_fill.png")

    sheet = rgba("Pastel Underwater Platform Tileset.png")
    boxes = sorted(find_sprites(sheet, min_area=5000), key=lambda b: b[0])
    left, ledge_box, right = boxes[0], boxes[1], boxes[-1]
    for box, name in [(left, "ground_cap_left"), (right, "ground_cap_right")]:
        piece = cut(sheet, box)
        cap_top = solid_top(piece)
        cap_end = cap_top + int(piece.shape[0] * 0.3)
        row = piece[int(piece.shape[0] * 0.8), :, 3] > 128
        cols = np.flatnonzero(row)
        side = cols[0] if name.endswith("left") else piece.shape[1] - 1 - cols[-1]
        out = scaled(to_image(piece), CAP_SCALE)
        out = fade(out, rows=(round(cap_end * CAP_SCALE) + CAP_KEEP, 24), cols=CAP_INNER_FADE,
                   from_left=name.endswith("left"))
        numbers[name] = {"size": save(out, TILES / f"{name}.png"), "surface": round(cap_top * CAP_SCALE),
                         "side_inset": round(side * CAP_SCALE)}

    ledge = cut(sheet, ledge_box)
    w = ledge.shape[1]
    mid = crossfade_wrap(ledge[:, int(w * 0.3): int(w * 0.7)].copy().astype(np.float32), 40)
    parts = {"thin_left": ledge[:, : int(w * 0.3)], "thin_mid": mid, "thin_right": ledge[:, int(w * 0.7):]}
    for name, part in parts.items():
        out = scaled(to_image(part), THIN_SCALE)
        numbers[name] = {"size": save(out, TILES / f"{name}.png"), "surface": round(solid_top(part) * THIN_SCALE)}

    raft_scale = 310.0 / ledge.shape[1]   # the reef raft (moving platforms): the floating coral rock
    raft = scaled(to_image(ledge), raft_scale)
    raft.save(ART / "objects" / "platform_moving_ocean.png", optimize=True)
    numbers["raft"] = {"size": raft.size, "middle": round(raft.width / 2), "surface": round(solid_top(ledge) * raft_scale)}

    decos = rgba("Pastel Seaside Decoration Collection.png")
    names = ["deco_starfish", "deco_shells", "deco_coral", "deco_kelp", "deco_anchor", "deco_sandcastle", "signpost"]
    found = sorted(find_sprites(decos, min_area=60), key=lambda b: b[0])
    for group, name in zip(groups_by_x(found, len(names)), names):
        piece, _ = union(decos, group)
        numbers[name] = save(scaled(to_image(piece), DECO_SCALE), TILES / f"{name}.png")

    for k, v in numbers.items():
        print(f"  {k}: {v}")


if __name__ == "__main__":
    main()
