# shardfx2_moves.py: what the shapes of shardshape2_moves.py let fly, lay down or leave behind, as shardfx_moves.py: a picture a phase, laid by the game, layer fx; t and i are frames of 2 ticks
#   rut 4          a torn line of turf 12 px long, flat, its middle at 0,0: 0 fresh, 1 to 3 grown over; one each 9 px behind whatever is dragged
#   hook 6         butcher: the hook alone, the line's end at 0,0 (mark tie): 0 to 3 as it flies, over and over, 4 as it lies and is dragged, 5 in a foe's hide as it is hauled in
#   saw 4          lumberjack: the saw as it runs by itself, its handle at 0,0, over and over, 6 and 7 px above its shadow in turn (right)      boughs 13: the torn green its tree leaves in the air as it falls the way of the side, the tree's foot at 0,0, laid with the frame it lands on
#   clod 8, right  cowboy: torn turf with earth under it, two sizes of 4 each, over and over, its middle at 0,0
#   ball 12        gunslinger: the hot iron, sizes 1 2 3 (R 2.6 4.2 6.2) of 4 each, over and over, flying the way of the side, its middle at 0,0, 14 px over its shadow (right); of its tail no px is drawn that lies behind the place it turned at
#   wolf 11        the second wolf, his feet at 0,0, looking the way of the side: 0 1 it walks, 2 it crouches, 3 it leaps, 4 to 6 it comes to be, 7 to 10 it goes to pieces into his paw       tread 2, right: a tread in the turf, new, old
#   bird 10        vulture: the bird out of his hand, its feet at 0,0, looking the way of the side: 0 1 it flies, 3 frames each, 2 it falls, 3 it stands and hacks, 4 5 it leaves his fist, 6 to 9 it goes to pieces over it
#   shade 12, right  its shadow as it hunts, its middle at 0,0, flat: 7 9 11 13 15 17 px to each side, wings up, then the same with wings down
#   glint 6, right cursed: a cold star on the mark mouth, 3 frames before step and as the blade is home
# rules for the pen at the end: hunts, streak; hair, marked; hook_at, hauled, dragged, chain; sawn, notch, homing; clod_at; ball_at; wolf_at, wolf_bites
import os, sys; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from game import *
import scene, random, shard, metal_scale as ms, shard_moves as sm, shardshape_moves as sh, shardfx_moves as fx, shardshape2_moves as s2, shape_d as sd, mob
WAY = dict(right=0, down=90, up=-90)
def actor(level, f, kind): c = Tape(); me = sm.make(c, 88.0, 50.0, level, f, kind); c.me = me; return c, me, c.metal
def drawn(level, f, kind, t, ang=None, hot=True, k=1.0, lit=0):      # a shape by itself, its hand at 0,0, pointing the way he looks
    c, me, m = actor(level, f, kind); c.t = t; m.lit = lit; m.busy = 1; return sh.whole(s2.F_[kind](m, (0, 0), WAY[f] if ang is None else ang, ms.SIZE[level - 1] * k, t, hot))
BALL = (2.6, 4.2, 6.2), (8, 9.5, 11.5), (5, 8, 21)      # gunslinger: its size, px a frame, px to each side it takes, struck once, twice, thrice; harm 1 2 3
def rut(level, f):
    px = {}
    for i in range(12): w = 1 + (2 < i < 9) + (i in (5, 6)); px.update({(i - 6, j - 1): 'k' if j == 0 and w > 1 else 'w' for j in range(w)}); px[i - 6, w - 1] = 'g'; w > 1 and i % 4 == 1 and px.__setitem__((i - 6, -2), 'g')
    if f != 'right': px = {(y, x): c for (x, y), c in px.items()}
    old = lambda q, c, n: 'g' if n and soft(q[0] * 2, q[1] * 3, 3) < .28 * n else c
    return [Frame({'fx': {q: old(q, c, n) for q, c in px.items() if not (n == 3 and soft(q[0], q[1], 5) < .45)}}, 30) for n in range(4)]
def hook(level, f): return [*(Frame({'fx': drawn(level, f, 'butcher', 12 * i)}, 2, dict(tie=(0, 0))) for i in range(4)), Frame({'fx': drawn(level, f, 'butcher', 0, hot=False)}, 2, dict(tie=(0, 0))), Frame({'fx': drawn(level, f, 'butcher', 20, k=.8)}, 2, dict(tie=(0, 0)))]
def saw(level, f): return [Frame({'fx': drawn(level, f, 'lumberjack', i * 1 / 1.4 + 5)}, 2) for i in range(4)]
FALL = (9, 4, 12), (6, 26, 36), (4, 46, 60), (2, 70, 80)      # frames, and from which to which angle the tree leans on them, then it lies
def boughs(level, f):
    out = []; tail = []
    for i, (n, a, b) in enumerate((*FALL[1:], (4, 80, 90))):
        tail.append((a - (0, 22, 26, 22)[i] - 6, a + 2 * (i == 3), 0))
        for j in range(n if i < 3 else 4):
            px = {}; tail = [(u, v, w + 1) for u, v, w in tail if w < 5]
            for u, v, w in tail:
                for q in range(24):
                    e = math.radians(lerp(u, v, q / 23)); less = .34 + .13 * w + .3 * (1 - q / 23)
                    for r in range(24, 52):
                        if f == 'right': soft(r * 1.3, q * .5 + r * .3, 4) >= less and px.__setitem__((round(math.sin(e) * r) + 3, round(-math.cos(e) * r) - 5), 'g' if (r + q // 3) % 5 else 'n'); continue
                        y = round(-math.cos(e) * r + (1 if f == 'down' else -1) * math.sin(e) * r * .7) - 5; W = round((54 - r) * .55)      # toward us or away: as wide as the tree, highest at its middle
                        for x in range(-W, W + 1): soft(x * 1.1, r * .5 + q * .2, 4) >= less + .12 and px.__setitem__((x, y), 'g' if (x + r) % 5 else 'n')
            if j % 2 == 0 or n < 5: out.append(Frame({'fx': px or {(4, -20): 'g'}}, 4 if n > 4 else 2))
    return out
def clod(level, f): return [Frame({'fx': ink({(a, b): 'g' if b < -r * .3 else 'w' if (a + b + q) % 3 else 'n' for a in range(-r - 1, r + 2) for b in range(-r, r + 1) if math.hypot(a * .8, b) + .9 * soft(a * 2 + q, b * 2 + q, 3) < r + .4})}, 2) for r in (2, 3) for q in (0, 5, 11, 17)]
def ball(level, f):
    def one(r, q):
        H = [(-(4 - i) * (8, 9.5, 11.5)[(r > 3) + (r > 5)], .6 * math.sin(q * 1.6 + i)) for i in range(5)]; px = sd.trail_(H, r, q * 7); px.update(ink({(a, b): 'W' if math.hypot(a + .6, b + .6) < r * .62 else 's' if math.hypot(a, b) < r * .9 else 'o' for a in range(-9, 10) for b in range(-9, 10) if math.hypot(a, b) < r + .4})); return {p: c for p, c in fx.quarter(px, f).items()}
    return [Frame({'fx': one(r, q)}, 2) for r in BALL[0] for q in range(4)]
def wolf(level, f):
    row = dict(right=0, down=1, up=2)[f]; W = [ms.cast(mob.pose('wolf', i, row).px, level, i * 5) for i in range(4)]; a = WAY[f]; to = lambda px, g, i: ms.part(px, (0, -8), a, g, i)
    return [Frame({'fx': q}, t) for q, t in [(W[0], 6), (W[1], 6), (W[2], 6), (W[3], 2), *((to(W[2], g, i), 2) for i, g in enumerate((.3, .55, .8))), *((to(W[2], g, i), 2) for i, g in enumerate((.8, .6, .4, .2)))]]
def tread(level, f): px = {(a, b): 'n' for a, b in ((0, 0), (1, 0), (0, 1), (1, 1), (3, 0), (3, 1), (2, -1), (2, 2))}; return [Frame({'fx': px}, 56), Frame({'fx': {q: 'g' for q in px}}, 36)]
def bird(level, f):
    row = dict(right=0, down=1, up=2)[f]; W = {c: ms.cast(mob.pose('vulture', c, row).px, level, c * 5) for c in (6, 5, 4, 3)}; to = lambda g, i: ms.part(W[6], (0, -8), 180, g, i)
    return [Frame({'fx': q}, t) for q, t in [(W[6], 6), (W[5], 6), (W[4], 2), (W[3], 2), (to(.7, 0), 2), (to(.9, 1), 2), *((to(g, i), 2) for i, g in enumerate((.8, .6, .4, .2)))]]
SHADE = 7, 9, 11, 13, 15, 17
def shade(level, f): return [Frame({'fx': sd.wings(k, r)}, 6) for k in (1, 0) for r in SHADE]
def glint(level, f):
    out = []
    for k in range(6): l = 6 * (.5, 1, .85, .6, .4, .25)[k]; px = {(round(math.cos(w) * j / 2), round(math.sin(w) * j / 2)): 'W' if j < l * 1.4 else 'y' for a in range(4) for w in (math.pi / 2 * a + .5 * k / 6,) for j in range(round(l * 2) + 1)}; out.append(Frame({'fx': ink(px)}, 2))
    return out
NEW = dict(bird=bird, shade=shade, glint=glint, ball=ball, wolf=wolf, tread=tread, rut=rut, hook=hook, saw=saw, boughs=boughs, clod=clod)
ONLY = dict(shade=('right',), glint=('right',), rut=('right', 'down'), clod=('right',), tread=('right',)); NAMES = tuple(NEW)
def moves(name, f, level): ms.wear(level); return sh.thin(NEW[name](level, f), 12)
# ---- rules: px from his feet where he stands as the thing leaves him, a px ahead, b px to his right hand -> x, y
turn = fx.turn
HOOK = 112, 15, 9                                    # butcher: px it reaches, px a frame, px to each side of the line it takes one
def hook_at(i, hand, f, far=HOOK[0], high=9):           # the tie of the hook on frame i after it left, hand: the mark hand then, far: px ahead of him of whom it meets or its whole reach, high: his middle -> x, y, done
    a0 = dict(right=hand[0], down=hand[1], up=-hand[1])[f] + 2; n = max(3, round((far - a0 - 14) / HOOK[1])); q = min(1, (i + 1) / n); a = lerp(a0, far - 14, q)
    return (a, lerp(hand[1], -high + 3, q), i + 1 >= n) if f == 'right' else (lerp(hand[0], 0, q), a if f == 'down' else -a, i + 1 >= n)
def hauled(i, far, to=46): k = ((i + 1) / 11) ** 1.9; return far - (far - to) * k, 6 * math.sin(k * math.pi)      # whoever hangs on it, frame i of 11: px ahead of him, px off the ground
def dragged(i, far, to=40): n, j = divmod(i, 12); return far - (far - to) * (n + EASE['both'](min(1, (j + 1) / 8))) / 2      # the hook lies, frame i of 24: it comes as he heaves, 8 of 12 frames, and waits as he reaches for more line
def chain(hand, tie, t, slack, f):                   # scales one behind the other, 6.5 px apart, from his hand to the tie, swimming out along it; slack 0..1: how much it hangs (seen from the front or behind: how far it bows aside)
    bow = (0, 3 + 9 * slack) if f == 'right' else ((-1 if f == 'down' else 1) * 7 * slack, 0); W = curve([hand, ((hand[0] + tie[0]) / 2 + bow[0], (hand[1] + tie[1]) / 2 + bow[1]), tie]); W = [(x, min(y, max(hand[1], tie[1]) + 2)) for x, y in W] if f == 'right' else W; D = [0]; [D.append(D[-1] + math.dist(a, b)) for a, b in zip(W, W[1:])]; L = D[-1]; m = max(2, round(L / 6.5)); px = {}
    for i in range(m):
        d = 3 + (L - 3) * ((i + t * (.16 if slack else .48)) % m) / m; j = max(1, min(len(W) - 2, next((k for k, q in enumerate(D) if q >= d), len(W)))); a, b = W[j - 1], W[j + 1]
        if f != 'right' or W[j][1] > W[0][1] - 3 or W[j][0] > W[0][0] + 4: ms.fish(px, W[j][0], W[j][1] + 1.2 * math.sin(i * 1.9 + t * .3), math.degrees(math.atan2(b[1] - a[1], b[0] - a[0])), 4.6, .5 * math.sin(i * 2 + t * .4), 1.2)
    return ink(px)
SAW = 22, 2.5, .5, 6, 15, .75                        # lumberjack: px ahead of him its handle starts, px a frame at first, more each frame, at most; frames in a trunk, px a frame there
def sawn(i): v = [min(SAW[3], SAW[1] + SAW[2] * (j + 1)) for j in range(i)]; return SAW[0] + sum(v)      # px ahead of where he stood, frame i after it left; a tree stops it with its handle 40 px before the trunk's middle. it cuts whoever is 8 to 44 px ahead of the handle, 13 to each side, once
def notch(i, f): w = 10 * (i + 1) / SAW[4]; px = {(-6 + a, -5 + b): 'k' if a < w - 2 else 'W' for a in range(round(w)) for b in (0, 1)}; return px if f == 'right' else {(a + 1, b): c for (a, b), c in {(x - 4, -5 + y): 'k' for x in range(round(w * .9)) for y in (0, 1)}.items()}      # the cut in the trunk, the tree's foot at 0,0; of the saw no px is drawn past its end
def homing(i, way, hand, seed=3, n=14, many=26):      # what lay out there swims back to his hand as scales: way (x, y) ..: places it lay on, n frames -> px; then the rule closing of hold_
    R = random.Random(seed); px = {}
    for j in range(many):
        (x, y), r = R.choice(way), R.random(); k = max(0, min(1, ((i + 1) / n - r * .3) / .7)); k = k * k * (3 - 2 * k)
        if k < 1: ms.fish(px, lerp(x, hand[0], k), lerp(y, hand[1], k) - 12 * math.sin(k * math.pi) * (r - .3), math.degrees(math.atan2(hand[1] - y, hand[0] - x)) + 30 * math.sin(j + i * .4), 5, j + i * .5)
    return ink(px)
def clod_at(n, i):                                   # cowboy: one clod on each second frame of the spin, the nth of them, i frames after it flew: px behind the wheel's foot (36 ahead of him), px aside, px off the ground, None: it is down. a foe behind him is hit by it, the fourth throws a small one down
    R = random.Random(n * 7 + 1); k = min(1, n / 13); side = R.choice((-1, 1)) * R.uniform(.5, 1.1); u = 1.9 + .5 * R.random(); v = 3.4 + 1.8 * k; up = 3 + sum(u - .27 * j for j in range(i)); far = v * i
    return (9 + far, (1 if side > 0 else -1) + side * (.15 * min(i, 27 / v) + .9 * max(0, i - 27 / v)), up) if up > 0 or not i else None
FOOT = dict(right=0, down=-6, up=25)                 # where the wheel stands, px to the side of his line: from behind it is held past his shoulder, or he hides it
def clod_aside(f, back): return FOOT[f] * max(0, 1 - back / 34)      # what a clod is to the side of the line besides, back: its px behind the wheel's foot: it leaves the wheel and is on the line as it passes him
def ball_at(i, n, far, near=46): v = BALL[1][n]; a0 = 54 if n == 0 else 50; d = far - 10 - a0; q = v * (i + 1); return (a0 + q, 1) if q < d else (max(12, far - 10 - (q - d)), -1)      # px ahead of him, its way; far: where the stone stands, or a wall. back at near px he has 3 frames to strike, at 12 it has him; the third goes out and bursts there
def ball_aside(i, end): return lerp(end, 0, min(1, i / 5))      # seen from the front or behind the gun's mouth is beside the line: px to the side the ball is on frame i after it was shot or struck, end: x of the mark end on that frame (shot), of the mark hand (struck)
WOLF = 46, 14, 15                                    # wolf: px behind the foe it stands, frames it runs home, px to each side it tears along
def wolf_at(i, far): t = (i + 1) / WOLF[1]; return lerp(far, 30, t), 15 * abs(math.sin(math.pi * t * 1.5)), 3      # px ahead of him, px off the ground, picture (3, the last two frames 2); a tread each third frame; whom it meets is torn along to 54 px ahead, 10 more for each. 2 frames crouched, then pictures 7 to 10, the paw falls 5 frames after it has landed
def wolf_bites(i, foe): return (lerp(WOLF[0], 32, EASE['both']((i + 1) / 3)), 0, 2) if i < 3 else (lerp(32, 17, EASE['into']((i - 2) / 3)), 5 * math.sin(math.pi * (i - 2) / 3), 3) if i < 6 else (17, 0, 3) if i < 12 else (lerp(17, WOLF[0], EASE['both'](min(1, (i - 11) / 8))), 4 * math.sin(math.pi * min(1, (i - 11) / 8)), (i // 3) % 2)      # the light: from its hit on, px past the foe's middle, px off the ground, picture; its bite is frame 5
HUNT = 22, 140, 17                                   # vulture: frames from one fall to the next, frames a full bar holds it (.0072 of it a frame), px to each side its shadow is at most. fall: harm 3, those it strikes stunned 26, small ones fly up
def leaves(i, f): up = EASE['into'](min(1, max(0, i - 1) / 8)); return dict(right=(28 + 10 * up, 0), down=(-34, 2), up=(34, -2))[f], 14 + 98 * up, 4 + i if i < 2 else i // 3 % 2      # it leaves his fist, frame i of 10: (x, y) from his feet, px off the ground, picture of bird. seen from the front or behind it goes up beside him
def hunts(i, a, b, first=False):                                  # frame i of the 22 from its rise at a to its blow on b (px, on the land) -> its shadow (x, y, picture of shade) or None, the bird (x, y, px off the ground, picture of bird, way -1 1) or None, frame of streak or None. first: it is up there already (leaves)
    w = 1 if b[0] >= a[0] else -1; s = h = k = None
    if i < 12: t = EASE['both']((i + 1) / 12); r = 17 - 10 * .7 ** (i + 1); s = lerp(a[0], b[0], t), lerp(a[1], b[1], t) + 1, min(range(6), key=lambda q: abs(SHADE[q] - r)) + 6 * (i // 4 % 2)
    elif i < 15: s = b[0], b[1] + 1, (11, 10, 9)[i - 12]
    elif i < 18: t = (i - 14) / 3; h = b[0] - lerp(14, 6, t) * w, b[1] + 1, lerp(100, 4, t), 2, w
    else: h = b[0] - 6 * w, b[1] + 1, 0, 3, w
    if i < 5 and not first: v = EASE['into']((i + 1) / 5); h = a[0] + (12 * v - 6) * w, a[1], 112 * v, i // 3 % 2, w
    return s, h, i - 15 if 15 <= i < 19 else None
def comes(i, f): t = EASE['both']((i + 1) / 13); x, y = dict(right=(lerp(70, 30, t), 0), down=(lerp(-52, -30, t), 2), up=(lerp(52, 30, t), -2))[f]; return (x, y), lerp(70, 10, t), i // 3 % 2 if i < 13 else 6 + i - 13      # it comes home, from the first frame of home_ on, 13 frames, then 4 to pieces: as leaves. from the right it looks at him, left
def streak(n):                                       # the way it fell, frame n of 4, its foot where it strikes 3 px on: a tall thin tear of air, gone from the top
    return ink({(round(q + math.sin(h * .2 + q) * .8), -h): 'W' if q % 3 == 0 else 'y' for q in (-7, -3, 0, 4, 8) for h in range(8 + abs(q) * 2, 100 - n * 22 - abs(q) * 5) if soft(q, h * .3, 2) > .3 + .08 * n})
CUT = 112, 15                                        # cursed: px of his one step, px to each side of it who is cut; all who were cut fall with click: harm 9, big ones 6
def hair(a, t, hot, k, f):                           # the way of the edge, a hair in the air from 16 px ahead of where he stepped off to 14 px behind him, a: px he has gone; hot while he goes; t the clock; k frames since click, it drops and is gone at 13. px from where he stepped off
    px = {}; b = a - 14
    for x in range(0, round(b - 16), 2) if b - 16 >= 4 and k <= 12 else ():
        u = x / (b - 16); y = -14 + 6 * (u - .5) + 1.5 * math.sin(math.pi * u); r = noise2(x + 16, 3, 5); d = round(k * k * .12 * (.6 + r))
        if hot or r > .35:
            p = (x + 16, round(y) + d) if f == 'right' else (round((y + 14) * .6) * (-1 if f == 'down' else 1), (x + 16) * (1 if f == 'down' else -1) - 14 + d); px[p] = 'W'; px[(p[0] + 1, p[1]) if f == 'right' else (p[0], p[1] + 1)] = 'W' if hot or (x + 16 + t) % 23 < 5 else 'y'
    return ink(px) if hot else px
def marked(w, high, s, f):                           # on each he has passed, until click, the line of the cut: w half his width, high his height, s 1 if he stands to the right of it or below, else -1; his feet at 0,0
    n = round(w * .9); return {((i, round(-high * .9 + s * i * .35) + j) if f == 'right' else (round(s * i * .35) + j, round(-high * .9) + i)): 'W' if j == 0 else 'r' for i in range(-n, n + 1) for j in (0, 1) if j == 0 or i % 3}
# ---- test cases: python3 game/shardfx2_moves.py writes them: rule, numbers in, px out as rows of letters (x y of the corner, then the rows), or numbers out
OUT = os.path.join(ROOT, 'agent/scratch/alien/shard_two/pen.txt')
def cases():
    f3 = ('right', 'down', 'up'); num = lambda v: ' '.join('none' if q is None else num(q) if isinstance(q, (tuple, list)) else str(int(q)) if isinstance(q, bool) else f'{q:.3f}'.rstrip('0').rstrip('.') for q in (v if isinstance(v, (tuple, list)) else (v,)))
    for f in f3:
        hand = dict(right=(19, -14), down=(-6, -2), up=(7, -20))[f]; tie = turn(90, 0, f)
        for i in (0, 2, 5, 9): yield 'hook_at', dict(i=i, hand=hand, facing=f, far=112), num(hook_at(i, hand, f)); yield 'hook_at', dict(i=i, hand=hand, facing=f, far=70), num(hook_at(i, hand, f, 70))
        for t, k in ((0, 0), (3, 0), (4, .5), (20, 1)): yield 'chain', dict(hand=hand, tie=tie, t=t, slack=k, facing=f), chain(hand, tie, t, k, f)
        for i in (0, 6, 14): yield 'notch', dict(i=i, facing=f), notch(i, f)
        for i in (0, 4, 8, 12): yield 'homing', dict(i=i, way=[turn(60 + 4 * q, 0, f) for q in range(6)], hand=hand, seed=3, n=14, many=26), homing(i, [turn(60 + 4 * q, 0, f) for q in range(6)], hand)
        for i in (0, 1, 4, 9): yield 'leaves', dict(i=i, facing=f), num(leaves(i, f))
        for i in (0, 6, 12, 14): yield 'comes', dict(i=i, facing=f), num(comes(i, f))
        for a, t, hot, k in ((30, 3, True, 0), (112, 12, True, 0), (112, 30, False, 0), (112, 47, False, 6), (112, 53, False, 12)): yield 'hair', dict(a=a, t=t, hot=int(hot), k=k, facing=f), hair(a, t, hot, k, f)
        for w, h, s in ((8, 16, 1), (18, 30, -1)): yield 'marked', dict(w=w, high=h, s=s, facing=f), marked(w, h, s, f)
    for i in (0, 3, 7, 10): yield 'hauled', dict(i=i, far=90), num(hauled(i, 90))
    for i in (0, 7, 11, 15, 23): yield 'dragged', dict(i=i, far=98), num(dragged(i, 98))
    for i in (0, 1, 5, 9, 30): yield 'sawn', dict(i=i), num(sawn(i))
    for n in (0, 1, 7, 18):
        for i in (0, 4, 9): yield 'clod_at', dict(n=n, i=i), num((clod_at(n, i),))
    for n in (0, 1, 2):
        for i in (0, 3, 8, 12): yield 'ball_at', dict(i=i, n=n, far=120), num(ball_at(i, n, 120))
    for f in ('right', 'down', 'up'):
        for b in (9, 20, 40): yield 'clod_aside', dict(f=f, back=b), num(clod_aside(f, b))
    for i in (0, 2, 5): yield 'ball_aside', dict(i=i, end=-19), num(ball_aside(i, -19))
    for i in (0, 5, 13): yield 'wolf_at', dict(i=i, far=110), num(wolf_at(i, 110))
    for i in (0, 2, 4, 8, 13, 19): yield 'wolf_bites', dict(i=i), num(wolf_bites(i, None))
    for i in (0, 4, 8, 11, 12, 15, 17, 18, 21):
        for a, b in (((40, 0), (100, -18)), ((100, -18), (30, 20))): yield 'hunts', dict(i=i, a=a, b=b), num(hunts(i, a, b))
    for n in range(4): yield 'streak', dict(n=n), streak(n)
def main():
    flat = lambda v: v if not isinstance(v, (list, tuple)) else ';'.join(','.join(f'{q:g}' for q in p) if isinstance(p, tuple) else f'{p:g}' for p in v); import shardpen_moves as pen, collections
    N = collections.Counter(); most = {}; L = [f'const {k} {v}' for k, v in dict(hook=HOOK, saw=SAW, ball=BALL, wolf=WOLF, hunt=HUNT, shade=SHADE, cut=CUT, fall=FALL, foot=tuple(FOOT.values())).items()]
    for rule, a, v in cases(): N[rule] += 1; px = isinstance(v, dict); px and most.update({rule: max(most.get(rule, 0), len(v))}); L.append(f'{rule} ' + ' '.join(f'{k}={flat(q)}' for k, q in a.items()) + (' px ' + (pen.rows(v) if v else 'none') if px else ' is ' + v))
    open(OUT, 'w').write('\n'.join(L) + '\n'); print('cases', dict(N)); print('most px', most, os.path.getsize(OUT) // 1024, 'KB')
if __name__ == '__main__': main()
