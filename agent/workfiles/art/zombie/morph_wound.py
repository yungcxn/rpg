# morph_wound.py: change a of the page zombie-morph, the Old Wound: the sword was in him all along. the point comes out of his chest from inside and nobody stands
# behind him; he hangs on it, goes limp, stands dead; his head comes up. back: he takes the hilt over his shoulder, draws it out and lives; it rusts away in the turf
from morph_kit import *
import sword as S
AT = (-2, -7.6); DIR = (math.cos(math.radians(S.AXIS)), math.sin(math.radians(S.AXIS)))
DRY = ('w', 'k', 'p')                                # what comes out of him is old: wine and ink, never red
def steel(level, out, seat):                         # (behind him, before him): the sword on its picked line, out px ahead of the wound, its guard seat px behind it
    L = seat + max(out, 0) + .01; at = AT[0] - DIR[0] * seat, AT[1] - DIR[1] * seat
    if out + seat < 2: return {}, {}
    rear = moved(S.sword(level, S.AXIS, L, u1=seat - 1), *at) if seat > 0 else {}
    fore = moved(S.sword(level, S.AXIS, L, u0=seat + 2.5, hilt=False), *at) if out > 3 else {}
    return rear, fore
def drops(c, x, y, up, n, way=0, power=1.6, life=20): c.burst('wwkp', x, y, up, n, power, way, 70, lift=1.0, streak=3, life=life, rest=26, glow=True)
LIMP = P(sink=0, lean=.12, head=(1, 2), tilt=26, near=(1, -1), far=(3, -2), feet=((-1, 0), (2, 1)), sword=(0, 0, 0))
KNEEL = P(sink=4, lean=.3, head=(1, 2), tilt=30, near=(3, 0), far=(4, -1), feet=((-5, 0), (4, 0)))
def grown(me, p, k):                                 # his thorn comes out of the same wound: k 0..1 of it there
    if me.level == 1: return me.zom(p)
    bare = copy.copy(p); bare.hide = (*p.hide, 'bush'); a, b = me.zom(bare), me.zom(p); new = {q: v for q, v in b.items() if q not in a}
    if not new: return b
    d = {q: math.dist(q, (-3, -9)) + 2 * noise2(*q, 5) for q in new}; top = max(d.values()) + 1; return {**{q: (b if k >= 1 else a)[q] for q in a if q in b}, **{q: a[q] for q in a if q not in b}, **{q: v for q, v in new.items() if d[q] < top * k}}
def into(c, me):
    lv = me.level; far_ = (15, 19, 23)[lv - 1]; seat = S.SEAT[lv]; m = man()
    heard(c, 'wrong')
    for i in range(3): me.pic = man('hurt') if i % 2 == 0 else m; yield                      # something is wrong
    me.pic = moved(man('hurt'), -1, 0); yield
    arch = bend(Cell(man('hurt')), -.22).px; heard(c, 'through!'); c.stop = 2; c.jolt = 3; x, y = me.x + 8, me.y      # the point is out before he knows
    drops(c, x, y + 1, 7, 7 + 2 * lv, 10, 2.6); c.burst('uuww', x - 4, y + 1, 8, 5, 1.8, 0, 80, lift=1.2, shape='flake', rest=20, glow=False)
    def show(body, out, seat_, up=0): rear, fore = (moved(q, 0, -up) for q in steel(lv, out, seat_)); me.pic = {**rear, **body, **fore}      # up: a living man stands straighter round it
    for i, k in enumerate((.8, 1.1, 1.05, 1)): me.lift = (0, 1, 2, 3)[i]; show(arch, far_ * k, 0, 3); yield
    for i in range(4):                               # it goes on: he is lifted off his feet by it, and the hilt breaks out behind
        k = EASE['out']((i + 1) / 4); me.lift = 3 + 3 * k; show(moved(arch, 0, 0), far_, seat * (.3 + .7 * k) + 1, 3)
        if i == 1: heard(c, 'hilt'); c.burst('uuww', me.x - 7, me.y + 1, 14, 7, 1.9, 180, 90, lift=1.3, shape='flake', rest=20, glow=False); c.jolt = 2
        yield
    z0 = me.zom(LIMP); bare = P(**{**vars_(LIMP), 'hide': ('bush', 'sword', 'tip')}); z = me.zom(bare)
    heard(c, 'drain')
    for i in range(9):                               # what was warm in him goes out at the wound
        k = EASE['both']((i + 1) / 9); a = bend(Cell(man('hurt')), -.22 + .3 * k).px; me.lift = 6 - .6 * math.sin(i * .7); show(blend(a, z, k, [(1, -8)], edge='W' if i < 6 else None), far_ - (far_ - S.NOSE[lv]) * k * .55, seat, 3 * (1 - k))
        if i % 3 == 1: c.bit(me.x + 9, me.y + 1, 9, 0, 0, 0, .3, 30, 'wwk', rest=30, shape='dot')
        yield
    for i in range(3): me.lift = (4, 1.5, 0)[i]; me.pic = None; me.calm = False; me.p = P(**{**vars_(LIMP), 'hide': ('bush',)}); show(z, S.NOSE[lv] + 4 - i, seat); yield
    heard(c, 'knees'); c.thud(me.x, me.y, .45); me.fetters(); me.pic = None; me.calm = False
    down = LIMP.mix(KNEEL, .75); down.i = 0
    for i in range(3): me.p = LIMP.mix(down, (i + 1) / 3); me.pic = grown(me, me.p, 0); yield
    for i in range(10): me.pic = grown(me, down, 0); i == 5 and (heard(c, 'drip'), c.bit(me.x + 6, me.y + 1, 6, 0, 0, 0, .3, 20, 'wwk', rest=30, shape='dot')); yield      # a beat of nothing
    up = P(**{**vars_(down), 'head': (0, 0), 'tilt': -10})
    heard(c, 'head')
    for i in range(2): me.pic = grown(me, down.mix(up, (i + 1) / 2), .1 * i); yield                   # his head comes up, too fast
    for i in range(4): me.pic = grown(me, up, .2 + .27 * i); yield
    lv > 1 and c.burst('WWey', me.x - 4, me.y, 20, 3 * lv, 1.1, lift=.8, g=.03, shape='flake', sway=.4, rest=22, life=40)
    heard(c, 'rise')
    for i in range(7): me.p = up.mix(me.rest, EASE['both']((i + 1) / 7)); me.pic = me.zom(me.p); yield
def vars_(p): return {n: getattr(p, n) for n in ('sink', 'lean', 'head', 'tilt', 'near', 'far', 'elbow', 'feet', 'fall', 'sword', 'hide', 'off', 'i', 'walk', 'pitch')}
def rusted(c, me, n=16):                             # his chains let go of him, lie there, and are rust
    L = [(sets.KIND[q], ch) for q, ch in me.chains.items()]; me.chains.clear()
    def d(k, sc):
        for kind, ch in L:
            for y, g in C.draw(ch, kind):
                x = round(ch.p[0][0]); px = {(a - x, b - round(y)): 'u' if v in 'Wy' and noise2(a, b, 2) < k / 7 else 'w' if v in 'bn' and noise2(a, b, 2) < k / 7 else v for (a, b), v in g.items() if noise2(a, b, 6) >= (k - 4) / (n - 5)}
                px and sc.put(Cell(ink(px) if k < 6 else px, True), x, round(y), shadow=False, z=-.5)
    fx(c, n, d)
def back(c, me):
    lv = me.level; me.calm = False; grip = P(sink=1, lean=.16, head=(1, 1), tilt=12, near=(-10, -11), far=(3, -5), feet=((-4, 0), (4, 0)), elbow=-1); G = S.LEN[lv]; ax = S.AXIS; seat = S.SEAT[lv]
    pull = P(sink=2, lean=-.12, head=(-1, 0), tilt=-10, near=(-10, -13), far=(5, -6), feet=((-5, 0), (5, 0)), elbow=-1); hide = ('sword', 'tip')
    heard(c, 'grip')
    for i in range(5): me.p = me.rest.mix(grip, EASE['out']((i + 1) / 5)); me.pic = grown(me, me.p, 1 - .2 * i); yield
    for i in range(3): me.tremble = 1; me.pic = grown(me, grip, 0); yield                         # it does not want to
    me.tremble = 0; P_ = P(**{**vars_(pull), 'hide': (*hide, 'bush')}); way = []
    m = man('hurt')
    heard(c, 'draw!')
    for i in range(5):                               # out it comes, back along its line
        k = EASE['out']((i + 1) / 5); body = blend(me.zom(P_), m, max(0, k * 1.2 - .3), [(1, -7)], edge='W'); s = seat + (G - seat) * k; at = AT[0] - DIR[0] * s, AT[1] - DIR[1] * s
        me.pic = {**moved(S.sword(lv, ax, G, u1=s - 1), *at), **body}; i == 1 and drops(c, me.x + 5, me.y + 1, 8, 5 + lv, 0, 1.8); i == 0 and rusted(c, me); yield
    c.jolt = 2; c.burst('steel', me.x - 8, me.y, 14, 6, 1.6, lift=1.2, life=12); arc = [(-9, -17, -60), (-3, -24, -95), (7, -23, -20), (13, -14, 50), (13, -9, 78)]; AIR = [None]
    c.each.append(lambda sc, t: AIR[0] and sc.put(Cell(crescent(*AIR[0], lv), True), me.x, me.y + 1, shadow=False, z=-.4))
    heard(c, 'over')
    for i, (x, y, a) in enumerate(arc):              # over his head and into the grass before him
        AIR[0] = [None, None, (-95, -30, G), (-70, 45, G), (-10, 72, G)][i]; me.pic = {**bend(Cell(man('lift' if i < 3 else 'roll', 0 if i < 3 else 5)), .05 * i).px, **moved(S.sword(lv, a, G), x, y)}; yield
    heard(c, 'turf'); c.thud(me.x + 14, me.y, .7); c.stop = 1; AIR[0] = None; base = (14, -G * .62); st = moved(S.sword(lv, 87, G, u1=G * .6), *base); st = {q: v for q, v in st.items() if q[1] <= 1}; seed = 4
    def stand(k, sc):                                # it stands there, and is rust, and is gone
        e = max(0, (k - 7) / 11); px = {q: ('u' if v in 'Wyb' else 'w' if v == 'n' else v) if noise2(*q, 9) < k / 8 else v for q, v in st.items() if noise2(*q, seed) >= e}
        px and sc.put(Cell(px, True), me.x, me.y + 2, shadow=False); 6 < k < 17 and c.rise_('uuw', me.x + 14, me.y + 2, 2 + (17 - k), 2, 2, -.1, 16, glow=False)
    fx(c, 19, stand)
    for i in range(12): i == 2 and heard(c, 'lives'); i == 6 and heard(c, 'rust'); me.pic = moved(man('roll', 5), 0, (0, 0, -1, -1, 0, 0, -1, -1, 0, 0, 0, 0)[i]) if i < 8 else man('lift', 0) if i < 10 else man(); yield     # on his knee, and breathes
def crescent(a0, a1, G, lv):                          # where the blade went, from above him to the grass: wide and pale at its head, torn at its tail
    px = {}; cx, cy = 7, -15; R = G + 5
    for x in range(-R - 2, R + 3):
        for y in range(-R - 2, R + 3):
            r, a = math.hypot(x, y), math.degrees(math.atan2(y, x)); k = (a - a0) / (a1 - a0)
            if not 0 <= k <= 1: continue
            w = (3 + 2.4 * lv) * k ** .7; e = R - r + 2.5 * (1 - k) * noise2(int(a // 6), 3)
            if 0 <= e <= w and not (k < .45 and soft(x, y, 8) > k * 2 + .1): px[x + cx, y + cy] = 'W' if e < w * .45 and k > .35 else 'y' if e < w * .8 else 'b'
    return ink({q: v for q, v in px.items() if q[1] < 1})
SCENES = dict(wound=lambda level: morph(level, into, back)); LEVELS = {}
