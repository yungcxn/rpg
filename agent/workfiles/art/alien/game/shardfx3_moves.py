# shardfx3_moves.py: what flies, lies or lives by itself of the eight shapes in shardshape3_moves.py, for game.py
#   skull 2 (shut, agape), its foot 8 px under 0,0   head 4 quarter turns, then 2 with the jaw open   dog, pup 2 (their bite; down and up 1)   bee 2 (wings), right only, left mirrors
#   sword0..4 by heat (0 .. 4 swords up), 16 angles of 22.5 degrees each, its hilt at 0,0   veilup 7 (it stands up)   veil 10 of 6 ticks (it walks)   whirl 15, hits on 2 6 10
#   lash, stung 8: the fire his tail leaves, light_imp and sting_imp, from 2 frames before the hit, behind him, from behind over him   moon 7 to 8: the half moon of light_mecha from 3 frames before the hit, over him, from behind under him, in the place of the pen's smear
# rules for the pen: hide, neck, swarm, flood, flay, fan (the swords on his back and called up), row (they come down). python3 game/shardfx3_moves.py -> scratch/alien/shard_three/pen.txt, cases with their px as in shardpen_moves.py
import os, sys; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from game import *
import random, scene, shard, metal_scale as ms, shape_a, shape_b, shape_e, shape_f, shardshape3_moves as s3, shardfx_moves as fx
T3 = ('right', 'down', 'up'); R = ('right',)
def actor(level, kind, f='right'): c, me, m = s3.sh.still(kind, f, level); return c, me, m
def skull(level, f):                                 # its middle 8 px over the spot it lies on. shut, agape: in flight three frames each; it lies shut
    c, me, m = actor(level, 'skeleton', 'right'); out = []
    for g in (0, 1): out.append(Frame({'fx': shape_e.f_skull(m, (-19, 1), 0, ms.SIZE[level - 1], 0, g, False) if f == 'right' else s3.skull_face(level, 0, 5 * g, f == 'up')}, 6))
    return out
def head(level, f):                                  # the thrown head by quarter turns (4), then its jaw open (2): out it rolls, at its furthest and on the way home it gapes. its hair streams out behind it
    out = []; b = dict(right=(-1, 0), down=(0, -1), up=(0, 1))[f]
    for i in range(6):
        px = {}
        for j, l in enumerate((9, 11, 13, 15)[:2 + level // 2 + 1]): s = (j - 1.2) * 3; w = 2 * math.sin(i * math.tau / 4 + j * 2); px.update(shape_b.rope([(b[0] * 4 + b[1] * s, b[1] * 4 + b[0] * s), (b[0] * (5 + l * .5) + b[1] * (s + w), b[1] * (5 + l * .5) + b[0] * (s + w)), (b[0] * (6 + l) + b[1] * (s - w), b[1] * (6 + l) + b[0] * (s - w))], 1.6, .5, i * 3 + j * 9))
        px.update(shape_b.face(shape_b.HEAD if i < 4 else shape_b.GAPE, (0, 0), 1, i % 4 if i < 4 else 0, i == 5)); out.append(Frame({'fx': {(round(x), round(y)): v for (x, y), v in px.items()}}, 4))
    return out
def dogs(f, g, t, hot): return shape_b.scaled(g, (0, 0), 1, t, hot) if f == 'right' else s3.spread(s3.DOG_FRONT if f == 'down' else s3.DOG_BACK)
def lesser(g): return [''.join(c for x, c in enumerate(r) if x not in (4, 9)) for y, r in enumerate(g) if y not in (4, 9)]      # the young head: two rows and two columns less
def dog(level, f): return [Frame({'fx': dogs(f, shape_b.DOG, 0, h)}, 4) for h in ((0, 1) if f == 'right' else (0,))]
def pup(level, f): return [Frame({'fx': shape_b.scaled(shape_b.PUP, (0, 0), 1, 0, h) if f == 'right' else s3.spread(lesser(s3.DOG_FRONT if f == 'down' else s3.DOG_BACK))}, 4) for h in ((0, 1) if f == 'right' else (0,))]
def bee(level, f):                                   # level 1 a slighter one, 3 with a belly and a longer sting; level 2 as picked
    out = []
    for t in (0, 1): o = {q: c for q, c in shape_e.tiny(t, 0).items() if c != 'k'}; o.update({(x, 0): 'k' for x in (-1, 1)}); o[-1, -1] = 'k'; level == 1 and [o.pop(q, None) for q in ((-3, 0), (2, -1), (2, 0))]; level == 3 and o.update({(-4, 0): 'W', (-2, 1): 's', (-1, 1): 'k', (0, 1): 'o', (1, 1): 'k', (3, 0): 'b', (1, -3): 'W'}); out.append(Frame({'fx': ink(o)}, 2))
    return out
def moon(level, f):                                  # mecha: the half moon of light_mecha, 8 frames, its first 3 before the hit; his feet at 0,0, over him, from behind under him. it stands for the pen's smear in that blow
    c, me, m = actor(level, 'mecha'); k = TALL[level - 1]; a0, a1, at = dict(right=(118, -40, (13, -9)), down=(202, 82, (-9, -3)), up=(22, -98, (9, -17)))[f]; out = []; n = len(c.each); shape_a.swipe(c, me, a0, a1, 32 * k, 45 * k, (.42 if f == 'right' else .86), at, 3, 7, 3, 12, False); d = c.each[n]
    for i in range(8): c.recs = []; d(c, c.t); out.append(Frame({'fx': {(round(x), round(y)): v for (x, y), v in c.recs[-1].px.items()} if c.recs else {}}, 2)); c.t += 1
    return [k for k in out if k.L['fx']]
HEAT = (0, .75, 1.5, 2.3, 3.1); TURNS = 16           # how hot with 0 .. 4 swords up; a sword by its angle
def sword(level, h): ms.wear(level); return [Frame({'fx': shape_f.hot_sword(HEAT[h], (0, 0), i * 360 / TURNS, ms.SIZE[level - 1], 0, h > 3, 36, 1.9)}, 2) for i in range(TURNS)]
TALL = (.86, 1, 1.14)
def nobody(level, f, t, up=1.0, lean=0.0, sl=0.0):   # from behind its front is shut: the folds run on where the dark was
    px = shape_f.nobody(t, 1, up * TALL[level - 1], lean, sl)
    if f == 'right': return px
    xs = {}; [xs.setdefault(y, []).append(x) for x, y in px]; Q = dict(px); dark = [(x, y) for (x, y), c in px.items() if c == 'k' and min(xs[y]) < x < max(xs[y]) and px.get((x, y + 1)) and px.get((x, y - 1))]
    for x, y in dark: Q[x, y] = 'nbyb'[(x - min(xs[y]) + y // 5) % 4]
    if f == 'down': Q.update({(x - 3, y): 'k' for x, y in dark if (x - 3, y) in px})
    return Q
WALK = {.22: math.tau / 30, .2: math.tau / 30, .15: math.tau / 30, .1: math.pi / 30}      # its folds, sway and hem go round in 60 ticks: the walk closes
def veil(level, f): return [Frame({'fx': nobody(level, f, s3.sh.Tick(3 * i, WALK), 1, .5 * (f == 'right'), .35)}, 6) for i in range(10)]
def veilup(level, f): return [Frame({'fx': nobody(level, f, i, lerp(.3, 1, EASE['out']((i + 1) / 7)))}, 2) for i in range(7)]
def whirl(level, f): return [Frame({'fx': shape_f.whirl(i, r * TALL[level - 1], 20)}, 2, hit={2: 'whirl', 6: 'whirl', 10: 'last'}.get(i, '')) for i, r in enumerate((15, 27, 34, 36, 36, 36, 35, 35, 34, 33, 30, 26, 21, 16, 11))]
LASH = dict(down=((-33, -32), (-44, -44), (-40, 2), (-12, 24)), up=((33, -30), (47, -36), (36, -66), (7, -66))); STUNG = dict(down=((-33, -32), (-43, -42), (-38, -2), (-10, 19)), up=((33, -30), (46, -34), (36, -58), (7, -53)))      # the way of the burning barb, seen from the front and behind
def lash(level, f, W=LASH, to=-14):                  # imp: the fire his tail leaves in the air over his head, 8 frames, its first 2 frames before the hit (light_imp; stung: sting_imp), his feet at 0,0, laid behind him; from behind over him
    out = []
    for k in range(8):
        px = {}
        for i in range(160):
            u = i / 159; w = (4.4 + .7 * (level - 2)) * math.sin(math.pi * min(1, u * 1.1)) * (1 - k / 8)
            if u > (k + 1) / 2 or u < (k - 1) / 7: continue
            if f == 'right': a = math.radians(lerp(-165, to, u)); r = 33 + 3 * math.sin(u * 3); at = lambda j: (6 + math.cos(a) * (r + j) * 1.02, -20 + math.sin(a) * (r + j) * .9)
            else:
                p0, p1, p2, p3 = W[f]; v = 1 - u; x, y = (v ** 3 * p0[q] + 3 * v * v * u * p1[q] + 3 * v * u * u * p2[q] + u ** 3 * p3[q] for q in (0, 1)); dx, dy = (3 * v * v * (p1[q] - p0[q]) + 6 * v * u * (p2[q] - p1[q]) + 3 * u * u * (p3[q] - p2[q]) for q in (0, 1)); d = math.hypot(dx, dy) or 1; s = -1 if f == 'down' else 1; at = lambda j: (x + s * -dy / d * -j, y + s * dx / d * -j)
            for j in [v / 2 for v in range(-12, 13)]:
                z = abs(j) / max(.4, w) + (scene.soft(i / 3, j + k * 2, 4) - .5) * .7
                if z < 1: q = at(j); px[round(q[0]), round(q[1])] = 'W' if z < .3 and k < 2 else 's' if z < .55 else 'o' if z < .8 else 'r'
        out.append(Frame({'fx': ink(px) if k < 5 else px}, 2))
    return out
def stung(level, f): return lash(level, f, STUNG, -34)
# ---- rules for the pen
RAGS = (14, 20, 21); REACH = (44, 50, 58)            # berserker: rags of his hide and how far they fly, by level
def hide(k, level, seed=3):                          # k frames after he struck himself: thrown out low, they stand in the turf from 7 on, those before him sink, those behind swim home from 15 on, one 1.6 frames after the other
    Q = random.Random(seed); px = {}; n = RAGS[level - 1]
    for i in range(n):
        w = math.radians(i / n * 360 + Q.uniform(-7, 7)); d = Q.uniform(.72, 1.12); h = Q.uniform(7, 15); m = Q.randrange(4); out = min(1, (k + 1) / 7); e = 1 - (1 - out) ** 2.2; b = max(0, min(1, (k - 15 - 1.6 * i * 22 / n) / 13)); q = e * (1 - b * b * (3 - 2 * b)); gone = 0 if i % 2 == 0 and math.cos(w) < .3 else max(0, k - 7 - i % 3)
        if b >= 1 or gone > 4: continue
        r = REACH[level - 1]; X, Y = math.cos(w) * r * d * q, math.sin(w) * r * .5 * d * q - 10 * (1 - e) - h * math.sin(math.pi * out) - 4 * math.sin(math.pi * b); a = math.degrees(math.atan2(math.sin(w) * .5, math.cos(w))) + 180 * (b > 0); u, v = math.cos(math.radians(a)), math.sin(math.radians(a)); o = {}
        for j in range(3 if m else 5): ms.fish(o, X - j // 2 * 4 * u - j % 2 * 3.4 * v, Y - j // 2 * 4 * v + j % 2 * 3.4 * u, a, 9 if k < 7 else 7 - 1.4 * gone, 0 if out >= 1 and b <= 0 else k * .5 + i, 2.2 if k < 7 else 1.8, 'W' if k < 2 else None)
        k < 6 and [ms.fish(o, X - u * (8 + 4 * j), Y - v * (8 + 4 * j), a, 7 - j, .4 * j, 1.4, 'r' if j % 2 else None) for j in range(1 + 2 * (i % 3 == 0))]; px.update(ink(o))
    return px
def neck(a, b, d, t, hot=False, level=2):                     # hellhound: from his palm (d 0) or out of a bite (d 1 2) to the next head, px round his feet; it swings 5 px while it goes
    g = 3 - .6 * d + .4 * (level - 2); L = math.dist(a, b); w = 5 * math.sin(t * .55 + d * 2) * min(1, L / 30); x, y = (a[0] + b[0]) / 2, (a[1] + b[1]) / 2; return {(round(p), round(q)): c for (p, q), c in shape_b.rope([a, (x - 4, y + w - 3), (x + 6, y - w), b], g, g - .3, t, 3 - d, hot).items()} if L > 3 else {}
def swarm(i, n, t, r=(14, 5, 10)):                   # beekeeper: bee i of n round the swarm's place: (x, y, height, flies left). the place moves 5 px a frame, bee i follows .7 i frames late; r is (6 3 5) on the way, (14 5 10) where it stays
    q = i * 2.399; g = 1 - .3 * (i % 3) / 2; w = .19 + .05 * (i % 4); p = q + t * w; return r[0] * g * math.cos(p), r[1] * g * math.sin(p * 1.3 + q), max(3, 14 + r[2] * g * math.sin(p * 1.7 + q * 2)), math.sin(p) > 0
def flood(i, n, a, b, t):                            # skeleton: his scales on their way over the turf from the heap to the skull, frame i of n
    k = EASE['both']((i + 1) / n); w = math.sin(math.pi * k); px = {}
    for j in range(16): u = max(0, k - .012 * j * (1 + w)); o = {}; ms.fish(o, lerp(a[0], b[0], u) + (3 + 6 * w) * math.sin(j * 2.4 + t * .3), lerp(a[1], b[1], u) - 3 * w - 3 - 2.5 * math.cos(j * 1.9 + t * .37), math.degrees(math.atan2(b[1] - a[1], b[0] - a[0])) + 22 * math.sin(j + t * .5), 6 if j < 9 else 4.4, j + t * .25, 1.5); px.update(ink(o))
    return px
def flay(px, u, t=0): return {(x, y): v if y - (min(q for _, q in px) + (max(q for _, q in px) - min(q for _, q in px) + 2) * u) + 2 * scene.noise2(x // 2, 0, 3) > 0 else shape_a.FLAY.get(v, v) for (x, y), v in px.items()}      # berserker, red: his own picture in other colours down to the line u, 1 for 12 frames, then to 0 in 50: his hide comes back from the feet up
BACK = dict(right=((-5, -15, -136), (-5, -15, -153), (-5, -14, -170)), down=((-4, -17, -140), (0, -19, -90), (4, -17, -40)), up=((4, -17, -40), (0, -18, -90), (-4, -17, -140)))      # mecha: the three on his back while he carries it, each x, y, angle; right as picked
STOOD_UP = dict(right=((-9, -21, -98), (-9, -20, -117), (-10, -19, -136), (-10, -18, -155)), down=((-7, -22, -112), (7, -22, -68), (-11, -19, -142), (11, -19, -38)), up=((7, -22, -68), (-7, -22, -112), (11, -19, -38), (-11, -19, -142)))      # called, one a press
WAY3 = dict(right=(1, 0), down=(0, 1), up=(0, -1)); AHEAD = dict(right=26, down=36, up=30); STEP = dict(right=23, down=17, up=17)
def fan(i, f, sink=0, up=0.0):                       # sword i (sword0 by its angle, its hilt there): on his back up 0, called up 1, 2 frames from one to the other; the fourth comes out of his hand. right and down laid before he is, up over him
    a, b = (BACK[f][i] if i < 3 else (12, -14, -88)), STOOD_UP[f][i]; e = EASE['both'](up); return round(lerp(a[0], b[0], e)), round(lerp(a[1], b[1], e) + .6 * sink), lerp(a[2], b[2], e)
def row(j, n, k, f):                                 # the j th to fall of n, k frames after it left (they leave 2 frames apart, the last called first): 5 frames over his head, its point turning down, then it stands in the turf. hilt x, y and angle round his feet; its point lands on 0,0 + way
    u, v = WAY3[f]; d = AHEAD[f] + STEP[f] * j; s = (3, -4, 3, -4)[j] * (1 if f == 'right' else 2.5); X, Y = u * d + v * s, v * d + u * s; x, y, a = STOOD_UP[f][n - 1 - j]; lean = (7, -6, 8, -5)[j]
    if k >= 5: a = 90 + lean + 6 * math.sin(k * 2.4) * math.exp(-.35 * (k - 5)); return round(X - math.cos(math.radians(a)) * 34), round(Y + 2 - math.sin(math.radians(a)) * 34), a
    e = ((k + 1) / 5) ** 1.3; to = 90 + lean; to = to - 360 if f == 'up' and a < -90 or f == 'down' and a < -90 else to; return round(lerp(x, X - math.cos(math.radians(to)) * 34, e)), round(lerp(y, Y + 2 - math.sin(math.radians(to)) * 34, e) - 9 * math.sin(math.pi * e)), lerp(a, to, e)
ONCE = dict(**{f'sword{h}': (lambda h: lambda l, f: sword(l, h))(h) for h in range(5)}, whirl=whirl); EACH = dict(skull=skull, head=head, dog=dog, pup=pup, veil=veil, veilup=veilup, lash=lash, stung=stung, bee=bee, moon=moon)
NAMES = (*EACH, *ONCE); ONLY = {n: R for n in (*ONCE, 'bee')}
def moves(name, f, level): ms.wear(level); s3.heads(level); return fx.sh.thin({**ONCE, **EACH}[name](level, f), 12)

def cases():
    ms.wear(1)
    for l in (1, 2, 3):
        for k in (0, 2, 5, 9, 14, 20, 30): yield 'hide', l, dict(k=k), hide(k, l)
    for a, b, d, t, h in (((20, -13), (46, -14), 0, 3, 0), ((20, -13), (82, -14), 0, 9, 1), ((0, 17), (4, 60), 0, 5, 0), ((60, -14), (90, 6), 1, 12, 0), ((90, 6), (108, -4), 2, 20, 1)): yield 'neck', 0, dict(a='%d,%d' % a, b='%d,%d' % b, d=d, t=t, hot=h), neck(a, b, d, t, h)
    for i in (0, 4, 8, 12, 15): yield 'flood', 0, dict(i=i, n=16, a='0,0', b='84,0', t=i), flood(i, 16, (0, 0), (84, 0), i)
    for i in range(0, 19, 3): x, y, u, left = swarm(i, 19, 40); yield 'swarm', 0, dict(i=i, n=19, t=40, at=f'{x:.1f},{y:.1f},{u:.1f}', left=int(left)), {}
    for f in FACINGS:
        for i in range(4):
            for up in (0, .5, 1): yield 'fan', 2, dict(i=i, f=f, sink=0, up=up, at='%d,%d,%.0f' % fan(i, f, 0, up)), {}
        for j in range(4):
            for k in (0, 2, 4, 5, 7, 12): yield 'row', 2, dict(j=j, n=4, k=k, f=f, at='%d,%d,%.0f' % row(j, 4, k, f)), {}
    him = s3.sm.moves('idle', 'right', 1)[0].L['']
    for u in (1, .6, .2): yield 'flay', 1, dict(u=u), flay(him, u)
def main():
    from shardpen_moves import rows
    out = [f'{r} {l} ' + ' '.join(f'{k}={v}' for k, v in a.items()) + (' px ' + rows(px) if px else '') for r, l, a, px in (q for q in list(cases()))]; open(os.path.join(ROOT, 'agent/scratch/alien/shard_three/pen.txt'), 'w').write('\n'.join(out) + '\n'); print('cases', len(out), 'most px', {r: max(len(px) for q, _, _, px in cases() if q == r) for r in ('hide', 'neck', 'flood', 'flay')})
if __name__ == '__main__': main()
