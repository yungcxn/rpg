# scene.py: idle, special, turned. Tracks are lists, one entry a frame: croc (cell, x, y), man (act, dir, i, x, y)
import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from stage import *
M = cells(__file__)
from blood import *
STAR = [art('....W..../W...W...W/.WW.W.WW./..WWWWW../WWWWWWWWW/..WWWWW../.WW.W.WW./W...W...W/....W....', ay=4, raw=True),
        art('.....W...../.W...W...W./.WW.....WW./..W.....W../.........../WWW.....WWW/.........../..W.....W../.WW.....WW./.W...W...W./.....W.....', ay=5, raw=True)]
DUST = [art('.uu.../uuuu../uuuuuu'), art('..uu..../.uuuu.uu/uuuu..uu'), art('.uu/uuu/uu.', raw=True)]   # clods of earth
class Fx:
    def __init__(s): s.ev = []
    def drops(s, f, x, y, z, vs):         # from x, y on the ground, z up; vs: (vx, vy, vz) px a frame
        spray(s.ev, f, x, y, z, vs)
    def add(s, kind, f, *a): s.ev.append((kind, f) + a)
    def draw(s, S, f):
        for e in s.ev:
            k, t = e[0], f - e[1]
            if t < 0: continue
            if k == 'drop': draw_drop(S, e, t)
            elif k == 'star' and t < 5: S.put(STAR[t > 1], e[2], e[3], lift=e[4], shadow=False, z=40)
            elif k == 'dust' and t < 9: S.put(DUST[min(2, t // 3)], e[2] + e[4] * (1 - .8 ** t) * 5, e[3], lift=t // 3, shadow=False, z=2)
            elif k == 'pool': S.flat(pool(t, e[4]), e[2], e[3])
def ease(t): return 1 - (1 - t) ** 2.4
class Track(list):
    def hold(s, n, *v): s.extend([v] * n); return s
    def man(s, n, act, d, x0, x1=None, y=0, rate=3, i0=0, e=None):
        x1 = x0 if x1 is None else x1
        for k in range(n): t = (k + 1) / n; s.append((act, d, i0 + k // rate, x0 + (x1 - x0) * (e(t) if e else t), y))
        return s
    def swing(s, d, x, y=0, act='swing', wind=5):    # wind up, one frame of blade, contact, follow through: 5 + 7
        b = -1 if d == 'left' else 1
        s.hold(wind, act, d, 0, x - b * 2, y); s.hold(1, act, d, 1, x + b * 2, y); s.hold(3, act, d, 2, x + b * 4, y); s.hold(4, act, d, 3, x + b * 3, y); return s
def bar(S, n, at=(4, 18), hit=0):
    for i in range(3): S.over(heart('full' if n >= i + 1 else 'half' if n > i else 'empty'), at[0] + 10 + i * 15, at[1] + (hit and i % 2))
def show(S, man):
    act, d, i, x, y = man[:5]
    S.put(player(act, d, i), x, y)
    if act in ('swing', 'chop') and i in (1, 2): S.put(slash(d, i), x, y, z=1, shadow=False)
_low = {}
def beast(S, name, x, y, shadow=True):       # a body seen from above lies on a shadow of its own shape
    if name[:4] in ('whip', 'down', 'dgap', 'cock'):
        if name not in _low: _low[name] = Cell({q: 'g' for q in M[name].px if name[:4] in ('down', 'dgap') or q[1] > -14})
        S.flat(_low[name], x + 1, y + 3); shadow = False
    S.put(M[name], x, y, shadow=shadow)
def idle():
    s = Scene(208, 100); a = [('rest1', 26), ('rest2', 19), ('rest3', 5), ('rest1', 21), ('rest2', 19)]
    b = [('down1', 14), ('down3', 4), ('dgape1', 4), ('dgape2', 5), ('dgape3', 26), ('dgape2', 1), ('dgape1', 1), ('down1', 17), ('down2', 18)]
    A = [n for n, k in a for _ in range(k)]; B = [n for n, k in b for _ in range(k)]
    for f in range(90):
        s.frame(); s.put(M[A[f]], 46, 82); beast(s, B[f], 166, 84); s.put(player('idle', 'right' if 24 < f < 74 else 'down', f // 16), 112, 62)
    s.save(__file__, 'idle')
CX, CY = 66, 70
def special():
    s = Scene(204, 104); c, m, fx = Track(), Track(), Fx(); hurt = []; px = 124
    def croc(*q):
        for n, k, *d in q: c.hold(k, n, CX + (d[0] if d else 0), CY)
    openup = (('gape1', 5), ('gape2', 5), ('gape3', 5))
    # beat 1: he waits, it gapes wide and bites
    croc(('rest1', 4), *openup, ('wide', 0), ('gape4', 7), ('wide2', 3), ('snap1', 1, 4), ('snap2', 6, 10), ('snap3', 4, 5), ('rest1', 5))
    m.man(30, 'idle', 'left', px, y=CY, rate=14); bite = 30; m.hold(1, 'flash', 'left', 0, px, CY)
    m.man(8, 'hurt', 'left', px, 150, CY, e=ease); m.man(7, 'idle', 'left', 150, y=CY); m.pop(); hurt.append(bite)
    fx.drops(bite, 124, CY + 2, 12, [(2.2, .5, 2.6), (1.4, -.3, 3.4), (.8, 1, 2.2), (2.9, .1, 1.6), (1.8, 1.1, 3)]); fx.add('star', bite, 120, CY, 10)
    def struck(opening, shut, push, run=False):      # it opens; struck before it is wide; each time lower and slower
        t = len(c); croc(*[(n, k, -push[0]) for n, k in opening]); croc((opening[-1][0], max(0, len(m) + 7 - len(c)), -push[0])); hit = len(c); croc(*[(n, k, -push[1] if i else -push[1] - 1) for i, (n, k) in enumerate(shut)])
        w = 6; go_ = hit - w - 1; at = px - push[1] - 4
        x_ = m[-1][3]; k = max(0, go_ - len(m)); m.man(min(k, 5), 'walk', 'left', x_, at, CY, rate=2); m.man(k - min(k, 5), 'idle', 'left', at, y=CY, rate=12); m.swing('left', at, CY, wind=w); m.man(max(0, len(c) - len(m)), 'idle', 'left', at, y=CY, rate=12)
        fx.add('star', hit, CX + 36 - push[1], CY + 1, 8); fx.add('dust', hit + 1, CX + 34, CY + 3, 1.6); fx.add('dust', hit + 1, CX + 14, CY + 4, -1.6)
        fx.drops(hit, CX + 36, CY + 2, 8, [(-1.2, .5, 2.4), (-.4, .9, 2.9), (-2, .3, 1.8), (.9, .8, 2)]); return hit
    slam = (('slam1', 4), ('slam2', 3), ('slam3', 3), ('rest1', 2))
    m.man(5, 'run', 'left', 150, 138, CY, rate=2); m.man(7, 'run', 'left', 138, px, CY, rate=2)
    croc(('rest1', 2)); struck((('gape1', 5), ('gape2', 5), ('gape3', 4)), slam, (0, 2))
    # the same beat, but the tail: he goes away under it, it comes round where he stood
    t = len(c); croc(('cock1', 5), ('cock2', 9), ('whip1', 1), ('whip2', 1), ('whip3', 3), ('whip4', 8), ('whip5', 2), ('whip6', 2), ('rest1', 2))
    m.man(7, 'idle', 'left', m[-1][3], y=CY, rate=9); m.man(14, 'roll', 'right', px, 170, CY, rate=1, e=ease)
    m[-14:] = [('roll', 'right', min(8, k * 9 // 13), q[3], q[4]) for k, q in enumerate(m[-14:])]; m.man(4, 'idle', 'left', 170, y=CY)
    for k in range(4): fx.add('dust', t + 16 + k // 2, CX - 4 + 17 * k, CY + 19 - 2 * k, 1.2)
    m.man(10, 'run', 'left', 170, px, CY, rate=2)
    struck((('low1', 6), ('low2', 6), ('low3', 5)), (('slam2', 4), ('limp0', 5)), (1, 4))
    last = struck((('limp1', 7), ('limp2', 7), ('sway1', 4)), (('sway2', 5), ('limp0', 5)), (4, 7))
    # it can no more: up on one side, back, and over
    croc(('sway2', 4, -5), ('sway1', 4, -8), ('roll1', 3, -8), ('roll2', 3, -7), ('roll3', 2, -5), ('roll4', 2, -3), ('roll5', 2, -1)); t = len(c)
    croc(('belly0', 2), ('belly2', 3), ('belly4', 3), ('belly3', 10)); fx.add('dust', t, CX - 22, CY + 3, -2); fx.add('dust', t, CX + 22, CY + 3, 2)
    at = m[-1][3]; m.man(t + 5 - len(m), 'idle', 'left', at, y=CY, rate=12); by = CY + 25; bx = CX + 1
    def way(n, d, x0, y0, x1, y1):
        for k in range(n): u = (k + 1) / n; m.append(('run', d, k // 2, x0 + (x1 - x0) * u, y0 + (y1 - y0) * u))
    way(7, 'down', at, CY, at - 4, by); way(9, 'left', at - 4, by, bx, by)
    for r in (1,):
        t = len(m); w = 6; h = t + w + 1
        m.hold(w, 'chop', 'up', 0, bx, by); m.hold(1, 'chop', 'up', 1, bx, by - 3); m.hold(3, 'chop', 'up', 2, bx, by - 5); m.hold(6, 'chop', 'up', 3, bx, by - 3)
        while len(c) < h: croc(('belly3' if len(c) % 24 < 14 else 'belly4', 1))
        croc(('belly1', 2, -1), ('belly2', 3), ('belly3', 5)); fx.add('star', h, CX + 1, CY, 11)
        fx.drops(h, CX + 1, CY + 2, 12, [(-2.4, .4, 2.6), (-1, .9, 3.2), (1.5, .8, 2.8), (-3.2, .1, 1.8), (2.8, .3, 2.2), (.4, 1.3, 2.4)][:4 + 2 * r])
        fx.add('pool', h + 5, CX - 2, CY + 4, 27)
    m.man(15, 'idle', 'up', bx, y=by - 1, rate=20); n = len(m); croc(('belly3', n - len(c)))
    belly = [k for k in range(n) if m[k][0] == 'chop' and m[k][2] == 2 and m[k - 1][2] == 1]       # the two cuts stay open in the pale skin
    def torn(name, k):
        def gash(x, y): return any(x0 - 3 <= x <= x0 + 3 and abs(y - y0 - (x - x0) * .5) < (1.4 if abs(x - x0) < 2 else .8) for x0, y0 in ((-6, -9), (1, -9))[:k])
        return Cell({q: 'r' if e in 'su' and gash(*q) else e for q, e in M[name].px.items()})
    for k in (1, 2):
        for b in ('belly1', 'belly2', 'belly3', 'belly4'): M[f'{b}_{k}'] = torn(b, k)
    for f in range(n):
        cc, mm = c[f], m[f]; k = sum(f >= q for q in belly); cc = (cc[0] + f'_{k}', *cc[1:]) if k else cc; s.frame(); fx.draw(s, f)
        beast(s, *cc, shadow=True); show(s, mm); bar(s, 2 if f >= hurt[0] else 3, hit=0 <= f - hurt[0] < 4 and f % 2)
    s.save(__file__, 'special'); return n
def turn(cell, k):             # quarter turns about the middle of the body
    cy = -8; px = {(x, y - cy): c for (x, y), c in cell.px.items()}
    for _ in range(k % 4): px = {(-y, x): c for (x, y), c in px.items()}
    return Cell({(x, y + cy): c for (x, y), c in px.items()})
def wade(cell, X, Y, edge, extra=0):   # what is over the water: each column sinks the further out it stands
    out, cut = {}, {}
    for (x, y), c in cell.px.items():
        d = max(0, min(9, (edge - X - x) * .45)); d = round(d + extra * min(1, d / 5))
        if d == 0: out[x, y] = c; continue
        if y + d <= -1: out[x, y + d] = c
        else: cut[x] = 1
    for x in cut:
        if (x, -1) in out or (x, -2) in out: out[x, 0] = 'W' if (x + X) % 7 < 3 else 'y'
    return Cell(out)
EYES = art('....kkkkk............................/...kbbbbnk.........................../..kbbbnnnnk................kkkkkk.../..kbnnookkk...............kbbbbbnk../kkknnnookknkkkkkkkkkkkkkkkbbnnnnnnk./nnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnn./WWWyyWWWWWyyyWWWWyyWWWWWWyyyWWWWyyWW.', ax=18, ay=6, raw=True)
def turned():
    s = Scene(216, 104); E = 74; s.pond(-12, 18, E, 100); fx = Fx(); Y = 72
    c = Track(); m = Track(); g = Track()
    def croc(*q):
        for n, k, x in q: c.hold(k, n, x, Y)
    croc(('rest1', 12, 92), ('gape1', 5, 92), ('gape2', 5, 92), ('gape3', 5, 92), ('gape4', 21, 92), ('wide2', 4, 92))
    hit = 42; m.man(8, 'idle', 'left', 196, y=Y, rate=9); m.man(20, 'run', 'left', 196, 172, Y, rate=3); m.man(7, 'idle', 'left', 172, y=Y); m.swing('left', 170, Y, 'chop', wind=6)
    for f in range(hit): g.append((mob('grazer', (f // 5) if f < 26 else 1), 150 - (min(f, 26) * -.0) , Y, 0, f >= 999))
    x0, x1, n = 150, 120, 9
    for k in range(n):
        t = (k + 1) / n; cell = turn(mob('grazer', 1), -(k // 2)); cell = cell.recolour({c_: 'W' for c_ in 'nbyuo'}) if k < 2 else cell
        g.append((cell, x0 + (x1 - x0) * t, Y, 10 * t + 26 * t * (1 - t), True))
    fx.add('star', hit, 153, Y, 9); fx.drops(hit, 150, Y + 1, 9, [(-.9, .5, 2.6), (1, .8, 2.4), (-1.8, .9, 2)]); b = hit + n
    croc(('wide2', b - len(c), 92), ('snap1', 1, 92))
    fx.drops(b, 116, Y + 2, 12, [(1.8, .7, 3), (.9, 1, 3.8), (-.8, 1.1, 3), (2.7, .3, 2.2), (-1.6, .9, 2.2), (.2, 1.3, 2.4)]); fx.add('star', b, 116, Y, 13); trail0 = 126
    croc(('bite', 9, 94))
    for k in range(3): croc(('drag', 3, 90), ('bite', 3, 93)); fx.drops(b + 10 + 6 * k, 116, Y + 2, 10, [(2 - 3.4 * (k % 2), .7, 2.6), (1 - 1.6 * (k % 2), 1.1, 2)])
    w = len(c); x = 92
    for k in range(66):          # hauls: pull, stop, pull; the water takes it
        x -= (2.1, 2.1, 1.8, 1.4, 1, .6, .3, .1, 0, 0, .2)[k % 11]; c.append(('drag' if k % 11 < 6 else 'drag2', x, Y))
    sunk = len(c); 
    for k in range(24): c.append(('drag2', x - k * .5, Y))
    n = sunk + 60; m.man(9, 'idle', 'left', 172, y=Y, rate=9); m.man(w + 26 - len(m), 'idle', 'left', 172, y=Y, rate=16); m.man(26, 'walk', 'left', 172, 138, Y + 2, rate=4); m.man(sunk + 32 - len(m), 'idle', 'left', 138, y=Y + 2, rate=16); m.man(8, 'walk', 'left', 138, 146, Y + 2, rate=4); m.man(n - len(m), 'idle', 'left', 146, y=Y + 2, rate=16)
    for f in range(n):
        s.frame()
        if f > b + 4:            # what is dragged off leaves its track to the water
            lo = max(E, min([q[1] for q in c[b:f + 1]]) + 24); th = lambda x: 2 + (x * 7 % 5 > 2) + (x % 13 > 8)
            s.flat(Cell({(x, dy): 'w' if dy == 1 and x % 11 in (3, 4, 5, 6) else 'r' for x in range(round(lo), min(trail0, round(lo) + 4 * (f - b)) + 1) for dy in range(-(x % 17 > 11), th(x) - (x > trail0 - 3))}), 0, Y + 3)
        fx.draw(s, f); show(s, m[f]); bar(s, 3, at=(160, 18))
        extra = 0 if f < sunk else (f - sunk) ** 1.35 * .55
        if f < len(c):
            name, X, y = c[f]; X = round(X); bob = 0
            if f >= b:
                q = turn(mob('grazer', 1), 3); q = Cell({(a, d - 1): e for (a, d), e in q.px.items()})
                q = Cell({**q.px, **{(a, d): 'r' for a, d in ((-3, -9), (-2, -9), (-1, -9), (-2, -8), (-1, -8), (-1, -7), (4, -10), (5, -10), (5, -9), (4, -9), (4, -8))}})
                gx = X + 31; s.put(wade(q, gx, Y, E, extra), gx, Y, shadow=False, z=1)
            s.put(wade(M[name], X, Y, E, extra), X, Y, shadow=X > E)
        if f < hit + n and f < len(g):
            q, X, y, l, air = g[f]
            if f < b: s.put(q, X, y, lift=l)
        t = f - sunk
        if t >= 6:               # red spreads on the water, two eyes come back up for a look
            s.flat(pool(t - 6, 15, 2), 53, Y + 1)
        if 26 <= t < 56:
            up = min(6, t - 26, 56 - t); s.put(Cell({(a, d + 6 - up): e if not (40 < t < 44 and e in 'o') else 'n' for (a, d), e in EYES.px.items() if d + 6 - up <= 0}), 30, Y - 14, shadow=False)
    s.save(__file__, 'turned')
if __name__ == '__main__':
    for n in sys.argv[1:] or ('idle', 'special', 'turned'): globals()[n]()
