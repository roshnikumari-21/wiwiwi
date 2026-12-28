"""World 8 "Starry Space" from the owners' ChatGPT pictures (28 Dec 2026), at in-game size:
  far    - "Dreamy Pastel Nebula with Moon and Planets": the meadow far layer's height, edges cross-faded
           (assets/art/backgrounds/space/bg_far.png; the middle layer is fit_bg_mid.py space)
  ground - the same pieces as the other kits (assets/art/tiles/space): top (the pale moon-rock crust,
           its purple sky band made see-through), fill (lilac moon rock with craters and crystals), the
           two ends and the floating asteroid ledge ("Chibi Purple Moon-Rock Platform Set", real
           transparency), decorations ("Pastel Space Adventure Sticker Sheet": crystals, paw flag, mini
           rocket, satellite dish, moon rock, glowing space plant; the star signpost kept apart)
Run:  python tools/art_pipeline/make_space.py   (prints the numbers ground_block.gd uses)
"""
import numpy as np
from PIL import Image

from make_background import crossfade_wrap
from make_ground import fade, scaled, solid_top
from make_night_ground import rgba
from make_sand import groups_by_x, union
from make_town import even_rows, save
from pipeline import ART, RAW, cut, find_sprites, remove_background, to_image

TILES = ART / "tiles" / "space"
FAR = ART / "backgrounds" / "space" / "bg_far.png"
DAY_FAR = ART / "backgrounds" / "meadow" / "bg_far.png"
FAR_BLEND = 220
GROUND_SCALE = 0.22
TOP_CROP_BOTTOM = 330      # the crust and its stones; the fill starts lower
CRUST_GREEN = 150          # the sky band is darker purple (green < ~130); the crust is pale (green > ~150)
FILL_ROWS = (300, 1254)
FILL_WRAP = 90
FADE_ROWS = 30
CAP_SCALE = 0.3
CAP_KEEP = 45
CAP_INNER_FADE = 24
THIN_SCALE = 0.3
DECO_SCALE = 0.3


def key_sky(strip: np.ndarray) -> np.ndarray:
    """The tile's top band is a purple sky: in each column everything above the first pale crust row is
    made see-through, with a 3-row soft edge."""
    out = strip.copy()
    pale = out[..., 1] >= CRUST_GREEN
    for x in range(out.shape[1]):
        rows = np.flatnonzero(pale[:, x])
        top = int(rows[0]) if rows.size else out.shape[0]
        out[:top, x, 3] = 0
        for k in range(3):
            if top + k < out.shape[0]:
                out[top + k, x, 3] = int(out[top + k, x, 3] * (k + 1) / 4)
    return out


def far():
    img = Image.open(RAW / "Dreamy Pastel Nebula with Moon and Planets.png").convert("RGB")
    height = Image.open(DAY_FAR).height
    width = round(img.width * height / img.height)
    a = np.array(img.resize((width, height), Image.LANCZOS)).astype(float)
    t = np.linspace(0.0, 1.0, FAR_BLEND)[None, :, None]
    start = a[:, :FAR_BLEND] * t + a[:, width - FAR_BLEND:] * (1.0 - t)
    out = np.concatenate([start, a[:, FAR_BLEND:width - FAR_BLEND]], axis=1)
    FAR.parent.mkdir(parents=True, exist_ok=True)
    Image.fromarray(out.round().clip(0, 255).astype(np.uint8)).save(FAR)
    print("  bg_far", out.shape[1], "x", out.shape[0])


SIDE_SCALE = 0.25
SIDE_ROWS = (0.04, 0.96)   # (the strips' rounded very top and bottom left out)
SIDE_WRAP = 70
SIDE_INNER_FADE = 26


def cliff_sides(numbers):
    """The sides of the ground over a pit (owners, 28 Dec 2026: "the edges are sharp"): the owners'
    "Lilac Moon-Rock Border Strips" — a left and a right rounded moon-rock border, wavy on the outside,
    straight on the inside (its white background keyed out). Made to repeat downwards (top and bottom
    cross-faded), the inner side fading into the fill."""
    raw = np.asarray(Image.open(RAW / "Lilac Moon-Rock Border Strips.png").convert("RGBA")).astype(np.float32)
    sheet = remove_background(raw, neutral_min=215, neutral_sat=16, shadow=False)
    boxes = sorted(find_sprites(sheet, min_area=20000), key=lambda b: b[0])
    for box, name in zip([boxes[0], boxes[-1]], ["side_left", "side_right"]):
        piece = cut(sheet, box).astype(np.float32)
        h = piece.shape[0]
        mid = piece[int(h * SIDE_ROWS[0]): int(h * SIDE_ROWS[1])].copy()
        mid = crossfade_wrap(mid.transpose(1, 0, 2), SIDE_WRAP).transpose(1, 0, 2)
        w = mid.shape[1]
        ramp = np.linspace(1.0, 0.0, SIDE_INNER_FADE)   # the inner side fades into the ground's fill
        if name == "side_left":
            mid[:, w - SIDE_INNER_FADE:, 3] *= ramp[None, :]
        else:
            mid[:, :SIDE_INNER_FADE, 3] *= ramp[::-1][None, :]
        out = scaled(to_image(mid), SIDE_SCALE)
        numbers[name] = save(out, TILES / f"{name}.png")


def main():
    far()
    TILES.mkdir(parents=True, exist_ok=True)
    numbers = {}

    raw = rgba("Pastel Lavender Moon-Rock Tile Texture.png")
    strip = key_sky(raw[:TOP_CROP_BOTTOM])
    surface = solid_top(strip)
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

    sheet = rgba("Chibi Purple Moon-Rock Platform Set.png")
    boxes = sorted(find_sprites(sheet, min_area=5000), key=lambda b: b[0])
    left, ledge_box, right = boxes[0], boxes[1], boxes[-1]
    for box, name in [(left, "ground_cap_left"), (right, "ground_cap_right")]:
        piece = cut(sheet, box)
        cap_top = solid_top(piece)
        cap_end = cap_top + int(piece.shape[0] * 0.3)   # the crust: about the top third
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

    # the asteroid raft (moving platforms): the floating ledge itself, ~310 px wide like the other rafts
    raft_scale = 310.0 / ledge.shape[1]
    raft = scaled(to_image(ledge), raft_scale)
    raft.save(ART / "objects" / "platform_moving_space.png", optimize=True)
    numbers["raft"] = {"size": raft.size, "middle": round(raft.width / 2), "surface": round(solid_top(ledge) * raft_scale)}

    decos = rgba("Pastel Space Adventure Sticker Sheet.png")
    names = ["deco_crystals", "deco_flag", "deco_rocket", "deco_dish", "deco_rock", "deco_plant", "signpost"]
    found = sorted(find_sprites(decos, min_area=60), key=lambda b: b[0])
    for group, name in zip(groups_by_x(found, len(names)), names):
        piece, _ = union(decos, group)
        numbers[name] = save(scaled(to_image(piece), DECO_SCALE), TILES / f"{name}.png")

    cliff_sides(numbers)
    for k, v in numbers.items():
        print(f"  {k}: {v}")


if __name__ == "__main__":
    main()
