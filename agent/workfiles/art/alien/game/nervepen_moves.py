# nervepen_moves.py: the nerve itself for the game's pen: test data and px counts straight from cord.py. python3 game/nervepen_moves.py -> scratch/alien/nerve2/pen_<level>.txt, count.txt. rules: rules.txt there
import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
from game import *
import cord, random
from cord import *
film = cord.film
NAMES = (); HERE = os.path.join(ROOT, 'agent/scratch/alien/nerve2')
# the depth beside him, not cord.py's: there he only ever looks to the side. facing up the nerve that holds a foe up the picture leaves behind him, the free one hangs before him; facing down the one that holds a foe
# down the picture comes before him from where it leaves his head on, never higher: his eyes stay free. all else beside him lies behind him
def near(N, me, q, g):
    r = N.leave(); a = N.on[0] if N.on else None
    return round(me.y), .6 if (me.side_ == 'up' and not (a and a.y < me.y)) or (me.side_ == 'down' and a and a.y > me.y and q[1] > r[1] - r[2] + 3) else -.6
import inspect
_src = inspect.getsource(cord.Nerve.draw); _old = "g, z = round(me.y), -.6 if me.side_ != 'up' else .6"; assert _old in _src
cord.near = near; exec('if 1:\n' + _src.replace(_old, 'g, z = near(s, me, q, g)'), cord.__dict__); cord.Nerve.draw = cord.draw
class Sheet_:                                        # takes down what the nerve draws: flat 0 the shade on the grass, else the px by the ground they hang over
    def __init__(s): s.flat_, s.put_, s.rest_, s.over_, s.cut = {}, {}, 0, {}, 0
    def flat(s, c, x, y): s.flat_.update({(a + round(x), b + round(y)): v for (a, b), v in c.px.items()}) if (x, y) == (0, 0) else setattr(s, 'rest_', s.rest_ + 1)
    def put(s, c, x, y, lift=0, z=0, **k):
        if x == 0: s.cut += rows(c.px); z == .6 and s.over_.update({(a, b + round(y)): v for (a, b), v in c.px.items()})
        s.put_.update({(a + round(x), b + round(y) - round(lift)): v for (a, b), v in c.px.items()}) if x == 0 else setattr(s, 'rest_', s.rest_ + 1)
def rows(px): return sum(px.get((x - 1, y)) != c for (x, y), c in px.items())      # runs of one letter along a row
def ring(level, n, free=0, way='right'):                          # him at 60, 60, n foes hung on, 60 px to the first, 44 from foe to foe, in a bow; free: one more within the leap
    random.seed(7); c = Stage(208, 112); me = Alien(c, 60, 80, 'wirea', level, way); N = Nerve(me); x, y = 60, 80; at = []; turn = dict(right=0, down=math.pi / 2, up=-math.pi / 2)[way]
    for i in range(n + free): a = (-.2, .35, -.45, .5, 1.5, 2.6, 3.0)[i]; a += turn; r = 60 if not i else 44 if i < n else 34; x += r * math.cos(a); y += r * math.sin(a); at.append(('crab', x, y))
    F = foes_(c, *at)
    for f in F[:n]: N.strike = (f, 1, tuple(N.tail.p[-1])); N.free_end(0); N.join(f); f.sewn = -60; N.grow = 1
    for f in F[n:]: f.sly = True
    N.side = 1.0 if (n or free) and (way == 'right' or at[0][1] >= 60) else 0.0; clock(c, N, 60, -60); c.t = 0; return c, me, N, F
def clock(c, N, n, t0=None):
    for i in range(n): c.t = c.t + 1 if t0 is None else t0 + i; N.tick()
    N.flecks.clear(); N.marks.clear(); c.pieces.clear()
def f2(v): return f'{v:.2f}'.rstrip('0').rstrip('.')
def pts(P): return ' '.join(','.join(f2(v) for v in p) for p in P)
def snap(N, name, out):
    """the state in rounded numbers, drawn from just those: what is written is all the pen gets"""
    t = N.c.t; R = [('link', j, r) for j, r in enumerate(N.links)] + [('tail', len(N.links), N.tail)] + [('dead', 2, r) for r in N.dead]
    for _, _, r in R: r.p = [[round(v, 2) for v in p] for p in r.p]; r.tight = round(r.tight, 2)
    for q in N.pulses + N.lumps: q[0] = round(q[0], 2)
    N.fray, N.dim = round(N.fray, 2), round(N.dim, 2); N.ghosts = [([tuple(round(v, 2) for v in p) for p in P_], a) for P_, a in N.ghosts]
    out.append(f'state {name} t {t} next {int(N.next() is not None)} strike {int(N.strike is not None)} fray {f2(N.fray)} dim {f2(N.dim)} him {f2(N.me.x)} {f2(N.me.y)}')
    out += [f'{k} {j} tight {f2(r.tight)} gap {r.gap} glow {max(0, r.glow - t)} age {r.age if k == "dead" else 0} : {pts(r.p)}' for k, j, r in R]
    out += [f'pulse {f2(q[0])} way {1 if q[1] > 0 else -1} size {f2(q[2])}' for q in N.pulses] + [f'lump {f2(q[0])} {q[1]}' for q in N.lumps] + [f'ghost {t - a} : {pts(P_)}' for P_, a in N.ghosts if t - a < 4]
    s = Sheet_(); N.draw(s); out += runs(s.flat_, 'shade'); split = N.me.side_ != 'right'
    out += runs({q: v for q, v in s.put_.items() if not split or q not in s.over_}) + (runs(s.over_, 'over') if split else [])
    out.append(f'dots {len(s.put_)} shade {len(s.flat_)} rows {s.cut} {rows(s.flat_)}'); print(' ', name, out[-1])
def steps(N, out):                                   # one tick of two ropes and of the free end: before, after
    for k, r, a, b, aim in [('hung', N.links[0], N.stops()[0], N.stops()[1], None), ('free', N.tail, N.stops()[-1], None, [N.stops()[-1][0] + 20, N.stops()[-1][1] + 4, 14])]:
        q = Rope([[round(v, 2) for v in p] for p in r.p], round(r.L, 2)); q.o = [[round(v - .1 * (i % 3), 2) for v in p] for i, p in enumerate(r.p)]; a = tuple(round(v, 2) for v in a); b = b and tuple(round(v, 2) for v in b)
        out.append(f'step {k} t 40 L {f2(q.L)} from {pts([a])} to {pts([b]) if b else "-"} aim {pts([aim]) if aim else "-"} : {pts(q.p)}'); out.append(f'old : {pts(q.o)}'); q.step(a, b, aim, 40); out.append(f'new : {pts(q.p)}')
def states(level):
    n = MOST[level - 1]; out = []; go = lambda k, c, N: clock(c, N, k)
    c, me, N, F = ring(level, 0); snap(N, 'alone', out); a = N.leave(); N.strike = ((a[0] + 34, a[1] + 2, 12), 0, tuple(N.tail.p[-1])); go(1, c, N); snap(N, 'crack1', out); go(1, c, N); snap(N, 'crack2', out)
    c, me, N, F = ring(level, 0, 1); F[0].sly = False; go(20, c, N); snap(N, 'feels', out)
    c, me, N, F = ring(level, n); snap(N, 'hangs', out); steps(N, out); N.pulse(1, 15); go(9, c, N); snap(N, 'pulse', out); go(30, c, N); N.pulse(1.6, 17); go(6, c, N); snap(N, 'tug', out)
    if level == 3: go(30, c, N); N.pulse(1.3, 15, True, N.ways()[-1]); go(8, c, N); snap(N, 'home', out)
    c, me, N, F = ring(level, n - 1, 1); g = F[-1]; g.sly = False; go(20, c, N); snap(N, 'feels_on', out); N.strike = (g, 0, tuple(N.tail.p[-1])); go(1, c, N); snap(N, 'leap1', out); go(1, c, N); snap(N, 'leap2', out); N.join(g); go(2, c, N); snap(N, 'joined', out)
    c, me, N, F = ring(level, n); N.reel = 1; N.blind = True; go(20, c, N); snap(N, 'taut', out)
    c, me, N, F = ring(level, n); f, p = F[n - 1], F[n - 2]; d = math.hypot(f.x - p.x, f.y - p.y); f.x, f.y = p.x + (f.x - p.x) / d * 54, p.y + (f.y - p.y) / d * 54; go(9, c, N); snap(N, 'sings', out); go(9, c, N); snap(N, 'torn3', out); go(8, c, N); snap(N, 'torn11', out); go(10, c, N); snap(N, 'torn21', out)
    c, me, N, F = ring(level, n); N.feeding = N.blind = True; gap = (9, 8, 7)[level - 1]
    for j in range((3, 4, 5)[level - 1]): N.lumps.append([0, 0, (4, 2, 3, 2, 1)[j]]); N.fray = min(.9, N.fray + .55 / (3, 4, 5)[level - 1]); go(gap, c, N); j == 1 and snap(N, 'fed2', out)
    snap(N, 'fed', out)
    for w in ('down', 'up'): c, me, N, F = ring(level, n, way=w); snap(N, 'hangs_' + w, out); c, me, N, F = ring(level, 0, way=w); snap(N, 'alone_' + w, out)
    if n > 2: c, me, N, F = ring(level, n); F[1].x, F[1].y = (F[0].x + F[2].x) / 2, (F[0].y + F[2].y) / 2; F[2].x -= (F[2].x - F[0].x) * .5; [setattr(f, 'x', f.x - 30) for f in F[3:]]; go(12, c, N); F[1].hidden = True; go(4, c, N); snap(N, 'knit4', out); go(9, c, N); snap(N, 'knit13', out); go(9, c, N); snap(N, 'knit22', out)
    head = f'level {level}: x,y,h of a point (y the ground it hangs over, h its height); rows of px: y, then x:letters; him at 60,80. columns: rules.txt'
    open(f'{HERE}/pen_{level}.txt', 'w').write('\n'.join([head] + out) + '\n')
def played(level):                                   # the nerve in use with all it can hold: px a frame by deed
    c, me, N, F = ring(level, MOST[level - 1]); C = {}; draw = N.draw; now = ['hangs']; at = [(f.x, f.y) for f in F]
    def d(sc): s = Sheet_(); fl = N.flecks; N.flecks = []; draw(s); N.flecks = fl; C.setdefault(now[0], []).append((len(s.put_) + len(s.flat_), rows(s.put_) + rows(s.flat_), len(s.put_), len(N.marks), len(fl)))
    N.draw = d
    def go():
        yield from wait(30); now[0] = 'light'; yield from light(me)
        if level == 3: now[0] = 'light home'; yield from light(me, back_=True)
        now[0] = 'light held'; yield from taut(me, 30); [f.to(*q, 3) for f, q in zip(F, at)]; now[0] = 'between'; yield from wait(20); now[0] = 'heavy'; yield from tug(me, 1, 0, 2); [f.to(*q, 3) for f, q in zip(F, at)]; now[0] = 'between'; yield from wait(24); now[0] = 'heavy held'; yield from current(me)
    film(c, go()); out = []
    for k, v in C.items():
        m = lambda i: (sorted(q[i] for q in v)[len(v) // 2], max(q[i] for q in v)); out.append(f'level {level} {k:11} frames {len(v):3} dots median {m(0)[0]:5} most {m(0)[1]:5} | as rows {m(1)[0]:5} {m(1)[1]:5} | comb marks most {m(3)[1]} flecks {m(4)[1]}')
    return out
def runs(px, tag='px'):                              # a line a row of the picture: y, then x:<how many><letter>, a run of one letter each: one instance of the pen
    L = {}
    for (x, y), v in sorted(px.items(), key=lambda q: (q[0][1], q[0][0])):
        r = L.setdefault(y, [])
        if r and r[-1][0] + r[-1][1] == x and r[-1][2] == v: r[-1][1] += 1
        else: r.append([x, 1, v])
    return [f'{tag} {y} ' + ' '.join(f'{x}:{n}{v}' for x, n, v in r) for y, r in L.items()]
def flame(l, way, L, H, life, sd, k):                # the rule of the tongue: (y, x, how many, letter) round its root, k frames old. a row is swept once; a px without a letter beside one with is the outline, so three rows are held at a time
    if not 0 <= k <= life: return []
    c, s_ = math.cos(math.radians(way)), math.sin(math.radians(way)); a = k / life; far = L * (.55, .85, 1, 1.06)[min(3, k)]; h0 = H * (.7, 1, 1, .95)[min(3, k)] * (1 - .62 * a); hot = ('Weip', 'Weip', 'WWei')[l - 1]; R = math.ceil(max(L * 1.2, H + 6)) + 1
    def at(x, y):
        u, v = x * c + y * s_, -x * s_ + y * c; q = (u + far * .12) / (far * 1.12)
        if not 0 <= q <= 1: return None
        if l == 1: v += 3.8 * math.sin(u * .2 + sd + k * .2) * (.35 + q)
        elif l == 2: v += 3 * (abs((u * .11 + sd * .1 + k * .06) % 2 - 1) * 2 - 1) * (.2 + q)
        else: v = min((v + h0 * .55 * math.sin(u * .13 + sd - k * .3 + i * 2.1) * min(1, q * 2.5) for i in range(3)), key=abs) * 2.1
        h = h0 * min(1, q * (4 if l < 3 else 1.8) + .1) ** .7 * (1.03 - q) ** .6; tear = soft(u * .4 - k * 1.5 + sd, v * 1.3, sd); j = abs(v) / max(.1, h) + (tear - .5) * (.3 + .9 * q)
        if j > 1 or q < (a - .3) * 1.25 + (tear - .5) * .35 * (a > .3): return None
        m = j * .7 + a * .75 + q * .15; return hot[0 if m < .52 else 1 if m < .74 else 2 if m < 1.05 else 3]
    row = lambda y: [at(x, y) if abs(y) <= R and abs(x) <= R else None for x in range(-R - 2, R + 3)]; up, now, dn = row(-R - 2), row(-R - 1), row(-R); out = []
    for y in range(-R - 1, R + 2):
        x0 = None; o = None
        for i in range(1, 2 * R + 4):
            v = now[i] or ('k' if now[i - 1] or now[i + 1] or up[i] or dn[i] else None)
            if v != o:
                if o: out.append((y, x0 - R - 2, i - x0, o))
                x0, o = i, v
        up, now, dn = now, dn, row(y + 2)
    return out
def tongues(level):                                  # the tongue of fire that runs over the nerve, sd 7: four links, four of its frames each
    import nervefx_moves as fx; out = []; most = (0, 0)
    for way, L, H, life in ((0, 60, (5, 6.5, 8)[level - 1] * 1.1, 13), (-30, 52, (5, 6.5, 8)[level - 1] * .72, 12), (90, 40, (5, 6.5, 8)[level - 1] * 1.25, 14)):
        r = random.randrange; random.randrange = lambda *a: 7; c = fx.stub(); cord.lash(c, 0, 0, 6, level, way, L, H, life); random.randrange = r
        for k in range(life + 1):
            s = fx.Take(); c.each[0](s, k); F = flame(level, way, L, H, life, 7, k); off = {q: v for q, v in s.px.items()} != {(x + i, y - 6): v for y, x, n, v in F for i in range(n)}; assert not off, (level, way, k)
            most = max(most, (len(F), len(s.px))); k in (0, 2, 5, 9) and out.extend([f'tongue way {way} L {L} H {f2(H)} life {life} sd 7 k {k} dots {len(s.px)} rows {len(F)}'] + runs({(x + i, y): v for y, x, n, v in F for i in range(n)}))
    return out, most
def veins(level):                                    # the nerve over a foe's back, facing right, before the mask: laid only where the foe has a px that is not its outline
    out = []
    for big, n, age, H, t in ((0, 0, 4, 0, 7), (0, 0, 60, 0, 7), (0, 0, 60, 1, 8), (0, 2, 60, 0, 9), (1, 3, 60, 0, 10)):
        R = min(9 + 2 * level + 6 * big + 4 * n, age * 1.2 + 2); px = {}
        for j, a in enumerate((2.5, 1.75, .9, 3.2, 2.1, .4, 1.3)[:2 + (level > 1) + (level > 2 or big) + n]):
            x = y = 0
            for k in range(round(R)): x += math.cos(a); y += math.sin(a); a += .32 * math.sin(k * .7 + j * 2); px[round(x), round(y)] = ('p' if n > 2 or k > R * .7 else 'i') if n > 1 else 'W' if H > .5 or (k - t // 3) % 9 == 0 else 'i' if k < R * .65 else 'p'
        out += [f'veins big {big} fill {n} age {age} heat {H} t {t} dots {len(px)}'] + runs(px)
    return out
def read_back(level):                                # the px once more, from the text alone, by paint() on ropes built out of it
    bad = n = 0; S = open(f'{HERE}/pen_{level}.txt').read().split('\n== tongue')[0].split('\nstate ')[1:]
    for b in S:
        L = [q.split() for q in b.split('\n')]; h = L[0]; c, me, N, F = ring(level, 0); v = lambda k: float(h[h.index(k) + 1]); c.t = t = int(v('t')); N.links, N.dead, N.pulses, N.lumps, N.ghosts = [], [], [], [], []; N.fray, N.dim = v('fray'), v('dim'); N.strike = (0,) if v('strike') else None; N.next = lambda: v('next') or None; want = {}
        P_ = lambda q: [[float(e) for e in w.split(',')] for w in q[q.index(':') + 1:]]
        for q in L[1:]:
            if q and q[0] in ('link', 'tail', 'dead'): r = Rope(P_(q), 1); r.tight, r.gap, r.glow, r.age = float(q[3]), int(q[5]), t + int(q[7]), int(q[9]); (setattr(N, 'tail', r) if q[0] == 'tail' else (N.links if q[0] == 'link' else N.dead).append(r))
            if q and q[0] == 'pulse': N.pulses.append([float(q[1]), int(q[3]), float(q[5]), 0])
            if q and q[0] == 'lump': N.lumps.append([float(q[1]), int(q[2]), 9])
            if q and q[0] == 'ghost': N.ghosts.append((P_(q), t - int(q[1])))
            if q and q[0] in ('px', 'over'): [want.__setitem__((int(e.split(':')[0]) + i, int(q[1])), e[-1]) for e in q[2:] for i in range(int(e.split(':')[1][:-1]))]
        s = Sheet_(); me.c.foes.clear(); N.on = []; N.draw(s); d = sum(s.put_.get(q) != want.get(q) for q in {*want, *s.put_}); bad += d > 0; n += 1; d and print('  read back', h[0], 'off by', d, 'of', len(want))
    print(f'level {level}: {n} states read back, {bad} differ')
if __name__ == '__main__':
    import game; out = []
    for l in (1, 2, 3): print(l); states(l); T, m = tongues(l); open(f'{HERE}/pen_{l}.txt', 'a').write('\n'.join(['== tongue, veins'] + T + veins(l)) + '\n'); read_back(l); out += played(l) + [f'level {l} a tongue of fire: most {m[0]} rows, {m[1]} dots']
    open(f'{HERE}/count.txt', 'w').write('\n'.join(out) + '\n'); print('\n'.join(out))
