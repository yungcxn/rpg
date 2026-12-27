# the boot that frees the saber's blade, drawn by hand: his own legs are too short to be seen in a
# kick. python3 boot.py <kitframes> [level]: writes r_cy<level>_sh_boot{,.down,.up}.txt there: the hew's
# rendered pictures (HEW), then knee up and leg straight. From the side these are the strips' own
# (cyborg_arsenal/strike/side_kick.zig); heads and his back are the rendered hew's. Past level 1
# also r_cy<level>_burning_sh_boot: what shines by itself (px bodies), of the hew's own
import sys

OUT = sys.argv[1]
LEVEL = sys.argv[2] if len(sys.argv) > 2 else "1"
OWN = "cy" if LEVEL == "1" else "cy" + LEVEL
# what is drawn here in the clothes and the metal of the level worn (rig.py CYBORG_LEVEL): the arm
# a tone darker, the cape a coat, at 3 the boots violet
WORN = {"1": {}, "2": {"s": "i", "i": "p", "p": "n", "r": "w"},
        "3": {"s": "i", "i": "p", "p": "n", "r": "k", "u": "p"}}[LEVEL]
CELL, FEET, OFF = 48, (24, 46), 8
HEW = (1, 3, 4, 9)
LEGEND = ("# legend .=clear k=ink w=wine n=navy r=red u=rust g=green o=orange l=lime s=sand"
          " p=purple b=blue i=pink y=sky e=peach W=snow ?=hole")


# the rendered px that shine carry a letter of their own through the drawing
BURNS = {"o": "O", "s": "S", "W": "X", "e": "E"}
COOL = str.maketrans({mine: own for own, mine in BURNS.items()})
GLOW = str.maketrans({**{glyph: "." for glyph in "kwnrugolspbiyeW?"},
                      **{mine: own for own, mine in BURNS.items()}})


def grid(own, name):
    return [r.replace(" ", "").rstrip("\n") for r in open(f"{OUT}/r_{own}_{name}.txt")
            if r.strip() and r[0] != "#"]


def cells(name):
    rows = grid(OWN, name)
    if LEVEL != "1":
        rows = ["".join(BURNS[b] if b != "." else a for a, b in zip(*pair))
                for pair in zip(rows, grid(OWN + "_burning", name))]
    return [[row[x:x + CELL] for row in rows[-CELL:]] for x in range(0, len(rows[-1]), CELL)]


def fresh():
    return [["."] * CELL for _ in range(CELL)]


def lay(to, rows, x, y):
    for j, row in enumerate(rows):
        for i, ink in enumerate(row):
            if ink != "." and 0 <= y + j < CELL and 0 <= x + i < CELL:
                to[y + j][x + i] = ink


# a leg from a to b, `wide` px, then what stands at its end; an outline round the whole
def leg(to, a, b, wide, boot, at):
    steps = 40
    on = set()
    for k in range(steps + 1):
        cx, cy = (a[i] + (b[i] - a[i]) * k / steps for i in (0, 1))
        on |= {(x, y) for x in range(CELL) for y in range(CELL)
               if (x - cx) ** 2 + (y - cy) ** 2 <= wide * wide / 4}
    for x, y in on:
        for near in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
            if near not in on:
                to[near[1]][near[0]] = "k"
    for x, y in on:
        lit = (x + 1, y) in on and (x - 2, y) in on and (y * 2 + x) % 7 == 0
        to[y][x] = "u" if lit else "w"
    lay(to, boot, *at)


SIDE_UP = """
....kkrrkkkkkkk.........
...kuuiiskpppipkkkk.....
...kuuuiiskppiikppok....
...kkuuuukkkkkkkkook....
....kriiswwwwwwwkkk.....
....krrkwwwwuwwwwwuk....
...krrwkwwwwwwwwwwwwk...
...krrkkwwwkkkkkwwwuk...
....krwkwwuk...kwwwk....
.....kkkwwwk..kuuwk.....
.......kwwuk..kuuuukk...
.......kwwwk..kkuuuuk...
.......kuuuk....kkkkk...
.......kuuuuk...........
.......kkkkkk...........
""".split()
SIDE_OUT = """
.......................kkkk.
.......................kuuk.
....................kkkkuuk.
.................kkkwwwkuuk.
...kkkkrrkk....kkwuwwwwkuuuk
..kpppkuikkkkkkwwuwwwwkkuuuk
.kpppkuuikuuokwwwwwwkkk.kkkk
.kipkkruuiisswwwwwkk........
..kk.krruiiswwwwkk..........
.....krrkkwwwwwk............
.....krrwkwwwuk.............
......krrkkwwwk.............
.......kk.kwwwk.............
..........kwwuk.............
..........kuuuk.............
..........kuuuuk............
..........kkkkkk............
""".split()
# toward the viewer: the knee, then the sole of the boot, the other leg stands
FRONT_UP = """
...kwwwwkkkrrrrrrssk........
...kwwwkkwwrrrwwwspk........
...kwwkikkwwkwwwwwkpk.......
...kwwiiiikwkwwwwwwkrk......
...kwiiiiikwkwwuuwwkrk......
...kwwiiikkwkwwwwwwkk.......
....kkiik.kwwkwwwwkk........
......kk..kwwkuuuuk.........
..........kuukuuwuuk........
..........kuukuuuuuk........
..........kkkkkkkkk.........
""".split()
FRONT_OUT = """
...ksswppwwkkkuuksspk.......
...kssswpwwkrrwwkkipk.......
....kiiiikwwwwwwwkrk........
.....kkpkwwkwwwwwwk.........
.......kwwk.kwwuwwk.........
.......kwwk.kwwwwwwk........
.......kwwk.kkuuuukk........
.......kuuk.kuuwwuuk........
.......kuuk.kuuuuuuk........
.......kkkk.kuuwwuuk........
............kuuuuuuk........
.............kkkkkk.........
""".split()
# away from him: the heel of the boot over his shoulder
HEEL = """
..kkkkk.
.kuuuuuk
.kuuuuuk
.kuwwwuk
.kuuuuuk
kkuuuuuk
kuuuuuuk
.kkkkkk.
""".split()
KNEE = """
..kkkk..
.kwwwwk.
kwwwwwwk
kwwuwwwk
.kwwwkk.
.kuuuuk.
.kuuuuuk
..kkkkk.
""".split()


def worn(rows):
    return [row.translate(str.maketrans(WORN)) for row in rows]


SIDE_UP, SIDE_OUT, FRONT_UP, FRONT_OUT, HEEL, KNEE = map(
    worn, (SIDE_UP, SIDE_OUT, FRONT_UP, FRONT_OUT, HEEL, KNEE))


def head(cell, first, last):
    return [row if first <= y <= last else "." * CELL for y, row in enumerate(cell)]


def side():
    one, two = fresh(), fresh()
    faces = cells("sh_hew")[5], cells("sh_hew")[6]
    lay(one, SIDE_UP, 15, 31)
    lay(two, SIDE_OUT, 12, 29)
    lay(one, face(faces[0]), 18, 21)
    lay(two, face(faces[1]), 13, 24)
    return (one, (9, -13)), (two, (-10, -10))


# the head of a cell cut to itself: ten rows from its first ink on
def face(cell):
    top = next(y for y, row in enumerate(cell) if row.strip("."))
    rows = cell[top:top + 10]
    left = min(len(r) - len(r.lstrip(".")) for r in rows)
    return [r[left:left + 13] for r in rows]


def front():
    one, two = fresh(), fresh()
    was = cells("sh_hew.down")
    lay(one, [r[10:38] for r in head(was[5], 0, 34)], 10, 0)
    lay(one, FRONT_UP, 10, 35)
    lay(two, [r[10:38] for r in head(was[6], 0, 35)], 10, 0)
    lay(two, FRONT_OUT, 10, 36)
    return (one, (-7, -7)), (two, (-5, -13))


def behind():
    one, two = fresh(), fresh()
    was = cells("sh_hew.up")
    lay(one, KNEE, 27, 37)
    lay(one, was[5], 0, 0)
    leg(two, (28, 40), (34, 28), 6, HEEL, (31, 19))
    lay(two, ["".join(reversed(r)) for r in was[6]], 0, 0)
    return (one, (7, -9)), (two, (-5, -10))


def marks(name, k, to):
    for line in open(f"{OUT}/r_{OWN}_sh_hew{name}.txt"):
        word = line.split()
        if word[1:2] == ["mark"] and word[3] == str(k):
            yield " ".join(word[:3] + [str(to)] + word[4:]) + "\n"


# off the feet, and the way the neck points: -90 he stands straight, less leans back
NECKS = {
    "": ((0, -15, -95), (-5, -13, -110)),
    ".down": ((0, -12, -90), (0, -11, -90)),
    ".up": ((-1, -12, -90), (-2, -12, -90)),
}

for name, made in (("", side()), (".down", front()), (".up", behind())):
    was = cells("sh_hew" + name)
    whole = [was[k] for k in HEW] + [cell for cell, _ in made]
    looks = [(OWN, COOL)] + ([(OWN + "_burning", GLOW)] if LEVEL != "1" else [])
    for own, inks in looks:
        with open(f"{OUT}/r_{own}_sh_boot{name}.txt", "w") as f:
            for to, k in enumerate(HEW):
                f.writelines(marks(name, k, to))
            for k, (_, fist) in enumerate(made, len(HEW)):
                for mark in ("neck", "fist", "hand", "paul", "hand_l"):
                    x, y, turn = (*fist, 0) if mark != "neck" else NECKS[name][k - len(HEW)]
                    at = f"{FEET[0] + OFF + x}.0 {FEET[1] + OFF + y}.0 {turn}"
                    f.write(f"# mark {mark} {k} {at}\n")
            f.write(LEGEND + "\n")
            for y in range(CELL):
                row = "".join("".join(cell[y]) for cell in whole)
                f.write(row.translate(inks) + "\n")
