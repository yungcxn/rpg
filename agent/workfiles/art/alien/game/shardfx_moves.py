# shardfx_moves.py: the Shard's effects cut loose from him, for game.py: a picture a phase, laid by the game at the mark or on the ground.
#   bite, bitebig        where he bites (metal_scale.splash size 1 and 1.7), by way: right, down, up; each frame 2 ticks          bitebig belongs to the shell that springs open
#   scar                 the combed turf under a blow, laid flat, 38 frames, a picture each second one          mown: the shorn grass of the grazer, flat, 64 frames, a picture each fourth
#   hound                the collie in his scales, the game's own walk frames, 6 a round, feet at 0,0; right only, left mirrors (the mob has no other view)          houndin: it runs together out of the hand (backwards: gone into it)
#   shut                 the shell closes over him in 6 frames (backwards in 5: it opens), his feet at 0,0, laid over him until its last, then he is hidden
#   ball                 the closed shell by its turn, 24 pictures a round: turn += px gone / R, R = 12.5 * (.96, 1.04, 1.16) by level. seen from the side as picked; down and up new: a crab from the front, rows of plates run toward us, away from us, half a round is like the other
#   ballbig, shutbig     level 1, heavy held: the shell whose claws catch, R 15.5; levels 2 and 3 take ball and shut
#   cone 12 frames, the horn's mouth at 0,0   tooth 18: 3 leans (0 14 28 degrees) of 6 lengths (4 7 10 13 16 20 px), its foot at 0,0   glob 3 sizes   pool 30 of 4 ticks   tripod: eye wide, eye small   burst 10
#   sail 17, round his feet, mark tie: its line   case right 20: opens 4, 9 a round, shuts 7; down (behind too) 16: opens 4, 9 a round, shuts 3   thrown 8 a round   flame0 flame1 (demon: none lit, lit) horn0 horn1 (at rest, blast) 12 a round, their foot at 0,0
# rules for the pen at the end: crack, ring, line, closing, hound_at, behind, streak
import os, sys; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from game import *
import scene, random, shard, metal_scale as ms, shard_moves as sm, shardshape_moves as sh
ONLY = dict(case=('right', 'down'), scar=('right', 'down'), mown=('right',), hound=('right',), houndin=('right',), **{n: ('right',) for n in ('tooth', 'glob', 'pool', 'tripod', 'burst', 'flame0', 'flame1', 'horn0', 'horn1')}); NAMES = ('bite', 'bitebig', 'scar', 'mown', 'hound', 'houndin', 'shut', 'ball', 'cone', 'tooth', 'glob', 'pool', 'tripod', 'burst', 'sail', 'case', 'thrown', 'flame0', 'flame1', 'horn0', 'horn1', 'ballbig', 'shutbig'); TURNS = 24; RADIUS = (.96, 1.04, 1.16)
def loose_(level, f, start, n, name, every=1, ticks=2):
    c = Tape(); me = sm.make(c, 88.0, 50.0, level, 'right'); c.me = me; random.seed(4); c.metal.shed = lambda *a, **k: None; start(c, me); out = []
    for i in range(n):
        R = [r for r in c.shoot() if r.name == name]; c.t += 1; c.recs = []
        if i % every == 0: px = {q: v for r in R for q, v in r.px.items()}; px and out.append(Frame({'fx': px}, ticks * every))
    return out
def ball_front(level, turn, d):                      # new: he rolls toward us (d 1) or away (-1). a round body of plates in rows, each row a chord; the points of a row lie against the way he turns; claws at both ends of the axle
    R = 12.5 * RADIUS[level - 1]; px = {}; far = {}
    c = Tape(); me = sm.make(c, 88.0, 50.0, level, 'right'); turn = round(turn / math.tau * TURNS) % (TURNS // 2) * math.tau / TURNS; nod = math.sin(turn * 2) * 12; claws = {}      # a crab from the front: both claws up past the shell's shoulders, four legs a side that run round with it. half a round looks like the other: 12 pictures
    for sx in (-1, 1):
        a = math.radians(40 + nod * sx * .3); root = sx * math.cos(a) * (R + 3), -R - math.sin(a) * (R + 3); claws.update(ink(ms.own_limb([(sx * R * .5, -R * 1.5, 3), (*root, 2.6)]))); claws.update(ms.small(c.metal, 'crab', root, -90 + sx * (38 + nod), .56))
        for i in range(4):
            w = turn * d + i * math.tau / 4 + .4; y = 2 + math.sin(w) * R * .62; o = 1 + .25 * math.cos(w); far.update(ms.own_limb([(sx * R * .7, y * .8 - R, 2.6), (sx * (R + 4.5 * o), y - R - 2.5, 2), (sx * (R + 8 * o), y - R + 3.5, 1)])); far[round(sx * (R + 8 * o)), round(y - R + 3.5)] = 'W'
    for x in range(-24, 25):
        for y in range(-24, 25):
            r = math.hypot(x, y); edge_ = R + 1.2 + (1.4 if (x // 4) % 2 else 0) * (abs(x) > 3)
            if r > edge_: continue
            w = math.asin(max(-1, min(1, y / (R + 2.6)))); half = math.sqrt(max(4, (R + 1.5) ** 2 - y * y)); g = math.asin(max(-1, min(1, x / half))) * 1.5 + .5; v = (w - turn * d) * 8 / math.tau; row = math.floor(v); u = (g + row % 2 * .5) % 1; q = v + d * (abs(u - .5) * .9 - .22); r2 = math.floor(q)
            if r2 != row: row = r2; u = (g + row % 2 * .5) % 1
            a = q - r2; a = a if d > 0 else 1 - a; l = (x * .55 + y * .85) / R; edge = a > .84 or abs(u - .5) > .44 and a < .6; hot = (row * 5 + math.floor(g)) % 4 == 0 and (row + math.floor(g)) % 2 == 0 and .5 < a < .8
            px[x, y] = 'k' if edge and l > -.55 else 'n' if edge else 'W' if hot and l < .3 else ('y' if a > .4 else 'b') if l < -.35 else ('b' if a > .45 else 'n') if l < .25 else 'n' if a > .4 or l < .5 else 'k'
    return {**ink(far), **claws, **ink({(x, y - round(R)): c for (x, y), c in px.items()})}
def ball(level, f):
    if f != 'right': return [Frame({'fx': ball_front(level, i * math.tau / TURNS, 1 if f == 'down' else -1)}, 2) for i in range(TURNS)]
    c = Tape(); me = sm.make(c, 88.0, 50.0, level, 'right'); c.me = me; me.hidden = True; R = 12.5 * RADIUS[level - 1]; st = dict(a=0.0, k=1.0, on=True, R=R); d = ms.shell(c, me, c.metal, R, st); out = []
    for i in range(TURNS): st['a'] = i * math.tau / TURNS; c.recs = []; c.who = d; d(c, round(i * 180 / 14 / TURNS * 2)); out.append(Frame({'fx': {q: v for r in c.recs if not r.flat for q, v in r.px.items()}}, 2))
    return out
def shut(level, f):                                  # its rows close over him from the tail to the head; from the front and behind from the feet up
    if f != 'right': B = ball_front(level, 0, 1 if f == 'down' else -1); top = min(y for _, y in B); return [Frame({'fx': ink({q: v for q, v in B.items() if v != 'k' and q[1] > top * (i + 1) / 6 - 2.4 * scene.noise2(q[0] // 3, 1)}) if i < 5 else B}, 2) for i in range(6)]
    c = Tape(); me = sm.make(c, 88.0, 50.0, level, 'right'); c.me = me; R = 12.5 * RADIUS[level - 1]; st = dict(a=0.0, k=0.0, on=True, R=R); d = ms.shell(c, me, c.metal, R, st); out = []; ms.body_scale.STATE['head'] = set()
    for i in range(6): st['k'] = (i + 1) / 6; c.recs = []; c.who = d; d(c, i); out.append(Frame({'fx': {q: v for r in c.recs if not r.flat for q, v in r.px.items()}}, 2))
    return out
# ---- the heavies of the nine: what flies, lies and stands on its own
def tip(me): h = me.hand(); return round(me.x + h[0] + me.c.metal.len() - 1) - round(me.x), round(me.y + 1) - round(me.y) - round(-h[1])      # where the horn's mouth is
def quarter(px, f): return px if f == 'right' else {(-y, x): c for (x, y), c in px.items()} if f == 'down' else {(y, -x): c for (x, y), c in px.items()}
def cone(level, f):                                  # the horn's mouth at 0,0. down and up: the same school, turned a quarter
    at = [];  K = loose_(level, 'right', lambda c, me: (at.append(tip(me)), ms.cone(c, me, c.metal)), 13, 'cone.<locals>.d'); (x0, y0), = at; [setattr(k, 'L', {'fx': quarter({(x - x0, y - y0): v for (x, y), v in k.L['fx'].items()}, f)}) for k in K]; return K
TEETH = (4, 7, 10, 13, 16, 20); LEANS = (0, 14, 28)
def tooth(level): ms.wear(level); return [Frame({'fx': shard.tongue(level, (0, 1), -90 + a, (h / shard.SL[level - 1], 0, 0, 0, shard.prof((0, 1.9, 1.9), (.5, 1.5, 1.5), (1, .1, .1))), 0, 1, 0, 0)}, 2) for a in LEANS for h in TEETH]
def glob(level, f): return [Frame({'fx': ink({(a, b): 'W' if a + b < -r * .7 and not j else 'i' if a + b < 1 else 'p' for a in range(-5, 6) for b in range(-5, 6) if math.hypot(a, b) < r})}, 2) for j, r in enumerate((4.2, 3, 1.8))]
def pool(level, f): return loose_(level, 'right', lambda c, me: shard.pool(c, me.x, me.y, 21, 58), 59, 'pool.<locals>.d', 2)
def stand(level, f):
    ms.wear(level); Q = shard.cast(shard.cellof('tripod').px, level); eye = lambda r: ink({(i + 3, j + 1 - 23): 'W' if r > 6 or i + j < 0 else 'y' for i in range(-3, 4) for j in range(-3, 4) if i * i + j * j < r}); return [Frame({'fx': {**Q, **eye(r)}}, t) for r, t in ((11, 4), (6, 10))]
def burst(level, f):
    def three(c, me): [(setattr(c, 'wounds', []), ms.splash(c, me.x, me.y, 8, a, 1.7, 150)) for a in (-90, -30, 210)]
    return loose_(level, 'right', three, 14, 'splash.<locals>.d')
SWEEP = 17, 11                                       # frames from side to side; px the sail flies above the turf
def sail_at(i, f):                                   # where it is on frame i of the sweep, px from his feet, and the angle it is held at. right: the scenes' own. down and up: from the side his hand is on, round before him to the other
    a = 78 - 156 * EASE['both']((i + 1) / SWEEP[0]) if i >= 0 else 78; r = min(1, .3 + max(0, i) / 5); w = math.radians(a)
    if f == 'right': return 16 + 46 * r * math.cos(w), (17 if a > 0 else 15) * r * math.sin(w), a * .5, a
    d = 1 if f == 'down' else -1; return -d * 38 * r * math.sin(w), d * (15 + 40 * r * math.cos(w)), d * (90 + a * .5) if d > 0 else -90 + a * .5, a
def sail(level, f):                                  # round his feet, its line tied to the mark tie; a ghost of itself behind it. from behind it lies before he does
    ms.wear(level); T = shard.SHAPES['kite'][0]; g = (T[0] * .95, 0, 0, 0, T[4]); out = []
    def one(i, fake=None):
        x, y, a, _ = sail_at(i, f); w = math.radians(a); return x - 10 * math.cos(w) if f != 'right' else x - 10, y - SWEEP[1] - (10 * math.sin(w) if f != 'right' else 0), a
    for i in range(SWEEP[0]):
        x, y, a = one(i); px = shard.tongue(level, (x, y), a, g, i * 2, 1, 0, 1, 1, 0, True, 'pleat')
        for j in (1, 2):
            u, v, b = one(max(-1, i - j)); [px.setdefault(q, 'g') for q in shard.tongue(level, (u, v), b, g, i * 2, 1, 0, 1, 1, 0, False, 'pleat') if soft(q[0], q[1], i + j) > .4 + .14 * j]
        px = {(round(p), round(q)): c for (p, q), c in px.items()}; out.append(Frame({'fx': px}, 2, dict(tie=(round(x + (1 if f == 'right' else 0)), round(y)))))
    return out
STAND_AT = dict(right=(26, 1), down=(0, 26), up=(0, -33)); HOME_AT = dict(right=(34, 1), down=(0, 30), up=(0, -44))      # where the tripod stands, and where the hound comes back to his hand
OPEN_ = '''
....kkkkkkkkk....
...kyWk...kybk...
..kkkkkkkkkkkkk..
.kyyyyyyyyyyyybk.
kykkkkkkkkkkkkkbk
kykpppppppppppkbk
kbkpiiiiiiiiipkbk
kbkiiiiiiiiiiiknk
kWyyyyykWkyyyybnk
kkkkkkkkWkkkkkkkk
kybbbbbkkkbbbbbnk
kybbbbbbbbbbbbbnk
kybbbbbbbbbbbbnnk
kbnnnnnnnnnnnnnnk
.kkkkkkkkkkkkkkk.'''[1:].split('\n')      # new, for down and up: the case from its broad side, its jaws apart: a dark mouth that glows, the cloud wells up out of it
def case_front():
    grid = lambda G: {(x - 8, y - len(G) + 1): c for y, w in enumerate(G) for x, c in enumerate(w) if c != '.'}; shut_, open_ = grid(sh.CASE_), grid(OPEN_)
    half = {**{q: c for q, c in open_.items() if q[1] > -7}, **{(x, y + 3): c for (x, y), c in open_.items() if y < -9}}; ajar = {**half, **{(x, -7): 'W' if x % 3 else 'i' for x in range(-6, 7)}}
    def cloud(t):                                    # three puffs one after the other: each swells over the mouth, rises, thins
        px = dict(open_); up = {}
        for i in range(3):
            q = ((t + 3 * i) % 9) / 9; x, y, r = (-3, 4, 0)[i] + 1.6 * math.sin(q * 5 + i), -7 - 13 * q, (2.2 + 4 * q) * (1 if q < .7 else .7)
            for a in range(-9, 10):
                for b in range(-9, 10):
                    d = math.hypot(a, b * 1.15) / r
                    if d < 1 and round(y + b) < -5 and not (q > .7 and soft(a + 9 * i, b + t, 2) < .45): c = 'W' if a + b < -r * .55 else 'i' if a + b < r * .5 else 'p'; k = (round(x + a), round(y + b)); up[k] = min(up.get(k, 'z'), c, key='Wipz'.index)
        px.update(up); return px
    F = [shut_, half, ajar, cloud(0), *(cloud(t) for t in range(9)), open_, half, shut_]; return [Frame({'fx': q}, 2) for q in F]
CASE_AT = dict(right=(24, 4), down=(-5, 21), up=(22, -19))      # its foot, px from his feet as he sets it down
def case(level, f):                                  # it opens in 4 frames, its mouth glows, 9 frames a round, it shuts in 6. 4 px nearer than his feet, 24 ahead
    if f != 'right': return case_front()
    c = Tape(); me = sm.make(c, 52.0, 50.0, level, 'right', 'suit'); c.me = me; out = []; at = []; g = shard.suit(c, me, c.metal, True, 1.0, None); c.puff = lambda *a, **k: None
    for i in range(52):
        next(g, None); c.t += 1; R = [r for r in c.shoot() if r.name == 'suit.<locals>.d']; c.recs = []
        for r in R: at = at or [round(me.x) + 24, min(y for _, y in r.px), max(y for _, y in r.px)]; out.append(Frame({'fx': {(x + round(me.x) - at[0], y - 4): v for (x, y), v in r.px.items()}}, 2))
    return [*out[:4], *out[6:15], *out[-7:]]
def flying(level, f):                                # a flame thrown: its head ahead, 12 px above its shadow; 8 pictures, over and over
    return [Frame({'fx': quarter(ink({(a, b): 'W' if q < .34 else 's' if q < .56 else 'o' if q < .82 else 'r' for a in range(-16, 7) for b in range(-6, 7) for q in [math.hypot(a / (6 if a > 0 else 17), b / (5.4 * (1 + min(0, a) / 26))) + (soft(a * .8 + t * 2.2, b * 1.2, 3) - .4) * .6 * (a < 2)] if q < 1}), f)}, 2) for t in range(8)]
def lit(level, h): return [Frame({'fx': ink(shard.flame({}, 0, 0, h(t), t * math.tau / .55 / 12))}, 2) for t in range(12)]      # stands on a mark fl
def moves(name, f, level):
    if name in NEW: return thin(NEW[name](level, f))
    if name in ('scar', 'mown') and f == 'right': return thin(made(name, f, level))
    return made(name, f, level)
def thin(fr): return sh.thin(fr, 24)
NEW = dict(cone=cone, tooth=lambda l, f: tooth(l), glob=glob, pool=pool, tripod=stand, burst=burst, sail=sail, case=case, thrown=flying, flame0=lambda l, f: lit(l, lambda t: 5 + t // 6 % 2), flame1=lambda l, f: lit(l, lambda t: 8 + 1.5 * l), horn0=lambda l, f: lit(l, lambda t: 3 + t % 3), horn1=lambda l, f: lit(l, lambda t: 7 + t % 3),
    ballbig=lambda l, f: big_ball(l, ball, f), shutbig=lambda l, f: big_ball(l, shut, f))
def big_ball(level, g, f):                           # heavy held at level 1: the shell whose claws catch is as wide as the oldest form's, 15.5
    global RADIUS
    if level > 1: return []
    was, RADIUS = RADIUS, (15.5 / 12.5, *RADIUS[1:])
    try: return g(level, f)
    finally: RADIUS = was
def made(name, f, level):
    if name in ('bite', 'bitebig'): return loose_(level, f, lambda c, me: ms.splash(c, me.x, me.y, 0, dict(right=0, down=90, up=-90)[f] if name == 'bite' else -90, 1.0 if name == 'bite' else 1.7, 150 if name == 'bite' else 340, z=3), 30, 'splash.<locals>.d') if name == 'bite' or f == 'right' else []
    if name == 'scar': return loose_(level, f, lambda c, me: ms.scar(c, me.x, me.y, 12, 1), 38, 'scar.<locals>.d', 2) if f == 'right' else [Frame({'fx': {(y * 2 // 1, x): v for (x, y), v in k.L['fx'].items()}}, k.ticks) for k in made('scar', 'right', level)]
    if name == 'mown': return loose_(level, f, lambda c, me: shard.mown(c, me.x, me.y, 14), 64, 'mown.<locals>.d', 4)
    if name in ('hound', 'houndin'): ms.wear(level); return [Frame({'fx': {**(lambda q: q if name == 'hound' else ms.part(q, (12, -9), 180, (i + 1) / 5, i))(ms.cast(shard.cellof('collie', 'walk', i).px, level, i * 7.2))}}, 4 if name == 'hound' else 2) for i in range(8 if name == 'hound' else 5)]
    return dict(ball=ball, shut=shut)[name](level, f)
# ---- rules for the pen: what reaches, no picture a place. python3 game/shardfx_moves.py -> scratch/alien/shard2/pen.txt, cases with their px. t, k, i are frames of 2 ticks
def turn(a, b, f): return dict(right=(a, b), down=(-b, a), up=(b, -a))[f]      # a px ahead, b px to his right hand
def cracked(seed, f, far=78):                        # the crack's joints, 6 px apart: px ahead, px aside, a tooth's height, its lean
    R = random.Random(seed); n = round(far / 6); T = [(6 * i, (-1) ** i * R.uniform(1.2, 2.9), R.uniform(.7, 1.25) * (9 + 9 * i / n), R.uniform(-22, 22)) for i in range(n + 1)]; return T if f == 'right' else [(a, b * 1.9, h * .85, (-1) ** i * (17 + abs(l) * .6) * (1 if f == 'down' else -1) * -1) for i, (a, b, h, l) in enumerate(T)]      # seen along its way the teeth lean out to both sides
def crack(T, k, f):                                  # -> its px on the turf round where the club struck, and the teeth that stand: (picture of tooth, mirrored, x, y), the farther up the picture first. joint i begins .8 i frames late
    px = {}; stand_ = []; n = len(T) - 1
    for i, (a, b, h, lean) in enumerate(T):
        q_ = k - i * .8
        if q_ < 0 or q_ > 32: continue
        a2, b2 = T[min(n, i + 1)][:2]; w = (2.2 if q_ < 30 else 1.2) * (1 - .4 * i / n) * (.45 if i % 3 == 0 else 1)
        for q in range(7):
            u = q / 6
            for j in range(-1, round(w) + 1): x, y = turn(lerp(a, a2, u), lerp(b, b2, u) + j + (0, 1, 2, 0, -1, -2, 0)[(q + i * 2) % 7], f); px[round(x), round(y)] = 'g' if q_ > 18 + (q * 5 + i * 3) % 11 else 'k' if j < w - 1 and (q + i) % 5 else 'w'
        g = min(1, (q_ + 1) / 2.5) * (1 if q_ < 9 else max(0, 1 - (q_ - 9) / 8))
        if g > .2: L = lean + 14 * (f == 'right'); v = min(range(3), key=lambda v: abs(LEANS[v] - abs(L))); l = min(range(6), key=lambda l: abs(TEETH[l] - h * g)); x, y = turn(a, b, f); stand_.append((v * 6 + l, L < 0, round(x), round(y)))
    return px, sorted(stand_, key=lambda q: q[3])
RINGS = (26, 20, 14, 10); COUNT = 7                  # the tripod's look, px, a ring a count, 7 frames each, the last one frame; 74 px ahead of him, the tripod itself 26
def ring(k): r = RINGS[min(3, k // COUNT)]; return ms.eye_ring({}, r, k, k % COUNT < 3 and k < 21)      # flat on the turf, round the middle it looks at
def line(hand, tie, t, f):                           # the sail's line from his hand to the mark tie: scales one behind the other, 6 px apart, swimming out along it. right: none goes up before his face
    W = curve([hand, ((hand[0] + tie[0]) / 2, (hand[1] + tie[1]) / 2 + 3), tie]); D = [0]; [D.append(D[-1] + math.dist(a, b)) for a, b in zip(W, W[1:])]; L = D[-1]; m = max(2, round(L / 6.5)); px = {}
    for i in range(-1, m):
        d = (4.5 if L > 16 else 1) if i < 0 else 6 + (L - 6) * ((i + t * .16) % m) / m; j = max(1, min(len(W) - 2, next((k for k, q in enumerate(D) if q >= d), len(W)))); a, b = W[j - 1], W[j + 1]
        if i < 0 or f != 'right' or W[j][1] > W[0][1] - 3 or W[j][0] > W[0][0] + 4: ms.fish(px, W[j][0], W[j][1] + 1.2 * (i >= 0) * math.sin(i * 1.9 + t * .3), math.degrees(math.atan2(b[1] - a[1], b[0] - a[0])), 4.6, .5 * math.sin(i * 2 + t * .4), 1.2)
    return ink(px)
def closing(px, g, ang, t): return ms.part(px, (0, 0), ang, g, t)      # any shape, its hand at 0,0, that comes to be: g .2 .4 .6 .8 1, a frame each; backwards by .3 a frame: it goes to pieces
HERD = 22, 64                                        # frames the hound runs round them, px ahead of him their middle at the most natural
def hound_at(i, n=HERD[0]): t = (i + 1) / n; a = -math.pi * .8 + math.tau * 1.5 * t; r = lerp(46, 21, EASE['both'](t)); return math.cos(a) * r, math.sin(a) * r * .46      # round the middle of the foes; the first 4 frames eased in from his hand
BEHIND = dict(right=((-13, -20), (-34, -16)), down=((9, -32), (3, -58)), up=((8, -10), (4, 12)))      # level 3, a light: where the oldest shape closes, and where it strikes, of the foe there the near side
def behind(i, f, from_=(0, 0), to=None):             # frame i after the light's third -> (x, y, how far closed, does it strike), None: it swims with the rest again. from_: where its school swims
    A, B = BEHIND[f]; B = to or B
    if i < 5: v = EASE['both']((i + 1) / 5); return lerp(from_[0], A[0], v), lerp(from_[1], A[1], v), v * .55, False
    if i < 12: v = min(1, ((i - 4) / 3) ** 1.5); return lerp(A[0], B[0], v), lerp(A[1], B[1], v), .55 + .45 * v, i >= 7
    if i < 20: v = 1 - EASE['both']((i - 11) / 8); return lerp(from_[0], B[0], v), lerp(from_[1], B[1], v) - 9 * math.sin(math.pi * v), v, False
def streak(i, f, x, y): A = BEHIND[f][0]; a = dict(right=180, down=-90, up=90)[f]; px = {}; [ms.fish(px, lerp(x, A[0], (j % 5) / 5) + (0 if f == 'right' else (j % 3 - 1) * 3 * (1 - (j % 5) / 5)), lerp(y, A[1], (j % 5) / 5) + (j % 3 - 1) * 3 * (1 - (j % 5) / 5) * (f == 'right'), a, 6 - 2 * (j % 5) / 5, j + i * .5, 1.5) for j in range(9)]; return ink(px)      # frames 5 to 11: scales between where it closed and where it is
def cases():
    ms.wear(1)
    for f in ('right', 'down', 'up'):
        T = cracked(3, f); yield 'crackway', 0, dict(facing=f, joints=';'.join(','.join(f'{v:.2f}' for v in q) for q in T)), {}
        for k in (0, 2, 6, 10, 16, 24, 34, 41): px, up = crack([tuple(round(v, 2) for v in q) for q in T], k, f); yield 'crack', 0, dict(facing=f, k=k, teeth=';'.join(f'{v}{"m" * m},{x},{y}' for v, m, x, y in up) or '-'), px
    for k in range(0, 22, 2): yield 'ring', 0, dict(k=k), ring(k)
    for level in (1, 2, 3):
        ms.wear(level)
        for f in ('right', 'down', 'up'):
            for i, k in enumerate(sail(level, f)):
                if i % 5 == 1: hand = dict(right=(19, -14), down=(-8, -4), up=(9, -10))[f]; yield 'line', level, dict(facing=f, t=i, hand='%d,%d' % hand, tie='%d,%d' % k.marks['tie']), line(hand, k.marks['tie'], i, f)
        for kind in sh.KINDS:
            px = sh.made('hold_' + kind, 'right', level)[0].L['ushape']; yield 'shape', level, dict(kind=kind), px
            for g in (.2, .4, .6, .8): yield 'close', level, dict(kind=kind, g=g, angle=-34, t=7), closing(px, g, -34, 7)
    for f in ('right', 'down', 'up'):
        for i in range(20): x, y, c, s = behind(i, f, (10, -8)); yield 'behind', 3, dict(facing=f, i=i, school='10,-8', at=f'{x:.1f},{y:.1f}', closed=f'{c:.2f}', strikes=int(s)), streak(i, f, x, y) if 5 <= i < 12 else {}
def main():
    from shardpen_moves import rows
    N = {}; most = {}; out = []
    for rule, level, a, px in cases(): N[rule] = N.get(rule, 0) + 1; most[rule] = max(most.get(rule, 0), len(px)); out.append(f'{rule} {level} ' + ' '.join(f'{k}={v}' for k, v in a.items()) + (' px ' + rows(px) if px else ''))
    p = os.path.join(ROOT, 'agent/scratch/alien/shard2/pen.txt'); open(p, 'w').write('\n'.join(out) + '\n'); print('cases', N, 'most px', most, os.path.getsize(p) // 1024, 'KB')
if __name__ == '__main__': main()
