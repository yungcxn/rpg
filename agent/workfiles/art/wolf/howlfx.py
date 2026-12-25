"""howlfx.py: what the howl leaves, out of the picked clips' own drawing (voice.py wave, Land, sod, maw, drink, breath, wisp, laid, pipes, streaks), as clawfx.py's sheet:
howlfx_<level>.png, .txt; tight.py howlfx_1 howlfx_2 howlfx_3 after it. lanes (growl_a _b, bark, blast<breaths>, ribs, howl, howl_b, howl_<side>, ride): the land torn from where it
sets off (system/weapon/Howl/Lane.zig: the same front), their middle AHEAD px on; looking down and up only the right ones, the left are those mirrored. maw*, drink*, steam<breaths> round his mouth,
the rest round his feet or where they start. layers: his own, turf (green, for ground that grows some), air (what flies); a picture over 78 px is cut: far its right half, low its lower one"""
from game import *
import numpy as np, voice
from voice import dice
from show import Bit
from types import SimpleNamespace as NS
CELL, X0, Y0 = 208, 104, 124; FACE = dict(right=0, down=90, up=270); LEAN = dict(farleft=-20, left=-10, right=10, farright=20); AHEAD = dict(right=(40, 0), down=(0, 30), up=(0, -30)); FROM = dict(right=(60, 80), down=(120, 14), up=(120, 146))
voice.GX, voice.GY = np.meshgrid(np.arange(240), np.arange(160))
class Land(voice.Land):
    def __init__(s, c): Z = lambda v: np.full(voice.GX.shape, v, float); s.c = c; s.t, s.u, s.v, s.deep, s.lv = Z(-999), Z(0), Z(0), Z(0), 1; s.sods = []; s.n = 0
class Tape:                                          # a stage that only keeps what is drawn on it
    jolt = stop = 0
    def __init__(s): s.t, s.each, s.foes, s.acts, s.bits, s.got = 0, [], [], [], [], []; s.land = Land(s)
    def bit(s, *a, **k): s.bits.append(Bit(*a, **k))
    def dust(s, *a, **k): pass
    def flat(s, cell, x, y): s.got.append((cell.px, x, y))
    def put(s, cell, x, y, lift=0, **k): s.got.append((cell.px, x, y - lift))
    def shot(s, x0=0, y0=0):                         # this frame, px round x0, y0: (what lies or hangs there, what flies)
        s.got = []; [d(s, s.t) for d in list(s.each)]; s.land.draw(s); lies, flies = {}, {}
        for px, x, y in s.got: lies.update({(a + round(x) - x0, b + round(y) - y0): v for (a, b), v in px.items()})
        for b in s.bits:
            if not b.down or b.t < b.life: flies.update({(p + round(b.x) - x0, q + round(b.y - b.up) - y0): v for (p, q), v in b.cell().px.items()})
            b.t = b.t + 1 if b.down else b.t; b.down or b.step()
        s.bits = [b for b in s.bits if b.t < b.life]; s.t += 1; return lies, flies
def squash(f): voice.SQ = .5 if f == 'right' else .75; voice.sod.cache_clear()
def pictures(c, x0, y0, run, most=90):               # every frame as it runs, then every second, then every fourth: it only fades
    out = []; t = 0
    while t < most:
        n = 1 if t < run else 2 if t < run + 10 else 4; px = c.shot(x0, y0); [c.shot(x0, y0) for _ in range(n - 1)]; t += n; out.append((*px, 2 * n))
        if t > run and not px[0] and not px[1]: out.pop(); break
    return out
def lane(l, f, seed, spread, far, power, speed, w0, turn=0, deep=1., start=0):
    squash(f); random.seed(seed); c = Tape(); x, y = FROM[f]; ang = FACE[f] + turn; voice.wave(c, x, y, ang, spread, l, far, power, speed, None, w0, deep); a, b = AHEAD[f]
    return pictures(c, x + a, y + b, math.ceil(far * 1.5 / speed) + 1)
def mouths(l):                                       # his mouth round his feet, right as his voice goes out
    out = {}
    for w in map(str.split, open(f'{GAME}/howl_{l}.txt')):
        for n, k in (('blast1', 'blast'), ('howl1', 'howl'), ('snap_in0', 'bite'), ('breath1', 'fill')):
            if w[0] == n and w[2] == '4': x, y = map(int, w[w.index('mouth') + 1].split(',')); out[k, w[1]] = (x - 64, 88 - y)
    return out
def at_mouth(c, X, U, n, ticks=2): return [(*c.shot(X, -U), ticks) for _ in range(n)]
def me_(l, f, X, U, ang=None): return NS(level=l, f=1 if f == 'right' else 0, x=0, y=0, ang=ang, world=lambda k: (X, 0, U))
def steam(l, f, n):                                 # of a few the one that is the least a thin stick
    out = []
    for seed in range(250, 280):
        random.seed(seed); c = Tape(); g = f == 'right'; voice.breath(c, g * 3, (not g) * 2.5 + 1, -2 - 2 * (not g), g, l, 1 + .28 * n + .3 * (l == 1), 13 + 2 * l); fr = at_mouth(c, 0, 0, 13 + 2 * l)
        out.append((sum(len(a) / (1 + max(max(v) - min(v) for v in zip(*a))) for a, *_ in fr if a), seed, fr))
    return max(out, key=lambda o: o[:2])[2]
def rows(l):
    N = (1, 2) if l == 1 else (1, 2, 3); M = mouths(l)
    for i, f in enumerate(FACE):
        for k in 'ab': yield f'growl_{k}', f, lane(l, f, 100 + ord(k) + i, 50, 38 + l * 8, 1.4, 5, 7)
        yield 'bark', f, lane(l, f, 110 + i, 38, 36, 1, 7.5, 5)
        for n in N: yield f'blast{n}', f, lane(l, f, 120 + n * 5 + i, 38 + n * 7, 36 + n * 25, n, 7.5, 5)
        H = dict(spread=36 + 4 * l, far=88 + l * 8, power=(1.5, 2, 1.4)[l - 1], speed=8.5, w0=6, deep=(.8, .8, .55)[l - 1]); yield 'howl', f, lane(l, f, 150 + i, **H); yield 'howl_b', f, lane(l, f, 160 + i, **H)
        sides = {} if l == 1 else {k: v for k, v in LEAN.items() if f == 'right' or v > 0}
        for k, v in sides.items(): yield f'howl_{k}', f, lane(l, f, 170 + v + i, turn=v, **H)
        if l == 3: yield 'ribs', f, lane(l, f, 200 + i, 40, 74, 2, 7, 5); yield 'ride', f, lane(l, f, 210 + i, 14, 92, 2, 9, 9)
        squash(f); X, U = M['blast', f]
        for n in range(4) if l > 1 else range(3): random.seed(220 + n); c = Tape(); voice.maw(c, me_(l, f, X, U, FACE[f]), 4 + n * 2); yield f'maw{n}', f, at_mouth(c, X, U, 4 + n * 2)
        X, U = M['howl', f]
        for k, v in {'': 0, **sides}.items(): random.seed(230 + v); c = Tape(); voice.maw(c, me_(l, f, X, U, FACE[f] + v), 8); yield 'maw' + ('_' + k if k else ''), f, at_mouth(c, X, U, 8)
        for n, k, far, up in (('drink', 'bite', 28, 10), ('drink_far', 'fill', 40, 5)):
            X, U = M[k, f]; A, B = {'right': (far, 0), 'down': (5, far * .75), 'up': (5, -far * .75)}[f]; random.seed(240 + i); c = Tape(); voice.drink(c, me_(l, f, X, U), A, B, up, l); yield n, f, at_mouth(c, X, U, 20)
        if f != 'up':
            for n in range(4) if l > 1 else range(3): yield f'steam{n}', f, steam(l, f, n)
        if l == 3:
            for n, k in (('pipes', 8), ('pipes_few', 2)): random.seed(260 + i); c = Tape(); [voice.pipes(c, NS(x=0, y=0, f=1 if f == 'right' or j % 2 else -1), 1) for j in range(k)]; yield n, f, at_mouth(c, 0, 0, 14)
            squash(f); c = Tape(); x, y = FROM[f]; random.seed(270 + i); fr = []
            for t in range(48): t in (0, 5, 10) and voice.laid(c, x + AHEAD[f][0] * .3, y + AHEAD[f][1] * .3, FACE[f], 34, 30 + t, l); px = c.shot(x, y); t % 3 == 0 and fr.append((*px, 6))
            yield 'laid', f, [q for q in fr if q[0]]
            yield 'streaks', f, streaks(f)
    squash('right')
    if l == 2:
        random.seed(280); c = Tape(); c.bit(0, 0, 30, -.1, 0, -.1, .03, 26, 'Wyyb', shape='shard', sway=.25, rest=0, bounce=0); yield 'flake', 'right', at_mouth(c, 0, 30, 26)
        for j in range(3): random.seed(282 + j); c = Tape(); voice.laid(c, 60, 80, 0, 360, 9, 2, near_=0); yield f'rime{j}', 'right', [(*q[:2], 6) for t in range(36) for q in [c.shot(60, 80)] if t % 3 == 0 and q[0]]
    if l == 3:
        for j in range(4): random.seed(290 + j); c = Tape(); voice.wisp(c, 0, 0, 0, 0, 18); yield f'wisp{j}', 'right', at_mouth(c, 0, 0, 18)
        random.seed(295); c = Tape(); c.bit(0, 0, 0, 0, 0, .35, -.004, 26, 'pnn', shape='chip', drag=1); yield 'mote', 'right', at_mouth(c, 0, 0, 26)
def streaks(f):                                      # along the leap as his strip has it, from the tick his voice goes out
    go = []; lift = []
    for w in map(str.split, open(f'{GAME}/howl_3.txt')):
        if w[:2] == ['ride', 'right']: go.append(float(w[w.index('go') + 1]) if 'go' in w else 0); lift.append(float(w[w.index('lift') + 1]) if 'lift' in w else 0)
    c = Tape(); me = NS(x=0., y=0, lift=0, f=1, level=3); voice.streaks(c, me, 10); out = []
    for t in range(16):
        i = min(6 + t, len(go) - 1); me.x += go[i]; me.lift = lift[i]; px, _ = c.shot(round(me.x), 0)
        if f != 'right': s = 1 if f == 'down' else -1; px = {(round((-y - 4) * 1.7) - 7, round(x * .75) * s - 9): v for (x, y), v in px.items()}
        out.append((px, {}, 2))
    return out
def sheet(l):
    R = list(rows(l)); size = (max(len(fr) for *_, fr in R) * CELL, len(R) * CELL); Q = {a + b: Image.new('RGBA', size) for a in ('', 'turf', 'air') for b in ('', 'far', 'low', 'lowfar')}; P = {k: i.load() for k, i in Q.items()}; out = []; bad = 0
    for r, (n, f, fr) in enumerate(R):
        A = [q for a, b, _ in fr for q in (*a, *b)]; mid = [(min(v) + max(v)) // 2 if max(v) - min(v) >= 78 else 999 for v in zip(*A)]
        assert all(m == 999 or max(v) - min(v) < 156 for v, m in zip(zip(*A), mid)), (n, f)
        for i, (lies, flies, ticks) in enumerate(fr):
            for px, what in ((lies, ''), (flies, 'air')):
                for (x, y), v in px.items():
                    if 0 <= x + X0 < CELL and 0 <= y + Y0 < CELL: P[('turf' if v in 'gl' and not what and n[:3] not in ('maw', 'dri', 'ste') else what) + ('low' if y > mid[1] else '') + ('far' if x > mid[0] else '')][i * CELL + x + X0, r * CELL + y + Y0] = RGB[v] + (255,)
                    else: bad += 1
            out.append(f'{n} {f} {i} ticks {ticks}')
    for k, i in Q.items():
        p = f'{GAME}/howlfx_{l}{k and "_" + k}.png'
        if not k or i.getbbox(): i.save(p)
        elif os.path.exists(p): os.remove(p)
    open(f'{GAME}/howlfx_{l}.txt', 'w').write('\n'.join(out) + '\n'); print(l, len(R), 'rows', len(out), 'pictures,', bad, 'px past a cell')
if __name__ == '__main__': [sheet(int(l)) for l in sys.argv[1:] or '123']
