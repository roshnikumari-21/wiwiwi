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

from build_world1 import BASE
from build_world6 import NightLevel


class ManorLevel(NightLevel):
    CRATE_LOOK = "crate"
    RES = {k: v for k, v in NightLevel.RES.items()
           if k not in ("moonbeam", "bat", "flock", "fireflies", "dark")}   # each world its own: World 6 keeps these
    RES["pumpkin"] = ("PackedScene", "res://scenes/actors/enemies/pumpkin_slime.tscn")   # (plain slimes: soup-green)

    RES["spider"] = ("PackedScene", "res://scenes/actors/enemies/spider.tscn")
    RES["chandelier"] = ("PackedScene", "res://scenes/objects/chandelier.tscn")
    RES["ghost"] = ("PackedScene", "res://scenes/actors/enemies/shy_ghost.tscn")
    RES["book"] = ("PackedScene", "res://scenes/actors/enemies/haunted_book.tscn")
    RES["mirror"] = ("PackedScene", "res://scenes/objects/magic_mirror.tscn")
    RES["board"] = ("PackedScene", "res://scenes/objects/ghost_board.tscn")
    RES["giant"] = ("PackedScene", "res://scenes/actors/enemies/giant_ghost.tscn")

    SPLIT_ROOM = 500   # px of flat floor each side of a pumpkin slime, for its two halves

    def __init__(self, number, name, energy, outdoors=False):
        super().__init__(number, name, energy)
        self.world, self.theme = 10, "garden" if outdoors else "manor"
        self._no_flyer = True   # no bats over the pits here

    def flat(self, length, pumpkins=(), spiders=(), ghosts=(), books=(), mirrors=(), _busy=(), **kw):
        """pumpkins: (x, patrol) PUMPKIN SLIMES: hop along their path, split in two when squashed.
        spiders: x of SPIDERS: asleep up on their thread; when she's near it shakes, then they drop.
        ghosts: x of SHY GHOSTS: follow her while she looks away, hide their face while she looks. Each one's
        room is this whole flat piece, but for 250 px at each end.
        books: x of HAUNTED BOOKS: rattle when she's near, then fly straight at her, up to 300 px from the ends.
        mirrors: (x, link) MAGIC MIRRORS: two with the same link (a number) are a pair; see mirror_room / mirror_cliff."""
        kw.pop("dark", None)   # the darker stretches belong to World 6 only
        x, h = self.x, self.h
        for px, patrol in pumpkins:
            assert px >= self.SPLIT_ROOM and length - px >= self.SPLIT_ROOM, "a pumpkin needs 500 px of floor each side"
            self._obj("pumpkin", x + px, h, patrol_distance=float(patrol))
            self.coins((x + px, h - 260))
        for sx in spiders:
            self._obj("spider", x + sx, h)
            self.coins((x + sx - 130, h - 60), (x + sx + 130, h - 60))   # worth a careful look
        for gx in ghosts:
            assert gx >= 600 and length - gx >= 450, "a ghost starts 600 px after a landing"
            self._obj("ghost", x + gx, h, room_left=float(gx - 250), room_right=float(length - 250 - gx))
            self.coins((x + gx - 70, h - 270), (x + gx + 70, h - 270))   # over its head
        for bx in books:
            assert bx >= 900, "a book needs a long floor before it: 900 px"
            assert not (spiders or pumpkins or ghosts or kw.get("slimes") or kw.get("spikes")), "a flying book's floor has no other dangers"
            self._obj("book", x + bx, h, fly_left=float(min(bx - 300, 1000)), fly_right=float(max(min(length - bx - 300, 1000), 0)))
            self.coins((x + bx - 330, h - 200), (x + bx - 250, h - 230), (x + bx - 170, h - 200))
        for mx, link in mirrors:
            self._obj("mirror", x + mx, h, link=link)
        if (pumpkins or spiders or ghosts or books) and not getattr(self, "_finishing", False):   # yarn to throw, like the other enemies' stretches
            self._pumpkins = getattr(self, "_pumpkins", 0) + 1
            if self._pumpkins % 2 == 0:
                self._obj("yarnball", x + 140, h - 70)
        super().flat(length, _busy=list(_busy) + [px for px, _ in pumpkins] + list(spiders) + list(ghosts) + list(books) + [mx for mx, _ in mirrors], **kw)

    def chandeliers(self, n, period=4.8):
        """A wide soup pit crossed on n CHANDELIERS swinging against each other: the first comes in close to
        the shore, neighbours meet (50 px apart), then swing away. Ride, and hop when they meet."""
        assert self.h == BASE and self.theme == "manor", "chandeliers hang indoors, level with the shore"
        # (the soup 35 px lower than usual: the candles hang above it)
        swing, half, near, apart = 170, 115, 60, 620
        first = near + half + swing
        width = 2 * first + (n - 1) * apart
        self._obj("water", self.x, self.h + 135, width=float(width))
        for i in range(n):
            cx = self.x + first + i * apart
            self._obj("chandelier", cx, self.h, swing=float(swing), period=float(period), phase=0.5 * (i % 2))
            self.coins((cx - 60, self.h - 130), (cx + 60, self.h - 130))
        self.x += width

    def floorboards(self, tops, beat=4.0):
        """A soup pit crossed on GHOST FLOORBOARDS that take turns (two teams), a short hop apart. tops: how
        high each one is over the shore, e.g. (0, 0, 0) or (0, 120, 240, 120, 0). beat: s of a whole turn."""
        assert self.h == BASE and self.theme == "manor" and beat >= 3.4
        assert max(tops[0], tops[-1]) <= 160 and all(abs(a - b) <= 160 for a, b in zip(tops, tops[1:]))
        w, gap = 240, 110
        width = gap + len(tops) * (w + gap)
        self._obj("water", self.x, self.h + 100, width=float(width))
        for i, up in enumerate(tops):
            cx = self.x + gap + w // 2 + i * (w + gap)
            self._obj("board", cx, self.h - up, width=float(w), team=i % 2, on_time=round(beat * 0.65, 2), off_time=round(beat * 0.35, 2))
            self.coins((cx, self.h - up - 110))
        self.x += width

    def book_stairs(self, tops):
        """A soup pit crossed on wobbly STACKS OF BOOKS (falling platforms) of different heights. tops: how high
        each one is over the shore, the first and last 0, e.g. (0, 120, 220, 120, 0)."""
        assert self.h == BASE and tops[0] == tops[-1] == 0 and all(abs(a - b) <= 130 for a, b in zip(tops, tops[1:]))
        w, gap = 260, 130
        width = gap + len(tops) * (w + gap)
        self._obj("water", self.x, self.h + 100, width=float(width))
        for i, up in enumerate(tops):
            cx = self.x + gap + w // 2 + i * (w + gap)
            self._obj("falling", cx, self.h - up, width=float(w), theme=self.theme, books=2 if up else 1)
            self.coins((cx, self.h - up - 110))
        self.x += width

    def chase_begin(self):
        """THE GIANT GHOST CHASE: from here to chase_end() a huge ghost floats after her. A flag at most
        900 px before; only pieces she can keep running through, tired too (gaps, falling rows, slimes; NO spikes: a cat with
        no milk left can't jump over them)."""
        self._chase = (self.x, self.h)

    def chase_end(self, speed=400.0):
        assert speed <= 430
        x0, h0 = self._chase
        self._obj("giant", x0, h0, width=float(self.x - x0), speed=float(speed))

    def new_link(self):
        self._links = getattr(self, "_links", -1) + 1
        return self._links

    def mirror_room(self, length, coins=6, yarn=False, **kw):
        """A SECRET ROOM far up over this floor: a magic mirror down here (400 px in) leads up to a long
        shelf with coins (and the Golden Yarn), its mirror leads back (or she hops off and lands below)."""
        assert length >= 1800
        x, h, link = self.x, self.h, self.new_link()
        self.flat(length, mirrors=[(400, link)], **kw)
        top = h - 1200
        self.tags[len(self.blocks)] = f"Secret{link}"
        self._block(x + 400, top, 1100, 40, True)
        self._obj("mirror", x + 560, top, link=link)
        self.coins(*[(x + 760 + i * 110, top - (70 if i % 2 else 150)) for i in range(coins)])
        if yarn:
            self._obj("yarn", x + 1420, top - 130)

    def mirror_cliff(self, rise, length, **kw):
        """A wall too high to jump: the mirror in front of it leads to the one on top."""
        assert 260 <= rise <= 700
        link = self.new_link()
        self.flat(800, mirrors=[(450, link)])
        self.h -= rise
        self.flat(length, mirrors=[(260, link)], **kw)

    def _obj(self, kind, x, y, **props):
        if kind == "spikes":
            props.setdefault("look", "vines")   # thorny vines, in the garden and indoors (candles are only decoration)
        if kind == "mushroom":
            props.setdefault("look", "cushion")   # a plump cushion to bounce on (owners, 30 Dec 2026)
        if kind == "falling":
            props.setdefault("books", 1)   # falling platforms are wobbly stacks of books here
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
    L.flat(1600, slimes=[(450, 80)], spikes=[(1050, False)])
    L.planks(2)
    L.flat(500)
    L.hill(2, 150, 1000, coins=(300, 600))
    L.flat(1700, pumpkins=[(900, 100)])
    L.flat(1500, spiders=[450, 1000])
    L.falling_row(3)
    if not outdoors:
        L.flat(900)
        L.chandeliers(3)
        L.flat(1900, ghosts=[800])
        L.gap(240)
        L.flat(2300, books=[1200, 1800])
        L.gap(240)
        L.mirror_room(1900, yarn=True)
        L.mirror_cliff(450, 1000)
        L.down(450, 900)
        L.floorboards((0, 0, 0, 0))
        L.flat(700)
        L.floorboards((0, 120, 240, 120, 0), beat=3.6)
        L.flat(800, flag=300, milk=550)
        L.chase_begin()
        L.flat(1300, slimes=[(900, 60)])
        L.gap(240)
        L.flat(900)
        L.gap(260)
        L.flat(700)
        L.falling_row(3)
        L.flat(1100, slimes=[(600, 60)])
        L.gap(240)
        L.flat(700)
        L.chase_end()
        L.guardian_arena()
    L.flat(1200, mushroom=600)
    L.sky_route(3000, coins=7)
    L.finish(900)
    return L


def level_1():
    L = ManorLevel(1, "Pumpkin Garden", 0.8, outdoors=True)   # the garden before the mansion: meet the PUMPKIN SLIME
    L.opening()
    L.flat(1600, pumpkins=[(850, 60)])                      # the first one, on a wide lawn
    L.gap(260)
    L.flat(1500, spikes=[(600, False)], coins=(950, 1070), flag=150)
    L.up(150, 1500, pumpkins=[(800, 120)])                  # one up on a terrace
    L.up(180, 900, crates=[(450, 200, 2, False)])
    L.down(180, 700)
    L.down(150, 1500, slimes=[(800, 120)])
    L.planks(2)
    L.flat(2200, pumpkins=[(700, 60), (1600, 60)], milk=200)   # two of them: four little ones
    L.gap(240)
    L.hill(3, 150, 1500, slimes=[(700, 120)], coins=(1100, 1220))   # the big garden hill
    L.flat(900, flag=200)
    L.falling_row(3)
    L.flat(1700, pumpkins=[(850, 150)], coins=(250,))
    L.tree_climb(540, 1500, pumpkins=[(850, 120)])          # up the ivy wall: a pumpkin on top
    L.down(300, 900, spikes=[(500, False)])
    L.down(240, 1300, slimes=[(700, 120)], milk=250)
    L.gap(260)
    L.canopy(2600, low={"pumpkins": [(1300, 120)]}, coins=6)   # over the trellis, or past the pumpkin
    L.flat(800, flag=250)
    L.bobbers(3)
    L.flat(1500, slimes=[(600, 80)], spikes=[(1150, False)])
    L.mushroom_up(380, 1600, pumpkins=[(850, 150)])
    L.down(200, 900, crates=[(450, 200, 3, False)])
    L.down(180, 1300, spikes=[(650, True)])
    L.gap(260)
    L.sky_route(3000, low={"pumpkins": [(1500, 200)]}, coins=7, yarn=True)
    L.flat(1000, flag=200, milk=600)
    L.falling_row(4)
    L.flat(2500, pumpkins=[(700, 80), (1700, 100)])         # the pumpkin patch before the porch
    L.gap(240)
    L.up(200, 1200, slimes=[(650, 100)])
    L.down(200, 800)
    L.planks(1)
    L.flat(1200, spikes=[(600, False)], coins=(850, 970))
    L.finish(1000)
    return L


def level_2():
    L = ManorLevel(2, "Creaky Porch", 0.8, outdoors=True)   # up to the front door: meet the SPIDER; wobbly stacks of books
    L.opening()
    L.flat(1500, spiders=[800])                             # the first one, alone, nothing else around
    L.falling_row(3)                                        # and the first stacks of books
    L.flat(1700, spiders=[600, 1150], flag=150)
    L.up(160, 1400, pumpkins=[(750, 100)])                  # the porch's steps
    L.up(160, 1300, spiders=[700])
    L.up(160, 900, crates=[(450, 200, 3, False)], milk=700)
    L.down(260, 1200, slimes=[(700, 120)])
    L.down(220, 900, spikes=[(500, False)])
    L.book_stairs((0, 120, 220, 120, 0))                    # over the hill of books
    L.flat(1900, spiders=[600, 1300], coins=(950,), flag=150)
    L.planks(2)
    L.flat(1600, spiders=[1000], spikes=[(550, False)], milk=200)
    L.tree_climb(560, 1600, spiders=[600, 1150])            # up the ivy to the porch's roof
    L.down(280, 1300, slimes=[(700, 120)])
    L.down(280, 800, flag=300)
    L.falling_row(5)                                        # a long row: don't stop
    L.flat(2300, pumpkins=[(700, 80)], spiders=[1500])      # both at once, room between
    L.mushroom_up(400, 1500, spiders=[800])
    L.down(200, 900, crates=[(450, 200, 3, False)])
    L.down(200, 1000, flag=300, milk=600)
    L.bobbers(3)
    L.flat(2300, spiders=[600, 1160, 1720])                 # the spiders' corner: three in a row
    L.gap(240)
    L.hill(2, 160, 1500, pumpkins=[(750, 150)])
    L.book_stairs((0, 110, 220, 220, 110, 0))
    L.sky_route(3100, low={"pumpkins": [(1000, 150)], "slimes": [(2100, 150)]}, coins=7, yarn=True)
    L.flat(1000, flag=200, spikes=[(620, False)])
    L.gap(260)
    L.flat(2500, spiders=[600, 1900], slimes=[(1250, 60)])  # the last stretch to the front door
    L.falling_row(3)
    L.flat(600, coins=(250, 370))
    L.up(180, 1300, pumpkins=[(700, 100)])
    L.down(180, 700)
    L.finish(1000)
    return L


def level_3():
    L = ManorLevel(3, "Grand Hall", 0.8)                    # inside the mansion for the first time: the swinging CHANDELIERS
    L.opening()
    L.flat(900, coins=(300, 420, 540))
    L.chandeliers(2)                                        # the first two, slow
    L.flat(1600, slimes=[(850, 100)], flag=150)
    L.up(170, 700, coins=(300,))                            # the grand staircase: three broad steps up...
    L.up(170, 700, coins=(300,))
    L.up(170, 1700, pumpkins=[(850, 150)])                  # ...a pumpkin on the landing...
    L.down(170, 700, coins=(300,))
    L.down(170, 1100, spikes=[(600, False)])
    L.down(170, 900, milk=400)                              # ...and down again
    L.chandeliers(3)
    L.flat(1800, spiders=[650, 1250], flag=150)
    L.gap(260)
    L.flat(1500, slimes=[(800, 150)], crates=[(300, 200, 2, False)])
    L.book_stairs((0, 130, 130, 0))
    L.flat(1800, pumpkins=[(900, 200)])
    L.mushroom_up(400, 1500, spiders=[800])                 # the gallery over the hall
    L.up(150, 900, crates=[(450, 200, 3, False)])
    L.down(270, 900, spikes=[(500, False)])
    L.down(280, 1000, flag=300, milk=600)
    L.chandeliers(4, period=4.4)                            # a longer row, a little quicker
    L.flat(2400, pumpkins=[(700, 100)], spiders=[1600])
    L.falling_row(4)
    L.flat(1500, slimes=[(800, 150)], flag=150)
    L.tree_climb(560, 1300, spiders=[700])                  # up the tall shelves
    L.down(280, 1000, spikes=[(550, False)])
    L.down(280, 1100, slimes=[(650, 100)])
    L.sky_route(3000, low={"pumpkins": [(1000, 150), (2080, 150)]}, coins=7, yarn=True)
    L.flat(1000, flag=250, milk=600)
    L.chandeliers(5, period=4.4)                            # right across the great ballroom pit
    L.flat(1900, spiders=[650, 1250], coins=(950,))
    L.gap(240)
    L.flat(1700, pumpkins=[(850, 200)])
    L.chandeliers(2, period=4.0)                            # the last two swing the quickest
    L.finish(1100)
    return L


def level_4():
    L = ManorLevel(4, "Portrait Gallery", 0.8)              # meet the SHY GHOST: look at it and it hides, turn away and it follows
    L.opening()
    L.flat(2000, ghosts=[1000])                             # the first one, alone in a long, quiet gallery
    L.gap(240)
    L.flat(1500, slimes=[(800, 150)], flag=150)
    L.up(180, 1900, ghosts=[900])                           # one up on the first balcony
    L.down(180, 1300, spikes=[(650, True)], milk=300)
    L.falling_row(3)
    L.flat(2300, ghosts=[800, 1600])                        # two of them: which one do you look at?
    L.chandeliers(2)
    L.flat(1500, spiders=[800], flag=150)
    L.mushroom_up(400, 1900, ghosts=[1000])                 # the upper gallery
    L.up(150, 900, crates=[(450, 200, 3, False)])
    L.down(280, 900, spikes=[(500, False)])
    L.down(270, 1100, slimes=[(650, 100)])
    L.gap(260)
    L.flat(2200, ghosts=[1700], pumpkins=[(850, 100)])      # squish the pumpkin while the ghost watches
    L.book_stairs((0, 120, 230, 120, 0))
    L.flat(1000, flag=250, milk=600)
    L.canopy(2600, low={"ghosts": [1300]}, coins=6)         # along the picture rail, or past the ghost
    L.gap(240)
    L.flat(2200, spiders=[600], ghosts=[1300])              # wait for the spider, but don't turn your back
    L.tree_climb(560, 1500, pumpkins=[(850, 120)])
    L.down(280, 1000, spikes=[(550, False)])
    L.down(280, 900, flag=300)
    L.chandeliers(3, period=4.4)
    L.sky_route(3200, low={"ghosts": [900, 2100]}, coins=7, yarn=True)
    L.flat(1000, flag=250, milk=600)
    L.falling_row(4)
    L.flat(2800, ghosts=[700, 1450, 2200])                  # the great gallery: three at once
    L.gap(260)
    L.up(180, 1300, spiders=[700])
    L.down(180, 800)
    L.planks(1)
    L.flat(1500, slimes=[(800, 150)])
    L.finish(1100)
    return L


LEVELS = {1: level_1, 2: level_2, 3: level_3, 4: level_4}

if __name__ == "__main__":
    if sys.argv[1:] == ["demo"]:
        demo(True).write()
        demo(False).write()
    else:
        for n, make in sorted(LEVELS.items()):
            make().write()
