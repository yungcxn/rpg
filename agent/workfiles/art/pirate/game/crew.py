# crew.py [<level> | look <level>]: the flag's three dead sailors and its flying skull as the game takes them, in black and gold.
# men: facing right only (they fight from the side, left mirrors), without weapon: the mockup's own scenes run (tricorn.py Dead, Crew's
# steps) and each frame is one of theirs; the walk and the stand are the same poses with the cloth's wave laid into the loop.
# skull: from the side the strips' own frames, from the front and from behind drawn here (FRONT, BACK_, TRAIL).
# -> assets/pirate/crew/crew_<level>.png (a row a man and move, 64 px a frame, feet at 32, 56), crew_<level>.txt a line a frame as game.py's, a man's with
# the left and top of his face; the pictures of look go to scratch/pirate/game/crew. the build packs them (tool/derive/crew_pack.zig)
import functools, os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
from game import *
import tricorn as T
from moves import P, WALK
CALM = 3.4                                           # a plait's swing at most: in a held frame a wider one stands torn in the air
F_ = T.F_; DIR = os.path.join(GAME, 'crew'); OUT = os.path.join(ROOT, 'assets/pirate/crew'); KINDS = ('sabre', 'pike', 'axe'); SCENES = {1: ('a_heavy',), 2: ('a_heavy', 'a_rule', 'a_big'), 3: ('a_heavy', 'a_fight')}
RESTS = (P(near=(8, -7), feet=F_(4, -4), lean=.06), P(near=(10, -8), feet=F_(4, -4), lean=.06), P(near=(5, -8), far=(8, -6), feet=F_(4, -4), lean=.06)); RESTANG = (-32, -86, -128)
FACE = ((-1, -16), (6, -10)); KEPT = 'sink lean head near far feet'.split()
def flat_(v): return tuple(x for q in v for x in flat_(q)) if isinstance(v, tuple) else (None if v is None else round(v, 3),)
def same(a, b): return all(flat_(getattr(a, k)) == flat_(getattr(b, k)) for k in KEPT)
# a man on no stage, drawn by the mockup's own Dead.cell
@functools.lru_cache(maxsize=None)
def stage_(): c = T.Stage(seed=1); T.Cap(c, 50, 78, 'tricorn', 1); return c
def man(kind, l, p, t=0, seed=0, gaze=1, dim=0, up=1.0, gone=0, ang=None, fire=False):
    """(px, the weapon hand, the other): without what he holds; fire: with the flames of the bare skull"""
    d = T.Dead(stage_(), 0, 0, kind, 1, l); stage_().acts.pop(); d.p, d.seed, d.gaze, d.dim, d.up, d.gone, d.calm = p, seed, gaze, dim, up, gone, False; d.c.t = t; h = d.hand(), d.hand(1) if p.far else None; was = T.dye.rimmed
    p = d.p = copy.copy(p); p.plait = max(-CALM, min(CALM, p.plait))
    if ang is None: d.held_px = lambda at, z: {}
    else: d.ang = ang
    if not fire: T.dye.rimmed = lambda px, e: {}
    try: return d.cell().px, *h
    finally: T.dye.rimmed = was
# the strips: every man and every skull of a scene, frame by frame
@functools.lru_cache(maxsize=None)
def strip(scene, l):
    men, skulls, ids, draw, bite = [], [], {}, T.Dead.draw, T.Bite.draw
    def d(s, sc):
        if not s.hidden:
            was, vx = s.dir, s.vx; s.dir = 'right'; s.vx *= -1 if was == 'left' else 1
            men.append(dict(i=len(sc.frames), who=ids.setdefault(s, len(ids)), kind=s.kind, t=s.c.t, seed=s.seed, own=s.p, p=s.live(), ang=s.ang, up=s.up, dim=s.dim, gaze=s.gaze, gone=s.gone, f=-1 if was == 'left' else 1, x=s.x, y=s.y, lift=s.lift, px=s.cell().px)); s.dir, s.vx = was, vx
        draw(s, sc)
    def b(s, sc):
        if not s.hidden: skulls.append(dict(i=len(sc.frames), t=s.t, jaw=s.jaw, nod=s.nod, vx=s.vx, dead=s.dead, lit=s.lit, x=s.x, y=s.y, lift=s.lift))
        bite(s, sc)
    T.Dead.draw, T.Bite.draw = d, b
    try: frames_ = [f.convert('RGB') for f in T.SCENES[scene](l)]
    finally: T.Dead.draw, T.Bite.draw = draw, bite
    return men, skulls, frames_
K = lambda name, k: {0: T.SW, 1: T.PK, 2: T.AX}[k][name]
RISING = P(sink=3, lean=-.05, near=(4, -10), far=(8, -8), feet=F_(5, -6)); KNEEL = P(sink=3, lean=.3, near=(8, -12), far=(9, -4), feet=F_(5, -5))
def ASIDE(k): return P(sink=1, lean=-.1, near=RESTS[k].near, far=RESTS[k].far, feet=F_(5, -5))
def trod(k, i, hold=None):                           # tricorn.py tread(), ahead at 1.7 px a frame: the pose of step i, its cloth blown by the way
    a, b, sink, tail, pl = WALK[i]; h = hold or RESTS[k]; return P(sink=sink + h.sink * .5, lean=h.lean * .6 + .1, tail=2.7, plait=pl * .5, near=(h.near[0], h.near[1] + sink), far=h.far, feet=(a, b), head=h.head, guns=0)
def breath(k, i): p = copy.copy(RESTS[k]); p.i = i; p.guns = 0; return p
# (ticks, its pose, the weapon's angle, what lands, how the strips come to it): the pose is searched in the strips by its numbers
def moves_(k):
    r, a = RESTS[k], RESTANG[k]; way = lambda f, t, n=3: (lambda i: f.mix(t, i / n))
    half = KNEEL.mix(r, T.ease((8 / 12 - .4) / .6)); q = dict(rise=[(14, KNEEL, T.lerp(-80, a, .25), ''), (10, half, T.lerp(-80, a, 8 / 12), '')], aside=[(4, ASIDE(k), a, '')], look=[(10, r, a, '')], hands=[(20, T.HANDS, (40, -78, 48)[k], '')], upright=[(10, T.UPR, a, '')])
    if k == 0:
        c, u = way(K('up', 0), K('cut', 0)), way(K('under', 0), K('rise', 0)); ac, au = (lambda i: T.lerp(-112, 30, i / 3)), (lambda i: T.lerp(140, -46, i / 3))
        q.update(back=[(14, K('back', 0), -76, '')], cut=[(6, K('up', 0), -112, ''), (2, c(1), ac(1), ''), (2, c(2), ac(2), ''), (2, K('cut', 0), 30, 'light'), (6, K('low', 0), 44, '')], low=[(16, K('under', 0), 128, ''), (2, u(1), au(1), ''), (2, u(2), au(2), ''), (10, K('rise', 0), -46, 'light')])
    if k == 1: q.update(guard=[(4, K('set', 1), -6, '')], thrust=[(12, K('back', 1), 0, ''), (2, K('back', 1).mix(K('out', 1), .5), 0, ''), (10, K('out', 1), 0, 'light'), (12, K('set', 1), -8, '')])
    if k == 2: d = lambda i: K('up', 2).mix(K('down', 2), (i / 3) ** 3); q.update(chop=[(20, K('up', 2), -122, ''), (2, d(1), T.lerp(-122, 30, 1 / 27), ''), (2, d(2), T.lerp(-122, 30, 8 / 27), ''), (16, K('down', 2), 30, 'heavy'), (14, RISING, -60, '')])
    return q
# the one at the hedge of dead arms (morph_crew.py salutes): up on his knees, his flat hand at the brow, down again; empty hands
HAIL = 1                                             # the pike's man, his hat and coat
def hail(l):
    import morph_crew as M; rest = P(near=(6, -6), feet=F_(4, -4), lean=.04); kneel = P(sink=3, lean=.3, near=(9, -10), far=(8, -3), feet=F_(5, -5)); down = P(near=(5, -14), far=(6, -13), feet=F_(3, -3), sink=1)
    poses = [kneel.mix(rest, T.ease((i + 1) / 6 * 1.3 - .3)) for i in range(6)] + [M.SALUTE] + [M.SALUTE.mix(down, min(1, (i + 1) / 7 * 2)) for i in range(7)]; out_ = []
    for i, p in enumerate(poses):
        p = copy.copy(p); p.guns = 0; px, near, far = man(HAIL, l, p, t=i, seed=0)
        if i == 6: px = {**px, **ink(M.claw((12, -13), -128, 0, -1, 1))}
        out_.append(Man(px, 2, near, far, 0, '', None, dict(p=p, t=i, seed=0)))
    return out_
class Man:
    """a frame: px, ticks, hands, the weapon's angle, hit, and src: the strip's frame it is (scene, dict) or None"""
    def __init__(s, px, ticks, near, far, ang, hit, src, args): s.px, s.ticks, s.near, s.far, s.ang, s.hit, s.src, s.args = px, ticks, near, far, ang, hit, src, args
def men_of(k, l): return [(sc, m) for sc in SCENES[l] for m in strip(sc, l)[0] if m['kind'] == k and m['gone'] == 0]
TURNED = ('aside', 'look')                          # his face turned back over the shoulder, to him
LOOP = 18                                            # frames of the cloth's wave (.35 a frame): the walk's six steps go once through it
def men(l):
    out_ = {}
    for k in range(l):
        a, all_ = RESTANG[k], men_of(k, l); made = lambda p, ticks, ang, hit='', src=None, **z: (lambda r: Man(*r[:1], ticks, *r[1:], ang, hit, src, dict(p=p, **z)))(man(k, l, p, **z)); n = KINDS[k]
        out_[n + '_stand'] = [made(breath(k, 0), 60, a, t=0, seed=0), made(breath(k, 4), 36, a, t=6, seed=0)]
        out_[n + '_walk'] = [made(trod(k, i), 3, a, t=i * LOOP // 6, seed=0) for i in range(6)]
        if k == 1: out_[n + '_guardwalk'] = [made(trod(k, i, K('set', 1)), 3, -12, t=i * LOOP // 6, seed=0) for i in range(6)]
        for name, fr in moves_(k).items():
            row = []
            for ticks, p, ang, hit in fr:
                p = copy.copy(p); p.guns = 0; found = [(sc, m) for sc, m in all_ if same(m['own'], p) and (name == 'hands' or m['dim'] == 0) and (name != 'rise' or m['up'] < 1) and (name not in TURNED or m['gaze'] < 0)]; z = dict(gaze=-1) if name in TURNED else {}
                src = min(found, key=lambda q: (abs(q[1]['ang'] - ang) > 9, q[1]['dim'], name not in TURNED and q[1]['gaze'] < 0, abs(q[1]['p'].plait - p.plait) + abs(q[1]['p'].hat[1] - p.hat[1]) * 2 + abs(q[1]['p'].tail - p.tail) * .3), default=None)
                row.append(made(src[1]['p'], ticks, src[1]['ang'] if abs(src[1]['ang'] - ang) < 9 else ang, hit, src, t=src[1]['t'], seed=src[1]['seed'], **z) if src else made(p, ticks, ang, hit, t=0, seed=0, **z))
            out_[f'{n}_{name}'] = row
        if k == HAIL: out_[n + '_hail'] = hail(l)
    return out_
def armed(k, l, m, t=None):                          # with his weapon and the skull's fire, as the strips
    z = dict(m.args); z['t'] = z['t'] if t is None else t; p = z.pop('p'); return man(k, l, p, ang=m.ang, fire=True, **z)[0]
# the skull that flies ahead. right: the mockup's own drawing; down: its face, at us; up: the back of it, the corner of its cloth, what it trails nearer to us
FRONT = [[r.split() for r in q] for q in ((
'..WWWWW.. .WWWWWWW. WWWWWWWWy WWWWWWWWy WkkWWWkky WkkkWkkky .WWWkWWy. ..WWkWy.. ..kWkWk..', '..WkWkW.. ..ybbby..'), (
'...WWWWW... ..WWWWWWW.. .WWWWWWWWy. WWWWWWWWWWy WkkkWWWkkky WkkkkWkkkky WWkkkWkkkyy .WWWWkWWWy. ..WWWkWWy.. ..kWkWkWk..', '..bWkWkWb.. ...byyyb...'), (
'....WWWWW.... ..WWWWWWWWW.. .WWWWWWWkWWy. WWWWWWWkWWWWy WWWWWWWWkWWWy WkkkWWWWWkkky WkkkkkWkkkkky WkkkkkWkkkkky yWkkkWkWkkkyy .yWWWkWkWWyy. ..yWWWWWWWy.. ..kWkWkWkWk..', '..bWkWkWkWb.. ..bbyyyyybb.. ....bbbbb....'))]
BACK_ = [[r.split() for r in q] for q in ((
'..WWWWW.. .WWWWWWW. WWWWWWWWy WWWWWWWWy WWWWWWWWy WWWWWWWWy .WWWWWWy. .yWWWWyy. ..yyyyy..', '..bbbbb.. ...bnb...'), (
'...WWWWW... ..WWWWWWW.. .WWWWWWWWy. WWWWWWWWWWy WWWWWWWWWWy WWWWWWWWWWy WWWWWWWWWWy .WWWWWWWyy. ..yWWWWyy.. ...yyyyy...', '..bbbbbbb.. ...bnnnb...'), (
'....WWWWW.... ..WWWWWWWWW.. .WWWWWWWkWWy. WWWWWWWkWWWWy WWWWWWWWkWWWy WWWWWWWWWWWWy WWWWWWWWWWWWy WWWWWWyWWWWWy WWWWWyWyWWWyy .yWWyWWWyWyy. ..yyWWWWWyy.. ...yyyyyyy...', '..bbbbbbbbb.. ...bnnnnnb... ....bbbbb....'))]
CLOTH = ((-1, '..rrrrr.. .rrsrrsr. rrrrrrrrr wwwwwwwww'), (0, '.rrrrrrrrr. rrsrrrrrsrr wwwwwwwwwww'), (0, '...rrrrrrrrr... ..rsrrrrrrsrr.. .rrrrrrsrrrrrr. rrsrrrrrrrrrsrr wwwwwwwwwwwwwww'))
KNOT = ('rrrrr wrsrw .wrw. ..w..', 'rrrrrrr wrrsrrw .wrrrw. ..wrw.. ...w...', 'rrrrrrrrrrr wrrrrrrrrrw .wrrrsrrrw. ..wwrrrww.. ....wrw.... .....w.....')      # the corner of the cloth that hangs down the back of his head, its tip in the wind
GLOW = ((), ((-3, -7), (3, -7)), ((-4, -7), (-3, -7), (3, -7), (4, -7)))
# what trails at us from its back in flight: the fire closes over the nape, white hot at the bone, and tears into tongues
TRAIL = [r.split() for r in ('.wr.......rw. .wrr.....rrw. .wrsrWWWrsrw. ..rssWWWWssrw ..wrsWWWWsrw. ..wrssWWssrw. ...wrssWssrw. ...wrrssssrw. ....wrssrsrw. ....wrsrwrrw. .....wrrw.wrw .....wrw...w. ......w......',
    '..w.......w.. .wrr.....rrw. .wrsrWWWWsrw. .wrssWWWWsrw. ..wrsWWWWsrw. ..wrssWWWsrw. ..wrsssWssrw. ..wrrsssrrsrw .wrwwrssrwrrw .ww..wrsrwwrw .....wrrw..w. ......wrw.... .......w.....')]
def flames_(v, t):                                   # six tongues, blown up behind a face that comes at us, or standing when it bites
    S = T.SK().skullfire; out_ = {}
    for i, (a, y0, n) in sorted(enumerate(((-6, -8, 6), (-4, -11, 8), (-1, -13, 10), (2, -13, 9), (4, -11, 7), (6, -8, 6))), key=lambda q: abs(q[0] - 2.4)):
        n = 2 * (n + round(2 * math.sin(t * .8 + i * 2))); x, y, b = a, y0, {}
        for k in range(n):
            r = 1.5 * (1 - k / n) ** .7; y -= .5 + v * .08; x += (math.sin(k * .4 - t * .6 + i) * .4 + a * .035) / 2; z = 0 if k < n * .25 else 1 if k < n * .6 else 2
            for u in range(-round(r), round(r) + 1): b.setdefault((round(x) + u, round(y)), S[z])
        out_.update(T.dye.rimmed(b, S[3]))           # each with its own rim, the outer ones before the middle
    return out_
def trail(v, t):
    rows_ = TRAIL[t // 2 % 2]; rows_ = [r[::-1] for r in rows_] if t // 4 % 2 else rows_; n = 4 if v < 1.2 else 2 if v < 1.6 else 0; rows_ = rows_[:4] + rows_[4 + n:]; return {(x - 6, y - 5): c for y, r in enumerate(rows_) for x, c in enumerate(r) if c != '.'}
def skull(l, f, jaw, nod, vx, t, lit=True, bare=False):     # bare: the bone alone, no ink, blades or fire: what falls to ash (T 578)
    l = l if lit else 1
    if f == 'right':
        got = []; b = T.Bite(stage_(), type('Flag', (), dict(level=l)), 0, 0, 0, lit); stage_().acts.pop(); b.t, b.jaw, b.nod, b.vx = t, jaw, nod, vx
        if bare: return b.px()
        b.draw(type('Sheet', (), dict(flat=lambda *a: None, put=lambda c, *a, **k: got.append(c.px)))); return got[0]
    top, under = (FRONT if f == 'down' else BACK_)[l - 1]; h, w, j, low = len(top), len(top[0]) // 2, round(jaw) if f == 'down' else min(1, round(jaw)), int(nod >= 2); q = {}; put = lambda rows_, x0, y0: q.update({(x0 + x, y0 + y): c for y, r in enumerate(rows_) for x, c in enumerate(r) if c != '.'})
    open_ = max(j, low); q.update({(x, y - 2): 'k' if f == 'down' else 'b' if abs(x) > w - 4 else 'n' for y in range(low, open_) for x in range(2 - w, w - 1)}); put(under, -w, open_ - 2); put(top, -w, low - h - 2)
    if lit:
        dy, cloth = CLOTH[l - 1]; cloth = cloth.split(); y0 = low - h - 2 + dy; put(cloth, -(len(cloth[0]) // 2), y0)
        if f == 'up': k = KNOT[l - 1].split(); k = k if t // 3 % 2 else k[:-1] + [k[-1][1:] + '.']; put(k, -(len(k[0]) // 2), y0 + len(cloth) - 1)
        elif l > 1: [q.__setitem__((a, b + low), T.SK().eyeglow[l - 2][t // 3 % 2 == 0 if l == 2 else (t + a) % 4 == 0]) for a, b in GLOW[l - 1]]
    else: q = {k: {'W': 'b', 'y': 'n', 'b': 'n'}.get(v, v) for k, v in q.items()}
    if bare: return q
    q = ink(q)
    if lit and l == 2:                               # its two blades lie behind it: before it when it flies from us
        b = {}; s = T.SK().steel[1]
        for g in (-1, 1):
            for i in range(-9, 11): b[g * i, round(-6 - i * .72) + low] = 'W' if i > -4 else s[3]; b[g * i, round(-5 - i * .72) + low] = s[1] if i > -4 else 'o'
        q = {**ink(b), **q} if f == 'down' else {**q, **ink(b)}
    if lit and l == 3: v = min(2.2, abs(vx) * .45) + .15; q = {**q, **trail(v, t)} if f == 'up' and vx else {**flames_(v, t), **q}
    return q
# (strip frame, jaw, nod, way) as bitten and nibble set them: out of the cloth, on its way, its teeth in the foe
SKULL = dict(out=[(1, 0, 0, 0), (2, .4, 0, 2.048), (3, .8, 0, 2.62144), (4, 1.2, 1, 3.35544), (5, 1.6, 1, 4.29497), (6, 2, 1, 5.4), (7, 2.4, 1, 5.4), (8, 2.8, 2, 5.4)], fly=[(t, 3, 2, 5.4) for t in range(9, 17)], bite=[(17 + i, 0 if i % 4 < 2 else 2, 2 if i % 4 < 2 else 1, 0) for i in range(8)])
DARK = SKULL['out'][:6] + [(7, 0, 2, 5.4)]
BARE = [SKULL['bite'][0], SKULL['bite'][2], SKULL['fly'][0]]      # its teeth shut, open, on its way; the dark one's last
def skulls(l):
    out_ = {('skull_' + n, f): [skull(l, f, j, nod, vx, t) for t, j, nod, vx in fr] for n, fr in SKULL.items() for f in FACINGS}
    out_.update({('skull_bare', f): [skull(l, f, j, nod, vx, t, True, True) for t, j, nod, vx in BARE] + [skull(1, f, j, nod, vx, t, False, True) for t, j, nod, vx in DARK[-1:] if l == 1] for f in FACINGS})
    if l == 1: out_.update({('skull_dark', f): [skull(1, f, j, nod, vx, t, False) for t, j, nod, vx in DARK] for f in FACINGS})
    return out_
def rows_of(l):                                      # [(move, facing, [(px, ticks, hand, off, angle, hit)])]
    out_ = [(n, 'right', [(m.px, m.ticks, m.near, m.far, m.ang, m.hit) for m in r]) for n, r in men(l).items()]
    return out_ + [(n, f, [(px, 2, None, None, None, 'bite' if n == 'skull_bite' and i == 0 else '') for i, px in enumerate(r)]) for (n, f), r in skulls(l).items()]
def heads(l):                                        # where the 7 x 7 face lies in the cell, its left and top: for his eyes and the axe man's fire
    return {(n, i): f'{-1 + round(p.head[0] + 12 * p.lean) + X0},{-16 + round(p.sink) + round(p.head[1]) + BREATH[p.i % 8] + Y0}' for n, r in men(l).items() for i, m in enumerate(r) for p in [m.args['p']]}
def export(l):
    rows_ = rows_of(l); face = heads(l); os.makedirs(OUT, exist_ok=True); im = Image.new('RGBA', (max(len(r) for *_, r in rows_) * CELL, len(rows_) * CELL)); p = im.load(); marks, seen_, tiles, bad = [], set(), 0, []
    say = lambda h: f'{h[0] + X0},{h[1] + Y0}' if h else '-'; num = lambda v: '-' if v is None else str(round(v))
    for r, (n, f, fr) in enumerate(rows_):
        for i, (px, ticks, a, b, ang, hit) in enumerate(fr):
            for (x, y), c in px.items():
                if not (0 <= x + X0 < CELL and 0 <= y + Y0 < CELL): bad.append(f'{n} {f} {i}: px at {x},{y} past the cell'); break
                p[i * CELL + x + X0, r * CELL + y + Y0] = RGB[c] + (255,)
            if frozenset(px.items()) not in seen_: seen_.add(frozenset(px.items())); tiles += boxed(px)
            marks.append(f'{n} {f} {i} ticks {ticks} hand {say(a)} {num(ang)} off {say(b)} -' + (f' head {face[n, i]}' if (n, i) in face else '') + (f' hit {hit}' if hit else ''))
    im.save(f'{OUT}/crew_{l}.png'); open(f'{OUT}/crew_{l}.txt', 'w').write('\n'.join(marks) + '\n')
    m = {frozenset(q[0].items()) for n, _, r in rows_ if n[:5] != 'skull' for q in r}; print(f'level {l}: {len(rows_)} rows {len(marks)} frames, {len(m)} bodies of men, {len(seen_) - len(m)} skulls, {tiles} tiles;', bad[:9] or 'all inside their cells')
def look(l, k=3, wide=12):                          # a man's moves in a line, his weapon in hand; the skull from the side, the front, behind, 7 px over the grass
    W_, H_ = 58, 66; lines, S = [], skulls(l)
    for n in range(l): r = [armed(n, l, m) for name, fr in men(l).items() if name.startswith(KINDS[n]) for m in fr]; lines += [[(q, 0) for q in r[i:i + wide]] for i in range(0, len(r), wide)]
    for f in FACINGS[::-1]: lines.append([(S['skull_' + n, f][i], 7) for n, at_ in (('out', (0, 2, 4, 6)), ('fly', (0, 2, 4, 6)), ('bite', (0, 2, 4, 6))) for i in at_])
    if l == 1: lines.append([(S['skull_dark', f][i], 5) for f in FACINGS[::-1] for i in (0, 2, 4, 6)])
    im = grass_(W_ * wide, H_ * len(lines))
    for r, line_ in enumerate(lines):
        for i, (q, up) in enumerate(line_):
            x, y = i * W_ + 24, r * H_ + 54
            if up: paint(im, Cell({(a, 0): 'g' for a in range(-5, 6)}, True), x, y); paint(im, Cell(q, True), x, y - up, False)
            else: paint(im, Cell(q, True), x, y)
    im.save(f'{DIR}/look_{l}_1x.png'); im.resize((im.width * k, im.height * k), 0).save(f'{DIR}/look_{l}.png'); print('look', l, im.size, f'{k}x')
if __name__ == '__main__':
    a = sys.argv[1:]
    if a and a[0] == 'look': look(int(a[1]))
    else: [export(int(l)) for l in a or (1, 2, 3)]
