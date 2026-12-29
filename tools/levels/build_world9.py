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
    L = OceanLevel(1, "Sandy Shore", 0.8)   # the sunny beach: the bubble helmet on, the first dips into the sea
    L.flat(1600, crates=[(800, 200, 2, False)], coins=(330, 450))
    L.gap(220)
    L.flat(1400, slimes=[(800, 80)])
    L.swim_basin(1400, depth=420, coins=((400, 220), (700, 300), (1000, 220)))   # TWIST: the first little dip into the sea
    L.flat(1500, coins=(500, 900))
    L.hill(2, 150, 1000, coins=(300, 600))
    L.flat(1400, flag=150, crates=[(800, 200, 3, False)])
    L.planks(2)                                           # reef rafts
    L.flat(1500, milk=300, spikes=[(1000, False)])
    L.swim_basin(2200, coins=((500, 250), (1100, 350), (1700, 250)))   # a longer swim
    L.flat(1400, slimes=[(800, 80)])
    L.gap(240)
    L.flat(1400, flag=150, coins=(600, 900))
    L.swim_basin(3000, depth=560, bubbles=(1500,), coins=((600, 300), (1500, 420), (2400, 300)),
                 mid=(1100, 800, 260))                    # a reef in the middle, an air bubble
    L.flat(1300, slimes=[(700, 70)])
    L.sky_route(3000, low={"slimes": [(1300, 80)]}, coins=7, yarn=True)   # the yarn up high
    L.flat(1300, flag=150, milk=900)
    L.bobbers(3)
    L.flat(1500, spikes=[(600, False)], coins=(1100,))
    L.swim_basin(2600, bubbles=(1300,), coins=((500, 250), (1300, 380), (2100, 250)))
    L.flat(1300, crates=[(500, 200, 2, False)])
    L.crumble_bridge(3)
    L.flat(1400, flag=150, slimes=[(800, 80)])
    L.planks(3)
    L.flat(1300, coins=(400, 900))
    L.swim_basin(1800, coins=((600, 250), (1200, 250)))
    L.flat(1000, coins=(300, 600))
    L.gap(220)
    L.finish(1100)
    return L


LEVELS = {1: level_1}

if __name__ == "__main__":
    if sys.argv[1:] == ["demo"]:
        demo().write()
    else:
        for n, make in sorted(LEVELS.items()):
            make().write()
