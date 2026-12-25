# plumbpen_moves.py: what Plumb's pen draws, as rules: numbers of plumb_<level>.num.txt in, px out, and the constants of what the game moves by itself (foes, stone, weights). no sheet: NAMES is empty.
#   python3 plumbpen_moves.py data                    test data for the pen -> scratch/alien/plumb2/pen.txt: '<rule> <numbers> : x,y,letter ..' px round 0,0 of the rule
#   python3 plumbpen_moves.py look <move> <level> [every] [zoom] [w h]      him and the pen together, right down up under each other -> scratch/alien/plumb2/look.png
import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
from game import *
import plumb_moves as M, alien, plumb, body_plumb as bp, body_levels as bl
from plumb import stone, slivers, N4
NAMES = (); OUT = os.path.join(ROOT, 'agent/scratch/alien/plumb2')
# ---- constants, per frame of two ticks where nothing else is said, as the picked scenes have them
LIFT = dict(high=(0, 9, 17, 25), bob=1.7, turn=.1, pull=.04, keep=.8, push=.7, push4=.2, near4=88, slide=.93, big=(0, 1, 2, 3), big_ease=.2, big_push=(.3, 1.6), big_slide=.965)      # high + bob * sin(turn * t + its own) = goal; vu = (vu + (goal - lift) * pull) * keep; a light pushes it by push a hit away from him, light4 by push4 all who stand within near4 px; v *= slide. a big one eases to big, is pushed push * big_push (0 stacks, any)
SHADOW = dict(small=9, big=12, afloat=.55, from_=6)  # half its width on the ground; times afloat with a stack, or higher than from_
STONE = dict(r=(7, 9, 12), rest=((13, 6), (23, 15), (-13, 50)), front=((11, 3), (19, 12), (20, 50)), back=((11, 3), (20, 12), (14, 50)), k=.16, keep=.7, top=6, load=.45, most=(3, 4, 5), face=8)      # rest: ahead, up; front, back: to the side of his hand, up; full of weight the spring is weaker by load; most: slivers it holds; face: from the front, higher than his belt, it stays r + face + .7 * (gap - 2) px off his middle
SLIVER = dict(turn=.075, out=(4, 4, 5.5), gap=.9)      # radians a frame, px past his r, and gap * (gap of the stone - 5) more
MOONS = dict(ahead=(46, 50, 56), up=17, R=(24, 26, 25), grow=(0, 0, 9), over=60, pace=(.17, .19, .2), flat=.42, low=4, into=14, ease=(.1, .6), hurt_from=12, again=14, box=(14, 9), box_big=3, throw=3.2)      # held: sorted by atan2(dy * 2.2, dx), the first keeps its angle, the others stand even; goal: stone + R (cos, flat * sin), lift max(low, up - middle of its body + 1); each frame it goes ease of the way there, .1 at first, .6 after `into` frames; R grows by grow in `over` frames; who stands within box is thrown
FALL = dict(first=.7, grow=1.24, add=.16, top=7.5, apart=1.45, one=(0,), two=(-9, 10), three=(-13, 2, 15), out=(1, 1.35, 1), sticks=.5)      # heavy: each frame speed = min(top, speed * grow + add) straight to its slot, the n-th foe starts n frames late. slot: on the side it came from, (r * .8 + half * .85) * apart * out px aside, so many px over the stone's middle by rank of height (one, two, three on that side), 2 px nearer the eye below, 2 farther above; there it holds, sticks of the way a frame
PULL = dict(R=((25,), (27, 20), (30, 24, 18)), start=44, frames=(22, 10, 10), spin=(.05, .095, .14), spin0=.02, ease=.15, deep=.86, first=.3, grow=1.2, top=8)      # heavy held: sorted by angle, even round the ring from the first one's angle; R by stage, eased both ways in frames (by level); spin goes to its stage's by ease; each frame speed = min(top, speed * grow + first) toward stone + R (cos, deep * sin); its feet's row his + 2 where sin > .3, else - 1, by .2 of the way
FLING = dict(rays=(((62, 0), (-8, -34)), ((31, 0), (14, 21), (-12, -36)), ((62, -2), (38, 20), (-14, -34), (-18, 21))), frames=10, bend=1.4, hop=4, skid=8, slow=(.55, .5), lie=24, struck=dict(back=(-13, 9), frames=7, hop=5, lie=18))      # from the stone to where each comes down, the one farthest ahead takes the first; two foes: the last two at level 2, first and last else. way 1 - (1 - k) ** bend, lift from * (1 - k * k) + hop * sin(pi k); then it skids: way / frames * slow * (1 - i / 9) px in frame i. who stands in its way (15, 13 px, from frame 3) breaks, and it drops off him by struck
ON = dict(frames=9, to=90, up=30)                    # heavy again: the stone and all on it move on
STEAL = 13                                           # frames a stolen shadow takes into the stone; the sliver is there on frame 10, the stone lights up for 3
def needle(a, n, w, fx, fy): return ink(bl.shard(fx, fy, a, n, w))
def ring(a, n, b0, way, front):                      # one arc of grit across a splinter, seen aslant
    u, v = bp.cosd(a), -bp.sind(a); R = 4.6 + n * .16; px = {}
    for i in range(0, 200, 5):
        d = bp.sind(b0 - i * way)
        if (d > 0) == front: r = R * bp.cosd(b0 - i * way); e = R * .4 * d; px[round(u * e - v * r), round(v * e + u * r)] = ('e' if i < 40 else 'i' if i < 110 else 'p') if front else ('p' if i < 90 else 'w')
    return px
def cord(level, dx, dy, sag, t):
    got = []; plumb.cord_(type('C', (), dict(put=lambda s, c, *a, **k: got.append(c.px)))(), level, 0, 0, dx, -dy, 0, 0, sag, t); return got[0]
def tie(ax, ay, bx, by, t): n = max(1, round(math.hypot(bx - ax, by - ay))); return {(round(lerp(ax, bx, i / n)), round(lerp(ay, by, i / n) + math.sin(i * 1.7 + t * .5) * .8)): 'eei'[(i + t // 2) % 3] for i in range(n + 1)}
def glow(ax, ay, bx, by, w, t): return bp.light((ax, ay), (bx, by), t, {}, int(w))
def smear_(level, P):                                # P: the last places, round the last one
    s = object.__new__(plumb.Stone); s.c = type('C', (), dict(t=0))(); s.level = level; s.wide = 1; s.x = 0; s.trail = [(x, y, 0) for x, y in P]; return plumb.Stone.swept(s)
def streak(P, X, Y, j):                               # a splinter too fast to be seen: thin, torn to its end; px round X, Y
    c = alien.curve([(u - X, v - Y) for u, v in P]); m = len(c); px = {}
    for i, (u, v) in enumerate(c[:-3]):
        k = i / m; r = .3 + 1.5 * k
        for e in (-1, 0, 1):
            g = round(u), round(v + e * r)
            if soft(g[0] + X, g[1] + Y, j) < k * 1.7: px[g] = 's' if k > .72 and e < 1 else 'u' if k > .4 else 'p'
    return px
def moon(j, t): r, sp, g = ((17, .05, plumb.CHIP[0]), (19, -.035, plumb.CHIP[1]), (16, .07, plumb.CHIP[2]))[j]; a = t * sp + j * 2.2; return math.cos(a) * r, -math.sin(a) * r * .45, ink(g), math.sin(a) <= 0      # level 3, nothing taken yet: three crumbs go round it; before it?
def grass_(level, x, load, t):
    got = []; s = object.__new__(plumb.Stone); s.level = level; s.load = load; s.x = x; s.y = 0; s.c = type('C', (), dict(t=t))(); plumb.Stone.lean_grass(s, type('C', (), dict(flat=lambda q, c, *a: got.append(c.px)))()); return got[0]
def layers(num, level, n=0):
    """[(depth, px)]: -2 flat, -1 behind him, 0 the thread, 2 the thread of an arm, 3 before him"""
    out = []; at = lambda px, x, y: {(a + round(x), b + round(y)): c for (a, b), c in px.items()}; t = 0; z = 3
    Q = {}; S = {}
    for l in num: k, *q = l.split(); q = [float(e) for e in q]; Q.setdefault(k, []).append(q)
    for q in Q.get('streak', ()): S[q[0]] = list(zip(q[1::2], q[2::2]))
    x, y, up, ang, gap, sq, pulse, front, t, land = Q['stone'][0]; t = int(t); z = 3 if front else -1; r = plumb.R_[level]; w = r * .9 * (1 - min(.5, up / 90)); out += [(-2, at({(a, b): 'g' for a in range(-16, 17) for b in range(-4, 5) if (a / w) ** 2 + (b / (w * .34)) ** 2 <= 1}, x, y)), (-2, at(grass_(level, land * 40, n / (level + 2), t), x, y))]
    N = [(j, math.floor(X), math.floor(Y), X, Y, a, m, w, b0, 3 if fr or z_side[0] else -1) for j, X, Y, a, m, w, b0, fr in Q.get('needle', ())]; way = lambda j: 1 if j % 2 else -1
    out += [(-1, at(ring(a, m, b0, way(j), False), X, Y)) for j, X, Y, _, _, a, m, w, b0, d in N]
    x0, y0, x1, y1, sag = Q['cord'][0]; out.append((z, line_(level, x0, y0, x1, y1, sag, t, y)))
    for q in Q.get('smear', ()): out.append((z, at(smear_(level, [(a - x, b - y) for a, b in zip(q[::2], q[1::2])]), x, y)))
    px = stone(level, ang, t, gap + (.8 + .7 * math.sin(t * .11) if level == 2 else 0), sq)
    if pulse: px = {q: dict(w='u', u='s', s='W', k='k', n='y', b='W', p='i', i='e').get(v, 'W') for q, v in px.items()}
    slivers(px, t, n, level + 2, r + (4 if level < 3 else 5.5) + max(0, gap - 5) * .9, level); M_ = [moon(j, t) for j in range(3)] if level == 3 and not n else []
    out += [(z, at(p, x + a, y + b - up)) for a, b, p, f in M_ if f] + [(z, at(px, x, round(y) - round(up)))] + [(z, at(p, x + a, y + b - up)) for a, b, p, f in M_ if not f]
    out += [(0, glow(*q, t)) for q in Q.get('glow', ())] + [(2, tie(*q, t)) for q in Q.get('tie', ())]
    for j, X, Y, fx, fy, a, m, w, b0, d in N: out.append((d, at({**(streak(S[j], X, Y, int(j)) if j in S else {}), **needle(a, m, w, fx - X, fy - Y)}, X, Y)))
    return out + [(3, at(ring(a, m, b0, way(j), True), X, Y)) for j, X, Y, _, _, a, m, w, b0, d in N]
def line_(level, x0, y0, x1, y1, sag, t, row): got = []; plumb.cord_(type('C', (), dict(put=lambda s, c, *a, **k: got.append(c.px)))(), level, x0, row - y0, x1, row - y1, 0, 0, sag, t); return {(a + round(x0), b + round(row)): c for (a, b), c in got[0].items()}
def caught(fn):                                      # px a function of plumb.py puts on a stage, round 0,0
    px = {}
    class C:
        def put(s, c, x, y, lift=0, **k): px.update({(a + round(x), b + round(y) - round(lift)): v for (a, b), v in c.px.items()})
        def flat(s, c, x, y): s.put(c, x, y)
    fn(C()); return px
def spiral(level, R, k, up, t): return caught(lambda c: plumb.spiral(c, type('S', (), dict(x=0, up=up))(), 3, R, k, level, t))      # heavy held: the air that runs in; R the foes' ring + 6, k grows .06 a frame to 1.2
def wake(level, vx, vy, high, up, t, seed): return caught(lambda c: plumb.wake_(c, 0, 0, up, high, (vx, vy), level, t, seed, 0))      # behind a foe faster than 2.4 px a frame, high: the middle of its body, up: its lift + high; px round the place on the ground under it
def steal(level, dx, dy, k):                         # frame k of 13: a foe's shadow at 0,0 runs into the stone at dx, dy (dy up is negative)
    got = []; fx = plumb.fx; plumb.fx = lambda c, n, fn, wait=0: got.append(fn)
    try: c = type('C', (), dict(me=type('M', (), dict(x=0, y=0))()))(); plumb.steal(c, type('F', (), dict(x=0, y=0))(), type('S', (), dict(level=level, x=dx, y=0, up=-dy))()); y = []; return caught(lambda q: got[0](k, type('Q', (), dict(put=lambda s, c, x, y, **e: q.put(c, x, 0)))()))
    finally: plumb.fx = fx
def strokes(level, k, t, X, Y, R):                   # the grass says where down is: 86 short strokes (seeds in pen.txt) toward X, Y within R; R 0: along the way X, Y
    c = type('C', (), dict(me=type('M', (), dict(L=level))(), each=[]))(); d = plumb.Down(c); d.k = d.to = k; d.t = t; d.fast = 0
    if R: d.at, d.R = (X, Y), R
    else: d.along(X, Y, k)
    return caught(lambda q: d.draw(q, 0))
z_side = [True]                                      # his splinters stand before him seen from the side and behind, behind him from the front
def painted(k, level, f, n=0):
    z_side[0] = f != 'down'; L = layers(k.num, level, n); him = {q: c for p in k.L.values() for q, c in p.items()}; out = {}
    for lo in (-2, -1, 0): [out.update(p) for z, p in L if z == lo]
    out.update(him); [out.setdefault(q, c) if q in him else out.__setitem__(q, c) for z, p in L if z == 2 for q, c in p.items()]; [out.update(p) for z, p in L if z == 3]; return out
def look(move, level, every=2, zoom=2, w=110, h=96):
    R = [(f, M.moves(move, f, level)[::every]) for f in ('right', 'down', 'up')]; g = grass(w, h); im = Image.new('RGB', (max(len(r) for _, r in R) * w, 3 * h)); y0 = h * 2 // 3
    for r, (f, fr) in enumerate(R):
        go = 0
        for i, k in enumerate(fr): q = g.copy(); lay(q, {(a, b): 'g' for a in range(-9, 10) for b in range(-2, 4) if (a / 9) ** 2 + ((b - .5) / 2.6) ** 2 <= 1}, w // 3 if f == 'right' else w // 2, y0); lay(q, painted(k, level, f, int(os.environ.get('SL', 0))), w // 3 if f == 'right' else w // 2, y0 - k.lift); im.paste(q, (i * w, r * h))
    im.resize((im.width * zoom, im.height * zoom), 0).save(os.environ.get('TO', f'{OUT}/look.png')); print(move, [len(r) for _, r in R], im.size)
def data(n=12):
    r = random.Random(7); u = lambda a, b: round(r.uniform(a, b), 1); L = []; say = lambda k, q, px: L.append(f'{k} ' + ' '.join(map(str, q)) + ' : ' + ' '.join(f'{x},{y},{c}' for (x, y), c in sorted(px.items())))
    for l in (1, 2, 3):
        for _ in range(n):
            t = r.randrange(400); q = u(0, 360), t, u(1.8, (1.9, 7.5, 17)[l - 1]), round(r.choice((1, 1, 1, 1.18, 1.3, .9)), 2); say(f'stone{l}', q, stone(l, *q)); q = u(-40, 40), u(-40, 20), u(0, 3), t; say(f'cord{l}', q, cord(l, *q)); px = {}; m = r.randint(1, l + 2); q = t, m, l + 2, plumb.R_[l] + (4 if l < 3 else 5.5); slivers(px, *q, l); say(f'sliver{l}', q, px)
            P = [(-u(30, 40), -u(5, 20)), (-u(15, 25), u(-5, 5)), (-u(5, 12), u(0, 6)), (0.0, 0.0)]; say(f'smear{l}', [v for p in P for v in p], smear_(l, P)); q = 0, round(r.random(), 2), t; say(f'grass{l}', q, grass_(l, *q))
        for _ in range(n):
            t = r.randrange(400); q = u(26, 50), u(.1, 1.2), 0, t; say(f'spiral{l}', q, spiral(l, *q)); q = u(-8, 8), u(-4, 4), r.choice((8, 9, 12, 14)), u(0, 25), t, u(0, 6); say(f'wake{l}', q, wake(l, *q)); q = u(-40, 40), -u(3, 40), r.randrange(13); say(f'steal{l}', q, steal(l, *q)); q = 1, round(r.uniform(0, 9), 2), u(60, 120), u(50, 80), r.choice((0, 58, 74, 84)); q = q if q[4] else (1, q[1], r.choice((1, -1)), 0, 0); say(f'strokes{l}', q, strokes(l, *q))
    for t in range(0, 360, 30): [say('moon', (j, t, *(round(v, 2) for v in moon(j, t)[:2]), int(moon(j, t)[3])), moon(j, t)[2]) for j in range(3)]
    r_ = random.Random(4); L.extend(f'seed {j} ' + ' '.join(f'{v:.4f}' for v in (r_.uniform(4, 172), r_.uniform(30, 98), r_.random(), r_.uniform(.7, 1.3))) for j in range(86))
    for _ in range(3 * n):
        t = r.randrange(400); q = u(0, 360), r.choice((7, 8, 9, 10, 11, 12, 13)), r.choice((3.2, 3.4, 3.6, 3.8, 4)), u(0, .9), u(0, .9); say('needle', q, needle(*q)); q = q[0], q[1], r.randrange(360), r.choice((1, -1)), r.randrange(2); say('ring', q, ring(*q)); q = 0, 0, u(-5, 9), u(-3, 9), r.choice((1, 2, 3)), t; say('glow', q, glow(*q)); q = 0, 0, u(-6, 6), u(-6, 6), t; say('tie', q, tie(*q))
    open(f'{OUT}/pen.txt', 'w').write('\n'.join(L) + '\n'); print(len(L), 'lines')
if __name__ == '__main__':
    a = sys.argv[1:]; data() if a[0] == 'data' else look(a[1], *map(int, a[2:]))
