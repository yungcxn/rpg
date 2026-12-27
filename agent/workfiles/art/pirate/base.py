# base.py [look]: his base strips, no weapon: idle walk run dash land hurt tired (the hat changed: swap.py), facing down, right, up; every hat, every level.
# frames(act, f, level, hat) -> cells a frame; strips to scratch/pirate/base/<act>_<hat>_<facing>_<level>.png (64x64, feet on row 56)
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from man import *
OUT = os.path.join(ROOT, 'agent/scratch/pirate/base'); W, H, GY = 64, 64, 56
# facing him or his back the puppet's own body is a board: these are his private drawing for both, out of the same picked parts.
# a Front: sink px down (past 1 he squats), x the weight's shift, head and hat (dx, dy), tilt of the hat, plait (left, right) swing,
# arms (left, right on the picture) as (dx, dy, how) of the cuff from its rest: how 'back' behind the body, 'fist' toward us, '' at his side,
# or ('to', x, y, ex, ey) a hand flung there over an elbow; legs (left, right) as (dx, y of the sole, how): 'knee' up before him, 'sole'
# kicked at us, 'far' behind; tail (left, right) px his coat stands off, lift px its hem flies up, wave the phase of its hem
class Front:
    def __init__(s, sink=0, x=0, head=(0, 0), hat=(0, 0), tilt=0, plait=(0, 0), arms=((0, 0, ''), (0, 0, '')), legs=((0, 0, ''), (0, 0, '')), tail=(0, 0), lift=0, wave=0, swing=0, open=0, i=0, dive=0, curl=0, short=0, fly=0, skirt=0, bow=0):
        s.sink, s.x, s.head, s.hat, s.tilt, s.plait, s.arms, s.legs, s.tail, s.lift, s.wave, s.swing, s.open, s.i, s.dive, s.curl, s.short, s.fly, s.skirt, s.bow = sink, x, head, hat, tilt, plait, arms, legs, tail, lift, wave, swing, open, i, dive, curl, short, fly, skirt, bow
def squat(px, n):                                   # his shoulders come down n px, the hem stays: rows go, none is torn
    if n < .5: return px
    n = round(n); top = min(y for _, y in px); out_ = {}
    for y in range(top + n, 1): src = round(y - n * min(1, max(0, (1 - y) / 8))); out_.update({(x, y): c for x, c in ((x, px.get((x, src))) for x in range(-22, 23)) if c})
    out_.update({(x, y): c for (x, y), c in px.items() if y > 0}); return out_
def cropped(px, n):                                 # the coat's fronts blown back: from the waist down n rows shorter
    if n < .5: return px
    n = round(n); return {(x, y): c for x, y in {(x, y) for x, y in px if y < -n} for c in [px.get((x, y if y <= -7 else round(-7 + (y + 7) * 6 / (6 - n))))] if c}
def low(y, sink): r = min(1, sink); return y + round(r + (sink - r) * min(1, max(0, (1 - y) / 8)))
def side(P, f, n, s):                               # a part of the front on the picture's left (-1) or right (1)
    q = n + ('l' if (s < 0) == (f == 'down') else 'r'); px = piece(P[q]) if q in P else {}; return px if f == 'down' else {(-1 - x, y): c for (x, y), c in px.items()}
FIST = {(0, 0): 'o', (1, 0): 'o', (2, 0): 'u', (0, 1): 'o', (1, 1): 'o', (2, 1): 'u'}
def sleeve(P, f, s, a, sink, dark=False):           # the drawn sleeve swung: its cuff whole at the new place, the cloth above stretched to it
    dx, dy, how = a; up, cuff = side(P, f, 'sleeve', s), side(P, f, 'cuff', s); y0 = min(y for _, y in up); cuff = cuff or {(x, y): c for (x, y), c in up.items() if y > max(b for _, b in up) - 3}; yc = min(y for _, y in cuff); top, end = low(y0, sink), low(yc, sink) + round(dy); out_ = {}
    for y in range(min(top, end), end):
        k = (y - top) / max(1, end - top); src = round(y0 + k * (yc - y0)); out_.update({(x + round(dx * k), y): c for (x, yy), c in up.items() if yy == src})
    q = move(cuff, round(dx), end - yc); xs = [x for x, _ in q]; b = max(y for _, y in q); m = (min(xs) + max(xs)) // 2
    if how == 'fist': q.update({(m - 1 + x, b + y): c for (x, y), c in FIST.items()})
    out_ = {**out_, **q}
    if dark: out_ = {p: 'w' if c == 'r' else c for p, c in out_.items()}
    return ink(out_)
def flung(level, s, to, sink, dark=False):          # an arm thrown off the body: wide cloth over the elbow, a bell of a cuff, the hand
    x, y, ex, ey = to[1:5]; a = (s * 8, low(-10, sink)); el = (ex, ey + sink); b = (x, y + sink); px = {}; tone = 'wwwww' if dark else 'rrrww'
    line(px, a, el, 5, tone); d = math.hypot(b[0] - el[0], b[1] - el[1]) or 1; u, v = (b[0] - el[0]) / d, (b[1] - el[1]) / d; c = (b[0] - u * 2, b[1] - v * 2); line(px, el, c, 5, tone)
    for r in (0, 1): p = (c[0] - u * r, c[1] - v * r); line(px, (p[0] + v * 2.6, p[1] - u * 2.6), (p[0] - v * 2.6, p[1] + u * 2.6), 1, ('s' if level > 1 else 'w') if r == 0 else 'w' if dark else 'r')
    for x, y in {(x + a, y + b) for x, y in px for a, b in N4} - set(px): px.update({(x, y): 'w'}) if sum((x + a, y + b) in px for a, b in N4) > 2 else None
    px = ink({p: t for p, t in px.items() if p[1] < 0}); h = (math.floor(b[0] + .5), math.floor(b[1] + .5)); lay(px, ink({(h[0] + i, h[1] + j): 'u' if i > 0 and j > -1 else 'o' for i in (-1, 0, 1) for j in (-1, 0, 1)})); return px
def leg(s, f, l, sink):                             # his leg to the sole; how it is seen says what lies before what
    dx, y, how = l; x0 = (-5 if s < 0 else 1) + round(dx); y = round(y); hip = low(-4, sink); px = {}
    if how == 'far': return ink({(x, j): 'w' if j < y else 'k' for x in range(x0, x0 + 4) for j in range(y - 1, y + 1)})
    if how == 'knee':                               # the thigh comes at us, the boot hangs under it
        for x in range(x0, x0 + 5):
            for j in range(y - 5, y + 1): px[x, j] = ('b' if x < x0 + 3 and j == y - 5 else 'n') if j < y - 2 else 'w'
        px[x0, y] = px[x0 + 4, y] = 'k'; px[x0 + 1, y - 1] = 'u'; return ink(px)
    if how == 'sole':                               # the boot kicked up behind, its sole at us
        for x in range(x0, x0 + 4):
            for j in range(y - 4, y + 1): px[x, j] = 'w' if j < y - 3 or x in (x0 + 3,) else 'u'
        px[x0 + 1, y - 1] = px[x0 + 2, y - 1] = 'w'; return ink(px)
    for x in range(x0, x0 + 4):
        for j in range(min(hip, y - 2), y + 1): px[x, j] = 'w' if j > y - 2 else 'n'
    return ink(px)
def wings(level, q, sink, cloth='w'):               # the coat behind him in the wind: facing us its dark lining, from behind the red cloth
    px = {}; fold = 'r' if cloth == 'w' else 'w'; lift = q.lift if cloth == 'w' else q.fly
    for s, n in ((-1, q.tail[0]), (1, q.tail[1])):
        n = round(n)
        if n < 3: continue
        for i in range(-2, n + 1):
            k = max(0, i) / max(1, n); x = s * (9 + i) - (s < 0); top = low(-9, sink) + round(3 * k - lift * k * .9); b = -1 - round(lift * k ** 1.4) - (cloth == 'r') + round(math.sin(i * .9 + q.wave * math.pi / 4 + s) * .8 * k)
            for y in range(top, b + 1): px[x, y] = ('s' if level > 1 else 'r') if y == b else 'r' if y < top + 2 or i == n else fold if (i * 2 + y) // 2 % 5 == 0 and cloth == 'r' or (i + y // 3) % 5 == 0 and cloth == 'w' else cloth
    return ink(px) if px else px
def panel(level, q, sink):
    if q.fly: q = Front(tail=(1.5, 1.5), lift=2, wave=q.wave, open=1)
    # his back: the coat's tail flies up over his boots and swings, the vent opens
    src = {p: c for p, c in back()['back'].items()}; src.update({(x, 0): 'r' if c == 'w' and x < 6 else c for (x, y), c in src.items() if y == -1 and c != 'k'}); out_ = {}
    if level > 1: src.update({(-3, -6): 's', (2, -6): 's'})
    if level == 3: src.update({(-3, -8): 's', (2, -8): 's'})
    y0 = low(-5, sink); src = {p: c for p, c in src.items() if not (c == 'k' and (p[0] in (-9, 8)))}
    for y in range(low(-11, sink), y0 + 1): out_.update({(x, y): c for x in range(-9, 9) for c in [src.get((x, round(-11 + (y - low(-11, sink)) * 6 / max(1, y0 - low(-11, sink))))) ] if c})
    fl = (q.tail[0] + q.tail[1]) / 2; end = -q.lift
    for x in range(-24, 25):
        for y in range(y0 + 1, 4):
            u = (y - y0) / max(1, end - y0); k = min(1, u * 1.35); wl, wr = 1 + q.tail[0] * k / 8, 1 + q.tail[1] * k / 8; cx = q.swing * k * k; a = (x + .5 - cx); sx = a / (wl if a < 0 else wr); hem = end + round(math.sin(x * .38 + q.wave * math.pi / 4) * .8 * min(1, (fl + abs(q.swing)) / 2))
            if abs(sx) > 8 or y > hem: continue
            if q.open and abs(sx) < .5 + q.open * u * .35: continue
            c = src.get((math.floor(sx), min(0, round(-5 + (y - y0) * 5 / max(1, hem - y0))))) or 'w'
            out_[x, y] = ('s' if level == 3 or level == 2 and q.lift > 2 else 'w') if y == hem else c
    return ink(out_)
def tails(level, q, sink):                          # his coat from behind at a run: open to the belt, two pointed tails trail apart, the trousers between them
    px = {}; y0 = low(-7, sink); end = -q.lift + 1
    for s, n in ((-1, q.tail[0]), (1, q.tail[1])):
        tip = end - n * .3 + math.sin(q.wave * math.pi / 4 + s) * .7
        for y in range(y0, 3):
            u = (y - y0) / max(1, tip - y0)
            if u > 1: continue
            a, b = (6.5 + n) * max(0, u - .08) ** 1.25 + q.swing * s * u * u * .6, 9 + n * u ** .7 + q.swing * s * u * u * .6
            for d in range(-3, 24):
                if a <= d + .5 <= b: px[s * d - (s < 0), y] = ('s' if level > 1 else 'w') if u > .3 and d - .5 < a else 'w' if s > 0 and d + 2.5 > b or abs(d - (a + b) / 2) < .5 and u > .2 else 'r'
    for x in (-3, 2): px[x, y0 + 1] = 's'
    return ink(px)
NECK = (4, 7, 9, 9, 9, 8.5, 8, 7.5, 7.5, 8, 8.5, 9)
def bowed(level, q, sink, rise):                    # out of breath, from behind: high round shoulders, the collar before the sunk hat, long folds down from the neck, boots under the hem
    px = {}; top = low(-9, sink) - 4 - rise; hem = -3; n = hem - top
    for y in range(top, hem + 1):
        v = y - top; w = NECK[min(11, round(v * 11 / n))] if v > 2 else NECK[v]
        for x in range(-round(w), round(w)):
            t = (x + .5) / w; fold = v > 2 and (abs(x + 3 + v * .3) < .5 or abs(x - 3 - v * .22) < .5)
            px[x, y] = ('s' if level > 1 else 'w') if y == hem else 'w' if t > .68 or fold or v == 1 and abs(x + .5) < 5 else 'k' if x == 2 and y > hem - 4 else 'r'
    if level == 3: px.update({(x, top + 2): 's' for x in (-9, -8, -7, 6, 7, 8)}); px.update({(x, top + 3): 's' for x in (-10, 9)})
    return ink(px)
def crook(level, s, top, rise):                     # an arm propped on the knee, seen from behind: down to a sharp elbow, back in to the knee
    px = {}; tone = 'rrrw' if s < 0 else 'rwww'; el = (s * 13, -7 - rise); line(px, (s * 8, top), el, 4, tone); line(px, el, (s * 7, -3), 3, tone[1:]); line(px, (s * 9, -5), (s * 8, -3), 3, 's' if level > 1 else 'w'); return ink(px)
def between(a, b, k):                               # a Front on its way to another
    m = lambda u, v: tuple(m(p, q) for p, q in zip(u, v)) if isinstance(u, tuple) else u + (v - u) * k if not isinstance(u, str) and not isinstance(v, str) else v if k >= .5 else u; o = Front(); far = lambda s, u: ('to', s * 13, -4, s * 12, -7) if u[0] != 'to' else u[:5]
    for n in vars(o): setattr(o, n, m(getattr(a, n), getattr(b, n)))
    o.arms = tuple(m(far(s, u), far(s, v)) if 'to' in (u[0], v[0]) else m(u, v) for s, u, v in zip((-1, 1), a.arms, b.arms)); o.legs = tuple(m(u, v) for u, v in zip(a.legs, b.legs)); o.i = b.i; return o
def front(f, level, hatname, q):                    # the whole man, facing us or away
    P = picked(level, 'down'); s = q.sink; x = round(q.x); rigid = lambda px: move(px, 0, low(min(y for _, y in px) + 2, s) - min(y for _, y in px) - 2) if px else px; sq = lambda px: squat(move(px, 0, round(min(1, s))), s - min(1, s)) if px else px
    def limb(i, dark=False):
        a = q.arms[i]; sd = (-1, 1)[i]
        if a == 'gone': return {}
        return flung(level, sd, a, s, dark) if a[0] == 'to' else sleeve(P, f, sd, a, s, dark)
    behind = lambda a: a == 'gone' or a[-1] == 'back'; loose_ = lambda a: not behind(a) and (a[0] == 'to' or a[2] == 'fist')
    out_ = {}; torso = {}
    if f == 'down':
        lay(out_, wings(level, q, s)) if max(q.tail) > 1 else None; [lay(torso, limb(i, True)) for i in (0, 1) if behind(q.arms[i])]
        lay(torso, {(a, b): 'k' for a in range(-10, 10) for b in range(low(-9, s), -1 - round(q.short * 1.2))})
        for i in (0, 1): lay(torso, move(leg((-1, 1)[i], f, q.legs[i], s), -x, 0)) if q.legs[i][2] == 'far' else None
        for i in (0, 1): lay(torso, move(leg((-1, 1)[i], f, q.legs[i], s), -x, 0)) if q.legs[i][2] not in ('far', 'knee') else None
        lay(torso, sq(piece(P['trunk']))); breath = BREATH[q.i % 8]
        for sd in (-1, 1):
            for n in ('coat',): lay(torso, {(a + sd * round(q.open * max(0, (b + 7) / 7)), b): c for (a, b), c in sq(cropped(side(P, f, n, sd), q.short)).items()})
        if 'hem' in P: lay(torso, {(a + (1 if a > 0 else -1) * round(q.open * max(0, (b + 7) / 7)), b): c for (a, b), c in sq(cropped(piece(P['hem']), q.short)).items()})
        lay(torso, rigid(piece(P['belt'])))
        for i in (0, 1): lay(torso, limb(i)) if not behind(q.arms[i]) and not loose_(q.arms[i]) else None
        for sd in (-1, 1): lay(torso, rigid(side(P, f, 'collar', sd)))
        for n in P: lay(torso, move(rigid(piece(P[n])), 0, breath)) if n[:3] == 'gun' else None
        for i in (0, 1): lay(torso, move(leg((-1, 1)[i], f, q.legs[i], s), -x, 0)) if q.legs[i][2] == 'knee' else None
        hx, hy = round(q.head[0]), round(q.head[1] + s) + breath
        late_ = [limb(i) for i in (0, 1) if loose_(q.arms[i])]
        out_ = {**out_, **move(ink(torso), x, 0)}
        [lay(out_, move(ink(a), x, 0)) for a in late_] if q.dive else None
        head = {}; [lay(head, move(piece(P[n]), hx, hy)) for n in ('face', 'hair', 'tail')]; head = move(head, x, 0); lay(out_, head); crown(out_, f, level, hatname, q, hx + x, hy, breath, bare=head)
        [lay(out_, move(ink(a), x, 0)) for a in late_] if not q.dive else None
        return sound(tidy(clean(ink(out_))))
    if q.bow:
        for i in (0, 1): lay(torso, move(leg((-1, 1)[i], f, q.legs[i], s), -x, 0))
        rise = q.bow - 1; coat = bowed(level, q, s, rise); top = min(y for _, y in coat); hx, hy = round(q.head[0]), round(q.head[1] + s); crown(out_, f, level, hatname, q, hx + x, hy, 0, False)
        for sd in (-1, 1): lay(torso, crook(level, sd, top + 4, rise))
        lay(torso, coat); lay(out_, move(ink(torso), x, 0)); return sound(tidy(ink(out_)))
    [lay(torso, limb(i, True)) for i in (0, 1) if behind(q.arms[i])]
    for i in (0, 1): lay(torso, move(leg((-1, 1)[i], f, q.legs[i], s), -x, 0)) if q.legs[i][2] != 'sole' else None
    for sd in (-1, 1): lay(torso, {p: c for p, c in sq(side(P, f, 'coat', sd)).items() if q.lift < 1.5 or p[1] < -4 - q.lift})
    if 'hem' in P and not q.lift: lay(torso, sq({(-1 - a, b): c for (a, b), c in piece(P['hem']).items()}))
    top = {(a, b): 'r' if q.skirt and a < 6 else 'w' for a in range(-9, 9) for b in range(low(-9, s), low(-5, s) + 1)}; torso = {p: c for p, c in torso.items() if p[1] <= low(-4, s) or p[1] > -3 or abs(p[0]) > 9 or c == 'n'}; lay(torso, {p: c for p, c in top.items() if p not in torso})
    for i in (0, 1): lay(torso, move(leg((-1, 1)[i], f, q.legs[i], s), -x, 0)) if q.legs[i][2] == 'sole' else None
    fly = tails(level, q, s) if q.skirt else panel(level, q, s); lay(torso, fly) if max(q.tail) < 4 else None
    for i in (0, 1): lay(torso, limb(i)) if not behind(q.arms[i]) else None
    if q.fly: lay(torso, wings(level, q, s, 'r'))
    lay(torso, fly) if max(q.tail) >= 4 or q.fly else None
    for sd in (-1, 1): lay(torso, rigid(side(P, f, 'collar', sd)))
    out_ = move(ink(torso), x, 0); hx, hy = round(q.head[0]), round(q.head[1] + s); lay(out_, move(back()['hair'], hx + x, hy)); crown(out_, f, level, hatname, q, hx + x, hy, 0); return sound(tidy(ink(out_)))
def holes(px):                                      # clear px shut in on all sides, fewer than five together
    xs = [x for x, _ in px]; ys = [y for _, y in px]; left = {(x, y) for x in range(min(xs) - 1, max(xs) + 2) for y in range(min(ys) - 1, max(ys) + 2)} - set(px); out_ = []
    while left:
        todo = [left.pop()]; got = set(todo)
        while todo:
            x, y = todo.pop(); new = {(x + a, y + b) for a in (-1, 0, 1) for b in (-1, 0, 1)} & left; left -= new; got |= new; todo += new
        if len(got) < 5: out_.append(got)
    return out_
def sound(px): px = whole(px); return Cell({**px, **{p: 'k' for q in holes(px) for p in q}}, True)
def whole(px):                                      # what hangs on nothing goes
    left, best = set(px), set()
    while left:
        todo = [left.pop()]; got = set(todo)
        while todo:
            x, y = todo.pop(); new = {(x + a, y + b) for a, b in N4} & left; left -= new; got |= new; todo += new
        best = max(best, got, key=len)
    return {p: c for p, c in px.items() if p in best}
def crown(out_, f, level, hatname, q, hx, hy, breath, hair=True, bare=()):      # plaits and hat, each late in its own way; the hat may tilt
    top, tails, hair_ = hat(hatname, level, f); hair_ = move(hair_, hx, hy); own = {}
    def hang(px, d):                                # a plait never reaches into the ground: it folds under its top, the bead stays
        a = min(y for _, y in px); n = max(round(q.curl), max(y for _, y in px) + hy + 2); return swing(px if n < 1 else {(x, y if y < a + 2 else y - n): c for (x, y), c in px.items() if y < a + 2 or y >= a + 2 + n}, d)
    pl = [move(hang(p, d), hx, hy) for p, d in zip(plaits(level, f) if hair else [], q.plait)]; pl = [{p: 'w' if c == 'u' else c for p, c in t.items()} for t in pl] if q.skirt else pl; tl = [move(swing(t, q.plait[1] * 1.4), hx, hy) for t in tails]; top = {(x + hx + round(q.hat[0]), y + hy + round(q.hat[1] + x * q.tilt)): c for (x, y), c in top.items()}
    for x, y in bare:                               # a hat that floats bares no skin: hair in its shade
        if hatname and out_[x, y] in 'ou' and y <= hy - 14: out_[x, y] = 'n'
    for px in (pl + tl + [hair_, top] if f == 'down' else pl + [hair_, top] + tl): lay(out_, px); own.update(px)
    for (x, y) in own:
        if out_.get((x, y), 'k') != 'k': [out_.setdefault((x + a, y + b), 'k') for a, b in N4]
# side: a step's foot path over 8 frames, on the ground from ahead to behind, then through the air back ahead
def path(k, long, high): k %= 8; return (long - k * long / 2, 0) if k <= 4 else (-long + (k - 4) * long / 2, -high * math.sin((k - 4) / 4 * math.pi) ** .8)
BOB = dict(run=(1, 2, 1, -1), walk=(0, 1, 1, 0))
def stride(f, i, run):                              # 8 frames, two steps: the foot down, the weight on it, through, off the ground
    act = 'run' if run else 'walk'; b = BOB[act] if f == 'right' or not run else (0, 1, -1, -2); sink, was = b[i % 4], b[(i - 1) % 4]; hat_ = min(0, was - sink); c = lambda k: math.cos(k * math.pi / 4)
    if f == 'right':
        n, o = (path(i + 1, 8, 5), path(i + 5, 8, 5)) if run else (path(i, 6, 3.4), path(i + 4, 6, 3.4)); a = c(i - .3)
        near_ = (-3.5 - 6.5 * a, -5.5 - 1.8 * abs(a) - (1.5 if a < 0 else 0)) if run else (-4 - 2.6 * a, -4.6 - .8 * abs(a))
        return Pose(sink=sink + (.4 if run else 0), lean=.22 if run else .05, tail=(5.6 + 1.2 * c(2 * i + 1)) if run else 1.5 + .6 * c(2 * i), plait=(-2.6 + 1.2 * c(2 * i - 2)) if run else -.6 + .8 * c(i - 1), hat=(0, hat_ if run else 0), near=near_, feet=(n, o), i=0)
    up = f == 'up'; legs = []; arms = []; k = [i % 8, (i + 4) % 8]          # the left leg on the picture, then the right one
    for j, p in enumerate(k):
        s = (-1, 1)[j]; mid = -s * (.5 if run else .3)
        if run: legs.append(((mid, 1, ''), (mid, 1, ''), (mid, 0, ''), (mid, 0, ''), (mid, 0, ''), (mid, -1, 'far'), (mid, -2, 'knee'), (mid, 0, 'knee'))[p] if not up else ((mid, 0, ''), (mid, 0, ''), (mid, 1, ''), (mid, 1, ''), (mid, 0, 'sole'), (mid, -1, 'sole'), (mid, -2, 'sole'), (mid, -1, ''))[p])
        else: legs.append(((mid, 1, ''), (mid, 1, ''), (mid, 0, ''), (mid, 0, ''), (mid, 0, 'far'), (mid, -1, 'far'), (mid, -1, ''), (mid, 0, ''))[p] if not up else ((mid, 0, ''), (mid, 0, ''), (mid, 1, ''), (mid, 1, ''), (mid, 0, 'sole'), (mid, -1, ''), (mid, -1, 'far'), (mid, 0, ''))[p])
        a = -c(p - .4)                              # the arm goes against the leg of its side
        if run: arms.append((-s * 3.4 * a, -4.6 * a, 'fist') if a > .25 else (s * 1.6 * -a, -2.6 * -a if a < 0 else -a, 'back' if a < -.25 else '') if not up else (s * 1.4 * -a, -3.4 * -a, 'fist') if a < -.25 else (-s * 5, -5, 'back') if a > .25 else (0, 0, ''))
        else: arms.append((-s * 1.2 * a, -1.6 * max(0, a) - .6 * max(0, -a), '')if (a > 0) != up else (s * .8 * abs(a), -1 * abs(a), ''))
    w = c(i - 1); late = c(i - 2)                   # the weight over the left foot, and what hangs after it
    if run: return Front(sink=sink, x=-1.2 * w, head=(.6 * w, 0), hat=(-.8 * late, max(-1, hat_)), tilt=.05 * late, plait=(-2.2 * late - 1, -2.2 * late + 1), arms=arms, legs=legs, tail=(4 + 4 * late, 4 - 4 * late) if not up else (5.5 + 2 * late, 5.5 - 2 * late), lift=4.5 if not up else 3.6 - .8 * c(2 * i - 1), skirt=up, wave=2 * i, short=2, swing=2 * late, open=1.2 - .5 * c(2 * i))
    return Front(sink=sink, x=-.8 * w, head=(.3 * w, 0), hat=(-.55 * late, 0), plait=(-1.3 * late, -1.3 * late), arms=arms, legs=legs, tail=(1.6 + late, 1.6 - late), lift=.8 + .4 * late if up else 1, wave=i, swing=(2.4 if up else 1.4) * late, open=.5)
def dash(f, i):                                     # crouched, off, two frames flat with the coat high behind, the foot ahead
    if f == 'right': return (Pose(sink=2.4, lean=.12, tail=1, near=(-7, -6), feet=((3, 0), (-6, 0))), Pose(sink=3, lean=.42, tail=5, plait=-2, near=(-10, -8), far=(6, -5), feet=((7, -1), (-9, 0)), hat=(-1, -1)), Pose(sink=3, lean=.55, tail=9, plait=-4, near=(-10, -8), far=(9, -7), feet=((10, -1), (-11, -3)), hat=(-1, -1)),
        Pose(sink=3, lean=.55, tail=11, plait=-5, near=(-10, -9), far=(9, -7), feet=((10, -1), (-11, -4)), hat=(-1, -1)), Pose(sink=3, lean=.35, tail=8, plait=-4, near=(-9, -6), far=(7, -4), feet=((9, 0), (-9, -2)), hat=(0, -1)))[i]
    u = f == 'up'; no = ('gone', 'gone')            # both arms are flung back under the flying coat
    if u: return (Front(sink=3, head=(0, 1), arms=((-1, 0, ''), (1, 0, '')), legs=((-1, 0, ''), (1, 0, '')), tail=(1, 1), plait=(-1, 1)), Front(sink=2, hat=(0, -1), arms=no, legs=((0, -1, ''), (0, 1, 'sole')), tail=(6, 6), fly=5, plait=(-2, 2), curl=2),
        Front(sink=2, head=(0, 1), arms=no, legs=((0, -1, 'sole'), (1, 1, 'sole')), tail=(9, 10), fly=9, wave=2, plait=(-3, 3), curl=3), Front(sink=2, head=(0, 1), tilt=.04, arms=no, legs=((0, -1, 'sole'), (1, 0, 'sole')), tail=(10, 9), fly=10, wave=5, plait=(-3, 3), curl=3), Front(sink=3, head=(0, 1), arms=no, legs=((-1, 0, ''), (1, 0, 'sole')), tail=(8, 8), fly=5, wave=7, plait=(-2, 2), curl=1))[i]
    return (Front(sink=3, head=(0, 1), arms=((-1, 0, ''), (1, 0, '')), legs=((-1, 0, ''), (1, 0, '')), tail=(3, 3), lift=1), Front(sink=2, head=(0, 2), arms=no, legs=((0, 0, 'far'), (0, 1, 'knee')), tail=(7, 7), lift=7, plait=(-2, 2), short=2, open=2, curl=2),
        Front(sink=2, head=(0, 4), hat=(0, 1), arms=no, legs=((0, -1, 'far'), (0, 2, 'knee')), tail=(10, 11), lift=11, wave=2, plait=(-3, 3), short=3, open=3, curl=3), Front(sink=2, head=(0, 4), hat=(0, 1), tilt=.04, arms=no, legs=((0, -1, 'far'), (0, 2, 'knee')), tail=(11, 10), lift=12, wave=5, plait=(-3, 3), short=3, open=3, curl=3),
        Front(sink=3, head=(0, 2), arms=no, legs=((-1, -1, 'far'), (0, 2, 'knee')), tail=(9, 9), lift=7, wave=7, plait=(-2, 2), short=2, open=2, curl=1))[i]
def land(f, i):                                     # out of the dash: the boots bite, low on one hand, the coat falls past him, he rises
    if f == 'right': return (Pose(sink=3, lean=-.1, tail=6, plait=2, near=(-3, -3), far=(8, -9), feet=((9, 0), (-6, 0)), hat=(1, -1)), Pose(sink=4, lean=.3, tail=3, plait=4, near=(8, -1), far=(-5, -9), feet=((8, 0), (-8, 0)), hat=(1, 1)), Pose(sink=4, lean=.34, tail=1, plait=2, near=(8, 0), far=(-6, -8), feet=((8, 0), (-8, 0)), hat=(0, 1)),
        Pose(sink=3, lean=.22, tail=0, plait=-1, near=(6, -2), feet=((7, 0), (-7, 0)), hat=(0, 0)), Pose(sink=1.4, lean=.08, plait=-1, near=(1, -3), feet=((4, 0), (-4, 0)), hat=(0, -1)), Pose(sink=.5, lean=.02, plait=0))[i]
    u = f == 'up'; hand = ('to', 9, -5, 13, -9) if not u else ('to', -9, -5, -13, -9); arms = lambda a, b: (a, b) if not u else (b, a); wide = ((-2, 0, ''), (2, 1, '')); m = -1 if u else 1
    return (Front(sink=3, x=-m, head=(0, 0), hat=(0, -1), tilt=-.05 * m, arms=(('to', -14, -4, -12, -8), ('to', 14, -6, 12, -9)), legs=wide, tail=(6, 6), lift=2, wave=1, plait=(1, -1), open=2, swing=1), Front(sink=5, x=m, head=(m, 2), hat=(0, 1), tilt=.06 * m, arms=arms(('to', -13 * m, -7, -14 * m, -10, 'back'), hand), legs=wide, tail=(3, 3), lift=1, wave=3, plait=(2, 2), open=3, swing=m),
        Front(sink=5, x=m, head=(m, 2), hat=(0, 1), tilt=.06 * m, arms=arms(('to', -12 * m, -6, -14 * m, -9, 'back'), hand), legs=wide, tail=(2, 2), wave=5, plait=(1, 1), open=2), Front(sink=4, x=m, head=(m, 1), arms=arms((-m, 0, ''), ('to', 10 * m, -5, 13 * m, -8)), legs=wide, tail=(2, 2), plait=(-1, -1), open=1), Front(sink=2, head=(0, 0), hat=(0, -1), arms=((-1, 0, ''), (1, 0, '')), legs=((-1, 0, ''), (1, 0, '')), plait=(-1, 1)), Front(sink=.6, hat=(0, 0), legs=((-.5, 0, ''), (.5, 0, ''))))[i]
def hurt(f, i):                                     # struck: head and hat thrown, arms up; folds over the wound, holds it, comes up
    if f == 'right': return (Pose(sink=0, lean=-.35, head=(-1, -1), hat=(-1, -4), tail=0, plait=5, near=(6, -12), far=(8, -9), feet=((5, -2), (-4, 0))), Pose(sink=1, lean=-.22, head=(0, 1), hat=(-2, -3), plait=4, near=(5, -8), far=(6, -7), feet=((5, 0), (-6, 0))), Pose(sink=3, lean=.26, head=(0, 1), hat=(0, 0), plait=-2, near=(5, -5), far=(5, -6), feet=((5, 0), (-6, 0))),
        Pose(sink=3, lean=.3, head=(0, 1), hat=(0, 1), plait=-1, near=(5, -5), far=(5, -6), feet=((5, 0), (-6, 0))), Pose(sink=1.6, lean=.12, plait=0, near=(4, -4), feet=((4, 0), (-4, 0))))[i]
    u = f == 'up'; m = -1 if u else 1; hold = (('to', 0, -8, -12, -7), ('to', 7, -6, 12, -9)) if not u else (('to', -8, -5, -14, -9, 'back'), ('to', 8, -5, 14, -9, 'back'))
    return (Front(sink=-1, x=2 * m, head=(2 * m, -1), hat=(m, -4), tilt=.16 * m, arms=(('to', -15, -14, -13, -9), ('to', 14, -17, 14, -10)), legs=((-1, 0, ''), (1, -2, 'knee' if not u else 'sole')), tail=(6, 4), lift=5 if not u else 2, plait=(4 * m, 4 * m), open=2, short=1, swing=2 * m), Front(sink=1, x=2 * m, head=(m, 1), hat=(2 * m, -4), tilt=.2 * m, arms=(('to', -14, -8, -13, -9), ('to', 14, -10, 14, -9)), legs=((-2, 0, ''), (2, 1, '')), tail=(5, 6) if not u else (2, 3), lift=2 if not u else .5, wave=2, plait=(3 * m, 3 * m), open=1, swing=m),
        Front(sink=4 - 2 * u, x=m, head=(0, 3), hat=(m, -1), tilt=.08 * m, arms=hold, legs=((-2, 0, ''), (2, 1, '')), tail=(3, 3), wave=4, plait=(-2, -1), open=1, bow=u * 2), Front(sink=4 - 2 * u, x=m, head=(0, 4), hat=(0, 1), arms=hold, legs=((-2, 0, ''), (2, 1, '')), tail=(1, 1), plait=(-1, 0), open=1, bow=u), Front(sink=2, head=(0, 1), arms=((0, 0, ''), (0, 0, '')) if u else (('to', -2, -7, -12, -6), (0, 0, '')), legs=((-1, 0, ''), (1, 0, ''))))[i]
def tired(f, i):                                    # bent over his knees; the back heaves, hat and plaits hang after it
    b = (0, -1, 0, 1)[i]; h = (1, 0, -1, 0)[i]
    if f == 'right': return Pose(sink=3 + .5 * b, lean=.42 + .03 * b, head=(1, 2 + (b > 0)), hat=(0, h if h < 1 else 0), tail=1, plait=(1.6, 2.4, 2, 1)[i], near=(6, -3), far=(8, -4), feet=((5, 0), (-6, 0)))
    u = f == 'up'; k = 'back' if u else ''
    return Front(sink=(2 if u else 4) + b, head=(0, 3 + (b > 0) if not u else 4), hat=(0, 0), arms=(('to', -7, -5 - b, -11 - 3 * u, -9 - b, k), ('to', 7, -5 - b, 11 + 3 * u, -9 - b, k)), legs=((-2, 0, ''), (2, 1, '')), tail=(1, 1), plait=((-1, 0, 1, 0)[i], (-1, 0, 1, 0)[i]), open=1, bow=u * (2 - b))
def drawn(f, level, hatname, p):                    # a pose may bring its own px (the gun's coat and the leap on it)
    if hasattr(p, 'own'): return Cell(p.own(level, f), True)
    return front(f, level, hatname, p) if isinstance(p, Front) else sound(cell(f, level, hatname, seen(f, p)).px)
def seen(f, p):                                     # from behind his sword hand is on the right
    if f == 'up': p.near, p.far = [(-1 - h[0], h[1]) if h else None for h in (p.near, p.far)]
    return p
ACTS = dict(idle=(8, 133, lambda f, i: Pose(i=i)), walk=(8, 80, lambda f, i: stride(f, i, False)), run=(8, 55, lambda f, i: stride(f, i, True)), dash=(5, 50, dash), land=(6, 60, land), hurt=(5, 66, hurt), tired=(4, 170, tired))
@functools.lru_cache(maxsize=None)
def frames(act, f, level, hatname): n, _, pose = ACTS[act]; return [drawn(f, level, hatname, pose(f, i)) for i in range(n)]
def paint(im, c, x, y, shade=True):
    p = im.load(); w = im.width; low = [q for q, v in c.px if v > -6] or [0]
    if shade:
        for dy, inset in ((-1, 1), (0, 0), (1, 1), (2, 3)):
            for dx in range(max(-x, min(low) + inset), min(w - x, max(low) + 1 - inset)): p[x + dx, y + dy] = RGB['g']
    for (dx, dy), v in c.px.items():
        if 0 <= x + dx < w and 0 <= y + dy < im.height: p[x + dx, y + dy] = RGB[v]
def strip(cells_):
    out_ = Image.new('RGB', (W * len(cells_), H)); g = grass_(W, H)
    for i, c in enumerate(cells_): q = g.copy(); paint(q, c, 32, GY); out_.paste(q, (i * W, 0))
    return out_
# the page's strips: the same frames in 33 ms steps on the stage, with the way he goes, dust and clods; 96x88, all facings
sys.path.insert(0, MINE); import scene
class Body(Act):                                    # a man given as a list of cells
    def __init__(s, c, x, y, cell_): super().__init__(c, {}, x, y, 'right'); s.now = cell_; c.acts.append(s)
    def cell(s): return s.now
    def draw(s, sc):
        q = s.now; r = 11 - min(5, s.lift * .15); sc.flat(Cell({(x, y): 'g' for x in range(-14, 15) for y in range(-2, 4) if (x / r) ** 2 + ((y - .5) / 2.6) ** 2 <= 1}), s.x, s.y)
        sc.put(Cell({p: 'W' if v != 'k' else 'k' for p, v in q.px.items()}, True) if s.flash > 0 else q, s.x, s.y, lift=s.lift, shadow=False, z=.5)
WAY = dict(right=(1, 0), down=(0, 1), up=(0, -1))
def show(act, f, level, hatname):
    c = scene.Stage(96, 88, seed=3); vx, vy = WAY[f]; F = lambda a: frames(a, f, level, hatname); idle = F('idle'); go = act in ('dash', 'hurt'); m = Body(c, 48, 62, idle[0]); home = m.x, m.y
    def kick(n, way, power=1.6):                    # clods and grass off a boot
        a = math.degrees(math.atan2(vy, vx)) + (180 if way < 0 else 0); x, y = m.x - vx * 13, m.y - (8 if vy > 0 else 0) + (3 if vy < 0 else 0); c.burst('dirt', x, y, 1, n, power, a, 70, lift=1.3, shape='chip', rest=10, glow=False, life=16); c.burst('turf', x, y, 1, n, power * 1.1, a, 90, lift=1.2, shape='leaf', rest=10, glow=False, life=16)
    def run():
        if act in ('idle', 'walk', 'run', 'tired'):
            hold_ = dict(idle=4, walk=3, run=2, tired=6)[act]
            for r in range(3 if act == 'run' else 1):
                scene.random.seed(3)                # the same clods every round, so the third round loops
                for i, q in enumerate(F(act)):
                    m.now = q
                    if act == 'run' and i % 4 == 0: kick(2, -1, 1.2)
                    for _ in range(hold_): yield
            return
        L = 40 if act == 'dash' else -9; seq = [('idle', 0, 7, 0)] + ([('dash', 0, 4, -.04), ('dash', 1, 2, .22), ('dash', 2, 3, .62), ('dash', 3, 3, .86), ('dash', 4, 2, .94), ('land', 0, 2, .98), ('land', 1, 3, 1), ('land', 2, 4, 1), ('land', 3, 3, 1), ('land', 4, 3, 1), ('land', 5, 3, 1)] if act == 'dash' else [('hurt', 0, 3, .6), ('hurt', 1, 3, .95), ('hurt', 2, 4, 1), ('hurt', 3, 6, 1), ('hurt', 4, 4, 1)]) + [('idle', 0, 6, 1), ('idle', 1, 8, 1)]
        x0, y0 = (home[0] - vx * L / 2, home[1] - vy * L / 2 * .8 + (4 if vy > 0 else 0)); was = 0; m.x, m.y = x0, y0
        for a, i, n, to in seq:
            m.now = F(a)[i]
            if (a, i) == ('dash', 1): kick(6, -1, 2.4); c.dust(m.x - vx * 4, m.y - vy, 7, vx or 1)
            if (a, i) == ('land', 0): c.dust(m.x + vx * 9, m.y + vy * 2, 5, -vx or 1)
            if (a, i) == ('hurt', 0): m.flash = 2; [c.burst('blood', m.x + sx * 9, m.y - 4, 9, 5 if vx else 4, 2.2, 0 if sx > 0 else 180, 60, lift=1.3, life=16) for sx in ((-1,) if vx else (-1, 1))]; [c.burst('dirt', m.x + sx * 10, m.y - 4, 1, 2, 1.4, 0 if sx > 0 else 180, 50, lift=1.1, shape='chip', rest=10, glow=False, life=16) for sx in ((-1,) if vx else (-1, 1))]
            for j in range(n):
                k = was + (to - was) * (j + 1) / n; m.x, m.y = x0 + vx * L * k, y0 + vy * L * .8 * k
                if a == 'dash' and i in (2, 3): c.floor(Cell({(q if vx else o, 0 if vx else q): 'g' for o in ((0,) if vx else (0, 1)) for q in range(5)}), m.x - vx * 16 + (0 if vx else (-9, 0, 8)[j % 3]), m.y + (j * 3 % 5 - 3 if vx else -vy * 9))
                yield
            was = to
    n = dict(idle=32, walk=24, run=48, tired=24, dash=59, hurt=47)[act]; return c.film(run(), n=n + 1)[32 if act == 'run' else 0:n]
def five(level, hatname):                           # right, front and back breathing side by side
    o = [Image.new('RGB', (144, 56)) for _ in range(8)]
    for i, im in enumerate(o):
        g = grass_(144, 56); [paint(g, frames('idle', f, level, hatname)[i], x, 44) for f, x in (('right', 25), ('down', 72), ('up', 119))]; im.paste(g, (0, 0))
    return o
def grass_(w, h):
    im = Image.new('RGB', (w, h), RGB['l']); r = 7; q = stage.SHEET.crop((32, 0, 48, 16)).convert('RGBA')
    for y in range(0, h, 16):
        for x in range(0, w, 16): r = (r * 1103515245 + 12345) & 0x7fffffff; im.paste(q, (x, y), q) if (r >> 16) % 3 == 0 else None
    return im
def save(fr, name): o = Image.new('RGB', (fr[0].width * len(fr), fr[0].height)); [o.paste(q, (i * q.width, 0)) for i, q in enumerate(fr)]; o.quantize(colors=32, dither=0).save(f'{OUT}/{name}.png')
def faults(c): return [len(q) for q in holes(c.px)], max(abs(x) for x, _ in c.px) > 30 or min(y for _, y in c.px) < -55 or max(y for _, y in c.px) > 6      # small holes, and px past the cell
def loose(c):                                       # px that hang on nothing: the count of each island but the man
    left, sizes = set(c.px), []
    while left:
        todo = [left.pop()]; n = 0
        while todo:
            x, y = todo.pop(); n += 1
            for a, b in N4:
                if (x + a, y + b) in left: left.remove((x + a, y + b)); todo.append((x + a, y + b))
        sizes.append(n)
    return sorted(sizes)[:-1]
if __name__ == '__main__':
    os.makedirs(OUT, exist_ok=True)
    if sys.argv[1:2] == ['look']:                   # look <hat> <level> <act>..: three facings, enlarged
        h, l, acts = sys.argv[2], int(sys.argv[3]), sys.argv[4:]; ims = [strip(frames(a, f, l, h)) for a in acts for f in ('right', 'down', 'up')]; k = 4
        o = Image.new('RGB', (max(i.width for i in ims), sum(44 for _ in ims)))
        for j, i in enumerate(ims): o.paste(i.crop((0, 18, i.width, 62)), (0, j * 44))
        o.resize((o.width * k, o.height * k), 0).save(f'{OUT}/look.png'); sys.exit()
    PAGE = 'tricorn', 2
    for l in (1, 2, 3): [save(five(l, h), f'page_idle_{h}_{l}') for h in HATS]
    for a in ('walk', 'run', 'dash', 'hurt', 'tired'): [save(show(a, f, PAGE[1], PAGE[0]), f'page_{a}_{f}') for f in WAY]
    if sys.argv[1:2] == ['page']: sys.exit()
    for a in ACTS:
        for f in ('down', 'right', 'up'):
            for h in HATS:
                for l in (1, 2, 3): strip(frames(a, f, l, h)).save(f'{OUT}/{a}_{h}_{f}_{l}.png'); [print('loose', a, h, f, l, i, loose(c)) for i, c in enumerate(frames(a, f, l, h)) if loose(c)]; [print('hole', a, h, f, l, i, faults(c)) for i, c in enumerate(frames(a, f, l, h)) if faults(c)[0] or faults(c)[1]]
