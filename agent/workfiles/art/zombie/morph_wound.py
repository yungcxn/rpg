# morph_wound.py: change a of the page zombie-morph, the Old Wound: the sword was in him all along. the point comes out of his chest from inside and nobody stands
# behind him; he hangs on it, goes limp, stands dead; his head comes up. back: he takes the hilt over his shoulder, draws it out and lives; it rusts away in the turf
from morph_kit import *
import sword as S
AHEAD = dict(right=(1, 0), down=(-math.sin(math.radians(24)), .95 * math.cos(math.radians(24))), up=(math.sin(math.radians(36)), -.95 * math.cos(math.radians(36))))      # a px ahead, on the screen: game/blade.py ASIDE, from behind the other way round, as his hilt leans over the left shoulder
BEHIND = dict(right=0, down=90, up=-90); AT = dict(right=(-2, -7.6), down=(0, -7.6), up=(0, -7.6))      # what flies on ahead flies there; where the sword goes through him
def seen(f, x, y): a, b = AHEAD[f]; return x * a, y + x * b                                  # a place told from the side: x ahead, y down
def view(f, deg): x, y = seen(f, math.cos(math.radians(deg)), math.sin(math.radians(deg))); return (deg, 1) if f == 'right' else (math.degrees(math.atan2(y, x)), max(.3, math.hypot(x, y)))
DRY = ('w', 'k', 'p')                                # what comes out of him is old: wine and ink, never red
LINE = dict(down=((107, 1.27), (125, 1.75)), up=((-9, .75), (55, 1.75)))      # angle and length of a px of it: as it comes through him, and as it leans in him at rest (the picked body)
def line(f, r=0): return (S.AXIS, 1) if f == 'right' else tuple(lerp(a, b, r) for a, b in zip(*LINE[f]))
def along(f, d, r=0, k=None): a, k_ = line(f, r); k = k or k_; a = math.radians(a); return AT[f][0] + math.cos(a) * d * k, AT[f][1] + math.sin(a) * d * k      # d px along it from the wound
def steel(level, out, seat, f='right', r=0):           # (behind him, before him): the sword on its picked line, out px ahead of the wound, its guard seat px behind it
    L = seat + max(out, 0) + .01; at = along(f, -seat, r); ang, k = line(f, r)
    if out + seat < 2: return {}, {}
    rear = moved(S.sword(level, ang, L, u1=seat - 1, fore=k), *at) if seat > 0 else {}
    fore = moved(S.sword(level, ang, L, u0=seat + 2.5, hilt=False, fore=k), *at) if out > 3 else {}
    return (fore, rear) if f == 'up' else (rear, fore)
def nod(px, n, f): cut = -11 if f == 'down' else -12; top = {(x, y + n): c for (x, y), c in px.items() if y <= cut}; gap = {(x, y): px[x, cut + 1] for (x, c_) in list(px) if c_ == cut + 1 for y in range(cut + n + 1, cut + 1)}; return {**px, **gap, **top} if n >= 0 else {**{q: c for q, c in px.items() if q[1] > cut}, **gap, **top}      # his head n px down the screen, his neck goes with it
def arch(px, k, f): return bend(Cell(px), k).px if f == 'right' else nod(px, round(k * (9 if f == 'down' else -9)), f)      # he leans k px a px of height, - back
def drops(c, x, y, up, n, way=0, power=1.6, life=20): c.burst('wwkp', x, y, up, n, power, way, 70, lift=1.0, streak=3, life=life, rest=26, glow=True)
LIMP = P(sink=0, lean=.12, head=(1, 2), tilt=26, near=(1, -1), far=(3, -2), feet=((-1, 0), (2, 1)), sword=(0, 0, 0))
KNEEL = P(sink=4, lean=.3, head=(1, 2), tilt=30, near=(3, 0), far=(4, -1), feet=((-5, 0), (4, 0)))
def grown(me, p, k): me.stands(thorned(me, p, k), p, k)
def thorned(me, p, k):                               # his thorn comes out of the same wound: k 0..1 of it there
    if me.level == 1: return me.zom(p)
    bare = copy.copy(p); bare.hide = (*p.hide, 'bush'); a, b = me.zom(bare), me.zom(p); new = {q: v for q, v in b.items() if q not in a}
    if not new: return b
    d, top = budded(new, me.face); return {**{q: (b if k >= 1 else a)[q] for q in a if q in b}, **{q: a[q] for q in a if q not in b}, **{q: v for q, v in new.items() if d[q] < top * k}}
def budded(new, f): d = {q: math.dist(q, (-3 if f == 'right' else 0, -9)) + 2 * noise2(*q, 5) for q in new}; return d, max(d.values()) + 1      # how late each px of it comes
def into(c, me):
    lv = me.level; f = me.face; man = me.man; far_ = (15, 19, 23)[lv - 1]; seat = S.SEAT[lv]; m = man(); ex, ey = AHEAD[f]; BY = BEHIND[f]; spot = lambda d: (me.x + ex * d, me.y + 1 + ey * d)
    heard(c, 'wrong')
    for i in range(3): me.wear(man('hurt') if i % 2 == 0 else m); yield                      # something is wrong
    me.wear(moved(man('hurt'), *((-1, 0) if f == 'right' else (0, -1 if f == 'down' else 1)))); yield
    bent = arch(man('hurt'), -.22, f); heard(c, 'through!'); c.stop = 2; c.jolt = 3      # the point is out before he knows
    drops(c, *spot(8), 7, 7 + 2 * lv, 10 + BY, 2.6); c.burst('uuww', *spot(4), 8, 5, 1.8, BY, 80, lift=1.2, shape='flake', rest=20, glow=False)
    def show(man_, body, out, seat_, up=0, r=0): rear, fore = (moved(q, 0, -up) for q in steel(lv, out, seat_, f, r)); me.wear(man_, body, rear, fore)      # up: a living man stands straighter round it
    for i, k in enumerate((.8, 1.1, 1.05, 1)): me.lift = (0, 1, 2, 3)[i]; show(bent, {}, far_ * k, 0, 3); yield
    for i in range(4):                               # it goes on: he is lifted off his feet by it, and the hilt breaks out behind
        k = EASE['out']((i + 1) / 4); me.lift = 3 + 3 * k; show(bent, {}, far_, seat * (.3 + .7 * k) + 1, 3)
        if i == 1: heard(c, 'hilt'); c.burst('uuww', *spot(-7), 14, 7, 1.9, 180 + BY, 90, lift=1.3, shape='flake', rest=20, glow=False); c.jolt = 2
        yield
    z0 = me.zom(LIMP); bare = P(**{**vars_(LIMP), 'hide': ('bush', 'sword', 'tip')}); z = me.zom(bare)
    heard(c, 'drain')
    for i in range(9):                               # what was warm in him goes out at the wound
        k = EASE['both']((i + 1) / 9); a, a3 = (arch(q, -.22 + .3 * k, f) for q in (man('hurt'), me.man3('hurt'))); me.lift = 6 - .6 * math.sin(i * .7); show(*parted(a, z, k, [(1 if f == 'right' else 0, -8)], edge='W' if i < 6 else None, wide=a3), far_ - (far_ - S.NOSE[lv]) * k * .55, seat, 3 * (1 - k), .7 * EASE['both'](max(0, i - 1) / 7))
        if i % 3 == 1: c.bit(*spot(9), 9, 0, 0, 0, .3, 30, 'wwk', rest=30, shape='dot')
        yield
    for i in range(3): me.lift = (4, 1.5, 0)[i]; me.pic = None; me.calm = False; me.p = P(**{**vars_(LIMP), 'hide': ('bush',)}); show({}, z, S.NOSE[lv] + 4 - i, seat, 0, .8 + .1 * i); yield
    heard(c, 'knees'); c.thud(me.x, me.y, .45); me.fetters(); me.pic = None; me.calm = False
    down = LIMP.mix(KNEEL, .75); down.i = 0
    for i in range(3): me.p = LIMP.mix(down, (i + 1) / 3); grown(me, me.p, 0); yield
    for i in range(10): grown(me, down, 0); i == 5 and (heard(c, 'drip'), c.bit(*spot(6), 6, 0, 0, 0, .3, 20, 'wwk', rest=30, shape='dot')); yield      # a beat of nothing
    up = P(**{**vars_(down), 'head': (0, 0), 'tilt': -10})
    heard(c, 'head')
    for i in range(2): grown(me, down.mix(up, (i + 1) / 2), .1 * i); yield                   # his head comes up, too fast
    for i in range(4): grown(me, up, .2 + .27 * i); yield
    lv > 1 and c.burst('WWey', me.x - 4 * ex, me.y, 20, 3 * lv, 1.1, lift=.8, g=.03, shape='flake', sway=.4, rest=22, life=40)
    heard(c, 'rise')
    for i in range(7): me.p = up.mix(me.rest, EASE['both']((i + 1) / 7)); me.stands(me.zom(me.p), me.p); yield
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
    lv = me.level; f = me.face; man = me.man; ex, ey = AHEAD[f]; BY = BEHIND[f]; spot = lambda d: (me.x + ex * d, me.y + 1 + ey * d); me.calm = False; grip = P(sink=1, lean=.16, head=(1, 1), tilt=12, near=(-10, -11), far=(3, -5), feet=((-4, 0), (4, 0)), elbow=-1); G = S.LEN[lv]; ax = S.AXIS; seat = S.SEAT[lv]
    pull = P(sink=2, lean=-.12, head=(-1, 0), tilt=-10, near=(-10, -13), far=(5, -6), feet=((-5, 0), (5, 0)), elbow=-1); hide = ('sword', 'tip')
    heard(c, 'grip')
    for i in range(5): me.p = me.rest.mix(grip, EASE['out']((i + 1) / 5)); grown(me, me.p, 1 - .2 * i); yield
    for i in range(3): me.tremble = 1; grown(me, grip, 0); yield                         # it does not want to
    me.tremble = 0; P_ = P(**{**vars_(pull), 'hide': (*hide, 'bush')})
    m = man('hurt'); ang, far1 = line(f, 1); up = f == 'up'
    heard(c, 'draw!')
    for i in range(5):                               # out it comes, back along its line
        k = EASE['out']((i + 1) / 5); body, man_ = parted(me.zom(P_), m, max(0, k * 1.2 - .3), [(1 if f == 'right' else 0, -7)], edge='W', far_=me.man3('hurt')); s = seat + (G - seat) * k; long = lerp(far1, 1, k); drawn = moved(S.sword(lv, ang, G, u1=s - 1, fore=long), *along(f, -s, 1, long))
        me.wear(man_, body, None if up else drawn, drawn if up else None); i == 1 and drops(c, *spot(5), 8, 5 + lv, BY, 1.8); i == 0 and rusted(c, me); yield
    c.jolt = 2; c.burst('steel', *((me.x - 8, me.y) if f == 'right' else spot(-8)), 14, 6, 1.6, lift=1.2, life=12); arc = [(-9, -17, -60), (-3, -24, -95), (7, -23, -20), (13, -14, 50), (13, -9, 78)]; AIR = [None]
    c.each.append(lambda sc, t: AIR[0] and sc.put(named('air', Cell(crescent(*AIR[0], lv, f), True)), me.x - (f == 'down') * 2, me.y + 1, shadow=False, z=-.4 if not up else -.6))
    heard(c, 'over')
    for i, (x, y, a) in enumerate(arc):              # over his head and into the grass before him
        AIR[0] = [None, None, (-95, -30, G), (-70, 45, G), (-10, 72, G)][i]; him = man('lift' if i < 3 else 'roll', 0 if i < 3 else 5); him = bend(Cell(him), .05 * i).px if f == 'right' else him; deg, long = view(f, a); aside = -(2 + lv) * (i - 1) / 3 if f == 'down' and i > 1 else 0; hx, hy = seen(f, x, y); blade = moved(S.sword(lv, deg, G, fore=long), hx + aside, hy); under = up and i > 1 or f == 'down' and i < 2; me.wear(him, None, blade if under else None, None if under else blade); yield
    heard(c, 'turf'); bx, by = seen(f, 14, 0); bx += aside; c.thud(me.x + bx, me.y + by, .7); c.stop = 1; AIR[0] = None; st = moved(S.sword(lv, 87, G, u1=G * .6), 14 if f == 'right' else 0, -G * .62); st = {q: v for q, v in st.items() if q[1] <= 1}; seed = 4; bx, by = (0, 0) if f == 'right' else (bx, by)
    def stand(k, sc):                                # it stands there, and is rust, and is gone
        e = max(0, (k - 7) / 11); px = {q: ('u' if v in 'Wyb' else 'w' if v == 'n' else v) if noise2(*q, 9) < k / 8 else v for q, v in st.items() if noise2(*q, seed) >= e}
        px and sc.put(named('stands', Cell(px, True)), me.x + bx, me.y + 2 + by, shadow=False); 6 < k < 17 and c.rise_('uuw', me.x + (bx or 14), me.y + 2 + by, 2 + (17 - k), 2, 2, -.1, 16, glow=False)
    fx(c, 19, stand)
    for i in range(12): i == 2 and heard(c, 'lives'); i == 6 and heard(c, 'rust'); me.wear(moved(man('roll', 5), 0, (0, 0, -1, -1, 0, 0, -1, -1, 0, 0, 0, 0)[i]) if i < 8 else man('lift', 0) if i < 10 else man()); yield     # on his knee, and breathes
def named(n, cell): cell.named = n; return cell         # a thing the game lays by itself (game/change_moves.py)
def crescent(a0, a1, G, lv, f='right'):              # where the blade went, from above him to the grass: wide and pale at its head, torn at its tail
    px = {}; cx, cy = 7, -15; R = G + 5; a, b = AHEAD[f]; W, H = math.ceil((R + 2) * abs(a)), math.ceil((R + 2) * (1 + abs(b)))
    for sx in range(-W, W + 1):
        for sy in range(-H, H + 1):
            x = sx / a; y = sy - x * b; r, turn = math.hypot(x, y), math.degrees(math.atan2(y, x)); k = (turn - a0) / (a1 - a0)
            if not 0 <= k <= 1 or y + cy >= 1: continue
            w = (3 + 2.4 * lv) * k ** .7; e = R - r + 2.5 * (1 - k) * noise2(int(turn // 6), 3)
            if 0 <= e <= w and not (k < .45 and soft(x, y, 8) > k * 2 + .1): px[sx + round(cx * a), sy + cy + round(cx * b)] = 'W' if e < w * .45 and k > .35 else 'y' if e < w * .8 else 'b'
    return ink(px)
SIDES = dict(right={}, down=dict(x=64, y=64, h=112), up=dict(x=64, y=82, h=104))      # where he stands on a clip of his own side
def seen_from(f, night=False): return lambda level: morph(level, into, back, face=f, night=night, **SIDES[f])
SCENES = dict(wound=seen_from('right'), wound_down=seen_from('down'), wound_up=seen_from('up')); LEVELS = {}
