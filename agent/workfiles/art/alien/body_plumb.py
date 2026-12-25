# body_plumb.py: three ideas for Plumb's levels 2 and 3, over the picked greyc: greyd (He Comes Apart), greye (His Down Is Elsewhere: his cape falls to the stone, at 3 it stands over him),
# greyf (The Dark Moon: 2 half his skull is dark, 3 all of it, cracked, one tilted belt of rubble round it). what is new is drawn in DRAWN. the splinters stay px for px, rings of grit turn round
# each; as he turns they pass behind him. level 1 is his as it was
import copy, math
import alien, scene, body, body_levels as bl
from scene import lerp, Cell, ink, soft
from body_levels import Ring, SEAT, GROUP, look, NOW
KINDS = ('greyd', 'greye', 'greyf'); bl.SPLINTERED.update(KINDS)
for k in KINDS:
    bl.BASE[k] = 'grey'; scene.GAIT[k], scene.LEAP[k] = scene.GAIT['grey'], scene.LEAP['grey']; bl.OWN[k, 3] = dict(tip='w')
    for l in (1, 2, 3): alien.TONES[k, l] = alien.TONES['grey', l]
sind, cosd = lambda a: math.sin(math.radians(a)), lambda a: math.cos(math.radians(a))
# ---- drawn px by px: '<level>_<side> <part> x y z on move', then its rows. 8 9: light in a break, E: an eye that glows
DRAWN = """
f3_right head 24 10 3 body still
.....yynnn.....
...yybnniinn...
..ybbnnnninnn..
.ybbnnnnn8nnnn.
.ybnnnnn88nnnn.
ybnnnnnn8nEEnnn
ybnnnnnn9nnEEEn
ybnnnii9nnnnEEn
ybkknniin9nnnnn
ybkbnnnnn9nnnnn
.bbnnnnnninnnk.
.bbnnnnnnnnnnk.
..bbnkknnnnnk..
...bbnnnnnkk...
.....bnnnn.....
f3_right m-neck 29 24 1 body still
.nnn
ynnn
ynnn
ynnn
f3_right feelers 17 27 0 body lag
..........pp
........pppp
......pppppp
.....ppppwpp
...ppppwwppp
..pppwwpppww
.pppw.pppww.
ppw..pppw...
pw..pppw....
....ppw.....
...ppw......
...pw.......
...w........
f3_down head 25 10 3 body still
.....yybn.....
...yybnniin...
..ybbnnn8nnn..
.ybnnknnn8nnn.
.ybnnnknn88nn.
ybnEEnnnnnEEnn
ybnEEEnnnEEEnn
ybnnEEnnnEEnnn
ybnnnnnnnnnnnn
ybbnnnnnnn9nnk
.bbnnnnnni9nk.
.bknnnnnnninn.
..bnnkknnnnk..
...bbnnnnkk...
.....nnnn.....
f3_down m-neck 30 24 1 body still
ynnn
ynnn
ynnn
f3_down feelers 20 28 0 body lag
......ppp......ppp......
....ppppp......ppppp....
...ppppw........wpppp...
..pppww..........wwppp..
..ppw..............wpp..
.ppw................wpp.
.pw..................wp.
.w....................w.
f2_right head 25 16 3 body still
....yyybn....
..yWWWyynnn..
.yWWWyyybnnn.
.WWWWWyynnnn.
yWWWWyyybnnnn
yWWWyyyynnnnn
yWWyyyybnEEnn
yWyyyyyynnEEE
yyyyyyybnnnEn
.yyyyyyynnnn.
.nyyyyybnnnn.
..nyyyynnnn..
....nynnn....
f2_down head 26 16 3 body still
....Wybn....
..yWWyynnn..
.yWWWybnnnn.
.WWWWyynnnn.
yWWWWybnnnnn
yWkyyyynnEnn
yWkkyybnEEnn
yykkkynEEEnn
yyykkynEEnnn
.yyyyyynnnn.
.nyyyybnnnn.
..nyyynnnn..
....nynn....
e3_right g-legs 28 33 1 body still
ynnnknnn.
yynnknnn.
.ynnknnn.
.yynknnn.
..ynnknn.
..ynnknn.
..yynknn.
...ynknn.
...ynnkn.
...yynn..
....ynn..
....yn...
....n....
e3_down g-legs 27 33 1 body still
yynnnknnnn
yynnnknnnn
.yynnknnn.
.yynnknnn.
.yynnknnn.
..ynnknn..
..yynknn..
..yynknn..
...ynkn...
...ynkn...
...yn.n...
....n.n...
e3_right cape 10 5 0 body still
...............p......
..............pp......
..............ppw.....
.............pppw..p..
........p....pppw.pp..
.......pp...ppppwppw..
.......ppw.pppppwppw..
...p..pppw.ppppwwppw..
...pp.pppwppppppwppw..
...pppppppppppppwpww..
...wppppppp.ppppwpw...
....ppppwpp..pppwpw...
....wpppwwppppppwpw...
.....ppppwwpppppwww...
.....wppppwwppppww....
......ppppppwpppww....
......wppppppwppw.....
.......ppppppwppw.....
.......wpppppwpww.....
........ppppppwpw.....
........wpppppwppw....
.........wppppwppw....
..........wppppwppw...
...........wwppppppp..
.............wwppppp..
...............wwpppp.
................wwppp.
e3_down cape 19 5 0 body still
................p.........
...............pp.........
...............ppw........
......p.......pppw...p....
.....pp.......pppw..pp....
.....ppw.....ppppw..ppw...
..p..ppp.p..pppppwp.ppw...
..pp.ppppp.ppppppwppppw...
..pppppppppppppppwwpppw...
..wpppppwpppppppppwppww...
...ppppppwppppp.ppwppw....
...wpppppwwpppp..pwppw....
....pppppppwppppppwppw....
....wppppppwwpppppwpw.....
.....pppppppwpppppwpw.....
.....wpppppppwppppwpw.....
......pppppppwppppww......
......wppppppwppppww......
......wppppppppppppw......
.......ppppppppppppw......
.......pppppppppppww......
.......ppppppppppppw......
......ppppppppppppppw.....
.....wpppppppppppppppw....
.....pppppppppppppppppw...
....wppppwwwwwwwwwwppppw..
....wppw............wppw..
e2_down cape 17 19 0 body still
...p......................p...
...pp....p...........p...pp...
p..ppw..pp...........pp..ppw..
pp.pppw.ppw.........ppw.pppw.p
pppppppwppp.........pppwpppwpp
.pppppppwppp.......pppwppppppw
.wppppppwpppp.....ppppwpppppw.
..wppppppwpppppppppppwppppppw.
...wpppppwpppppppppppwpppppw..
....wpppppwpppppppppwpppppw...
.....wwppppppppppppppppppww...
.......wwwppppppppppppwww.....
..........wwwwwwwwwww.........
d3_down g-legs 27 33 1 body still
...n..n...
.8nn.8n8..
yynnnknnnn
yynn.nnnnn
yynn..nnnn
.ynn..nnnn
.ynn...nnn
.ynn...nnn
.ynn...nnn
.ynn...nn.
..yn..nnn.
..nn..nnn.
..nn..nn..
..nn..nn..
d3_right body 27 27 2 - float
...ynnn..
.yynnnnn.
yynnnnn11
ynnnnn111
ynnnnn11n
ynnnnnnnn
.ynnnnnn.
.y8nnn8n.
...8n8...
d3_right g-legs 28 33 1 body still
....n....
y..nn.8n.
yn8nkn8nn
yynnknnnn
.ynnknnnn
..ynn.nnn
..ynn.nnn
..ynn.nn.
.yyn.nnn.
.ynn.nnn.
ynn..nn..
nn...nn..
"""
def read():
    out, cur = {}, None
    for l in DRAWN.split('\n'):
        w = l.split()
        if len(w) == 7: at, n, x, y, z, on, mv = w; cur = out.setdefault(at, {})[n] = dict(x=int(x), y=int(y), z=int(z), on=None if on == '-' else on, move=mv, cover=0, rows=[])
        elif w: cur['rows'].append(l)
    return out
D = read(); alien.ROLE.update({'m-neck': 'trunk', 'cape': 'hang'})
def behind(h, eyes=True):                            # his head from behind: no eyes, the crack on the other side, the light still from the left
    R = [r[::-1].translate(str.maketrans('EybW', 'nnnn') if eyes else str.maketrans('kEb', 'yny')) for r in h['rows']]; R = [r if len(r.strip('.')) < 3 else r[:len(r) - len(r.lstrip('.'))] + 'yb' + r.lstrip('.')[2:] for r in R]; return {**h, 'rows': R, 'x': 63 - h['x'] - len(h['rows'][0]) + (h['x'] + len(h['rows'][0]) // 2 == 31)}
_got = body._picked
def got(kind, level, f):
    k = look(kind)
    if k not in KINDS: return _got(kind, level, f)
    P, B, L = _got('greyc', level, f)
    own = D.get(f'{k[-1]}{level}_{f}') or D.get(f'{k[-1]}{level}_down')
    if own:
        P = {n: p for n, p in P.items() if n not in ('chin', 'gapn')} if k == 'greyf' else dict(P); L = {**L, '8': 'iiieeiii', '9': 'ppiiiipp', 'E': 'n' * 8 if body.CTX['blink'] else 'WWWWWeeW'}
        for n, p in own.items():
            if n != 'cape': P[n] = behind(p, level > 2) if f == 'up' and n == 'head' else {**p, 'z': P[n]['z']} if n in P else p
    return P, B, L
def _plain(kind, level, f):                          # look() must not turn greyc into what is worn just now
    worn = dict(bl.WEAR); bl.WEAR.clear()
    try: return got_(kind, level, f)
    finally: bl.WEAR.update(worn)
got_ = _got; _got = _plain; body._picked = got
# ---- what is new in motion
SET = dict(arm='arm', armL='armL', armR='armR', hide='arms', head='head', chin='head', feelers='cape', body='trunk', gapn='trunk', legs='legs', shin='legs', shins='legs', hips='legs')
def group(n): return SET.get(n) or ('legs' if n.startswith('g-legs') else 'shard' if n.startswith('g-shard') else 'trunk')
HOME = {2: dict(right=dict(head=(1, -7), cape=(-2, -1), arm=(9, 1)), down=dict(head=(0, -7), armL=(-7, 2), armR=(7, 2))), 3: dict(right=dict(head=(2, -12), trunk=(0, -5), cape=(-4, -6), arm=(8, -4), legs=(-2, 1)), down=dict(head=(0, -12), trunk=(0, -6), cape=(0, -4), armL=(-6, -3), armR=(6, -3), legs=(0, 2)))}
PULL = dict(head=(.34, .5), trunk=(.5, .5), cape=(.2, .5), arm=(.26, .5), armL=(.26, .5), armR=(.22, .5), legs=(.16, .5))
class Grit(Ring):
    """the splinters as picked, and round each of them grit in rings, faster while he moves"""
    def start(s): super().start(); s.spin = 0.0; s.off = {}; s.faced = s.me.dir
    def move(s):
        turned = s.Q is not None and s.faced != s.me.dir; s.faced = s.me.dir; super().move(); me = s.me; s.calm_ = 9 if turned else max(0, getattr(s, 'calm_', 0) - 1); s.spin += 4 + min(8, s.fast * 2.5) + (8 if s.away or s.hurt < 14 else 0)
        if s.calm_: [q.update(way=[(q['x'], q['y'])]) for q in s.Q]      # as he turns they change places: no streak, it stood as a flat brown patch
        H = HOME[me.level]['right' if me.side_ == 'right' else 'down']
        for g, (k, c) in PULL.items():              # each piece of him comes after him by itself, the head first, the legs last
            hx, hy = H.get(g, (0, 0)); q = s.off.setdefault(g, [hx, hy, 0.0, 0.0]); loose = me.level > 2 or g[:3] == 'arm' or g == 'head'
            if not loose: q[:] = [0, 0, 0, 0]; continue
            if s.hurt == 0: j = list(PULL).index(g); q[2] += (-3.2, -1.4, -2.2, 2.6, 2.6, -2.6, -4)[j] * (1 if s.way * me.f > 0 else -1); q[3] += (-3, .6, -1, 1.6, 1.6, 2, 2.4)[j]
            hy += math.sin(me.c.t * .1 + len(g) * 1.7) * (.9 if me.level > 2 else .6); q[2] = (q[2] + (hx - q[0]) * k) * c - s.vx * (.5 - k) * .5; q[3] = (q[3] + (hy - q[1]) * k) * c + (s.up * (.5 - k) * .5); q[0] = max(hx - 9, min(hx + 7, q[0] + q[2])); q[1] = max(hy - 7, min(hy + 7, q[1] + q[3]))
    def rings(s, sc, front):
        me = s.me; t = me.c.t; L = me.level
        for j, q in enumerate(s.Q):
            if f'g-shard{GROUP[L, me.side_][j]}' in me.p.hide: continue
            _, _, _, n, w = SEAT[L, me.side_][j]; X, Y = math.floor(q['x']), math.floor(q['y']); a = q['a']; u, v = cosd(a), -sind(a)
            R = 4.6 + n * .16; px = {}; way = 1 if j % 2 else -1; b0 = s.spin * way + j * 80      # one arc across the needle, seen aslant, in the violet of his light: never the splinter's own colours
            for i in range(0, 200, 5):
                b = b0 - i * way; d = sind(b)
                if (d > 0) != front: continue
                r = R * cosd(b); e = R * .4 * d; x, y = u * e - v * r, v * e + u * r; px[round(x), round(y)] = ('e' if i < 40 else 'i' if i < 110 else 'p') if front else ('p' if i < 90 else 'w')
            if px: sc.put(Cell(px, True), X, me.y, lift=me.y - Y, shadow=False, z=me.z + (1.5 if front else -1.6))
        if t % (7, 4)[L - 2] == 0 and s.fast > .8 or t % 23 == 0: q = s.Q[t // 3 % len(s.Q)]; me.c.bit(q['x'], me.y, me.y - q['y'], -me.vx * .1, 0, 0, .05, 14, 'su' if t % 2 else 'uw', shape='dot', glow=False)
    def draw(s, sc):
        if s.me.hidden or s.Q is None: return
        if s.calm_:                                  # while they change sides they pass behind him, never over his face
            K = [(q['lap'], q['front']) for q in s.Q]; [q.update(lap=1, front=False) for q in s.Q]; super().draw(sc); [q.update(lap=a, front=b) for q, (a, b) in zip(s.Q, K)]; return
        s.rings(sc, False); super().draw(sc); s.rings(sc, True)
class Apart(Grit): pass
class Aloft(Grit): pass
class Moon(Grit):
    """the belt of rock keeps its own pace round his skull: slow at rest, faster as he moves, and a blow sets it racing"""
    def start(s): super().start(); s.turn, s.pace = 0.0, 1.6
    def move(s): super().move(); s.pace += ((1.6 + min(5, s.fast * 1.3) + (9 if s.hurt < 12 or s.away else 0)) - s.pace) * .15; s.turn += s.pace
bl.PICKS.update(greyd=Apart, greye=Aloft, greyf=Moon)
ROCK = {3: (('.uuu suuw .ww.', 'uuu uuw ww.'), ('.uu suw .ww', 'suu uww'), ('uu uw .w', '.uw uww'), ('uw', 'uu .w')), 2: (('suu .ww', 'uu. uww'), ('uu .w', 'uuw'), ('uw', '.u uw'), ('u', 'uw'))}      # rubble in the brown of the stone he holds, neither his skin nor the bone of the splinters: by how near they are to the eye, two each
RING_ = {(3, 1): (17, 4, 20), (2, 1): (13.5, 2.9, 20), (3, 0): (16.5, 4, -17), (2, 0): (13.5, 2.9, -17)}
def belt(level, side, turn, C, front, tilt=0):       # the near half or the far half of one belt of small rocks about C: half its length, half its depth, how it lies (high behind him, under the eyes before)
    R, r, a = RING_[level, side]; a += tilt; px = {}; N = 13 if level == 3 else 11
    for j in sorted(range(N), key=lambda j: sind(j * 360 / N + turn)):
        b = j * 360 / N + (0, 5, -4, 3, -6)[j % 5] + turn; d = sind(b); u, v = R * cosd(b), r * d
        if (d > 0) != front: continue
        x, y = C[0] + u * cosd(a) - v * sind(a), C[1] + .5 + u * sind(a) + v * cosd(a); q = ROCK[level][0 if d > .75 else 1 if d > .3 else 2 if d > -.3 else 3][j % 2].split(); w, h = max(map(len, q)), len(q)
        px.update(ink({(round(x - (w - 1) / 2) + i, round(y - (h - 1) / 2) + n): c if d > -.3 else 'w' for n, row in enumerate(q) for i, c in enumerate(row) if c != '.'}))
    return px
def skull(kind, level, f, p):                        # where the middle of his skull is, in his own frame
    P, B, _ = body._picked(kind, level, f); h = P['head']; w, n = len(h['rows'][0]), len(h['rows']); dx, dy = alien.shifted(P, B, 'head', p.i % 8); x, y = h['x'] - alien.CX + (w - 1) / 2 + dx + p.head[0], h['y'] - alien.FEET + (n - 1) / 2 + dy + round(p.sink) + p.head[1]
    if p.tilt: u, v = x - 1, y + 17; x, y = 1 + u * cosd(p.tilt) - v * sind(p.tilt), -17 + u * sind(p.tilt) + v * cosd(p.tilt)
    return (x - (y + 7) * p.lean if f == 'right' else x), y
def standing(kind, level, f, p, to, t, drag):        # greye: the cape as it stands over him, bent toward the stone, waves going up it
    q = D[f'e{level}_right' if f == 'right' else f'e{level}_down']['cape']; px = alien.piece(q, {}, p.i); at = (-4, -16) if f == 'right' else (0, -16)
    if f != 'right': turn = max(-10, min(10, to[0] * .3))
    else: turn = max(-16, min(24, math.degrees(math.atan2(to[0], max(8, -to[1]))) * .35))
    return ink(alien.warp(px, at, turn - drag, 1 + min(.06, abs(drag) * .004), 1.1, t * .16))
def strands(level, f, t, to, drag, lean):            # greye: his cape. each strand leaves his shoulder as cloth does, then falls toward the stone
    px = {}; N = 5 if level == 2 else 7; side = f == 'right'; gx, gy = to; d = math.hypot(gx, gy) or 1; GX, GY = gx / d, gy / d
    for j in range(N) if side else [*range(N), *range(-N, 0)]:
        m = 1 if side or j >= 0 else -1; i = j if j >= 0 else -1 - j; z = i / (N - 1); L = (21, 24)[level - 2] * (1 - .36 * abs(z - .4)); r = (-5 + 1.5 * z, -15 - 2 * z) if side else (-m * (3 + 2.6 * z), -16 + 1.5 * z); a = (-1.0, .75 - .9 * z) if side else (-m * (.7 + .5 * z), .7 - .5 * z)
        w = [r]; x, y = r; vx, vy = a; sp = (z - .45) * .75 * (1 if side else -m); gx, gy = GX * math.cos(sp) - GY * math.sin(sp), GX * math.sin(sp) + GY * math.cos(sp)      # they fan out on their way, or the ends close to one round lump
        for s in range(6):
            k = (s + 1) / 6; g = k ** 1.2 * (1.5 if level == 2 else 1.7); vx, vy = vx + gx * g * .55, vy + gy * g * .55; q = math.hypot(vx, vy) or 1; vx, vy = vx / q, vy / q; sw = math.sin(t * .13 - s * .9 + i * 1.4) * (.35 + .5 * k); x += vx * L / 6 - vy * sw + drag * .16 * k - lean * 1.4 * k; y += vy * L / 6 + vx * sw; w.append((x, y))
        px.update(alien.tentacle(w, 3.6 if level == 2 else 4, .5, 'ppw' if (i + (m < 0)) % 2 else 'pww', 'w', edge=False))
    return ink(px)
def cut(px, a, b, t):                                # an arm that is held out: its middle is gone, light stands in it
    d = math.dist(a, b) or 1; u, v = (b[0] - a[0]) / d, (b[1] - a[1]) / d; out = {}
    for (x, y), c in px.items():
        k = ((x - a[0]) * u + (y - a[1]) * v) / d; s = abs((x - a[0]) * v - (y - a[1]) * u)
        if .28 < k < .64 and s < 6: continue
        out[x, y] = c
    for i in range(round(d * .36)): q = d * .28 + i + .5; out.setdefault((round(a[0] + u * q), round(a[1] + v * q + math.sin(i * 1.7 + t * .5) * .8)), 'eei'[(i + t // 2) % 3])
    return out
def light(A, B, t, all_, w=2):                       # what holds two pieces of him: a flicker of violet in the gap
    out = {}; d = max(1, math.dist(A, B))
    for i in range(round(d * 2) + 1):
        k = i / (d * 2); x, y = lerp(A[0], B[0], k), lerp(A[1], B[1], k)
        for j in range(-w, w + 1):
            if soft(x * 1.3 + j * 2 + t * .37, y * 1.9 - t * .23, 6) < .34 + .13 * abs(j): continue
            q = round(x + j + math.sin(y + t * .3) * .6), round(y)
            if q not in all_: out[q] = 'e' if abs(j) < 1 else 'i' if abs(j) < 2 else 'p'
    return out
_cell = alien.cell
def cell(kind, level, f, p, held=None, off=None, under=None, over=None):
    k = look(kind)
    if k not in KINDS or level == 1: return _cell(kind, level, f, p, held, off, under, over)
    me = NOW[0]; nu = me and getattr(me, 'nu', None); t = me.c.t if me else p.i * 6; side = f == 'right'; names = list(body._picked(kind, level, f)[0])
    if k == 'greye':                                # the cape is his, the weight in it the stone's
        st = getattr(me, 'st', None); to = (0, -30); hide = p.hide
        if st and not st.hidden: to = ((st.x - me.x) * me.f + 4, -(st.up - me.lift - me.hover) + 16); far = math.hypot(*to); to = (to[0] * .2 - 7, to[1] - 26) if level == 2 and far < 30 else to
        if nu: nu.to = to = tuple(lerp(a, b, .2) for a, b in zip(getattr(nu, 'to', None) or (0, -30), (max(-26, min(26, to[0])), min(-24, to[1]))))
        q = copy.copy(p); q.hide = (*p.hide, 'feelers'); c = {}
        if 'feelers' not in p.hide: c = strands(level, f, t, to, (nu.vx * -3 if nu and side else 0), p.lean) if level == 2 and side else standing(kind, level, f, p, to, t, max(-4, min(11, nu.vx * 4)) if nu and side else 0)
        c = {(x + round(-(y + 7) * p.lean * .6) if side else x, y + round(p.sink)): v for (x, y), v in c.items()}
        return _cell(kind, level, f, q, held, off, {**(under or {}), **c} if f != 'up' else under, over if f != 'up' else {**c, **(over or {})})
    if k == 'greyf':
        q = copy.copy(p); q.hide = (*p.hide, 'm-neck') if 'head' in p.hide else p.hide; C = skull(kind, level, f, p); turn = nu.turn if nu else t * 1.6; far, near = ({}, {}) if 'head' in p.hide else (belt(level, side, turn, C, w, p.tilt) for w in (False, True))
        return _cell(kind, level, f, q, held, off, {**(under or {}), **far}, {**near, **(over or {})})
    H = HOME[level]['right' if side else 'down']; O = lambda g: tuple(nu.off[g][:2]) if nu and g in nu.off else H.get(g, (0, 0)); T = {}
    for g in ('cape', 'legs', 'trunk', 'head', 'shard', 'arm'):
        mine = [n for n in names if (group(n) if group(n) not in ('arms', 'armL', 'armR') else 'arm') == g]; q = copy.copy(p); q.hide = tuple({*p.hide, *(n for n in names if n not in mine)}); hands = g == 'arm'
        if not hands: q.near = q.far = None
        px = _cell(kind, level, f, q, held if hands else None, off if hands else None).px
        if g != 'legs': q.feet = None
        if hands:
            if p.near or p.far:
                for w, h in ((0, p.near), (1, p.far)):
                    if h: limb, at = alien.arm(kind, level, f, h, w, p); a0 = {'right': ((0, -14), (4, -14))}.get(f, ((-6, -14), (6, -14)))[w]; px = cut(px, (a0[0] - p.lean * 8 * -1, a0[1] + p.sink), at, t)
                x, y = (O('trunk') if level > 2 else (0, 0)); T[g] = {(a + round(x), b + round(y * .5)): c for (a, b), c in px.items()}
            elif side: x, y = O('arm'); T[g] = {(a + round(x), b + round(y)): c for (a, b), c in px.items()}
            else: l, r = O('armL'), O('armR'); T[g] = {(a + round((l if a < 0 else r)[0]), b + round((l if a < 0 else r)[1])): c for (a, b), c in px.items()}
            continue
        x, y = (0, 0) if g == 'shard' else O(g); T[g] = {(a + round(x), b + round(y)): c for (a, b), c in px.items()}
    all_ = {}; [all_.update(T[g]) for g in (('cape', 'legs', 'trunk', 'head', 'shard', 'arm') if f != 'up' else ('arm', 'legs', 'trunk', 'cape', 'head', 'shard'))]; glow = {}
    mid = lambda g, top: (lambda L: (sum(x for x, _ in L) / len(L), L[0][1]))([(x, y) for x, y in T[g] if y == (min if top else max)(b for _, b in T[g])]) if T.get(g) else None
    if True:
        for a, b, w in (('head', 'trunk', 3 if level == 2 else 2), ('trunk', 'legs', 2))[:level - 1]:
            A, B = mid(a, False), mid(b, True)
            if A and B: glow.update(light((A[0], A[1] - 2), (B[0], B[1] + 2), t, all_, w))
    if not p.near and T.get('arm') and T.get('trunk'):
        for s_ in ((1,) if side else (-1, 1)):
            L = [(x, y) for x, y in T['arm'] if side or (x < 0) == (s_ < 0)]; M = [(x, y) for x, y in T['trunk']]
            if L and M: y = sum(b for _, b in L) / len(L); B = ((min if s_ > 0 else max)(a for a, _ in L), y - 1); A = ((max if s_ > 0 else min)(a for a, b in M if abs(b - y) < 4) if any(abs(b - y) < 4 for _, b in M) else 0, y - 1); glow.update(light(A, B, t, all_, 1))
    out = {**(under or {}), **glow, **all_, **(over or {})}; return Cell(out, True)
alien.cell = cell
_hand = scene.Alien.hand
def hand(s, which=0):                               # the thread is held where the hand has gone
    x, y = _hand(s, which); nu = getattr(s, 'nu', None)
    if look(s.kind) == 'greyd' and s.level > 1 and nu and not (s.p.near or s.p.far) and nu.off: g = 'arm' if s.side_ == 'right' else ('armL', 'armR')[which]; return x + nu.off[g][0], y + nu.off[g][1]
    return x, y
scene.Alien.hand = hand
