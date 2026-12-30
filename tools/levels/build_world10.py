"""Builds World 10 "Spooky Manor" levels (owners' plan, plan.md §14.15), the last world, with World 6's
tools (and its twists, re-dressed for the mansion): the pumpkin garden outdoors (level theme "garden",
10-1 and 10-2), then INSIDE the haunted house (level theme "manor"): wooden floors with a carpet edge,
glowing green pumpkin soup in the pits, floating shelves, World 10's music. Its own pieces are added as
they're built: pumpkin slimes, spiders, chandeliers, shy ghosts, haunted books, magic mirrors, ghost
floorboards, the ghost chase, the Pumpkin King Slime.

The owners' checklist for every level here is in plan.md §14.15 ("Checklist"). Harder and longer than
World 9: ~48k px (10-1) -> ~58k (10-9), the finale ~65k. ONE AT A TIME, like every world. Then
tools/make_level_data.gd and the fairness + play-through tests.
Run:  python tools/levels/build_world10.py   (python tools/levels/build_world10.py demo: the look-test levels)
"""
import sys

from build_world6 import NightLevel


class ManorLevel(NightLevel):
    CRATE_LOOK = "crate"
    RES = {k: v for k, v in NightLevel.RES.items()
           if k not in ("moonbeam", "bat", "flock", "fireflies", "dark")}   # each world its own: World 6 keeps these

    def __init__(self, number, name, energy, outdoors=False):
        super().__init__(number, name, energy)
        self.world, self.theme = 10, "garden" if outdoors else "manor"
        self._no_flyer = True   # no bats over the pits here

    def flat(self, length, _busy=(), **kw):
        kw.pop("dark", None)   # the darker stretches belong to World 6 only
        super().flat(length, _busy=_busy, **kw)

    def _obj(self, kind, x, y, **props):
        if kind == "spikes":
            props.setdefault("look", "vines")   # thorny vines, in the garden and indoors (candles are only decoration)
        super()._obj(kind, x, y, **props)

    def _flyer(self, *a, **kw):
        pass   # no bats in the mansion (its own flyers: ghosts and haunted books)

    def moonbeams(self, *a, **kw):
        raise NotImplementedError("moonbeams are World 6's")

    def bat_bridge(self, *a, **kw):
        raise NotImplementedError("bats are World 6's")


def demo(outdoors):
    from pathlib import Path
    L = ManorLevel(0, "Garden Look" if outdoors else "Manor Look", 0.8, outdoors)
    L.out_path = Path(__file__).resolve().parents[2] / "dev" / f"{L.theme}_demo.tscn"
    L.flat(1500, crates=[(700, 200, 2, False)], coins=(330, 450))
    L.gap(240)
    L.flat(1300, slimes=[(700, 80)], spikes=[(1100, False)])
    L.planks(2)
    L.hill(2, 150, 1000, coins=(300, 600))
    L.flat(800)
    L.falling_row(3)
    L.flat(1200, mushroom=600)
    L.sky_route(3000, coins=7)
    L.finish(900)
    return L


LEVELS = {}

if __name__ == "__main__":
    if sys.argv[1:] == ["demo"]:
        demo(True).write()
        demo(False).write()
    else:
        for n, make in sorted(LEVELS.items()):
            make().write()
