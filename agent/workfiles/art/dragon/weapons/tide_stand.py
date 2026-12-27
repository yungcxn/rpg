"""tide_stand: what stands over the low tide (chapter 1, round 3) while he does not strike: threads of dust out of its crests and one or two crumbs of turf. seen only: nothing here touches, holds or asks a foe anything.
the tide itself is aura_feet.Tide px for px: this only draws beside it, and never takes a number from random"""
from aura_feet import *
HIGH_ = (12, 18, 24); SPAN = (15, 20, 30)          # how high a thread stands, and the way its dust climbs till it begins again
SLOTS = {                                          # a thread: how far ahead of him, in which band of the tide, its height, its place in the turn
    1: {1: (), 2: (), 3: ()},
    2: {1: ((-27, 0, 1.3, .1),), 2: ((28, 2, .85, .1), (-28, 1, 1.05, .5)), 3: ((37, 2, .85, .1), (-33, 1, 1., .45), (27, 4, .45, .6))}}
CRUMBS = {                                         # a crumb: how far ahead, how far before him, how high, which size
    1: {1: ((-39, 4, 12, 1),), 2: ((43, 7, 13, 1),), 3: ((56, 7, 18, 2),)},
    2: {1: ((-39, 4, 12, 1), (31, 5, 8, 0)), 2: ((43, 7, 13, 1), (-42, 3, 10, 0)), 3: ((56, 7, 18, 2), (-52, 3, 13, 1))}}
def art(*rows): return [{(x - len(r[0]) // 2, y - len(r)): v for y, q in enumerate(r) for x, v in enumerate(q) if v != '.'} for r in (w.split('/') for w in rows)]
TURF = (                                           # three sides of each crumb, a wedge thick at one end: broad, and the two half turned ones. grass above, earth, roots that hang
    art('..g...../gggg.g../uuuggggg/wuuuuww./wwuw..../.w......', '.g.g../ggggg./uugggg/wuuuuw/.wuww./..w...', '..gg../gggg.g/uuuggg/wuuuuw/.wwuw./...w..'),
    art('...g......g./.g.gg..g.gg./ggggggggggg./uuuuggguuggg/wuuuuuuuuuw./wwuuuuwww.../.wuwww....../..w..w....../..w.........', '..g...g../ggg.g.gg./gggggggg./uuggguugg/wuuuuuuuw/.wuuuwww./..wuw..../..w.w....', '.g...g.../.gg.gggg./ggggggggg/ugguuuugg/wuuuuuuuw/wwuuuuww./.wwwuw.../....w....'),
    art('....g.....g..../.g.gg..g..gg.g./ggggggggggggg../uuugggggguugggg/uuuuuuuuuuuuuw./wuuuuuuuuuww.../wwuuuuwuww...../.wwuuww..w...../...ww.w......../....w.w......../....w..........', '...g...g.../.g.gg.ggg../gggggggggg./uugggguuggg/wuuuuuuuuuu/wuuuuuuuuw./.wuuuuwww../..wuww.w.../...w.w...../...w.......', '..g....g.../.ggg.g.gg.g/.gggggggggg/ggguuugggug/uuuuuuuuuuw/wuuuuuuuuww/.wwuuuuww../..w.wuw..../....w.w..../......w....'))
def less(px, *cols):                                # a little turned: two columns fewer
    return {(x - sum(x > c for c in cols), y): v for (x, y), v in px.items() if x not in cols}
TURF = tuple([*q, less(q[0], -3, 2)] for q in TURF)
TURN = ((0, 1), (0, 1), (3, 1), (1, 1), (1, 1), (2, 1), (2, 1), (1, -1), (3, -1), (0, -1), (0, -1), (3, -1), (1, -1), (1, -1), (2, -1), (2, -1), (1, 1), (3, 1))
def thread(x, y, high, climb, seed, lean, lv, age):
    """a wisp of dust drawn up out of the crest: three px at the foot, two, then one, bent one way by lean(0..1), broken once; the loose end drifts off. brown, gold only at the very tip; a grain climbs in it and glows"""
    px = {}; top = HIGH_[lv - 1]; n = fl(high)
    if n < 3: return px
    gap = fl(lerp(.5, .7, age) * n); wide = fl(1.5 + 2.6 * age ** 3) if n > 8 and age > .24 else 0; grain = (climb * 2 + noise2(seed, 1, 7)) % 1 * (n + 5); flow = fl(climb * SPAN[lv - 1]); down = 1 if lean(1) > 0 else -1
    for u in range(n):
        k = u / n; loose = u >= gap + wide
        if gap <= u < gap + wide or loose and age > .7 and noise2(u - flow, 8, seed) < (age - .7) * 2.6: continue
        X = fl(x + lean(u / top) + (loose and down * (.6 + age))); w = 3 if u < 2 + (lv > 1) else 2 if u < gap - 2 or loose and 0 < u - gap - wide < (n - gap - wide) * .55 else 1
        for i in range(w):
            if i and u > 3 and noise2(u - flow, i, seed) < .2: continue      # its edge is torn, and the tears climb
            px[X - i * down + (w > 2) * down, fl(y) - u] = 'w' if i == w - 1 and u < 1 + (lv > 1) else 'u'
        if u == n - 1 or lv == 3 and u == n - 2: px[X, fl(y) - u] = 's'
        if u == fl(grain) and u > 1: px[X, fl(y) - u] = 'b' if k < .25 else 'y'
        elif lv > 1 and u == fl(grain) - 1 and u > 1: px[X, fl(y) - u] = 'b'
    return px
class Stand:
    """over the tide: up while he stands, walks or turns; down from the frame a button is pressed till he is at rest again"""
    def stand(s):
        me = s.me; Q = (START.get('stand') or {}).get(START.get('last', START.get('n', 0) - 1), {}); L = s.L; s.goes_on = bool(Q); s.up = [Q['up'][i] if Q else 1. for i in range(len(SLOTS[s.MIX][L]))]; s.root = list(Q.get('root') or [None] * len(s.up)); s.first = list(s.root); s.slip = list(Q.get('slip') or [0.] * len(s.up)); s.lost = [0] * len(s.up); s.face = [me.f] * 9; s.sides = [me.f] * 9; s.C = [dict(q) for q in Q.get('C', ())] or [dict(x=None, h=float(c[2]), v=0., wait=0, hit=-99) for c in CRUMBS[s.MIX][L]]
        s.way = [me.x] * 14; s.kick = [0.] * 14; s.foot = 1; s.roam = 0; s.read = len(strip.LOG); s.held = False; s.quiet = Q.get('quiet', 99); s.blows = me.blows; s.bands = []; s.seen = {}; s.low = {}
        for name in ('go', 'turn', 'home', 'stand'): setattr(me, name, s.roams(getattr(me, name)))
        step = me.step
        def felt(*a, **k): s.kick[0] = s.foot = -s.foot; return step(*a, **k)
        me.step = felt
    def roams(s, fn):
        def g(*a, **k):
            s.roam += 1
            try: yield from fn(*a, **k)
            finally: s.roam -= 1
        return g
    def paint(s, g, t): s.bands.append(g); return super().paint(g, t)
    def tick(s, sc, t):
        s.bands = []; super().tick(sc, t); me = s.me
        if not hasattr(s, 'up'): s.stand()
        for e in strip.LOG[s.read:]:
            if e[1] in ('tap', 'press', 'let'): s.quiet = 0; s.held = e[1] == 'press' or s.held and e[1] != 'let'
        s.read = len(strip.LOG)
        if me.blows != s.blows: s.blows = me.blows; s.quiet = 0
        rest = (me.calm or s.roam > 0) and not s.held and s.fire is None and s.out < 1 and s.full > .6; s.quiet = s.quiet + 1 if rest else 0; n = START.get('n'); fast = math.hypot(me.vx, me.vy)
        if abs(me.x - s.way[0]) > 6: s.way = [q + me.x - s.way[0] for q in s.way]
        s.way = [me.x] + s.way[:-1]; s.kick = [s.kick[0] * .72] + s.kick[:-1]
        s.hold = s.goes_on and t == 0; free = s.quiet > 12; near = lambda x, r: any(not f.hidden and abs(f.x - x) < r + f.w * .5 for f in s.c.foes); s.now = len(s.c.sc.frames); s.seen[s.now] = set(); s.low[s.now] = s.quiet == 0
        M = max(1, round(n / 58)) if n else 0; turn = t * M / (n - 1) if n else t / 58; laps = max(1, round(n * .42 / SPAN[s.L - 1])) if n else 0; climb = t * laps / (n - 1) if n else t * .42 / SPAN[s.L - 1]
        s.threads(sc, turn, M, climb, laps, free, fast, near); s.crumbs(sc, t, turn, free, fast, near); ENDS.setdefault('stand', {})[t] = dict(up=list(s.up), root=list(s.root), slip=list(s.slip), C=[dict(q) for q in s.C], quiet=s.quiet)
    def lay(s, sc, px, depth):
        if px: view(sc, px, depth); s.seen[s.now] |= set(px)
    def shade(s, sc, px): sc.flat(Cell(px), 0, 0); s.seen[s.now] |= set(px)
    def threads(s, sc, turn, M, climb, laps, free, fast, near):
        me = s.me; f = me.f; side = me.dir in ('left', 'right'); L = s.L; delay = (3.5, 4., 4.5)[L - 1]; B = Tide.BANDS[L]
        for i, (a, band, tall, at) in enumerate(SLOTS[s.MIX][L]):
            p = turn + at; lap = int(p) % M if M else int(p); p %= 1; seed = 40 + i * 5 + lap * 3; turned = s.face[i] != me.f; f = s.face[i]; x = me.x + (a + 5 * (noise2(i, lap, 61) - .5)) * f * (1 if side else .84) + s.lead * (4 if a > 0 else (1, 1, 2.6)[L - 1])
            crest = {X for X, Y in s.bands[band]} if len(s.bands) > band else set(); crest = [X for X in crest if X - 1 in crest and X + 1 in crest and abs(X - x) < 13]; to = min(crest, key=lambda X: (abs(X - x), X)) - x if crest else s.slip[i]
            if not s.hold: s.lost[i] = 0 if crest else s.lost[i] + 1; s.slip[i] += max(-1.5, min(1.5, (to - s.slip[i]) * .3))      # the tide runs to and fro under him: a wisp goes with the crest it stands in
            x += s.slip[i]
            line = me.y + B[band][0] + s.side * 3 + 1; tops = [min(y for X, y in s.bands[band] if X == q) for q in range(fl(x) - 1, fl(x) + 2) if any(X == q for X, y in s.bands[band])] if len(s.bands) > band else []
            here = free and s.lost[i] < 5 and not near(x, 12) and not turned and (side or tall > .8)      # from the front there is less room. he has turned round: it sinks where it was and stands up on the other side
            if not s.hold: s.up[i] = min(1., s.up[i] + .055) if here else max(0., s.up[i] - .2)
            if turned and s.up[i] <= 0: s.face[i] = me.f; s.root[i] = None
            y = max(line - 5, min(tops) + 1) if tops else line if s.root[i] is None else s.root[i]; s.root[i] = s.root[i] if s.hold else y if s.root[i] is None or abs(s.root[i] - y) > 9 else s.root[i] + (y - s.root[i]) * .4
            left = START.get('n', 9999) - 1 - s.c.t      # it ends on the crest it began on
            if left < 10 and s.first[i] is not None: s.root[i] += (s.first[i] - s.root[i]) / max(1, left)
            grown = EASE['out'](min(1, p / .22)) if p < .22 else 1 - EASE['both'](max(0, (p - .84) / .16)); low = 1 - .16 * min(1, fast) - .5 * min(1, max(0, fast - 2.2)); e = s.up[i]; high = HIGH_[L - 1] * tall * grown * e * e * (3 - 2 * e) * low
            def lean(k):                            # where the foot was a few frames ago, and the last step still running up it
                b = min(1.2, max(0, k)); j = b * delay * (.55 + .75 * noise2(i, lap, 62)); m = int(j); q = s.way[m] + (s.way[m + 1] - s.way[m]) * (j - m); w = b * 7; o = int(w); return max(-13, min(13, q - me.x)) + 1.5 * b * (s.kick[o] + (s.kick[o + 1] - s.kick[o]) * (w - o)) - f * (.36 + .14 * noise2(i, lap, 64)) * HIGH_[L - 1] * b ** 2.6 + (.8 + 1.5 * noise2(i, 3, 65)) * b * math.sin(turn * 2 * math.pi * (1 + i % 2) - b * 2 + i * 2.3)
            px = thread(x, s.root[i], high, climb + noise2(i, 9, 3), seed, lean, L, p)
            s.lay(sc, px, line + .1)
    def crumbs(s, sc, t, turn, free, fast, near):
        me = s.me; f = me.f; side = me.dir in ('left', 'right')
        for i, ((a, b, high, size), q) in enumerate(zip(CRUMBS[s.MIX][s.L], s.C)):
            if s.sides[i] != me.f and q['h'] <= -(6, 9, 11)[size]: s.sides[i] = me.f
            f = s.sides[i]; goal = me.x + a * f * (1 if side else .92); y = me.y + b; rows = (6, 9, 11)[size]; q['x'] = q['x'] if s.hold else goal if q['x'] is None or q['h'] <= -rows else q['x'] + (goal - q['x']) * .22; x = q['x']
            if s.hold: pass
            elif free and f == me.f and fast < 2.6 and not near(x, 14) and q['wait'] <= 0: q['v'] += (.05 * (high - q['h']) - q['v']) * .16; q['h'] += q['v']
            elif q['h'] > -rows:
                q['v'] = min(0, q['v']) - .75; q['h'] += q['v']
                if q['h'] <= 0: q.update(h=-float(rows), v=0., hit=t, wait=8 + 5 * i, at=x)
            q['wait'] -= free and fast < 2.6; k = t - q['hit']
            if 0 <= k < 6: s.lay(sc, surf(q['at'] - 6 - k * .8 - size * 2, q['at'] + 6 + k * .8 + size * 2, y, (5, 6, 7)[size] * (1 - k / 7), t * 2, 5 + i, 1, ends=(4, 4)), y + .2)
            if q['h'] <= 2 - rows: continue
            p = (turn + i * .37) % 1; n, way = TURN[int(p * len(TURN))]; tip = way * (.17 + .09 * math.sin(p * 2 * math.pi)) if q['v'] > -.6 else .34 * way; h = q['h'] + (1.1 * math.sin(p * 4 * math.pi) if q['h'] > high * .7 else 0)
            px = {(fl(x) + X * way, fl(y - h) + Y + fl(X * way * tip)): v for (X, Y), v in TURF[size][n].items()}; px = {(X, Y): v for (X, Y), v in px.items() if Y <= y}
            if h > 1: w = max(1, (2, 4, 6)[size] - fl(h * .05)); s.shade(sc, {(fl(x) + X, fl(y) + Y): 'g' for X in range(-w, w + 1) for Y in (0, 1) if abs(X) <= w - Y})
            if h > 2 and q['v'] > -.6:               # sand runs off it, back into the tide
                for j in range(1 + (size > 0)):
                    c_ = (turn * 4 + j * .43) % 1; d = h - .4 * h * c_ - .6 * h * c_ * c_; X = fl(x + ((-1, 2), (-3, 2), (-4, 3))[size][j])
                    if d > 1: px.setdefault((X, fl(y - d)), 's'); px.setdefault((X, fl(y - d) - 1), 'u')
            s.lay(sc, px, y + .3)
class Low(Stand, Tide): MIX = 1
class More(Stand, Tide): MIX = 2
