"""Builds World 9 "Coral Reef: Beneath the Ocean" levels (owners' plan, plan.md §14.14) with World 6's tools
(and its twists, re-dressed for the sea) on World 9's own ground (tiles/ocean) in the ocean look (level
theme "ocean": the turquoise reef background, the deep sea in the pits, reef rafts, sea slimes, World 9's
music), plus World 9's own pieces (added as they're built): swimming, jellyfish, pufferfish, bubble
streams. Each world its own (owners, 28 Dec 2026): no dark stretches, no bats, no low gravity here.

Harder than World 8: ~45k px (9-1) -> ~55k (9-9), the finale ~60k with two guardians. ONE AT A TIME,
like every world. Then tools/make_level_data.gd and the fairness + play-through tests.
Run:  python tools/levels/build_world9.py   (python tools/levels/build_world9.py demo: a look-test level)
"""
import sys

from build_world6 import NightLevel


class OceanLevel(NightLevel):
    CRATE_LOOK = "crate"
    RES = {
        **{k: v for k, v in NightLevel.RES.items() if k not in ("moonbeam", "bat")},   # no moonbeams or bats in the sea
        "slime": ("PackedScene", "res://scenes/actors/enemies/sea_slime.tscn"),
        "swim": ("PackedScene", "res://scenes/objects/swim_zone.tscn"),
        "airbubble": ("PackedScene", "res://scenes/objects/air_bubble.tscn"),
        "jelly": ("PackedScene", "res://scenes/objects/jellyfish.tscn"),
        "puffer": ("PackedScene", "res://scenes/actors/enemies/pufferfish.tscn"),
        "stream": ("PackedScene", "res://scenes/objects/bubble_stream.tscn"),
        "current": ("PackedScene", "res://scenes/objects/water_current.tscn"),
        "kelp": ("PackedScene", "res://scenes/objects/kelp.tscn"),
        "anchor": ("PackedScene", "res://scenes/objects/sea_anchor.tscn"),
        "clam": ("PackedScene", "res://scenes/objects/giant_clam.tscn"),
        "pearl": ("PackedScene", "res://scenes/objects/pearl.tscn"),
        "raft": ("PackedScene", "res://scenes/objects/driftwood.tscn"),
        "urchin": ("PackedScene", "res://scenes/objects/urchin.tscn"),
        "trench": ("PackedScene", "res://scenes/objects/trench.tscn"),
        "lighthouse": ("PackedScene", "res://scenes/objects/lighthouse.tscn"),
        "ship": ("PackedScene", "res://scenes/objects/shipwreck.tscn"),
    }

    def __init__(self, number, name, energy):
        super().__init__(number, name, energy)
        self.world, self.theme = 9, "ocean"
        self._no_flyer = True   # no bats over the pits here

    DEEP = 1800   # ground reaches down to here (the basins go deeper than other worlds' pits)

    def _block(self, x, top, w, h=None, one_way=False):
        super()._block(x, top, w, (self.DEEP - top) if h is None else h, one_way)

    def flat(self, length, _busy=(), **kw):
        kw.pop("dark", None)   # the darker stretches belong to World 6 only (each world its own)
        super().flat(length, _busy=_busy, **kw)

    SURFACE = 60   # px below the shore's top where the water starts (jump out from there)

    def swim_basin(self, length, depth=520, bubbles=(), coins=(), mid=None, jellies=(), puffers=(), streams=()):
        """A reef basin of SEA WATER between two shores, `depth` px deep: dive in, swim across (tap jump to
        rise, sink slowly), jump out at the far shore. bubbles: x of AIR BUBBLES (at mid-depth);
        coins: (x, how deep) inside; mid: an optional raised reef in the middle (x, width, how deep its top)."""
        from build_world1 import BASE
        assert self.h == BASE
        x, h = self.x, self.h
        floor = h + depth
        self._block(x, floor, length)                       # the basin's sandy floor
        if mid:
            mx, mw, mtop = mid
            self._block(x + mx, h + mtop, mw, floor - (h + mtop))
        self._obj("swim", x, h + self.SURFACE, width=float(length), depth=float(depth - self.SURFACE))
        last = getattr(self, "_last_obstacle", None)
        if last and last[1] >= x - 10 and jellies:   # (room to wait in open water after an arch or a wall)
            shift = max(0, last[1] - x + 560 - min(j[0] for j in jellies))
            jellies = [(jx + shift, off) for jx, off in jellies]
        xs = sorted(j[0] for j in jellies)
        assert all(b - a >= 500 for a, b in zip(xs, xs[1:])), "jellyfish need 500 px between them (room to wait)"
        for jx, joff in jellies:   # JELLYFISH drifting up and down in the middle of the water
            water = depth - self.SURFACE
            self._obj("jelly", x + jx, h + self.SURFACE + water // 2, rise=float(water - 260), offset=float(joff))
        for px, reach in puffers:   # PUFFERFISH swimming back and forth in the upper water
            self._obj("puffer", x + px, h + self.SURFACE + 150, patrol_range=float(reach))
        for sx in streams:   # BUBBLE STREAMS from the floor to the surface: up fast, air too
            self._obj("stream", x + sx, floor, height=float(depth - self.SURFACE))
        for bx in bubbles:
            self._obj("airbubble", x + bx, h + self.SURFACE + (depth - self.SURFACE) // 2)
        for cx, down in coins:
            self.coins((x + cx, h + down))
        self.x += length

    # --- THE SEA (owners, 29 Dec 2026): from the first island to the last she stays IN the water — one sea
    # across the whole level, its floor of many shapes underneath; she dives in from a start island and
    # jumps up onto the home island at the end to meet the girl / boy.
    FLAG_UP = 190      # px under the surface: the top of the little rock a flag stands on (its pole reaches the surface)
    AIR_EVERY = 2000   # px: an air bubble at least this often (fairness allows 3,000: 12 s for a tired swimmer, her helmet lasts 14)

    def sea_begin(self):
        from build_world1 import BASE
        assert self.h == BASE
        self._sea = (self.x, self.h)
        self._sea_floor = self.h       # the deepest floor so far (the water reaches down to it)
        self._last_air = self.x

    def _floor(self, length, depth):
        x, h = self.x, self.h
        top = h + depth
        self._block(x, top, length)
        self._sea_floor = max(self._sea_floor, top)
        return x, top

    def sea(self, length, depth=520, coins=(), bubbles=(), jellies=(), puffers=(), streams=(), milk=None, flag=None, currents=(), kelp=0,
            anchors=(), rafts=(), ships=()):
        """A stretch of the sea, its floor `depth` px below the shore line (420…760): coins (x, px below
        the surface), air bubbles at x, jellyfish (x, offset), pufferfish (x, reach), bubble streams from the
        floor at x, a milk bowl / a flag on the floor."""
        x, floor = self._floor(length, depth)
        surface = self.h + self.SURFACE
        water = floor - surface
        for cx, down in coins:
            self.coins((x + cx, surface + down))
        self._currents(x, surface, water, length, currents, [j[0] for j in jellies] + [p[0] for p in puffers])
        self._kelp(x, floor, water, length, kelp, currents, flag)
        for sx in ships:                               # the sunken ship behind her (only for the look)
            self._obj("ship", x + sx, floor + 10)
        foes = sorted(list(anchors) + [j[0] for j in jellies] + [p[0] for p in puffers])
        assert not anchors or all(b - a >= 650 for a, b in zip(foes, foes[1:])), "an anchor needs 650 px to itself"
        for ax in anchors:                             # it hangs with its tip 150 px under the surface
            assert 450 <= ax <= length - 300
            self._obj("anchor", x + ax, floor, rise=float(water - 150))
        for rx in rafts:                               # a raft, and three coins only a leap from it reaches
            self._obj("raft", x + rx, surface - 6)
            for i in (-1, 0, 1):
                self.coins((x + rx + i * 90, surface - 250 - (30 if i == 0 else 0)))
        last = getattr(self, "_last_obstacle", None)
        if last and last[1] >= x - 10 and jellies:   # (room to wait in open water after an arch or a wall)
            shift = max(0, last[1] - x + 560 - min(jx for jx, _ in jellies))
            jellies = [(jx + shift, off) for jx, off in jellies]
        xs = sorted(jx for jx, _ in jellies)
        assert all(b - a >= 500 for a, b in zip(xs, xs[1:])), "jellyfish need 500 px between them (room to wait)"
        for jx, joff in jellies:
            self._obj("jelly", x + jx, surface + water // 2, rise=float(min(max(water - 320, 80), 220)), offset=float(joff))
        ps = sorted(px for px, _ in puffers)
        assert all(b - a >= 650 for a, b in zip(ps, ps[1:])), "pufferfish need 650 px between them"
        assert not (last and last[1] >= x - 10 and ps and ps[0] < 650), "room before a pufferfish after an arch / a wall"
        for px, reach in puffers:
            self._obj("puffer", x + px, surface + 150, patrol_range=float(reach))
        last = getattr(self, "_last_obstacle", None)
        streams = [max(sx, last[1] - x + 300) if last and last[1] >= x - 10 else sx for sx in streams]
        for sx in streams:   # (never right after an arch or a wall: she'd be pushed up against it)
            self._obj("stream", x + sx, floor, height=float(water))
        air = list(bubbles)
        end = min(streams) if streams else length      # (up to the next air: a stream gives air too)
        if not air and end > 500 and x + end - self._last_air > self.AIR_EVERY - 200:
            air = [max(200, min(end - 200, self._last_air + self.AIR_EVERY - x))]   # it has been a while: a bubble
        jx = [j[0] for j in jellies] + [p[0] for p in puffers] + list(anchors)
        for n, bx in enumerate(air):   # (never right next to a jellyfish or a pufferfish: move it before them)
            while any(abs(bx - j) < 260 for j in jx) and bx > 120:
                bx -= 60
            air[n] = bx
        for bx in air:
            self._obj("airbubble", x + bx, surface + min(water // 2, 260))
            self._last_air = x + bx
        if streams:
            self._last_air = x + max(streams)
        if milk is not None:
            self._obj("milk", x + milk, floor)
        if flag is not None:   # a flag on a little coral rock rising from the floor, where she swims past it
            top = surface + self.FLAG_UP
            self._block(x + flag - 90, top, 180, floor - top)
            self._obj("flag", x + flag, top)
        self.x += length

    def _currents(self, x, surface, water, length, currents, foes):
        """CURRENTS (x, width, px below the surface, height, speed): + carries her on, − pushes her back.
        Fair: one against her is weak enough for a tired cat (at most 160 against her 247), short, and
        leaves open water above or below; one with her never sweeps her into a jellyfish or a pufferfish."""
        for cx, width, down, height, speed in currents:
            assert 0 <= cx and cx + width <= length and down + height <= water + 5, "a current stays in its stretch"
            if speed < 0:
                assert speed >= -160 and width <= 1100, "a current against her: weak and short"
                assert down >= 170 or water - down - height >= 170, "a way round a current against her"
            else:
                assert speed <= 300
                assert all(not (cx - 100 < f < cx + width + 450) for f in foes), "no foe where a current carries her"
            self._obj("current", x + cx, surface + down, size=(float(width), float(height)), speed=float(speed))

    def _kelp(self, x, floor, water, length, every, currents, flag):
        """Tall kelp plants, one about every `every` px (0 = none), swaying behind her."""
        import random
        if not every:
            return
        rng = random.Random(int(x))
        at = rng.randint(40, every // 2 + 40)
        while at < length - 60:
            if flag is None or abs(at - flag) > 170:
                flow = sum(s for cx, w, _, _, s in currents if cx < at < cx + w)
                self._obj("kelp", x + at, floor, tall=float(int(water * rng.uniform(0.55, 0.98))), lean=round(-0.16 if flow > 0 else 0.16 if flow < 0 else 0.0, 2))
            at += int(every * rng.uniform(0.6, 1.3))

    def _room(self, kind):
        """Between a wall (swim over) and an arch (swim under) she needs open water to change depth."""
        last = getattr(self, "_last_obstacle", None)
        if last and last[0] != kind and self.x - last[1] < 400:
            self.sea(400, depth=600)

    def sea_wall(self, width=300, gap=240, depth=560):
        """A coral wall rising from the sea floor, leaving `gap` px of water above it: swim over it."""
        self._room("wall")
        if self.x + width - self._last_air > self.AIR_EVERY + 800:   # (air before a wall if it has been long)
            self.sea(400, depth=depth, bubbles=(200,))
        x, floor = self._floor(width, depth)
        surface = self.h + self.SURFACE
        self._block(x, surface + gap, width, floor - (surface + gap))
        self.x += width
        self._last_obstacle = ("wall", self.x)

    def sea_arch(self, width=400, under=260, depth=620):
        """A coral arch hanging down from above the water, leaving a passage of water under it down to the
        floor: dive and swim under it. `under` px of water between the surface and the arch's bottom."""
        self._room("arch")
        x, floor = self._floor(width, depth)
        surface = self.h + self.SURFACE
        assert floor - (surface + under) >= 240   # room to swim under it
        self._block(x, surface - 140, width, 140 + under)
        self.x += width
        self._last_obstacle = ("arch", self.x)

    RIDE_GAP = 350     # px of open water at least in each gate of a ride (between the urchins' middles: + 80)

    def sea_ride(self, gates, flow=360, depth=640, lead=900, tail=700, kelp=900):
        """THE CURRENT RIDE: the whole sea carries her along at `flow` px/s through GATES of sea urchins.
        gates: (px after the one before, where the gap is): "top" / "low" / "mid". The gap's middle has a coin
        (and some a bubble of air). Fair: she sees each gate at least 2 s ahead, and there's time to sink
        (140 px/s, the slow way) or rise from any gap to the next, with a third to spare."""
        x0 = self.x
        surface = self.h + self.SURFACE
        water = self.h + depth - surface
        mids = {"top": 200, "mid": water // 2, "low": water - 200}
        length = lead + sum(g[0] for g in gates[1:]) + tail
        x, floor = self._floor(length, depth)
        self._obj("current", x, surface, size=(float(length), float(water)), speed=float(flow), ride=True)
        self._obj("airbubble", x + 300, surface + 220)   # a full helmet to start with
        gx, before = x + lead, 120
        for n, (step, where) in enumerate(gates):
            if n:
                gx += step
            mid = mids[where]
            room = (step if n else lead) - 120
            assert room >= max(mid - before, 0) / 140 * (flow + 60) * 1.33, f"gate {n}: no time to sink that far"
            assert room >= max(before - mid, 0) / 250 * (flow + 60) * 1.33 and room >= 600, f"gate {n}: too soon"
            half = (420 if where == "mid" else self.RIDE_GAP) / 2 + 40   # (a stroke lifts her 260 px: room for a whole one)
            for k in range(20):                        # urchins from the gap out to the surface and the floor
                up, down = mid - half - k * 78, mid + half + k * 78
                if up > 10:
                    self._obj("urchin", gx, surface + int(up))
                if down < water - 10:
                    self._obj("urchin", gx, surface + int(down))
            self.coins((gx, surface + mid))
            if n:                                      # a coin on the way there, to show the line
                self.coins((gx - (step // 2), surface + (mid + before) // 2))
            if n:                                      # air right behind every gap, in its line
                self._obj("airbubble", gx + 80, surface + mid + 20)
                self._last_air = gx + 80
            before = mid
        self._kelp(x, floor, water, length, kelp, ((0, length, 0, water, flow),), None)
        self.x += length

    def sea_trench(self, shaft=900, run=1000, climb=800, depth=1400):
        """A TRENCH: down a deep shaft past two rows of sea urchins (the gap on the left, then on the right),
        through a passage under a great rock (its top too high to leap), and up a bubble stream. Air at the
        top, at the bottom and in the passage. trench.gd's route() is the same way through."""
        self._room("arch")
        surface = self.h + self.SURFACE
        deep = depth - self.SURFACE
        assert self.DEEP >= self.h + depth + 300, "this level's ground must reach deeper: set DEEP"
        x, floor = self._floor(shaft + run + climb, depth)
        self._obj("trench", x, surface, shaft=float(shaft), run=float(run), climb=float(climb), deep=float(deep))
        self._block(x + shaft, surface - 320, run, 320 + deep - 330)     # the great rock, 330 px of passage under it
        for ux in range(480, shaft - 20, 78):                            # first row: the gap is on the left
            self._obj("urchin", x + ux, surface + 380)
        for ux in range(40, 460, 78):                                    # second row: the gap is on the right
            self._obj("urchin", x + ux, surface + 950)   # (570 px apart: room for a whole stroke between them)
        self.coins((x + 200, surface + 380), (x + 200, surface + 560), (x + 450, surface + 660), (x + 690, surface + 800),
                   (x + 690, surface + 1020), (x + shaft + run // 2 - 150, surface + deep - 130), (x + shaft + run // 2 + 150, surface + deep - 130))
        self._obj("airbubble", x + 200, surface + 180)
        self._obj("airbubble", x + 700, surface + deep - 170)
        self._obj("airbubble", x + shaft + run - 150, surface + deep - 150)
        self._obj("stream", x + shaft + run + climb // 2, floor, height=float(deep))
        for up in (300, 520, 740):
            self.coins((x + shaft + run + climb // 2, surface + up))
        self._last_air = x + shaft + run + climb // 2
        self.x += shaft + run + climb
        self._last_obstacle = ("arch", self.x)

    def sea_guardian(self, hits=3, pace=1.0, heart=False):
        """The PEARL SLIME's arena on the sea floor: a flag and three yarn balls, then the arena (curtains
        close behind her) with a bubble of air at either side; beat it (hits while it's dizzy: sink onto it)."""
        surface = self.h + self.SURFACE
        self.sea(1500, depth=640, flag=400, milk=700, bubbles=(1150,))
        for i in range(3):
            self._obj("yarnball", self.x - 650 + i * 130, surface + 330)
        if heart:
            self._obj("heart", self.x - 200, surface + 330)
        arena, length = 2200, 2600
        x, floor = self._floor(length, 640)
        self._obj("guardian", x + length // 2, floor, arena=float(arena), hits_needed=hits, pace=float(pace), look="pearl")
        for side in (-880, 880):
            self._obj("airbubble", x + length // 2 + side, surface + 230)
        self._last_air = x + length // 2 + 880
        self.x += length

    def sea_clam(self, run=900, depth=640, coins=()):
        """A CLAM GATE: a pearl on a little coral rock, then `run` px on a coral deck with a passage under it,
        shut by a giant clam. Open long enough for a tired cat to swim there, with 1.5 s to spare."""
        self._room("arch")
        self._links = getattr(self, "_links", 0) + 1
        surface = self.h + self.SURFACE
        water = self.h + depth - surface
        passage = 300
        x, floor = self._floor(500 + run, depth)
        if x + 300 - self._last_air > 600:             # (air at the start: she may have to try twice)
            self._obj("airbubble", x + 200, surface + 200)
            self._last_air = x + 200
        top = floor - 170                              # the pearl's rock
        self._block(x + 500 - 80, top, 160, 170)
        self._obj("pearl", x + 500, top, link=self._links)
        for cx, down in coins:
            self.coins((x + 500 + cx, surface + down))
        self.x += 500 + run
        dx, floor = self._floor(600, depth)            # the deck (too high to leap over) and the clam under it
        self._block(dx, surface - 320, 600, 320 + water - passage)
        self._obj("clam", dx + 300, floor, link=self._links, open_time=round((run + 300) / 247.0 + 1.5, 1), tall=float(passage))
        self.x += 600
        self._last_obstacle = ("arch", self.x)

    def sea_lift(self, length=1500, depth=560, up=320, yarn=False, coins=3):
        """A bubble stream that rises out of the water, up to a high reef ledge `up` px above the surface:
        float up in it, steer onto the ledge (coins on it, the Golden Yarn at its end), then drop back in."""
        x, floor = self._floor(length, depth)
        surface = self.h + self.SURFACE
        sx = x + 300
        self._obj("stream", sx, floor, height=float(floor - surface + up))
        top = surface - up + 70                              # the ledge: a little under the stream's top
        self.tags[len(self.blocks)] = f"Reef{len(self.blocks)}"
        self._block(sx + 120, top, 520, 40, True)
        for i in range(coins):
            self.coins((sx + 200 + i * 150, top - 70))
        if yarn:
            self._obj("yarn", sx + 580, top - 90)
        self._last_air = sx
        self.x += length

    def sea_end(self):
        """The water over everything since sea_begin(); then the home island (a jump up from the surface)."""
        x0, h0 = self._sea
        self._obj("swim", x0, h0 + self.SURFACE, width=float(self.x - x0), depth=float(self._sea_floor - h0 - self.SURFACE + 300))
        self._sea = None

    def _flyer(self, *a, **kw):
        pass   # (World 9's flyers will be its fish)

    def moonbeams(self, *a, **kw):
        raise NotImplementedError("moonbeams stay in World 6")

    def bat_bridge(self, *a, **kw):
        raise NotImplementedError("bats stay in World 6")


def demo():
    from pathlib import Path
    L = OceanLevel(0, "Ocean Look", 0.8)
    L.out_path = Path(__file__).resolve().parents[2] / "dev" / "ocean_demo.tscn"
    L.flat(1500, crates=[(700, 200, 2, False)], coins=(330, 450))
    L.gap(240)
    L.flat(1300, slimes=[(700, 80)], spikes=[(1100, False)])
    L.planks(2)
    L.hill(2, 150, 1000, coins=(300, 600))
    L.flat(800)
    L.swim_basin(1800, coins=((500, 250), (900, 350), (1300, 250)), jellies=((900, 0),))   # into the water: swim across, a jellyfish
    L.flat(1200, coins=(600,))
    L.swim_basin(2400, puffers=((1200, 250),), coins=((600, 250), (1800, 250)), streams=(400, 2000))   # a pufferfish, two bubble streams
    L.flat(1200)
    L.swim_basin(3600, depth=560, bubbles=(1800,), coins=((900, 300), (1800, 400), (2700, 300)), mid=(1500, 600, 300))
    L.flat(900)
    L.falling_row(3)
    L.flat(1200, mushroom=600)
    L.finish(900)
    return L


def level_1():
    # owners, 29 Dec 2026: the whole level is the sea — dive in from the island, swim to the home island
    L = OceanLevel(1, "Sandy Shore", 0.8)
    L.flat(1600, crates=[(800, 200, 2, False)], coins=(330, 450))   # the start island, on the beach
    L.sea_begin()                                         # TWIST: into the sea
    L.sea(1800, depth=420, coins=((400, 160), (800, 220), (1200, 160)))   # shallow first
    L.sea(1500, depth=520, coins=((500, 250), (1000, 300)))
    L.sea_wall(300, gap=260)                              # a little coral wall: swim over it
    L.sea(1800, depth=600, coins=((600, 380), (1200, 380)), bubbles=(900,))
    L.sea(1400, depth=480, flag=300, coins=((800, 200),))
    L.sea(1600, depth=700, coins=((400, 300), (800, 500), (1200, 300)), streams=(1000,))   # a deep dip, a bubble stream
    L.sea(1200, depth=520)
    L.sea_wall(400, gap=240)
    L.sea(1800, depth=560, milk=900, coins=((400, 250), (1400, 250)))
    L.sea(1500, depth=440, coins=((700, 180),))
    L.sea_wall(300, gap=250)
    L.sea(2000, depth=640, flag=300, coins=((700, 350), (1300, 350)), bubbles=(1000,))
    L.sea(1600, depth=760, coins=((500, 600), (800, 640), (1100, 600)), streams=(1300,))   # the deepest: coins near the floor
    L.sea(1400, depth=520)
    L.sea_wall(300, gap=260)
    L.sea_wall(300, gap=240, depth=560)
    L.sea(1800, depth=580, coins=((600, 300), (1200, 300)), bubbles=(300,))
    L.sea(1500, depth=480, flag=300, milk=1100)
    L.sea_lift(1600, up=300, yarn=True)                   # the Golden Yarn: up a bubble stream to a high reef
    L.sea(1400, depth=620, coins=((700, 520),), streams=(1100,))
    L.sea(1800, depth=500, coins=((500, 250), (1300, 250)))
    L.sea_wall(400, gap=240)
    L.sea(1600, depth=680, coins=((800, 560),), bubbles=(800,))
    L.sea(1500, depth=520, flag=300)
    L.sea(1400, depth=440, coins=((400, 180), (900, 180)))
    L.sea(1500, depth=560, coins=((500, 300), (1000, 300)))
    L.sea_wall(300, gap=250)
    L.sea(1800, depth=640, flag=300, coins=((900, 400),), streams=(1400,))
    L.sea(1500, depth=500, coins=((400, 200), (800, 260), (1200, 200)))
    L.sea(1200, depth=480)
    L.sea_end()
    L.finish(1400)                                        # the home island: jump up out of the sea to her
    return L


def level_2():
    L = OceanLevel(2, "Shallow Reef", 0.8)   # the reef close up: coral walls to swim over, coral arches to dive under
    L.flat(1500, crates=[(700, 200, 2, False)], coins=(330, 450))
    L.sea_begin()
    L.sea(1600, depth=480, coins=((400, 200), (900, 250), (1300, 200)))
    L.sea_wall(300, gap=250)
    L.sea(1200, depth=620, coins=((600, 400),))
    L.sea_arch(400, under=240)                            # TWIST: the first coral arch — dive under it
    L.sea(1400, depth=560, coins=((700, 300),))
    L.sea_wall(300, gap=240)
    L.sea_wall(300, gap=260, depth=600)                   # two walls, one after another
    L.sea(1600, depth=520, flag=300, milk=1100)
    L.sea_arch(500, under=220, depth=660)
    L.sea(1300, depth=700, coins=((400, 550), (900, 550)), streams=(1100,))
    L.sea_wall(400, gap=240)
    L.sea(1500, depth=480, coins=((500, 200), (1000, 200)))
    L.sea_arch(400, under=260)
    L.sea_wall(300, gap=240, depth=620)
    L.sea(1800, depth=600, flag=300, coins=((900, 350),))
    L.sea(1300, depth=740, coins=((350, 620), (650, 650), (950, 620)), streams=(1150,))   # down among the deep coral
    L.sea_arch(600, under=280, depth=700)                 # a long arch
    L.sea(1400, depth=540, coins=((700, 280),))
    L.sea_wall(300, gap=250)
    L.sea(1600, depth=500, flag=300, milk=1200)
    L.sea_arch(400, under=240)
    L.sea_wall(300, gap=240, depth=620)
    L.sea_arch(400, under=240, depth=640)                 # arch, wall, arch: down, up, down
    L.sea(1600, depth=580, coins=((500, 300), (1100, 300)))
    L.sea(1300, depth=680, flag=300, streams=(1000,))
    L.sea_lift(1600, up=340, yarn=True)                   # the Golden Yarn up on a high reef
    L.sea_wall(400, gap=240)
    L.sea(1500, depth=520, coins=((400, 220), (800, 280), (1200, 220)))
    L.sea_arch(500, under=260)
    L.sea(1600, depth=600, coins=((800, 350),))
    L.sea_wall(300, gap=250)
    L.sea(1400, depth=500, coins=((500, 200), (1000, 200)))
    L.sea(1600, depth=640, flag=300, coins=((700, 380), (1100, 380)), milk=1300)
    L.sea_arch(500, under=240, depth=660)
    L.sea(1500, depth=560, coins=((400, 280), (800, 330), (1200, 280)))
    L.sea_wall(300, gap=240)
    L.sea_wall(300, gap=250, depth=620)
    L.sea(1800, depth=720, coins=((500, 580), (900, 620), (1300, 580)), streams=(1550,))
    L.sea_arch(400, under=260)
    L.sea(1500, depth=520, coins=((500, 220), (1000, 220)))
    L.sea_wall(400, gap=240)
    L.sea(1400, depth=480, coins=((400, 200), (900, 200)))
    L.sea_end()
    L.finish(1400)
    return L


def level_3():
    L = OceanLevel(3, "Bubble Streams", 0.8)   # bubble streams everywhere: lifts up to high reefs, air on the way
    L.flat(1500, crates=[(700, 200, 2, False)], coins=(330, 450))
    L.sea_begin()
    L.sea(1500, depth=520, coins=((400, 250), (1000, 250)), streams=(800,))
    L.sea_lift(1500, up=260, coins=3)                     # TWIST: a bubble stream out of the water, to a reef
    L.sea_wall(300, gap=240)
    L.sea(1400, depth=620, coins=((700, 400),), streams=(1100,))
    L.sea_arch(400, under=240)
    L.sea(1600, depth=560, flag=300, coins=((900, 300),))
    L.sea_lift(1500, up=320, coins=4)
    L.sea(1300, depth=720, coins=((400, 600), (900, 600)), streams=(650, 1150))   # two streams side by side
    L.sea_wall(300, gap=250)
    L.sea_wall(300, gap=240, depth=620)
    L.sea(1600, depth=540, milk=1200, coins=((500, 260),))
    L.sea_lift(1600, up=360, coins=4)                     # higher
    L.sea_arch(500, under=260, depth=660)
    L.sea(1500, depth=600, flag=300, coins=((800, 350),), streams=(1200,))
    L.sea_lift(1500, up=380, yarn=True)                   # the Golden Yarn on the highest reef
    L.sea(1400, depth=500, coins=((500, 220), (1000, 220)))
    L.sea_wall(400, gap=240)
    L.sea(1600, depth=680, coins=((600, 520), (1100, 520)), streams=(1400,))
    L.sea_arch(400, under=240)
    L.sea(1500, depth=560, flag=300, milk=1100)
    L.sea_lift(1500, up=300, coins=3)
    L.sea_wall(300, gap=250)
    L.sea(1600, depth=620, coins=((500, 380), (1200, 380)), streams=(900,))
    L.sea_arch(500, under=260, depth=660)
    L.sea(1500, depth=520, flag=300, coins=((800, 260),))
    L.sea_lift(1600, up=340, coins=4)
    L.sea_wall(300, gap=240)
    L.sea(1500, depth=560, coins=((500, 300), (1000, 300)))
    L.sea(1300, depth=480, coins=((600, 200),))
    L.sea_lift(1500, up=280, coins=3)
    L.sea(1600, depth=640, flag=300, coins=((900, 420),), streams=(1300,))
    L.sea_arch(400, under=240)
    L.sea_wall(300, gap=250, depth=600)
    L.sea(1500, depth=560, milk=900, coins=((500, 300), (1100, 300)))
    L.sea_lift(1500, up=320, coins=4)
    L.sea(1400, depth=500, coins=((700, 220),))
    L.sea_end()
    L.finish(1400)
    return L


def level_4():
    L = OceanLevel(4, "Jelly Garden", 0.75)   # a garden of jellyfish drifting up and down: wait for the gap
    L.flat(1500, crates=[(700, 200, 2, False)], coins=(330, 450))
    L.sea_begin()
    L.sea(1600, depth=520, coins=((400, 250), (1200, 250)))
    L.sea(1500, depth=560, jellies=((800, 0),), coins=((400, 300), (1200, 300)))   # TWIST: the first jellyfish
    L.sea_wall(300, gap=240)
    L.sea(1600, depth=600, jellies=((600, 0), (1100, 1.7)), coins=((850, 350),))   # two, out of step
    L.sea(1400, depth=520, flag=300, coins=((900, 250),))
    L.sea_arch(400, under=240)
    L.sea(1800, depth=620, jellies=((350, 0), (900, 1.1), (1450, 2.2)), streams=(100,))   # a row of three
    L.sea_lift(1500, up=300, coins=3)
    L.sea(1500, depth=560, milk=1200, coins=((500, 280),))
    L.sea(1700, depth=640, jellies=((600, 0.6), (1200, 2.3)), coins=((300, 400), (900, 400), (1500, 400)))
    L.sea_wall(300, gap=250)
    L.sea(1500, depth=520, flag=300, coins=((1000, 250),))
    L.sea(2400, depth=600, jellies=((450, 0), (1000, 1.1), (1550, 2.2), (2100, 0.5)), streams=(100,))   # the jelly garden
    L.sea_lift(1500, up=340, yarn=True)                   # the Golden Yarn up on a reef
    L.sea(1400, depth=680, coins=((700, 560),), streams=(1150,))
    L.sea_arch(500, under=260, depth=660)
    L.sea(1600, depth=580, jellies=((700, 0.8), (1200, 2.0)), coins=((300, 300),))
    L.sea(1500, depth=520, flag=300, milk=1100)
    L.sea_wall(300, gap=240)
    L.sea(1900, depth=620, jellies=((400, 0), (950, 1.7), (1500, 0.6)), coins=((675, 380), (1225, 380)))
    L.sea_lift(1500, up=300, coins=4)
    L.sea(1500, depth=560, coins=((500, 300), (1000, 300)), streams=(1300,))
    L.sea_arch(400, under=240)
    L.sea(1600, depth=600, flag=300, jellies=((1000, 1.2),), coins=((600, 350),))
    L.sea(1900, depth=640, jellies=((400, 0), (950, 1.1), (1500, 2.2)))
    L.sea(1400, depth=500, coins=((500, 220), (1000, 220)))
    L.sea_lift(1500, up=320, coins=4)
    L.sea(1700, depth=620, flag=300, jellies=((1100, 0.7),), coins=((700, 380), (1500, 380)))
    L.sea_wall(300, gap=250)
    L.sea(1900, depth=600, jellies=((400, 0), (950, 1.1), (1500, 2.2)), coins=((150, 300), (1750, 300)))
    L.sea(1500, depth=540, milk=900, coins=((400, 280), (1200, 280)), streams=(1350,))
    L.sea(1400, depth=500, coins=((400, 200), (800, 260), (1200, 200)))
    L.sea_end()
    L.finish(1400)
    return L


def level_5():
    L = OceanLevel(5, "Puffer Cove", 0.75)   # the pufferfish's cove: they puff up when she comes near — wait, then pass
    L.flat(1500, crates=[(700, 200, 2, False)], coins=(330, 450))
    L.sea_begin()
    L.sea(1600, depth=520, coins=((400, 250), (800, 300), (1200, 250)))
    L.sea(1800, depth=560, puffers=((1000, 150),), coins=((400, 300), (1500, 300)))   # TWIST: the first pufferfish
    L.sea_wall(300, gap=250)
    L.sea(1500, depth=600, flag=500, coins=((900, 380), (1200, 380)))
    L.sea(2200, depth=580, puffers=((700, 150), (1600, 150)), coins=((1150, 350),))   # two
    L.sea_arch(400, under=240)
    L.sea(1500, depth=660, coins=((500, 520), (900, 560)), streams=(1200,))
    L.sea_lift(1500, up=300, coins=4)
    L.sea(1800, depth=560, puffers=((1100, 200),), milk=500, coins=((800, 300), (1500, 300)))
    L.sea(1500, depth=540, flag=500, coins=((1000, 280),))
    L.sea(2000, depth=600, jellies=((600, 0),), puffers=((1500, 150),), coins=((1050, 350),))   # a jellyfish, then a pufferfish
    L.sea_wall(400, gap=240)
    L.sea(1500, depth=700, coins=((500, 580), (800, 620), (1100, 580)), streams=(1300,))
    L.sea_lift(1500, up=340, yarn=True)                   # the Golden Yarn up on a reef
    L.sea(3000, depth=600, puffers=((700, 150), (1500, 150), (2300, 150)), coins=((1100, 350), (1900, 350)))   # the cove: three in a row
    L.sea(1500, depth=540, flag=500, milk=1100, coins=((800, 280),))
    L.sea_arch(500, under=260, depth=660)
    L.sea(1700, depth=600, coins=((500, 380), (900, 420), (1300, 380)))
    L.sea_wall(300, gap=250)
    L.sea_wall(300, gap=240, depth=600)
    L.sea(1900, depth=580, puffers=((1000, 200),), coins=((500, 320), (1500, 320)))
    L.sea_lift(1500, up=300, coins=4)
    L.sea(1500, depth=560, flag=500, coins=((900, 300), (1200, 300)))
    L.sea(2400, depth=620, jellies=((1200, 0.8),), puffers=((500, 100), (1900, 150)), coins=((850, 380), (1550, 380)))
    L.sea(1500, depth=640, milk=700, coins=((400, 480), (1100, 480)), streams=(1300,))
    L.sea(1500, depth=500, coins=((400, 220), (800, 280), (1200, 220)))
    L.sea_end()
    L.finish(1400)
    return L


def level_6():
    L = OceanLevel(6, "Kelp Forest", 0.75)   # currents through the tall kelp: ride the good ones, find the way round the others
    K = 260
    L.flat(1500, crates=[(700, 200, 2, False)], coins=(330, 450))
    L.sea_begin()
    L.sea(1600, depth=560, coins=((400, 250), (800, 300), (1200, 250)), kelp=K)
    L.sea(2000, depth=600, kelp=K, currents=((400, 1300, 120, 220, 260),), coins=((700, 230), (1000, 230), (1300, 230)))   # TWIST: the first current carries her on
    L.sea_wall(300, gap=250)
    L.sea(1500, depth=600, flag=500, kelp=K, coins=((900, 380), (1200, 380)))
    L.sea(1900, depth=640, kelp=K, currents=((400, 1000, 20, 260, -140),), coins=((650, 470), (900, 480), (1150, 470)))   # one against her: dive under it
    L.sea(1600, depth=580, kelp=K, jellies=((900, 0),), coins=((400, 300),))
    L.sea_arch(400, under=250)
    L.sea(2400, depth=660, kelp=K, currents=((500, 1500, 330, 220, 280),), coins=((800, 440), (1200, 440), (1600, 440)), milk=2200)   # the low road is fast
    L.sea_lift(1500, up=300, coins=4)
    L.sea(1500, depth=560, flag=500, kelp=K, coins=((900, 300), (1200, 300)))
    L.sea(2200, depth=700, kelp=K, currents=((400, 1100, 20, 230, -150), (400, 1300, 400, 220, 260)), coins=((700, 510), (1050, 510), (1400, 510)))   # two roads: against her above, with her below
    L.sea(1700, depth=600, kelp=K, puffers=((1000, 150),), coins=((450, 320),))
    L.sea_wall(400, gap=240)
    L.sea(1500, depth=700, kelp=K, coins=((500, 580), (800, 620), (1100, 580)), streams=(1300,))
    L.sea_lift(1500, up=340, yarn=True)                   # the Golden Yarn up on a reef
    L.sea(2200, depth=700, kelp=K, currents=((400, 1300, 20, 220, 260), (400, 1100, 380, 240, -150)), coins=((700, 130), (1050, 130), (1400, 130)))   # the other way round
    L.sea(1500, depth=560, flag=500, milk=1100, kelp=K, coins=((800, 280),))
    L.sea(2000, depth=600, kelp=K, jellies=((600, 0), (1300, 1.4)), coins=((950, 350),))
    L.sea_arch(500, under=260, depth=660)
    L.sea(3000, depth=640, kelp=200, bubbles=(300, 2450), currents=((400, 2100, 150, 280, 300),), coins=((800, 290), (1200, 220), (1600, 360), (2000, 290), (2400, 290)))   # the big ride through the thick of the forest
    L.sea_wall(300, gap=250)
    L.sea_lift(1500, up=300, coins=4)
    L.sea(1500, depth=560, flag=500, kelp=K, coins=((900, 300), (1200, 300)))
    L.sea(2400, depth=680, kelp=K, currents=((900, 1000, 180, 240, -150),), jellies=((500, 0.8),), coins=((1150, 100), (1400, 500), (1650, 100)))   # over it or under it
    L.sea(1600, depth=600, milk=700, kelp=K, puffers=((1100, 150),), coins=((400, 350),))
    L.sea(1500, depth=500, kelp=K, coins=((400, 220), (800, 280), (1200, 220)))
    L.sea_end()
    L.finish(1400)
    return L


def level_7():
    L = OceanLevel(7, "Shipwreck", 0.75)   # the sunken ship: falling anchors, clam gates and driftwood
    L.flat(1500, crates=[(700, 200, 2, False)], coins=(330, 450))
    L.sea_begin()
    L.sea(1700, depth=600, rafts=(1000,), coins=((400, 250), (700, 350)))                    # TWIST: the first raft
    L.sea(2000, depth=640, ships=(1000,), coins=((600, 400), (1000, 470), (1400, 400)))       # the ship comes into view
    L.sea(1700, depth=620, anchors=(900,), coins=((500, 300), (1300, 300)))                   # TWIST: the first anchor
    L.sea(1500, depth=600, flag=500, kelp=400, coins=((900, 380), (1200, 380)))
    L.sea_clam(run=700, coins=((300, 400), (500, 440)))                                       # TWIST: the first clam gate
    L.sea(1800, depth=600, jellies=((1000, 0),), coins=((600, 300), (1500, 300)))
    L.sea_lift(1500, up=300, coins=4)
    L.sea(2400, depth=660, anchors=(700, 1700), ships=(1200,), milk=2200, coins=((1200, 480),))   # two anchors by the wreck
    L.sea(1500, depth=560, flag=500, rafts=(1150,))
    L.sea_wall(300, gap=250)
    L.sea(1900, depth=600, puffers=((1000, 150),), currents=((1500, 400, 200, 200, 260),), coins=((500, 320), (1700, 300)))
    L.sea_clam(run=1100, coins=((350, 300), (600, 420), (850, 300)))
    L.sea(1500, depth=700, kelp=300, coins=((500, 580), (800, 620), (1100, 580)), streams=(1300,))
    L.sea_lift(1500, up=340, yarn=True)                   # the Golden Yarn up on a reef
    L.sea(1500, depth=560, flag=500, milk=1100, coins=((800, 280),))
    L.sea(3000, depth=660, anchors=(700, 1500, 2300), ships=(1500,), coins=((1100, 450), (1900, 450)))   # the anchor yard: three in a row
    L.sea(1800, depth=600, rafts=(500, 1100), coins=((1500, 300),))
    L.sea_wall(300, gap=250)
    L.sea(2000, depth=600, jellies=((700, 0.8),), anchors=(1400,), coins=((1050, 350),))
    L.sea(1500, depth=560, flag=500, kelp=400, coins=((900, 300), (1200, 300)))
    L.sea_clam(run=1300, depth=660, coins=((400, 300), (700, 450), (1000, 300)))              # the long dash to the last clam
    L.sea(1700, depth=600, milk=700, puffers=((1100, 150),), coins=((400, 350),))
    L.sea(1500, depth=500, coins=((400, 220), (800, 280), (1200, 220)))
    L.sea_end()
    L.finish(1400)
    return L


def level_8():
    L = OceanLevel(8, "The Current", 0.7)   # the big current rides: the sea carries her, she steers through the urchin gates
    T, M, W = "top", "mid", "low"
    L.flat(1500, crates=[(700, 200, 2, False)], coins=(330, 450))
    L.sea_begin()
    L.sea(1600, depth=560, coins=((400, 250), (800, 300), (1200, 250)))
    L.sea(1500, depth=600, flag=500, kelp=400, coins=((900, 380), (1200, 380)))
    L.sea_ride([(0, M), (1100, T), (1100, M), (1100, T)], flow=320)                          # TWIST: the first ride, gently
    L.sea(1500, depth=560, milk=700, coins=((400, 300), (1000, 300)))
    L.sea(1800, depth=600, puffers=((1000, 150),), coins=((500, 320), (1500, 320)))
    L.sea_arch(400, under=250)
    L.sea_lift(1500, up=300, coins=4)
    L.sea(2000, depth=620, anchors=(700, 1450), coins=((1080, 380),))
    L.sea(1500, depth=560, flag=500, coins=((900, 300), (1200, 300)))
    L.sea_ride([(0, T), (1300, W), (1000, M), (1000, T), (1300, W), (1000, T)], flow=360)     # up and down
    L.sea(1500, depth=560, milk=700, coins=((400, 300), (1000, 300)))
    L.sea_clam(run=900, coins=((300, 400), (600, 440)))
    L.sea(1500, depth=700, kelp=300, coins=((500, 580), (800, 620), (1100, 580)), streams=(1300,))
    L.sea_lift(1500, up=340, yarn=True)                   # the Golden Yarn up on a reef
    L.sea(1900, depth=600, jellies=((600, 0), (1200, 1.4)), coins=((900, 350),))
    L.sea_wall(300, gap=250)
    L.sea(1500, depth=560, flag=500, milk=1100, coins=((800, 280),))
    L.sea_ride([(0, M), (900, T), (1400, W), (900, M), (900, T), (1000, M), (1100, W), (1000, T), (1000, M)], flow=390, depth=640)   # the long, fast one
    L.sea(1800, depth=600, puffers=((1100, 150),), coins=((500, 320), (1500, 320)))
    L.sea_lift(1500, up=300, coins=4)
    L.sea(1500, depth=560, flag=500, coins=((900, 300), (1200, 300)))
    L.sea(1500, depth=500, coins=((400, 220), (800, 280), (1200, 220)))
    L.sea_end()
    L.finish(1400)
    return L


def level_9():
    L = OceanLevel(9, "Deep Trench", 0.65)   # the hardest swim: three trenches, the Pearl Slime waiting at the end
    L.DEEP = 2800
    T, M, W = "top", "mid", "low"
    L.flat(1500, crates=[(700, 200, 2, False)], coins=(330, 450))
    L.sea_begin()
    L.sea(1600, depth=560, coins=((400, 250), (800, 300), (1200, 250)))
    L.sea(1900, depth=600, jellies=((700, 0), (1300, 1.4)), kelp=500, coins=((1000, 350),))
    L.sea(1300, depth=600, flag=400, coins=((800, 300), (1050, 300)))
    L.sea_trench()                                        # TWIST: the first trench
    L.sea(1500, depth=560, milk=800, bubbles=(1100,), coins=((500, 280), (1100, 280)))
    L.sea(1900, depth=600, puffers=((750, 150), (1450, 150)), bubbles=(1100,), coins=((1100, 330),))
    L.sea_wall(300, gap=250)
    L.sea(2100, depth=620, anchors=(750, 1500), kelp=600, coins=((1120, 380),))
    L.sea_lift(1500, up=340, yarn=True)                   # the Golden Yarn up on a reef
    L.sea(1300, depth=600, flag=400, milk=800, coins=((1000, 300),))
    L.sea_trench(run=1500)                                # a longer passage under the rock
    L.sea(1700, depth=600, jellies=((900, 0.7),), bubbles=(400,), coins=((400, 300), (1300, 300)))
    L.sea_clam(run=900, coins=((300, 400), (600, 440)))
    L.sea(1500, depth=560, flag=500, milk=900, coins=((1100, 300),))
    L.sea_ride([(0, M), (1000, T), (1300, W), (1000, M), (1000, T)], flow=370)                # a current ride
    L.sea(1900, depth=600, puffers=((900, 150),), coins=((500, 320), (1500, 320)))
    L.sea_arch(400, under=250)
    L.sea(2000, depth=600, jellies=((700, 0), (1400, 1.0)), coins=((1050, 350),))
    L.sea_lift(1500, up=300, coins=4)
    L.sea(1300, depth=600, flag=400, milk=800, coins=((1000, 300),))
    L.sea_trench(shaft=900, run=1200, depth=1550)         # the deepest
    L.sea(1500, depth=560, milk=800, coins=((500, 280), (1100, 280)))
    L.sea_guardian()                                      # the Pearl Slime
    L.sea(1500, depth=560, flag=400, coins=((700, 250), (900, 300), (1100, 250)))
    L.sea_end()
    L.finish(1400)
    return L


def level_10():
    # the world's FINAL EXAM (owners, 28 Dec 2026): everything she met in the sea at full strength, two Pearl
    # Slimes (the last one quicker, 3 hits), then up onto the island, home to the lighthouse and the hug
    L = OceanLevel(10, "Lighthouse Home", 0.65)
    L.DEEP = 2700
    T, M, W = "top", "mid", "low"
    L.flat(1500, crates=[(700, 200, 3, False)], coins=(330, 450))
    L.sea_begin()
    L.sea(1500, depth=560, coins=((400, 250), (800, 300), (1200, 250)))
    L.sea(2400, depth=600, jellies=((700, 0), (1250, 1.4), (1800, 0.7)), kelp=500, coins=((980, 350), (1520, 350)))
    L.sea_wall(300, gap=240)
    L.sea(1900, depth=600, puffers=((750, 150), (1450, 150)), coins=((1100, 330),))
    L.sea(1400, depth=600, flag=400, milk=800, bubbles=(1100,), coins=((1000, 300),))
    L.sea_ride([(0, M), (1000, T), (1300, W), (1000, M), (1000, T), (1300, W)], flow=370)     # a current ride
    L.sea(2700, depth=620, anchors=(700, 1400, 2100), kelp=600, coins=((1050, 380), (1750, 380)), rafts=(2500,))   # the anchor yard
    L.sea(1400, depth=560, flag=500, milk=900, bubbles=(1200,), coins=((1050, 300),))
    L.sea_clam(run=1000, coins=((300, 400), (600, 440)))
    L.sea_lift(1500, up=340, yarn=True)                   # the last Golden Yarn up on a reef
    L.sea(2000, depth=600, jellies=((700, 0.7), (1400, 0)), bubbles=(1050,), coins=((1050, 350),))
    L.sea_guardian()                                      # the first Pearl Slime, halfway
    L.sea(1500, depth=560, flag=500, milk=900, coins=((700, 250), (1200, 300)))
    L.sea(2300, depth=640, kelp=350, currents=((500, 1000, 0, 330, -150),), coins=((700, 480), (1000, 480), (1300, 480)), puffers=((1900, 150),), bubbles=(1600,))   # kelp and a headwater
    L.sea_arch(400, under=260)
    L.sea(1500, depth=600, flag=500, milk=900, bubbles=(1200,), coins=((1100, 300),))
    L.sea_trench(run=1300, depth=1450)                    # one more trench
    L.sea(1700, depth=600, ships=(800,), anchors=(900,), bubbles=(400,), coins=((500, 330), (1300, 330)))
    L.sea_lift(1500, up=300, coins=4)
    L.sea(1500, depth=600, flag=500, milk=900, coins=((1100, 300),))
    L.sea_ride([(0, T), (1000, M), (1000, W), (1100, T), (1000, M), (900, T), (1300, W)], flow=390)   # the last ride, the fastest
    L.sea_clam(run=900, coins=((300, 400), (600, 440)))
    L.sea(1500, depth=600, puffers=((900, 150),), coins=((400, 320), (1300, 320)))
    L.sea_guardian(pace=0.85, heart=True)                 # the final one: quicker
    L.sea(1500, depth=500, flag=400, coins=((700, 220), (900, 280), (1100, 220)))
    L.sea_end()
    L.finish(1800, coins=(150, 300, 450, 600, 750, 900, 1050, 1200))   # up onto the island, the walk home
    gx = next(o[1] for o in L.objects if o[0] == "girl")
    L._obj("lighthouse", gx + 420, L.h + 45)
    return L


LEVELS = {1: level_1, 2: level_2, 3: level_3, 4: level_4, 5: level_5, 6: level_6, 7: level_7, 8: level_8, 9: level_9,
          10: level_10}

if __name__ == "__main__":
    if sys.argv[1:] == ["demo"]:
        demo().write()
    else:
        for n, make in sorted(LEVELS.items()):
            make().write()
