"""World 10 "Spooky Manor" from the ChatGPT pictures (30 Dec 2026), at in-game size:
  far    - garden: "Twilight Manor and Lantern Hills" (backgrounds/garden/bg_far.png; its middle layer is
           fit_bg_mid.py garden) and indoors: "Cozy Gothic Sunset Library Backdrop", the mansion's wall
           (backgrounds/manor/bg_wall.png), joined left-right along the best-matching path
  ground - tiles/manor (indoors): the wooden floor with the purple carpet edge over old bricks, the two
           ends, brick cliff sides over the pits, the floating shelf, decorations
         - tiles/garden (10-1, 10-2): World 6's grass and stones repainted (olive grass, orange flowers,
           plum stones), the pumpkin decorations
Run:  python tools/art_pipeline/make_manor.py   (prints the numbers ground_block.gd uses)
"""
import numpy as np
from PIL import Image

from fit_bg_mid import seamless
from make_background import crossfade_wrap
from make_ground import fade, scaled, solid_top
from make_night_ground import rgba
from make_town import save
from pipeline import ART, RAW, cut, find_sprites, to_image

TILES = ART / "tiles" / "manor"
GARDEN = ART / "tiles" / "garden"
NIGHT = ART / "tiles" / "night"
FAR_HEIGHT = 1086
GROUND_SCALE = 0.24
FLOOR_TOP = 241                 # the raw tile's rows: floor line,
TOP_END = 566                   # the first mortar line under the tassels,
FILL_END = 1252                 # and the last one (whole brick rows between them)
FADE_ROWS = 24
CAP_SCALE = 0.3
CAP_KEEP = 44
CAP_INNER_FADE = 24
THIN_SCALE = 0.3
DECO_SCALE = 0.3
SIDE_ROWS = (389, 485)          # one brick row of the ends' straight inner sides = the cliff side
SIDE_WIDTH, SIDE_FADE = 90, 40


def clean(a):
    """The sheets' nearly see-through pixels hold noise (red / yellow specks): drop them."""
    a = a.copy()
    a[..., 3] = np.clip((a[..., 3] - 70.0) / (225.0 - 70.0), 0, 1) * 255
    return a


def far(raw_name, folder, name, joins):
    img = Image.open(RAW / raw_name).convert("RGB")
    w = round(img.width * FAR_HEIGHT / img.height)
    a = np.array(img.resize((w, FAR_HEIGHT), Image.LANCZOS)).astype(np.float32)
    best = min(joins, key=lambda n: np.abs(a[:, w - n:] - a[:, :n]).mean())   # the overlap that fits best
    out = seamless(a, best)
    if folder == "manor":   # half an ivy leaf left on the pillar at the join: painted over, top to bottom
        out = np.roll(out, 60, axis=1)
        y0, y1 = 262, 440
        t = np.linspace(0, 1, y1 - y0)[:, None, None]
        out[y0:y1, 8:84] = out[y0 - 6:y0, 8:84].mean(axis=0) * (1 - t) + out[y1:y1 + 6, 8:84].mean(axis=0) * t
        out = np.roll(out, -60, axis=1)
    path = ART / "backgrounds" / folder / name
    path.parent.mkdir(parents=True, exist_ok=True)
    Image.fromarray(out.round().clip(0, 255).astype(np.uint8)).save(path)
    print(f"  {folder}/{name}: {out.shape[1]} x {out.shape[0]}, overlap {best}")


def repaint(name):
    """World 6's night tiles in the pumpkin garden's colours, by hue."""
    img = Image.open(NIGHT / name).convert("RGBA")
    a = np.asarray(img).astype(np.float32) / 255.0
    hsv = np.asarray(img.convert("RGB").convert("HSV")).astype(np.float32) / 255.0
    h, s, v = hsv[..., 0], hsv[..., 1], hsv[..., 2]
    flower = (h > 0.55) & (h < 0.64) & (v > 0.62)
    grass = (h > 0.25) & (h < 0.585) & ~flower
    stone = ~grass & ~flower & (h > 0.5)
    h2, s2, v2 = h.copy(), s.copy(), v.copy()
    h2[grass] = 0.17 + (h[grass] - 0.42) * 0.25
    s2[grass] = np.clip(s[grass] * 0.86, 0, 1)
    v2[grass] = np.clip(v[grass] * 1.12 + 0.06, 0, 1)
    h2[flower] = 0.07
    s2[flower] = np.clip(s[flower] * 1.25, 0, 1)
    v2[flower] = np.clip(v[flower] * 1.15, 0, 1)
    h2[stone] = 0.81 + (h[stone] - 0.69) * 0.5
    s2[stone] = s[stone] * 0.68
    v2[stone] = np.clip(v[stone] * 1.12 + 0.07, 0, 1)
    out = Image.fromarray((np.dstack([h2 % 1.0, s2, v2]) * 255).astype(np.uint8), "HSV").convert("RGBA")
    out.putalpha(img.getchannel("A"))
    out.save(GARDEN / name, optimize=True)
    return out.size


def main():
    far("Twilight Manor and Lantern Hills.png", "garden", "bg_far.png", range(24, 330, 3))
    far("Cozy Gothic Sunset Library Backdrop.png", "manor", "bg_wall.png", range(33, 34))
    TILES.mkdir(parents=True, exist_ok=True)
    GARDEN.mkdir(parents=True, exist_ok=True)
    numbers = {}

    raw = rgba("Cozy Chibi Ivy Stonework Texture.png")      # repeats left-right as it is
    top = np.asarray(scaled(to_image(raw[FLOOR_TOP:TOP_END + 60]), GROUND_SCALE)).copy()
    top[-FADE_ROWS:, :, 3] = (top[-FADE_ROWS:, :, 3] * np.linspace(1.0, 0.0, FADE_ROWS)[:, None]).astype(np.uint8)
    numbers["top"] = save(top, TILES / "ground_top.png")
    numbers["fill_from"] = round((TOP_END - FLOOR_TOP) * GROUND_SCALE)
    # the bricks lower down: only the two clean rows (no ivy or cobwebs repeating all over), shifted for variety
    raw[707:736, 1098:1166] = raw[707:736, 328:396]     # a leaf tip hanging into the first one
    a, b = raw[707:853], raw[1126:FILL_END]
    fill = np.concatenate([a, b, np.roll(a, 470, axis=1), np.roll(b, 760, axis=1)])
    numbers["fill"] = save(scaled(to_image(fill), GROUND_SCALE), TILES / "ground_fill.png")

    sheet = clean(rgba("Whimsical Purple Stone Platform Set.png"))
    boxes = sorted(find_sprites(sheet, min_area=5000), key=lambda b: b[0])
    for box, name in [(boxes[0], "ground_cap_left"), (boxes[-1], "ground_cap_right")]:
        piece = cut(sheet, box)
        cap_top = solid_top(piece)
        cols = np.flatnonzero(piece[int(piece.shape[0] * 0.8), :, 3] > 128)
        side = cols[0] if name.endswith("left") else piece.shape[1] - 1 - cols[-1]
        out = scaled(to_image(piece), CAP_SCALE)
        out = fade(out, rows=(CAP_KEEP + round(cap_top * CAP_SCALE), 16), cols=CAP_INNER_FADE,
                   from_left=name.endswith("left"))
        numbers[name] = {"size": save(out, TILES / f"{name}.png"), "surface": round(cap_top * CAP_SCALE),
                         "side_inset": round(side * CAP_SCALE)}
    # the brick sides over a pit: a brick row's straight end (each end piece's INNER side has no ivy)
    for box, name in [(boxes[-1], "side_left"), (boxes[0], "side_right")]:
        x0, x1 = (box[0], box[0] + SIDE_WIDTH) if name == "side_left" else (box[2] - SIDE_WIDTH, box[2])
        strip = sheet[SIDE_ROWS[0]:SIDE_ROWS[1], x0:x1].copy()
        ramp = np.linspace(1.0, 0.0, SIDE_FADE)
        if name == "side_left":
            strip[:, -SIDE_FADE:, 3] *= ramp
        else:
            strip[:, :SIDE_FADE, 3] *= ramp[::-1]
        numbers[name] = save(scaled(to_image(strip), CAP_SCALE), TILES / f"{name}.png")

    ledge = cut(sheet, boxes[1])
    w = ledge.shape[1]
    mid = crossfade_wrap(ledge[:, int(w * 0.3): int(w * 0.7)].copy().astype(np.float32), 40)
    parts = {"thin_left": ledge[:, : int(w * 0.3)], "thin_mid": mid, "thin_right": ledge[:, int(w * 0.7):]}
    for name, part in parts.items():
        numbers[name] = {"size": save(scaled(to_image(part), THIN_SCALE), TILES / f"{name}.png"),
                         "surface": round(solid_top(part) * THIN_SCALE)}
    raft_scale = 310.0 / w
    raft = scaled(to_image(ledge), raft_scale)
    raft.save(ART / "objects" / "platform_moving_manor.png", optimize=True)
    numbers["raft"] = {"size": raft.size, "surface": round(solid_top(ledge) * raft_scale)}

    decos = clean(rgba("Chibi Halloween Game Asset Sprite Sheet.png"))
    half = decos.shape[0] // 2
    found = find_sprites(decos, min_area=4000)
    rows = [sorted([b for b in found if ((b[1] + b[3]) / 2 < half) == up], key=lambda b: b[0]) for up in (True, False)]
    names = ["pumpkin", "pumpkin_smile", "candles", "books", "teapot", "plant", "signpost", "vines"]
    pieces = dict(zip(names, [cut(decos, b) for r in rows for b in r]))
    for n in ("candles", "books", "teapot", "plant", "signpost"):
        numbers[n] = save(scaled(to_image(pieces[n]), DECO_SCALE), TILES / (n + ".png" if n == "signpost" else f"deco_{n}.png"))
    for n in ("pumpkin", "pumpkin_smile"):
        numbers[n] = save(scaled(to_image(pieces[n]), DECO_SCALE), GARDEN / f"deco_{n}.png")

    # the spikes of this world: thorny vines, as wide as the meadow's spikes (just as hard to jump)
    v = pieces["vines"].astype(np.float32)   # brighter and pinker than painted: a danger must stand out from the purple walls
    pink = (v[..., 0] > v[..., 1] * 1.25) & (v[..., 2] > v[..., 1] * 1.05)
    v[pink, :3] = np.clip(v[pink, :3] * np.array([1.42, 1.12, 1.12]) + np.array([22, 6, 10]), 0, 255)
    vine = to_image(v)
    for n in ("short", "long"):
        w = Image.open(ART / "objects" / f"spikes_{n}.png").width
        if n == "short":
            one = vine.resize((w, round(vine.height * w / vine.width)), Image.LANCZOS)
            img = one
        else:   # the same vines, then mirrored, tangled together
            img = Image.new("RGBA", (w, one.height))
            img.alpha_composite(one.transpose(Image.FLIP_LEFT_RIGHT), (w - one.width, 0))
            img.alpha_composite(one, (0, 0))
        img.save(ART / "objects" / f"spikes_vines_{n}.png", optimize=True)
        numbers["vines " + n] = img.size

    for n in ("ground_top", "ground_fill", "ground_cap_left", "ground_cap_right", "thin_left", "thin_mid", "thin_right"):
        numbers["garden " + n] = repaint(n + ".png")
    repaint("deco_mushrooms.png"), repaint("deco_tuft.png")

    for k, v in numbers.items():
        print(f"  {k}: {v}")


if __name__ == "__main__":
    main()
