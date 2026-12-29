"""Builds World 6 "Moonlight Night" levels (owners' plan, plan.md §14.8) with World 4's tools
(build_world4.py, ice-free pieces only: hills, sky routes, ledge hops, planks / bobbers, crumbling
tiles, crates, hedgehogs, falling cones) on the meadow ground in the NIGHT look (level theme "night":
the night background and music, moonlit ground, glowing slimes and mushrooms, lantern checkpoints),
plus World 6's own pieces:

  moonbeams(n, ...)  a pond crossed on n MOONBEAM platforms (solid moonlight, a short hop apart,
                 level with the shore): solid -> flicker (the warning, still solid) -> gone -> solid.
                 `wave` s later per beam makes a row that comes and goes one after another;
                 `always_on` to meet them gently.
  flat(..., bats=[(x, height)], fireflies=[(x, height)], dark=width)
                 bats asleep `height` px above the ground (they wake when she comes below, swoop
                 down in a curve, fly back); firefly swarms; a DARKER STRETCH from the segment start.
  moonbeam_stairs(n, step=..., yarn=...)
                 a river crossed on a STAIRCASE of moonbeams: n steps up (each `step` px higher), a
                 top beam, n steps back down to the far shore (2n + 1 beams, a short hop apart)
  bat_bridge(length, bats=[x, ...], low=..., coins=..., yarn=...)
                 a long wooden bridge high above the floor (a step, then the walkway): bats sleep
                 under it. Up on the bridge she passes safely (they only wake for her below); the
                 floor route under them has its own coins (and maybe the yarn), but the bats swoop.
  crumble_bridge(n)  World 4's thin ice → crumbling moonstone

Harder than World 5 (owners: "each level way harder"): ~32k px (6-1) → ~42k (6-9), a lantern
(checkpoint) about every 7-8k px, milk about every 8k. ONE AT A TIME: each level's recipe is added here
only when it's designed, checked and played. Then: tools/make_level_data.gd (catalog) and the fairness
+ play-through tests (dev/m1_fairness_test.gd, dev/m1_levels_test.gd -- w6_01).
Run:  python tools/levels/build_world6.py
"""
from build_world1 import RES as BASE_RES
from build_world4 import SnowLevel

BEAM_W, BEAM_GAP = 260, 120   # a moonbeam's width, and the water between beams (a short hop, like thin ice)
BRIDGE = 420        # bat bridge: the high walkway is this far above the floor (a step of 200, then 220)
BAT_HANG = 340      # bats hang just under it (their body's middle this far above the floor)
BAT_REACH = 450     # px either side: the cat on the floor this close wakes a bat
BAT_DEPTH = 260     # its swoop dips to ~80 px above the floor: jump it, stomp it, or let it pass


class NightLevel(SnowLevel):
    CRATE_LOOK = "crate"   # wooden crates (moonlit)
    CRUMBLE_LOOK = "ice"   # pale cracked slabs: crumbling moonstone in the moonlight
    RES = {
        **{k: v for k, v in SnowLevel.RES.items() if k != "penguin"},
        "slime": BASE_RES["slime"],   # green slimes: they glow at night
        "bat": ("PackedScene", "res://scenes/actors/enemies/bat.tscn"),
        "moonbeam": ("PackedScene", "res://scenes/objects/moonbeam.tscn"),
        "fireflies": ("PackedScene", "res://scenes/objects/firefly_swarm.tscn"),
        "dark": ("PackedScene", "res://scenes/objects/dark_zone.tscn"),
        "heart": ("PackedScene", "res://scenes/objects/heart_pickup.tscn"),
        "yarnball": ("PackedScene", "res://scenes/objects/yarn_ball_pickup.tscn"),
        "falling": ("PackedScene", "res://scenes/objects/falling_platform.tscn"),
        "wind": ("PackedScene", "res://scenes/objects/wind_zone.tscn"),
        "crusher": ("PackedScene", "res://scenes/objects/crusher.tscn"),
        "gate": ("PackedScene", "res://scenes/objects/gate.tscn"),
        "conveyor": ("PackedScene", "res://scenes/objects/conveyor.tscn"),
        "chase": ("PackedScene", "res://scenes/objects/rising_liquid.tscn"),
        "scroll": ("PackedScene", "res://scenes/objects/auto_scroll.tscn"),
        "guardian": ("PackedScene", "res://scenes/actors/enemies/guardian.tscn"),
        "star": ("PackedScene", "res://scenes/objects/shooting_star.tscn"),
        "flock": ("PackedScene", "res://scenes/objects/bat_flock.tscn"),
        "switch": ("PackedScene", "res://scenes/objects/gate_switch.tscn"),
    }

    def __init__(self, number, name, energy):
        super(SnowLevel, self).__init__(number, name, energy)   # ForestLevel's set-up...
        self.world, self.theme = 6, "night"                      # ...in World 6's moonlit night

    TOUGH = True        # owners, 27 Dec 2026: enemies really patrol, and empty stretches get one more
    PATROL_MAX = 250    # px each way a slime may walk (was 60-80)
    LAND_ROOM = 350     # px a slime's path keeps clear after where she may land (World 8's floaty jumps: more)

    def _tough(self, length, kw, busy):
        """Slimes walk as far as their stretch allows (fairness margins kept: 350 px after where she may
        land, 250 px before an edge, room between hazards), and a long stretch with nothing on it gets a
        slime of its own."""
        others = [sx for sx, _ in kw.get("spikes", ())] + [hx for hx, _ in kw.get("hedgehogs", ())] \
            + [c[0] for c in kw.get("cones", ())] + list(busy)
        slimes = list(kw.get("slimes", ()))
        empty = not slimes and not others and "flag" not in kw and "yarn" not in kw
        if empty and length >= 1200 and not getattr(self, "_finishing", False):
            slimes = [(length // 2, 60)]
        wide = []
        for i, (sx, patrol) in enumerate(slimes):
            room = min(sx - 50 - self.LAND_ROOM, length - sx - 50 - 250)
            for o in others + [s for j, (s, _) in enumerate(slimes) if j != i]:
                room = min(room, (abs(o - sx) - 300 - 100) // 2)
            wide.append((sx, max(patrol, min(self.PATROL_MAX, room))))
        if slimes:
            kw["slimes"] = wide

    def finish(self, *a, **kw):
        self._finishing = True
        super().finish(*a, **kw)

    def _flyer(self, x, y, reach, time=2.4):
        """A patrolling flyer (a bat that flaps back and forth; World 7: an ember bat)."""
        self._obj("bat", x, y, patrol_range=float(reach), patrol_time=float(time), ember=self.world == 7)

    def _obj(self, kind, x, y, **props):
        super()._obj(kind, x, y, **props)
        if kind == "yarn" and self.TOUGH and not getattr(self, "_heart_done", False):
            self._heart_done = True   # one heart per level, in a hard spot: just before the Golden Yarn
            super()._obj("heart", x - 260, y + 40)

    def gap(self, width):
        """Every other pit gets a flyer patrolling over it at jump height: time the jump."""
        x = self.x
        super().gap(width)
        if self.TOUGH:
            self._gaps = getattr(self, "_gaps", 0) + 1
            if self._gaps % 2 == 1 and not getattr(self, "_finishing", False) and not getattr(self, "_no_flyer", False):
                self._pit_flyers = getattr(self, "_pit_flyers", []) + [(x, width, self.h)]

    def write(self):
        # a pit's flyer only where the far side is level ground (a step up would put her landing in its
        # path): decided now, when the ground after each pit is known
        for x, width, h in getattr(self, "_pit_flyers", []):
            after = [b for b in self.blocks if abs(b[0] - (x + width)) < 2 and not b[4]]
            if after and after[0][1] == h and after[0][2] >= 400:
                self._flyer(x + width // 2, h - 250, 380, 3.0)   # wide and slow over a pit: its turns are past the jump, a fair window
        self._pit_flyers = []
        return super().write()

    def flat(self, length, bats=(), fireflies=(), dark=None, heart=None, wind=None, crushers=(), _busy=(), **kw):
        """heart: (x, height) a heart pickup (only in hard spots); wind: (width, strength px/s) a
        wind-gust stretch starting here (minus = a headwind)."""
        x, h = self.x, self.h
        for cx in crushers:   # TWIST: crushers hanging over the path (a coin under each, for a brave dash)
            self._obj("crusher", x + cx, h, look="basalt" if self.world == 7 else "moon")
            self.coins((x + cx, h - 60))
        _busy = list(_busy) + list(crushers)
        if wind is not None:
            self._obj("wind", x, h, width=float(wind[0]), strength=float(wind[1]),
                      look="ash" if self.world == 7 else ("stardust" if self.world == 8 else "leaves"))
        if self.TOUGH:
            self._tough(length, kw, list(_busy) + [bx for bx, _ in bats])
            # a yarn ball to throw before every other stretch with enemies on it (owners, 27 Dec 2026)
            if (kw.get("slimes") or kw.get("hedgehogs")) and length >= 1000 and not getattr(self, "_finishing", False):
                self._armed = getattr(self, "_armed", 0) + 1
                if self._armed % 2 == 1 and x > 1000:   # (not at the very start: she starts with 3 now)
                    self._obj("yarnball", x + 140, h - 70)
            # every other stretch with a slime gets a flyer above it (jumping the slime gets harder:
            # squish it, or time the jump)
            if kw.get("slimes") and length >= 1300 and not getattr(self, "_finishing", False):
                self._slimy = getattr(self, "_slimy", 0) + 1
                if self._slimy % 2 == 0:
                    sx = kw["slimes"][0][0]
                    self._flyer(x + sx, h - 220, min(300, max(150, length // 2 - 300)))
        if heart is not None:
            self._obj("heart", x + heart[0], h - heart[1])
        for bx, height in bats:
            self._obj("bat", x + bx, h - height, trigger_reach=float(BAT_REACH), swoop_depth=float(BAT_DEPTH))
            self.coins((x + bx, h - height + 120))   # a coin under it: grab it when it's flown past
        for fx, height in fireflies:
            self._obj("fireflies", x + fx, h - height)
        if dark is not None:
            self._obj("dark", x, h, width=float(dark))
        super().flat(length, **kw)

    def moonbeams(self, n, on=5.0, warn=1.2, off=1.2, wave=0.0, always_on=False, start=0.0):
        """A pond crossed on n moonbeams level with the shore, a short hop apart."""
        assert self.h == 900
        width = BEAM_GAP + n * BEAM_W + (n - 1) * BEAM_GAP + BEAM_GAP
        self._obj("water", self.x, self.h + 100, width=float(width))
        for i in range(n):
            cx = self.x + BEAM_GAP + BEAM_W // 2 + i * (BEAM_W + BEAM_GAP)
            props = {"width": float(BEAM_W)}
            if always_on:
                props["always_on"] = True
            else:
                props.update(on_time=float(on), warn_time=float(warn), off_time=float(off),
                             offset=round(-(start + i * wave), 2))   # each one a little later
            self._obj("moonbeam", cx, self.h, **props)
            self.coins((cx, self.h - 110))
        self.x += width

    def moonbeam_stairs(self, n, step=110, on=5.0, warn=1.2, off=1.2, wave=0.5, yarn=False):
        """A river crossed on 2n + 1 moonbeams: up n steps, the top one, down n steps to the far shore."""
        assert self.h == 900 and step <= 160
        beams = 2 * n + 1
        width = BEAM_GAP + beams * BEAM_W + (beams - 1) * BEAM_GAP + BEAM_GAP
        self._obj("water", self.x, self.h + 100, width=float(width))
        for i in range(beams):
            cx = self.x + BEAM_GAP + BEAM_W // 2 + i * (BEAM_W + BEAM_GAP)
            top = self.h - step * (n - abs(n - i))   # 0, step, 2 step ... n step ... 0
            self._obj("moonbeam", cx, top, width=float(BEAM_W), on_time=float(on), warn_time=float(warn),
                      off_time=float(off), offset=round(-i * wave, 2))
            self.coins((cx, top - 110))
            if yarn and i == n:
                self._obj("yarn", cx, top - 230)
        self.x += width

    def bat_bridge(self, length, bats=(), low=None, coins=5, yarn=False):
        x, h = self.x, self.h
        bats = sorted(bats)
        # fair-play: between two bats there's always a safe spot (out of both wake zones) to wait in
        assert all(b - a >= 2 * BAT_REACH + 400 for a, b in zip(bats, bats[1:])), "bats too close together"
        self.bridges = getattr(self, "bridges", 0) + 1
        tag = f"Bridge{self.bridges}"
        self.tags[len(self.blocks)] = f"{tag}_Step"
        self._block(x + 150, h - 200, 220, 40, True)               # a mossy step up (one-way)
        start, end = x + 450, x + length - 250
        self.tags[len(self.blocks)] = f"{tag}_Walk"
        self._block(start, h - BRIDGE, end - start, 40, True)      # the long high walkway
        step = (end - start) / max(coins, 1)
        self.coins(*[(round(start + 100 + i * step), h - BRIDGE - 80) for i in range(coins)])
        if yarn:
            self._obj("yarn", end - 120, h - BRIDGE - 120)
        low = dict(low or {})
        low["bats"] = [(bx, BAT_HANG) for bx in bats]
        self.flat(length, **low)

    def shooting_star(self, length=1500, **kw):
        """A SHOOTING STAR: it streaks down ahead of her and showers bonus coins on this flat (no danger)."""
        self._obj("star", self.x + 150, self.h)
        self.flat(length, _busy=[150, 700, 1100], **kw)

    def guardian_arena(self, arena=2200, hits=3, pace=1.0, heart=False):
        """The level 9 GUARDIAN: a flag and three yarn balls, then an arena (walls close behind her) with
        the world's big slime in its middle; beat it (3 hits while it's dizzy) and the way on opens.
        A level 10's final guardian: hits=5, pace 0.85 (a bit quicker), a heart before the arena."""
        self.flat(900, flag=150, coins=(400,))
        for i in range(3):
            self._obj("yarnball", self.x - 600 + i * 150, self.h - 70)
        if heart:
            self._obj("heart", self.x - 250, self.h - 120)
        x, h = self.x, self.h
        length = arena + 400
        self._obj("guardian", x + length // 2, h, arena=float(arena), hits_needed=hits, pace=float(pace),
                  look={7: "magma", 8: "star"}.get(self.world, "moon"))
        self.flat(length, _busy=[length // 2])

    def scroll_begin(self):
        """A twist, the AUTO-SCROLL ride: from here to scroll_end() the screen's edge moves on by itself
        (no waiting: only pieces you can keep moving through — gaps, crumbling / falling rows, enemies)."""
        self._scroll = (self.x, self.h)

    def scroll_end(self, speed=300.0):
        x0, h0 = self._scroll
        self._obj("scroll", x0, h0, width=float(self.x - x0), speed=float(speed), look="lava" if self.world == 7 else "moon")

    def flock_begin(self):
        """A twist, THE BAT FLOCK CHASE: from here to flock_end() a swarm of bats sweeps in from behind —
        keep running (like the auto-scroll: only pieces you can keep moving through; a flag just before)."""
        self._flock = (self.x, self.h)
        self._no_flyer = True   # no bats over its pits: the swarm is enough

    def flock_end(self, speed=380.0):
        x0, h0 = self._flock
        self._no_flyer = False
        self._obj("flock", x0, h0, width=float(self.x - x0), speed=float(speed))

    def chase_begin(self):
        """A twist, THE CHASE: everything built until chase_end() is a climb with lava / flood water rising
        behind her (it starts when she gets here; put a flag just before)."""
        self._chase = (self.x, self.h, len(self.blocks))

    def chase_end(self, speed=85.0):
        x0, h0, first = self._chase
        tops = [b[1] for b in self.blocks[first:] if not b[4]]   # the solid ground she climbs to
        self._obj("chase", x0, h0, width=float(self.x - x0), base=float(h0 + 160), top=float(min(tops) + 70),
                  speed=float(speed), look="lava" if self.world == 7 else "water")

    def conveyor(self, length, speed=230, **kw):
        """A twist: a stretch of CONVEYOR GROUND (a moving wooden belt set into the ground) carrying her
        `speed` px/s (+ = on, - = against her); the stretch's enemies (kw) ride along on the ground."""
        # it ends 350 px before the stretch does: firm ground for a proper run-up before whatever comes next
        # (the play-through found a pit right after a backward belt: jumping off it fell short)
        self._obj("conveyor", self.x + 80, self.h, width=float(length - 430), speed=float(speed))
        self.flat(length, **kw)

    def gate_run(self, length, slack=1.8, **kw):
        """A twist: a SWITCH near the start of a stretch and a GATE at its end: land on the switch (or hit
        it with yarn) and race to the gate before it shuts (open for the run at full speed + `slack` s);
        the stretch's own enemies (kw) are in the way."""
        x, h = self.x, self.h
        self._links = getattr(self, "_links", 0) + 1
        self._obj("switch", x + 250, h, link=self._links)
        self._obj("gate", x + length - 250, h, link=self._links, open_time=round((length - 500) / 380.0 + slack, 1))
        self.coins((x + 250, h - 180))
        self.flat(length, _busy=[250, length - 250], **kw)

    def falling_row(self, n, gap=130):
        """A twist: a pond crossed on n FALLING PLATFORMS (the world's ledge art) level with the shore,
        a short hop apart: each wobbles when she lands and drops 0.5 s later — keep hopping."""
        assert self.h == 900
        width = gap + n * BEAM_W + (n - 1) * gap + gap
        self._obj("water", self.x, self.h + 100, width=float(width))
        for i in range(n):
            cx = self.x + gap + BEAM_W // 2 + i * (BEAM_W + gap)
            self._obj("falling", cx, self.h, width=float(BEAM_W), theme=self.theme)
            self.coins((cx, self.h - 110))
        self.x += width

    def crumble_bridge(self, n):
        SnowLevel.thin_ice(self, n)

    def ice(self, *a, **kw):
        raise NotImplementedError("no ice at night")


def level_1():
    L = NightLevel(1, "Evening Stars", 0.8)   # dusk, the first stars: meet the moonbeams gently
    L.flat(1500, crates=[(700, 200, 2, False)], coins=(330, 450), fireflies=[(1100, 260)])
    L.moonbeams(2, always_on=True)                       # the first moonbeams: they never fade
    L.flat(1400, slimes=[(700, 80)])
    L.moonbeams(3, on=6.0, warn=1.5, off=1.0)            # now they come and go, all together: wait, then go
    L.shooting_star(1500)                                # TWIST: a shooting star — chase its bonus coins
    L.flat(1600, spikes=[(700, False)], fireflies=[(1200, 300)])
    L.flat(1400, flag=150, crates=[(800, 200, 3, False)])
    L.gap(240)
    L.hill(2, 150, 1000, slimes=[(500, 70)])
    L.moonbeams(3)                                       # the usual rhythm
    L.flat(1500, milk=300, crates=[(900, 200, 0, True)])
    L.shooting_star(1500)
    L.planks(2)
    L.flat(1400, flag=150, hedgehogs=[(850, 120)])
    L.flat(1300, mushroom=650, fireflies=[(650, 520)])
    L.moonbeams(4, wave=0.5)                             # a wave: each beam fades a little after the one before
    L.flat(1500, spikes=[(550, False), (1100, True)])
    L.sky_route(3000, low={"slimes": [(1300, 80)]}, coins=7, yarn=True)   # the yarn: up the crate stairs, over the stars
    L.flat(1300, flag=150, milk=900)
    L.bobbers(3)
    L.flat(1400, slimes=[(450, 60), (1060, 60)])
    L.crumble_bridge(2)                                  # crumbling moonstone
    L.shooting_star(1500)
    L.moonbeams(3, wave=0.4)
    L.flat(1300, coins=(400, 650, 900))
    L.gap(220)
    L.finish(1100)
    return L


def level_2():
    L = NightLevel(2, "Bat Bridge", 0.8)   # meet the bats, asleep under long high bridges
    L.flat(1500, crates=[(700, 200, 2, False)], coins=(330, 450), fireflies=[(1100, 300)])
    L.bat_bridge(2200, bats=[1100], low={"coins": (500, 1700)})   # the first bat, alone: watch it wake and swoop
    L.flat(1300, slimes=[(700, 80)])
    L.moonbeams(3)
    L.flat(1400, flag=150, spikes=[(900, False)])
    L.bat_bridge(3000, bats=[800, 2200], low={"coins": (300, 1500, 2700)})   # two bats: let one pass, then the next
    L.gap(240)
    L.flat(1500, milk=300, hedgehogs=[(1000, 120)])
    L.planks(3)
    L.flat(1300, flag=150, crates=[(800, 200, 3, False)])
    L.hill(2, 150, 1000, slimes=[(500, 70)])
    L.moonbeams(4, wave=0.5)
    L.flat(1400, flag=150, spikes=[(700, True)])
    L.bat_bridge(4200, bats=[700, 2100, 3500], coins=8,
                 low={"yarn": (2800, 150), "coins": (1400, 3950)})   # the long bat bridge: the yarn waits below, among the bats
    L.flat(1300, flag=150, milk=900)
    L.bobbers(3)
    L.flat(1200, coins=(300, 600, 900), fireflies=[(600, 320)])
    L.moonbeams(3, wave=0.4)
    L.flat(1000, flag=150, coins=(500, 750))
    L.flock_begin()                                      # TWIST: the bat flock chase — run!
    L.flat(900, coins=(300, 600))
    L.crumble_bridge(3)
    L.flat(1300, slimes=[(650, 70)], coins=(300, 1000))
    L.gap(220)
    L.flat(1100, coins=(400, 700))
    L.gap(200)
    L.flat(800)
    L.flock_end()
    L.finish(1100)
    return L


def level_3():
    L = NightLevel(3, "Moonlit Meadow", 0.8)   # full moon over the meadow: glowing mushrooms bounce her high
    L.flat(1500, crates=[(700, 200, 2, False)], coins=(330, 450), fireflies=[(1100, 300)])
    L.mushroom_up(380, 1300, coins=(400, 700, 1000))     # the first big bounce, up onto a moonlit hill
    L.down(190, 600)
    L.down(190, 1100, slimes=[(600, 80)])
    L.moonbeams(3)
    L.flat(1400, flag=150, mushroom=900)                 # a bonus mushroom: coins high up the column
    L.bat_bridge(3000, bats=[800, 2200], low={"coins": (300, 1500, 2700)})
    L.gap(240)
    L.flat(1500, milk=300, hedgehogs=[(1000, 120)])
    L.mushroom_up(400, 900, coins=(450,))                # mushroom stairs: two big bounces in a row...
    L.mushroom_up(400, 1300, yarn=(900, 160), fireflies=[(500, 250)])   # ...the yarn on the moonlit top
    L.down(200, 500)
    L.down(200, 500, coins=(250,))
    L.down(200, 500)
    L.down(200, 1000, slimes=[(550, 70)])
    L.moonbeams(4, wave=0.5)
    L.flat(1400, flag=150, spikes=[(700, True)])
    L.flat(1300, mushroom=350, hedgehogs=[(900, 120)])
    L.bat_bridge(4200, bats=[700, 2100, 3500], coins=8, low={"coins": (1400, 2800, 3950)})
    L.flat(1300, flag=150, milk=900)
    L.falling_row(4)                                     # TWIST: falling moonstone platforms, keep hopping
    L.flat(600, coins=(300,))
    L.bobbers(3)
    L.flat(1200, coins=(300, 600, 900), mushroom=900)
    L.mushroom_up(380, 1000, coins=(300, 600))           # one last high hill before home
    L.down(190, 500)
    L.down(190, 1000, slimes=[(500, 70)])
    L.crumble_bridge(3)
    L.flat(1300, spikes=[(650, False)])
    L.falling_row(5)                                     # a longer row of falling platforms
    L.flat(1000, coins=(300, 600))
    L.gap(220)
    L.finish(1100)
    return L


def level_4():
    L = NightLevel(4, "Firefly Wood", 0.8)   # into the dark wood: the first darker stretches, fireflies light the way
    L.flat(1500, crates=[(700, 200, 2, False)], coins=(330, 450), fireflies=[(1100, 300)])
    L.moonbeams(3)
    L.flat(1400, slimes=[(700, 80)])
    L.flat(1400, flag=150, dark=5300, fireflies=[(900, 300)])   # into the wood: it gets dark (a lantern to start)
    L.flat(1300, slimes=[(600, 80)], fireflies=[(200, 250), (1000, 300)])
    L.conveyor(2000, -230, slimes=[(1000, 80)], fireflies=[(500, 280), (1500, 280)])   # TWIST: moving walkways in the dark (against her)
    L.gap(240)
    L.flat(1300, spikes=[(700, False)], fireflies=[(300, 280), (1100, 280)])
    L.flat(1300, hedgehogs=[(700, 120)], fireflies=[(400, 300)])
    L.flat(1300, milk=500, crates=[(900, 200, 3, False)])      # out of the dark
    L.planks(3)
    L.flat(1300, flag=150, coins=(600, 900))
    L.bat_bridge(3000, bats=[800, 2200], low={"coins": (300, 1500, 2700)})
    L.mushroom_up(380, 1000, coins=(300, 600))
    L.down(190, 500)
    L.down(190, 1000, slimes=[(550, 70)])
    L.flat(1400, flag=150, dark=7700, fireflies=[(900, 300)])   # the deep wood: the longest dark stretch, the yarn inside
    L.moonbeams(3)
    L.flat(1300, slimes=[(700, 70)], fireflies=[(300, 280), (1000, 280)])
    L.conveyor(1800, 260, fireflies=[(900, 300)], spikes=[(1300, False)])   # a fast one carrying her on — spikes at its end
    L.crumble_bridge(2)
    L.flat(1300, yarn=(800, 160), fireflies=[(400, 300), (1100, 260)])
    L.flat(1300, hedgehogs=[(700, 120)], fireflies=[(200, 300), (1100, 300)])
    L.flat(1300, flag=150, milk=900)                            # out again: a lantern and milk
    L.bobbers(3)
    L.flat(1200, coins=(300, 600, 900), fireflies=[(600, 320)])
    L.bat_bridge(2400, bats=[1200], low={"coins": (500, 1900)})
    L.moonbeams(4, wave=0.5)
    L.flat(1300, spikes=[(650, True)])
    L.flat(1000, coins=(300, 600))
    L.gap(220)
    L.finish(1100)
    return L


def level_5():
    L = NightLevel(5, "Lantern Village", 0.8)   # the sleeping village: crates to bump everywhere, high routes over the roofs
    L.flat(1500, crates=[(500, 200, 1, False), (604, 200, 3, False), (708, 200, 1, False)], coins=(330,),
           fireflies=[(1100, 300)])
    L.flat(1300, slimes=[(700, 80)])
    L.sky_route(2800, low={"slimes": [(1300, 80)]}, coins=7)   # the first way up: crate stairs to the roof walks
    L.moonbeams(3)
    L.flat(1400, flag=150, crates=[(700, 200, 2, False), (804, 200, 0, True)])
    L.hill(2, 150, 1000, crates=[(500, 200, 3, False)])       # a crate up on the rooftop
    L.bat_bridge(3000, bats=[800, 2200], low={"coins": (300, 1500, 2700)})
    L.gate_run(2200, slimes=[(1100, 80)])                     # TWIST: switch gates across the village streets
    L.gap(240)
    L.flat(1500, milk=300, crates=[(900, 200, 2, False), (1004, 200, 2, False), (1108, 200, 2, False)])
    L.flat(1300, flag=150, hedgehogs=[(850, 120)])
    L.sky_route(3400, low={"hedgehogs": [(1200, 120)], "slimes": [(2500, 70)]}, coins=8, yarn=True)   # the long roof walk: the yarn up there
    L.flat(1300, flag=150, milk=900)
    L.gate_run(2600, hedgehogs=[(900, 100)], slimes=[(1800, 80)])   # a longer race, two in the way
    L.planks(3)
    L.flat(1300, crates=[(400, 200, 3, False), (900, 200, 1, False)], fireflies=[(650, 320)])
    L.moonbeams(4, wave=0.5)
    L.flat(1400, flag=150, spikes=[(700, True)])
    L.bat_bridge(4200, bats=[700, 2100, 3500], coins=8, low={"coins": (1400, 2800, 3950)})
    L.flat(1200, crates=[(600, 200, 2, False)])
    L.crumble_bridge(3)
    L.flat(1300, slimes=[(650, 70)], fireflies=[(300, 300)])
    L.sky_route(2400, coins=6)                                  # one more roof walk, the village's last lanterns
    L.flat(1000, coins=(300, 600))
    L.gap(220)
    L.finish(1100)
    return L


def level_6():
    L = NightLevel(6, "Owl Hollow", 0.8)   # the owls' tall trees: climb them, mind the falling pinecones, bats in the branches
    L.flat(1500, crates=[(700, 200, 2, False)], coins=(330, 450), fireflies=[(1100, 300)])
    L.flat(1600, cones=[(500, 0, 0), (1100, 0, 0.6)])      # pinecones drop from the owl trees: watch the shadow
    L.moonbeams(3)
    L.flat(1400, flag=150, slimes=[(900, 80)])
    L.tree_climb(360, 900, coins=(300, 450, 600))           # the first tall tree
    L.down(180, 500)
    L.down(180, 1100, hedgehogs=[(650, 120)])
    L.bat_bridge(3000, bats=[800, 2200], low={"coins": (300, 1500, 2700)})   # bats asleep in the branches
    L.flat(1500, milk=300, cones=[(700, 2.5, 0), (1200, 2.5, 1.2)])   # a pinecone grove: they fall on a rhythm
    L.gap(240)
    L.flat(1400, flag=150, hedgehogs=[(850, 120)])
    L.chase_begin()                                         # TWIST: the flood — dark water rising as you climb
    L.tree_climb(540, 600, coins=(300,))                    # the great owl tree...
    L.tree_climb(540, 900, coins=(300, 600))                # ...and higher still
    L.chase_end()
    L.flat(1000, cones=[(500, 2.4, 0)])                     # a pinecone up on top too
    L.down(180, 450)
    L.down(180, 450)
    L.down(180, 450)
    L.down(180, 450)
    L.down(180, 450)
    L.down(180, 900, slimes=[(500, 70)])
    L.canopy(3000, low={"hedgehogs": [(1100, 100)], "slimes": [(2100, 70)]}, coins=7, yarn=True)   # high in the branches: the yarn
    L.planks(3)
    L.flat(1300, flag=150, milk=900)
    L.moonbeams(4, wave=0.5)
    L.flat(1600, cones=[(400, 2.2, 0.4), (1000, 2.2, 1.5)], fireflies=[(700, 320)])
    L.bat_bridge(4200, bats=[700, 2100, 3500], coins=8, low={"coins": (1400, 2800, 3950)})
    L.flat(1300, flag=150, crates=[(700, 200, 3, False)])
    L.tree_climb(360, 800, coins=(300, 500))                # one more tree before home
    L.down(180, 500)
    L.down(180, 1000, hedgehogs=[(600, 100)])
    L.crumble_bridge(3)
    L.flat(1300, slimes=[(650, 70)])
    L.gap(220)
    L.finish(1100)
    return L


def level_7():
    L = NightLevel(7, "Moonbeam Steps", 0.8)   # staircases of moonbeams over the moonlit river
    L.flat(1500, crates=[(700, 200, 2, False)], coins=(330, 450), fireflies=[(1100, 300)])
    L.moonbeams(3)
    L.flat(1400, slimes=[(700, 80)])
    L.moonbeam_stairs(2)                                 # the first staircase: up two, over the top, down two
    L.flat(1400, flag=150, spikes=[(900, False)])
    L.bat_bridge(3000, bats=[800, 2200], low={"coins": (300, 1500, 2700)})
    L.flat(1500, milk=300, cones=[(800, 2.5, 0)])
    L.moonbeam_stairs(3)                                 # taller: seven beams
    L.flat(1400, flag=150, hedgehogs=[(850, 120)])
    L.mushroom_up(380, 1000, coins=(300, 600))
    L.down(190, 500)
    L.down(190, 1000, slimes=[(550, 70)])
    L.moonbeams(4, wave=0.5)
    L.flat(1300, milk=900, crates=[(400, 200, 3, False)])
    L.planks(3)
    L.flat(1300, flag=150, fireflies=[(700, 320)])
    L.scroll_begin()                                     # TWIST: the moonbeam stream carries the screen on
    L.flat(900, coins=(300, 600))
    L.falling_row(4)
    L.flat(1200, slimes=[(600, 60)])
    L.crumble_bridge(3)
    L.flat(800, coins=(400,))
    L.gap(230)
    L.flat(900, coins=(300, 600))
    L.falling_row(3)
    L.flat(700, coins=(350,))
    L.scroll_end()
    L.moonbeam_stairs(4, yarn=True)                      # the great staircase: nine beams, the yarn over the top one
    L.flat(1400, flag=150, cones=[(700, 2.4, 0.6)])
    L.bat_bridge(4200, bats=[700, 2100, 3500], coins=8, low={"coins": (1400, 2800, 3950)})
    L.flat(1200, milk=600)
    L.crumble_bridge(3)
    L.flat(1300, slimes=[(650, 70)])
    L.moonbeam_stairs(2, wave=0.4)                       # one last little staircase home
    L.flat(1000, coins=(300, 600))
    L.gap(220)
    L.finish(1100)
    return L


def level_8():
    L = NightLevel(8, "Cloudy Night", 0.8)   # clouds over the moon: darker, three dark stretches, everything mixed
    L.level_props["sky"] = "cloudy"
    L.flat(1500, crates=[(700, 200, 2, False)], coins=(330, 450), fireflies=[(1100, 300)])
    L.moonbeams(3)
    L.flat(1400, flag=150, dark=6000, fireflies=[(900, 300)])   # the first dark stretch: bats and moonbeams in the dark
    L.bat_bridge(3000, bats=[800, 2200], low={"coins": (300, 1500, 2700), "fireflies": [(1500, 260)]})
    L.moonbeams(4, wave=0.5)
    L.flat(1500, milk=500, cones=[(1000, 2.5, 0)])            # a gap in the clouds
    L.flat(2400, wind=(2400, -260), slimes=[(1200, 80)])      # TWIST: wind gusts blowing the clouds (a headwind)
    L.mushroom_up(380, 1000, coins=(300, 600))
    L.down(190, 500)
    L.down(190, 1000, slimes=[(550, 70)])
    L.flat(1400, flag=150, dark=7600, fireflies=[(900, 300)])   # the second: a moonbeam staircase in the dark
    L.flat(1300, slimes=[(700, 70)], fireflies=[(300, 280), (1000, 280)])
    L.moonbeam_stairs(3)
    L.flat(1300, cones=[(500, 2.4, 0), (1000, 2.4, 1.2)], fireflies=[(750, 320)])
    L.crumble_bridge(2)
    L.flat(1300, milk=900, crates=[(400, 200, 3, False)])     # out again
    L.planks(3)
    L.flat(1300, flag=150, hedgehogs=[(850, 120)])
    L.flat(2200, wind=(2200, 230), slimes=[(1100, 80)])       # a tailwind: careful, it pushes you on
    L.canopy(3000, low={"hedgehogs": [(1100, 100)], "slimes": [(2100, 70)]}, coins=7)
    L.flat(1400, flag=150, dark=6600, fireflies=[(900, 300)])   # the darkest: three bats, the yarn below them
    L.bat_bridge(4200, bats=[700, 2100, 3500], coins=8,
                 low={"yarn": (2800, 150), "coins": (1400, 3950), "fireflies": [(1400, 260), (2800, 300)]})
    L.moonbeams(3, wave=0.4)
    L.flat(1300, milk=600, fireflies=[(650, 320)])
    L.bobbers(3)
    L.flat(1000, coins=(300, 600))
    L.gap(220)
    L.finish(1100)
    return L


def level_9():
    L = NightLevel(9, "Midnight Run", 0.75)   # the hardest and darkest: two long dark stretches, few rests
    L.level_props["sky"] = "cloudy"
    L.flat(1500, crates=[(700, 200, 2, False)], coins=(330, 450), fireflies=[(1100, 300)])
    L.moonbeam_stairs(2)
    L.flat(1400, flag=150, dark=9800, fireflies=[(900, 300)])   # midnight: the first long dark stretch
    L.bat_bridge(3000, bats=[800, 2200], low={"coins": (300, 1500, 2700), "fireflies": [(1500, 260)]})
    L.moonbeams(4, wave=0.5)
    L.flat(1300, cones=[(450, 2.2, 0), (950, 2.2, 1.1)], fireflies=[(700, 320)])
    L.crumble_bridge(3)
    L.flat(1200, slimes=[(600, 80)], fireflies=[(200, 280), (1000, 280)])
    L.flat(1400, flag=150, milk=900)                            # a lantern and milk at last
    L.tree_climb(540, 900, coins=(300, 600))                    # a tall owl tree
    L.flat(1000, cones=[(500, 2.4, 0.3)])
    L.down(180, 450)
    L.down(180, 450)
    L.down(180, 900, hedgehogs=[(500, 80)])
    L.planks(3)
    L.flat(1400, flag=150, dark=10300, fireflies=[(900, 300)])  # the darkest hour: the great staircase, three bats, the yarn
    L.moonbeam_stairs(4)
    L.flat(1300, hedgehogs=[(700, 120)], fireflies=[(300, 300), (1100, 280)])
    L.bat_bridge(4200, bats=[700, 2100, 3500], coins=8,
                 low={"yarn": (2800, 150), "coins": (1400, 3950), "fireflies": [(1400, 260), (2800, 300)]})
    L.flat(1300, milk=600)                                      # out of the dark
    L.bobbers(3)
    L.flat(1300, flag=150, slimes=[(900, 70)])
    L.canopy(3000, low={"hedgehogs": [(1100, 100)], "slimes": [(2100, 70)]}, coins=7)
    L.moonbeams(3, wave=0.4)
    L.flat(1200, cones=[(600, 2.4, 0.8)])
    L.mushroom_up(380, 900, coins=(300, 600))
    L.down(190, 500)
    L.down(190, 900)
    L.guardian_arena()                                   # TWIST: the guardian — the Moon Slime
    L.gap(240)
    L.finish(1100)
    return L


def level_10():
    # owners, 28 Dec 2026: the finale is the world's FINAL EXAM — the hardest and longest, everything at full
    # strength, two guardians (the final one tougher), and still the dawn walk home and the hug at the end
    L = NightLevel(10, "Dawn Home", 0.7)
    L.level_props["sky"] = "dawn"
    L.flat(1500, crates=[(700, 200, 3, False)], coins=(330, 450), fireflies=[(1100, 300)])
    L.moonbeam_stairs(2)
    L.flat(1400, slimes=[(800, 80)])
    L.bat_bridge(3000, bats=[800, 2200], low={"coins": (300, 1500, 2700)})
    L.moonbeams(4, wave=0.5)
    L.flat(1300, cones=[(450, 2.2, 0), (950, 2.2, 1.1)])
    L.falling_row(4)
    L.flat(1400, flag=150, milk=900)
    L.tree_climb(540, 900, coins=(300, 600))              # a tall owl tree
    L.flat(1000, cones=[(500, 2.4, 0.3)])
    L.down(180, 450)
    L.down(180, 450)
    L.down(180, 900, hedgehogs=[(500, 80)])
    L.gate_run(2600, slimes=[(1300, 80)])                 # race the gate past a slime
    L.flat(1400, flag=150, milk=600)
    L.guardian_arena()                                    # the first guardian, halfway
    L.flat(2400, wind=(2400, -260), slimes=[(1200, 80)], coins=(600, 1800))   # a headwind
    L.flat(1400, flag=150, dark=8800, fireflies=[(900, 300)])   # the last dark hour before dawn
    L.moonbeam_stairs(4)
    L.flat(1300, hedgehogs=[(700, 120)], fireflies=[(300, 300), (1100, 280)])
    L.bat_bridge(4200, bats=[700, 2100, 3500], coins=8,
                 low={"yarn": (2800, 150), "coins": (1400, 3950), "fireflies": [(1400, 260), (2800, 300)]})   # the last Golden Yarn
    L.flat(1300, milk=600)                                # out of the dark
    L.crumble_bridge(3)
    L.flat(1300, flag=150, slimes=[(900, 70)])
    L.flat(1000, flag=150, coins=(500, 750))
    L.flock_begin()                                       # a last bat flock: run!
    L.flat(900, coins=(300, 600))
    L.crumble_bridge(3)
    L.flat(1300, slimes=[(650, 70)], coins=(300, 1000))
    L.gap(220)
    L.flat(1100, coins=(400, 700))
    L.flock_end()
    L.mushroom_up(380, 900, coins=(300, 600))
    L.down(190, 500)
    L.down(190, 900)
    L.guardian_arena(pace=0.85, heart=True)       # the final guardian: quicker (3 hits, owners 29 Dec)
    L.gap(240)
    L.finish(1800, coins=(150, 300, 450, 600, 750, 900, 1050, 1200))   # then the walk home as the sun comes up
    return L

LEVELS = [level_1, level_2, level_3, level_4, level_5, level_6, level_7, level_8, level_9, level_10]

if __name__ == "__main__":
    for make in LEVELS:
        make().write()
