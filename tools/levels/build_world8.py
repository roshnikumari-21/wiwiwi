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
import sys

from build_world6 import NightLevel

GRAVITY = 0.62


class SpaceLevel(NightLevel):
    CRATE_LOOK = "crate"
    RES = {
        **{k: v for k, v in NightLevel.RES.items() if k != "moonbeam"},
        "slime": ("PackedScene", "res://scenes/actors/enemies/space_slime.tscn"),
    }

    def __init__(self, number, name, energy, gravity=GRAVITY):
        super().__init__(number, name, energy)
        self.world, self.theme = 8, "space"
        self.level_props["gravity"] = gravity
        self._no_flyer = True   # no bats over pits here (the saucer aliens will be World 8's flyers)

    # LOW GRAVITY: a full jump ~480 px high and ~640 px long (normal: 300 / ~390), so pits and steps
    # can be much bigger (still with room for a tired cat)
    MAX_GAP = 560
    MAX_STEP = 400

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
    L.flat(1200, mushroom=600)
    L.finish(900)
    return L


LEVELS = {}

if __name__ == "__main__":
    if sys.argv[1:] == ["demo"]:
        demo().write()
    else:
        for n, make in sorted(LEVELS.items()):
            make().write()
