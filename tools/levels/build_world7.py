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
    }

    def __init__(self, number, name, energy):
        super().__init__(number, name, energy)
        self.world, self.theme = 7, "volcano"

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
    L.planks(2)
    L.hill(2, 150, 1000, coins=(300, 600))
    L.flat(1300, cones=[(700, 2.4, 0)], bridge=(300, 400))
    L.crumble_bridge(2)
    L.flat(1200, mushroom=600)
    L.finish(900)
    return L


LEVELS = []

if __name__ == "__main__":
    if "demo" in sys.argv[1:]:
        demo().write()
    else:
        for make in LEVELS:
            make().write()
