# opencoat.py: The Open Coat in parts that hang on him, dressed over any frame of his body: wear(clip, dir, i, level) -> px {(x, y): letter}.
# the parts are cut out of the picked grids (drawn/open.txt) and nothing is redrawn: at rest every px lies where the user saw it (opencoat.py check).
# hood: rigid on his head, wherever it looks. collar: rigid on his neck. sheets: hang from the neck and swing as far as his own cape does in that frame
# (its outline against the standing man's), the lower half a frame behind. inner: his trunk in the coat's shade, only where he stands as at rest.
# sleeve: from level 4 on the coat hides his arms: in a blow the arm that holds the weapon comes out over it, shoulder, elbow, cuff and hand at the hilt (his_arms.py).
import functools, math, sys
from him import *
from drawn import blocks, breath, px as picked           # after him: its star brings names of the same kind
from his_frames import cellpx, sheet
from his_clips import CLIPS, BOW_LEVELS
import roll
from his_arms import GRIPS, OFF, HOLD, phase_of, behind
VIEW = dict(down='front', right='right', up='back'); FEET = 1
LOOPS = {'idle', 'move', 'run', 'carry', 'cat_idle', 'cat_move', 'cat_run', 'bow_idle', 'bow_move', 'bow_run', 'bow_walk', 'reach_level'}
SKIN = set('oes'); CLOTH = set('rip'); BODY = CLOTH | set('uwk')
B = blocks('open')
# the last column of the left sheet and the first of the right one, a row each, seen from the front (columns of the grid, 0 is x -12); rows above belong to the hood or the collar
SPLIT = {2: {0: (7, 15), 1: (8, 14), 2: (8, 14), 3: (8, 14), 4: (8, 14), 5: (8, 14), 6: (8, 14)},
    3: {3: (5, 17), 4: (9, 14), 5: (9, 15), 6: (9, 15), 7: (9, 15), 8: (9, 15), 9: (9, 15), 10: (9, 15), 11: (9, 15)},
    4: {15: (5, 17), 16: (9, 14), 17: (9, 15), 18: (9, 15), 19: (8, 16), 20: (8, 17), 21: (8, 17), 22: (7, 18), 23: (8, 17), 24: (7, 18)},
    5: {14: (5, 17), 15: (8, 13), 16: (8, 14), 17: (8, 14), 18: (7, 15), 19: (7, 16), 20: (8, 17), 21: (8, 17), 22: (8, 17), 23: (8, 17), 24: (7, 18)}}
HOODROWS = dict(front=13, right=11, back=13)            # levels 4 and 5: so many rows from the top are the hood
def cut(side, level):
    top, _, rows = B[side, level]; P = dict(hood={}, collar={}, inner={}, a={}, b={}); up = level > 3
    for r, ln in enumerate(rows):
        for x, c in enumerate(ln):
            if c == '.': continue
            if up and r < HOODROWS[side] and (side != 'back' or r < 10 or 7 <= x <= 16): part = 'hood'
            elif side == 'front': s = SPLIT[level].get(r); part = 'collar' if s is None else 'a' if x <= s[0] else 'b' if x >= s[1] else 'collar' if c == 'r' and r < min(SPLIT[level]) + 2 and s[0] < x < s[1] else 'inner'
            elif level == 3 and r < (5 if side == 'right' else 7) and (side == 'right' or 4 + r * (r > 3) - (r > 3) * 2 <= x <= 19 - (r > 3) * (r - 2)): part = 'collar'
            else: part = 'a' if side == 'right' or level < 4 or x < 12 else 'b'
            P[part][x - 12, top + r] = c
    return P
PARTS = {(s, l): cut(s, l) for s in ('front', 'right', 'back') for l in (2, 3, 4, 5)}
HEAD = {d: {q: c for q, c in cellpx('idle', d, 0)[0].items() if q[1] <= -11} for d in VIEW}
def mirror(px): return {(-1 - x, y): c for (x, y), c in px.items()}
HEAD['left'] = mirror(HEAD['right']); OWNLEFT = {q: c for q, c in cellpx('idle', 'left', 0)[0].items() if q[1] <= -11}
@functools.lru_cache(maxsize=None)
def bare(clip, dir, i, gain=0): return cellpx(clip, dir, i, gain)[0]
@functools.lru_cache(maxsize=None)
def seat(clip, dir, i, gain=0):                         # which way his head looks in this frame and how far it sits off its place at rest; None: he tumbles
    px = bare(clip.replace('hurt_flash', 'hurt'), dir, i, gain); best = (0,)
    for d in sorted(D4, key=lambda q: q != dir):
        T = OWNLEFT if d == 'left' else HEAD[d]
        for ox in range(-9, 10):
            for oy in range(-9, 10):
                n = sum(px.get((x + ox, y + oy)) == c for (x, y), c in T.items()) / len(T)
                if n > best[0] + 1e-9: best = (n, d, ox, oy)
    return best[1:] if best[0] > .86 else None
def edges(px, ox, oy, only):                            # his outline below the neck, a row at a time, off his seat: depth -> (left, right)
    out = {}
    for (x, y), c in px.items():
        if y - oy > -10 and c in only: a, b = out.get(y - oy + 10, (99, -99)); out[y - oy + 10] = min(a, x - ox), max(b, x - ox)
    return out
REST = {d: edges(cellpx('idle', d, 0)[0], 0, 0, CLOTH | set('uw')) for d in VIEW}
def swing_of(clip, dir, i, gain=0):                     # how far his own cape swings out to the left and to the right in this frame, radians; up to 1.2
    at = seat(clip, dir, i, gain)
    if at is None: return 0, 0
    d, ox, oy = at; px = bare(clip.replace('hurt_flash', 'hurt'), dir, i, gain)
    if d == 'left': px, d, ox = mirror(px), 'right', -ox
    E = edges(px, ox, oy, CLOTH if clip.startswith('bow_') else CLOTH | set('uw')); R = REST[d]; out = []
    for k, s in ((0, -1), (1, 1)):
        far = [(s * (e[k] - R[min(q, max(R))][k]), q) for q, e in E.items() if q > 1 and q < 10]
        if not far: out.append(0); continue
        o, q = max(far); low = [v for v, p in far if p > 5]; o, q = (o, q) if o > 0 else (max(low), 8) if low and max(low) < -1 else (0, 8); out.append(max(-.35, min(1.2, math.atan2(o, q))))
    return tuple(out)
GAIN = {2: .55, 3: .7, 4: .9, 5: 1.0}; LAG = {2: 0, 3: .15, 4: .4, 5: .5}
WIDE = 24                                               # in motion he is at most so wide, his own arms and bow aside (the user 2026-12-24: he stays small)
SPREAD = dict(front=.55, back=.55, right=.72)            # how much of the outer edge's swing the inner one makes
def laid(px, al, ar, floor):                            # a sheet hung from its top row: al, ar (upper, lower) angles of its left and right edge, + is to the right; each row stays a row of the drawing, shifted and stretched
    if max(map(abs, al + ar)) < .06 and max(y for _, y in px) <= floor: return dict(px)
    rows = {}
    for (x, y), c in px.items(): rows.setdefault(y, {})[x] = c
    ys = sorted(rows); top = ys[0]; H = ys[-1] - top; edge = {q for q, c in px.items() if c == 'k' and any((q[0] + a, q[1] + b) not in px for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)))}
    path = []; xl = xr = yy = 0.0
    for s in range(H + 1):
        k = s / max(1, H); a, b = lerp(*al, k), lerp(*ar, k); path.append((xl, xr, yy)); xl += math.sin(a); xr += math.sin(b); yy += (math.cos(a) + math.cos(b)) / 2
    fit = min(1.0, (floor - top) / max(1e-6, path[-1][2])) if top + path[-1][2] > floor else 1.0; out = {}; last = round(path[-1][2] * fit)
    for t in range(last + 1):
        s = min(range(H + 1), key=lambda j: abs(path[j][2] * fit - t)) if t < last else H; row = rows.get(top + s)
        if not row: continue
        x0, x1 = min(row), max(row); u0, u1 = round(x0 + path[s][0]), round(x1 + path[s][1]); w = max(1, u1 - u0)
        for x in range(u0, u1 + 1):
            q = (round(x0 + (x - u0) / w * (x1 - x0)), top + s)
            if q in px and q not in edge: out[x, top + t] = px[q]
    return ink(out)
def swings(clip, dir, i, gain):                         # this frame's swing and the one before it: a loop's first frame follows its last, a blow's first the standing man
    n = CLIPS[clip][dir][2]; now = swing_of(clip, dir, i, gain); j = i - 1 if i else n - 1 if clip in LOOPS else None
    if clip == 'reach_level': j = None if i < 1 else n - 1 if i == 1 else i - 1
    calm = lambda v: v
    if clip in LOOPS and dir in ('up', 'down'):         # to and from us he breathes with each step: half of it
        m = [sum(swing_of(clip, dir, k, gain)[s] for k in range(n)) / n for s in (0, 1)]; calm = lambda v: tuple(lerp(a, b, .5) for a, b in zip(m, v))
    elif (clip, 'right' if dir == 'left' else dir) in GRIPS and clip != 'reach_level' and dir in ('left', 'right'):     # a blow from the side: the train is there as he winds up, and flies no wider than this
        calm = lambda v: (max(.32, min(.85, v[0])), v[1])
    if calm(now) != now: return calm(now), calm(swing_of(clip, dir, j, gain) if j is not None else (0, 0))
    return now, swing_of(clip, dir, j, gain) if j is not None else (0, 0)
def coat(level, d, now, old, floor, room):              # his sheets in this swing -> px, in the seat's own place; too wide for the room beside him: they swing less
    for k in range(12):
        out = hung(level, d, [v * .88 ** k for v in now], [v * .88 ** k for v in old], floor); xs = [x for x, _ in out] + list(room)
        if max(xs) - min(xs) < WIDE: break
    return out
def hung(level, d, now, old, floor):
    side = VIEW[d]; P = PARTS[side, level]; g, lag, sp = GAIN[level], LAG[level], SPREAD[side]; out = {}
    def way(k): a, b = now[k] * g, old[k] * g; return a, lerp(a, b, lag)
    L, R = way(0), way(1); neg = lambda q, m=1: tuple(-v * m for v in q); pos = lambda q, m=1: tuple(v * m for v in q)
    if side == 'right': S = [(P['a'], neg(L), neg(L, sp) if max(L) > 0 else neg(L))]
    elif P['b']: S = [(P['a'], neg(L), neg(L, sp)), (P['b'], pos(R, sp), pos(R))]
    else: S = [(P['a'], neg(L), pos(R))]
    for px, al, ar in S: out.update(laid(px, al, ar, floor))
    return out
def near4(q): return ((q[0] + 1, q[1]), (q[0] - 1, q[1]), (q[0], q[1] + 1), (q[0], q[1] - 1))
def q_in(d, x, c): return c in 'uwk' and abs(x + .5) < 8 and (d != 'right' or x > -4)    # his trunk and legs, not his cape or an arm held far out
def dress(px, d, ox, oy, level, now, old):              # px of a frame that looks d (not left), his seat, the swings -> px
    side = VIEW[d]; P = PARTS[side, level]; put = lambda q: {(x + ox, y + oy): c for (x, y), c in q.items()}
    held = set() if d == 'up' else {q for q, c in px.items() if c not in BODY and q[1] > oy - 11}; held |= {n for q in held for n in near4(q) if px.get(n) == 'k'}
    if d != 'down': held -= {q for q in held if q[1] <= oy - 11}
    body = dict(px); rest = cellpx('idle', d, 0)[0]; inner = put(P['inner'])
    if level > 2 and d == 'right':                      # his own far hand, a speck or two on the coat's back: the coat covers it
        for g in clumps({q for q, c in px.items() if c in SKIN and q[1] > oy - 11 and q[0] < ox}): held -= g | {n for q in g for n in near4(q)}
    if inner and sum(px.get(q) == rest.get((q[0] - ox, q[1] - oy)) for q in inner) >= .8 * len(inner): body.update(inner)
    own = [x - ox for (x, y), c in px.items() if q_in(d, x - ox, c)]; C = put({**coat(level, d, now, old, FEET - oy, (min(own), max(own)) if own else ()), **P['collar']}); worn = {**C, **put(P['hood'])}; feet = max(y for _, y in px)
    gone = set()
    if level > 2:                                       # his own cape is under the coat: what of it still stands out is taken away, over his trunk it lies in shade
        drop = CLOTH | (set('w') if d == 'up' else set())
        for q, c in px.items():
            if q in worn or q in inner or q in held or c not in drop or q[1] <= oy - 11 and c not in CLOTH: continue
            wide = q[0] - ox < -4 or q[0] - ox < -1 and q[1] < oy - 6 if d == 'right' else abs(q[0] - ox + .5) > 5 or q[1] <= oy - 11
            if wide: body.pop(q); gone.add(q)
            elif not (d == 'up' and level < 5) and (rest.get((q[0] - ox, q[1] - oy)) != c or d == 'right' and c in 'rip' and any(now)): body[q] = 'u' if d == 'right' and level > 3 and q[0] > ox and q[1] > oy - 7 and px.get((q[0], q[1] - 1)) == 'k' and c in 'rip' else 'w'       # the bent leg's knee catches the light
    for q, c in worn.items():
        if q not in held or q in P['hood']: body[q] = c
    for q, c in list(body.items()):                     # ink that closes nothing any more goes, open colour gets its ink
        if c == 'k' and q not in worn and any(n in gone for n in near4(q)) and not any(body.get(n, 'k') != 'k' for n in near4(q)): body.pop(q)
    return {q: c for q, c in ink(body).items() if q[1] <= FEET}      # his cell ends there, his own feet are open below too
SHOULDER = dict(down=((-5, -8), (4, -8)), right=((-2, -7), (2, -8)), up=((5, -7), (-6, -7)))     # off his seat: the arm that holds the weapon, the Shears' second one
SLEEVE = {4: ('r', 'w', 'u'), 5: ('u', 'w', 'r')}       # the coat's other side, so it stands off the coat; its shade, the cuff
def clumps(pts):
    todo = set(pts); out = []
    while todo:
        st = [todo.pop()]; g = set(st)
        while st:
            x, y = st.pop()
            for q in [(x + a, y + b) for a in (-1, 0, 1) for b in (-1, 0, 1)]:
                if q in todo: todo.remove(q); st.append(q); g.add(q)
        out.append(g)
    return out
def limb(a, b, wide=2):
    out = {}; n = max(1, round(math.dist(a, b) * 3))
    for k in range(n + 1):
        x, y = lerp(a[0], b[0], k / n), lerp(a[1], b[1], k / n)
        for u in range(wide):
            for v in range(wide): out.setdefault((round(x - .5 + u), round(y - .5 + v)), k / n)
    return out
def elbow(a, b, way, arm=8.0, out=2.6):                 # both halves alike; a hand near the shoulder: the arm points at us, the elbow stands off no more than `out`
    d = max(.01, math.dist(a, b)); h = min(out, math.sqrt(max(0, arm * arm - d * d)) / 2); u, v = (b[0] - a[0]) / d, (b[1] - a[1]) / d; x, y = (a[0] + b[0]) / 2, (a[1] + b[1]) / 2
    return max(((x - v * h, y + u * h), (x + v * h, y - u * h)), key=lambda e: e[0] * way[0] + e[1] * way[1])
def armed(q, hands, d, ox, oy, level):                  # the arms of a blow over a dressed frame that looks d (not left); hands: the main one, the Shears' second
    q = dict(q); hidden = {p for p in q if p[1] <= oy - 11 and (abs(p[0] - ox + .5) < 5 if d == 'down' else p[0] > ox + 1 if d == 'right' else abs(p[0] - ox + .5) < 7)}      # his face, hair and hood stay clear
    for k, hand in ((1, hands[1]), (0, hands[0])):
        if not hand: continue
        if d == 'up': k = int(hand[0] < ox)             # from behind: the arm on the side the hand is on, its middle part before him and out of sight
        a = (SHOULDER[d][k][0] + ox, SHOULDER[d][k][1] + oy); side = 1 if (k == 1) == (d == 'down') else -1; e = elbow(a, hand, (-1, 1) if d == 'right' else (side, .6)); top, shade, cuff = SLEEVE[level]
        fore = limb(e, hand); L = math.dist(e, hand); arm = {p: 'u' if d == 'down' and level == 4 else top for p in limb(a, e)}; arm.update({p: cuff if t * L > L - 1.6 else top for p, t in fore.items()})
        for _ in (0, 1):                                # a folded arm is one piece: no ink in the gaps between its halves
            arm.update({n: shade for p in list(arm) for n in near4(p) if n not in arm and sum(m in arm for m in near4(n)) > 2})
        arm.update({p: shade for p, c in arm.items() if c == top and (p[0], p[1] + 1) not in arm and (p[0], p[1] - 1) in arm}); arm.update({(hand[0], hand[1]): 'o', (hand[0] - 1, hand[1]): 'o', (hand[0], hand[1] - 1): 's', (hand[0] - 1, hand[1] - 1): 'o'})
        if d == 'up': arm = {p: c for p, c in arm.items() if (p[0] - ox + .5) * side > 4.5}
        arm = {p: c for p, c in arm.items() if p not in hidden and p[1] < FEET}
        for p in arm:                                   # ink all round it where it lies on him
            for n in near4(p):
                if n in q and n not in arm and n not in hidden: q[n] = 'k'
        q.update(arm)
        for p in sorted({(x + u, y + v) for x, y in arm for u in range(-3, 4) for v in range(-3, 4)} - set(arm) - hidden):      # ink in a checker: every second px goes
            N = [q.get(n) for n in near4(p)]
            if q.get(p) == 'k' and None not in N and 'k' not in N and sum(q.get((p[0] + u, p[1] + v)) == 'k' for u in (-1, 1) for v in (-1, 1)) > 2: q[p] = max(sorted(set(N) - set('oesW')) or ['w'], key=N.count)
        near = {(x + u, y + v) for x, y in arm for u in range(-3, 4) for v in range(-3, 4)}
        for p in sorted(near - set(arm) - hidden):      # specks of ink the arm cut loose
            N = [q.get(n) for n in near4(p)]
            if q.get(p) == 'k' and None not in N and 'k' not in N and sum(q.get((p[0] + u, p[1] + v)) == 'k' for u in (-1, 0, 1) for v in (-1, 0, 1)) < 3: q[p] = max(sorted(set(N) - set('oesW')) or ['w'], key=N.count)
    return {p: c for p, c in ink(q).items() if p[1] <= FEET}
def hands_of(clip, dir, i, level):                      # both hands of a frame as this level holds them, or None
    key = 'right' if dir == 'left' else dir; out = []
    for off, T in ((False, GRIPS), (True, OFF)):
        h = (T.get((clip, key)) or [None] * 9)[i]; s = HOLD.get((clip, key, i, off, level), (0, 0)); out.append(h and (h[0] + s[0], h[1] + s[1]))
    if out[1] and key == 'right': out[1] = None         # his far arm is behind him
    if out[1] and key == 'up' and i == 3: out = [None, None]     # the Shears at rest again: two bent arms from behind read as arms akimbo
    return out
# the roll: side on he is tucked in and turned a quarter a frame, as his own (the user picked that turn 2026-12-03); toward us and away the ball of roll.py, out of a crouch into a crouch
UPRIGHT = dict(right={0: (.35, 0), 1: (.7, 2), 5: (.3, 6), 6: (.6, 3), 7: (.5, 1), 8: (.25, 0)}, down={0: (.3, 0), 1: (.45, 6), 5: (.4, 7), 6: (.4, 5), 7: (.35, 2), 8: (.3, 0)}, up={0: (.3, 0), 1: (.45, 5), 5: (.4, 8), 6: (.4, 5), 7: (.35, 2), 8: (.3, 0)})     # frame: how far the coat stands off, how deep he ducks more than his own frame
def ducked(d, i, level):                                # the frames he is on his feet
    px = bare('roll', d, i); swing, deep = UPRIGHT[d][i]; f = frame('roll', d, i); a, b = f.head, frame('idle', d, 0).head; ox = round((a[0] + a[1] - b[0] - b[1]) / 2); oy = max(0, a[2] - b[2]) if i in (0, 8) else deep if level > 1 else min(deep, 6)      # today's cape is short: deeper it is a line on the ground
    if d == 'right' and i not in (0, 8): ox = {1: 1, 5: 0, 6: 1, 7: 1}[i]
    still = cellpx('idle', d, 0)[0]; body = {q: c for q, c in px.items() if q[1] > oy - 10 and (c not in 'ri' or level < 3 or d != 'right')} if i in (0, 8) else {q: c for q, c in still.items() if q[1] > oy - 10} if d != 'right' else {q: c for q, c in px.items() if q[1] > oy - 8 and q[0] > ox - 4 and c not in 'ri'}
    body.update({(x + ox, y + oy): c for (x, y), c in HEAD[d].items()}); w = (swing, swing) if d != 'right' else (swing, 0)
    if level < 2: return ink(body)
    return dress(body, d, ox, oy, level, w, (w[0] * .5, w[1] * .5))
@functools.lru_cache(maxsize=None)
def tuck(level):                                        # side on, knees drawn up, the coat round them: the ball that is turned
    w = ({2: .1, 3: .1, 4: -.1, 5: .05}[level], 0); q = dress({(x, y + 7): c for (x, y), c in HEAD['right'].items()}, 'right', 0, 7, level, w, w); low = {}
    for x in range(-3, 5):
        for y in range(-3, 1): low[x, y] = 'w' if y < 0 else 'k'
    if level > 3:                                       # hood and coat close to one round ball, a short end of the hem flutters off it: a long one read as an ear
        top = SLEEVE[9 - level][0]; off = lambda x, y: math.hypot((x + .5) / 8.6, (y + 7) / 8.2); q = {p: c for p, c in q.items() if off(*p) <= (1.22 if -4 < p[1] < 0 else 1.06)}
        for x in range(-9, 0):
            for y in range(-13, 1):
                if off(x, y) <= 1 and (x, y) not in q or q.get((x, y)) == 'k' and off(x, y) < .86 and y > -9: q[x, y] = 'w' if x + y > -9 + 2 * (y > -4) or abs(x + y + 13) < 1 else top
    return ink({**{q_: c for q_, c in low.items()}, **q})
def quarter(px, n):                                     # turned n quarters clockwise, on the ground, over his feet
    for _ in range(n): px = {(-y, x): c for (x, y), c in px.items()}
    xs, ys = [x for x, _ in px], [y for _, y in px]; mx = (min(xs) + max(xs) + 1) // 2; return {(x - mx, y - max(ys)): c for (x, y), c in px.items()}
LEAPS = False                                            # the roll toward us and away: the ball (roll.py), or a leap into it
def rolled(dir, i, level, leaps=None):
    d = 'right' if dir == 'left' else dir
    if d != 'right': return roll.rolled(d, i, level, lambda i: ducked(d, i, level), LEAPS if leaps is None else leaps)
    px = ducked(d, i, level) if i in UPRIGHT[d] else quarter(tuck(level), i - 1); return mirror(px) if dir == 'left' else px
@functools.lru_cache(maxsize=None)
def wear(clip, dir, i, level, gain=0, arms=True):
    if level < 2: return bare(clip, dir, i, gain)
    if clip == 'idle': return breath(picked(B, {**VIEW, 'left': 'left'}[dir], level), i)
    if clip == 'roll': return rolled(dir, i, level)
    at = seat(clip, dir, i, gain); assert at, f'no head found: {clip} {dir} {i}'
    d, ox, oy = at; px = bare(clip.replace('hurt_flash', 'hurt'), dir, i, gain); now, old = swings(clip, dir, i, gain); left = d == 'left'
    if left: px, d, ox = mirror(px), 'right', -ox
    out = dress(px, d, ox, oy, level, now, old)
    if arms and level > 3:                              # the hand by the clip's own facing, the shoulder by where he looks: in a spin they part
        H = [h and (h[0] if left == (dir == 'left') else -h[0], h[1]) for h in hands_of(clip, dir, i, level)]
        if any(H): out = armed(out, H, d, ox, oy, level)
    if clip.endswith('hurt_flash'): out = {q: 'k' if c == 'k' and any(n not in out for n in near4(q)) else 'W' for q, c in out.items()}
    return mirror(out) if left else out
def check():                                            # the kit put on the standing man against the picked grids
    bad = 0
    for d in VIEW:
        for l in (2, 3, 4, 5):
            a = dress(dict(cellpx('idle', d, 0)[0]), d, 0, 0, l, (0, 0), (0, 0)); b = picked(B, VIEW[d], l); off = {q: (a.get(q), b.get(q)) for q in set(a) | set(b) if a.get(q) != b.get(q)}; bad += len(off)
            if off: print(d, l, len(off), 'px off', sorted(off.items(), key=lambda q: q[0][::-1])[:12])
    print('standing: every px as picked' if not bad else f'{bad} px off'); return bad
def view(path, clips, level, sides=('down', 'right', 'up'), cols=12, k=3):
    cells = []
    for n in clips:
        for d in sides: cells += [wear(n, d, i, level) for i in range(CLIPS[n][d][2])]
        while len(cells) % cols: cells.append(None)
    sheet(cells, path, cols, k=k)
def lumps(px):
    todo = set(px); n = 0
    while todo:
        st = [todo.pop()]; n += 1
        while st:
            x, y = st.pop()
            for q in [(x + a, y + b) for a in (-1, 0, 1) for b in (-1, 0, 1)]:
                if q in todo: todo.remove(q); st.append(q)
    return n
def faults(clip):                                       # every frame of a clip, all sides, levels and bow bodies: what may never be
    out = []; n = 0
    for gain in range(BOW_LEVELS if clip.startswith('bow_') else 1):
        for d in D4:
            for i in range(CLIPS[clip][d][2]):
                b = bare(clip, d, i, gain); wide = lambda q: max(x for x, _ in q) - min(x for x, _ in q) + 1; eyes = [q for q, c in b.items() if c == 'W' and q[1] < -10] if not clip.startswith(('read', 'bow', 'roll')) and 'flash' not in clip else []
                for l in (2, 3, 4, 5):
                    q = wear(clip, d, i, l, gain); n += 1; new = [p for p, c in wear(clip, d, i, l, gain, False).items() if b.get(p) != c]      # what he wears, not the bow he holds nor the arm that strikes
                    for bad, why in ((wide(new) > max(WIDE, wide(b)) and 'flash' not in clip, f'{wide(new)} wide'), (max(y for _, y in q) > FEET or min(y for _, y in q) < -30, 'out of its cell'), (max(max(x, -1 - x) for x, _ in q) >= 24, 'out of three tiles'), (any(q.get(e) != 'W' for e in eyes), 'eyes covered'),
                        (any(c != 'k' and any(m not in q and m[1] <= FEET for m in near4(p)) for p, c in q.items()), 'outline open'), (lumps(q) > lumps(b), 'loose px'), (set(q.values()) - set(RGB), 'colour off the 16')):
                        if bad: out.append(f'{clip} {d} {i} level {l} bow {gain}: {why}')
    return n, out
if __name__ == '__main__':
    a = sys.argv[1:]
    if a[0] == 'check':                                 # the standing man against the picked grids, then every frame of every move
        from concurrent.futures import ProcessPoolExecutor
        off = check()
        with ProcessPoolExecutor(4) as ex: R = list(ex.map(faults, CLIPS))
        F = [f for _, q in R for f in q]; print(sum(n for n, _ in R), 'dressed frames,', len(F), 'faults', *F[:20], sep='\n' if F else ' '); sys.exit(bool(off or F))
    if a[0] == 'view': view(a[1], a[3].split(','), int(a[2]), *([a[4].split(',')] if len(a) > 4 else []))
