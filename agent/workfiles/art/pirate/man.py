# man.py: the pirate as a puppet of his own picked px (bodies/, parts/): at rest he is the pick px for px, posed his head, hat,
# coat, arms, legs and what he holds move by themselves. every scene of his weapons draws him through Man.cell()
# px are {(x, y): letter} round his feet: x ahead, y down (up is negative), facing right; left mirrors right
import functools, math, os, re, sys
sys.dont_write_bytecode = True
MINE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.abspath(os.path.join(MINE, *['..'] * 4))
sys.path[:0] = [os.path.join(MINE, 'bodies'), os.path.join(MINE, '..', 'mobs', 'fights'), os.path.join(MINE, '..', 'bodies-tools')]
import heads, parts as partlib
from show import *
CX, FEET = 32, 46
HATS = dict(tricorn='a', bicorn='c', navy='d', feather='g', scarf='h')
N4 = ((1, 0), (-1, 0), (0, 1), (0, -1))
def rows(x0, y0, text):
    return {(x0 + x - CX, y0 + y - FEET): c for y, r in enumerate(text.split()) for x, c in enumerate(r) if c != '.'}
def lay(under, over, clear=False):
    under.update(over); [under.pop(p) for p in [p for p, c in under.items() if c == '_']]
def edge(px): return ink(px)
def move(px, dx, dy): return {(x + dx, y + dy): c for (x, y), c in px.items()} if dx or dy else dict(px)
@functools.lru_cache(maxsize=None)
def picked(level, f): return partlib.read(f'{MINE}/parts/j{level}_{f}.txt')[0]
@functools.lru_cache(maxsize=None)
def back():
    out, cur = {}, None
    for l in open(f'{MINE}/parts/up.txt'):
        w = l.split('#')[0].split()
        if not w: continue
        if w[0] == 'part': cur = [int(w[3]), int(w[4]), []]; out[w[1]] = cur
        else: cur[2].append(w[0])
    return {k: rows(x, y, '\n'.join(r)) for k, (x, y, r) in out.items()}
def piece(p): return rows(p['x'], p['y'], '\n'.join(p['rows'] + [p['rows'][-1]] * p['cover']))
# his hair without a hat: its line two rows lower than under one, no big forehead (the user 2026-12-23); a hat on his head is the picked one
HAIR = dict(down={(x - 5, -16 + y): c for y, r in enumerate(('nnnkknnkkn', 'knkoooookk')) for x, c in enumerate(r)},
    right={(3, -17): 'n', (4, -17): 'n', (2, -16): 'n', (3, -16): 'n', (4, -16): 'k', (0, -15): 'n', (1, -15): 'k'}, up={})
@functools.lru_cache(maxsize=None)
def hat(name, level, f):
    """the hat as picked, what flies behind his head; without one his hair"""
    return (*hat_picked(name, level, f), {}) if name else ({}, [], HAIR[f])
@functools.lru_cache(maxsize=None)
def hat_picked(name, level, f):
    s = HATS[name]; face = 'd' if f in ('down', 'up') else 'r'; p = heads.H[f'{s}{level}{face}']
    top = rows(*p[0][:3]); tails = [rows(*q[:3]) for q in p[1:] if len(q) > 3] if s in 'ah' else []
    if f != 'up': return top, tails
    px = {(-1 - x, y): 'k' if c == 'W' and s != 'g' else c for (x, y), c in top.items()}; low = max(y for _, y in px)
    if s in 'ad':                                   # the cloth goes straight round, its knot behind
        for x in range(-6, 6): px[x, low - 1] = 'r'; px[x, low] = 'w'
    tails = [rows(33, 33, '.rrk\nkrwk\nkrk.\nrwk.\nkk..')] if s == 'a' else [rows(31, 31, 'nbnk\nknnk\nnkbn\nnk.n\nk..k')] if s == 'h' else []
    return px, tails
@functools.lru_cache(maxsize=None)
def plaits(level, f):
    if f == 'up': return [back()['plaitl'], back()['plaitr']]
    out = [rows(*q[:3]) for q in heads.H[f'd{level}{f[0]}'][1:]]
    if f == 'right' and level > 1: out[0].update(ROOT_OF_LOCK)
    return out
# facing right the high collar of level 2 and 3 lay over the lock's first row: it hung loose from his head (the user 2026-12-24)
ROOT_OF_LOCK = {(-7, -16): 'k', (-6, -16): 'n', (-5, -16): 'n', (-4, -16): 'k', (-7, -15): 'k', (-6, -15): 'w', (-5, -15): 'n', (-4, -15): 'k'}
def line(px, a, b, w, tones):                       # a limb: w px wide, tones across it from the lit side to the dark one
    n = max(1, round(math.hypot(b[0] - a[0], b[1] - a[1]) * 2)); d = math.hypot(b[0] - a[0], b[1] - a[1]) or 1; ux, uy = -(b[1] - a[1]) / d, (b[0] - a[0]) / d
    if uy + ux * .6 < 0: ux, uy = -ux, -uy           # the first tone lies upper left
    for j, c in enumerate(tones):
        o = (j + .5) * w / len(tones) - w / 2
        for i in range(n + 1): k = i / n; px[math.floor(a[0] + (b[0] - a[0]) * k + ux * o + .5), math.floor(a[1] + (b[1] - a[1]) * k + uy * o + .5)] = c
def joint(a, b, u, l, bend):                        # the elbow or knee between a and b
    dx, dy = b[0] - a[0], b[1] - a[1]; dy += 3 * max(0, 1 - math.hypot(dx, dy) / 3)                # a hand passing the shoulder never throws the elbow over
    d = max(abs(u - l) + .1, min(math.hypot(dx, dy) or .1, u + l - .1)); k = (u * u - l * l + d * d) / (2 * d); h = math.sqrt(max(0, u * u - k * k)); L = math.hypot(dx, dy) or .1
    return a[0] + dx / L * k - dy / L * h * bend, a[1] + dy / L * k + dx / L * h * bend
def reach(a, b, far):                               # b no farther from a than the arm is long
    d = math.hypot(b[0] - a[0], b[1] - a[1]); return b if d <= far else (a[0] + (b[0] - a[0]) * far / d, a[1] + (b[1] - a[1]) * far / d)
SHOULDER = {'right': ((-2, -10), (2, -10)), 'down': ((-9, -10), (9, -10)), 'up': ((9, -10), (-9, -10))}   # his sword hand first
ARM = 12
class Pose:
    """sink px down, lean k a px of height, head and hat (dx, dy) past the body, tail px the coat flies back, plait px the plaits
    swing, near and far (x, y) of the hands or None (the sleeve at rest), feet ((x, y) near, (x, y) far) or None, guns the pistols
    left on his chest, i the breath's frame"""
    def __init__(s, sink=0, lean=0, head=(0, 0), hat=(0, 0), tail=0, plait=0, near=None, far=None, feet=None, guns=None, i=0, elbow=1, bare=False, turn=0):
        s.sink, s.lean, s.head, s.hat, s.tail, s.plait, s.near, s.far, s.feet, s.guns, s.i, s.elbow, s.bare, s.turn = sink, lean, head, hat, tail, plait, near, far, feet, guns, i, elbow, bare, turn
    def mix(s, o, k):                               # between two poses
        m = lambda a, b: a + (b - a) * k; two = lambda a, b: (m(a[0], b[0]), m(a[1], b[1])); hand = lambda a, b: two(a, b) if a and b else (b if k >= .5 else a)
        ft = tuple(two(p, q) for p, q in zip(s.feet, o.feet)) if s.feet and o.feet else (o.feet if k >= .5 else s.feet)
        return Pose(m(s.sink, o.sink), m(s.lean, o.lean), two(s.head, o.head), two(s.hat, o.hat), m(s.tail, o.tail), m(s.plait, o.plait), hand(s.near, o.near), hand(s.far, o.far), ft, o.guns if k >= .5 else s.guns, o.i, o.elbow if k >= .5 else s.elbow, o.bare, m(s.turn, o.turn))
BREATH = (0, 0, 0, 1, 1, 1, 0, 0); LATE = (0, 0, 0, 0, 1, 1, 1, 0)
SWAY = dict(right=((0, 0, -1, -1, 0, 0, 0, 0), (0,) * 8), down=((0, 0, 0, 0, 1, 1, 0, 0), (0, 0, -1, -1, 0, 0, 0, 0)), up=((0, 0, 0, 0, 1, 1, 0, 0), (0, 0, -1, -1, 0, 0, 0, 0)))
def legs_right(feet, sink):
    far, near = {}, {}
    for (fx, fy), hip, px, tone in ((feet[1], (2, -5 + sink), far, 'n'), (feet[0], (-2, -5 + sink), near, 'n')):
        ankle = (fx - 1, fy - 2); knee = joint(hip, ankle, 3.2, 3.2, -1); line(px, hip, knee, 3, 'nn' if px is far else 'nnn'); line(px, knee, ankle, 3, 'www')
        for x in range(-2, 3): px[round(fx) + x, round(fy) - 1] = 'w'; px[round(fx) + x, round(fy)] = 'w' if x < 2 or fy == 0 else 'k'
    return edge(far), edge(near)
HEADED = ('face', 'hair', 'tail')
def body(f, level, p):
    """the man without hat and plaits, as his parts are drawn: back to front, the sleeve of an arm in use left out"""
    s = round(p.sink); breath = BREATH[p.i % 8]; a, b = SWAY[f][0][p.i % 8], SWAY[f][1][p.i % 8]; k = p.lean if f == 'right' else 0
    hx, hy = round(p.head[0] + 12 * k), round(p.head[1]) + s + breath; guns = 9 if p.guns is None else p.guns; out, late = {}, []
    lean = lambda px: {(x + round(-(y + 5) * k) if y < -5 else x, y): c for (x, y), c in px.items()} if abs(k) > .01 else px
    if f == 'up':
        B = back(); P = picked(level, 'down'); mir = lambda n, d: {(-1 - x + d, y + s): c for (x, y), c in piece(P[n]).items()} if n in P else {}
        legs = B['legs']
        if p.feet: legs = {(x + (round(p.feet[1][0]) if x < 0 else round(p.feet[0][0])), y + (round(p.feet[1][1]) if x < 0 else round(p.feet[0][1]))): c for (x, y), c in legs.items()}
        lay(out, legs); pan = move(B['back'], 0, s)
        if level == 3: pan.update({(x, y): 's' for (x, y), c in pan.items() if y == s and c != 'k'}); pan.update({(-3, -8 + s): 's', (2, -8 + s): 's'})
        if level > 1: pan.update({(-3, -6 + s): 's', (2, -6 + s): 's'})
        for n in ('coatl', 'coatr', 'hem'): lay(out, mir(n, 0))
        lay(out, {(x, y + s): 'w' if y < -1 else 'k' for x in range(-10, 10) for y in range(-8, 0) if (x, y + s) not in out and abs(x + .5) < 9})
        lay(out, pan)
        for n, d in (('sleevel', a), ('cuffl', a)): lay(out, mir(n, d)) if p.far is None else None
        for n, d in (('sleever', b), ('cuffr', b)): lay(out, mir(n, d)) if p.near is None else None
        for n in ('collarl', 'collarr'): lay(out, mir(n, 0))
        out = ink(out); lay(out, move(B['hair'], hx, hy)); return ink(out)
    P = picked(level, f); used = (('sleeve', 'cuff') if p.near else ()) if f == 'right' else (('sleevel', 'cuffl') if p.near else ()) + (('sleever', 'cuffr') if p.far else ())
    if f == 'right' and p.tail > .5: lay(out, lean(flare(level, p.tail, s)))
    for n, q in sorted(P.items(), key=lambda v: v[1]['z']):
        if n in used or (n[:3] == 'gun' and int(n[3]) > guns): continue
        px = piece(q)
        if n == 'legs':
            if p.feet and f == 'right': far, near = legs_right(p.feet, s); px = {**far, **near}
            elif p.feet: px = {(x + (round(p.feet[0][0]) if x < 0 else round(p.feet[1][0])), y + (round(p.feet[0][1]) if x < 0 else round(p.feet[1][1]))): c for (x, y), c in px.items()}
            lay(out, px); continue
        if n in HEADED: lay(out, move(px, hx, hy)); continue
        dx = {'sleeve': a, 'cuff': a, 'sleevel': b, 'cuffl': b, 'sleever': a, 'cuffr': a}.get(n, 0); dy = breath if n == 'trunk' or n[:3] == 'gun' else 0
        lay(out, lean(move(px, dx, dy + s)))
    return clean(ink(out))
def clean(px):                                      # bodies' own rule (pirate_fj/go.py): a lone px below the face takes the colour beside it
    at = lambda x, y: px.get((x, y), '.'); out = tidy(dict(px))
    def new(x, y):
        q = at(x, y)
        if y < -10 or q in '.ksoW' or any(at(x + a, y + b) == q for a in (-1, 0, 1) for b in (-1, 0, 1) if a or b): return q
        near = [v for v in (at(x + a, y + b) for a, b in ((-1, 0), (1, 0), (0, -1), (0, 1))) if v not in '.ksW']; return max(near, key=near.count) if near else 'k'
    px = out; return {q: new(*q) for q in px}
def flare(level, t, s):                             # the coat's back torn up by the wind: a tongue that rises and thins, two folds
    px = {}; n = round(t)
    for i in range(n + 1):
        k = i / max(1, n); top = -9 + round(1 * k) + s; low = -2 - round(k * k * 3) + s + (1 if i % 5 < 2 and k < .8 else 0)
        for y in range(top + round(2 * k), low + 1): px[-8 - i, y] = 'r' if y < top + 3 + round(k) else 'w' if (y + i // 3) % 4 == 0 or y == low else 'r'
    if level > 1: px.update({(x, y): 's' for x, y in [max(((x, y) for x, y in px if x == q), key=lambda v: v[1]) for q in {x for x, _ in px}]})
    return px
def swing(px, d):                                   # a hanging thing: its top stays, its end goes d px aside
    if abs(d) < .5: return px
    ys = [y for _, y in px]; a, b = min(ys), max(ys); return {(x + round(d * ((y - a) / max(1, b - a)) ** 1.4), y): c for (x, y), c in px.items()}
def put_head(out, f, level, hatname, p):
    """plaits and hat on his head; None as hat: bare headed"""
    k = p.lean if f == 'right' else 0; dx, dy = round(p.head[0] + 12 * k), round(p.head[1]) + round(p.sink); breath, late = BREATH[p.i % 8], LATE[p.i % 8]
    top, tails, hair = hat(hatname, level, f); hair = move(hair, dx, dy + breath)
    pl = [move(swing(q, p.plait), dx, dy + late) for q in plaits(level, f)]; tl = [move(swing(q, p.plait * 1.5), dx, dy + late) for q in tails]
    top = move(top, dx + round(p.hat[0]), dy + breath + round(p.hat[1]))
    order = pl + tl + [hair, top] if f == 'down' else tl + pl + [hair, top] if f == 'right' else pl + [hair, top] + tl; own = set()
    for q in order: lay(out, q); own |= set(q)
    for x, y in list(own):
        if out.get((x, y), 'k') != 'k':
            for a, b in N4: out.setdefault((x + a, y + b), 'k')
def arm(f, level, hand, which, p):
    """a sleeve from the shoulder to the hand: px, and the hand's place"""
    s = round(p.sink); sh = SHOULDER[f][which]; k = p.lean if f == 'right' else 0; sh = (sh[0] - sh[1] * k * .6, sh[1] + s); hand = reach(sh, hand, ARM)
    el = joint(sh, hand, 5.6, 6.6, (p.elbow if f == 'right' else (1 if (hand[0] - sh[0] > 0) != (which == 0) else -1)) * (1 if which == 0 else .8)); px = {}
    dark = which == 1 and f == 'right'; line(px, sh, el, 3, 'www' if dark else 'rrw'); d = math.hypot(hand[0] - el[0], hand[1] - el[1]) or 1; ux, uy = (hand[0] - el[0]) / d, (hand[1] - el[1]) / d
    cuff = (hand[0] - ux * 2.2, hand[1] - uy * 2.2); line(px, el, cuff, 3, 'www' if dark else 'rrw')
    a, b = (cuff[0] + uy * 1.6, cuff[1] - ux * 1.6), (cuff[0] - uy * 1.6, cuff[1] + ux * 1.6); line(px, a, b, 1, 's' if level > 1 else 'w' if not dark else 'k')
    fist = {}; hx, hy = math.floor(hand[0] + .5), math.floor(hand[1] + .5)
    for x, y, c in ((0, 0, 'o'), (-1, 0, 'o'), (0, -1, 'o'), (-1, -1, 'o' if not dark else 'u'), (0, 1, 'u'), (-1, 1, 'u')): fist[hx + x, hy + y] = c
    return ink(px), ink(fist), (hx, hy)
def cell(f, level, hatname, p, held=None, off=None):
    """the whole man. held(hand) and off(hand): what the sword hand and the other one hold, px in his own frame"""
    out = {}; front, behind = [], []
    for which, hand, thing in ((1, p.far, off), (0, p.near, held)):
        if hand is None: continue
        sleeve, fist, at = arm(f, level, hand, which, p); th = thing(at) if thing else {}
        group = {}; lay(group, sleeve) if f != 'up' else None; lay(group, th); lay(group, fist); lay(group, sleeve) if f == 'up' else None
        (behind if (f == 'right' and which == 1) or (f == 'up' and hand[1] < -9) else front).append(group)
    for g in behind: lay(out, g)
    lay(out, body(f, level, p)); low = [g for g in front if f == 'down' and False]
    put_head(out, f, level, hatname, p)
    for g in front: lay(out, g)
    return Cell(tidy(out), True)
def tidy(px):                                       # a clear px shut in on four sides is ink
    xs = [x for x, _ in px]; ys = [y for _, y in px]
    for x in range(min(xs), max(xs) + 1):
        for y in range(min(ys), max(ys) + 1):
            if (x, y) not in px and all((x + a, y + b) in px for a, b in N4): px[x, y] = 'k'
    return px
if __name__ == '__main__':                          # at rest he is the pick
    from PIL import Image; bad = 0
    for h in HATS:
        for f in ('down', 'right'):
            for l in (1, 2, 3):
                im = Image.open(f'{MINE}/../picks/pirate-body-{h}-{f}-{l}.png').convert('RGBA'); p = im.load()
                for i in range(8):
                    want = {(x - CX, y - FEET): stage.BACK[p[i * 64 + x, y][:3]] for x in range(64) for y in range(48) if p[i * 64 + x, y][3]}; got = cell(f, l, h, Pose(i=i)).px
                    n = [q for q in set(want) | set(got) if want.get(q) != got.get(q)]; bad += len(n)
                    if n and i in (0, 4): print(h, f, l, i, len(n), [(q, want.get(q), got.get(q)) for q in n[:7]])
    print('px off the picks:', bad)
