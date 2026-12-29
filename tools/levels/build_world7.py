"""Builds World 7 "Ember Mountain" levels (owners' plan, plan.md §14.9) with World 6's tools
(build_world6.py: hills, sky routes, canopies, tree climbs, planks / bobbers -> obsidian rafts,
crumbling tiles, crates, hedgehogs, falling cones -> rocks, mushrooms, darker stretches) on World 7's own
ground (tiles/volcano) in the volcano look (level theme "volcano": the sunset volcano background, lava
for water, fire slimes, World 7's music), plus World 7's own pieces (added as they're built):
fire vents, ember hoppers, steam vents.

Harder than World 6: ~36k px (7-1) -> ~47k (7-9), a lantern about every 8k px, milk about every 9k,
start energy 0.75 from 7-3. ONE AT A TIME, like every world. Then tools/make_level_data.gd and the
fairness + play-through tests.
Run:  python tools/levels/build_world7.py   (python tools/levels/build_world7.py demo: a look-test level)
"""
import sys

from build_world1 import RES as BASE_RES
from build_world5 import DesertLevel
from build_world6 import NightLevel


class VolcanoLevel(NightLevel):
    CRATE_LOOK = "crate"
    CRUMBLE_LOOK = "basalt"      # ashy crumbling basalt, its cracks glowing
    RES = {
        **{k: v for k, v in NightLevel.RES.items() if k != "moonbeam"},   # bats only as flyers (ember bats)
        "slime": ("PackedScene", "res://scenes/actors/enemies/fire_slime.tscn"),
        "vent": ("PackedScene", "res://scenes/objects/fire_vent.tscn"),
        "ember": ("PackedScene", "res://scenes/actors/enemies/ember_hopper.tscn"),
        "steam": ("PackedScene", "res://scenes/objects/steam_vent.tscn"),
        "crystal": ("PackedScene", "res://scenes/objects/crystal_light.tscn"),
    }

    def __init__(self, number, name, energy):
        super().__init__(number, name, energy)
        self.world, self.theme = 7, "volcano"

    def _obj(self, kind, x, y, **props):
        if kind == "cone":   # World 7's falling hazard is a volcanic rock
            props.setdefault("look", "rock")
        super()._obj(kind, x, y, **props)

    def flat(self, length, vents=(), crystals=(), _busy=(), **kw):
        """vents: (x, offset s) fire vents on this stretch (rest 2 s, smoke 1 s, fire 1.5 s);
        crystals: x of glowing crystal clusters (light in the Crystal Cave's dark)."""
        kw.pop("dark", None)   # owners, 28 Dec 2026: the darker stretches belong to World 6 only (each world its own)
        x, h = self.x, self.h
        for cx in crystals:
            self._obj("crystal", x + cx, h)
        for vx, off in vents:
            self._obj("vent", x + vx, h, offset=float(-off))
            self.coins((x + vx, h - 330))   # a coin above the fire: for a brave jump over it
        super().flat(length, _busy=list(_busy) + [vx for vx, _ in vents], **kw)

    def vent_row(self, n, gap=380, wave=0.6, lead=500, tail=500, **kw):
        """n fire vents `gap` px apart on one stretch, each going off `wave` s after the one before
        (a wave of fire running along the row: wait for it to pass, then follow it)."""
        self.flat(lead + (n - 1) * gap + tail, vents=[(lead + i * gap, i * wave) for i in range(n)], **kw)

    def lava_pit(self, width=240, offset=0.0):
        """A small lava pit to jump (like gap()) with an EMBER HOPPER in its middle: wait for it to
        splash back in, then jump."""
        x = self.x
        self._no_flyer = True   # a hopper's pit is enough on its own
        self.gap(width)
        self._no_flyer = False
        self._obj("ember", x + width // 2, self.h + 100, offset=float(-offset))

    def steam_up(self, rise, length, **kw):
        """A steam vent 200 px before a cliff `rise` px high (too high to jump, up to 600): float up in
        the steam, then steer right onto the top."""
        assert 220 < rise <= 600
        self.flat(450, coins=(100,))
        self._obj("steam", self.x - 200, self.h, height=float(rise + 120))
        self.coins((self.x - 200, self.h - rise // 2), (self.x - 200, self.h - rise + 40))
        self.h -= rise
        self.flat(length, **kw)

    crumble_steps = DesertLevel.crumble_steps   # crumbling basalt steps up to a ledge (World 5's)
    ruins_down = DesertLevel.ruins_down         # and back down in steps

    def moonbeams(self, *a, **kw):
        raise NotImplementedError("moonbeams stay in World 6")

    def bat_bridge(self, *a, **kw):
        raise NotImplementedError("bats stay in World 6")


def demo():
    from pathlib import Path
    L = VolcanoLevel(0, "Volcano Look", 0.8)
    L.out_path = Path(__file__).resolve().parents[2] / "dev" / "volcano_demo.tscn"
    L.flat(1500, crates=[(700, 200, 2, False)], coins=(330, 450))
    L.gap(240)
    L.flat(1300, slimes=[(700, 80)], spikes=[(1100, False)])
    L.vent_row(4)                                         # a row of fire vents, going off one after another
    L.lava_pit(240)                                       # an ember hopper's pit
    L.steam_up(480, 900)                                  # a steam vent up a tall cliff
    L.down(240, 500)
    L.down(240, 600)
    L.planks(2)
    L.hill(2, 150, 1000, coins=(300, 600))
    L.flat(1300, cones=[(700, 2.4, 0)], bridge=(300, 400))
    L.crumble_bridge(2)
    L.flat(1200, mushroom=600)
    L.finish(900)
    return L


def level_1():
    L = VolcanoLevel(1, "Ember Trail", 0.8)   # the warm foothills: meet lava and the fire vents, gently
    L.flat(1500, crates=[(700, 200, 2, False)], coins=(330, 450))
    L.gap(220)                                            # the first lava: just a small pit to jump
    L.flat(1400, vents=[(800, 0)])                        # one fire vent alone: watch the smoke, then the fire
    L.flat(1300, slimes=[(700, 80)])
    L.planks(2)                                           # obsidian rafts over the lava
    L.flat(600, coins=(300,))
    L.falling_row(3)                                      # TWIST: falling obsidian platforms, gently
    L.flat(1400, flag=150, crates=[(800, 200, 3, False)])
    L.vent_row(2, gap=500, wave=1.0)                      # two vents, one after the other
    L.gap(240)
    L.flat(1500, milk=300, spikes=[(1000, False)])
    L.hill(2, 150, 1000, vents=[(500, 0)])                # a vent up on the hilltop
    L.flat(1300, hedgehogs=[(700, 120)])
    L.vent_row(3)                                         # a little wave of fire
    L.flat(1400, flag=150, coins=(600, 900))
    L.bobbers(3)
    L.flat(1300, slimes=[(500, 70)], mushroom=1000)
    L.sky_route(3000, low={"vents": [(900, 0), (1900, 1.2)]}, coins=7, yarn=True)   # the yarn up high, vents below
    L.flat(1300, flag=150, milk=900)
    L.vent_row(4)                                         # the longest wave
    L.planks(3)
    L.flat(1300, crates=[(400, 200, 2, False)], spikes=[(800, True)])
    L.crumble_bridge(2)
    L.flat(1300, vents=[(650, 0.5)], fireflies=[(300, 300)])
    L.flat(1000, coins=(300, 600))
    L.gap(220)
    L.finish(1100)
    return L


def level_2():
    L = VolcanoLevel(2, "Hopping Embers", 0.8)   # meet the ember hoppers: wait for the splash, then jump
    L.flat(1500, crates=[(700, 200, 2, False)], coins=(330, 450))
    L.lava_pit(220)                                       # the first hopper, alone in a small pit
    L.flat(1400, slimes=[(700, 80)])
    L.lava_pit(240, offset=1.0)
    L.flat(1400, flag=150, vents=[(900, 0)])
    L.gate_run(2200, slimes=[(1100, 80)])                     # TWIST: switch gates
    L.planks(2)
    L.flat(1300, crates=[(600, 200, 3, False)])
    L.lava_pit(240)                                       # three pits in a row, their hoppers out of step
    L.flat(500, coins=(250,))
    L.lava_pit(240, offset=1.4)
    L.flat(500, coins=(250,))
    L.lava_pit(240, offset=2.8)
    L.flat(1500, milk=300, hedgehogs=[(1000, 120)])
    L.vent_row(3)
    L.lava_pit(240, offset=0.6)
    L.flat(1400, flag=150, coins=(600, 900))
    L.hill(2, 150, 1000, vents=[(500, 0)])
    L.gate_run(2600, vents=[(1300, 0)])                       # race the gate past a fire vent
    L.bobbers(3)
    L.flat(1300, slimes=[(600, 70)], mushroom=1050)
    L.sky_route(3000, low={"vents": [(1000, 0)], "slimes": [(2200, 70)]}, coins=7)
    L.lava_pit(240, offset=2.0)
    L.flat(1300, flag=150, milk=900)
    L.lava_pit(240)                                       # the hopper gauntlet: four pits close together
    L.flat(450, coins=(225,))
    L.lava_pit(240, offset=1.0)
    L.flat(450, coins=(225,), yarn=(225, 220))            # the yarn between the hoppers
    L.lava_pit(240, offset=2.0)
    L.flat(450, coins=(225,))
    L.lava_pit(240, offset=3.0)
    L.flat(1300, crates=[(400, 200, 2, False)], vents=[(900, 0.5)])
    L.planks(3)
    L.flat(1300, spikes=[(650, False)])
    L.crumble_bridge(2)
    L.flat(1000, coins=(300, 600))
    L.lava_pit(220, offset=1.5)
    L.finish(1100)
    return L


def level_3():
    L = VolcanoLevel(3, "Steam Vents", 0.75)   # ride the steam up and up: tall cliffs, steam stairs, the yarn on top
    L.flat(1500, crates=[(700, 200, 2, False)], coins=(330, 450))
    L.steam_up(400, 1100, coins=(400, 700))               # the first steam vent: float up, steer onto the cliff
    L.down(200, 500)
    L.down(200, 1000, slimes=[(550, 70)])
    L.lava_pit(240)
    L.flat(1400, flag=150, vents=[(900, 0)])
    L.steam_up(520, 1000, vents=[(600, 0.5)])             # taller, with a vent waiting on top
    L.down(260, 500)
    L.down(260, 1000, hedgehogs=[(550, 100)])
    L.flat(2300, wind=(2300, -260), slimes=[(1150, 80)])      # TWIST: hot gusts of ash across the slope
    L.planks(2)
    L.flat(1500, milk=300, crates=[(900, 200, 3, False)])
    L.vent_row(3)
    L.flat(1400, flag=150, coins=(600, 900))
    L.steam_up(450, 900)                                  # steam stairs: three lifts, one after another...
    L.steam_up(450, 900, coins=(300, 600))
    L.steam_up(450, 1300, yarn=(900, 160))                # ...the yarn waits high above the mountain
    L.down(270, 450)
    L.down(270, 450)
    L.down(270, 450)
    L.down(270, 450)
    L.down(270, 1000, slimes=[(550, 70)])
    L.lava_pit(240, offset=1.0)
    L.flat(1300, flag=150, milk=900)
    L.flat(2000, wind=(2000, 230), slimes=[(1000, 80)])       # a hot tailwind
    L.bobbers(3)
    L.flat(1300, vents=[(700, 0)])
    L.steam_up(560, 1100, coins=(400, 700))               # the tallest lift
    L.down(280, 500)
    L.down(280, 1000, hedgehogs=[(500, 100)])
    L.lava_pit(240, offset=2.0)
    L.flat(1300, flag=150, crates=[(500, 200, 2, False)])
    L.vent_row(4)
    L.crumble_bridge(2)
    L.flat(1000, coins=(300, 600))
    L.gap(220)
    L.finish(1100)
    return L


def level_4():
    L = VolcanoLevel(4, "Lava Lake", 0.75)   # across the lava lake on long obsidian raft rides, hoppers on the islands
    L.flat(1500, crates=[(700, 200, 2, False)], coins=(330, 450))
    L.planks(3)                                          # the first lake: three rafts
    L.flat(600, coins=(300,))                            # a little island...
    L.lava_pit(240)                                      # ...with a hopper's pit
    L.flat(1300, slimes=[(700, 80)])
    L.planks(4)                                          # four rafts
    L.flat(1400, flag=150, vents=[(900, 0)])
    L.bobbers(4)                                         # bobbing rafts
    L.flat(600, coins=(300,))
    L.lava_pit(240, offset=1.2)
    L.flat(1500, milk=300, hedgehogs=[(1000, 120)])
    L.diagonal(200, 1200, coins=(400, 800))              # a raft rides up to a higher shore
    L.down(200, 1000, vents=[(600, 0)])
    L.planks(5)                                          # the long crossing: five rafts
    L.flat(1400, flag=150, crates=[(800, 200, 3, False)])
    L.steam_up(420, 1000)
    L.down(210, 500)
    L.down(210, 900, slimes=[(500, 70)])
    L.bobbers(3)
    L.flat(500, coins=(250,))
    L.lava_pit(240, offset=0.8)
    L.flat(500, coins=(250,))
    L.planks(4)
    L.flat(1300, flag=150, milk=900)
    L.scroll_begin()                                      # TWIST: carried down the lava river — keep moving
    L.flat(900, coins=(300, 600))
    L.crumble_bridge(3)
    L.flat(1200, slimes=[(600, 60)])
    L.falling_row(4)
    L.flat(800, coins=(400,))
    L.gap(230)
    L.flat(900, coins=(300, 600))
    L.crumble_bridge(3)
    L.flat(700, coins=(350,))
    L.scroll_end()
    L.vent_row(3)
    L.lift(380, 1000, coins=(400, 700), yarn=(800, 160))  # a lift up out of the lake: the yarn on the cliff
    L.down(190, 500)
    L.down(190, 900)
    L.planks(5)                                          # the last long crossing
    L.flat(1300, spikes=[(650, False)])
    L.crumble_bridge(3)
    L.flat(1000, coins=(300, 600))
    L.lava_pit(220, offset=1.5)
    L.finish(1100)
    return L


def level_5():
    L = VolcanoLevel(5, "Rockfall Ridge", 0.75)   # along the ridges: rocks tumble down, vents in between
    L.flat(1500, crates=[(700, 200, 2, False)], coins=(330, 450))
    L.flat(1600, cones=[(500, 0, 0), (1100, 0, 0.6)], coins=(250, 800, 1350))     # the first rocks: each drops once, watch the shadow
    L.lava_pit(240)
    L.flat(1400, flag=150, vents=[(900, 0)])
    L.hill(2, 150, 1100, cones=[(550, 2.4, 0)])          # a rock on a rhythm up on the ridge
    L.planks(3)
    L.flat(1500, milk=300, cones=[(500, 2.5, 0), (1000, 2.5, 1.2)], coins=(750, 1300))   # a rockfall: two out of step
    L.flat(1800, crushers=(600, 1200))                    # TWIST: crushers along the ridge
    L.vent_row(3)
    L.flat(1400, flag=150, hedgehogs=[(850, 120)])
    L.tree_climb(540, 1000, cones=[(600, 2.4, 0.4)])     # up the ridge (zigzag ledges), rocks on top
    L.down(180, 450, coins=(225,))
    L.down(180, 450, coins=(225,))
    L.down(180, 900, slimes=[(500, 70)])
    L.lava_pit(240, offset=1.0)
    L.flat(1300, flag=150, milk=900)
    L.flat(1800, cones=[(400, 2.2, 0), (870, 2.2, 1.1), (1340, 2.2, 0.5)], coins=(630, 1100, 1600))   # the great rockfall
    L.steam_up(450, 1300, yarn=(900, 160), cones=[(400, 0, 0)])   # steam up to the yarn, a rock waiting
    L.down(225, 500, coins=(250,))
    L.down(225, 1000, vents=[(600, 0)])
    L.flat(2200, crushers=(500, 1100, 1700))              # three crushers in a row
    L.bobbers(3)
    L.flat(1300, flag=150, crates=[(600, 200, 3, False)])
    L.vent_row(4)
    L.flat(1500, cones=[(500, 2.4, 0.2), (1000, 2.4, 1.4)], coins=(250, 750, 1250))
    L.crumble_bridge(3)
    L.flat(1000, coins=(300, 600))
    L.lava_pit(220, offset=1.5)
    L.finish(1100)
    return L


def level_6():
    L = VolcanoLevel(6, "Crystal Cave", 0.75)   # inside the mountain: dark tunnels lit by glowing crystals
    L.flat(1500, crates=[(700, 200, 2, False)], coins=(330, 450))
    L.lava_pit(240)
    L.flat(1400, flag=150, dark=6200, crystals=(600, 1200,))   # into the cave: it gets dark, crystals glow
    L.flat(1300, vents=[(700, 0)], crystals=(250, 1100,), coins=(350, 1050))
    L.conveyor(2000, -230, crystals=(300, 1700), slimes=[(1000, 80)])   # TWIST: moving ground in the crystal cave
    L.planks(3)
    L.flat(1300, slimes=[(700, 70)], crystals=(200, 1100,))
    L.lava_pit(240, offset=1.0)
    L.flat(1300, crystals=(300, 1000,), coins=(650,))
    L.flat(1500, flag=150, milk=900, coins=(500,))        # out into the light
    L.steam_up(450, 1000)
    L.down(225, 500)
    L.down(225, 900, hedgehogs=[(500, 100)])
    L.vent_row(3)
    L.flat(1400, flag=150, dark=8200, crystals=(700,))  # the deep cave: the longest dark, the yarn inside
    L.flat(1500, cones=[(500, 2.4, 0), (1000, 2.4, 1.2)], crystals=(250, 750, 1250,))
    L.vent_row(3, crystals=(150, 1500,))
    L.conveyor(1800, 260, crystals=(200, 1600), cones=[(1100, 2.4, 0)])   # carried along under a falling rock
    L.bobbers(3)
    L.flat(1300, crystals=(300, 1100,), yarn=(500, 160), hedgehogs=[(850, 80)], coins=(250, 1150))
    L.lava_pit(240, offset=2.0)
    L.flat(1200, crystals=(200, 900,), coins=(550,))
    L.flat(1400, flag=150, milk=900)                      # out again
    L.planks(4)
    L.flat(1300, crates=[(600, 200, 3, False)], cones=[(1050, 0, 0)])
    L.flat(1400, dark=4300, crystals=(300, 1000,))       # a last short tunnel
    L.crumble_bridge(3)
    L.flat(1300, vents=[(650, 0.5)], crystals=(200, 1100,))
    L.flat(1000, coins=(300, 600))
    L.lava_pit(220, offset=1.5)
    L.finish(1100)
    return L


def level_7():
    L = VolcanoLevel(7, "Ash Slopes", 0.75)   # the ash slopes: crumbling basalt everywhere, keep moving
    L.flat(1500, crates=[(700, 200, 2, False)], coins=(330, 450))
    L.crumble_bridge(2)                                   # the first crumbling basalt
    L.flat(1300, vents=[(700, 0)])
    L.crumble_steps(2, 1000, coins=(300, 600))            # crumbling steps up the slope
    L.ruins_down(3, 170, 500)
    L.flat(1400, flag=150, slimes=[(800, 70)])
    L.crumble_bridge(3)
    L.flat(500, coins=(250,))
    L.lava_pit(240)
    L.flat(1400, milk=300, cones=[(900, 2.4, 0)])
    L.crumble_steps(3, 1000, cones=[(600, 2.4, 0.5)])     # a taller crumbling stair, a rock on top
    L.ruins_down(4, 170, 400)
    L.planks(3)
    L.flat(1400, flag=150, hedgehogs=[(850, 120)])
    L.crumble_bridge(4)                                   # the long crumbling bridge
    L.flat(1300, vents=[(400, 0), (900, 0.8)])
    L.steam_up(450, 1000, coins=(400, 700))
    L.down(225, 500)
    L.down(225, 900, slimes=[(500, 70)])
    L.crumble_bridge(3)
    L.flat(1300, flag=150, milk=900)
    L.vent_row(3)
    L.crumble_steps(3, 1100, yarn=(600, 220))             # the yarn on top of the crumbling stair
    L.ruins_down(4, 170, 400)
    L.flat(1800, crushers=(600, 1200))                    # TWIST: crushers...
    L.falling_row(4)                                      # ...and falling platforms
    L.flat(500, coins=(250,))
    L.bobbers(3)
    L.flat(500, coins=(250,))
    L.lava_pit(240, offset=1.0)
    L.flat(1300, crates=[(500, 200, 3, False)])
    L.crumble_bridge(4)
    L.flat(1000, coins=(300, 600))
    L.lava_pit(220, offset=1.5)
    L.finish(1100)
    return L


def level_8():
    L = VolcanoLevel(8, "Fire Falls", 0.75)   # everything mixed: long vent rows, steam lifts, hoppers, rocks
    L.flat(1500, crates=[(700, 200, 2, False)], coins=(330, 450))
    L.vent_row(4, coins=(250, 900, 1550))
    L.lava_pit(240)
    L.steam_up(480, 1100, vents=[(650, 0)])               # steam up onto a vent ledge
    L.down(240, 500)
    L.down(240, 1000, cones=[(600, 2.4, 0)])
    L.flat(1400, flag=150, coins=(600, 900))
    L.vent_row(5, wave=0.5)                               # a long fire wave
    L.crumble_bridge(3)
    L.flat(500, coins=(250,))
    L.lava_pit(240, offset=1.0)
    L.flat(1500, milk=300, hedgehogs=[(1000, 120)])
    L.planks(4)
    L.flat(1400, flag=150, cones=[(500, 2.2, 0), (1000, 2.2, 1.1)])
    L.chase_begin()                                       # TWIST: the lava chase up the falls
    L.steam_up(450, 900)                                  # steam stairs over the falls...
    L.steam_up(450, 900)
    L.steam_up(450, 1300, vents=[(700, 0)], yarn=(1100, 160))   # ...the yarn past a vent at the top
    L.chase_end()
    L.down(225, 450)
    L.down(225, 450)
    L.down(225, 450)
    L.down(225, 450)
    L.down(225, 450)
    L.down(225, 900, slimes=[(500, 70)])
    L.lava_pit(240, offset=2.0)
    L.flat(1300, flag=150, milk=900)
    L.crumble_steps(3, 1000, vents=[(600, 0.4)])          # crumbling stairs up to a vent
    L.ruins_down(4, 170, 400)
    L.bobbers(4)
    L.flat(1500, cones=[(400, 2.4, 0.3), (950, 2.4, 1.5)], coins=(675, 1250))
    L.vent_row(4)
    L.crumble_bridge(4)
    L.flat(1000, coins=(300, 600))
    L.lava_pit(220, offset=1.5)
    L.finish(1100)
    return L


def level_9():
    L = VolcanoLevel(9, "The Crater", 0.7)   # the hardest and longest: up the cone and through the smoky crater
    L.flat(1500, crates=[(700, 200, 2, False)], coins=(330, 450))
    L.lava_pit(240)
    L.flat(1300, cones=[(450, 2.2, 0), (950, 2.2, 1.1)])
    L.crumble_steps(3, 1000, vents=[(600, 0)])            # crumbling stairs up the cone
    L.ruins_down(4, 170, 400)
    L.flat(1400, flag=150, hedgehogs=[(850, 120)])
    L.planks(5)
    L.flat(700, coins=(350,))                             # firm ground after the rafts, before the steam
    L.steam_up(520, 1000, cones=[(500, 2.4, 0)])
    L.down(260, 500)
    L.down(260, 1000, slimes=[(500, 70)])
    L.vent_row(5, wave=0.5)
    L.crumble_bridge(4)
    L.flat(1500, flag=150, milk=900)
    L.flat(1400, dark=9800, crystals=(500, 1100))         # into the smoky crater: a long dark stretch
    L.vent_row(4, crystals=(150, 1400))
    L.lava_pit(240, offset=0.8)
    L.flat(1300, cones=[(400, 2.2, 0.3), (900, 2.2, 1.4)], crystals=(150, 650, 1150))
    L.bobbers(4)
    L.flat(1300, crystals=(300, 1000), hedgehogs=[(700, 100)])
    L.crumble_bridge(3)
    L.flat(1400, crystals=(200, 900), coins=(550, 1200))
    L.flat(1500, flag=150, milk=900)                      # out of the smoke
    L.steam_up(450, 900)                                  # the crater's rim: steam stairs, the yarn at the very top
    L.steam_up(450, 900)
    L.steam_up(450, 1300, vents=[(600, 0)], yarn=(1100, 160))
    L.down(270, 450)
    L.down(270, 450)
    L.down(270, 450)
    L.down(270, 450)
    L.down(270, 900)
    L.planks(4)
    L.flat(1400, flag=150, vents=[(900, 0)])
    L.vent_row(4)
    L.flat(1000, coins=(300, 600))
    L.guardian_arena()                                    # TWIST: the guardian — the Magma Slime
    L.lava_pit(220, offset=1.5)
    L.finish(1100)
    return L


def level_10():
    # owners, 28 Dec 2026: the finale is the world's FINAL EXAM — the hardest and longest, everything at full
    # strength, two guardians (the final one tougher), the walk home to the hot spring and the hug at the end
    L = VolcanoLevel(10, "Hot Spring Home", 0.65)
    L.flat(1500, crates=[(700, 200, 3, False)], coins=(330, 450))
    L.lava_pit(240)
    L.flat(1400, cones=[(450, 2.2, 0), (950, 2.2, 1.1)])
    L.crumble_steps(3, 1000, vents=[(600, 0)])            # crumbling stairs up the mountain
    L.ruins_down(4, 170, 400)
    L.flat(1400, flag=150, slimes=[(850, 120)])
    L.planks(5)
    L.flat(700, coins=(350,))
    L.steam_up(520, 1000, cones=[(500, 2.4, 0)])
    L.down(260, 500)
    L.down(260, 1100, slimes=[(600, 70)])
    L.vent_row(5, wave=0.5)
    L.lava_pit(240, offset=0.8)
    L.flat(1500, flag=150, milk=900)
    L.hill(2, 200, 1100, vents=[(550, 0)])                # a vent on the hilltop
    L.falling_row(4)
    L.gate_run(2600, hedgehogs=[(1300, 100)])             # race the gate past a hedgehog
    L.flat(1400, flag=150, milk=900)
    L.guardian_arena()                                    # the first guardian, halfway
    L.flat(2400, wind=(2400, -260), slimes=[(1200, 80)], coins=(600, 1800))   # an ash headwind, a fire slime
    L.crumble_bridge(4)
    L.flat(1400, flag=150, milk=600)
    L.chase_begin()                                       # the lava rises: up the falls, fast
    L.steam_up(450, 900)
    L.steam_up(450, 900)
    L.steam_up(450, 1300, vents=[(700, 0)], yarn=(1100, 160))   # the last Golden Yarn past a vent at the top
    L.chase_end()
    L.down(270, 450)
    L.down(270, 450)
    L.down(270, 450)
    L.down(270, 450)
    L.down(270, 900)
    L.scroll_begin()                                      # down the lava river
    L.flat(900, coins=(300, 600))
    L.crumble_bridge(3)
    L.flat(1200, slimes=[(600, 60)])
    L.falling_row(4)
    L.flat(900, coins=(450,))
    L.scroll_end()
    L.flat(1800, crushers=[600, 1200], coins=(900,))
    L.flat(1400, flag=150, milk=900)
    L.guardian_arena(pace=0.85, heart=True)       # the final guardian: quicker (3 hits, owners 29 Dec)
    L.lava_pit(220, offset=1.5)
    L.finish(1800, coins=(150, 300, 450, 600, 750, 900, 1050, 1200))   # then the walk home to the hot spring
    return L


LEVELS = [level_1, level_2, level_3, level_4, level_5, level_6, level_7, level_8, level_9, level_10]

if __name__ == "__main__":
    if "demo" in sys.argv[1:]:
        demo().write()
    else:
        for make in LEVELS:
            make().write()
