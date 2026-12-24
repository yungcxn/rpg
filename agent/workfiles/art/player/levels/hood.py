# hood.py: The Red Hood, the red cloth closes over him: on his shoulders, up, a torn mantle, a deep cowl with lit eyes
# the cloth is drawn by hand for each side of his head (GRID, x -12..11) and laid where that head sits in a frame: every pose wears it
from him import *
GRID = {}
def grid(name, top, rows, x0=-12): GRID[name] = {(x + x0, top + y): c for y, r in enumerate(rows.split()) for x, c in enumerate(r) if c != '.'}
grid('2down', -13, '''
.....kk..........kk.....
....krrk........kwwk....
...krrrwk______kwrwwk...
...krrrrwkkkkkkwrrrwk...
...krrwrrrwwwwrrrwrwk...
...kwrrwwrrrrrrwwrwwk...
....kwwk.kwwwwk.kwwk....
.....kk...kkkk...kk.....''')
grid('2right', -13, '''
....kkk.................
...krrrkk...............
...krrrrrkk.............
...krrrrrrrkkkkk........
...kwrrrrrrrrrrwk.......
...kwwrrrwwrrrrwk.......
....kwrrrrwwwwwk........
....kwwrrwkkkkk.........
.....kwwwk..............
......kkk...............''')
grid('2up', -13, '''
....kkk..........kkk....
...krrrkkkkkkkkkkrrwk...
...krrrrwwwwwwwwrrrwk...
...krrrwkkkkkkkkwrrwk...
...kwrrrwwkkkkwwrrwwk...
....kwrrrrwwwwrrrrwk....
....kwwrrrrrrrrrrwwk....
.....kwwrrwrrwrrwwk.....
......kwwrrwwrrwwk......
.......kkwwrrwwkk.......
.........kkwwkk.........
...........kk...........''')
grid('3down', -23, '''
.........kkkkk..........
.......kkrrrrrkk........
......krrrrrrrrrkk......
.....krrrwwwwwwrrrk.....
....krrwk_______kwrk....
....krwk_________kwwk...
....krw__________kwwk...
....krw__________kwwk...
....krw__________kwwk...
....krw__________kwwk...
....krwk_________kwwk...
....krwk________kwwwk...
....krrwk______kwwrwk...
...krrrwwkkkkkkwwrrwk...
...krrwrrrwwwwrrrwrwk...
...kwrwwkwrrrrwkwwrwk...
....kkk..kkkkkk..kkk....''')
grid('3right', -22, '''
........kkkkkk..........
......kkrrrrrrkk........
.....krrrrrrrrrwk.......
....krrrrrrrrwk___......
....krrrrrrrwwk____.....
....krrrrrrrwk____......
...krrrrrrrrwk____......
...krrrrrrrwk_____......
...krrwrrrwk______......
..krrwwrrrwk______......
..kwwwrrrwwk_______.....
...kkwwrrrwwk_____......
...krrrrrrrrwrwk........
...krrrwrrrrrwrk........
...kwrwwrrrrrwwk........
....kkkkwwrwwkk.........
........kkkkk...........''')
grid('3up', -22, '''
........kkkkkkk.........
......kkrrrrrrrkk.......
.....krrrrrrrrrrwk......
....krrrrrrrrrrrrwk.....
....krrrrrrrrrrrrwwk....
....krrrrrrrrrrrrrwk....
....krrrrrrrrrrrwrwk....
....kwrrrrrrrrrwwrwk....
....kwwrrrrrrrwwrrwk....
....krwwwrrrrwwkrrwk....
....kwrrwwrrwwkrrwwk....
...krrwwrrwwwkrrwwrwk...
...krrrrwwwwwwwwrrrwk...
...krrrrrrrrrrrrrrwwk...
...kwrrwwrrrrrrwwrrwk...
....kwwkkwwrrwwkkwwk....
.....kk..kkwwkk..kk.....''')
grid('4down', -10, '''
...kkrrrwkkkkkkwrrwkk...
.kkrrrrrwwrrwwwwrrrrwkk.
krrrrrrwwk....kwwrrrwwwk
krrrwrrwk......kwrrwwrwk
krrrwrrk........krwwwrwk
krrwwrwk........kwrwwwwk
krwkkrrk........kwwkkwwk
krk..krk........kwk..kwk
.k....k..........k....k.''')
grid('4right', -10, '''
.....krrrrrrrwrwk.......
....krrrrrrwrrrwwk......
...krrrrrrrwrrrrwwk.....
..krrrrrrrwwrrrwwwk.....
..krrrrrrrwkrwwwkk......
.krrrrrrrwwkkkkk........
.krrwkrrrwk.............
.krwk.krrwk.............
..kk...krk..............
........k...............''')
grid('4up', -11, '''
....kkrrwwwwwwwwrrwkk...
..kkrrrrrrwwwwrrrrrwwkk.
.krrrrrrrwrrrrwrrrrrwwk.
krrrrrrrrwrrrwwrrrrrrwwk
krrrrrwrrrwkkwrrrrwrrwwk
krrwrrwrrwk..kwrrrwwrrwk
krrwrrwrwk....kwrrwkrwwk
krwkkrrwk......kwrwkkwwk
krk..krk........kwk..kwk
.k....k..........k....k.''')
grid('5down', -25, '''
.........kkkkk..........
.......kkrrrrrkkk.......
.....kkrrrrrrrrrrkk.....
....krrrrrrrrrrrrrwk....
...krrrrrrrrrrrrrrrwk...
...krrrwwwwwwwwwwrrwwk..
..krrrwrrrrrrrrrrwrrwk..
..krrwrrwwwwwwwwrrwrwwk.
..krrwrwkkkkkkkkkwrwrwk.
..krrwkk__uu____kwrwrwk.
..krrwk__uwu____kwrwrwk.
..krwwk__uwk____kwrwwk..
..krwwk___u_____kwwwk...
..krwwk_________kwwwk...
...krwwkk______kkwwwk...
...krrwwkkkkkkkkwwrwk...''')
grid('5right', -25, '''
......kkkkkkk...........
....kkrrrrrrrkkk........
...krrrrrrrrrrrrkk......
...krrrrrrrrrrrrrrk.....
..krrrrrrrrrrrrrrrwk....
..krrrrrrrrrrrrrrwwk....
..krrrrrrrrrrrwwrrwk....
.krrrrrrrrrrwwrrrwk.....
.krrrrrrrrrwwrrwwk......
.krrrwrrrrrwrrwk__......
krrrrwrrrrwrrwk___......
krrrwwrrrrwrwk____......
krrwwrrrrrwrwk____......
kwwwrrrrrwwkk______.....
.kkkwwrrrrwwk_____......
...kkwwrrrrwwk..........
....kkwrrrrrwk..........''')
grid('5up', -25, '''
.........kkkkkk.........
.......kkrrrrrrkk.......
.....kkrrrrrrrrrrkk.....
....krrrrrrrrrrrrrwk....
...krrrrrrrrrrrrrrwwk...
...krrrwrrrrrrrrrrrwk...
...krrwrrrrrrrrrrwrwwk..
...krrwrrrrrrrrrwwrrwk..
..krrrwrrrrrwrrrwkrrwk..
..krrrrwrrrrrwrwwkrwwk..
..kwrrrrwrrrrwrwkrrwwk..
..kwwrrrrwrrrrwwkrrwk...
..krwwrrrrwrrrwkrrwwk...
..krrwkrrrwrrwwkrrwwk...
...krwkkrrrwrwkrrwwk....
....kwwkkrrwwwkwwwkk....
.....kkwwkrrwkwwkk......
.......kkkwwkkkk........
.........kkk............''')
grid('4hdown', -24, '''
.........kkkkk..........
.......kkrrrrrkkk.......
.....kkrrrrrrrrrwkk.....
....krrrrrrrrrrrrwwk....
....krrrwwwwwwwwrrrwk...
...krrrwkkkkkkkkkwrrwk..
...krrwk________kkwrwk..
...krrw__________kwrwwk.
...krrw__________kwrrwk.
...krwk_________kkwrwwk.
...krwk_________kwwrwk..
...krwk_________kwrwwk..
...krwwk________kwwwk...
...krrwwk______kwwrwk...''')
grid('4hright', -23, '''
.......kkkkkkk..........
.....kkrrrrrrrkk........
....krrrrrrrrrrrkk......
...krrrrrrrrrrrrrwk.....
...krrrrrrrrrrrrwwk.....
...krrrrrrrrwwk____.....
..krrrrrrrrrwwk___......
..krrrrrrrrrwk____......
..krrrwrrrrrwk____......
..krrwwrrrrwk_____......
.krrrwrrrrrwk_____......
.krwwwrrrrwwk______.....
.kkkwwwrrrrwwk____......
....kkwwrrrrwwk.........''')
grid('4hup', -24, '''
........kkkkkk..........
......kkrrrrrrkkk.......
....kkrrrrrrrrrrrkk.....
...krrrrrrrrrrrrrrwk....
...krrrrrrrrrrrrrrwwk...
...krrrwrrrrrrrrrrrwk...
...krrwrrrrrrrrrrwrwk...
...krrwrrrrrrrrrwwrwk...
...kwrrwrrrrrrrrwkrwk...
...kwwrrwrrrrrwwwkrwk...
...krwwrrwrrrrrwkrrwk...
...krrwkrrwrrwwwkrwwk...
...kwrwkkrrrrrwkrrwwk...
...kwwrwwkrrrwwkrwwk....
....kkwwwwkwwwkwwwkk....
......kkkwwkkkwkkk......
.........kk...kk........''')
grid('4blownright', -10, '''
..........kkkrrrrrrwk.....
.......kkkrrrrrrrrrrwk....
....kkkrrrrrrrwwrrrrrwk...
..kkrrrrrrrwwwrrrwwrrwk...
.krrrrwwwwwrrrrwwkkwrwk...
..kkkwrrrrrrrwwkk..kkk....
...krrrwwwwwwkk...........
..krrwwkkkkkk.............
..kkkkk...................''', -18)
grid('4blowndown', -11, '''
...kk..................kk...
..krrkkrrwkkkkkkwrrkkkkrwk..
.krrrrrrrrwwwwwwrrrrrrrrwwk.
.krrrrrrwwkkkkkkwwrrrrrwwk..
krrrrwwwkk......kkwwwrrrwk..
krrwwkkk..........kkkwwrrwk.
krwkk................kkwrwk.
.kk....................kwk..
........................k...''', -14)
grid('4blownup', -11, '''
....kkrrwwwwwwwwrrwkk...
...krrrrrrwwwwrrrrrwwk..
..krrrrrrwrrrrwrrrrrwwk.
..krrrrrrwrrrrwwrrrrwwk.
.krrrrrrwrrrrrrwrrrrrwwk
.krrrwrrwrrrwrrwwrrwrrwk
.krrwwrrwrrwkwrrwrrwwrwk
.krwkkwrrwwk.kwrrwwkkwwk
.kwk.kwrrwk...kwrwk..kwk
..k...kwrk.....kwk....k.
.......kk.......k.......''')
grid('5mup', -11, '''
....krrwwwwwwwwwwrwk....
...krrrrrwwwwwwrrrrwk...
..krrrrrwrrrrrrwrrrrwk..
..krrrrwrrrwwrrrwrrrwk..
..krrrwrrrwkkwrrrwrrwk..
..krrwrrrwk..kwrrrwrwk..
..krwkrrwk....kwrrkwwk..
..krk.krk......kwk.kwk..
...k...k........k...k...''')
grid('5lockdown', -12, '''
...............kuk......
...............kuuk.....
...............kwuuk....
................kwuk....
................kwuk....
.................kwk....
..................k.....''')
grid('5lockright', -11, '''
............kuk.........
...........kuuwk........
...........kuwk.........
...........kuwk.........
............kwk.........
.............k..........''')
grid('5lockup', -10, '''
...kk...................
..kuuk..................
..kuuwk.................
..kuwk..................
..kuwk..................
...kk...................''')
grid('5mdown', -10, '''
....krrrwwwwwwwwrrwk....
...krrrrrwwkkwwrrrrwk...
..krrrwrwk....kwrwrrwk..
..krrwrrk......kwrwrwk..
..krrwrrk......kwrwwwk..
..krwkrwk......kwwkwwk..
..krk.krk......kwk.kwk..
...k...k........k...k...''')
HOOD = {3: '3', 4: '4h', 5: '5'}
RIP = {'r': 'r', 'i': 'r', 'p': 'w', 'w': 'w', 'u': 'w'}
SHADE = {'o': 'u', 'u': 'w', 'w': 'k', 'e': 'u', 's': 'u'}
HEAD = {}
for d_ in ('down', 'right', 'up'):
    f_ = frame('idle', d_, 0); HEAD[d_] = {q: c for q, c in f_.px.items() if f_.part[q] in ('hair', 'face') or c == 'k' and q[1] < -11 - (d_ != 'right')}
@functools.lru_cache(maxsize=None)
def seat(act, dir, i):                               # which way his drawn head looks in this frame, and how far it is from where it rests; None: no head to be seen (the tumble)
    fr = frame(act, dir, i); best = (0,)
    for d in D4:
        t = HEAD['right' if d == 'left' else d]; t = {(-1 - x, y): c for (x, y), c in t.items()} if d == 'left' else t
        for ox in range(-7, 8):
            for oy in range(-6, 7):
                n = sum(fr.px.get((x + ox, y + oy)) == c for (x, y), c in t.items()) / len(t)
                if n > best[0]: best = (n, d, ox, oy)
    if best[0] > .9: return best[1:]
    if act == 'roll' and (fr.i in (0, 8) or fr.i in (1, 6, 7) and dir in ('right', 'left')): x0, x1, top, _ = fr.head; return dir, round((x0 + x1 + 1) / 2), top + 20
def turned(px, d): return {(-1 - x, y): c for (x, y), c in px.items()} if d == 'left' else px
def side(d): return 'right' if d == 'left' else d
ENDS = {2: ((-1, 5, 1.8, 2.4, 1.0),), 3: ((-1, 7, 1.8, 3, .8),), 4: ((-1, 8, 2.0, 3.2, .85), (1, 6, 2.0, 2.8, .85)), 5: ((-1, 7, 1.85, 3, .55), (1, 6, 1.75, 2.6, .5))}     # side, joints, px a joint, width, weight
class End:                                           # a scarf's end: every joint follows the one before it, late, and swings past: a whip, never a rod
    def __init__(s, side, n, seg, wide, weight, alive=0): s.side, s.n, s.seg, s.wide, s.weight, s.alive = side, n, seg, wide, weight, alive; s.a = [math.pi / 2] * n; s.w = [0.0] * n; s.kick = (0, 0); s.p = []; s.out = side; s.free = True; s.fit = 1.0
    def tick(s, x, y, t, vx, vy, floor, way=None):       # way: where it streams, whatever his pace says
        kx, ky = s.kick; s.kick = (kx * .7, ky * .7); live = s.alive; ph = s.side * 1.3
        bx = -vx * .55 + s.out * (.12 + live * .3 + (abs(vy) * .1 if abs(vy) > abs(vx) else 0)) + kx + live * .3 * math.sin(t * .075 + ph); by = s.weight - vy * (.09 if vy > 0 else .3) + ky + live * .35 * math.sin(t * .11 + 2 * ph)
        aim = math.atan2(by, bx) if way is None else way
        go = min(1, math.hypot(vx, vy) / 2); s.p = [(x, y)]
        for i in range(s.n):
            k = i / s.n; to = aim if i == 0 else s.a[i - 1] + ((aim - s.a[i - 1] + math.pi) % math.tau - math.pi) * .35; to += math.sin(t * (.2 + .5 * go) - i * .9 + ph) * (.12 + .3 * go + live * .3) * (.3 + k)
            d = (to - s.a[i] + math.pi) % math.tau - math.pi; s.w[i] = (s.w[i] + d * .42) * .56; s.a[i] += s.w[i]; q = s.p[-1]; l = s.seg * s.fit * (1 + .07 * (abs(vx) - abs(vy)))
            nx_ = q[0] + math.cos(s.a[i]) * l
            if go < .3: nx_ = max(-16 if s.free else -11.2, min(16 if s.free else 10.2, nx_))      # at rest he stays 26 px wide
            s.p.append((nx_, min(floor - i * .3, q[1] + math.sin(s.a[i]) * l)))
        return s
    def inside(s, lo, hi):                           # 26 px is all he may be wide: an end that would leave them is drawn in shorter, softly, never cut
        out = max(lo + 2.0 - min(x for x, _ in s.p), max(x for x, _ in s.p) - hi + 2.0); s.fit = max(.4, min(1.0, s.fit - out * .045 if out > 0 else s.fit + .02))
    def px(s, cut=1.0):
        out = {}; m = max(1, round(s.n * cut)) * 5; pts = []
        for j in range(m + 1):
            i = min(s.n - 1, j // 5); u = j / 5 - i; a, b = s.p[i], s.p[i + 1]; pts.append((lerp(a[0], b[0], u), lerp(a[1], b[1], u), s.a[i]))
        for j, (x, y, a) in enumerate(pts):
            k = j / m; w = s.wide * (1 - .5 * k); nx, ny = -math.sin(a), math.cos(a)
            if ny < 0: nx, ny = -nx, -ny
            for q in range(-round(w * 2), round(w * 2) + 1):
                v = q / 4
                if abs(v) > w / 2 or (k > .8 and v < (k - .8) * 9 - w / 2 + .1): continue       # cut off aslant
                out[round(x + nx * v - .001), round(y + ny * v - .001)] = 'w' if v > w * .2 or abs(k - .42) < .05 else 'r'
        return out
def folds(fr, level, nx, ny):                        # his own cape gets a light side, folds that spread from the neck, at 4 and 5 a torn hem
    out = {}
    for q, a in fr.part.items():
        if a != 'cloth': continue
        x, y = q[0] - nx, q[1] - ny; c = RIP[fr.px[q]]
        if fr.dir == 'up':
            for k, y0 in ((-.52, 2), (.1, 3), (.62, 2)) if level > 2 else ((.35, 3),):
                if y >= y0 and round(k * y + (1 if k > 0 else -1)) == x: c = 'w'
        elif y > 2 and (x * (1 if fr.dir != 'left' else -1) + 40) % 4 == 1 and level > 2: c = 'w'
        if level > 3 and fr.dir == 'up' and y > 1: c = 'u' if (x - y // 3 + 40) % 5 == 1 else 'w'
        out[q] = c
    return out
def lay(px, name, d, ox, oy, sway, rows, hands=(), t=0, wild=0):     # a drawn cloth over px; rows (y0, y1): the part that may swing, more the further from y0; wild: its hem runs in waves
    for (x, y), c in sorted(turned(GRID[name], d).items(), key=lambda q: q[0][1]):
        if c == '_': continue
        k = max(0, min(1, (y - rows[0]) / (rows[1] - rows[0] or 1))); dy = round(sway[1] * k + math.sin(x * .75 + t * .9) * wild * k); X = x + ox + round(sway[0] * k)
        for j in (range(dy + 1) if dy > 0 else (dy,)):
            if (X, y + oy + j) not in hands and (j == dy or c != 'k' or k == 0): px[X, y + oy + j] = c
def wear(h, fr, lv, M):
    t = h.t; hood = M.get('hood') or HOOD.get(lv); at = seat(fr.act, fr.dir, fr.i); body = dict(fr.px); glow = {}; vx, vy = h.vx, h.vy
    sw = M.setdefault('sw', [0, 0, 0, 0])
    for a, v in ((0, -vx * .8), (1, -vy * .5)): sw[a + 2] = (sw[a + 2] + (v - sw[a]) * .3) * .7; sw[a] += sw[a + 2]
    sway = (max(-3, min(3, sw[0])), max(-2, min(1.4, sw[1])))
    if at is None: return tumble(h, fr, lv, body, M)
    d, ox, oy = at; back = {'right': -1, 'left': 1}.get(d, 0); s = side(d); nx, ny = ox, oy - 10
    body.update(folds(fr, lv, nx, ny))
    hands = {q for q, a in fr.part.items() if a == 'hand'}; hands |= {(x + a, y + b) for x, y in hands for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)) if fr.px.get((x + a, y + b)) == 'k'}
    if lv > 2:                                       # the hood takes the head: only what its opening shows is left of the hair
        hole = {(x + ox, y + oy) for (x, y), c in turned(GRID[hood + s], d).items() if c == '_'}
        for (x, y), c in turned(HEAD[s], d).items():
            q = (x + ox, y + oy)
            if q not in hole: body.pop(q, None)
            elif lv > 4 and y < -13 - (d in ('right', 'left')) and body.get(q) in SHADE: body[q] = SHADE[body[q]]
    if lv == 2: lay(body, '2' + s, d, ox, oy, sway, (-12, -4), hands)
    blow = fr.act not in ('idle', 'walk', 'run', 'carry', 'hurt', 'roll', 'spin') and fr.i in (1, 2); wild = max(min(1.2, math.hypot(vx, vy) * .35), 1.1 if blow else .55 * (.5 + .5 * math.sin(t * .13)) if lv > 4 else 0); fast = blow or (sw[0] * back > 2.0 if back else abs(vy) > 2.6); mantle = lambda: lay(body, '4blown' + s if fast else '5m' + s if lv > 4 and not back else '4' + s, d, ox, oy, (0, max(-1, min(1, sway[1]))) if fast else sway, (-8, -2), hands, t, wild)
    if lv > 3 and d == 'up': mantle()
    if lv in (3, 4): lay(body, hood + s, d, ox, oy, (sway[0] * .6, 0), (-19, -25))
    if lv > 4:
        lay(body, '5' + s, d, ox, oy, (sway[0], 0), (-20, -29))
        for (x, y), c in turned(HEAD[s], d).items():
            if c == 'W': q = (x + ox, y + oy); glow[q] = 'W'; e = (q[0] + (1 if d != 'left' else -1), q[1]); glow[e] = 's'
    if lv > 3 and d != 'up': mantle()
    if lv > 4: lay(body, '5lock' + s, d, ox, oy, sway, (-11, -5), hands)           # one lock of his hair has slipped out of the cowl
    E = M.setdefault('ends', [End(*e, alive=1 if lv > 4 else 0) for e in ENDS[lv]]); behind = {}; front = {}
    X0, X1 = min(x for x, _ in body), max(x for x, _ in body)
    for j, e in enumerate(E):
        x = nx + (back * (3 if lv == 3 else 5) - 1 + e.side if back else e.side * (4 if d == 'up' and lv == 3 else 8 if lv > 4 else 6)); y = ny + 1 + (e.side > 0) + 2 * (lv > 4 and not back)
        e.out = back or e.side * (1.8 if d == 'up' else 1) if back or abs(vy) < 1.2 or lv < 4 else 1.5 + .5 * j       # at a run up or down both stream to one side: a scarf in the wind, no arms
        e.free = back != 0; cloth = e.tick(x, y, t, vx, vy, -1 + h.lift); e.inside(*((X1 - 24, 99) if back < 0 else (-99, X0 + 24) if back else (min(-12, X1 - 24), 11) if e.out < 0 else (-99, X0 + 24)))
        if M.get('out', {}).get(j, 0) > h.c.t: continue       # this end is cracking just now: crack draws it
        cloth = cloth.px(M.get('cut', 1))
        if lv < 4 and d in ('up', 'down') or lv == 3: front.update({q: 'w' if c == 'k' and body.get(q, 'k') not in 'k' else c for q, c in ink(cloth).items()})
        else: behind.update(ink(cloth))
    worn = {**behind, **body, **front}
    for (x, y), c in {**body, **front}.items():      # whatever the cloth laid bare gets its line
        if c != 'k' and fr.px.get((x, y)) != c: [behind.setdefault(q, 'k') for q in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)) if q not in worn]
    return Look(body, behind, front, glow)
def tumble(h, fr, lv, body, M):                   # the roll: the cloth closes round him to one bundle that turns, his hands, soles and face come by in it; the ends trail behind his way
    xs = [x for x, _ in body]; ys = [y for _, y in body]; low = max(ys); f = -1 if h.dir == 'left' else 1; tall = h.dir in ('up', 'down'); f_ = (1 if h.dir == 'down' else -1) if tall else f
    if lv < 3:
        cx, cy = sum(xs) / len(xs), sum(ys) / len(ys); hair = [q for q, c in body.items() if fr.part[q] == 'hair']; body.update({q: RIP[c] for q, c in body.items() if fr.part[q] == 'cloth'})
        for x, y in hair:
            a = math.atan2(y - cy, x - cx) - fr.i * .7 * f; r = math.hypot(x - cx, y - cy)
            if x * f < cx * f: body[x, y] = 'w' if math.sin(a * 2 + r * .8) < -.45 or y - cy > 4 else 'r'
        W, H = 6, 5
    else:
        W = max(8.0, (max(xs) - min(xs)) / 2 + .6); H = min(9.0, max(6.6, (low - min(ys)) / 2 + .8)); cx, cy = (min(xs) + max(xs)) / 2, low - H + .6; turn = fr.i * .8; ball = {}
        for x in range(-13, 13):
            for y in range(-22, 2):
                u, v = (x - cx) / W, (y - cy) / H; r = math.hypot(u, v); a = math.atan2(v, u)
                if tall: b = math.asin(max(-1, min(1, v / max(.05, math.sqrt(max(.0025, 1 - u * u)))))) - turn * f_; torn = 0; fold = math.sin(b * 2.6 + u * 1.5 + math.sin(u * 5) * .35); seam = abs(math.sin(b * .5 + .4 + u * .3)) < .07 and u > -.7
                else: b = a - turn * f; torn = max(0, math.cos(b * 1.5 + .4)) ** 9 * (.2 if lv > 3 else .1); fold = math.sin(b * 2 + r * 3.2); seam = abs(math.sin(b * .5 + r * .9)) < .09 and r > .25
                if r > 1 + torn or y > low: continue
                ball[x, y] = 'k' if seam else 'w' if fold < -.5 or u + v > .95 else 'r'
        if tall:                                    # the mantle flies open behind the ball, torn at its rim
            fan = {}
            for x in range(-12, 12):
                u = (x + .5) / (W + 3.2)
                for t_ in range(0, round(H + 3)):
                    if abs(u) < 1 - .012 * (t_ - H * .6) ** 2 and t_ < (H + 2.2) * (1 - .35 * u * u) + 1.4 * math.sin(x * 1.7 + fr.i): fan[x, round(cy + 1 - f_ * t_ * .95)] = 'w' if (x + fr.i) % 5 < 2 or t_ < H * .9 and abs(u) < .8 else 'r'
            ball = {**ink({q: c for q, c in fan.items() if q[1] <= low}), **ink(ball)}
        else: ball = ink(ball)
        ball = {q: c for q, c in ball.items() if q[1] <= low + 1}; own = {q for q, c in fr.px.items() if c == 's' or c == 'o' and any(fr.px.get((q[0] + a, q[1] + b)) == 's' for a in (-1, 0, 1) for b in (-1, 0, 1))}; own = set() if tall else own       # only his soles come by; side by side toward us they would be eyes
        rim = {(x + a, y + b) for x, y in own for a in (-1, 0, 1) for b in (-1, 0, 1)}; body = {**ball, **{q: 'k' if q not in own else fr.px[q] for q in rim if q in own or q in ball}}
    E = M.setdefault('ends', [End(*e, alive=1 if lv > 4 else 0) for e in ENDS[lv]]); behind = {}
    for e in E[:1] if tall else E:
        e.free = True; x, y, way = (cx + 1, cy - f_ * H * .5, -f_ * (math.pi / 2 - .5)) if tall else (cx - W * .6 * f, cy - 2 + e.side * 2, math.pi / 2 + f * (math.pi / 2 + .1 + e.side * .22))
        e.tick(x, y, h.t, 3 * f if not tall else 0, 3 * f_ if tall else 0, -1, way); X0, X1 = min(x for x, _ in body), max(x for x, _ in body); e.inside(*((-99, 99) if tall else (X1 - 24, 99) if f > 0 else (-99, X0 + 24))); behind.update(ink(e.px(M.get('cut', 1))))
    return Look(body, behind)
def dress(h, fr, level):
    M = h.mem; q = wear(h, fr, level, M); mix = M.get('mix')
    if mix:                                          # a change under way: where new(x, y) is false he still wears the level before
        new = mix; o = wear(h, fr, level - 1, M.setdefault('was', {})) if level > 2 else Look(dict(fr.px)); pick = lambda a, b: {**{p: c for p, c in b.items() if not new(*p)}, **{p: c for p, c in a.items() if new(*p)}}
        q = Look(pick(q.body, o.body), pick(q.behind, o.behind), pick(q.front, o.front), {p: c for p, c in q.glow.items() if new(*p)})
    if 'paint' in M: q = M['paint'](q)
    M['last'] = q; return q
# what is shed: rags that flutter down and lie, bowed cloth that sweeps, a whip from him through the foe, his cloth left standing
RAGS = [[{(x - 3, y - 1): v for y, r in enumerate(g.split('/')) for x, v in enumerate(r) if v != '.'} for g in q.split()] for q in ('rrr..../.wrrrr./...wwww rrrr./wwrr./.ww.. ..rrrr./wwrrwww', 'rr...../rrrw.../.wwrrrr rrr../.rrww/..ww. .rrr.../wwwrrrw', '...rrrr/.rrrww./rww.... .rr../rrrw./wwww. ..rrr../rrwwwww')]     # open, folded, lying
class Rag(Piece):                                    # a long scrap of the cloth: thrown, soon slowed by the air, folds and opens on its way down, lies, sinks away in 15 frames
    def __init__(s, *a, **k): super().__init__(*a, **k); s.swing = random.random() * 6
    def step(s):
        if not s.down: s.vx *= .9; s.vy *= .9; s.vu = max(-.8, s.vu * .93); s.x += math.sin(s.t * .32 + s.swing) * .55
        super().step()
    def draw(s, sc):
        if s.lie > 15 or s.t <= s.wait: return
        o, b, l = s.px; q = l if s.down else (o, b)[int(s.t * .17 + s.swing) % 2]; m = 1 if s.vx >= 0 else -1; low = max(y for _, y in q)
        px = {(x * m, y - low): 'w' if s.lie > 9 else c for (x, y), c in q.items() if not s.down or s.lie < 7 or (x + 3) * 2 > s.lie - 7 + (y == low) * 3 and (4 - x) * 2 > s.lie - 7}
        px and sc.put(Cell(px), s.x, s.y, lift=s.up, shadow=not s.down and s.up < 40, z=s.z)
def rags(c, x, y, up, n, power=1.4, way=0, wide=360, lift=1.0):       # few and long: about one for five asked, never more than three
    n = min(3, int(n * .2 + random.random())) if n else 0
    for i in range(n): a = math.radians(way + ((i + .5) / n - .5) * wide + random.uniform(-20, 20)); v = power * random.uniform(.7, 1.5); c.pieces.append(Rag(random.choice(RAGS), x + random.uniform(-3, 3), y + random.uniform(-2, 2), max(1, up + random.uniform(-4, 4)), math.cos(a) * v, math.sin(a) * v * .4, lift * random.uniform(.4, 1.5), g=.11, rest=15, bounce=0, z=-4))
OVER = ((0, 0, -8, 3, -14, 9, -12, 16), (0, 0, -7, 10, 2, 19, 12, 17), (0, 0, 8, 12, 'm', 12, 'L', 4), (0, 0, 10, 5, 'm', 4, 'L', -3), (0, 0, 12, 2, 'm', -2, 'L', 2), (0, 0, 9, -2, 'h', -6, 'm', -2), (0, 0, 5, -4, 'h', -9, 'h', -5), (0, 0, 0, -4, 2, -8, 6, -8))
UNDER = ((0, 0, -6, -4, -12, -6, -16, -3), (0, 0, -2, -8, 6, -10, 13, -7), (0, 0, 8, -9, 'm', -8, 'L', 0), (0, 0, 10, -4, 'm', 0, 'L', 7), (0, 0, 11, 0, 'm', 6, 'L', 9), (0, 0, 8, 3, 'h', 6, 'm', 5), (0, 0, 5, -1, 'h', 0, 'h', -4), (0, 0, 0, -4, 2, -8, 6, -8))
def crack(c, h, foe, j=0, over=8, wide=3.4, under=False, wait=0):     # his scarf's end j itself thrown after the blade: over his shoulder, through the foe, snaps, falls back to his neck; inked, twisted once, its tip torn in two
    t0 = c.t + wait - 1; L = min(38, max(20, abs(foe.x - h.x) + over)); M = h.mem; n = 8
    def d(sc, t):
        k = t - t0
        if k < 0 or k >= n or M is not h.mem: return
        M.setdefault('out', {})[j] = t + 2 if k < n - 1 else 0; f = h.f; q = [{'L': L, 'm': L * .68, 'h': L * .42}.get(v, v) for v in (UNDER if under else OVER)[k]]; px = {}; m = 90
        at = lambda u: tuple((1 - u) ** 3 * q[i] + 3 * u * (1 - u) ** 2 * q[i + 2] + 3 * u * u * (1 - u) * q[i + 4] + u ** 3 * q[i + 6] for i in (0, 1))
        for i in range(m + 1):
            u = i / m; x, y = at(u); a, b = at(max(0, u - .02)), at(min(1, u + .02)); l = math.hypot(b[0] - a[0], b[1] - a[1]) or 1; nx, ny = -(b[1] - a[1]) / l, (b[0] - a[0]) / l; w = wide * (.62 + .38 * math.sin(min(1, u * 1.15) * math.pi)) * (1 if abs(u - .5) > .05 else .6)
            for r in range(-round(w * 2), round(w * 2) + 1):
                v = r / 4
                if abs(v) > w / 2 or u > .86 and (abs(v + .3) < (u - .86) * 9 or v < 0 and u > .95): continue
                px[round(f * (x + nx * v)), -round(y + ny * v)] = 'w' if (v < -w * .12) == (u < .5) or abs(u - .5) < .05 else 'r'
        if px: sc.put(Cell(ink(px)), h.x - f, h.y + 1, lift=h.lift + 9, shadow=False, z=1.4 if k > 1 else -.6)
        if k == 3 and wide > 2.8: c.dust(h.x + f * L, foe.y, 2 + 2 * (wide > 3.3), f)              # the snap drives the dust out of the grass
        if k == 3: x, y = at(1); c.bit(h.x + f * x, h.y, h.lift + 9 + y, f * 1.6, 0, .6, .1, 5, 'Ws', drag=.9)
    c.each.append(d)
def shell(c, h, lv):                                 # an empty cowl keeps his place, stands a moment, then falls in on itself
    s = side(h.dir); px = {**turned(GRID['4' + s], h.dir), **turned(GRID[HOOD[lv] + s], h.dir)}; px = {q: 'k' if v == '_' else v for q, v in px.items() if v != '_' or -5 < q[0] < 4}
    for y in range(-3, 1): px.update({(x, y): 'w' if (x + y) % 5 else 'r' for x in range(-7, 6) if (x, y) not in px})
    px = {q: {'r': 'w', 'w': 'k'}.get(v, v) for q, v in ink(px).items() if q[1] < 2}; x0, y0, t0, f = h.x, h.y, c.t, h.f
    def d(sc, t):
        k = t - t0
        if k > 31: return
        m = max(.24, 1 - max(0, (k - 5) / 11) ** 2 * .8); out = {}; lean = f * (1 - m) * 9
        for (x, y), v in sorted(px.items(), key=lambda q: q[1] == 'w'): out[round(x * (1 + (1 - m) * .25) + lean * -y / 26), round(y * m)] = v        # flat, its folds win over the ink
        for q in [q for q in out if m < .5 and q[1] < -1 and 0 < math.sin(q[0] * .42 + q[1] * 1.1 + 1.5 * math.sin(q[0] * .23)) < .45]: out[q] = 'r'                  # the last of its red lies on top
        out = {q: v for q, v in out.items() if k < 20 or soft(q[0], q[1] * 2, 5) > (k - 20) / 12 or q[1] > -1 and k < 24}           # and it sinks into the grass in torn bits
        out and sc.put(Cell(ink({q: v for q, v in out.items() if v != 'k'}) if k > 15 else ink(out)), x0, y0, z=-.4)
    c.each.append(d)
    def fall():
        for k in range(17):
            if k == 15: rags(c, x0, y0, 4, 7, 1.6, lift=.9); c.dust(x0 - 5, y0, 3, -1); c.dust(x0 + 5, y0, 3, 1)
            yield
    c.go(fall())
def live(c, h, level):
    M = h.mem; t = h.t
    M['moves'] = abs(h.x - M.get('was_x', h.x)) > .8; M['was_x'] = h.x
    if level == 5:
        q = M.get('last'); E = [(h.x + p[0], h.y, -p[1] + h.lift) for p, v in (q.glow.items() if q else ()) if v == 'W'][:1] if h.dir in ('right', 'left') else []
        T = M.setdefault('eyes', []); T.append(E[0] if E else None); del T[:-11]
        def d(sc, t_, T=list(T)):
            for i, (a, b) in enumerate(zip(T, T[1:])):
                if h.c.sc.night and a and b and math.hypot(a[0] - b[0], a[2] - b[2]) > 1.6:
                    n = max(1, round(abs(a[0] - b[0])))
                    for j in range(n): sc.put(Cell({(0, 0): 'rrroooosss'[min(9, i)]}, True), lerp(a[0], b[0], j / n), a[1], lift=lerp(a[2], b[2], j / n), shadow=False, z=.35)
        M['trail'] = d
        if not any(getattr(g, 'who', None) is h for g in c.each):
            def g(sc, t_): h.mem['trail'](sc, t_) if 'trail' in h.mem and not h.hidden else None
            g.who = h; c.each.append(g)
def step(c, h, level, run):
    b = {'right': -1, 'left': 1}.get(h.dir, 0); k = h.mem['foot'] = 1 - h.mem.get('foot', 0); x = h.x + (b * (4 + level) if b else (2 * k - 1) * (5 + level)); y = h.y - (0 if b else 2 if h.dir == 'down' else -2); way = 180 if b < 0 else 0 if b > 0 else -90 if h.dir == 'down' else 90
    if level == 3 and run and b: c.burst('turf', x, y, 1, 3, 1.2, way, 60, lift=1.1, shape='leaf', rest=14, glow=False)
    if level > 3 and run: rags(c, x, y, 7, level - 3, .9, way, 100, lift=.8)
def rolled(c, h, level):
    at = (h.x, h.y + 1); h.mem['spun'] = h.t
    if level == 5: shell(c, h, 5)
    rags(c, *at, 8, (0, 0, 2, 4, 8, 4)[level], 1.2)
def struck(c, h, level, move):
    for e in h.mem.get('ends', []): e.kick = (-h.f * 2.2, -1.2)
def landed(c, h, level, move, foe):
    big = move in ('l3', 'heavy', 'heavy2'); f = h.f; x, up = foe.x, foe.high + foe.lift; odd = len(move) % 2 == 1
    for e in h.mem.get('ends', []): e.kick = (f * 4, -1.5)
    rags(c, x, foe.y, up, (0, 0, 1, 1, 2, 2)[level] + 4 * big, 1.2 + level * .15, 0 if f > 0 else 180, 120, lift=1.3)
    if level == 2: big and crack(c, h, foe, 0, 4, 2.6, odd)
    if level == 3: crack(c, h, foe, 0, 6 + 3 * big, 3, odd)
    if level > 3: crack(c, h, foe, 0, 7 + 3 * big, 3 + .4 * big, odd)
    if level == 4 and big or level == 5: crack(c, h, foe, 1, 8 + 4 * big, 3 + .5 * (level > 4), not odd, 3)
    if level == 5 and big: c.jolt = max(c.jolt, 4)
def turn_(h, i): h.act, h.i = 'spin', i % 4
def rise(c, h, level): yield from {2: rise2, 3: rise3, 4: rise4, 5: rise5}[level](c, h)
def rise2(c, h):                                     # the cloth comes off the ground round him, two turns, and lies down on his shoulders
    st = {'k': 0}; h.dir = 'down'
    def coil(front):
        def g(sc, m):
            k = st['k']
            if k > 1: return
            px = {}; head_ = 11 * ease(k * 1.05); tail = max(0, head_ - 8)
            for i in range(110):
                a = tail + (head_ - tail) * i / 110; q = a / 11; r = lerp(14, 9, q); A = a + math.pi * .8; s_ = math.sin(A)
                if (s_ > 0) != front: continue
                w = 1.5 * math.sin(min(1, i / 110 * 1.1 + .12) * math.pi)
                for v in range(-round(w), round(w) + 1): px[round(math.cos(A) * r), round(-1 - 12 * q + s_ * r * .36 + 1.1 * math.sin(a * 2.3 + k * 9) + v)] = 'w' if v > 0 or not front else 'r'
            if len(px) > 14: sc.put(Cell(ink(px)), m.x, m.y, shadow=False, z=.9 if front else .1)
        return g
    F, B = coil(True), coil(False); h.over += [F, B]
    for k in range(17):
        st['k'] = k / 16; turn_(h, 0 if k < 4 else (k - 4) // 3); k % 4 == 0 and (rags(c, h.x, h.y, 3, 1, 1.2), c.dust(h.x + (k % 8 - 4) * 2, h.y, 2, 1)); yield
    h.over.remove(F); h.over.remove(B); h.act, h.i = 'idle', 0; h.set_level(2); h.mem['sw'] = [0, -3, 0, -1.5]; [rags(c, h.x + f * 9, h.y, 9, 3, 1.5, 0 if f > 0 else 180, 80, lift=1.1) for f in (-1, 1)]; c.jolt = 2
    yield from h.stand(4)
def hand_(x, y): return ink({(x, y): 'o', (x + 1, y): 'o', (x, y + 1): 'u', (x + 1, y + 1): 'o'})
def rise3(c, h):                                     # head down, both hands at the cloth, over it in one pull; he looks up
    h.dir = 'down'; h.set_level(3); M = h.mem; top = {'y': 0}; M['mix'] = lambda x, y: y > top['y']
    for k in range(7): h.act, h.i = 'cleave', 2 if k > 1 else 3; top['y'] = 0; yield
    for k in range(7):
        q = ease(k / 6); top['y'] = lerp(-3, -26, q); h.act, h.i = 'cleave', 2 if k < 3 else 0 if k < 6 else 3; y = round(lerp(-6, -19, q)); w = round(9 - 3 * math.sin(q * math.pi * .5)); M['paint'] = lambda l, y=y, w=w: Look(l.body, l.behind, {**l.front, **hand_(-w, y), **hand_(w - 2, y)}, l.glow); yield
    M.pop('mix'); M.pop('paint'); h.act, h.i = 'idle', 0; c.jolt = 3; [rags(c, h.x + f * 9, h.y, 16, 4, 1.8, 0 if f > 0 else 180, 80, lift=1.1) for f in (-1, 1)]; [e.__setattr__('kick', (-6, -4)) for e in M.get('ends', [])]
    M['hood'] = '5'; c.dust(h.x - 6, h.y, 4, -1); c.dust(h.x + 6, h.y, 4, 1)
    yield; yield; M['hood'] = '4h'; yield; M.pop('hood'); yield from h.stand(3)
def rise4(c, h):                                     # one heavy cloth comes down out of the dark above, spread by the air, rocks, and lies down on him; its weight takes him to his knees
    h.dir = 'down'; st = {'k': 0.0}
    def cloth(sc, m):
        q = st['k']; W = lerp(9, 13, min(1, q * 1.6)); px = {}; tilt = math.sin(q * 7.5) * (1 - q) * .35; b_ = lerp(6.5, 4, q)
        for x in range(-14, 15):
            u = x / W
            if abs(u) > 1: continue
            top = -b_ * math.cos(u * 1.45) + tilt * x; low = 3 + .9 * math.sin(x * .6 + q * 6) + tilt * x + 3.2 * abs(u) ** 3 + (x * 7 % 5 == 1)
            for y in range(round(top), round(low) + 1): px[x, y] = 'w' if y > low - 1 or y > top + 2 and x - round((y - top) * (.35 if x > 0 else -.35)) in (-7, -2, 3) or u > .74 else 'r'
        sc.put(Cell(ink(px)), m.x + math.sin(q * 7.5) * (1 - q) * 5, m.y, lift=lerp(60, 19, q ** 1.15), shadow=False, z=.9)
        r = lerp(5, 12, q); sc.flat(Cell({(a, b): 'g' for a in range(-13, 14) for b in range(-4, 5) if (a / r) ** 2 + (b / r * 2.6) ** 2 < 1}), m.x, m.y)
    h.over.append(cloth)
    for k in range(13): st['k'] = k / 12; h.act, h.i = 'idle', 0; yield
    h.over.remove(cloth); h.set_level(4); h.mem['sw'] = [0, -6, 0, -2]; c.jolt = 4; [c.dust(h.x + f * 8, h.y, 4, f) for f in (-1, 1)]; rags(c, h.x, h.y, 10, 9, 1.8, lift=1.2)
    for k in range(6): h.act, h.i = 'cleave', 1 if k < 4 else 2; yield
    h.mem['sw'] = [0, -3, 0, -1]; h.act, h.i = 'cleave', 3; yield; yield
    yield from h.stand(3)
def rise5(c, h):                                     # the cloth closes: he is a black shape and nothing else; two eyes open in it; it lets go
    h.dir = 'down'; h.set_level(5); M = h.mem; st = {'k': 0.0, 'eye': 0}; M['mix'] = lambda x, y: st['k'] >= 1
    def paint(l):
        def dark(px): return {p: 'k' if soft(p[0], p[1], 4) * .5 + abs(p[1] + 14) / 28 < st['k'] * 1.6 - .1 or st['k'] >= 1 else v for p, v in px.items()} if st['k'] > 0 else px
        g = {}
        if st['eye']:
            for x in (-3, 1): g[x, -12], g[x + 1, -12] = 'W', 's'
            if st['eye'] > 2: g[-4, -12] = g[3, -12] = 's'
        return Look(dark(l.body), dark(l.behind), dark(l.front), g)
    M['paint'] = paint
    def gloom(sc, m): r = 30 * min(1, st['k']); sc.flat(Cell({(a, b): 'g' for a in range(-34, 35) for b in range(-14, 15) if math.hypot(a, b * 2.3) < r and kept(a, b, 1.5 - math.hypot(a, b * 2.3) / max(1, r) * 1.4)}), m.x, m.y)
    h.over.append(gloom)
    for k in range(9): st['k'] = (k + 1) / 9; h.act, h.i = 'idle', 0; k % 2 or rags(c, h.x + (-1) ** k * 24, h.y, 14, 1, 1, 0 if k % 4 else 180, 30); yield
    for k in range(7): st['eye'] = max(0, k - 2); yield
    h.over.remove(gloom); M.pop('mix'); M['sw'] = [0, -6, 0, -2]; c.jolt = 3; line_ = {'y': -27}; t0 = c.t
    M['paint'] = lambda l: Look(*({p: 'k' if p[1] > line_['y'] + 1.5 * math.sin(p[0] * 1.1) else v for p, v in part.items()} for part in (l.body, l.behind, l.front)), l.glow)       # the dark goes from the top down
    def peel(sc, t):                                 # it hangs off him in five thin rags, one lower than the other: each lets go, curls up and drops
        for i in range(5):
            k = t - t0 - (0, 2, 5, 6, 9)[i]
            if not 0 <= k < 15: continue
            f = (1, -1, -1, 1, -1)[i]; x, up = f * (7 + min(k, 7) * (1.2, 1.9, .9, 1.6, 1.2)[i]), 23 - i * 4 + min(k, 3) - max(0, k - 4) ** 2 * .22; a = math.pi / 2 - f * (1.1 - k * .02); n = max(3, 11 - k // 2); px = {}; y = 0; X = 0
            if up < 0: up = 0
            for j in range(n * 2): a += f * (.02 + min(k, 7) * .02) * (.4 + j / n) * (1 if j < n else -1.3); X += math.cos(a) * .5; y += math.sin(a) * .5; px[round(X), round(y)] = 'w'; px[round(X), round(y) + 1] = 'k' if j % 5 else 'w'
            if k > 11: px = {p: v for p, v in px.items() if (p[0] + p[1]) % 2 or k < 13}
            low = max(b for _, b in px); sc.put(Cell(ink(px) if k < 12 else px), h.x + x, h.y + 1, lift=max(up, low), shadow=False, z=.8)
    c.each.append(peel); [e.__setattr__('kick', (e.side * 6, -5)) for e in M.get('ends', [])]
    for k in range(9): line_['y'] = lerp(-27, 2, ((k + 1) / 9) ** 1.2); h.act, h.i = 'idle', 0; yield
    M.pop('paint'); M['sw'] = [0, -3, 0, -1]; yield from h.stand(3)
def cutaway(c):                                      # his cloth is drawn over the picture once, four frames: before it still the old picture, behind it already the new one
    t0 = c.t; old = c.sc.frames[-1].load(); W, H_ = c.sc.w, c.sc.h
    def d(sc, t):
        k = t - t0
        if not 0 <= k < 4: return
        px = {}
        for y in range(H_):
            e = (30, 78, 126, 170)[k] + round(4 * math.sin(y * .09 + k) - y * .12); w = 9 + round(3 * soft(y, k * 7, 3) * 2)
            for x in range(max(0, e - w), W): px[x, y] = BACK.get(old[x, y][:3], 'l') if x > e + 1 else 'k' if x in (e + 1, e - w) else 'w' if x > e - 3 or (x + y // 5 - e) % 5 == 0 else 'r'
        sc.over(Cell(px, True), 0, 0)
    c.each.append(d)
def startled(c, foe):                                # it has seen him: up on its legs, the sign over it
    t0 = c.t; foe.vu = 1.9; foe.lift = .1; mark = ink({(x, y): 'W' for x in (0, 1) for y in (-7, -6, -5, -4, -3, -1, 0)})
    c.each.append(lambda sc, t: sc.over(Cell(mark, True), foe.x, foe.y - 26 - foe.lift) if 0 <= t - t0 < 15 else None)
def lash_(c, foe, m, f):                             # it strikes him: the snap, the shove
    slashmark(c, m, -50 * f, 12); m.flash = 3; m.act, m.i, m.arc = 'hurt', 0, None; c.jolt = 4; c.stop = 2; c.burst('blood', m.x, m.y + 1, 12, 7, 2.2, 0 if f > 0 else 180, 100)
def seen_later():
    c = Field(); foe = Foe(c, 146, 62); far, near_ = 84, 56; m = Man(c, sys.modules[__name__], 3, 20, 62); lit = {'far': 0, 'near': 0, 'past': 0, 'without': 0}
    def lines(sc, t):
        for r, tone, k in ((far, 'g' if lit['past'] and not lit['without'] else 'W', 'far'), (near_, 'r', 'near'))[:1 if lit['without'] else 2]:
            px = {}; hot = t - lit[k] < 14 and lit[k] and t % 6 < 3
            for i in range(-62, 63):
                a = math.radians(180 + i)
                if (i + 200) % 9 < 5: x, y = round(math.cos(a) * r), round(math.sin(a) * r * .5); px[x, y] = px[x, y + 1] = 's' if hot else tone
            sc.flat(Cell(px, True), 146, 60)
    c.each.append(lines)
    def go():
        keys.say('Level 3: seen a third less far'); yield from m.stand(12); keys.stick(1); yield from m.go(42)
        lit['past'] = c.t; keys.say('Past the old line. It does not stir'); yield from m.go(26); lit['near'] = c.t; startled(c, foe); keys.stick(); keys.say('Only here he is seen'); yield from m.stand(5)
        foe.speed = 2.4; foe.way = lambda: (m.x + 24, m.y)
        while foe.x - m.x > 29: yield
        keys.tap('light'); keys.say('And the first blow is his'); yield from m.strike('l1', last=True, vx=2.2, stun=40); yield from m.stand(4); lit['without'] = 1
        cutaway(c); c.pieces.clear(); c.bits.clear(); m.set_level(1); m.x = 34; m.last = (34, 62); foe.x, foe.vx, foe.stunned, foe.way, foe.lift, foe.vu, foe.dir = 146, 0, 0, None, 0, 0, 'left'; keys.say('Without it'); keys.stick(1); yield from m.stand(3); yield from m.go(28)
        lit['far'] = c.t; startled(c, foe); keys.stick(); keys.say('Without it: seen from the old line'); foe.speed = 2.6; foe.way = lambda: (m.x + 15, m.y); yield from m.stand(8)
        while foe.x - m.x > 18: yield
        foe.way = None; foe.vx = -1.4; yield from m.stand(2); lash_(c, foe, m, -1)
        for k in range(9): m.x -= 1.6 * (1 - k / 9); yield
        yield from m.stand(12)
    return c.film(go(), n=164)
def blindfold(foe, t0):                              # one rag of his cloth wound aslant round its eye stalk and over the brow of its shell, knotted; its loose end whips as it swings
    end = End(1, 6, 2.0, 2.6, .55); end.free = True
    def g(s):
        f = s.f; k = s.c.t - t0; dip = 0 if s.stunned <= 0 else 1; px = {}
        for y in range(-22, -13):                     # round the stalk, drawn tight below, a fold hangs over its tip
            l, r = {-22: (5, 7), -21: (4, 8), -20: (4, 8), -19: (4, 9), -18: (5, 9), -17: (5, 8)}.get(y, (5, 8))
            for x in range(l, r + 1): px[x, y] = 'w' if (x + y) % 4 == 0 or x == r else 'r'
        for i in range(29):                           # down over the brow of the shell to its far side
            u = i / 28; x = lerp(7, -8, u); y = lerp(-14, -7, u) - 2.2 * math.sin(u * math.pi)
            for v in range(4 if .08 < u < .9 else 3): px[round(x), round(y) + v] = 'w' if v > 1 or i % 9 == 4 else 'r'
        px = ink({(x * f, y + dip): v for (x, y), v in px.items()}); wild = s.stunned <= 0 and k > 6
        end.out = -f; end.kick = (end.kick[0] + (-f * 1.6 if wild and k % 9 < 3 else 0), end.kick[1] - (1.2 if wild and k % 9 < 3 else 0))
        tail = ink(end.tick(5 * f, -17 + dip, k * 1.6, s.vx, 0, -1).px()); return {**tail, **px}
    return g
def roll_keys(frames, at):                           # the strip knows light and heavy: the roll key stands in the picture's corner, lit from its press on
    for i, im in enumerate(frames):
        on = any(a <= i < a + 8 for a in at); w = keys.width('roll') + 6; im.paste(RGB['W'] if on else RGB['n'], (2, 2, 2 + w, 11))
        if not on: im.paste(RGB['k'], (3, 3, 1 + w, 10))
        keys.write(im, 5, 4, 'roll', RGB['k'] if on else RGB['y'])
    return frames
def blind_roll():
    c = Field(); S = sys.modules[__name__]; m = Man(c, S, 5, 38, 62); foe = Foe(c, 94, 62); at = []
    def pass_through(wild):                          # the same roll both times: it comes, he presses, he is through it
        foe.speed = .9; foe.way = lambda: (m.x, m.y)
        while foe.x - m.x > 34: yield
        keys.stick(1); at.append(len(c.sc.frames)); done = False; foe.way = None
        for _ in m.roll(58, 14):
            if wild and not done and m.x > foe.x - 2: done = True; foe.over.append(blindfold(foe, c.t)); foe.shake = 1; rags(c, foe.x, foe.y, 16, 5, 1.4, lift=1.2); keys.say('It has his cloth over its eye'); c.stop = 2
            yield
        keys.stick(); m.dir = 'left'
    def go():
        keys.say('Level 5: a roll through a foe'); yield from m.stand(8, 'right'); yield from pass_through(True); foe.shake = 0; keys.say('It swings wild for a second')
        foe.hits_ = 0
        def wild():
            for f, n in ((-1, 9), (1, 5), (-1, 11), (1, 4), (-1, 9)):
                foe.dir = 'left' if f < 0 else 'right'
                for k in range(n):
                    if foe.stunned > 0: return
                    if k == 2 and f < 0: foe.vx = 1.2 * f if not foe.hits_ else 0; foe.hits_ = 1; foe.vu = 1.1; foe.lift = .1; slashmark(c, type('At', (), dict(x=foe.x + f * 17, y=foe.y, high=8, lift=0))(), -50 * f, 11)
                    foe.steps += 1; yield
        c.go(wild()); yield from m.stand(14, 'left')
        if m.x - foe.x > 21: keys.stick(-1); yield from m.go(foe.x + 20 - m.x); keys.stick()
        keys.tap('heavy'); keys.say('His blow is free'); yield from m.strike('heavy', last=True, vx=2, stun=34); yield from m.stand(8)
        cutaway(c); foe.over.clear(); c.pieces.clear(); c.bits.clear(); m.set_level(4); m.x = 38; m.last = (38, 62); foe.x, foe.vx, foe.vu, foe.lift, foe.stunned, foe.dir, foe.way = 84, 0, 0, 0, 0, 'left', None; keys.say('Without it, level 4: the same roll'); yield from m.stand(15, 'right'); yield from pass_through(False)
        keys.say('It turns and strikes'); foe.dir = 'right'; foe.speed = 3; foe.way = lambda: (m.x - 15, m.y); yield from m.stand(3)
        while m.x - foe.x > 18: yield
        foe.way = None; foe.vx = 1.4; lash_(c, foe, m, 1)
        for k in range(9): m.x += 1.4 * (1 - k / 9); yield
        yield from m.stand(12)
    return roll_keys(c.film(go(), n=170), at)
PASSIVES = {3: seen_later, 5: blind_roll}
