# road.py: The Long Road. his load tells how far he came: 2 a bedroll slung across, 3 a carrying frame with rope and cup, 4 firewood and a
# lantern on a bent pole, 5 all of it roped under one patched cover. the load is one mass on a spring, late and heavy; what hangs has its own weight.
from him import *
from stage import heart
def grid(x0, y0, text): return {(x0 + i, y0 + j): c for j, r in enumerate(text.strip('\n').split('\n')) for i, c in enumerate(r) if c not in '. '}
def flip(px): return {(-1 - x, y): c for (x, y), c in px.items()}
def move(px, dx, dy): return {(x + dx, y + dy): c for (x, y), c in px.items()}
def seen(fr):                                        # the side he shows on this very frame (a spin turns him inside one strip)
    if fr.act in ('roll', 'idle', 'walk', 'run', 'carry', 'hurt'): return fr.dir
    face = [x for (x, y), a in fr.part.items() if a == 'face' and fr.px[x, y] in 'oW']; eyes = [x for (x, y), c in fr.px.items() if c == 'W' and y <= fr.neck[1]]
    if len(face) < 6: return 'up'
    if len(eyes) >= 2 and max(eyes) - min(eyes) >= 4: return 'down'
    return 'right' if sum(face) / len(face) > (fr.head[0] + fr.head[1]) / 2 else 'left'
# all art below: x from his middle, y from the first row of his cloth (up -11, else -10)
def capsule(cx, cy, ang, half, wide, cap):           # a bedroll at an angle: lit above, two straps, the near end shows its turns
    a = math.radians(ang); u, v = math.cos(a), math.sin(a); px = {}
    for x in range(-13, 14):
        for y in range(-13, 14):
            p, q = x * u + y * v, -x * v + y * u
            if abs(p) > half + .3 or abs(q) > wide - (.8 if abs(p) > half - .7 else 0): continue
            c = 'b' if q * (1 if u >= 0 else -1) < -wide * .3 else 'n'
            if abs(abs(p) - half * .45) < .75: c = 'o' if c == 'b' else 'u'
            if cap and p * cap > half - 1.6: c = 'y' if abs(q) > wide - 1.6 or abs(p) > half - .6 else 'n'
            px[cx + x, cy + y] = c
    return px
ROLL2 = dict(up=capsule(0, 4, 37, 8.6, 2.6, 1), down=capsule(1, -1, -38, 11.6, 3.1, 1), right=capsule(-6, 1, 100, 6.2, 2.8, 1), left=flip(capsule(-6, 1, 100, 6.2, 2.8, -1)))
ROLL_UP = '''
.bbbwbbbbbbwbbbbn.
ybbbubbbbbbubbbbnn
ybnnunnnnnnunnnnnn
ynnnwnnnnnnwnnnnnn
.nnnwnnnnnnwnnnnn.'''
PACK_UP = {**grid(-7, -8, 'ou..........\nou..........uw\nou..........uw'), **grid(-9, -6, ROLL_UP), **grid(-8, -1, '''
.kkkkkkkkkkkkkk.
.ouuuuuuuuuuuuw.
..ouuuuuuuuuww..
..owuuuuuuuwww..
...kkwwsowwkk...
....wwkkkwww....''')}
PACK_DOWN = grid(-10, -15, '''
..oo................
..ou............uu..
..ou............uw..
..ou......bbbbbbbuy.
..obbbbbubbbbbbbunny
.bbbbbbbunnnnnnnunny
yybbunnnunnnnnnnunnn
ynnnunnnunnnnnnnwnn.
ynnnunnnn........w..
.nnnwu..........uw..
..ouuu..........uww.
.ouuuw..........uww.
.ouuuw..........uww.
.ouuuw..........uuww
.ouuuw..........uuww
..ouuw..........uuww
..ouuw..........uuw.
..owuw..........www.
...www..........ww..''')
PACK_DOWN.update({(x, y): 'w' for x in range(-6, 7) for y in range(-8, 2) if (x, y) not in PACK_DOWN})
PACK_SIDE = grid(-15, -13, '''
.......ou......
.......ou......
..bbbb.ou......
.bbnnnbou......
bbnbbnnbu......
bnnbnnnnu......
bnnnnnnnuw.....
.nnnnnnuu......
..kkkkkkkou....
.ouuuuuuuuwu...
.ouuuuuuuuuw...
.ouuuuuuuuuwu..
..ouuuuuuuuww..
..kkkkkkkkkkw..
..ouuuuuuuuww..
...ouuuuuuuww..
...wwwwwwwww...''')
COIL = grid(-2, 0, '''
.so..
s.koo
okkou
okkou
uokou
.uou.
..u..''')
CUP = grid(-2, 0, 'WyyyW\nyWybn\n.yybb\n.ybn.')
def wood(sticks, ties):                              # branches cut for the night, two px thick, no two the same length, tied twice
    px = {}
    for x0, x1, y0, y1, lit_ in sticks:
        for x in range(x0, x1 + 1):
            y = round(lerp(y0, y1, (x - x0) / (x1 - x0))); cutend = x == (x0 if lit_ else x1); px[x, y] = 's' if cutend else 'o' if lit_ and x % 7 else 'u'; px[x, y + 1] = 'o' if cutend else 'w'
    for x in ties:
        ys = [y for a, y in px if a == x]
        for y in range(min(ys), max(ys) + 1): px[x, y] = 'k' if y % 3 == 0 else 'w'
    return px
WOOD_UP = {**wood([(-3, 10, -13, -15, 0), (-6, 8, -11, -13, 1), (-4, 10, -9, -10, 0), (-7, 7, -7, -8, 1)], (-1, 5)), (9, -16): 'u', (10, -17): 'u', (-5, -12): 'u'}
WOOD_DOWN = {**wood([(-10, 3, -18, -17, 1), (-12, 5, -16, -15, 0), (-11, 4, -15, -13, 1)], (-7, 1)), (-10, -17): 'u'}
WOOD_SIDE = {**wood([(-16, -8, -16, -14, 1), (-15, -7, -14, -13, 1), (-17, -8, -12, -11, 1)], (-10,)), (-15, -17): 'u'}
LAMP = grid(-3, 0, '''
..kk..
.wuuw.
wuuuuw
.sWso.
.WWso.
.sWso.
.ssoo.
wuuuww''')
def ridge(pts):                                      # through points: x -> y
    out = {}
    for (a, b), (c, d) in zip(pts, pts[1:]):
        for x in range(a, c + 1): t = (x - a) / (c - a); out[x] = round(lerp(b, d, t * t * (3 - 2 * t)))
    return out
def way(x0, y0, x1, y1, bow=0): n = max(abs(x1 - x0), abs(y1 - y0)); return [(round(lerp(x0, x1, i / n) + bow * math.sin(i / n * math.pi)), round(lerp(y0, y1, i / n))) for i in range(n + 1)]
RED = grid(0, 0, 'rrrrr\nrrrrw\nrrrrw\nrrrww')
def lit(px, rows): px.update({q: c for q, c in rows.items() if q in px}); return px
def roof(l, r, top, eave, ropes, patches=(), seams=()):    # an oilcloth thrown over the whole load: a leaning ridge, sides that fall and flare out to a torn eave
    ys = {}; px = {}; T = ridge(top); lo, hi = min(T), max(T)
    for x in range(l, r + 1):
        t = T[min(hi, max(lo, x))] + (max(0, lo - x) + max(0, x - hi)) * 3; e = eave[(x - l) % len(eave)]; ys[x] = t
        for y in range(t, e + 1):
            fold = math.sin(x * 1.15 + y * .12 * (1 if x > 0 else -1) + 1) * .5 * min(1, max(0, (y - t) / 9)); k = (x - l) / (r - l) * 1.5 + (y - t) / 30 + fold; px[x, y] = 'u' if k < .72 or (y - t < 2 and x < hi - 1) else 'w'
        if x < hi - 2: px[x, t] = 'o'
    for a in seams: px.update({q: 'w' if px[q] != 'w' else 'k' for q in a if q in px})
    for a in ropes:
        for x, y in a:
            if (x, y) in px: px[x, y] = 's' if px[x, y] in 'ou' else 'o'; px.update({(x, y + 1): 'k'} if px.get((x, y + 1)) in ('u', 'w') and abs(a[0][0] - a[-1][0]) > 12 else {})
        for x, y in (a[0], a[-1]): [px.pop((x + (d if x < 0 else -d), y + e), None) for d, e in ((0, 0), (0, -1), (0, 1), (1, 0))]
    for q in patches: lit(px, q)
    return px
EAVE = [0, 1, 3, 2, 1, 2, 2, 3, 3, 2, 0, 1, 2, 3, 3, 1, 2, 3, 3, 2, 1, 2, 0]
BLUE = grid(0, 0, 'bbbbbn\nbbbbnn\nbbbnnn\nbbnnnn')
COVER_UP = roof(-11, 10, [(-9, -8), (-5, -10), (0, -12), (4, -14), (8, -13)], EAVE, [way(-11, -3, 10, -4, 0), way(4, -14, 7, 5, -2)], [move(RED, -8, -1), move(BLUE, -3, -10)])
COVER_DOWN = move(flip(roof(-11, 11, [(-9, -9), (-5, -10), (0, -11), (4, -13), (8, -12)], [y for y in EAVE], [way(-12, -1, 11, -2, 0), way(6, -14, 7, 5, 1)])), 0, -4)
COVER_DOWN = {(x, y): ('u' if c == 'w' and x < -8 and y > -17 else 'w' if c in 'uo' and x > 6 and y > -13 else c) for (x, y), c in COVER_DOWN.items()}
# from the side: tall and flat, two ropes bite into it, its foot is torn. (from, to) a row, from his back outward, top row first
TALL = ((-5, -2), (-8, -1), (-10, -1), (-12, -1), (-13, -2), (-13, -2), (-12, -2), (-13, -2), (-13, -2), (-13, -2), (-13, -2), (-13, -2), (-13, -2), (-12, -2), (-13, -2), (-14, -2), (-14, -2), (-14, -2), (-13, -2), (-13, -2))
def bundle(m):                                       # m 1: he looks right, -1: left. lit from the upper left whichever way
    px = {}; top = -17
    for j, (a, b) in enumerate(TALL):
        xs = [x if m > 0 else -1 - x for x in range(a, b + 1)]; lo, hi = min(xs), max(xs); cut_ = (.62 if m > 0 else .56) - j * .008 + math.sin(j * .55) * .09
        for x in xs:
            u = (x - lo) / max(1, hi - lo); tie = j in (6, 13)
            if j == len(TALL) - 1 and x % 4 == 1 or j == len(TALL) - 2 and x % 8 == 1: continue
            c = 'w' if u > cut_ else 'u'
            if x == lo and j < 16 and not tie or j == 0 and u < .7 or j == 1 and x < lo + 3: c = 'o'
            if tie: c = 's' if u < .55 else 'o'
            if j in (7, 14) and c == 'u' and x % 3: c = 'w'
            px[x, top + j] = c
    return lit(px, move(RED, -11 if m > 0 else 6, top + 9))
COVER_SIDE, COVER_LEFT = bundle(1), bundle(-1)
POT = grid(-3, 0, '.uuuu.\nu....u\nnnnnnn\nybnnnk\nbnnnnk\n.nnnk.')
'''the load'''
def nape(fr): return (fr.neck[0], -10) if fr.act == 'roll' and fr.dir in ('right', 'left') else fr.neck      # crouched at either end of the roll the red row lies too low
def spring(h, fr, level):                            # lean: px its top hangs over; bob: px it sits low; both late. shown: what is drawn, never more than a px a frame against him
    m = h.mem; v = seen(fr); ny = nape(fr)[1]; s = m.setdefault('s', dict(lean=0, lv=0, bob=0, bv=0, ny=ny, view=v, vx=0, vy=0, shown=0, slow=0))
    if s['view'] != v:
        s['lv'] += {2: .8, 3: 1.1, 4: 1.3, 5: 1.5}[level] * (1 if v in ('left', 'up') else -1); s['view'] = v
        for q in m.values():                         # turned: what hangs comes round after him
            if isinstance(q, Hang): q.p = None; q.late = (1.5 if v in ('left', 'up') else -1.5, 0)
    soft_ = {2: .5, 3: .8, 4: 1, 5: 1.25}[level]; ax, ay = h.vx - s['vx'], h.vy - s['vy']; s['vx'], s['vy'] = h.vx, h.vy
    sway = math.sin(h.i / 6 * math.tau) * .9 * soft_ if h.act in ('walk', 'run', 'carry') and v in ('up', 'down') else 0
    s['lv'] += (sway - h.vx * .16 * soft_ - s['lean']) * .16 - ax * .28 * soft_; s['lv'] *= .8; s['lean'] = max(-3, min(3, s['lean'] + s['lv']))
    drop = ny - s['ny']; s['ny'] = ny; s['bv'] = max(-.9, min(.9, s['bv'] - s['bob'] * .2)); s['bob'] = max(-2, min(2, s['bob'] - drop * .75 + s['bv'])); s['bv'] *= .72
    s['shown'] += max(-1, min(1, round(s['bob']) - s['shown'])); s['slow'] += max(-1, min(1, s['lean'] - s['slow'])); return s
def shear(px, lean, foot): return {(x + round(lean * max(0, foot - y) / 18), y): c for (x, y), c in px.items()}
class Hang:                                          # a thing on a cord: its own weight, late, heavy
    def __init__(s, cord, g=.42, damp=.93): s.cord, s.g, s.damp, s.p, s.v, s.late = cord, g, damp, None, [0, 0], (0, 0)
    def tick(s, x, y):
        if s.p is None or math.hypot(s.p[0] - x, s.p[1] - y) > s.cord + 14: s.p, s.v, s.late = [x, y + s.cord], [*s.late], (0, 0)
        s.v = [s.v[0] * s.damp, s.v[1] * s.damp + s.g]; a, b = s.p[0] + s.v[0], s.p[1] + s.v[1]; d = math.hypot(a - x, b - y) or 1
        if d > s.cord or b < y + s.cord * .3: a, b = x + (a - x) / d * s.cord, y + (b - y) / d * s.cord
        b = max(b, y + s.cord * .35); s.v = [a - s.p[0], b - s.p[1]]; s.p = [a, b]; return a - x, b - y
def quarter(px, a):                                  # a hanging thing turned by a radians about its loop
    u, v = math.cos(a), math.sin(a); out = {}
    for x in range(-11, 12):
        for y in range(-11, 12):
            q = px.get((round(x * u + y * v), round(-x * v + y * u)))
            if q: out[x, y] = q
    return out
FLING = (15, 50, 92, 126, 146, 150, 138, 112, 74, 34, 2, -18, -24, -14, -4)      # degrees back from hanging, two ticks a step: he goes forward, it goes up behind him and falls through
def fling(h, name, power): h.mem['fling'] = (h.c.t, power, name)
def hung(h, name, ax, ay, cord, px, tone='u', out_=-1):      # at his px ax, ay hangs px (its 0, 0 the loop) on a cord; out_: the side away from him
    H = h.mem.setdefault(name, Hang(cord)); fl = h.mem.get('fling'); k = h.c.t - fl[0] if fl and fl[2] == name else 99
    if h.mem.get('wink') == h.c.t: q = min((p for p, c in px.items() if c not in 'k' and p[1] > 0), key=lambda p: p[0] + p[1]); px = {**px, q: 'W'}      # it knocks: its rim catches the light once
    if 0 <= k < len(FLING):
        a = math.radians(FLING[k] * fl[1]); r = cord + (1 + 4 * fl[1]) * max(0, math.sin(a)); dx, dy = math.sin(a) * r * out_, math.cos(a) * r; px = quarter(px, -a * out_); H.p, H.v = [h.x + ax + dx, h.y + ay - h.lift + dy], [-.5 * out_, 0]
        h.mem.setdefault('trail', []).append((h.c.t, h.x + ax + math.sin(a) * (r + 4) * out_, h.y, -(ay + math.cos(a) * (r + 4))))
    else: dx, dy = H.tick(h.x + ax, h.y + ay - h.lift)
    n = max(1, round(math.hypot(dx, dy))); out = {(round(ax + dx * i / n), round(ay + dy * i / n)): tone for i in range(n)}
    out.update(move(px, round(ax + dx), round(ay + dy))); h.mem['at_' + name] = (ax + dx, ay + dy); return out
def tied(h, fr, level):                              # all he carries, behind him or over him, inked, and the side he shows
    v = seen(fr); s = spring(h, fr, level); cx = math.floor((fr.head[0] + fr.head[1]) / 2 + .5) if v in ('up', 'down') else fr.head[0] + 6 if v == 'right' else fr.head[1] - 5; ny = nape(fr)[1]; oy = ny + s['shown'] + h.mem.get('low', 0); L = s['slow']; out_ = -1 if v in ('right', 'up') else 1
    def at(px): return move(shear(px, L, 6), cx, oy)
    def spot(x, y): return cx + x + round(L * max(0, 6 - y) / 18), oy + y
    side = v in ('right', 'left'); m = 1 if v != 'left' else -1; far, near_ = {}, {}
    if level == 2:
        out = ink(at(ROLL2[v]))
        if v == 'down': x, y = spot(-8, 6); out.update(ink(hung(h, 'cord', x, y, 2, {(0, 0): 's', (0, 1): 'o', (-1, 1): 'u'}, 'o')))      # the loose end of its cord
        return out, v
    base = PACK_UP if v == 'up' else PACK_DOWN if v == 'down' else PACK_SIDE if v == 'right' else flip(PACK_SIDE)
    if h.mem.get('noroll') and side: base = {q: c for q, c in base.items() if q[1] > -6 or c in 'ou'}
    X = lambda x: x if m > 0 else -1 - x
    load = at(base)
    if v == 'up': coil, cup, pot, lamp, pole = (8, -1), (-9, 0), (8, 3), (-10, -11), [(-6, -7), (-7, -12), (-10, -12)]
    elif v == 'down': coil, cup, pot, lamp, pole = (-10, -3), (9, -5), (-9, 1), (9, -16), [(7, -12), (8, -17), (9, -17)]
    else: coil, cup, pot, lamp, pole = (-9, -3), (-9, -3), (-11, 3), (-14, -11), [(-8, -11), (-11, -15), (-14, -12)]
    lampion = {}
    if level >= 4:
        for a, b in list(zip(pole, pole[1:]))[level == 5 or v == 'left':]:
            n = max(abs(b[0] - a[0]), abs(b[1] - a[1]))
            for i in range(n + 1): x, y = spot(X(round(lerp(a[0], b[0], i / n))), round(lerp(a[1], b[1], i / n))); lampion[x, y] = 'o'; lampion.setdefault((x, y + 1), 'u')
        lx, ly = spot(X(lamp[0]), lamp[1]); far.update(lampion if v != 'left' else {}); lampion = hung(h, 'lamp', lx, ly, 2, LAMP, 'k', out_) if v != 'left' else {**lampion, **hung(h, 'lamp', lx, ly, 2, LAMP, 'k', out_)}
        if v == 'right': far.update(lampion); lampion = {}
    if level == 3 and v != 'right': x, y = spot(X(cup[0]), cup[1]); near_.update(hung(h, 'cup', x, y, 3, CUP, 'o', out_))
    if level in (3, 4) and v != 'left': x, y = spot(X(coil[0]), coil[1]); near_.update(hung(h, 'coil', x, y, 1, COIL, 'u'))
    top = {}
    if level == 5: far.update({(spot(X(x), y)): c for (x, y), c in dict(up={(5, -16): 'o', (5, -15): 'u', (6, -15): 'u', (6, -16): 'o'}, down={(-6, -18): 'o', (-7, -18): 'o', (-6, -17): 'u', (-7, -17): 'o'}).get(v, {}).items()})
    if level == 4: wd = at(dict(up=WOOD_UP, down=WOOD_DOWN, right=WOOD_SIDE, left=flip(WOOD_SIDE))[v]); (top if v != 'down' else far).update(wd)
    if level == 5:
        x, y = spot(X(pot[0]), pot[1]); y = min(y, fr.feet - 8); load = {**ink(hung(h, 'pot', x, y, 2, POT, 'u', out_)), **load} if v in ('down', 'left') else {**ink(load), **ink(hung(h, 'pot', x, y, 2, POT, 'u', out_))}
        top.update(at(dict(up=COVER_UP, down=COVER_DOWN, right=COVER_SIDE, left=COVER_LEFT)[v]))
    if h.mem.get('dark'): lampion = {q: 'n' if c in 'sW' else c for q, c in lampion.items()}
    out = ink(far) if far else {}
    for q in (load, near_, top, lampion): out.update(ink(q)) if q else None
    return out, v
def shine(h, look):                                  # by night the glass keeps its light and lies on what is near it
    a = h.mem.get('at_lamp')
    if a is None or h.mem.get('dark') or not h.c.sc.night: return look
    r = 6.5 if h.level == 4 else 8; look.glow = {q: c for q, c in {**look.behind, **look.body, **look.front}.items() if c != 'k' and math.hypot(q[0] - a[0], q[1] - a[1] - 4) < r and kept(q[0] + 40, q[1] + 40, 1.9 - 1.5 * math.hypot(q[0] - a[0], q[1] - a[1] - 4) / r)}
    return look
# what the road does to the man: tears in the hem {px from his middle: how deep}
TEAR = {2: {-4: 1}, 3: {-4: 2, 2: 1}, 4: {-5: 2, -1: 3, 3: 2}, 5: {-5: 3, -2: 2, 1: 4, 4: 2, -4: 1, 2: 2}}
SIDE_TEAR = {3: {-3: 2}, 4: {-3: 3, -4: 1}, 5: {-4: 1, -3: 3}}
def wear(h, fr, level, v):                           # 2 the cord over his chest; 3 two broad straps, his hands bound in cloth; 4 the belt that joins them, bound shins; 5 the load's own rope round his waist, the hem in rags
    b = dict(fr.px); P = fr.part; ny = nape(fr)[1]; cx = math.floor((fr.head[0] + fr.head[1]) / 2 + .5); on = lambda q: P.get(q) in ('tunic', 'cloth') and b[q] != 'k'
    def lay(q, c):
        if on(q): b[q] = c
    if v == 'down':
        if level == 2:
            for j in range(-1, 7):
                x = cx + 3 - round(j * 1.15); lay((x, ny + j), 's'); lay((x - 1, ny + j), 'o'); lay((x - 2, ny + j), 'w')
        else:
            for j in range(4):                       # over the shoulders and in to the breastbone: a harness, no bare arms
                a = -5 + (j + 1) // 2; lay((cx + a, ny + j), 's'); lay((cx + a + 1, ny + j), 'w'); lay((cx - 1 - a, ny + j), 's'); lay((cx - 2 - a, ny + j), 'w')
            if level == 3: [lay((cx + x, ny + 4), 'o' if x in (-1, 0) else 'u') for x in (-3, -2, -1, 0, 1, 2)]
        if level == 4: [lay((cx + x, ny + 4), 's' if x in (-1, 0) else 'o') for x in range(-5, 5)]; [lay((cx + x, ny + 5), 'w') for x in range(-5, 5)]
        if level == 5:
            for x in range(-7, 7): lay((cx + x, ny + 4), 's' if x % 3 else 'o'); lay((cx + x, ny + 5), 'o' if x % 3 else 'w')
            lay((cx + 2, ny + 6), 's'); lay((cx + 2, ny + 7), 'o')
    elif v != 'up':
        f = 1 if v == 'right' else -1; X = lambda x: fr.head[0] + 6 + x if f > 0 else fr.head[1] - 6 - x
        for x, y in ((1, 1), (1, 2), (0, 3), (0, 4)) if level == 2 else ((1, 1), (1, 2), (1, 3), (0, 4), (2, 1)): lay((X(x), ny + y), 'o')
        if level == 4: [lay((X(x), ny + 5), 's' if x == 1 else 'o') for x in range(-1, 4)]
        if level == 5: [(lay((X(x), ny + 5), 's' if x % 3 else 'o'), lay((X(x), ny + 6), 'o' if x % 3 else 'w')) for x in range(-5, 5)]
    if level >= 3 and fr.act != 'roll':
        hd = [q for q, a in P.items() if a == 'hand']
        for q in hd:
            if (q[0] + 1, q[1]) in hd and q[0] < cx or (q[0] - 1, q[1]) in hd and q[0] >= cx or q[1] == min(y for _, y in hd): b[q] = 's'
    if level >= 4:
        for q, a in P.items():
            if a == 'leg' and b[q] in 'uw' and q[1] == fr.feet - 2: b[q] = 's' if b[q] == 'u' else 'o'
    foot = {}
    for (x, y), a in P.items():
        if a == 'cloth' and y > ny + 3: foot[x] = max(foot.get(x, -99), y)
    for x, d in (TEAR if v == 'up' else SIDE_TEAR if v != 'down' else {}).get(level, {}).items():
        x = cx + (x if v != 'left' else -x)
        if x in foot:
            for y in range(foot[x] - d + 1, foot[x] + 1): b[x, y] = 'k'
            for a in (-1, 1): b.update({(x + a, foot[x] - d + 1): 'w'} if b.get((x + a, foot[x] - d + 1)) == 'r' else {})
    return b
def dress(h, fr, level):
    return worn(h, fr, level) if fr.roll or level < 4 else shine(h, worn(h, fr, level))
def worn(h, fr, level):
    if fr.roll: return tumbled(h, fr, level)
    h.mem.pop('roll', None); v = seen(fr); body = wear(h, fr, level, v)
    if h.mem.get('bare'): return Look(body)
    out, v = tied(h, fr, level)
    if v == 'up': return Look(body, front=out)
    if v == 'down': return Look(body, out)
    lo = {q for q in out if q in body and fr.part[q] == 'cloth' and (q[0] < fr.neck[0] - 2 if v == 'right' else q[0] > fr.neck[0] + 2)}
    return Look({q: c for q, c in body.items() if q not in lo}, out)
# x, y the packed load's middle in his px, deg its turn, 1 when it is over him; frame by frame of the tumble
TURN = dict(right={1: (-7, -12, 35, 0), 2: (0, -16, 95, 0), 3: (8, -11, 165, 0), 4: (6, -5, 230, 0), 5: (-7, -6, 330, 0), 6: (-9, -9, 350, 0), 7: (-9, -11, 360, 0)},
    down={1: (0, -18, 40, 0), 2: (0, -13, 90, 1), 3: (0, -8, 135, 1), 4: (1, -9, 180, 1), 5: (4, -11, 190, 0), 6: (4, -12, 262, 0), 7: (2, -14, 350, 0)},
    up={1: (-3, -17, -10, 0), 2: (-5, -15, -80, 0), 3: (-5, -13, -98, 0), 4: (-5, -11, -170, 0), 5: (-3, -10, -190, 0), 6: (0, -7, -290, 1), 7: (0, -6, -340, 1)})
MASS = {2: (6.4, 2.9), 3: (6.6, 5.4), 4: (7.2, 5.8), 5: (8.6, 7.6)}
def packed(level, deg):                              # the load in the roll: one tight mass, turned about its middle, lit from the upper left whatever its turn
    A, B = MASS[level]; a = math.radians(deg); u, v = math.cos(a), math.sin(a); px = {}; R = math.ceil(A) + 4
    for x in range(-R, R + 1):
        for y in range(-R, R + 1):
            p, q = x * u + y * v, -x * v + y * u; d = (abs(p) / A) ** 3 + (abs(q) / B) ** 3; l = (x + y * 1.3) / (A + B)
            if level == 4 and 1 < q + B < 4.6 and A - 2 < abs(p) < A + (3.4 if q + B > 2.8 else 2): px[x, y] = 's' if abs(p) > A + 1.6 else 'o' if q + B < 2.8 else 'w'
            if d > 1: continue
            if level == 2: c = 'o' if abs(abs(p) - 3) < .7 else 'b' if l < 0 else 'n'
            elif level == 5: c = 'r' if 2 < p < 6.4 and -1 < q < 3.6 else 'b' if -6 < p < -1.4 and -6 < q < -2.4 else 'o' if l < -.62 and d > .5 else 'u' if l < -.02 else 'w'
            else: c = ('b' if l < 0 else 'n') if q < -B * .25 else 'o' if l < -.5 else 'u' if l < .22 else 'w'
            if level > 2 and (abs(p - .4) < .6 or abs(q - .6) < .55) and c not in 'r': c = ('s' if l < 0 else 'o') if level == 5 else 'w' if c in 'uyb' else 'k'
            px[x, y] = c
    return px
def tumbled(h, fr, level):
    d = fr.dir if fr.dir in TURN else 'right'; x, y, deg, over = TURN[d][fr.i]; m = h.mem; s = spring(h, fr, level); s['lean'] = s['bob'] = 0
    if fr.dir == 'left': x, deg = -1 - x, -deg
    was = m.get('roll'); now = [x, y] if was is None or was[2] != fr.dir else [lerp(was[0], x, .7), lerp(was[1], y, .7)]; m['roll'] = [*now, fr.dir]
    for q in m.values():
        if isinstance(q, Hang): q.p = None; q.late = (h.vx * .7, h.vy * .5 - .5)
    A, B = MASS[level]; low = min(0, 1 - B - now[1]); px = ink(move(packed(level, deg), round(now[0]), round(now[1] + low)))
    him = {q: 'u' if c == 's' and d != 'right' else c for q, c in fr.px.items()}      # head over heels his pale soles read as eyes under a helmet: worn brown
    return Look(him, front=px) if over else Look(him, px)
'''what he sheds'''                                  # small drawn lumps with a dark side: they fly, fall, lie and sink into the grass
LUMP = dict(clod=('.uw|uwk', 'uu.|wwk|.k.', '.u.|uwk'), turf=('g.g|gg.|.wk', '.g.|ggg|.k.'), straw=('sss..|.ooou', '..ss|.so.|ou..', 'ss..|.os.|..ou'), ember=('sW|.s|.o', 'ss.|.sr', '.s|or'), spark=('s|o', '.s|o.'), core=('yb|.n', 'by|n.'))
LUMP = {n: [{(x, y): c for y, r in enumerate(t.split('|')) for x, c in enumerate(r) if c != '.'} for t in T] for n, T in LUMP.items()}
def lumps(c, kind, x, y, up, n, power=1.2, way=None, wide=110, lift=1.5, g=.2, drag=1.0, rest=15, live=99, z=0):
    for i in range(n):
        a = math.radians((way or 0) + ((i + .5) / n - .5) * (360 if way is None else wide) + random.uniform(-9, 9)); v = power * random.uniform(.6, 1.1); lump(c, LUMP[kind], x, y, max(1, up), math.cos(a) * v, math.sin(a) * v * .5, lift * random.uniform(.7, 1.3), g, drag, rest, live, z, kind in ('ember', 'spark'))
def lump(c, T, x, y, up, vx, vy, vu, g, drag, rest, live, z, glow):
    q = [x, y, up, vx, vy, vu]; t0, k0, lie = c.t, random.randrange(9), [None]
    def d(sc, t):
        if t - t0 > live: return
        if lie[0] is None:
            q[0] += q[3]; q[1] += q[4]; q[2] += q[5]; q[5] -= g; q[3] *= drag; q[4] *= drag
            if q[2] <= 0: q[2] = 0; lie[0] = t if q[5] > -1.3 else None; q[5] *= -.35; q[3] *= .5; q[4] *= .5
        px = T[(k0 + ((lie[0] or t) - t0) // 4) % len(T)]; low = max(b for _, b in px); s = 0 if lie[0] is None else (t - lie[0]) * (low + 1) // rest
        if s <= low: sc.put(Cell({(a, b - low + s): v for (a, b), v in px.items() if b + s <= low}, glow), q[0], q[1], lift=q[2], shadow=False, z=z)
    c.each.append(d)
def mark(c, px, x, y, n=26):                         # what he leaves in the turf: it stands, then the grass closes over it grain by grain, 40 frames in all
    t0 = c.t; x, y = round(x), round(y)
    def d(sc, t):
        k = (t - t0 - n) / 14
        if k < 1: sc.flat(Cell({q: v for q, v in px.items() if noise2(q[0] + x, q[1] + y, 9) > k}), x, y)
    c.each.append(d)
def print_(c, x, y, f, deep): mark(c, {((a - 2) * f, b - 1): v for b, r in enumerate(('..kkw.|wwwwww|.gwwwg|..g.g.' if deep else '.ww..|wwwwg|..gg.').split('|')) for a, v in enumerate(r) if v != '.'}, x, y, 26 if deep else 14)
def dent(c, x, y, f, l):                             # the turf gives: a torn hollow, its far wall black, the sod pushed up round it
    px = {}; r = l / 2.4; n = lambda a, b: (soft(a + round(x) * 3, b * 2 + 40, 6) - .5) * .9; q_ = lambda a, b: math.hypot(a / r, b / (r * .34)) + n(a, b)
    for a in range(-round(r) - 5, round(r) + 6):
        for b in range(-6, 7):
            q = q_(a, b)
            if q < 1: px[a * f, b] = 'k' if q_(a, b - 1) >= 1 else 'u' if noise2(a // 2, b, 8) > .8 else 'w'
            elif q < 1.3: px[a * f, b] = 'g'
    mark(c, px, x, y)
def behind(h):                                       # degrees, on the ground, away from where he goes
    if abs(h.vx) + abs(h.vy) < .3: return {'right': 180, 'left': 0, 'down': -90, 'up': 90}[h.dir]
    return math.degrees(math.atan2(-h.vy, -h.vx))
def back(h, up=12): v = seen(h.frame()); return h.x + {'right': -9, 'left': 9}.get(v, 0), h.y + (1 if v == 'up' else -1), up
def arc(c, h):                                       # the embers the lantern leaves on its way round: one torn crescent behind him, bright at its head
    h.mem['trail'] = []; T = h.mem['trail']; t0 = c.t
    def d(sc, t):
        if t - t0 > 24: return
        px = {}; P = [q for q in T if t - q[0] < 9]
        for a, b in zip(P, P[1:]):
            n = max(1, math.ceil(math.hypot(b[1] - a[1], b[3] - a[3]) * 1.5))
            for i in range(n):
                k = i / n; age = (t - lerp(a[0], b[0], k)) / 9; w = 2.8 * (1 - age) ** .7; x, y = lerp(a[1], b[1], k), -lerp(a[3], b[3], k)
                for u in range(-2, 3):
                    for v in range(-2, 3):
                        q = math.hypot(u, v); X, Y = round(x) + u, round(y) + v
                        if q <= w and soft(X * 1.5, Y * 1.5, 4) > age * .75 - .12: e = age + q * .12; px[X, Y] = 's' if e < .34 else 'o' if e < .7 else 'r'
        if px: sc.put(Cell(px, True), 0, h.y - 2, shadow=False, z=-1)
    c.each.append(d)
def buckle(c, x, y, f):                               # the ground gives under the weight: slabs of turf tip up one after the other and sink back
    t0 = c.t
    def d(sc, t):
        for i, (at, size) in enumerate(((0, 6), (9, 9), (19, 7), (27, 4))):
            k = t - t0 - i * 1.5
            if not 0 <= k < 17: continue
            up = size * (EASE['out'](min(1, (k + 1) / 3)) if k < 9 else 1 - EASE['into']((k - 9) / 8)); px = {}
            for a in range(-size // 2 - 1, size // 2 + 2):
                g = max(0, (a + size / 2 + 1) / (size + 2)); T = round(up * (g ** .8) * (1 if g < .85 else .55))
                for b in range(T + 1): px[a * f, -b] = 'g' if b == T else 'l' if b == T - 1 and T > 3 else 'u' if g < .55 and b > T - 4 else 'w'
            if up > 1: sc.put(Cell(ink(px)), x + at * f, y - i % 2 * 2, shadow=False, z=-.5 if i % 2 else .6)
    c.each.append(d)
def lamp_at(h): a = h.mem.get('at_lamp'); return (h.x + a[0], -a[1] - 4) if a else (h.x - 12 * h.f, 14)
def outward(h, x): return 1 if x > h.x else -1
def knock(h, push=0):                                # metal on wood: the thing itself swings hard, its rim is white for one frame
    if h.c.t - h.mem.get('rang', -20) < 9: return
    h.mem['rang'] = h.mem['wink'] = h.c.t
    for n in ('cup', 'pot', 'coil', 'lamp', 'cord'):
        if n in h.mem: h.mem[n].v[0] += push
def live(c, h, level):
    m = h.mem; q = m.get('cup') or m.get('pot')
    if q and q.p and not h.frame().roll:             # the cup, the kettle: when its swing is stopped it rings
        v = q.v[0]; was = m.get('swing', 0); m['swing'] = v
        if abs(was) > .75 and abs(v - was) > .55 and h.t > 3: knock(h)
    if level >= 4 and not m.get('dark') and not m.get('bare'):
        x, up = lamp_at(h); fl = m.get('fling'); hot = fl and c.t - fl[0] < 9; r = (17 if level == 4 else 24) + math.sin(c.t * .5) * .7 + math.sin(c.t * .21) * .8 + (7 if hot else 0)
        if hasattr(c, 'light'): c.light(lerp(h.x, x, .6), h.y - 2, r)
        if h.t % 47 == 20 and not h.frame().roll: lumps(c, 'spark', x + 2 * outward(h, x), h.y - 1, max(2, up + 3), 1, .35, 0 if x > h.x else 180, 30, .5, g=-.01, live=16)
    if level == 5 and h.t % 13 == 0 and not h.frame().roll and abs(h.vx) + abs(h.vy) < 3:   # the coals he carries in the kettle still smoke
        a = m.get('at_pot')
        if a: c.puff(h.x + a[0], h.y - 1, -a[1] + 1, 1.8, 'yybn', 24, vx=-.12, vu=.42, grow=1.5, z=-1)
def step(c, h, level, run):
    n = h.mem['steps'] = h.mem.get('steps', 0) + 1; s = h.mem.get('s'); w = math.radians(behind(h)); x, y = h.x + math.cos(w) * 5, h.y + math.sin(w) * 3
    if s: s['bv'] += {2: .12, 3: .2, 4: .25, 5: .4}[level] * (1.3 if run else 1); s['lv'] += (.25 if n % 2 else -.25) * (level - 1) * .5
    if level == 2 and run and n % 2: a, b, up = back(h); lumps(c, 'straw', a, b, 9, 1, .7, behind(h), 40, .8, g=.14)
    if level in (3, 4) and (run or n % 2): lumps(c, 'clod', x, y, 1, 1, 1 if run else .6, behind(h), 60, 1.1)
    if level == 5:                                   # every step is heard in the ground
        print_(c, h.x, h.y + (1 if n % 2 else -1), 1 if n % 2 else -1, run); lumps(c, 'clod', x, y, 1, 1 + run, 1.2 if run else .7, behind(h), 70, 1.3)
        if run: c.dust(x, y, 3, -h.f)
def rolled(c, h, level):
    f = h.f; w = 180 if f > 0 else 0
    def go():
        for k in range(16):
            if level == 2 and k in (4, 10): lumps(c, 'straw', h.x - 3 * f, h.y, 5, 2, 1, w, 90, 1.2, g=.1)
            if level == 3 and k in (5, 11): c.dust(h.x, h.y, 3, -f); lumps(c, 'clod', h.x - 4 * f, h.y, 1, 1, .9, w, 60, 1.3)
            if level == 4 and k in (6, 11): lumps(c, 'ember', h.x - 7 * f, h.y - 1, 6, 1, .9, w, 60, 1.1, g=.12, live=24)
            if level == 5 and k in (6, 12): c.jolt = max(c.jolt, 3 if k == 6 else 2); dent(c, h.x + 2 * f, h.y, f, 13 if k == 6 else 9); lumps(c, 'clod', h.x - 5 * f, h.y, 1, 2, 1.3, w, 70, 1.5); c.dust(h.x - 6 * f, h.y, 5, -f)
            yield
        knock(h, -1.6 * f)
    c.go(go())
def struck(c, h, level, move):
    s = h.mem.get('s')
    if s: s['lv'] -= h.f * {2: .3, 3: .5, 4: .6, 5: .9}[level]; s['bv'] += .4 * (level > 3)      # he winds up, the load goes back
def landed(c, h, level, move, foe):
    s = h.mem.get('s'); f = h.f; big = move in ('l3', 'heavy', 'heavy2'); x, y, up = back(h); w = 180 if f > 0 else 0
    if s: s['lv'] += f * {2: .4, 3: .6, 4: .8, 5: 1.1}[level] * (1.4 if big else .8); s['bv'] += .5 * (level - 2) * .5
    if level == 2: lumps(c, 'straw', x, y, 13, 3 if big else 1, 1.8 if big else 1.1, w, 80, 1.5, g=.13, drag=.96)
    if level == 3:                                   # cup and frame clap together, late
        def clap():
            for _ in range(2): yield
            knock(h, (-3 if big else -1.8) * f); s['bv'] += .7
            if big: lumps(c, 'clod', h.x - 4 * f, h.y + 1, 1, 3, 1.1, w, 90, 1.6); c.dust(h.x - 5 * f, h.y, 4, -f)
        c.go(clap())
    if level == 4:                                   # the lantern goes up behind him, falls through, and leaves its embers on the air
        arc(c, h); fling(h, 'lamp', 1 if big else .55)
        if big:
            def shed():
                for _ in range(5): yield
                T = h.mem.get('trail') or []
                for q in T[2:6:1]: lumps(c, 'ember', q[1], q[2] - 1, q[3], 1, .5, w, 60, .5, g=.09, live=26)
            c.go(shed())
    if level == 5:                                   # first the blade, then all he carries
        def after():
            for _ in range(3): yield
            knock(h, -2.4 * f)
            if big: gx = h.x + 15 * f; c.jolt = max(c.jolt, 4); dent(c, gx, h.y + 1, f, 19); lumps(c, 'clod', gx, h.y - 2, 2, 3, 1.8, 90 - 90 * f, 150, 2); buckle(c, h.x + 11 * f, h.y + 3, f); c.dust(gx - 6, h.y - 2, 5, -1); c.dust(gx + 6, h.y - 2, 5, 1)
            else: lumps(c, 'clod', h.x + 6 * f, h.y + 1, 1, 2, 1.3, 90 - 90 * f, 80, 1.5); c.jolt = max(c.jolt, 2)
        c.go(after())
'''the change into each level'''                     # whatever comes onto his back lies in the grass, is gripped, hangs from his hand and is heaved: never by itself
def loaded(h, bob, lean=0): s = h.mem.get('s') or spring(h, h.frame(), h.level); s['bv'] += bob; s['lv'] += lean
class Lies:                                          # a thing in the grass and in his hands: at, keys (frame: x, height, degrees) from his place at the start; cord: from his hand to it
    def __init__(s, c, h, art, keys_, n, z=1, grip=None, y=2, hand=None):
        s.c, s.h, s.art, s.K, s.n, s.z, s.y, s.t0, s.x0, s.grip, s.hand = c, h, art, sorted(keys_.items()), n, z, y, c.t, h.x, grip, hand or {}; s.y0 = h.y; c.each.append(s.draw)
    def at(s, k):
        K = s.K
        for (a, p), (b, q) in zip(K, K[1:]):
            if a <= k <= b: u = EASE['both']((k - a) / (b - a)); return [lerp(i, j, u) for i, j in zip(p, q)]
        return K[-1][1] if k > K[-1][0] else K[0][1]
    def draw(s, sc, t):
        k = t - s.t0
        if k >= s.n: return
        x, up, deg = s.at(k); px = ink(s.art(deg))
        if k < 4: px = {q: v for q, v in px.items() if noise2(q[0] + 30, q[1] + 30, 3) < (k + 1) / 4}
        z = s.z(k) if callable(s.z) else s.z; y = s.y0 + (s.y if z > 0 else -1); g = max(q[1] for q in px) if up < .5 else 0
        sc.put(Cell(px), s.x0 + x, y, lift=up + g - (y - s.y0), shadow=up > 1, z=z)
        hd = s.hand.get(max([a for a in s.hand if a <= k], default=None))
        if hd:                                       # the cord, two tones, slack while it lies
            a, b = hd[0] + s.h.x - s.x0, hd[1]; c, d = x + (s.grip or (0, 0))[0], up + g + (s.grip or (0, 0))[1]; n = max(1, round(math.hypot(a - c, b - d))); L = {}
            for i in range(n + 1): u = i / n; X, Y = round(lerp(a, c, u)), -round(lerp(b, d, u) - (math.sin(u * math.pi) * 2 if up < .5 else 0)); L[X, Y] = 'o'; L.setdefault((X, Y + 1), 'w')
            sc.put(Cell(ink(L)), s.x0, y, lift=y - s.y0 - (y - s.y0), shadow=False, z=z + .1)
def pose(h, act, i, n, dir=None, dx=0):              # holds a frame of his for n frames, moving dx in all
    h.dir = dir or h.dir
    for _ in range(n): h.act, h.i = act, i; h.x += dx / n; yield
def stagger(c, h, way, n=3):                         # the weight takes him a step to one side; he catches it, hands on the straps
    loaded(h, 1.2 + .3 * h.level, .5 * way); yield from pose(h, 'carry', 0, 2, 'down', 1.4 * way); lumps(c, 'clod', h.x + 6 * way, h.y, 1, 1 + (h.level > 3), 1, 0 if way > 0 else 180, 50, 1.2); c.jolt = max(c.jolt, h.level - 2)
    yield from pose(h, 'carry', 2, 3, 'down', 1.6 * way); yield from pose(h, 'carry', 0, n, 'down', -.6 * way)
def rise(c, h, level):
    if level == 2:                                   # the blanket lies rolled in the grass: he kneels, takes its cord, swings it over his shoulder
        R = lambda deg: capsule(0, 0, deg, 8, 2.6, 1)
        Lies(c, h, R, {0: (-15, 0, 0), 9: (-15, 0, 0), 12: (-12, 6, -35), 14: (-11, 13, -50), 16: (-8, 19, -42), 18: (-1, 13, -40)}, 18, z=lambda k: 1 if k < 14 else -1, grip=(5, 1), hand={5: (-4, 6), 10: (-5, 8), 14: (-6, 12)})
        yield from pose(h, 'idle', 0, 3, 'left'); yield from pose(h, 'roll', 0, 7, 'left'); yield from pose(h, 'back', 0, 4, 'left', 1); yield from pose(h, 'swing', 0, 4, 'down')
        h.set_level(2); h.look(); lumps(c, 'straw', h.x + 8, h.y - 1, 14, 2, 1, 0, 60, 1, g=.14); lumps(c, 'straw', h.x - 7, h.y - 1, 6, 2, 1, 180, 60, 1, g=.14); yield from stagger(c, h, 1, 2)
    if level == 3:                                   # the frame stands in the grass: he lays his blanket on it, kneels with his back to it, straps over, heaves it up
        F = move({q: v for q, v in PACK_SIDE.items() if q[1] > -6 or v in 'ou' and q[0] > -10}, -1, -4); x = h.x
        Lies(c, h, lambda d: F, {0: (0, 0, 0), 1: (0, 0, 0)}, 10, z=-1)
        yield from pose(h, 'idle', 0, 2, 'left', 2); h.mem['bare'] = True; Lies(c, h, lambda d: capsule(0, 0, d, 4.4, 3, 0), {0: (4, 9, 80), 2: (-6, 9, 30), 5: (-9, 13, 0), 7: (-12, 15, 0)}, 8, z=1)
        yield from pose(h, 'back', 0, 6, 'left'); h.x = x; h.set_level(3); h.mem['low'] = 7; h.look(); yield from pose(h, 'roll', 0, 5, 'right')
        for lo in (6, 7, 6, 4, 3): h.mem['low'] = lo; yield from pose(h, 'roll', 8, 1)
        loaded(h, 1.4, -.8); h.mem['low'] = 1; yield from pose(h, 'walk', 1, 2, 'right', 2); h.mem['low'] = 0; knock(h, 2.2); yield from stagger(c, h, -1)
    if level == 4:                                   # a bundle of branches, tied: he kneels, gets its rope, up over the shoulder, onto the frame; then he lights the lantern
        T = [(-8, 7, -2, -2, 1), (-9, 5, 0, 1, 0), (-6, 8, 2, 1, 1)]; W = {**wood(T, (-3, 3)), (8, -3): 'u'}
        Lies(c, h, lambda deg: quarter(W, math.radians(deg)), {0: (-16, 0, 0), 8: (-16, 0, 0), 11: (-13, 8, 25), 13: (-11, 17, 38), 15: (-7, 25, 22), 17: (-2, 26, 0)}, 17, z=lambda k: 1 if k < 13 else -1, grip=(6, 0), hand={3: (-4, 6), 9: (-5, 8), 13: (-6, 12)})
        yield from pose(h, 'idle', 0, 2, 'left'); yield from pose(h, 'roll', 0, 7, 'left'); yield from pose(h, 'back', 0, 4, 'left', 1); yield from pose(h, 'swing', 0, 4, 'down')
        h.set_level(4); h.mem['dark'] = True; h.look(); yield from stagger(c, h, 1, 1)
        h.mem['dark'] = False; h.mem['fling'] = (c.t, .4, 'lamp'); x, up = lamp_at(h); lumps(c, 'spark', x + 3, h.y + 1, up + 3, 2, .7, 0, 90, .8, g=-.01, live=10); yield from h.stand(3)
    if level == 5:                                   # the cloth lies in a heap: with his back to us he takes its edge and draws it over all he carries, ropes it, stands under it
        x0, y0, t0 = h.x, h.y, c.t; HEAP = grid(-7, -6, '..oouu........\n.ouuuuuo......\nouuwuuuuuo....\nouwwuurruwuo..\nuuuwwurrwwuuw.\nwuuwwwwwuuwwww'); cx = lambda: math.floor((h.frame().head[0] + h.frame().head[1]) / 2 + .5)
        def cloth(sc, t):
            k = t - t0
            if k >= 17: return
            u = EASE['both'](max(0, min(1, (k - 7) / 8))); px = {}
            if k < 13:
                H = {q: v for q, v in HEAP.items() if q[1] > -6 + u * 7 and (k > 3 or noise2(q[0] + 30, q[1] + 30, 3) < (k + 1) / 4)}
                if H: sc.put(Cell(ink(H)), x0 - 17 + 4 * u, y0 + 2, shadow=False, z=1)
            s = h.mem.get('s') or dict(shown=0); ox, oy = cx(), nape(h.frame())[1] + s['shown']
            if k >= 6:
                edge = lerp(-13, 12, u); L = {}
                for (x, y), v in COVER_UP.items():
                    e = edge + math.sin(y * .7 + k) * 1.2
                    if x <= e: L[x + ox, y + oy - (2 if e - x < 3 and u < 1 else 0)] = 'o' if e - x < 1.2 and u < 1 else v
                if u < .75:                          # from his hand down to the heap it still hangs
                    for y in range(-6, 9):
                        for x in range(-13 - (y > 2) - (y > 5), -9 + (y > 4)): L.setdefault((x + ox, y + oy), 'u' if (x + y // 3) % 3 else 'w')
                sc.put(Cell(ink(L)), h.x, h.y, shadow=False, z=2)
        c.each.append(cloth); yield from pose(h, 'idle', 0, 3, 'up'); yield from pose(h, 'roll', 8, 4, 'up'); yield from pose(h, 'back', 1, 4, 'up', 1); yield from pose(h, 'back', 0, 4, 'up', -1); lumps(c, 'clod', h.x + 6, h.y + 1, 1, 1, .8, 0, 40, 1)
        h.set_level(5); h.look(); loaded(h, 1.4, .5); yield from pose(h, 'roll', 8, 3, 'up'); knock(h, 2.4); c.jolt = 3; dent(c, h.x, h.y + 1, 1, 13); lumps(c, 'clod', h.x, h.y + 2, 1, 4, 1.5, None, 360, 1.7); yield from stagger(c, h, 1, 2)
'''the two passives'''
ICON = {n: cut(16 * i, 752, 16, 16, 0, 0) for n, i in dict(lantern=0, apple=1, moon=5, plated=6).items()}
class Hud:                                           # the game's left hand and hearts; the last mark stands on a strap of his pack
    def __init__(s, c, slots, hp): s.c, s.slots, s.at, s.hp, s.key, s.blink = c, slots, 0, hp, 0, 0; c.each.append(s.draw)
    def next(s): s.at = (s.at + 1) % len(s.slots); s.key = 6
    def draw(s, sc, t):
        for i in range(3): sc.over(Cell(heart('full' if s.hp >= i * 2 + 2 else 'half' if s.hp == i * 2 + 1 else 'empty').px, True), 13 + i * 15, 18)
        if not s.slots: return
        it = s.slots[s.at]; x0 = 134; n = len(s.slots); sc.over(Cell({(a, b): 'k' if a in (0, 19) or b in (0, 19) else 'n' for a in range(20) for b in range(20)}, True), x0, 3)
        if it and not (s.blink > 0 and s.blink // 3 % 2): sc.over(Cell(ICON[it].px, True), x0 + 2, 5)
        for i in range(n):
            on = i == s.at; w = 4; px = {(a, b): 'k' if a in (0, 5) or b in (0, 5) else ('W' if on else 'b' if s.slots[i] else 'n') for a in range(6) for b in range(6)}
            if i == 3: px.update({(a, b): 'u' for a in range(-1, 7) for b in (-2, 7)}); px.update({(a, b): 'o' for a in (-1, 6) for b in range(-2, 8)})
            sc.over(Cell(px, True), x0 - 3 + i * 7 + (1 if i == 3 else 0), 26)
        k = s.key > 0; sc.over(Cell({(a, b): 'k' if a in (0, 8) or b in (0, 8) else ('W' if k else 'n') if not (3 <= b <= 5 and abs(b - 4) <= a - 2 <= 2) else ('k' if k else 'b') for a in range(9) for b in range(9)}, True), x0 - 13, 8 + k)
        s.key -= 1; s.blink -= 1
def eat(c, h, hud):                                  # over the shoulder into the pack, to the mouth, gone in two bites
    t0 = c.t; px = ink(grid(-2, -4, '..u..\n.rrr.\nrirrw\nrrrrw\n.rrw.'))
    def d(sc, t):
        k = t - t0
        if k < 9: a = EASE['both'](k / 8); sc.put(Cell(px), h.x + lerp(-9, 7, a) * h.f, h.y + 2, lift=13 + math.sin(a * math.pi) * 13, shadow=False, z=3)
        elif k < 20: sc.put(Cell({q: v for q, v in px.items() if k < 14 or q[0] * h.f < 1}), h.x + 7 * h.f, h.y + 2, lift=11, shadow=False, z=3)
    c.each.append(d); loaded(h, .8, -.8) if h.level > 1 else None
    for k in range(20):
        h.act, h.i = ('swing', 0) if k < 7 else ('idle', 0)
        if k in (13, 18): hud.hp = min(6, hud.hp + (2 if k == 13 else 1))
        yield
    h.act = 'idle'
def jab(c, foe, h, hurt, gap=17, wind=12):           # a crab's blow: draws back, comes, he is thrown
    for i in range(wind): foe.held_ = True; foe.lean = -.02 * i * foe.f; yield
    for i in range(3): foe.x += (h.x - gap * foe.f - foe.x) * .7; foe.lean = .3 * foe.f; yield
    hurt()
    for i in range(10): foe.lean *= .7; yield
    foe.lean = 0; foe.held_ = False
BAG = ink(grid(-4, -7, '..oo..\n.owwu.\nouuuww\nouuuww\nuuuwww\n.wwww.'))
APPLE = ink(grid(-2, -4, '..u..\n.rrr.\nrirrw\nrrrrw\n.rrw.'))
def third():
    c = Field(); S = sys.modules[__name__]; h = Man(c, S, 3, 62, 66, 'right'); hud = Hud(c, ['moon', 'plated', 'lantern', 'apple'], 1); foe = Foe(c, 150, 66); foe.speed = 1.05; foe.way = lambda: (h.x + 16, h.y) if abs(foe.x - h.x) > 17 else None
    bag = dict(on=False, x=0, apple=None)
    def lies(sc, t):
        if bag['on']: sc.put(Cell(BAG), bag['x'], h.y + 2, shadow=False, z=1)
        a = bag['apple']
        if a: sc.put(Cell(APPLE), a[0], h.y + 3, lift=a[1], shadow=False, z=2)
    c.each.append(lies); base = list(c.each)
    def go():
        keys.say('LEVEL 3: A FOURTH QUICK SLOT, ON THE PACK'); yield from h.stand(12)
        for i in range(3): hud.next(); yield from h.stand(6)
        keys.say('THE FOURTH IS THE APPLE: EATEN AT ONCE'); yield from eat(c, h, hud); hud.slots[3] = None; keys.say('HEALED IN TIME, THE HANDS FREE AGAIN')
        while foe.x - h.x > 24: yield from h.stand(1)
        keys.tap('light'); yield from h.strike('l1'); keys.tap('light'); yield from h.strike('l2', last=True); foe.wreck(1.4, 9, 1); foe.hidden = True; yield from h.stand(12)
        c.each[:] = base; c.lies.clear(); h.set_level(2); h.x, h.last = 62, (62, 66); h.dir = 'right'; hud.slots, hud.at, hud.hp = ['moon', 'plated', 'lantern'], 0, 1; foe.hidden = False; foe.x, foe.vx, foe.stunned, foe.lean = 126, 0, 0, 0; c.pieces.clear(); c.bits.clear(); c.puffs.clear(); keys.say('WITHOUT IT: THREE SLOTS'); yield from h.stand(5)
        for i in range(3): hud.next(); yield from h.stand(5)
        keys.say('THE APPLE IS DOWN IN THE BAG: HE DIGS'); hud.blink = 20; bag.update(on=True, x=h.x + 10); k = 0
        while foe.x - h.x > 25: h.act, h.i = 'roll', 8 if k // 4 % 2 else 0; k += 1; yield
        def hurt():
            hud.hp = 0; h.flash = 2; c.stop = 2; c.burst('blood', h.x, h.y + 1, 10, 7, 2, 180, 90, lift=1.3); c.go(thrown()); c.go(drops())
        def thrown():
            for i in range(9): h.act, h.i = 'hurt', 0; h.x -= 2.2 * (1 - i / 9); yield
        def drops():
            x, up, v = bag['apple'] or (h.x + 6, 9); v = 1.6
            for i in range(30): up = max(0, up + v); v = v - .35 if up > 0 else -v * .4 if v < -.8 else 0; x -= .9 * max(0, 1 - i / 22); bag['apple'] = (x, up, 0); yield
        def found():
            for i in range(12): bag['apple'] = (h.x + 8, 4 + min(6, i), 0); yield
        c.go(found()); keys.say('FOUND IT, TOO LATE')
        def lift():
            for i in range(12): h.act, h.i = 'roll', 0; yield
        c.go(lift()); yield from jab(c, foe, h, hurt)
        while True: h.act, h.i = 'hurt', 0; yield
    return c.film(go(), n=170)
def fifth():
    c = Field(); S = sys.modules[__name__]; h = Man(c, S, 5, 60, 66, 'right'); hud = Hud(c, [], 6); foe = Foe(c, 20, 65, big=True, dir='right')
    def blow(half, way):
        def hurt():
            hud.hp -= 2 if half else 4; c.stop = 3; push = 1.1 if half else 2.6
            if half: loaded(h, 1.5, 2.2 * way); knock(h, 2.6 * way); lumps(c, 'clod', h.x - 6 * way, h.y + 1, 1, 3, 1.4, 180 if way > 0 else 0, 90, 1.6); c.dust(h.x - 11 * way, h.y, 7, -way); c.jolt = 3; dent(c, h.x + 3 * way, h.y, way, 11)
            else: h.flash = 3; c.burst('blood', h.x + (5 if way < 0 else -5), h.y + 2, 11, 12, 2.8, 0 if way > 0 else 180, 90, lift=1.7); c.jolt = 4
            def thrown():
                for i in range(12): h.act, h.i = ('roll', 8) if half and i < 5 else ('idle', 0) if half else ('hurt', 0); h.x += push * way * (1 - i / 12); yield
                h.act = 'idle'
            c.go(thrown())
        return hurt
    base = list(c.each)
    def set_(level, x, fx, d, say):
        c.each[:] = base; c.lies.clear()
        h.set_level(level); h.x, h.last, h.dir, h.act = x, (x, 66), d, 'idle'; hud.hp = 6; foe.x, foe.lean, foe.vx, foe.stunned = fx, 0, 0, 0; foe.dir = 'right' if x > fx else 'left'; c.pieces.clear(); c.bits.clear(); c.puffs.clear(); foe.held_ = False; keys.say(say)
    def chased(n):                                   # he walks on, it comes after him, faster
        foe.way = lambda: (h.x - 32, 65) if h.x - foe.x > 33 else None; foe.speed = 2.2; yield from h.go(2 * n)
    def turns():                                     # and pays it back
        h.dir = 'left'; yield from h.stand(2, 'left'); keys.tap('heavy'); yield from h.strike('l3', last=True, vx=1.6)
    def go():
        set_(5, 46, 4, 'right', 'LEVEL 5: A BLOW FROM BEHIND ...'); yield from chased(16); c.go(jab(c, foe, h, lambda: (blow(True, 1)(), keys.say('... MEETS THE PACK: ONE HEART')), 30, 7)); yield from h.go(16); yield from h.stand(0)
        for _ in range(13): yield
        yield from turns()
        set_(5, 60, 136, 'right', 'LEVEL 5: THE SAME BLOW FROM THE FRONT'); foe.way = lambda: (h.x + 30, 65) if foe.x - h.x > 31 else None; foe.speed = 1.8; yield from h.go(24); c.go(jab(c, foe, h, lambda: (blow(False, -1)(), keys.say('THE PACK IS NO SHIELD THERE: TWO HEARTS')), 19, 8)); yield from h.stand(24)
        set_(4, 46, 4, 'right', 'LEVEL 4: FROM BEHIND, WITHOUT IT'); yield from chased(16); c.go(jab(c, foe, h, lambda: (blow(False, 1)(), keys.say('THE WHOLE BLOW: TWO HEARTS')), 30, 7)); yield from h.go(16)
        for _ in range(9): yield
        yield from turns()
        while True: h.act, h.i = 'idle', h.t // 20 % 2; yield
    return c.film(go(), n=170)
PASSIVES = {3: third, 5: fifth}
