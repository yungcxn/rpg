# eyes.py: the Lure's small eyes as shots (the user 2026-12-25: "include smearing and effects to the small eyes tho to make visually clear that they are projectiles and
# do damage"). the scenes of lure3.py and lastone.py play as they are, twice: once blind to learn every flight and hit, once with the eyes drawn anew. nothing of theirs is
# moved, not one die is thrown more; from the frame heavy is let go every px is theirs. a comet, b dart, c breach
import functools, moves, keys, lure as base, lure3, lastone
from lure import *
class Blind:                                         # a scene that takes what is drawn and shows nothing
    def put(s, *a, **k): pass
    flat = over = put
class Aside:
    def __init__(s, sc, dx, du): s.sc, s.dx, s.du = sc, dx, du
    def put(s, cell, x, y, lift=0, **k): s.sc.put(cell, x + s.dx, y, lift=max(2, lift + s.du), **k)
BLIND = Blind(); INF = 10 ** 6; NONE = Cell({})
# the tape: what the scene did, frame by frame
class Tape:
    def __init__(s): s.at = []; s.flights = []; s.free = INF
def played(fn, level, tape, style=None):
    """fn(level) with every flight written to tape, or, with a style, drawn by it"""
    show = style is not None; keep = []; ctx = [None]
    def patch(o, k, v): keep.append((o, k, o[k] if isinstance(o, dict) else getattr(o, k))); o.__setitem__(k, v) if isinstance(o, dict) else setattr(o, k, v)
    def mute(c, n0):
        for b in c.bits[n0:]:
            if show and c.t + b.life + 1 < tape.free and b.ramp == RAMP_FLY[level]: b.cell = lambda: NONE
    def flight(c, L, kind): F = dict(lamp=L.i, kind=kind, t0=c.t, t1=c.t, hits=[]); tape.flights.append(F) if not show else 0; return F
    def watched(c, g, F):
        while True:
            was = ctx[0]; ctx[0] = F; n = len(c.each)
            try: next(g)
            except StopIteration: return
            finally:
                ctx[0] = was
                if show:
                    for i in range(n, len(c.each)): c.each[i] = quiet(c, c.each[i])
            F['t1'] = c.t; yield
    def quiet(c, d):
        def f(sc, t): n = len(c.bits); d(sc if t >= tape.free else BLIND, t); mute(c, n)
        return f
    def send(c, L, x, *a, **k): return (yield from watched(c, lure3_send(c, L, x, *a, **k), flight(c, L, 'out')))
    def back(c, L, *a, **k): return (yield from watched(c, base_back(c, L, *a, **k), flight(c, L, 'home')))
    def stream(c, x, y, *a, **k):
        if k.get('out'): return (yield from base_stream(c, x, y, *a, **k))
        L = min((q for q in c.lu.lamps if q.out), key=lambda q: math.hypot(q.x - x, q.y - y)); return (yield from watched(c, base_stream(c, x, y, *a, **k), flight(c, L, 'coat')))
    def sting(c, o, *a, **k):
        n = len(c.bits); base_sting(c, o, *a, **k)
        if ctx[0] is not None: ctx[0]['hits'].append((c.t, c.foes.index(o))); mute(c, n)
    def last(c, *a, **k):
        if not show: tape.free = c.t
        return (yield from last_(c, *a, **k))
    def draw(s, sc, t):
        if show: style.saw.append([(o.x, o.y, o.lift, o.high, o.hidden or bool(o.grip), o.big) for o in s.c.foes])      # for same.py: the foes went as they do
        if show and t < tape.free: return style.lamps(s, sc, t)
        if not show: tape.at.append(dict(lamps=[(L.x, L.y, L.up, L.out, L.hide) for L in s.lamps], home=[s.home(L.i) for L in s.lamps], me=(s.me.x, s.me.y, s.me.f), foes=[(o.x, o.y, o.lift, o.high, o.hidden or bool(o.grip), o.big) for o in s.c.foes]))
        lure_draw(s, sc, t)
    def begin(*a, **k):
        c, me, lu = start_(*a, **k)
        if not show: return c, me, lu
        style.begin(c, tape, level); m_ = me.draw
        def him(sc): x = me.x; me.x += style.recoil(c.t) if c.t < tape.free else 0; m_(sc); me.x = x
        me.draw = him; return c, me, lu
    def foe(s, c, *a, **k):
        prey_(s, c, *a, **k)
        if not show: return
        d_ = s.draw
        def f(sc):
            i = c.foes.index(s); x, w = s.x, s.flash
            if c.t < tape.free: s.x += style.jolt(i, c.t); s.flash = 2 if style.struck(i, c.t) else w
            d_(sc); s.x, s.flash = x, w
        s.draw = f
    lure3_send, base_back, base_stream, base_sting, last_, lure_draw, start_, prey_ = lure3.send, base.back, base.stream, base.sting, lastone.last, Lure.draw, base.start, Prey.__init__
    patch(lure3.NEW, 'send', send); patch(lure3, 'send', send); [patch(m, 'back', back) for m in (base, lure3, lastone)]; [patch(m, 'stream', stream) for m in (lure3, lastone)]; [patch(m, 'sting', sting) for m in (base, lure3)]
    patch(lastone, 'last', last); patch(Lure, 'draw', draw); [patch(m, 'start', begin) for m in (base, lure3, lastone)]; patch(Prey, '__init__', foe)
    try: return fn(level)
    finally: [o.__setitem__(k, v) if isinstance(o, dict) else setattr(o, k, v) for o, k, v in reversed(keep)]
from show import RAMP
RAMP_FLY = {l: RAMP.get(FLY[l], FLY[l]) for l in FLY}
# the way of an eye: knots in time, a smooth curve through them, and at rest the scene's own place with the swing of the brake on it
def hermite(K, t, soft_=.35, end=.8):
    """K: (t, (x, y, up)[, 'stop' or 'go'])"""
    if t <= K[0][0]: return K[0][1]
    if t >= K[-1][0]: return K[-1][1]
    def tan(i, out_):
        h = K[i][2] if len(K[i]) > 2 else None
        if h == 'go' or h == 'stop' and out_: return (0, 0, 0)      # it sticks, and tears itself loose
        a, b = K[max(0, i - 1)], K[i if h == 'stop' else min(len(K) - 1, i + 1)]; k = 1.3 if h == 'stop' else soft_ if i == 0 else end if i == len(K) - 1 else 1; return tuple(k * (q - p) / (b[0] - a[0]) for p, q in zip(a[1], b[1]))
    i = max(j for j in range(len(K) - 1) if K[j][0] <= t); h = K[i + 1][0] - K[i][0]; s = (t - K[i][0]) / h; A, B = tan(i, True), tan(i + 1, False); s2, s3 = s * s, s ** 3
    return tuple((2 * s3 - 3 * s2 + 1) * p + (s3 - 2 * s2 + s) * h * a + (3 * s2 - 2 * s3) * q + (s3 - s2) * h * b for p, q, a, b in zip(K[i][1], K[i + 1][1], A, B))
def u_low(p): return p[2] < 12
def ribbon(way, w, paint):                           # way: px a half step apart, the head first; w(s) half its width s px behind; paint(s, v from -1 to 1) -> letter
    px = {}; n = len(way)
    for i, (x, y) in enumerate(way):
        a, b = way[max(0, i - 2)], way[min(n - 1, i + 2)]; m = math.dist(a, b) or 1; nx, ny = (b[1] - a[1]) / m, (a[0] - b[0]) / m; s = i / 2; W = w(s)
        if W <= 0: continue
        for j in range(-math.ceil(W * 2), math.ceil(W * 2) + 1):
            v = j / 2
            if abs(v) > W: continue
            q = round(x + nx * v), round(y + ny * v)
            if q not in px:
                c = paint(s, v / W)
                if c: px[q] = c
    return px
def lens(ang, a, b, paint, at=(0, 0)):               # the eye's own shape: two bows that meet in a point at each end; paint(u, v) both -1 to 1
    def f(u, v): e = b * (1 - (u / a) ** 2) if abs(u) < a else -1; return paint(u / a, v / max(.3, e)) if abs(v) <= e else None
    return shape(f, ang, (a, b), at)
def moved(px, dx, dy): dx, dy = round(dx), round(dy); return {(x + dx, y + dy): v for (x, y), v in px.items()}
def sod(px, d): return {q: v for q, v in px.items() if q[1] <= d}      # nothing under the grass it stands in
class Style:
    hold = 0
    def begin(s, c, tape, l):
        s.c, s.T, s.l = c, tape, l; s.saw = []; s.ways = {}; s.hits = []; s.births = []; n = len(tape.at) - 1; s.end = n
        s.sim = lambda i, t: s._sim(i, t)
        for i in range(l): s.ways[i] = s.plan(i)
        for i in range(l): s.graze(i)
        for h in s.hits:                             # bursts that would lie on each other: the later is the thinner, the earlier is over sooner
            near = [q for q in s.hits if q is not h and abs(q['t'] - h['t']) < 8 and math.dist(s.foe(q['foe'], h['t'])[:2], s.foe(h['foe'], h['t'])[:2]) < 40]
            h['late'] = any(q['foe'] == h['foe'] and 0 <= h['t'] - q['t'] < 16 and (q['t'], q['lamp']) < (h['t'], h['lamp']) for q in s.hits if q is not h)      # the great eye opens once in a foe, who comes after tears lids and sparks off him
            h['slim'] = any((q['t'], q['side'], q['lamp']) < (h['t'], h['side'], h['lamp']) for q in near); h['cut'] = min([q['t'] - h['t'] + 3 for q in near if q['t'] > h['t']], default=99)
    def graze(s, i):                                 # led by the stick or on its way home it hurts as well: who it runs into flashes, jolts and bursts, his way is left as it is
        D = s.ways[i]
        for t in range(1, min(s.end, s.T.free - 8)):
            a = s.T.at[t]; F = next((F for F in reversed(D) if F['t0'] <= t), None)
            if F is None or a['lamps'][i][4] or not a['lamps'][i][3] or F['kind'] == 'out' and t <= F['tE'] + 11 or F['kind'] != 'out' and t > F['tE'] - 2: continue
            p, q = s.pos(D, i, t), s.pos(D, i, t - 1)
            if math.dist(p[:2], q[:2]) < 1.8: continue
            for j, (x, y, lift, high, away, big) in enumerate(a['foes']):
                if away or abs(x - p[0]) > 10 + 3 * big or abs(y - p[1]) > 9 or any(h['foe'] == j and abs(t - h['t']) < 16 for h in s.hits): continue
                s.hits.append(dict(t=t, foe=j, way=1 if p[0] >= q[0] else -1, ang=s.heading(D, i, t), side=False, lamp=i, graze=True))
    def struck(s, j, t): return any(h.get('graze') and h['foe'] == j and 0 <= t - h['t'] < 2 for h in s.hits)
    def _sim(s, i, t):
        n = s.end; t = max(0, min(n, t)); a = math.floor(t); b = min(n, a + 1); A, B = s.T.at[a]['lamps'][i], s.T.at[b]['lamps'][i]; k = t - a
        return tuple(lerp(A[j], B[j], k) for j in range(3)) if A[3] and B[3] else A[:3]
    def crest(s, i, t): a = s.T.at[max(0, min(s.end, t))]; x, u = a['home'][i]; return x, a['me'][1], u
    def foe(s, j, t): x, y, lift, high, *_ = s.T.at[max(0, min(s.end, t))]['foes'][j]; return x, y, lift + high * .6
    def plan(s, i):                                  # every flight of this lamp, knots and all
        Fs = []
        for F in sorted((F for F in s.T.flights if F['lamp'] == i and F['t0'] < s.T.free), key=lambda F: F['t0']):
            if Fs and F['kind'] != 'out' and Fs[-1]['kind'] in ('home', 'coat') and F['t0'] <= Fs[-1]['t1'] + 1: G = Fs[-1]; G['t1'] = max(G['t1'], F['t1']); G['hits'] += F['hits']; G['kind'] = 'coat'; continue
            Fs.append(dict(F, hits=list(F['hits'])))
        done = []
        for F in Fs:
            t0, t1 = F['t0'], F['t1']; prev = done[-1] if done and done[-1]['kind'] == 'out' else None; nxt = next((G['t0'] for G in Fs if G['t0'] > t0), INF); at = s.T.at; mx, my, f = at[t0]['me']
            p0 = s.pos(done, i, t0 - 1) if prev else s.crest(i, t0 - 1); F['birth'] = F['kind'] == 'out' and not prev; mx1, my1, f1 = at[min(s.end, t1)]['me']
            pe = s._sim(i, t1) if F['kind'] == 'out' else (mx1 + 4 * f1, my1, 13) if F['kind'] == 'coat' else s.crest(i, t1 + 1); hs = sorted(F['hits']); K = [(t0 - 1, p0)]; w = 1 if pe[0] >= p0[0] else -1; F['way'] = w
            main, side_, seen = [], [], set()
            for th, j in hs:                         # one a frame lies on its way, who is struck beside it gets a lash
                if any(j == g[1] for g in main + side_): continue
                (main if th not in seen else side_).append((th, j)); seen.add(th)
            for th, j in list(main):
                for sh, g in list(side_):            # the one nearer the straight way is gone through
                    if sh == th:
                        d = lambda q: abs(s.foe(q, th)[1] - lerp(p0[1], pe[1], min(1, max(0, (s.foe(q, th)[0] - p0[0]) / ((pe[0] - p0[0]) or 1)))))
                        if d(g) < d(j): main.remove((th, j)); side_.remove((sh, g)); main.append((sh, g)); side_.append((th, j)); j = g
            main.sort(); F['main'] = main; F['side'] = side_; first = main[0][0] if main else t1
            K += s.knots(F, K, main, pe, (mx, my, f), first, min(nxt, s.T.free) - 1); F['K'] = K; F['tE'] = K[-1][0]; done.append(F)
            for th, j in main: s.hits.append(dict(t=th, foe=j, way=w, ang=s.heading(done, i, th + .5), side=False, lamp=i))
            for th, j in side_: s.hits.append(dict(t=th, foe=j, way=w, ang=0 if w > 0 else 180, side=True, lamp=i))
            if F['birth']: s.births.append((t0, i, f))
        return done
    def knots(s, F, K, main, pe, me, first, cap):
        t0, t1 = F['t0'], F['t1']; w = F['way']; p0 = K[0][1]; mx, my, f = me; out = []
        if F['birth'] and first > t0 + 2: out.append((t0 + 1, (mx + 17 * f, my + 1, 13)))
        elif not F['birth'] and first > t0 + 3: out.append((t0 + 1, (p0[0] - 3 * w, p0[1], p0[2] + 2)))       # it draws back before it goes
        for th, j in main: x, y, u = s.foe(j, th); out.append((th, (x - 4 * w, y + 1, u)))
        if not main: k = .55; out.append((t0 + (t1 - t0) * .6, (lerp(p0[0], pe[0], .5), lerp(p0[1], pe[1], .5) + 5 * (1 if pe[1] >= p0[1] else -1), lerp(p0[2], pe[2], .5) + (4 if F['kind'] != 'out' else -3))))
        out.append((max(t1, (main[-1][0] if main else 0) + 2), pe)); return out
    def pos(s, done, i, t):
        F = next((F for F in reversed(done) if F['t0'] - 1 <= t), None)
        if F is None: return s.crest(i, round(t))
        if t <= F['tE'] or F['kind'] != 'out': return hermite(F['K'], t)
        e = F['tE']; a, b = hermite(F['K'], e - .01), hermite(F['K'], e - .51); v = [max(-9, min(9, (p - q) * 2)) for p, q in zip(a, b)]; d = t - e; k = d * math.exp(-d / 3) * math.cos(d * .5) if d < 24 else 0; x, y, u = s._sim(i, t); u -= s.stoop(i, t, d); cx, cu = s.clear(i, t); x += cx * min(1, d / 6); u += cu * min(1, d / 6); ax, ay, au = hermite(F['K'], e); sx, sy, su = s._sim(i, e); m = max(0, 1 - d / 5); fx, fu = s.apart(i, t); x += fx * (1 - m); u += fu * (1 - m); return x + v[0] * k + (ax - sx) * m, y + v[1] * k * .6 + (ay - sy) * m, u + v[2] * k * .5 + (au - su) * m
    def apart(s, i, t):                              # where they hang together they hang side by side: every one is seen
        a = b = 0
        for q in range(-4, 5):
            A = s.T.at[max(0, min(s.end, round(t) + q))]['lamps']; me = A[i]
            for j, o in enumerate(A):
                if j != i and me[3] and o[3]: k = min(1, max(0, 1.6 - math.dist((me[0], me[1] - me[2]), (o[0], o[1] - o[2])) / 13)) / 9; a += ((0, 8, -8)[i] - (0, 8, -8)[j]) * k / 2; b += ((5, -3, -3)[i] - (5, -3, -3)[j]) * k / 2
        return a, b
    def stoop(s, i, t, d):                           # led, it comes down to where it hits
        if d < 9 or u_low(s._sim(i, t)): return 0
        return 9 * min(1, (d - 9) / 4) * sum(min(1, math.dist(s._sim(i, t + q - .5)[:2], s._sim(i, t + q + .5)[:2]) / 2) for q in (-2, -1, 0, 1, 2)) / 5
    def led(s, i, t): return min(1, sum(min(1, math.dist(s._sim(i, t + q - .5)[:2], s._sim(i, t + q + .5)[:2]) / 2) for q in (-2, -1, 0, 1, 2)) / 4)
    def spot(s, i, t): (x, y, u), (a, b) = s._sim(i, t), s.apart(i, t); return x + a, y - u - b
    room = 24
    def covers(s, i, t, dx=0, up=0):                 # the foes it would hang over: (how much of it lies on him, his y)
        x, y = s.spot(i, t); x += dx; y -= up; out = []
        for X, Y, lift, high, away, big in s.T.at[max(0, min(s.end, round(t)))]['foes']:
            w = 19 if big else 15; b = Y - lift; a = b - 2 * high - 5; m = min(w - abs(X - x), y + 5 - a, b - y + 5)
            if not away and m > 0: out.append((m, Y))
        return out
    @functools.lru_cache(maxsize=None)
    def need(s, i, t):
        k = 1 - s.led(i, t); q = min(((dx, up) for dx in (0, 5, -5, 10, -10, 15, -15) for up in range(0, s.room + 1, 3)), key=lambda q: 9 * sum(m for m, _ in s.covers(i, t, *q)) + abs(q[0]) * 1.1 + q[1]); return q[0] * k, q[1] * k
    def clear(s, i, t):                              # bait hangs beside or over who came to it, never in his face
        t = round(t); A = [s.need(i, t + q) for q in range(-5, 6)]; return sum(q[0] for q in A) / 11, sum(q[1] for q in A) / 11
    def scr(s, done, i, t): x, y, u = s.pos(done, i, t); return x, y - u
    def heading(s, done, i, t): a, b = s.scr(done, i, t), s.scr(done, i, t - .6); return math.degrees(math.atan2(a[1] - b[1], a[0] - b[0]))
    def way(s, i, t, frames=3.4, most=28, since=-INF):         # where it was, half a px a step, the head first
        D = s.ways[i]; F = next((F for F in reversed(D) if F['t0'] - 1 <= t), None); led = F and F['kind'] == 'out' and t > F['tE'] + 11; frames, most = (7, min(most, 20)) if led else (frames, most); out = [s.scr(D, i, t)]; far = 0; last_ = out[0]; q = t
        while q > max(t - frames, since) and far < most:
            q -= 1 / 14; p = s.scr(D, i, q); d = math.dist(last_, p)
            while d >= .5: k = .5 / d; last_ = (lerp(last_[0], p[0], k), lerp(last_[1], p[1], k)); out.append(last_); far += .5; d = math.dist(last_, p)
        F = next((F for F in reversed(D) if F['t0'] - 1 <= t), None); d = t - F['tE'] if F else 0; return out[:round(most * 2 * (max(0, 1 - d / 5) if 0 < d < 12 else 1))]
    def nose(s, i, t, F, P):                         # where it looks: ahead, and braking still where it flew
        if 0 < t - F['tE'] < 4: return level_(s.heading(s.ways[i], i, F['tE']), 28)
        g = way_ang(P, 0) if len(P) > 3 else 0 if F['way'] > 0 else 180; return level_(g, 28) if F['main'] and t > F['main'][-1][0] else level_(g, 42)      # once it is through it rights itself
    def recoil(s, t): return sum((-3, -3, -2, -1)[t - t0] * f for t0, i, f in s.births if 0 <= t - t0 < 4)
    def jolt(s, j, t): return sum((3, 6, 5, 3, 2, 1)[t - h['t']] * h['way'] * (.5 if s.T.at[h['t']]['foes'][j][5] else 1) for h in s.hits if h['foe'] == j and 0 <= t - h['t'] < 6)
    def lamps(s, lu, sc, t):
        lu.step(); me, l, c = lu.me, lu.l, lu.c; fly = set(); off = {}
        for i, L in enumerate(lu.lamps):
            if L.lit > .5 and i == 0 and not L.out and not L.hide and not me.hidden: lu.blades(sc, L.x, L.y + 2, (9, 11, 14)[l - 1], t)
            D = s.ways[i]; F = next((F for F in reversed(D) if F['t0'] <= t), None)
            if me.hidden or F is None: continue
            on = t <= F['tE']; tail = not on and t - F['tE'] < 5
            if on or tail and F['kind'] == 'out': fly.add(i)
            if L.hide or (F['kind'] != 'out' and not on and not tail): continue
            x, y, u = s.pos(D, i, t)
            if F['kind'] == 'out' and not (on or tail) and not L.out: continue
            v = math.dist(s.scr(D, i, t), s.scr(D, i, t - 1)); moving = on or t - F['tE'] < 3 or s.led(i, t) > .5 and t - F['tE'] > 11
            z = min(7, me.y - y - .8) if abs(x - me.x) < 15 else 7; b = getattr(c, 'beast', None)
            if not moving: z = min([z, *(Y - y - .6 for _, Y in s.covers(i, t, *s.clear(i, t)))])
            if b and b.on and b.up > 0 and abs(x - b.x) < b.R + (45 if on else 12) and y > b.y - 40:      # where the great one is up they are out, and come home from behind it
                if not on: fly.add(i); continue
                z = b.y - b.R * .36 - 3 - y
            off[i] = (x - L.x, u - L.up)
            gone = F['kind'] != 'out' and not on
            if not gone: lu.blades(sc, x, y + 2, (11, 14, 16)[l - 1], t); sc.flat(Cell({(a, b): 'g' for a in range(-4, 5) for b in (0, 1) if abs(a) + b < 5}), x, y)
            s.eye(sc, t, i, F, x, y, u, v, moving, gone, z)
        for h in s.hits:
            if t >= h['t']: s.hit(sc, t, t - h['t'], h)
        for t0, i, f in s.births:
            if -4 <= t - t0 < 4: s.birth(sc, t, t - t0, i, f)
        M = lu.motes; real = c.sc; order = {id(m): n for n, m in enumerate(M)}; left = []
        for i in (None, 0, 1, 2):                    # what lives round a lamp keeps to where it is drawn
            lu.motes = [m for m in M if (m['on'].i if m['on'] is not None else None) == i]; c.sc = BLIND if i in fly else Aside(real, *off[i]) if i in off else real; lu.moving(); left += lu.motes
        c.sc = real; lu.motes = sorted(left, key=lambda m: order[id(m)])
    def lash(s, sc, t, k, h, x, y, u):               # who is struck beside its way: a whip of its light cuts over to him
        X, Y = s.scr(s.ways[h['lamp']], h['lamp'], h['t'] - .5); l = s.l; W = bowed((X - x, Y - y + u), (0, 0), 6 * h['way']); N = len(W); tone = lambda m, v: 'yos'[l - 1]
        sc.put(Cell(edged([lick(W, 2, round(N * (.55, .4, .25)[k]), lambda m: 1.2 * m, 1.6, tone), lick(W, round(N * .5), N - 2, lambda m: 1.4 - 2 * m, 1.1, tone, True) if k < 1 else {}], 'nkk'[l - 1]), True), x, y, lift=u, shadow=False, z=7)
    def birth(s, sc, t, k, i, f): pass
    def eye(s, *a): pass
    def hit(s, *a): pass
def thrown(sc, k, n, x, y, up, ang, wide, speed, seed, draw, g=.16, z=8, f=1):      # n pieces off one place, their ways known beforehand; draw(j, k, angle) -> px
    for j in range(n):
        a = math.radians(ang + wide * ((j + .5) / n - .5) + 14 * (noise2(j, seed) - .5)); v = speed * (.6 + .6 * noise2(j, seed, 2)); q = (1 - .86 ** k) / .14; dx, du = math.cos(a) * v * q, -math.sin(a) * v * q + 1.1 * k * .5 - g * k * k * .5
        if up + du < 0: continue
        va, vb = math.cos(a) * v * .86 ** k, math.sin(a) * v * .86 ** k - .55 + g * k; px = draw(j, k, math.degrees(math.atan2(vb, va)))
        if px: sc.put(Cell(px, True), x + dx, y, lift=up + du, shadow=False, z=z)
IRIS = {1: 'yb', 2: 'so', 3: 'so'}; LID = {1: 'bb', 2: 'ow', 3: 'sk'}; SHADE = {1: 'W', 2: 's', 3: 'y'}      # iris and its rim; the lid's lit edge and its body; the white under the lid
def eyed(l, af, ab, up, dn, look=(0, 0), r=2.9, open_=1.0, lid=1.6, slit=1.1, p=1.8, low=0):
    """an eye that is wide and has corners: f(u, v) -> letter. af, ab its corners ahead and behind, up, dn its bows; open_ 0 to 1 how far the upper lid is off the lower, low px of lower lid"""
    r *= .88 if l == 1 else 1
    def f(u, v):
        A = af if u > 0 else ab; m = 1 - (max(0, abs(u) - .8) / A) ** p if abs(u) < A else -1
        if m <= 0 or v < -up * m - .01 or v > dn * m + .01: return
        edge = lerp(dn * m + .3, -up * m + lid * m ** .5, open_)
        if v < edge: return ('W' if l == 1 else 's') if open_ < .2 and abs(v - dn * m * .45) < .55 and m > .25 else LID[l][0] if v > edge - 1 else LID[l][1]
        if low and v > dn * m - low * m ** .5: return LID[l][1] if v > dn * m - low * m ** .5 + 1 else LID[l][0]
        d = math.hypot(u - look[0], (v - look[1]) * .92); q = 1 - ((v - look[1]) / (r + .3)) ** 2
        if q > 0 and abs(u - look[0]) < slit * q + .15: return 'k'
        if d < r: return IRIS[l][0] if d < r - .9 else IRIS[l][1]
        return SHADE[l] if v < edge + 1 and l != 3 or v > dn * m - .8 else 'W'
    return f
def aimed(f, ang, box):                              # turned to ang, never on its head: its upper lid stays above
    if math.cos(math.radians(ang)) >= 0: return shape(f, ang, box)
    return {(-x, y): v for (x, y), v in shape(f, 180 - ang, box).items()}
def eyeball(l, ang, a=7.2, b=4.0, look=1.0, lid=0.0):      # the eye in flight: its corner is its point, slit and iris ahead
    return rim(aimed(eyed(l, a, a * .82, b, b * .92, (look, .2), min(3, b * .8), 1 - lid, (1.1, 2, 1.5)[l - 1], 1.2, 2.2), ang, (a, b)), 'k')
def lick(Q, n0, n1, off, w, paint, loose=False):     # a torn piece of a smear along its way, off(m) px aside; loose: it hangs on nothing, pointed at both ends
    out = []; N = len(Q)
    for i in range(max(0, n0), min(N, n1)):
        a, b = Q[max(0, i - 3)], Q[min(N - 1, i + 3)]; m = math.dist(a, b) or 1; o = off((i - n0) / max(1, n1 - n0)); out.append((Q[i][0] + (b[1] - a[1]) / m * o, Q[i][1] - (b[0] - a[0]) / m * o))
    L = max(1, len(out) / 2); return ribbon(out, lambda q: w * math.sin(math.pi * min(1, q / L) ** .7) ** 1.4 - .1 if loose else w * max(0, 1 - q / L) ** .85 + .25, lambda q, v: '!' if q > L - 2.6 and L > 5 else paint(q / L, v)) if len(out) > 3 else {}
def edged(parts, e):                                 # each piece with its own dark edge, no edge over another's light
    px = {}; [px.update({a: e for a, v in q.items() if v == '!'}) for q in parts]; parts = [{a: v for a, v in q.items() if v != '!'} for q in parts]      # ! a tip: it runs out thin, the edge ends no piece in a knob
    [px.update(rim(q, e)) for q in parts if q]; [px.update(q) for q in parts]; return px
def arm(Q, n0, n1, off, w0, w1, paint):              # a limb of a smear: a stretch of its way, drawn aside by off(m) px
    out = []; N = len(Q)
    for i in range(n0, min(N, n1)):
        a, b = Q[max(0, i - 3)], Q[min(N - 1, i + 3)]; m = math.dist(a, b) or 1; o = off((i - n0) / max(1, n1 - n0)); out.append((Q[i][0] + (b[1] - a[1]) / m * o, Q[i][1] - (b[0] - a[0]) / m * o))
    L = max(1, len(out) / 2); return ribbon(out, lambda q: w0 + (w1 - w0) * (q / L) ** .8, lambda q, v: paint(q / L, v)) if len(out) > 3 else {}
class Comet(Style):
    """a: it stretches along its way, iris ahead, and its light is torn off it in licks"""
    def crowd(s, t): return sum(any(F['t0'] <= t <= F['tE'] + 2 for F in D) for D in s.ways.values()) > 1
    def smear(s, l, Q, t, w, thin=False):            # broken licks, the widest right behind the eye. 1 three laps of water and a drop 2 fire, flames stand off its back 3 two arms of the dark with a gold edge and what is torn off them
        N = len(Q); sg = -1 if Q[-1][0] < 0 else 1; j_ = .05 * math.sin(t * 2.3); at = lambda q: round(N * q); parts = []      # sg: which side is up
        def tone(o):                                 # o: where on the smear's whole length its piece begins and ends
            def f(m, v):
                g = lerp(o[0], o[1], m); h = v * o[2]
                if l == 1: return 'y' if g < .8 and h < .5 else 'b'
                if l == 2: return 's' if g < .45 and abs(v) < .5 else 'o' if g < .7 else 'r'
                return 's' if h < -.35 and m > .06 or m > .84 else 'k'
            return f
        T = ((.10, .62 + j_, 4.2, 1.6, 1.35, -1, 0), (.14, .48 - j_, 4.0, 2.6, 1.15, 1, 0), (.38 + j_, .78, -.3, .5, 1.3, 1, 1), (.74, 1.0, 1.1, .1, .9, -1, 1)) if l < 3 else \
            ((.08, .76 + j_, 4.2, 3.4, 1.7, -1, 0), (.12, .54 - j_, 4.0, 3.2, 1.4, 1, 0), (.40, .72 + j_, .2, .6, 1.3, 1, 1), (.82, 1.0, 2.6, .8, 1.0, -1, 1))      # the two that come off its lids run beside it: right behind the eye there is nothing
        for a, b, o0, o1, w0, side, loose in T[:2 if thin or N < 44 else 4]: parts.append(lick(Q, at(a), at(b), lambda m, o0=o0, o1=o1, side=side: sg * side * lerp(o0, o1, m), w0 * w * (.8 if thin else 1), tone((a, b, side)), loose))
        if l == 2:
            P = [(a, b) for a, b in Q]
            for j, q in enumerate((.34, .52, .72)[:0 if thin else 3]): a, b = P[min(N - 1, at(q))]; g = way_ang(P, at(q)); parts.insert(0, flame(a, b - 3 + 3 * q, g + (152 if g_up(g) else -152), (6, 5.5, 4)[j] * (.7 + .6 * noise2(t, j, 7)), 1.7))
        return edged(parts, 'nwk'[l - 1])
    def eye(s, sc, t, i, F, x, y, u, v, moving, gone, z):
        l = s.l; X, Y = x, y - u; thin = s.crowd(t); P = s.way(i, t, (3.2, 3.2, 3.6)[l - 1] * (.8 if thin else 1), (25, 27, 30)[l - 1] * (.6 if thin else 1))
        if len(P) > 9 and moving: sc.put(Cell(s.smear(l, [(a - X, b - Y) for a, b in P], t, 1, thin), True), X, y, lift=u, shadow=False, z=z - .1)
        if gone: return
        if moving: g = s.nose(i, t, F, P); q = s.grown(F, t); sc.put(Cell(eyeball(l, g, (7.6 if v > 5 else 6.6) * q, 4.1 * q ** .7), True), X, y, lift=u, shadow=False, z=z)
        else: s.rest(sc, t, i, F, x, y, u, z)
    def grown(s, F, t): return (.62, .8, .94)[int(t - F['t0'])] if F['birth'] and 0 <= t - F['t0'] < 3 else (.88, .78, .7)[min(2, int(t - F['tE']))] if 0 < t - F['tE'] < 3 else 1      # small off his crest, small where it comes to rest
    def look(s, i, t):                               # its slit goes after the nearest foe, a little late
        a = b = 0
        for q in range(max(0, t - 6), t + 1):
            A = s.T.at[min(q, s.end)]; X, Y, U = A['lamps'][i][:3]; near = min(((x - X, y - Y) for x, y, _, _, away, _ in A['foes'] if not away), key=lambda d: math.hypot(*d), default=(20, 0)); m = max(14, math.hypot(*near)); a += near[0] / m / 7; b += near[1] / m / 7
        return 2.3 * a, .7 * b + .3
    def awake(s, i, t, F): return little(s.l, s.look(i, t), mood(t, i, F))
    def glow(s, sc, t, i, x, y):                     # the low flicker of its light on the grass under it: a wide slit of it, never whole
        l = s.l; A, B, C, D = INKS[l]; r = (7, 8, 9)[l - 1] + noise2(t // 3, i, 5) * 2.5; px = {}
        for a in range(-10, 11):
            h = 2.2 * (1 - (a / r) ** 2) if abs(a) < r else -1
            for b in range(-2, 3):
                if abs(b) <= h and noise2(a // 2, b * 3 + t // 4, i + 11) > .5: px[a, b + 1] = B if abs(a) < r * .55 else C if l < 3 else 'n'
        sc.flat(Cell(px, True), x, y)
    def rest(s, sc, t, i, F, x, y, u, z):            # it hangs by its own light: what is left of the smear stands up off its back and licks. 1 water 2 fire 3 dark, gold at its edge
        l = s.l; s.glow(sc, t, i, x, y); w = -F['way']; n = 6.5 + 1.4 * math.sin(t * .31 + i) + (0, .5, 1.5)[l - 1]; q = []
        for a, m_, b in ((4, 1, 1.35), (2, .6, 1.0))[:1 if l == 1 else 2]:
            W = [(w * (a + j * .3 + 1.2 * math.sin(j * .3 - t * .33 + i + a) * j / 14), -.8 - j * .4) for j in range(round(n * 2 * m_) + 3)]
            q.append(lick(W, 0, len(W), lambda m: 0, b, lambda m, v: ('y' if m < .5 else 'b') if l == 1 else ('s' if m < .4 else 'o' if m < .75 else 'r') if l == 2 else ('s' if v * w > .1 or m > .7 else 'k')))
        k = (t + i * 9) % 24
        if k < 9: q.append(lens(-90, 1.8 - k * .1, .7, lambda p, v: 'yos'[l - 1], (round(w * (6.5 + .6 * n + .5 * math.sin(t * .4))), round(-n - 1 - k * .5))))
        sc.put(Cell({**edged(q, 'nkk'[l - 1]), **s.awake(i, t, F)}, True), x, y, lift=u, shadow=False, z=z)
    def birth(s, sc, t, k, i, f):                    # its place in the crest flares, the eye is torn out as small as it is: the hole flares backward
        l = s.l; x, y, u = s.crest(i, t); px = {}
        if k < 0:
            for j, g in enumerate((112, 158, 70)): g = g if f > 0 else 180 - g; n = (3, 5, 7.5, 9)[k + 4] * (1, .8, .6)[j] * (.85, 1, 1.05)[l - 1]; a = math.radians(g); px.update(lens(-g, n / 2, (1.2, 1.5, 1.8, 1.9)[k + 4], lambda p, v: ('W' if k > -3 and p < -.1 else 'y') if l == 1 else ('s' if p < 0 else 'o') if l == 2 else ('s' if abs(v) > .35 or p > .3 else 'k'), (round(math.cos(a) * (2.5 + n / 2)), round(-math.sin(a) * (2.5 + n / 2)))))
            sc.put(Cell(rim(px, 'nkk'[l - 1]), True), x, y, lift=u, shadow=False, z=-1)
            if k > -3: sc.put(Cell(little(l, (2 * f, 0), 1, 3.6, 2.9, 2.5, .8), True), x, y, lift=u, shadow=False, z=1)
            return
        for j, g in enumerate((158, 214, 262)): n = (5, 9, 7, 4)[k] * (1.1, .8, .65)[j] * (.8, .95, 1.1)[l - 1]; o = (1, 3, 6, 9)[k]; g = g if f > 0 else 180 - g; a = math.radians(g); px.update(lens(g, n / 2, (1.5, 1.6, 1.2, .8)[k], lambda p, v: 'W' if k < 1 and abs(v) < .4 else 'yos'[l - 1], (round(math.cos(a) * (o + n / 2)), round(math.sin(a) * (o + n / 2)))))
        sc.put(Cell(rim(px, 'k'), True), x, y, lift=u, shadow=False, z=-1)
    def hit(s, sc, t, k, h):                         # it goes through: a great eye is torn open across him, and its two lids are blown off his far side
        l = s.l; x, y, u = s.foe(h['foe'], t); g = level_(h['ang']); w = 1 if math.cos(math.radians(g)) >= 0 else -1; sz = (.88, 1, 1.12)[l - 1] * (.72 if h['side'] or h['slim'] else 1); ca, sa = math.cos(math.radians(g)), math.sin(math.radians(g))
        if h['side'] and k < 3 and s.T.at[h['t']]['lamps'][h['lamp']][3]: s.lash(sc, t, k, h, x, y, u)
        if k < 2 and not h['late'] and not h.get('graze'): a, b, o = ((9, 3.4, -2), (13.5, 5.2, 4))[k]; sc.put(Cell(rim(aimed(eyed(l, a * sz, a * .9 * sz, b * sz, b * .9 * sz, (1.5, .2), b * .8 * sz, 1, 1.4, (1, 1.7)[k], 1.8), g, (a * sz, b * sz)), 'k'), True), x + ca * o, y, lift=u - sa * o, shadow=False, z=7.5)
        elif k < (5 if h['slim'] else 7) and k < h['cut']:
            j = max(0, k - 2); parts = []
            for f_ in (-1, 1): c = flung(l, f_, (11, 10.5, 9, 7, 4.5)[j] * sz, (3, 2.8, 2.3, 1.7, 1.1)[j] * sz, g, w, 12 * j + 6, (6, 9, 11.5, 13.5, 15)[j] * sz, (3.6, 5.6, 7.4, 8.8, 10)[j] * sz); parts.append(c)
            sc.put(Cell(edged(parts, 'nkk'[l - 1]), True), x, y, lift=u, shadow=False, z=7.5)
        if k > 1 and k < h['cut'] + 3: thrown(sc, k, 2 if h['side'] or h['slim'] else 4, x + ca * 6, y, u - sa * 6, -g, 90, (3.6, 4, 4.4)[l - 1], h['t'] + h['foe'], lambda j, k, a: shard(l, a, k, 10, j), z=8)
        if l == 3 and 1 < k < 20 and not h['slim'] and not h['late']: sc.put(Cell(wound(k, h['way']), True), x, y, lift=u, shadow=False, z=3)
def level_(g, most=32):                              # an eye is wide: whatever way it came, it opens no steeper than this
    g = (g + 180) % 360 - 180; return max(-most, min(most, g)) if abs(g) <= 90 else 180 + max(-most, min(most, (g + 360) % 360 - 180))
def flung(l, f_, a, b, g, w, turn, ahead, aside, spikes=0):      # a lid torn off, f_ -1 the upper, 1 the lower: a bow thick in its middle, hollow to the eye it was on
    ca, sa = math.cos(math.radians(g)), math.sin(math.radians(g)); nx, ny = (-sa * w, ca * w)      # n points down
    def paint(p, v):
        r = v * f_
        if r < -.2 + .5 * (1 - p * p): return
        return LID[l][0] if r < .62 else 'bwk'[l - 1]
    ang = g + turn * f_ * w * -1; return lens(ang, a, b * 2, lambda p, v: paint(p, v * (1 if math.cos(math.radians(ang)) >= 0 else -1)), (round(ca * ahead + nx * aside * f_), round(sa * ahead + ny * aside * f_)))
def bowed(a, b, bow):                                # a bent way from a to b, half a px a step, b first
    n = max(4, round(math.dist(a, b) * 2)); m = math.dist(a, b) or 1; nx, ny = -(b[1] - a[1]) / m, (b[0] - a[0]) / m; return [(lerp(b[0], a[0], i / n) + nx * bow * math.sin(i / n * math.pi), lerp(b[1], a[1], i / n) + ny * bow * math.sin(i / n * math.pi)) for i in range(n + 1)]
def wound(k, w):                                     # 3: the hole it went in by is an eye of the deep, it looks after the one that made it, and shuts
    b = 2.6 if k < 13 else 2.6 - (k - 13) * .35
    return rim(lens(-8 * w, 5.4, max(.6, b), lambda p, v: 'k' if abs(p - .2 * w) < .16 else 's' if abs(p - .2 * w) < .42 else 'W' if b > 1 else 'k'), 'k')
def way_ang(P, i): a, b = P[min(len(P) - 1, i + 6)], P[max(0, i - 1)]; return math.degrees(math.atan2(b[1] - a[1], b[0] - a[0]))
def g_up(g): return math.cos(math.radians(g)) < 0
def flame(x, y, g, n, w0):
    px = {}; a = math.radians(g)
    for i in range(round(n * 2)):
        m = i / max(1, n * 2); w = w0 * (1 - m) ** .8; X, Y = x + math.cos(a) * i / 2, y + math.sin(a) * i / 2 - 2.5 * m * m
        for d in range(-3, 4):
            if abs(d) <= w and (round(X), round(Y + d)) not in px or d == 0: px[round(X + d * abs(math.sin(a))), round(Y + d * abs(math.cos(a)))] = 's' if m < .4 and abs(d) < 2 else 'o' if m < .75 else 'r'
    return px
def shard(l, a, k, n, j):                            # a torn piece of an eye: a sliver along its way
    if k >= n - j % 3: return
    r = (5 - k * .35) * (1 if j % 2 else .75)
    if r < 1.2: return
    return rim(lens(a, r, 1.5 if k < 4 else 1, lambda p, v: ('W' if p > -.2 else 'y') if l == 1 else ('W' if p > .3 else 's' if p > -.3 else 'o') if l == 2 else ('W' if p > .4 else 's')), 'nkk'[l - 1])
def mood(t, i, F):                                   # how far it is open: a quick blink, and every while it stares: still armed
    d = t - F['tE']; m = (t + i * 13) % 38
    return .1 if int(d) == 8 or m == 18 else .7 if int(d) == 9 or m in (17, 19) else 1 if d < 5 or 20 <= m < 28 else .86
def little(l, look, o, a=4.6, up=3.4, dn=2.8, lid=1.3):   # the eye of his crest, no bigger than it was there: 11 px with its edge
    return rim(aimed(eyed(l, a, a, up, dn, (look[0] * .6, look[1] * .5), 2.4, o, lid, .8 if o < 1 else .6, 2), 0, (a, 4)), 'k')
class Dart(Comet):
    """b: the lids shut round it, a barbed seed turning in its flight; it sticks, springs open in the foe and stares, tears loose and goes on"""
    def knots(s, F, K, main, pe, me, first, cap):
        out = Style.knots(s, F, K, main, pe, me, first, cap); ts = [th for th, _ in main]; res = []
        for q in out:
            j = next((j for th, j in main if th == q[0]), None); nx = min([a for a in ts if a > q[0]] + [cap + 1])
            if j is None or nx - q[0] < 4: res.append(q); continue
            x, y, u = s.foe(j, q[0] + 2); res += [(*q, 'stop'), (q[0] + 2, (x - 1 * F['way'], y + 1, u), 'go')]
        if main and res[-1][0] < res[-2][0] + 4: res[-1] = (max(res[-2][0] + 1.5, min(cap, res[-2][0] + 4)), pe)
        return res
    def eye(s, sc, t, i, F, x, y, u, v, moving, gone, z):
        l = s.l; X, Y = x, y - u; thin = s.crowd(t); P = s.way(i, t, 3.6, (24, 28, 32)[l - 1] * (.62 if thin else 1) * (.5 if F['main'] and t > F['main'][-1][0] + 3 else 1)); N = len(P); Q = [(a - X, b - Y) for a, b in P]
        if N > 9 and moving:                         # the corkscrew: a strand a level, wide where it is old, thrown open from its end
            L = N / 2; lay = []; torn = lambda m, j: m > .62 and soft(m * 11, t * 3 + j * 7, 4) < (m - .5) * 1.7
            for j in range(1 if thin else (1, 2, 2)[l - 1]):         # at 3 the strand is gold, its shade dark
                ph = j * 3.14 + t * 1.9; off = lambda m, ph=ph: (.4 + (3.4 + .8 * l) * m ** .9) * math.sin(m * L * .3 + ph)
                tone = lambda m, v_, j=j: None if torn(m, j) else (('W' if m < .7 else 'y') if l == 1 else ('W' if m < .25 and not j else 's' if m < .55 else 'o' if m < .8 else 'r') if l == 2 else ('k' if j else 's'))
                lay.append(rim(arm(Q, 11, N if not j else int(N * (.85, .85, .6)[l - 1]), off, (2, 2, 1.7)[l - 1] if not j else 1.1, .3, tone), 'nkk'[l - 1]))
            A = {}; [A.update(q) for q in reversed(lay)]; sc.put(Cell(A, True), X, y, lift=u, shadow=False, z=z - .1)
            for q in range(1, 7):                    # grass it throws aside
                if F['t0'] < t - q < F['tE']:
                    a, b, h = s.pos(s.ways[i], i, t - q); w = 1 if (t - q) % 2 else -1; up = 2.2 * q - .42 * q * q
                    if up >= 0 and h < 16: sc.put(Cell({(0, 0): 'g', (w, -1): 'g', (2 * w, -1): 'g', (0, 1): 'n'}), a, b + w * (2 + q * 1.4), lift=up, shadow=False, z=0)
        if gone: return
        H = next((h for h in s.hits if h['lamp'] == i and not h['side'] and 0 < t - h['t'] <= 2 and any(len(k) > 2 and k[0] == h['t'] for k in F['K'])), None)
        if H: return
        if moving and F['main'] and t > F['main'][-1][0] and F['kind'] == 'out':      # sprung open in the last one it went through it stays open, the lids laid back
            g = s.nose(i, t, F, P)
            q = s.grown(F, t); sc.put(Cell(eyeball(l, g, 7 * q, 4 * q ** .7), True), X, y, lift=u, shadow=False, z=z)
        elif moving: sc.put(Cell(seed_(l, s.nose(i, t, F, P), t, s.grown(F, t)), True), X, y, lift=u, shadow=False, z=z)
        else: s.rest(sc, t, i, F, x, y, u, z)
    def rest(s, sc, t, i, F, x, y, u, z):            # laid on: its point goes after the nearest foe, it never stops turning
        s.glow(sc, t, i, x, y); a, b = s.look(i, t); sc.put(Cell(bolt(s.l, level_(math.degrees(math.atan2(b * 2 + .6, a)), 30), t, mood(t, i, F)), True), x, y, lift=u, shadow=False, z=z)
    def hit(s, sc, t, k, h):                         # its lids spring open in him: wide, a great eye that stares, hooks all round it
        l = s.l; x, y, u = s.foe(h['foe'], t); n = (2, 3, 2)[l - 1]; z_ = .72 if h['side'] or h['slim'] else 1; w = 1 if h['way'] > 0 else -1; G = ((-58, 122), (-100, 20, 140), (-70, 112))[l - 1]
        if h['side'] and k < 3: s.lash(sc, t, k, h, x, y, u)
        if k < 5 and k < h['cut'] + 1:
            a = (0, 8, 9, 7.5, 0)[k] * z_; L = (5, 8, 9.5, 7, 4)[k] * z_ * (1.1, 1, 1.3)[l - 1]; px = {}
            for g in G if l != 2 else (): c, s_ = math.cos(math.radians(g)), math.sin(math.radians(g)); px.update(moved(barb(l, g if w > 0 else 180 - g, 0, L, 1.6 if k < 4 else 1.1, hot=k == 2, b_=w), c * a * .62 * w, s_ * a * .42))
            if l == 2: [px.update(flame(w * math.cos(math.radians(g)) * a * .55, math.sin(math.radians(g)) * a * .3, g if w > 0 else 180 - g, L * 1.15 + 1.5 * noise2(t, j), 2.9)) for j, g in enumerate((38, 142, -128, -52, -90))]      # at 2 the lids go up in flames
            px = rim(rim(px, 'k'), 'k') if k == 1 else rim(px, 'k')
            if a and not h['late'] and not h.get('graze'): px = {**px, **rim(aimed(eyed(l, a, a, (0, 5, 5.6, 4.4)[k] * z_, (0, 4.6, 5, 4)[k] * z_, (0, 0), (0, 4.2, 4.4, 3.8)[k] * z_, 1 if k < 3 else .7, 1.2, (0, 1.9, 1, .8)[k], 2), 0 if w > 0 else 180, (10, 7)), 'k')}
            sc.put(Cell(px, True), x, y, lift=u, shadow=False, z=7.6)
        if k > 3: thrown(sc, k - 1, 2 if h['slim'] else n, x, y, u, 90, (150, 190, 230)[l - 1], (2.6, 2.9, 3.2)[l - 1], h['t'], lambda j, q, a: rim(barb(l, a, -2, 5.6 - q * .3, 1.1), 'k') if q < 11 - j % 3 else None, z=8)
        if l == 3 and 3 < k < 22 and not h['slim'] and not h['late']:  # three thorns stay in him
            q = {}; [q.update(barb(3, a + 6 * math.sin(k), 2, (6, 7, 6)[j] - max(0, k - 16) * .8, 1)) for j, a in enumerate((-150, -95, -35))]; sc.put(Cell(rim(q, 'k'), True), x, y, lift=u, shadow=False, z=3)
def barb(l, g, r0, n, wide=1, hot=False, b_=1):            # a hooked lid: broad at its root, bent, its lit edge inside
    px = {}; a = math.radians(g); X, Y = math.cos(a) * r0, math.sin(a) * r0
    for i in range(round(n * 2)):
        m = i / max(1, n * 2 - 1); b = a + .8 * m * b_; X += math.cos(b) * .5; Y += math.sin(b) * .5; w = 1.7 * wide * max(0, 1 - m) ** .6
        for d in (-2.8, -2.1, -1.4, -.7, 0, .7, 1.4, 2.1, 2.8):
            if abs(d) <= w: q = round(X - math.sin(b) * d), round(Y + math.cos(b) * d); px[q] = ('W' if hot and l < 3 else 'yos'[l - 1]) if d * b_ >= w - 1 or m > .86 else 'bwk'[l - 1]
    return px
def seed_(l, g, t, z=1):                             # the shut lids: a spindle turning on itself, the lit slit between them goes round it and is never gone
    ph = t * 2.1; sl = (2.1, 2.1, 1.1)[l - 1] * math.sin(ph) * z; gap = (2.2 if math.cos(ph) > -.5 or l == 3 else 1.3) * z ** .5; A, H = 7.6 * z, 3.6 * z ** .7
    def f(u, v):
        u -= .6; h = H * (1 - (abs(u) / A) ** 1.8) if abs(u) < A else -1
        if abs(v) > h: return
        b = gap * (1 - (u / A / .8) ** 2); e = abs(v - sl * .5)
        if e < b: return 'k' if abs(u - 1) < (1.1 if gap > 1.6 else .6) else IRIS[l][0] if abs(u - 1) < 2.6 * z else 'W'
        if e < b + 1: return 'kok'[l - 1]
        if u > 4.2 * z: return 'Wss'[l - 1]
        return 'y' if v < -1 and l == 1 else 'bwk'[l - 1] if v < .4 else 'nkk'[l - 1]
    px = shape(f, g, (8, 4)); a = math.radians(g)
    for m in (math.cos(ph), -math.cos(ph)):          # two hooks, laid back
        n = (2 + 2.4 * abs(m)) * z; w = 1 if m > 0 else -1
        for i in range(round(n * 2)): q = i / 2; uu, vv = -1.5 - q * .9, w * (2.4 * z + q * .75 * abs(m)); px.setdefault((round(math.cos(a) * uu - math.sin(a) * vv), round(math.sin(a) * uu + math.cos(a) * vv)), 'yos'[l - 1] if i > n * (1.5 if l < 3 else .8) else 'bwk'[l - 1])
    return rim(px, 'k')
def bolt(l, g, t, o):                                # at rest: a needle of 11 px, its lids all but shut, the lit slit from end to end; it goes on turning, so the slit wanders over it
    sl = .6 * math.sin(t * .3); H = 2.5
    def f(u, v):
        h = H * (1 - (max(0, u - .5) / 4.6) ** 1.7) if u >= .5 else H * max(0, 1 - ((.5 - u) / 5.6) ** 1.3); h = h if -5 < u < 5 else -1
        if abs(v) > h: return
        if abs(v - sl) < 1.05 * o * min(1, (h + .4) / 1.6) and -4 < u < 4: return 'k' if abs(u - .9) < .62 else ('W' if l > 1 else 'y') if abs(u - .9) < 1.7 else 'Wss'[l - 1]
        if abs(u - .9) < 1 and o > .5 and abs(v - sl) < 1.7: return 'k' if abs(u - .9) < .62 else 'Wss'[l - 1]
        return ('yok'[l - 1] if v < 0 else LID[l][1]) if u < 3.6 else 'Wss'[l - 1]
    return rim(aimed(f, g, (6, 4)), 'nkk'[l - 1])
class Breach(Comet):
    """c: the land is water to it: it dives, runs under the grass, its fin and half its stare out of it, and shuts two lids round the foe from below"""
    def knots(s, F, K, main, pe, me, first, cap):
        t0, t1 = F['t0'], F['t1']; w = F['way']; mx, my, f = me; p0 = K[0][1]; out = []
        d = min(2, first - t0) if main else 2; a = (mx + 13 * f, my + 1) if F['birth'] else (p0[0] + 7 * w, p0[1]); T = t0 + max(.6, d * .8)
        if first > t0 + 1: out.append((T, (*a, 0)))
        for th, j in main: x, y, u = s.foe(j, th); out.append((th, (x - 5 * w, y + 1, 0)))
        L = out[-1][0]; tE = max(t1, min(cap, L + (5 if main else 4))); x, y, u = out[-1][1]
        if F['kind'] == 'coat': out.append((tE - .8, (lerp(x, pe[0], .85), pe[1] + 1, 0)))
        elif F['kind'] == 'out':                     # through him and on, it stays in the ground
            pe = (*pe[:2], 0)
            if main: X, Y, U = s.foe(main[-1][1], min(s.end, main[-1][0] + 2)); out.append((L + min(2, (tE - L) * .5), (X + 9 * w, Y + 1, 0)))
        elif main: X, Y, U = s.foe(main[-1][1], min(s.end, main[-1][0] + 2)); out.append((L + min(2, (tE - L) * .5), (X + 9 * w, Y + 1, 6)))
        else: out.append((tE - 1.6, (lerp(x, pe[0], .75), lerp(y, pe[1], .8), 0)))
        out.append((tE, pe)); return out
    room = 9
    def spot(s, i, t): (x, y, u), (a, b) = s._sim(i, t), s.apart(i, t); return x + a, y - 2
    def apart(s, i, t): a, b = Style.apart(s, i, t); return a * 1.4, 0
    def stoop(s, i, t, d): return 0
    def pos(s, done, i, t):                          # out there it lies in the grass, as a beast lies in water, its brow and its slit over it
        F = next((F for F in reversed(done) if F['t0'] - 1 <= t), None); x, y, u = Style.pos(s, done, i, t)
        if F is None or F['kind'] != 'out' or t <= F['tE']: return x, y, max(0, u) if F else u
        return x, y - s.clear(i, t)[1] * min(1, (t - F['tE']) / 6), 0
    def eye(s, sc, t, i, F, x, y, u, v, moving, gone, z):
        l = s.l; D = s.ways[i]; run = moving and u < 4; g3 = [s.pos(D, i, t - q / 8) for q in range(0, 34)]; low_ = [(a, b) for a, b, h in g3 if h < 5]; W = [(low_[0])] if low_ else []; far = 0
        for a, b in low_[1:]:
            m = math.dist(W[-1], (a, b))
            while m >= .5 and far < (24, 27, 32)[l - 1] * (.5 if s.crowd(t) else 1): k = .5 / m; W.append((lerp(W[-1][0], a, k), lerp(W[-1][1], b, k))); far += .5; m = math.dist(W[-1], (a, b))
        if gone or not moving and t - F['tE'] > 5: W = []
        if len(W) > 8:                               # the furrow, and to both sides of it what it throws up
            X, Y = W[0]; Q = [(a - X, b - Y) for a, b in W]; L = len(Q) / 2; T3 = 'nwk'[l - 1]; px = ribbon(Q, lambda q: 2.2 * (1 - q / L) ** .5 * min(1, .3 + q / 6), lambda q, v_: T3 if soft(q * .6 - t * 2, v_ * 2 + 30, 3) > q / L - .35 else None); up = {}
            for f_ in () if s.crowd(t) or abs(Q[-1][0]) < abs(Q[-1][1]) else (1, -1): up.update(arm(Q, 4, len(Q), lambda m: f_ * (2 + 6.5 * m ** .8) * (.62 if abs(Q[-1][0]) > abs(Q[-1][1]) else 1), 1.7, .5, lambda m, v_: None if m > .55 and soft(m * 12, v_ + t * 3 + f_ * 5, 6) < (m - .4) * 1.2 else ('W' if m < .45 or v_ < 0 else 'y') if l == 1 else ('W' if m < .2 else 's' if m < .5 else 'o' if m < .8 else 'r') if l == 2 else ('s' if v_ * f_ > .2 or m > .75 else 'b')))
            sc.flat(Cell({**px, **rim(up, 'nkk'[l - 1])}, True), X, Y)
        if gone: return
        if any(h['lamp'] == i and 0 <= t - h['t'] < 2 and not (h['late'] or h['side'] or h.get('graze')) for h in s.hits): return      # it is the great eye that opens there
        if run and len(W) > 2:
            a, b = W[0], W[min(len(W) - 1, 10)]; m = math.dist(a, b) or 1; dx, dy = (a[0] - b[0]) / m, (a[1] - b[1]) / m; dx = (1 if dx >= 0 else -1) * max(.8, abs(dx)); px = fin(l, dx, dy, t, min(1, .55 + v / 14) * (.65 if s.crowd(t) else 1)); sc.put(Cell(px, True), x, y, shadow=False, z=min(z, 2)); return
        P = s.way(i, t, 2.2, 15)
        if len(P) > 7 and moving:                    # out of the ground it takes a column of it along
            Q = [(a - x, b - y + u) for a, b in P]; sc.put(Cell(sod(s.smear(l, Q, t, .9, True), round(u) + 2), True), x, y, lift=u, shadow=False, z=z - .1)
        if moving: sc.put(Cell(sod(eyeball(l, s.nose(i, t, F, P), 6.8, 4), round(u) + 1), True), x, y, lift=u, shadow=False, z=z)
        else: s.rest(sc, t, i, F, x, y, u, z)
    def rest(s, sc, t, i, F, x, y, u, z):            # it lies in wait: half an eye over the grass, its fin laid low behind it, the land turning round it
        l = s.l; look = s.look(i, t); w = 1 if look[0] > 0 else -1; o = mood(t, i, F); q = {}
        for f_ in (-1, 1): r = 6 + (t * .3 + i * 3) % 6; q.update(lens(-10 * f_, 4.2 - r * .16, .9, lambda p, v: 'yon'[l - 1] if v < 0 else 'gwk'[l - 1], (round(f_ * r), 2)))
        sc.flat(Cell({**q, **{(a, b): 'nwk'[l - 1] for a in range(-6, 7) for b in (0, 1, 2) if abs(a) + 2 * b < 8}}, True), x, y); px = {}
        for j, h in enumerate((3.4, 2.6, 1.6)):      # three low spines
            h += .5 * math.sin(t * .2 + j); [px.__setitem__((round(-w * (3.2 + j * 1.6 + e * .45)), -round(e)), ('y' if l == 1 else 's' if l > 1 and e > h * .5 else 'bok'[l - 1])) for e in (k / 2 for k in range(round(h * 2) + 1))]
        sc.put(Cell(sod({**rim(px, 'nkk'[l - 1]), **moved(little(l, (look[0], -.6), o, 4.6, 4.6, 3, 1.4), 0, -1)}, 1), True), x, y, shadow=False, z=0)
    def birth(s, sc, t, k, i, f):                    # it goes from the crest over his head into the grass at his hand: one stroke of its light says where
        Comet.birth(s, sc, t, k, i, f); l = s.l
        if k in (0, 1):
            x, y, u = s.crest(i, t); me = s.T.at[min(t, s.end)]['me']; X, Y = me[0] + 15 * f - x, me[1] + 1 - y + u; W = bowed((X, Y), (0, 0), (9, 7)[k] * f)[::-1]; N = len(W); tone = lambda m, v: ('W' if m < .35 else 'y') if l == 1 else ('W' if m < .2 else 's' if m < .55 else 'o') if l == 2 else ('s' if v * f < 0 or m > .6 else 'k')
            sc.put(Cell(edged([lick(W, 0, N - 4, lambda m: 0, 2.6, tone, True)] if k == 0 else [lick(W, 0, round(N * .5), lambda m: 0, 1.7, tone, True)], 'nkk'[l - 1]), True), x, y, lift=u, shadow=False, z=7)
    def hit(s, sc, t, k, h):                         # the land opens as a wide eye, he stands on its slit; the near lid shuts to his knees, the far one behind him, a jagged seam, and they burst from the middle
        l = s.l; hi = s.T.at[h['t']]['foes'][h['foe']][3]; small = h['side'] or h['slim'] or h['late'] or h.get('graze'); sz = (.88, .96, 1.08)[l - 1] * (.72 if small else 1); w = h['way']; x0, y0, _ = s.foe(h['foe'], h['t'] + min(k, 3)); A = 15 * sz; g = -9 * w; E = 'nkk'[l - 1]
        if k > 3 and k < h['cut'] + 3: thrown(sc, k - 2, 2 if small else 3, x0, y0, hi * .6, 90, 150, 3, h['t'], lambda j, q, a: shard(l, a, q, 9, j), z=8)
        if k >= min(6 if small else 8, h['cut'] + 1) or h['late'] and k < 2: return
        if k < 2:                                    # it opens round his feet, the far lid behind him, the near one before him
            a, up, dn = (A * .8, 4.5 * sz, 3.5 * sz) if k == 0 else (A, 8.5 * sz, 6 * sz); f = eyed(l, a, a, up, dn, (0, 0), 6 * sz, 1, 1.2, 1.6, 2); sc.flat(Cell(rim(shape(f, 0, (a, up)), E), True), x0, y0)
            for f_, h_, Y, Z in ((1, dn, 0, 7.4), (-1, up, -1, -1)): sc.put(Cell(rim(lids(l, a + 1, h_ + 1.5, f_, 0, t, lash=k and not small), E), True), x0, y0 + Y, lift=0, shadow=False, z=Z)
            return
        q = k - 2; a = A * (1.04, 1.1, 1.12, 1.1, 1.05, .95)[q]; c = (0, 0, .12, .4, .62, .8)[q]; H = ((9, 4.4), (7, 4), (6, 3.4), (5, 3), (3.4, 2.4), (2, 1.6))[q]; L_ = 0 if small or h['cut'] < 9 else 1 if q < 4 else .5
        for b, f_, Z in ((0, -1, -1.2), (1, 1, 7.4)): sc.put(Cell(rim(lids(l, a, H[b] * sz, f_, g, t, 0, c, lash=L_), E), True), x0, y0, lift=(3, 4, 4, 5, 6, 7)[q], shadow=False, z=Z)
def lids(l, a, h, f_, g, t, gap=0, torn=0, lash=1):  # one lid, f_ -1 the upper, 1 the lower: a bow from corner to corner, shut in a jag as a trap is, its hooks and flames outward; torn: open from the middle on
    def f(u, v):
        m = 1 - (u / a) ** 2 if abs(u) < a else -1; R = v * f_; saw = abs((u + 42) % 6 - 3) / 1.5 - 1; r = R - (f_ * (.7, 1.2, 1.4)[l - 1] * saw * min(1, max(0, m) * 2.5) if g and h > 1.6 else 0)
        if m <= 0 or R > h * m + .3 or r < gap * m or abs(u) / a < torn: return
        if g == 0 and r < h * m - 2.4 * m ** .4: return
        if l == 2 and g: return 's' if r < gap * m + .6 else 'w'
        if l == 1 and g: return 'W' if r < gap * m + .7 else 'b' if R > h * m - 1.3 or r < 1.6 else 'y'
        return LID[l][0] if r < gap * m + 1 and g or r > h * m - .9 and l < 3 else LID[l][1] if r > h * m - 2 or l != 2 else 'o'
    px = shape(f, g, (a, h)); ca, sa = math.cos(math.radians(g)), math.sin(math.radians(g)); q = {}
    for j, e in enumerate(((-.62, -.2, .22, .6), (-.5, 0, .5))[f_ > 0]):
        if abs(e) < torn or l == 1 and (j % 2 or f_ > 0) or l == 2 and f_ > 0 and g or not lash: continue
        U, V = e * a, f_ * (h * (1 - e * e) - 1); X, Y = U * ca - V * sa, U * sa + V * ca; n = (4, 7, 5.5)[l - 1] * lash * (1 - .35 * abs(e)); d = f_ * (90 - e * 55) - (25 if l == 1 else 0)
        if l == 2: q.update(flame(X, Y, d - (12 if g < 0 else -12), n + 1 + 3 * noise2(t, j), 2.4))
        else: q.update({(round(X + b), round(Y + c)): v for (b, c), v in barb(l, d, 0, n, 1.15, b_=(1 if e >= 0 else -1) * -f_).items()})
    return {**q, **px}
def fin(l, dx, dy, t, k):                            # it runs: half an eye in the ground and the fin behind it, all of it leaning into its way
    H = (6.5, 11, 12)[l - 1] * k; px = {}; w = 1 if dx >= 0 else -1
    for j in range(round(H * 2)):
        m = j / 2 / H; a, b = 2.5 + 8.5 * m ** 1.5, 14 - 6 * m ** .55 + 3 * m ** 3; wob = 1.2 * math.sin(j * .5 - t * 1.9) * m if l != 3 else .5 * math.sin(j * .6 - t * 1.5) * m
        for i in range(math.floor(a * 2), math.ceil(b * 2) + 1):
            q = i / 2; X, Y = round(-dx * (q + wob)), round(-dy * (q + wob) * .8 - j / 2); e = (q - a) / max(1, b - a); px[X, Y] = ('W' if e < .4 else 'y' if e < .75 else 'b') if l == 1 else ('W' if e < .2 and m < .6 else 's' if e < .42 else 'o' if e < .8 else 'r') if l == 2 else ('s' if e < .16 or int(q + m * 2.5) % 4 == 0 else 'k')
    px = rim(px, 'nkk'[l - 1]); E_ = eyeball(l, 0 if w > 0 else 180, 7.2, 5.2, 1.2, .24); return sod({**px, **moved({q: v for q, v in E_.items() if q[1] <= 1}, dx * 1.5, dy * 1.5 - 1), **{(a, 1): 'nkk'[l - 1] for a in range(-5, 6)}}, 1 + max(0, round(dy * 4)))
STYLE = dict(a=Comet, b=Dart, c=Breach)
def drawn(fn, S):
    def f(level): T = Tape(); played(fn, level, T); return played(fn, level, T, S())
    return f
FROM = dict(light=lure3.SCENES['light'], coat=lastone.SCENES['coat'], fight=lastone.SCENES['fight'])
SCENES = {f'{s}_{n}': drawn(fn, S) for s, S in STYLE.items() for n, fn in FROM.items()}; LEVELS = {f'{s}_fight': (3,) for s in STYLE}
