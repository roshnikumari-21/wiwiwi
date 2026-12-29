"""Builds World 8 "Starry Space" levels (owners' plan, plan.md §14.12) with World 6's tools (and its
twists) on World 8's own ground (tiles/space) in the space look (level theme "space": the pastel nebula
background, stardust pools for water, asteroid rafts, space slimes, World 8's music) and LOW GRAVITY
(level `gravity`, ~0.62: a full jump ~480 px, floaty), plus World 8's own pieces (added as they're
built): black holes, saucer aliens, boost rings.

Harder than World 7: ~38k px (8-1) -> ~50k (8-9), a lantern about every 8k px, milk about every 9k,
start energy 0.7 from 8-3. ONE AT A TIME, like every world. Then tools/make_level_data.gd and the
fairness + play-through tests.
Run:  python tools/levels/build_world8.py   (python tools/levels/build_world8.py demo: a look-test level)
"""
import random
import sys

from build_world6 import NightLevel

GRAVITY = 0.62


class SpaceLevel(NightLevel):
    CRATE_LOOK = "crate"
    RES = {
        **{k: v for k, v in NightLevel.RES.items() if k not in ("moonbeam", "hedgehog", "bat")},   # no hedgehogs or bats in space
        "slime": ("PackedScene", "res://scenes/actors/enemies/space_slime.tscn"),
        "hole": ("PackedScene", "res://scenes/objects/black_hole.tscn"),
        "saucer": ("PackedScene", "res://scenes/actors/enemies/saucer.tscn"),
        "ring": ("PackedScene", "res://scenes/objects/boost_ring.tscn"),
        "crystal": ("PackedScene", "res://scenes/actors/enemies/crystal_alien.tscn"),
        "lamp": ("PackedScene", "res://scenes/objects/crystal_light.tscn"),
    }

    def __init__(self, number, name, energy, gravity=GRAVITY):
        super().__init__(number, name, energy)
        self.world, self.theme = 8, "space"
        self.level_props["gravity"] = gravity
        self.level_props["stamina"] = 1.35   # owners, 28 Dec 2026: she got tired too early in space
        self._rng = random.Random(8000 + number)   # each level's own (repeatable) variety of ground shapes
        self._no_flyer = True   # no bats over pits here (the saucer aliens will be World 8's flyers)

    # LOW GRAVITY: a full jump ~480 px high and ~640 px long (normal: 300 / ~390), so pits and steps
    # can be much bigger (still with room for a tired cat)
    MAX_GAP = 560
    MAX_STEP = 400
    LAND_ROOM = 500   # her floaty jumps land further on (fairness: 1.6 x the room after a landing)

    def gap(self, width):
        """A pit of floaty space (a stardust pool below) to jump: up to MAX_GAP."""
        from build_world1 import BASE
        assert width <= self.MAX_GAP and self.h == BASE
        self._obj("water", self.x, self.h + 100, width=float(width))
        self.arc(self.x - 60, self.x + width + 60, self.h - 320)
        self.x += width

    def up(self, rise, length, **kw):
        """Step up (jumpable in low gravity: <= MAX_STEP) onto a new stretch."""
        assert rise <= self.MAX_STEP
        self.h -= rise
        self.flat(length, **kw)

    VARY = 0.7   # share of plain stretches that get a shape of their own

    def flat(self, length, holes=(), saucers=(), lamps=(), _busy=(), **kw):
        plain = set(kw) <= {"coins"} and not (holes or saucers or lamps or _busy) and length >= 1300 \
            and not getattr(self, "_finishing", False) and not getattr(self, "_drifting", False) \
            and not getattr(self, "_varying", False) and not getattr(self, "_calm_next", False)
        self._calm_next = False
        if plain and self._rng.random() < self.VARY:
            return self._varied(length, kw.get("coins", ()))
        return self._flat(length, holes, saucers, lamps, _busy, **kw)

    def _varied(self, length, coins):
        """Owners, 28 Dec 2026: "every level feels like repeated terrain" — a plain stretch gets a shape:
        a bump to hop up and over, a dip, little floating rocks to bounce across, or a two-step rise. Picked
        by the level's own random (the same each build); the coins follow the ground."""
        from build_world1 import BASE
        self._varying = True
        r = self._rng
        x0 = self.x
        kinds = ["bump", "ledges", "steps"] + (["dip"] if self.h <= BASE - 200 else [])
        kind = r.choice(kinds)
        pieces = []   # (length, rise before it)
        if kind == "bump":
            a, c = r.randrange(350, 520, 10), r.randrange(380, 520, 10)
            rise = r.choice([140, 200, 260, 320])
            pieces = [(a, 0), (length - a - c, rise), (c, -rise)]
        elif kind == "dip":
            a, c = r.randrange(350, 520, 10), r.randrange(380, 520, 10)
            drop = r.choice([140, 200])
            pieces = [(a, 0), (length - a - c, -drop), (c, drop)]
        elif kind == "steps":
            a, b = r.randrange(350, 450, 10), r.randrange(350, 450, 10)
            r1, r2 = r.choice([140, 180]), r.choice([140, 180])
            pieces = [(a, 0), (b, r1), (length - a - b - 400, r2), (400, -(r1 + r2))]
        else:   # floating moon-rocks over the stretch, coins on them
            pieces = [(length, 0)]
        starts = []
        for n, (ln, rise) in enumerate(pieces):
            if rise > 0:
                self.h -= rise
            elif rise < 0:
                self.h = min(self.h - rise, BASE)
            starts.append((self.x, self.x + ln, self.h))
            self._flat(ln, (), (), (), ())
        if kind == "ledges":
            n = r.choice([1, 2])
            for i in range(n):
                lw = r.randrange(260, 380, 20)
                lx = x0 + 300 + i * (length - 600) // max(n, 1) + r.randrange(0, 200, 20)
                up = r.choice([240, 300, 360])
                self._block(lx, starts[0][2] - up, lw, 40, True)
                self.coins((lx + lw // 2 - 60, starts[0][2] - up - 70), (lx + lw // 2 + 60, starts[0][2] - up - 70))
        for cx in coins:   # the stretch's own coins, on whichever piece of ground they're over
            gx = x0 + cx
            gh = next((g for a, b, g in starts if a <= gx < b), starts[-1][2])
            self.coins((gx, gh - 60))
        self._varying = False

    def _plain_only(name):
        """Pieces that lay out their own things over a stretch (a sky route's stairs, a hill's steps, a
        walkway's belt): their ground keeps its shape."""
        def wrapped(self, *a, **kw):
            was = getattr(self, "_varying", False)
            self._varying = True
            try:
                return getattr(NightLevel, name)(self, *a, **kw)
            finally:
                self._varying = was
        return wrapped

    sky_route = _plain_only("sky_route")
    hill = _plain_only("hill")
    conveyor = _plain_only("conveyor")
    guardian_arena = _plain_only("guardian_arena")

    def _flat(self, length, holes=(), saucers=(), lamps=(), _busy=(), **kw):
        """holes: x of BLACK HOLES floating HOLE_UP px over this stretch (walk under: safe; jump near: pulled
        in) — each with a little arc of coins beside it, to tempt. saucers: (x, reach, offset s) SAUCER
        ALIENS hovering SAUCER_UP px over it, reach px either side (they drop star blobs: step aside;
        bonk them from above)."""
        kw.pop("dark", None)   # owners, 28 Dec 2026: the darker stretches belong to World 6 only (each world its own)
        x, h = self.x, self.h
        for lx in lamps:   # glowing crystal lamps (light in the space station's dark)
            self._obj("lamp", x + lx, h, look="space")
        for sx, reach, off in saucers:
            self._obj("saucer", x + sx, h - self.SAUCER_UP, patrol_range=float(reach), offset=float(off),
                      above=float(self.SAUCER_UP))
        for hx in holes:
            self._obj("hole", x + hx, h - self.HOLE_UP, above=float(self.HOLE_UP))
            self.coins((x + hx - 330, h - 140), (x + hx + 330, h - 140))
        super().flat(length, _busy=list(_busy) + list(holes) + [s[0] for s in saucers], **kw)

    HOLE_UP = 280
    SAUCER_UP = 300

    def hole_row(self, n, gap=900, lead=600, tail=600, **kw):
        """n black holes `gap` px apart over one long stretch: walk the line under them."""
        self.flat(lead + (n - 1) * gap + tail, holes=[lead + i * gap for i in range(n)], **kw)

    RING_UP = 230   # the first ring of a chain: a jump from the edge reaches it (walking under it doesn't)

    def ring_gap(self, width, path=((600, 380),), land=250, land_up=200):
        """A pit too wide to jump (a stardust pool below), crossed on a chain of BOOST RINGS: jump into the
        first one at the edge; each sends her to the next (path: (x from the edge, height) of the rings
        after the first); the last sends her over the far shore (`land` px past it, `land_up` up), where
        she drops down. Coins along the way."""
        from build_world1 import BASE
        assert self.h == BASE
        x, h = self.x, self.h
        rings = [(x - 80, h - self.RING_UP)] + [(x + dx, h - up) for dx, up in path]
        end = (x + width + land, h - land_up)
        for i, (rx, ry) in enumerate(rings):
            tx, ty = rings[i + 1] if i + 1 < len(rings) else end
            self._obj("ring", rx, ry, target=(tx - rx, ty - ry))
            self.coins(((rx + tx) // 2, (ry + ty) // 2 + 45))
        self._obj("water", x, h + 100, width=float(width))
        self.x += width
        self._calm_next = True   # (the ground she lands on after the rings stays level, for a safe landing)

    def _obj(self, kind, x, y, **props):
        if kind == "hedgehog":   # owners, 28 Dec 2026: no hedgehogs in space — the CRYSTAL ALIEN instead
            kind = "crystal"      # (the hedgehog's code: its crystal spikes can't be stomped, jump over it)
        super()._obj(kind, x, y, **props)

    def _flyer(self, x, y, reach, time=2.4):
        """World 8's flyers are SAUCER ALIENS, from 8-5 on (where they're met); none before."""
        if self.number >= 5 and not getattr(self, "_drifting", False):   # (none in a drift: keep moving there)
            reach = min(reach, 150)   # (its path keeps clear of landings: her floaty jumps land further on)
            self._obj("saucer", x, y - (self.SAUCER_UP - 220), patrol_range=float(reach), patrol_time=float(time) * 1.25,
                      offset=float((x // 97) % 3), above=float(self.SAUCER_UP))

    def scroll_begin(self):
        self._drifting = True
        super().scroll_begin()

    def scroll_end(self, *a, **kw):
        self._drifting = False
        super().scroll_end(*a, **kw)

    def moonbeams(self, *a, **kw):
        raise NotImplementedError("moonbeams stay in World 6")

    def bat_bridge(self, *a, **kw):
        raise NotImplementedError("bats stay in World 6")


def demo():
    from pathlib import Path
    L = SpaceLevel(0, "Space Look", 0.8)
    L.out_path = Path(__file__).resolve().parents[2] / "dev" / "space_demo.tscn"
    L.flat(1500, crates=[(700, 200, 2, False)], coins=(330, 450))
    L.gap(420)                                            # a wide gap: easy in low gravity
    L.flat(1300, slimes=[(700, 80)], spikes=[(1100, False)])
    L.up(380, 900)                                        # a step up that's too high on Earth
    L.down(380, 700)
    L.planks(2)
    L.hill(2, 150, 1000, coins=(300, 600))
    L.gap(520)
    L.flat(1600, holes=[800])                             # a black hole: walk under it
    L.hole_row(3)
    L.flat(2000, saucers=[(1000, 400, 0)])                # a saucer alien: watch for its glow
    L.flat(1800, saucers=[(900, 300, 1.5)])
    L.flat(800)
    L.ring_gap(1600)                                      # a pit too wide to jump: the boost rings
    L.flat(1400)
    L.ring_gap(2400, path=((500, 420), (1300, 300)))      # a chain of three
    L.flat(1200, mushroom=600)
    L.finish(900)
    return L


def level_1():
    L = SpaceLevel(1, "Moon Landing", 0.8)   # the rocket lands on the moon: meet LOW GRAVITY, gently
    L.flat(1600, crates=[(800, 260, 2, False)], coins=(330, 450))
    L.gap(300)                                            # a first pit: she floats right over it
    L.flat(1400, coins=(400, 700))
    L.up(300, 1300)                                       # a step up that's too high on Earth: easy here
    L.down(300, 1300, slimes=[(700, 80)])
    L.gap(420)                                            # wider
    L.shooting_star(1500)                                 # TWIST: a shooting star — chase its bonus coins
    L.flat(1400, flag=150, crates=[(800, 260, 3, False)])
    L.planks(2)                                           # asteroid rafts over a stardust pool
    L.flat(1500, milk=300, spikes=[(1000, False)])
    L.up(360, 1200)
    L.up(360, 1300, coins=(400, 800))                     # up and up: floaty steps
    L.down(360, 1000)
    L.down(360, 1400, hedgehogs=[(800, 120)])
    L.gap(500)                                            # a wide pit: a full floaty jump
    L.flat(1400, flag=150, coins=(600, 900))
    L.shooting_star(1500)
    L.bobbers(3)
    L.flat(1700, slimes=[(1000, 70)])
    L.sky_route(3000, low={"slimes": [(1300, 80)]}, coins=7, yarn=True)   # the yarn up high
    L.flat(1300, flag=150, milk=900)
    L.hill(2, 200, 1100, coins=(300, 700))
    L.gap(460)
    L.flat(1900, spikes=[(900, False), (1450, True)])
    L.crumble_bridge(3)
    L.flat(1400, slimes=[(700, 80)])
    L.gap(520)
    L.flat(1300, flag=150, crates=[(600, 260, 2, False)])
    L.planks(3)
    L.shooting_star(1500)
    L.up(380, 1200)
    L.down(380, 1000, coins=(300, 600))
    L.gap(300)
    L.finish(1100)
    return L


def level_2():
    L = SpaceLevel(2, "Crater Hop", 0.8)   # across the big crater on drifting asteroid chunks that fall away
    L.flat(1600, crates=[(800, 260, 2, False)], coins=(330, 450))
    L.gap(360)
    L.flat(1300, slimes=[(700, 80)])
    L.falling_row(3, gap=200)                             # TWIST: falling asteroid chunks — land, hop on
    L.flat(1500, coins=(500, 900))
    L.up(340, 1300, hedgehogs=[(800, 120)])               # a crystal alien up on the rim
    L.down(340, 1400, flag=150)
    L.falling_row(4, gap=220)                             # a longer row
    L.flat(1500, milk=300, spikes=[(1000, False)])
    L.gap(480)
    L.flat(1400, slimes=[(800, 80)])
    L.planks(3)                                           # asteroid rafts
    L.flat(1400, flag=150, crates=[(800, 260, 3, False)])
    L.falling_row(5, gap=200)                             # five in a row: don't stop
    L.flat(1700, slimes=[(1000, 70)])
    L.sky_route(3000, low={"slimes": [(1300, 80)]}, coins=7, yarn=True)   # the yarn up high
    L.flat(1300, flag=150, milk=900)
    L.falling_row(3, gap=220)
    L.flat(1600, coins=(500, 900), hedgehogs=[(1000, 120)])
    L.gap(500)
    L.flat(1500, spikes=[(900, False)])
    L.falling_row(4, gap=220)
    L.flat(1400, flag=150, crates=[(600, 260, 2, False)])
    L.falling_row(6, gap=200)                             # the long last row over the crater's middle
    L.shooting_star(1500)
    L.up(360, 1200)
    L.down(360, 1000, coins=(300, 600))
    L.gap(300)
    L.finish(1100)
    return L


def level_3():
    L = SpaceLevel(3, "Ring Road", 0.7)   # golden boost rings fly her over pits far too wide to jump
    L.flat(1600, crates=[(800, 260, 2, False)], coins=(330, 450))
    L.gap(380)
    L.flat(1400, slimes=[(800, 80)])
    L.ring_gap(1500)                                      # TWIST: the first boost ring — jump in, fly over
    L.flat(1600, coins=(700, 1000))
    L.up(340, 1300, hedgehogs=[(800, 120)])
    L.down(340, 1400, flag=150)
    L.ring_gap(2000, path=((700, 420),))                  # two rings: up, then over
    L.flat(1500, milk=300, spikes=[(1000, False)])
    L.falling_row(3, gap=200)
    L.flat(1600, slimes=[(1000, 70)])
    L.gap(500)
    L.flat(1400, flag=150, crates=[(800, 260, 3, False)])
    L.ring_gap(2400, path=((500, 420), (1300, 300)))      # a chain of three
    L.flat(1700, slimes=[(1000, 80)])
    L.planks(3)
    L.flat(1300, flag=150, milk=900)
    L.sky_route(3000, low={"hedgehogs": [(1300, 120)]}, coins=7, yarn=True)   # the yarn up high
    L.flat(1300, coins=(400, 800))
    L.ring_gap(2800, path=((500, 460), (1200, 260), (1900, 440)))   # four rings: up, down, up, over
    L.flat(1600, spikes=[(900, False)])
    L.falling_row(4, gap=200)
    L.flat(1400, flag=150, coins=(600, 900))
    L.ring_gap(3000, path=((600, 380), (1400, 380), (2200, 380)))   # the ring road: four in a straight line
    L.shooting_star(1500)
    L.gap(300)
    L.finish(1100)
    return L


def level_4():
    L = SpaceLevel(4, "Black Hole Belt", 0.7)   # the asteroid belt: black holes pull at her — walk under, don't jump
    L.flat(1600, crates=[(800, 260, 2, False)], coins=(330, 450))
    L.gap(380)
    L.flat(1800, holes=[1000])                            # TWIST: the first black hole — walk under it
    L.flat(1400, slimes=[(800, 80)])
    L.ring_gap(1600)
    L.flat(1600, coins=(500, 900))
    L.hole_row(2)                                         # two in a row
    L.up(340, 1300, hedgehogs=[(800, 120)])
    L.down(340, 1400, flag=150)
    L.falling_row(3, gap=200)
    L.flat(1500, milk=300)
    L.hole_row(3, gap=850)                                # three
    L.gap(480)
    L.flat(1400, flag=150, crates=[(800, 260, 3, False)])
    L.planks(3)
    L.flat(1800, holes=[1000])
    L.ring_gap(2000, path=((700, 420),))
    L.flat(1300, flag=150, milk=900)
    L.sky_route(3000, low={"slimes": [(1300, 80)]}, coins=7, yarn=True)   # the yarn up high
    L.flat(1300, coins=(400, 800))
    L.hole_row(4, gap=800)                                # the belt: four black holes over a long walk
    L.falling_row(4, gap=200)
    L.flat(1400, flag=150, hedgehogs=[(800, 120)])
    L.ring_gap(2400, path=((500, 420), (1300, 300)))
    L.shooting_star(1500)
    L.gap(300)
    L.finish(1100)
    return L


def level_5():
    L = SpaceLevel(5, "Saucer Swarm", 0.7)   # the saucer aliens' home: star blobs from above, airlock gates to race
    L.flat(1600, crates=[(800, 260, 2, False)], coins=(330, 450))
    L.gap(380)
    L.flat(2000, saucers=[(1100, 350, 0)], coins=(500, 1100, 1700))                # TWIST: the first saucer alien — watch for its glow
    L.flat(1400, coins=(500, 900))
    L.gate_run(2400)                                      # the first airlock gate: land on the switch, run
    L.flat(1400, flag=150)
    L.flat(2400, saucers=[(800, 300, 0), (1700, 300, 1.6)], coins=(400, 800, 1250, 1700, 2100))   # two saucers, out of step
    L.ring_gap(1600)
    L.flat(1500, milk=300, slimes=[(900, 80)])
    L.up(340, 1300, hedgehogs=[(800, 120)])
    L.down(340, 1400, flag=150)
    L.gate_run(2800, saucers=[(1400, 350, 0.8)])          # race the gate with a saucer overhead
    L.falling_row(3, gap=200)
    L.flat(1700, holes=[1000])
    L.planks(3)
    L.flat(1400, flag=150, crates=[(800, 260, 3, False)])
    L.sky_route(3000, low={"saucers": [(1500, 400, 0)]}, coins=7, yarn=True)   # the yarn up high, a saucer below
    L.flat(1300, flag=150, milk=900)
    L.flat(3000, saucers=[(700, 300, 0), (1500, 300, 1.1), (2300, 300, 2.2)], coins=(400, 700, 1100, 1500, 1900, 2300, 2600))   # the swarm: three in a row
    L.gap(500)
    L.flat(1500, slimes=[(900, 80)], coins=(500, 1200))
    L.gate_run(3000, slack=1.6, saucers=[(1000, 300, 0), (2000, 300, 1.6)])   # the last airlock, two saucers
    L.ring_gap(2000, path=((700, 420),))
    L.shooting_star(1500)
    L.gap(300)
    L.finish(1100)
    return L


def level_6():
    L = SpaceLevel(6, "Space Station", 0.7)   # inside the cosy space station: dark corridors, moving walkways, pistons
    L.flat(1600, crates=[(800, 260, 2, False)], coins=(330, 450))
    L.gap(380)
    L.flat(1400, flag=150, dark=7400, lamps=(600, 1200))  # into the station: the first dark corridor
    L.conveyor(2200, 230, lamps=(300, 1900), slimes=[(1100, 80)])   # TWIST: a moving walkway, with her
    L.flat(1800, crushers=[900], lamps=(400, 1400), coins=(300, 1500))       # TWIST: a piston slamming down
    L.flat(1300, holes=[650], lamps=(200, 1100))
    L.ring_gap(1600)                                      # (the rings glow in the dark)
    L.flat(1300, milk=600, lamps=(300, 1000))             # out of the dark
    L.up(340, 1300, hedgehogs=[(800, 120)])
    L.down(340, 1400, flag=150)
    L.falling_row(3, gap=200)
    L.flat(1700, saucers=[(950, 300, 0)], coins=(500, 950, 1400))
    L.flat(1400, flag=150, dark=8600, lamps=(600, 1200))  # the long corridor: the yarn inside
    L.conveyor(2200, -230, lamps=(300, 1900), slimes=[(1100, 80)])  # a walkway against her
    L.flat(2000, crushers=[700, 1300], lamps=(300, 1000, 1700), coins=(1000, 1800))     # two pistons
    L.sky_route(3000, low={"holes": [1500]}, coins=7, yarn=True)   # the yarn up high, a black hole below
    L.flat(1300, lamps=(300, 1000), coins=(650,))
    L.flat(1300, milk=900)
    L.gap(500)
    L.flat(1400, flag=150, crates=[(800, 260, 3, False)])
    L.planks(3)
    L.flat(1400, flag=150, dark=6400, lamps=(600, 1200))  # the last corridor
    L.conveyor(2000, 260, lamps=(300, 1700), saucers=[(1000, 300, 0)])   # a fast walkway, a saucer overhead
    L.flat(1800, crushers=[600, 1200], lamps=(300, 900, 1500), coins=(900, 1600))
    L.flat(1300, coins=(400, 900), lamps=(250, 1050))
    L.ring_gap(2000, path=((700, 420),))
    L.shooting_star(1500)
    L.gap(300)
    L.finish(1100)
    return L


def level_7():
    L = SpaceLevel(7, "Asteroid Drift", 0.7)   # drifting through the asteroid field: the screen moves on its own
    L.flat(1600, crates=[(800, 260, 2, False)], coins=(330, 450))
    L.gap(380)
    L.flat(1400, slimes=[(800, 80)])
    L.flat(1300, flag=150, milk=900)
    L.scroll_begin()                                      # TWIST: the drift — keep moving
    L.flat(1000, coins=(300, 700))
    L.gap(400)
    L.flat(900, coins=(450,))
    L.falling_row(3, gap=200)
    L.flat(1300, holes=[700])                             # a black hole on the way: stay on the ground
    L.gap(450)
    L.flat(900, coins=(300, 600))
    L.crumble_bridge(3)
    L.flat(1400, coins=(400, 900))
    L.scroll_end()
    L.ring_gap(2000, path=((700, 420),))
    L.flat(1400, coins=(800,), _busy=[1400])               # (a calm landing after the rings: no extra slime)
    L.up(340, 1300, hedgehogs=[(800, 120)])
    L.down(340, 1400, flag=150)
    L.flat(1700, saucers=[(950, 300, 0)], coins=(500, 950, 1400))
    L.planks(3)
    L.flat(1400, flag=150, crates=[(800, 260, 3, False)])
    L.sky_route(3000, low={"slimes": [(1300, 80)]}, coins=7, yarn=True)   # the yarn up high
    L.flat(1300, flag=150, milk=900)
    L.scroll_begin()                                      # the long drift: faster
    L.flat(1000, coins=(300, 700))
    L.falling_row(4, gap=200)
    L.flat(1100, slimes=[(700, 60)])
    L.gap(500)
    L.flat(1300, holes=[700])
    L.gap(420)
    L.flat(900, coins=(300, 600))
    L.falling_row(3, gap=200)
    L.flat(800, coins=(400,))
    L.crumble_bridge(3)
    L.flat(900, coins=(450,))
    L.scroll_end(speed=330.0)
    L.flat(1400, coins=(700,))
    L.ring_gap(2400, path=((500, 420), (1300, 300)))
    L.shooting_star(1500)
    L.gap(300)
    L.finish(1100)
    return L


def level_8():
    L = SpaceLevel(8, "Solar Wind", 0.7)   # the solar wind: gusts of star dust push her, black holes pull — everything mixed
    L.flat(1600, crates=[(800, 260, 2, False)], coins=(330, 450))
    L.gap(380)
    L.flat(2400, wind=(2400, -260), slimes=[(1200, 80)], coins=(600, 1800))   # TWIST: a headwind of star dust
    L.flat(1400, flag=150, milk=900)
    L.flat(2400, wind=(2400, 230), holes=[1200])          # a tailwind pushing her under a black hole
    L.flat(1200, coins=(600,))
    L.ring_gap(2000, path=((700, 420),))
    L.flat(1400, coins=(800,), _busy=[1400])
    L.up(340, 1300, hedgehogs=[(800, 120)])
    L.down(340, 1400, flag=150)
    L.falling_row(4, gap=200)
    L.flat(1700, saucers=[(950, 300, 0)], coins=(500, 950, 1400))
    L.flat(2600, wind=(2600, -280), saucers=[(1300, 300, 0.8)], coins=(500, 2100))   # a headwind under a saucer
    L.gap(480)
    L.flat(1400, flag=150, crates=[(800, 260, 3, False)])
    L.sky_route(3000, low={"holes": [1500]}, coins=7, yarn=True)   # the yarn up high, a black hole below
    L.flat(1300, flag=150, milk=900)
    L.conveyor(2200, -230, slimes=[(1100, 80)])
    L.flat(1800, crushers=[900], coins=(300, 1500))
    L.planks(3)
    L.flat(1400, flag=150, coins=(600, 900))
    L.flat(2600, wind=(2600, 250), holes=[900, 1800])     # the last gust: a tailwind, two black holes
    L.flat(1200, coins=(600,))
    L.ring_gap(2400, path=((500, 420), (1300, 300)))
    L.shooting_star(1500)
    L.gap(300)
    L.finish(1100)
    return L


def level_9():
    L = SpaceLevel(9, "The Big Comet", 0.65)   # the hardest and longest: onto the big comet, its Star Slime waiting at the end
    L.flat(1600, crates=[(800, 260, 2, False)], coins=(330, 450))
    L.gap(420)
    L.flat(1700, saucers=[(950, 300, 0)], coins=(500, 950, 1400))
    L.ring_gap(2400, path=((500, 420), (1300, 300)))
    L.flat(1400, flag=150, milk=900, _busy=[1400])
    L.hole_row(3, gap=850)
    L.falling_row(5, gap=200)
    L.flat(1700, slimes=[(1000, 80)])
    L.up(380, 1300, hedgehogs=[(800, 120)])
    L.down(380, 1400, flag=150)
    L.flat(2400, wind=(2400, -260), holes=[1200], coins=(500, 1900))   # a headwind under a black hole
    L.gap(500)
    L.flat(1500, coins=(600, 1000))
    L.flat(1400, flag=150, dark=6400, lamps=(600, 1200))  # through the comet's dark heart
    L.conveyor(2200, 230, lamps=(300, 1900), slimes=[(1100, 80)])
    L.flat(1800, crushers=[700, 1200], lamps=(300, 1000, 1600), coins=(950,))
    L.flat(1300, holes=[650], lamps=(200, 1100))
    L.flat(1300, milk=600, lamps=(300, 1000))
    L.sky_route(3000, low={"saucers": [(1500, 400, 0)]}, coins=7, yarn=True)   # the yarn up high, a saucer below
    L.flat(1300, flag=150, coins=(600, 900))
    L.scroll_begin()                                      # the comet's tail: a fast drift
    L.flat(1000, coins=(300, 700))
    L.falling_row(4, gap=200)
    L.flat(1300, holes=[700])
    L.gap(480)
    L.flat(1400, coins=(400, 900))
    L.scroll_end(speed=330.0)
    L.ring_gap(2800, path=((500, 460), (1200, 260), (1900, 440)))
    L.flat(1400, coins=(800,), _busy=[1400])
    L.guardian_arena()                                    # TWIST: the guardian — the Star Slime
    L.gap(300)
    L.finish(1100)
    return L


def level_10():
    # owners, 28 Dec 2026: the finale is the world's FINAL EXAM — the hardest and longest, everything at full
    # strength, two guardians (the final one tougher), and still the walk home and the hug at the very end
    L = SpaceLevel(10, "Observatory Home", 0.65)
    L.flat(1600, crates=[(800, 260, 3, False)], coins=(330, 450))
    L.gap(480)
    L.flat(1700, saucers=[(950, 300, 0)], coins=(500, 950, 1400))
    L.hole_row(3, gap=850)
    L.ring_gap(2400, path=((500, 420), (1300, 300)))
    L.flat(1400, flag=150, milk=900, _busy=[1400])
    L.falling_row(5, gap=200)
    L.flat(1800, slimes=[(1350, 80)], hedgehogs=[(750, 100)])
    L.up(380, 1300, hedgehogs=[(800, 120)])
    L.down(380, 1400, flag=150)
    L.flat(2600, wind=(2600, -280), holes=[900, 1800], coins=(500, 2200))   # a headwind under two black holes
    L.gap(520)
    L.flat(1500, coins=(600, 1000))
    L.gate_run(2800, saucers=[(1400, 300, 0.8)])          # race an airlock under a saucer
    L.flat(1400, flag=150, milk=900)
    L.guardian_arena()                                    # the first guardian, halfway
    L.conveyor(2200, -230, slimes=[(1100, 80)])
    L.flat(1800, crushers=[700, 1200], coins=(950,))
    L.sky_route(3000, low={"holes": [1500]}, coins=7, yarn=True)   # the last Golden Yarn, a black hole below
    L.flat(1300, flag=150, milk=600)
    L.scroll_begin()                                      # a last fast drift
    L.flat(1000, coins=(300, 700))
    L.falling_row(4, gap=200)
    L.flat(1300, holes=[700])
    L.gap(480)
    L.flat(1100, slimes=[(700, 60)])
    L.falling_row(3, gap=200)
    L.flat(1400, coins=(400, 900))
    L.scroll_end(speed=330.0)
    L.ring_gap(2800, path=((500, 460), (1200, 260), (1900, 440)))
    L.flat(1400, coins=(800,), _busy=[1400])
    L.flat(2400, wind=(2400, 250), saucers=[(1200, 250, 0)], coins=(600, 1800))
    L.guardian_arena(pace=0.85, heart=True)       # the final guardian: quicker (3 hits, owners 29 Dec)
    L.gap(300)
    L.finish(1800, coins=(150, 300, 450, 600, 750, 900, 1050, 1200))   # then the walk home to the observatory
    return L


LEVELS = {1: level_1, 2: level_2, 3: level_3, 4: level_4, 5: level_5, 6: level_6, 7: level_7, 8: level_8, 9: level_9,
          10: level_10}

if __name__ == "__main__":
    if sys.argv[1:] == ["demo"]:
        demo().write()
    else:
        for n, make in sorted(LEVELS.items()):
            make().write()
