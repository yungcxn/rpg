# beasts_four.py: the four beasts, each of three to five strokes and the print of its head. they look right, the root is between their feet
from beasts_ink import *
class Beast:
    def __init__(s, strokes, dabs=(), first=None): s.strokes, s.dabs, s.first = strokes, dabs, first
    def at(s, k=1, flip=False):                     # bigger or looking the other way
        def big(t, x, y):
            R = t.split(); w, h = max(map(len, R)), len(R); R = [r.ljust(w, '.') for r in R]; n, m = round(w * k), round(h * k); q = [''.join(R[int(j * h / m)][int(i * w / n)] for i in range(n)) for j in range(m)]
            return '\n'.join(r[::-1] for r in q) if flip else '\n'.join(q), (-x * k - n + 1 if flip else x * k), y * k
        return Beast([q.at(0, 0, k, 0, flip) for q in s.strokes], [big(*d) for d in s.dabs], s.first)
    def draw(s, l=2, grow=1, gone=0, only=None):    # they come one after the other: the first is whole before the next sets down
        q = {}; n = len(s.strokes)
        if l == 1 and only is None and s.first: only = s.first      # plain ink: three strokes are enough
        for i, k in enumerate(s.strokes):
            if only is not None and i not in only: continue
            g = max(0, min(1, grow * n - i)); q.update(k.draw(l, g, gone)) if g > 0 else None
        for i, (t, x, y) in enumerate(s.dabs):      # the head right after the first stroke: it is known from there on; toes and tongue last
            if gone < .35 and (grow >= 1 or i == 0 and grow * n >= 1 and only is None): q.update(dab(t, x, y, l))
        return q
SNAKE = Beast([
    Stroke((19, -3, 5.5), (8, 0, 6.5), (-8, 0, 6), (-20, -3, 5), (-30, -10, 3.4), seed=3, dry=.45, split=.35),
    Stroke((17, -9, 4), (8, -11, 6.5), (-6, -14, 7), (-13, -21, 6.5), (-6, -28, 6), (1, -30, 5), seed=5, dry=1, split=0),
    Stroke((3, -34, 8), (10, -35, 7), (17, -33, 4), (22, -30, 2.4), seed=8, dry=1, split=0),
    Stroke((7, -28, 4.4), (12, -25, 3.4), (17, -20, 1.8), seed=2, dry=1, split=0),
    Stroke((13, -28, 1.2), (20, -26, 1.2), (25, -26, 1.2), seed=2, dry=1, split=0, red=True)], [('..r\n.r.\nr..\n.rr', 26, -25)])
CRANE = Beast([
    Stroke((2, -24, 6), (-1, -32, 11), (-8, -42, 17), (-17, -51, 24), seed=4, dry=.18, split=.5, hairs=4, part=3.4),
    Stroke((-3, -21, 5), (-12, -26, 9), (-22, -27, 12), (-32, -24, 15), seed=9, dry=.2, split=.5, hairs=4, part=3),
    Stroke((8, -23, 6), (2, -20, 9), (-6, -16, 7), (-15, -11, 5), seed=6, dry=.5, split=.4),
    Stroke((3, -15, 2.6), (6, -8, 1.8), (3, 0, 1.8), (8, 0, 1.6), seed=1, dry=1, split=0),
    Stroke((10, -24, 5), (18, -27, 3.4), (19, -33, 2.6), (15, -38, 2.6), (18, -42, 4), (22, -41, 3), (33, -37, 1.2), seed=1, dry=1, split=0)], [('rrr\n.rr', 16, -44), ('#..\n.#.\n.#.\n#..\n#..\n#..\n##.', -1, 0)])
TIGER = Beast([
    Stroke((16, -25, 8), (11, -26, 11), (4, -25, 12), (-9, -22, 11), (-17, -20, 8), (-25, -17, 3.6), (-32, -21, 3.4), (-34, -31, 4), (-27, -37, 4), seed=4, dry=.66, split=.22, run=0, cuts=((.13, 4, 7, -.8), (.2, 3, 5, .6), (.275, 4, 7, -.75), (.36, 3.4, 5, .85), (.43, 2.6, 4, -.7))),
    Stroke((13, -16, 6.4), (16, -11, 6.4), (19, -6, 5), (25, -2, 5), (31, -1, 5), seed=5, dry=.6, split=.2),
    Stroke((2, -16, 6.4), (4, -9, 5.4), (0, -2, 4), (9, 0, 4), seed=6, dry=.6, split=.2),
    Stroke((-14, -13, 9), (-15, -8, 7), (-22, -5, 4.6), (-19, 0, 4), (-9, 0, 4), seed=7, dry=.6, split=.2)], [("""
..##...##.........
.####.####........
.##############...
..##############..
.#################
##################
###################
#####.#############
####.######.#######
####.#####......##.
#.###.####.......#.
##.#######.........
###.######.....#...
####.######...###..
.################..
..##############...
....##########.....""", 15, -21), ('#..#..#\n.#.##.#', 26, 1)])
HEADS = dict(tiger=TIGER.dabs[0][0])
LEAP = Beast([                                      # the tiger let go: stretched, off the ground
    Stroke((14, -27, 11), (3, -28, 12), (-10, -23, 11), (-19, -18, 8), (-28, -19, 3.6), (-38, -27, 4), (-50, -25, 5), seed=4, dry=.62, split=.25, run=0, cuts=((.09, 4, 7, -.8), (.155, 3, 5, .6), (.22, 4, 7, -.75), (.29, 3.4, 5, .85), (.36, 3, 4, -.6), (.43, 3, 4, .8))),
    Stroke((15, -18, 6.4), (21, -13, 6.4), (29, -11, 5), (37, -13, 5), seed=5, dry=1, split=0),
    Stroke((6, -16, 6.4), (11, -9, 5.8), (19, -4, 5), (30, -3, 5), seed=6, dry=.5, split=.35),
    Stroke((-17, -11, 8), (-23, -7, 7), (-31, -8, 5), (-39, -2, 5), (-47, 0, 6), seed=7, dry=.5, split=.4)], [(HEADS['tiger'], 17, -23), ('##..\n..#.\n#..#\n.#..\n..#.', 39, -10)], (0, 1, 3))
MANTIS = Beast([                                    # head and breast high and forward, both hooks folded before it, the hind end thin and low
    Stroke((-3, -17, 6), (-10, -17, 8), (-20, -13, 7), (-31, -7, 3), (-37, -3, 1.4), seed=4, dry=.6, split=.2),
    Stroke((-4, -16, 6), (0, -23, 4.6), (5, -31, 4.4), (10, -38, 5), seed=5, dry=1, split=0),
    Stroke((5, -28, 3.6), (12, -20, 4.4), (17, -21, 4.6), (25, -37, 4.6), (28, -38, 3.4), (26, -29, 2.6), (22, -23, 1), seed=6, dry=1, split=0, cuts=((.36, 2.2, 1, -.6), (.45, 2.2, 1, -.6))),
    Stroke((3, -25, 3), (7, -15, 3.8), (12, -13, 3.8), (20, -23, 3.4), (22, -23, 2.6), (20, -14, 1), seed=6, dry=1, split=0),
    Stroke((-2, -16, 2.2), (4, -20, 2.2), (8, -10, 2), (9, 0, 2), seed=7, dry=1, split=0),
    Stroke((-7, -16, 2.2), (-13, -25, 2.2), (-18, -12, 2), (-23, 0, 2), seed=7, dry=1, split=0)], [("""
.###......###.
#####...######
##############
.############.
...#########..
....#######...
.....#####....
......###.....
.......##.....""", 6, -39), (""".........#####
......###.....
....##........
...#..........
..#...........
.#............""", 14, -48), ('....####\n..##....\n.#......\n#.......', 9, -48)])
# all four in one: the tiger's body and head, the crane's wings on its back, the snake for a tail, the mantis' hook for a paw
CHIMERA = Beast([
    Stroke((16, -25, 8), (11, -26, 11), (4, -25, 12), (-9, -22, 11), (-17, -20, 9), (-24, -17, 6), seed=4, dry=1, split=0, run=0, cuts=((.17, 4, 7, -.8), (.3, 3, 5, .6), (.44, 4, 7, -.75), (.58, 3.4, 5, .85))),
    Stroke((-20, -18, 6), (-32, -15, 6), (-39, -24, 6), (-32, -34, 6), (-38, -44, 6), (-46, -45, 7), (-54, -41, 2.4), seed=3, dry=1, split=0, run=.12), Stroke((-42, -41, 3.4), (-48, -36, 3), (-53, -34, 1.4), seed=2, dry=1, split=0),
    Stroke((2, -28, 6), (0, -42, 12), (-6, -56, 17), (-16, -68, 22), seed=4, dry=.18, split=.5, hairs=4, part=3.4), Stroke((-4, -27, 5), (-13, -38, 9), (-25, -47, 12), (-34, -52, 13), seed=9, dry=.2, split=.5, hairs=4, part=3),
    Stroke((13, -16, 6.4), (20, -12, 6), (28, -18, 5.4), (37, -20, 5), (42, -11, 3), (41, -5, 1), seed=6, dry=1, split=0, cuts=((.42, 2.2, 1, -.6), (.55, 2.2, 1, -.6))),
    Stroke((2, -16, 6.4), (6, -9, 5.4), (3, -2, 4), (12, 0, 4), seed=6, dry=.6, split=.2), Stroke((-14, -13, 9), (-15, -8, 7), (-22, -5, 4.6), (-19, 0, 4), (-9, 0, 4), seed=7, dry=.6, split=.2)], [TIGER.dabs[0], ('r.\n.r\nr.', -58, -37)])
SNEAD = '''
....######.........
..##########.......
.######hh######....
.######h.########..
##################.
########....#######
########.......##..
.########..........
..###########......
....########.......
......####.........'''
P_ = lambda *q, **k: Stroke(*q, **{**dict(seed=5, dry=1, split=0), **k})
SNAKE1 = Beast([                                    # the snake in thin ink: a heavier neck, a wedge of a head with an eye
    P_((19, -3, 7), (8, 0, 9), (-8, 0, 8.6), (-20, -3, 7), (-30, -10, 4), seed=3, dry=.5, split=.3), P_((17, -9, 6), (8, -11, 9), (-6, -14, 10), (-13, -21, 9.6), (-6, -28, 9), (4, -30, 9))], [(SNEAD, 2, -26), ('...tt\nttt..\n...tt', 14, -28)])
SNAP = Beast([                                      # the snake at the foe: coil low, the neck one short bend, the head level with the shell
    P_((-1, -1, 6), (-10, 0, 7.4), (-19, -2, 7), (-26, -8, 4.6), (-24, -14, 2), seed=3, dry=.6, split=.3), P_((-6, -5, 5), (-14, -11, 8), (-11, -20, 8), (-1, -21, 8), (7, -13, 9))], [(SNEAD, 4, -4)])
SEIZE = Beast([                                     # the mantis at the foe: hind end up short, both hooks bent down over the shell
    P_((-3, -17, 6), (-9, -20, 8), (-17, -19, 7), (-24, -12, 2.4), seed=4, dry=.6, split=.2), MANTIS.strokes[1],
    P_((4, -27, 4), (12, -32, 4.8), (22, -30, 5.4), (28, -20, 4.6), (24, -8, 1.2), seed=6, cuts=((.45, 2.2, 1, .7), (.58, 2.2, 1, .7))), P_((3, -23, 3.4), (10, -23, 4), (17, -19, 4.4), (19, -11, 3), (14, -4, 1.2), seed=6),
    MANTIS.strokes[4], P_((-6, -16, 2.2), (-11, -23, 2.2), (-14, -10, 2), (-17, 0, 2), seed=7)], MANTIS.dabs)
MAUL = Beast([                                      # the tiger at the foe: head down on the shell, both paws round it
    P_((15, -17, 11), (5, -24, 12), (-9, -23, 11), (-18, -18, 8), (-26, -19, 3.6), (-33, -26, 4), (-40, -25, 4), seed=4, dry=.62, split=.25, run=0, cuts=LEAP.strokes[0].cuts),
    P_((13, -14, 6.4), (17, -6, 6), (24, -1, 5), (32, 0, 4), seed=5), P_((5, -16, 6.4), (8, -8, 5.8), (13, -1, 5), (21, 2, 4), seed=6), P_((-15, -14, 8), (-20, -7, 7), (-27, -4, 5), (-32, 0, 5), seed=7, dry=.6, split=.3)], [(HEADS['tiger'], 15, -8)])
def joined(b, i): S = list(b.strokes); S[i] = S[i].at(); (x, y, w), *r = S[i].pts; S[i].pts = [(x - 1, y - 6, w + 3), (x, y - 1, w + 2), *r]; return S
def hung(b): S = joined(b, 1); q = Beast(b.strokes); q.strokes = S; return Beast(joined(q, 3), b.dabs, b.first)      # thin ink: the fore and the hind leg run into the body
THIN = dict(snake=SNAKE1, tiger=hung(TIGER), leap=hung(LEAP), maul=hung(MAUL))
STRIKE = dict(snap=SNAP, seize=SEIZE, maul=MAUL)
BEASTS = dict(snake=SNAKE, crane=CRANE, tiger=TIGER, mantis=MANTIS)
def flat(st, n=9):                                  # a stroke as n points at even steps
    S, T = way(st.pts); L = [q[3] for q in S]; return [next((q[:3] for q in S if q[3] >= j / (n - 1) - 1e-6), S[-1][:3]) for j in range(n)]
def blend(a, b, k):                                 # one stroke bends into another
    w = b if k >= .5 else a; P = [tuple(p + (q - p) * k for p, q in zip(u, v)) for u, v in zip(flat(a), flat(b))]; q = w.at(); q.pts = P; return q
