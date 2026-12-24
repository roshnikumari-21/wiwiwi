"""World 6 "Moonlight Night" ground kit from the owners' ChatGPT pictures (24 Dec 2026), at in-game size,
the same pieces as the other kits (assets/art/tiles/night):
  top    - moonlit grass and the first mossy stones, repeats left-right ("Moonlit Mossy Stone Terrain")
  fill   - purple mossy stones that repeat in every direction (cross-faded top <-> bottom)
  caps   - left / right ends, grass rounding over the edge ("Moonlit Fantasy Platform Tiles", top row)
  thin   - left / middle / right of the floating stone ledge (the sheet's wide ledge, cut in three;
           the middle cross-faded so it repeats)
  decos  - bluebells, glowing mushrooms, paper lantern, mossy rock, grass tuft, sleeping-owl stump,
           white flowers (scattered); the moon signpost kept apart ("Chibi Moonlit Garden Decorations")
ChatGPT can't do transparency: the pictures' flat dark-navy backgrounds are keyed out here.
Run:  python tools/art_pipeline/make_night_ground.py   (prints the numbers ground_block.gd uses)
"""
import numpy as np
from PIL import Image
from scipy import ndimage

from make_background import crossfade_wrap
from make_ground import fade, scaled, solid_top
from make_sand import groups_by_x, union
from make_town import even_rows, save
from pipeline import ART, RAW, cut, find_sprites, to_image

TILES = ART / "tiles" / "night"
GROUND_SCALE = 0.22       # like the sand kit: the 1254 px tile -> 276 px
TOP_CROP_BOTTOM = 560     # the grass and the first stones (raw)
FILL_ROWS = (430, 1254)   # stones only
FILL_WRAP = 90
FADE_ROWS = 30
CAP_KEEP = 45
CAP_INNER_FADE = 24
THIN_SCALE = 0.3
DECO_SCALE = 0.3


def rgba(name: str) -> np.ndarray:
    return np.asarray(Image.open(RAW / name).convert("RGBA")).astype(np.float32)


def key_bg(img: np.ndarray, tol: float, from_top_only=False, hole_min_area=None) -> np.ndarray:
    """Make the flat navy background see-through: pixels close to the corner colour that touch the
    border (only the TOP border for the tile: its dark band under the grass touches the sides), plus
    enclosed patches of it at least hole_min_area big. Edges softened by how close they are."""
    out = img.copy()
    key = np.median(np.concatenate([img[:6, :6, :3].reshape(-1, 3), img[:6, -6:, :3].reshape(-1, 3)]), axis=0)
    dist = np.sqrt(((img[..., :3] - key) ** 2).sum(axis=2))
    near = dist < tol
    labels, n = ndimage.label(near)
    edge_rows = [labels[0]] if from_top_only else [labels[0], labels[-1], labels[:, 0], labels[:, -1]]
    border = np.unique(np.concatenate(edge_rows))
    bg = np.isin(labels, border[border > 0])
    if hole_min_area:
        sizes = ndimage.sum(near, labels, range(1, n + 1))
        bg |= np.isin(labels, np.flatnonzero(sizes >= hole_min_area) + 1)
    out[bg, 3] = 0
    rim = ndimage.binary_dilation(bg, iterations=2) & ~bg
    out[rim, 3] = np.clip((dist[rim] - tol * 0.5) / tol, 0.0, 1.0) * 255
    return out


def fill_gaps(piece: np.ndarray) -> np.ndarray:
    """Close see-through gaps INSIDE a piece (the dark band under the grass overhang, keyed out with the
    background): a clear pixel with solid ones above and below it in its column becomes solid again."""
    out = piece.copy()
    solid = out[..., 3] > 128
    above = np.maximum.accumulate(solid, axis=0)
    below = np.maximum.accumulate(solid[::-1], axis=0)[::-1]
    gap = above & below & ~solid
    gap[: solid_top(piece) + 8] = False   # never between the grass blades up top
    out[gap, 3] = 255
    return out


def soft_glow(img: np.ndarray, solid_from=95.0, outline=7) -> np.ndarray:
    """For the glowing decorations: the drawing itself (far from the navy, plus its dark outline) stays
    solid; around it, the glow painted over the navy becomes see-through light: alpha by how far a
    pixel is from the navy, its colour un-mixed from the navy."""
    key = np.median(np.concatenate([img[:6, :6, :3].reshape(-1, 3), img[:6, -6:, :3].reshape(-1, 3)]), axis=0)
    dist = np.sqrt(((img[..., :3] - key) ** 2).sum(axis=2))
    body = ndimage.binary_fill_holes(ndimage.binary_closing(dist >= solid_from, iterations=3))
    body = ndimage.binary_dilation(body, iterations=outline)
    a = np.where(body, 1.0, np.clip((dist - 12.0) / solid_from, 0.0, 1.0))
    out = img.copy()
    am = np.maximum(a, 1e-3)[..., None]
    out[..., :3] = np.where(body[..., None], img[..., :3], np.clip((img[..., :3] - key * (1 - am)) / am, 0, 255))
    out[..., 3] = a * 255
    return out


def grass_bottom(piece: np.ndarray) -> int:
    """Row where the moonlit grass (green above red) turns into the purple stones (red above green):
    the first row below the top where most of the piece's middle is purple, 12 rows running."""
    x0, x1 = int(piece.shape[1] * 0.15), int(piece.shape[1] * 0.85)
    solid = piece[:, x0:x1, 3] > 128
    purple = solid & (piece[:, x0:x1, 0] > piece[:, x0:x1, 1] + 6)
    top = int(np.flatnonzero(solid.any(axis=1))[0])
    share = purple.sum(axis=1) / np.maximum(solid.sum(axis=1), 1)
    run = np.convolve((share[top + 20:] > 0.6).astype(int), np.ones(12, int), "valid")
    return top + 20 + int(np.flatnonzero(run == 12)[0])


def main():
    TILES.mkdir(parents=True, exist_ok=True)
    numbers = {}

    # --- the tile: grass top + stone fill ------------------------------------------------------------
    raw = rgba("Moonlit Mossy Stone Terrain.png")
    strip = key_bg(raw[:TOP_CROP_BOTTOM], 40, from_top_only=True)            # the navy sky above the grass blades
    surface = solid_top(strip)
    tile_grass_end = grass_bottom(strip)
    top = np.asarray(scaled(to_image(strip), GROUND_SCALE)).copy()
    top[-FADE_ROWS:, :, 3] = (top[-FADE_ROWS:, :, 3] * np.linspace(1.0, 0.0, FADE_ROWS)[:, None]).astype(np.uint8)
    top = crossfade_wrap(top.astype(np.float32), 24)   # the grass repeats left-right without a seam
    numbers["top"] = save(top, TILES / "ground_top.png")
    numbers["top_surface"] = round(surface * GROUND_SCALE)
    numbers["fill_from"] = top.shape[0] - FADE_ROWS - round(surface * GROUND_SCALE)
    fill = even_rows(raw[FILL_ROWS[0]:FILL_ROWS[1]].copy())
    fill = crossfade_wrap(fill, FILL_WRAP)                                       # left <-> right
    fill = crossfade_wrap(fill.transpose(1, 0, 2), FILL_WRAP).transpose(1, 0, 2)   # top <-> bottom
    numbers["fill"] = save(scaled(to_image(fill), GROUND_SCALE), TILES / "ground_fill.png")

    # --- the platform sheet: two ends (top row), the ledge (bottom row) ------------------------------
    sheet = key_bg(rgba("Moonlit Fantasy Platform Tiles.png"), 28)
    boxes = find_sprites(sheet, min_area=5000)
    mid_y = sheet.shape[0] / 2
    caps = sorted([b for b in boxes if (b[1] + b[3]) / 2 < mid_y], key=lambda b: b[0])
    ledges = sorted([b for b in boxes if (b[1] + b[3]) / 2 >= mid_y], key=lambda b: b[2] - b[0])
    cap_scale = None
    for box, name in zip(caps, ["ground_cap_left", "ground_cap_right"]):
        piece = fill_gaps(cut(sheet, box))
        cap_top, cap_grass = solid_top(piece), grass_bottom(piece)
        cap_scale = cap_scale or GROUND_SCALE * (tile_grass_end - surface) / (cap_grass - cap_top)
        row = piece[int(piece.shape[0] * 0.8), :, 3] > 128
        cols = np.flatnonzero(row)
        side = cols[0] if name.endswith("left") else piece.shape[1] - 1 - cols[-1]
        out = scaled(to_image(piece), cap_scale)
        out = fade(out, rows=(round(cap_grass * cap_scale) + CAP_KEEP, 24), cols=CAP_INNER_FADE,
                   from_left=name.endswith("left"))
        numbers[name] = {"size": save(out, TILES / f"{name}.png"), "surface": round(cap_top * cap_scale),
                         "side_inset": round(side * cap_scale)}

    ledge = fill_gaps(cut(sheet, ledges[-1]))   # the widest one, cut in three
    w = ledge.shape[1]
    mid = crossfade_wrap(ledge[:, int(w * 0.3): int(w * 0.7)].copy(), 40)
    parts = {"thin_left": ledge[:, : int(w * 0.3)], "thin_mid": mid, "thin_right": ledge[:, int(w * 0.7):]}
    for name, part in parts.items():
        out = scaled(to_image(part), THIN_SCALE)
        numbers[name] = {"size": save(out, TILES / f"{name}.png"), "surface": round(solid_top(part) * THIN_SCALE)}

    # --- decorations ---------------------------------------------------------------------------------
    decos = soft_glow(rgba("Chibi Moonlit Garden Decorations.png"))
    names = ["deco_bluebells", "deco_mushrooms", "deco_lantern", "deco_rock", "deco_tuft", "deco_owl_stump",
             "deco_flowers", "signpost"]
    found = sorted(find_sprites(decos, min_area=60), key=lambda b: b[0])
    for group, name in zip(groups_by_x(found, len(names)), names):
        piece, _ = union(decos, group)
        numbers[name] = save(scaled(to_image(piece), DECO_SCALE), TILES / f"{name}.png")

    for k, v in numbers.items():
        print(f"  {k}: {v}")


if __name__ == "__main__":
    main()
