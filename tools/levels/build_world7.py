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
from build_world6 import NightLevel


class VolcanoLevel(NightLevel):
    CRATE_LOOK = "crate"
    CRUMBLE_LOOK = "sandstone"   # (a basalt look comes with the crumbling basalt step)
    RES = {
        **{k: v for k, v in NightLevel.RES.items() if k not in ("bat", "moonbeam")},
        "slime": ("PackedScene", "res://scenes/actors/enemies/fire_slime.tscn"),
        "vent": ("PackedScene", "res://scenes/objects/fire_vent.tscn"),
        "ember": ("PackedScene", "res://scenes/actors/enemies/ember_hopper.tscn"),
        "steam": ("PackedScene", "res://scenes/objects/steam_vent.tscn"),
    }

    def __init__(self, number, name, energy):
        super().__init__(number, name, energy)
        self.world, self.theme = 7, "volcano"

    def flat(self, length, vents=(), **kw):
        """vents: (x, offset s) fire vents on this stretch (rest 2 s, smoke 1 s, fire 1.5 s)."""
        x, h = self.x, self.h
        for vx, off in vents:
            self._obj("vent", x + vx, h, offset=float(-off))
            self.coins((x + vx, h - 330))   # a coin above the fire: for a brave jump over it
        super().flat(length, **kw)

    def vent_row(self, n, gap=380, wave=0.6, lead=500, tail=500, **kw):
        """n fire vents `gap` px apart on one stretch, each going off `wave` s after the one before
        (a wave of fire running along the row: wait for it to pass, then follow it)."""
        self.flat(lead + (n - 1) * gap + tail, vents=[(lead + i * gap, i * wave) for i in range(n)], **kw)

    def lava_pit(self, width=240, offset=0.0):
        """A small lava pit to jump (like gap()) with an EMBER HOPPER in its middle: wait for it to
        splash back in, then jump."""
        x = self.x
        self.gap(width)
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


LEVELS = [level_1]

if __name__ == "__main__":
    if "demo" in sys.argv[1:]:
        demo().write()
    else:
        for make in LEVELS:
            make().write()
