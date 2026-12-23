# fight.py: how he is beaten: a drawn blade must have blood. Each cut into the air makes it hungrier: it reddens from the guard up,
# reaches further, tears a longer mark; three in a row and it takes its owner's own. Steel or your blood on it: it is fed, the count is gone
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [os.path.join(HERE, '..'), HERE]
from moves import *
import draw
FS = {k: draw.load(1, k) for k in (-1, 0, 1, 2, 3)}; F = FS[0]
if F['_count'][0] > 24: sys.exit('over 24 body frames')
RAMP.update(hunger='orrw', black='kkkw', drink='rrrr')
c = Show(208, 112, False, 9); me = c.hero(40, 92); f = Body(c, F, 160, 84, 'left'); s = Sign(c, f); f.w = 14; f.per = 6; f.calm = 14
WARN = 4                                        # frames more of every wind up: at 6 to 9 none could be read
fed = [0]; bare = [False]; marks = []
def wait(n):
    for _ in range(n): yield
def delay(n, g): yield from wait(n + WARN); yield from g         # the player's answer to a wind up
def dress(): f.F = FS[-1 if bare[0] else fed[0]]
def on(u):                                      # a point of his blade, u px from the hand: x, y, height
    d = {'left': 'r', 'right': 'r'}.get(f.dir, f.dir[0]); n = f'{f.pose}_{d}'; x, y, t, _ = F['_steel'][n if n in F else f.pose]; a = math.radians(t); X, Y = x + math.cos(a) * u, y + math.sin(a) * u
    return f.x + (-X if f.dir == 'left' else X), f.y, f.lift - Y
def hunger(sc, t):                              # it smokes red while it wants, the more the hungrier
    k = fed[0]
    if k <= 0 or bare[0] or f.hidden: return
    if t % (6 - k) == 0: x, y, up = on(random.uniform(6, 6 + 8 * k)); c.bit(x, y + 1, up, random.uniform(-.25, .25), 0, .5 + .12 * k, 0, 12 + 3 * k, 'hunger', shape='chip' if k == 3 and t % 2 else 'dot', sway=.3, drag=.98)
c.each.append(hunger)
def scars(sc, t):                               # the marks of one count lie side by side: each longer than the last
    for px, x, y, t0 in marks:
        k = t - t0
        if k < 150: sc.flat(Cell(px if k < 120 else {q: v for q, v in px.items() if (q[0] * 7 + q[1] * 5) % 11 > (k - 120) / 3}), x, y)
c.each.append(scars)
def feed(k):                                    # one more cut into the air: the red climbs, the blade shudders
    fed[0] = k; dress(); x, y, up = on(4 + 9 * k); c.burst('hunger', x, y + 2, up, 6 + 3 * k, 1.1 + .3 * k, lift=.9, life=16, streak=3, g=.1); c.go(shudder(2 + 2 * k))
def shudder(n):
    for _ in range(n): f.shake = 1; yield
    f.shake = 0
def sated(x=None, y=None, up=12, n=16):         # it has drunk: the red goes out of it, from the tip down
    if x is not None:
        for _ in range(n): c.bit(x + random.uniform(-3, 3), y + 2, up + random.uniform(-4, 4), random.uniform(-1.4, 1.4), 0, random.uniform(.2, 1.4), 0, 15, 'drink', streak=5, at=lambda: on(16)[:2])
    while fed[0] > 0: fed[0] -= 1; dress(); yield; yield
def smear(a0, a1, r, wide, flat, cx, cy, tones, thin=False):    # the way the blade took; thin: its last edge only
    px = {}
    for i in range(420):
        t = i / 419; a = math.radians(a0 + (a1 - a0) * t); w = wide * t ** 1.4 * min(1, (1 - t) * 9) ** .5
        if t < (.35 if thin else .12): continue
        for j in range(int(w * 2 * (.4 if thin else 1)) + 1): q = r - j / 2; px[round(cx + math.cos(a) * q), round(cy + math.sin(a) * q * flat)] = tones[0] if j < w * .45 else tones[1] if j < w * 1.1 else tones[2]
    return Cell({q: v for q, v in px.items() if sum((q[0] + x, q[1] + y) in px for x, y in ((1, 0), (-1, 0), (0, 1), (0, -1))) > 1} if thin else ink({q: v for q, v in px.items() if sum((q[0] + x, q[1] + y) in px for x, y in ((1, 0), (-1, 0), (0, 1), (0, -1))) > 1}), True)
TONES = {1: ('W', 'y', 'b'), 2: ('W', 'r', 'w'), 3: ('r', 'k', 'w')}
REACH = {'r': (56, 64, 74), 'd': (30, 38, 50), 'u': (58, 64, 76)}
def scar(k, r, l):                              # a cut in the turf where the tip went, along the arc
    px = {}; d = f.dir; m = -1 if d == 'left' else 1
    for i in range(l):
        u = i - l // 2
        if d in ('left', 'right'): x, y = m * (r - 3 - (u / 7) ** 2), u * .55
        elif d == 'down': x, y = u, r - (u / 9) ** 2 * 1.2
        else: x, y = u, -(r - (u / 9) ** 2 * 1.2)
        q = (round(x), round(y)); px[q] = 'k' if k == 3 and 3 < i < l - 4 else 'w'
        if 2 < i < l - 3: px.setdefault((q[0], q[1] + 1), 'w')
        px.setdefault((q[0], q[1] + 2), 'g')
    marks.append((px, round(f.x), round(f.y), c.t)); return px
def cut_(k, n, step=6):               # the k-th of a count: drawn back n frames, then through; far: it pulls him off his feet
    far = k == 3; d = f.dir[0] if f.dir in ('down', 'up') else 'r'; m = -1 if f.dir == 'left' else 1; f.aim = -.07; yield from f.pose_for('wind', n + WARN, shake=4); x, y, up = on(27); c.go(gleam(x, y, up)); yield
    f.aim = 0; f.lean = .12; r = REACH[d][k - 1]; pose = 'far' if far else 'cut'; T = TONES[k]
    arc = {'r': (165, -8, r, 8 + 3 * k, .42, 0, 0), 'd': (200, 66, r + 7, 8 + 2 * k, .72, 0, 0), 'u': (34, -86, r - 14, 8 + 2 * k, 1, 0, -8)}[d]
    fx(c, [smear(*arc, T), smear(*arc, T), smear(*arc, T, True), smear(*arc, T, True)], 0, 0, 12 if d == 'r' else 6, 1, 4, m < 0, f); a, b = WAY[f.dir]; g = 16 if far else step
    if far: [c.bit(f.x - a * random.uniform(4, 22) + abs(b) * random.uniform(-10, 10), f.y + 1 - b * 10, random.uniform(3, 26), a * 3.4, b * 2.6, 0, 0, 8, 'Wyb', streak=9, drag=.8) for _ in range(9)]
    yield from f.lunge(pose, 3, a * g, b * g * .55); c.dust(f.x - a * 14, f.y - b * 6, 7 if far else 5, -m)
    px = scar(k, {'r': (58, 63, 72), 'd': (31, 34, 38), 'u': (54, 58, 68)}[d][k - 1], (15, 23, 33)[k - 1])
    for q in list(px)[::7]: c.bit(f.x + q[0], f.y + q[1], 1, a * .8 + random.uniform(-.8, .8), b * .5, random.uniform(1, 2), .2, 20, 'turf', shape='leaf', rest=14, glow=False); c.bit(f.x + q[0], f.y + q[1], 1, a + random.uniform(-.8, .8), 0, random.uniform(1, 2.2), .22, 20, 'dirt', shape='chip', rest=14, glow=False)
    c.jolt = 2 + 2 * k; c.stop = 1 + k // 2
def gleam(x, y, up):
    star = {**{(i, 0): 'W' for i in range(-4, 5)}, **{(0, i): 'W' for i in range(-4, 5)}}; fx(c, [Cell({q: v for q, v in star.items() if abs(q[0]) + abs(q[1]) < 3}, True), Cell(star, True), Cell({(0, 0): 'W', (1, 0): 's', (-1, 0): 's'}, True)], x, y, up, 1, 6); yield
def missed(k, n=5): feed(k); yield from wait(n)
def own():                                      # nothing else left to drink: it turns round in his hands
    f.lift = 0; f.pose = 'turn'; c.jolt = 2; x, y = f.x, f.y; a, b = WAY[f.dir]
    for i in range(9):
        f.shake = 1; f.lean = -.05 - .05 * math.sin(i * .9); f.x = x - a * i * .25
        if i % 2 == 0: p, q, u = on(28); c.bit(p, q + 1, u, -a * 1.2, 0, .2, 0, 9, 'hunger', streak=4)
        yield
    f.shake = 0; f.lean = 0; f.pose = 'knees'; f.y -= b * 2; h = 14; c.hit(f.x - a * 6, f.y + 1, h, 180 if a > 0 else 0, False, 14, 4); c.burst('black', f.x, f.y + 1, h, 12, 2, 180 if a > 0 else 0, 150, lift=1.7, streak=4, rest=20); s.step(); c.jolt = 6; c.dust(f.x, f.y, 7); c.dust(f.x, f.y, 7, -1); stain(f.x + a * 3, f.y + 2)
    for i in range(6): f.lift = (0, 1, 1, 0, 0, 0)[i]; yield
    f.lift = 0; c.go(sated(f.x, f.y, 14, 10))
def stain(x, y):                                # he bleeds black; it stays where he knelt
    r = random.Random(int(x)); full = {}
    for cx, cy, w, h in ((0, 0, 9, 3), (-10, 1, 4, 1.7), (9, -2, 3, 1.4), (13, 2, 2.4, 1.2), (-16, -1, 1.6, 1)):
        for i in range(-20, 21):
            for j in range(-5, 6):
                e = ((i - cx) / w) ** 2 + ((j - cy) / h) ** 2 + .2 * math.sin(i * 1.3 + x)
                if e < 1: full[i, j] = (min(1, e * .5 + abs(cx) / 26), 'r' if j < cy and e > .55 else 'w')
    t0 = c.t; c.each.append(lambda sc, t: sc.flat(Cell({q: v for q, (e, v) in full.items() if e < (t - t0) / 22 and (t - t0 < 110 or (q[0] * 7 + q[1] * 5) % 11 > (t - t0 - 110) / 3)}), x, y) if 0 < t - t0 < 145 else None)
def strike(foe=f):                              # your steel is as good as blood to it: it is fed, he stands
    def hit(q): q.flash = 2; s.hit(True); s.drop(s.k); a = 1 if q.x > me.x else -1; clang(c, q.x - a * 9, q.y + 1, 18, 180 if a > 0 else 0, 2); c.go(sated())
    yield from me.swing(foe, reach=60, on=hit)
def go(x, y, v=1.3, turn=False): yield from f.walk(x, y, v, turn)
def back(x, y, v=1.6): d = me.dir; yield from me.walk(x, y, v, turn=False); me.dir = d
def wrong():                                    # meet his blade, or hit him: the count is gone, the shield glints and the next one bites
    c.go(me.walk(97, 88, 2.6)); yield from f.stand(12); yield from go(155, 84, 1.3); c.go(delay(6, back(80, 88, 2.4))); yield from cut_(1, 8); yield from missed(1, 5); f.pose = 'walk1'; me.dir = 'right'; c.go(me.walk(96, 88, 1.8)); yield from go(141, 84, 1.8)
    f.due = c.t + 11 + WARN; c.go(parry(me, f)); yield from f.pose_for('wind', 9 + WARN, shake=4); f.lean = .12; q = smear(165, -8, 50, 11, .42, 0, 0, TONES[1]); fx(c, [q, q], 0, 0, 12, 1, 4, True, f); yield from f.lunge('cut', 2, -4)
    clang(c, me.x + 9, me.y + 1, 13, 0, 4); s.hit(True); s.drop(s.k); me.push = (-1.6, 0, 6); f.push = (1.6, 0, 6); c.go(sated()); yield from wait(8); f.due = None; f.pose = 'walk1'                             # met: fed
    me.dir = 'right'; yield from me.run(f.x - 25, 86, 3.2); yield from strike(); c.go(back(f.x - 38, 87, 2)); f.aim = -.08; yield from f.pose_for('wind', 8 + WARN, shake=4); f.aim = 0; f.lean = .12; fx(c, [q, q, smear(165, -8, 50, 11, .42, 0, 0, TONES[1], True)], 0, 0, 12, 1, 4, True, f)
    yield from f.lunge('cut', 3, -6); me.hurt(f, 15); c.stop = 4; c.jolt = 6; c.burst('blood', me.x, me.y, 10, 14, 2.6, 180, 140, lift=1.7); yield from sated(me.x, me.y, 10, 16); yield from wait(6); f.pose = 'walk1'      # hit: it bites, and drinks
def aside():                                    # from the side: back, back again, then under it and through to his other hand
    me.dir = 'right'; c.go(back(f.x - 58, 88, 1.8)); yield from go(f.x - 2, 82, 1.2); yield from until(lambda: me.act == 'idle'); me.dir = 'right'; c.go(delay(5, me.roll('left', 20))); yield from cut_(1, 8); yield from missed(1, 3); me.dir = 'right'; f.pose = 'walk1'
    yield from go(f.x - 14, 82, 2.4); c.go(delay(4, me.roll('left', 18))); yield from cut_(2, 6); yield from missed(2, 3); me.dir = 'right'; f.pose = 'walk1'; yield from go(f.x - 10, 82, 2)
    c.go(delay(4, me.roll('right', 74))); yield from cut_(3, 8); yield from missed(3, 3); c.go(me.walk(f.x + 44, 90, 2.4)); yield from own(); me.dir = 'left'; yield from wait(7)
def below():                                    # he faces you: a step back, then to the left, then to the right
    f.lean = -.12; x = f.x + 12; c.go(me.run(x, 91, 2.8)); yield from go(x, 60, 2.6, True); f.dir = 'down'; yield from until(lambda: me.act == 'idle'); me.dir = 'up'
    c.go(delay(6, back(x, 104, 2.4))); yield from cut_(1, 8, 2); yield from missed(1, 3); f.pose = 'walk1'; c.go(delay(4, me.roll('left', 28))); yield from cut_(2, 6, 2); yield from missed(2, 3); me.dir = 'up'; f.pose = 'walk1'
    yield from go(me.x + 2, 59, 3.6); c.go(delay(5, me.roll('right', 34))); yield from cut_(3, 8); yield from missed(3, 3); me.dir = 'left'; yield from own(); yield from wait(7)
def above():                                    # his back to you now, the long blade goes up past his hat
    f.lean = -.12; x = me.x - 21; c.go(me.run(me.x, 45, 3.6)); yield from wait(1); yield from go(x, 101, 3, True); f.dir = 'up'; yield from until(lambda: me.act == 'idle'); me.dir = 'down'
    c.go(delay(5, me.roll('right', 27))); yield from cut_(1, 8, 2); yield from missed(1, 3); me.dir = 'down'; f.pose = 'walk1'; yield from go(me.x - 17, 102, 3.6)
    c.go(delay(1, me.roll('left', 30))); yield from cut_(2, 6, 2); yield from missed(2, 3); me.dir = 'down'; f.pose = 'walk1'; yield from go(me.x - 9, 104, 3.6)
    c.go(delay(5, me.roll('left', 34))); yield from cut_(3, 8); yield from missed(3, 3); me.dir = 'right'; yield from own(); yield from wait(7)
def loose(x, y, up, turns):                     # the blade on its own way, turned as it flies; returns its state
    q = dict(x=x, y=y, up=up, turn=turns, on=True, k=3); mid = {k: Cell({(a, b + 18): v for (a, b), v in FS[k]['fx_blade'].px.items()}, True) for k in range(4)}
    c.each.append(lambda sc, t: sc.put(rot(mid[q['k']], q['turn']) if q['turn'] % 360 else mid[q['k']], q['x'], q['y'], lift=q['up'], shadow=False, z=6) if q['on'] else None); return q
def end():
    f.pose = 'walk1'; f.lean = -.15; x = max(86, min(132, f.x + 6)); f.dir = 'left'; c.go(me.run(x - 40, 88, 3)); yield from go(x, 100, 2.4)
    for k in (1, 2, 3): feed(k); yield from wait(2)                                                                             # three deaths have not filled it
    f.pose = 'wind'; yield from until(lambda: me.act == 'idle'); yield from me.run(x - 26, 100, 3); me.dir = 'right'
    def off(q): q.flash = 2; clang(c, q.x - 10, q.y + 1, 18, 180, 5); c.jolt = 7
    c.go(me.swing(f, reach=60, act='chop', on=off)); yield from wait(4); bare[0] = True; dress(); f.pose = 'turn'; f.push = (1.4, 0, 6); q = loose(f.x - 6, f.y, 26, 90)                                   # out of his hands
    for i in range(11): t = (i + 1) / 11; q['x'] = f.x - 6 * (1 - t) + 3 * t; q['y'] = f.y; q['up'] = 26 + 45 * out(t); q['turn'] = 90 + 630 * out(t); yield
    q['turn'] = 0; f.pose = 'turn'; c.go(back(me.x - 12, 101, 1.2))
    for i in range(8):                                                                                                          # it hangs over him and looks for the nearest blood
        q['up'] = 71 + math.sin(i * .8) * 1.5; q['x'] = f.x + 3 + (1 if i % 2 else -1) * (i > 6); c.rise_('hunger', q['x'], f.y + 7, q['up'], 1, 3, .5, 14); yield
    s.smash()
    for i in range(3): q['up'] = 71 - 14 * (i + 1); yield
    q['on'] = False; bare[0] = False; dress(); f.pose = 'eaten'; c.flash = 2; c.stop = 7; c.jolt = 9; c.hit(f.x, f.y + 1, 20, 270, False, 20, 7); c.thud(f.x, f.y, 1.6); stain(f.x, f.y + 1); hx, hy = f.x + 2, f.y
    lid = dict(x=f.x + 6, up=38, t=0.0); over = []
    def hatfly(sc, t): sc.put(rot(F['fx_hat'], 18 * math.sin(lid['t'] * .16)) if not over else F['fx_hat'], lid['x'], hy, lift=lid['up'], shadow=False, z=8)
    c.each.append(hatfly)
    def floats():                               # the hat goes up with the blow and comes down on what is left
        for i in range(48):
            t = i / 47; lid['t'] = i; lid['x'] = f.x + 6 - 5 * t + math.sin(i * .11) * 13 * (1 - t); lid['up'] = 38 + 30 * out(i / 12) if i < 12 else 68 - 36 * ease((i - 12) / 35); yield
        over.append(1); c.dust(hx, hy, 3); lid['x'], lid['up'] = hx - 1, 32
    c.go(floats()); pale = {'s': 'y', 'u': 'b', 'r': 'w', 'W': 'W'}
    def body(k): return {n: (v.recolour(pale) if isinstance(v, Cell) and k else v) for n, v in FS[-1].items()}
    bare[0] = True; f.F = FS[-1]; blade = dict(k=3, dx=0); B = {k: FS[k]['fx_blade'] for k in range(4)}
    keep = {p: {q_: v for q_, v in FS[3][p].px.items() if FS[-1][p].px.get(q_) != v} for p in ('eaten', 'husk')}; show = ['eaten']; c.each.append(lambda sc, t: sc.put(Cell(keep[show[0]], True).flip(), f.x, f.y, shadow=False, z=1) if show[0] in keep else sc.put(bend(B[blade['k']], blade['dx']), hx - 1, hy, z=1))
    for i in range(17):                         # it drinks: all colour goes up the blade
        f.shake = i % 3 == 0; f.F = body(i > 11 or (i > 4 and i % 4 < 2))
        for _ in range(3): c.bit(f.x + random.uniform(-8, 10), f.y + 2, random.uniform(4, 30), random.uniform(-1.6, 1.6), 0, random.uniform(.6, 1.6), 0, 15, 'drink', streak=6, at=(f.x - 1, f.y + 2), drag=.96)
        yield
    f.shake = 0; f.pose = 'husk'; show[0] = 'husk'; c.thud(f.x - 4, f.y, .8)
    for i in range(6): f.shake = i % 4 == 0; c.rise_('ash', f.x - 4, f.y + 2, 10, 1, 10, .6, 26, glow=False); yield
    f.shake = 0; show[0] = 'free'; cell = Cell(f.cell().px); f.hidden = True; c.jolt = 3
    for px, mx, my in parts(cell, 15, 8): c.pieces.append(Piece(px, f.x + mx, f.y + random.uniform(-3, 3), -my, mx * .05, random.uniform(-.1, .1), .4, .34, 0, 14, .2, wait=round(-my * .12)))
    c.burst('ash', f.x - 3, f.y, 8, 26, 1.5, lift=1.3, g=.04, life=44, sway=.4, glow=False)
    old = Cell({(x, y): v for (x, y), v in draw.ink({**{(i, j): 'yb'[j] for i in range(-7, 5) for j in (0, 1)}, **{(5, j): 'o' for j in (-2, -1, 0, 1, 2, 3)}, **{(i, j): 'wr'[j] for i in range(6, 12) for j in (0, 1)}}).items()})
    for vx, vy, vu, sp in ((1.6, -.5, 2.6, .25), (1.1, -.05, 3.2, -.2), (-1.2, -.7, 3.3, .2)): c.pieces.append(Piece(old.px, f.x + 4, f.y, 18, vx, vy, vu, .26, sp, 200, .3))
    yield from wait(14); f.dead = True
    for k in (2, 1, 0): blade['k'] = k; c.rise_('hunger', hx, hy + 1, 10 + 7 * k, 5, 2, .6, 16); yield from wait(3)
    c.go(me.walk(hx - 32, 101, .8)); yield from until(lambda: over)
    for i in range(9): blade['dx'] = .07 * math.sin(i * 1.2) * (1 - i / 9); yield
    blade['dx'] = 0; yield from me.stand(23)
def play():
    for g in (wrong, aside, below, above, end): yield from g(); print(g.__name__, 'till', len(c.sc.frames), end='; ')
N = int(os.environ.get('N', 582)); c.run(play(), n=N); c.save(__file__); sheet(__file__, F); draw.levels()
