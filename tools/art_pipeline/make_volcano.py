"""World 7 "Ember Mountain" from the owners' ChatGPT pictures (26 Dec 2026), at in-game size:
  far    - "Dreamy Sunset Volcano Landscape": the meadow far layer's height, edges cross-faded
           (assets/art/backgrounds/volcano/bg_far.png; the middle layer is fit_bg_mid.py volcano)
  ground - the same pieces as the other kits (assets/art/tiles/volcano), like World 6's
           (make_night_ground.py: the flat navy backgrounds keyed out, gaps under the overhang filled):
           top (grey ash, moss, ember plants over the first rocks), fill (dark basalt with glowing cracks),
           the two ends and the floating ledge ("Chibi Lava Rock Platform Set"), decorations
           ("Glowing Volcanic Props Collection": crystals, steaming pool, ember flowers, stump, paw
           cauldron, rock, dry tuft; the flame signpost kept apart; their glow made see-through light)
Run:  python tools/art_pipeline/make_volcano.py   (prints the numbers ground_block.gd uses)
"""
import numpy as np
from PIL import Image

from make_background import crossfade_wrap
from make_ground import fade, scaled, solid_top
from make_night_ground import fill_gaps, key_bg, rgba, soft_glow
from make_sand import groups_by_x, union
from make_town import even_rows, save
from pipeline import ART, RAW, cut, find_sprites, to_image

TILES = ART / "tiles" / "volcano"
FAR = ART / "backgrounds" / "volcano" / "bg_far.png"
DAY_FAR = ART / "backgrounds" / "meadow" / "bg_far.png"
FAR_BLEND = 220
GROUND_SCALE = 0.22
TOP_CROP_BOTTOM = 560
FILL_ROWS = (430, 1254)
FILL_WRAP = 90
FADE_ROWS = 30
CAP_KEEP = 45
CAP_INNER_FADE = 24
THIN_SCALE = 0.3
DECO_SCALE = 0.3


def layer_bottom(piece: np.ndarray) -> int:
    """Row where the light ash layer gives way to the dark rocks: the first row (below the top) where
    most of the piece's middle is dark, 12 rows running."""
    x0, x1 = int(piece.shape[1] * 0.15), int(piece.shape[1] * 0.85)
    solid = piece[:, x0:x1, 3] > 128
    dark = solid & (piece[:, x0:x1, :3].mean(axis=2) < 90)
    top = int(np.flatnonzero(solid.any(axis=1))[0])
    share = dark.sum(axis=1) / np.maximum(solid.sum(axis=1), 1)
    run = np.convolve((share[top + 30:] > 0.8).astype(int), np.ones(12, int), "valid")
    return top + 30 + int(np.flatnonzero(run == 12)[0])


def far():
    img = Image.open(RAW / "Dreamy Sunset Volcano Landscape.png").convert("RGB")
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

    raw = rgba("Glowing Lava Rock Garden Tile.png")
    strip = key_bg(raw[:TOP_CROP_BOTTOM], 40, from_top_only=True)
    surface = solid_top(strip)
    tile_ash_end = layer_bottom(strip)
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

    sheet = key_bg(rgba("Chibi Lava Rock Platform Set.png"), 28)
    boxes = find_sprites(sheet, min_area=5000)
    mid_y = sheet.shape[0] / 2
    caps = sorted([b for b in boxes if (b[1] + b[3]) / 2 < mid_y], key=lambda b: b[0])
    ledges = sorted([b for b in boxes if (b[1] + b[3]) / 2 >= mid_y], key=lambda b: b[2] - b[0])
    cap_scale = None
    for box, name in zip(caps, ["ground_cap_left", "ground_cap_right"]):
        piece = fill_gaps(cut(sheet, box))
        cap_top, cap_end = solid_top(piece), layer_bottom(piece)
        cap_scale = cap_scale or GROUND_SCALE * (tile_ash_end - surface) / (cap_end - cap_top)
        row = piece[int(piece.shape[0] * 0.8), :, 3] > 128
        cols = np.flatnonzero(row)
        side = cols[0] if name.endswith("left") else piece.shape[1] - 1 - cols[-1]
        out = scaled(to_image(piece), cap_scale)
        out = fade(out, rows=(round(cap_end * cap_scale) + CAP_KEEP, 24), cols=CAP_INNER_FADE,
                   from_left=name.endswith("left"))
        numbers[name] = {"size": save(out, TILES / f"{name}.png"), "surface": round(cap_top * cap_scale),
                         "side_inset": round(side * cap_scale)}

    ledge = fill_gaps(cut(sheet, ledges[-1]))
    w = ledge.shape[1]
    mid = crossfade_wrap(ledge[:, int(w * 0.3): int(w * 0.7)].copy(), 40)
    parts = {"thin_left": ledge[:, : int(w * 0.3)], "thin_mid": mid, "thin_right": ledge[:, int(w * 0.7):]}
    for name, part in parts.items():
        out = scaled(to_image(part), THIN_SCALE)
        numbers[name] = {"size": save(out, TILES / f"{name}.png"), "surface": round(solid_top(part) * THIN_SCALE)}

    decos = soft_glow(rgba("Glowing Volcanic Props Collection.png"))
    names = ["deco_crystals", "deco_pool", "deco_flowers", "deco_stump", "deco_cauldron", "deco_rock",
             "deco_tuft", "signpost"]
    found = sorted(find_sprites(decos, min_area=60), key=lambda b: b[0])
    for group, name in zip(groups_by_x(found, len(names)), names):
        piece, _ = union(decos, group)
        numbers[name] = save(scaled(to_image(piece), DECO_SCALE), TILES / f"{name}.png")

    for k, v in numbers.items():
        print(f"  {k}: {v}")


if __name__ == "__main__":
    main()
