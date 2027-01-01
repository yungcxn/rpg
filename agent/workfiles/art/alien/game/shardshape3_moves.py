# shardshape3_moves.py: eight more shapes of the Shard for game.py (skeleton berserker headless beekeeper mecha hellhound hag imp); layers, marks and numbers as in shardshape_moves.py, mark end: the thing's tip, or whom the imp's hands hold
#   hold_ light_ up_ tail_<mob> as there. hold_imp: his own tail, grown, hung on the mark root of idle_imp walk_imp call_imp hurt_imp (his own moves without the tail he was born with); hold_imprun the same as it trails, for run_imp and the spring of dodge_imp; swing_imp 3 pictures from the one to the other, backwards too; grow_imp 5, it grows, backwards it is gone. layer ushape right and down, shape (over him) from behind. in light_imp and the imp's other moves it is in the body. hold_beekeeperout: the nest while its bees are out
#   heavy_<mob>: until the thing has left him; hit names it on that frame (throw hide necks bees veil sword grip). what goes on from there is a move of its own, its start the heavy's last picture where that one ends in the middle:
#   skeleton rise, late (the skull was kicked) | headless, beekeeper catch | beekeeper send (heavy again) | hellhound home, miss | hag whirl (heavy again), home | mecha more (a press a sword), fall, home | imp sting (a press), throw, miss | light_berserkerred: two blows, while he is red
from game import *
import scene, random, shard, metal_scale as ms, shard_moves as sm, shardshape_moves as sh
import shape_a, shape_b, shape_e, shape_f, body_scale as bs
from shard import P, G, out_, blow, near_to
SHAPE_OF = dict(skeleton='skeleton_b', berserker='berserker_b', headless='headless_a', beekeeper='beekeeper_a', mecha='mecha_a', hellhound='hellhound_b', hag='hag_c', imp='imp_b')
KINDS = tuple(SHAPE_OF)
for kind, key in SHAPE_OF.items(): shard.SHAPES[kind], ms.FORMS[kind] = shard.SHAPES[key], ms.FORMS[key]
START = dict(shape_a.STATE, fing=[0] * 4, heads=[1, 1, 1], snap=[0, 0, 0], glow=1, fire=1, stab=0, wakes=0, spin=0, aim=None, out=0)
def setup(m): [setattr(m, n, list(v) if isinstance(v, list) else v) for n, v in START.items()]
_make = sm.make
def make(*a, **k):
    me = _make(*a, **k); m = me.c.metal; setup(m)
    if m.name == 'imp': tailed(me, m)
    return me
sm.make = make                                       # every actor of this file's process knows the states the eight shapes ask for
shape_a.flayed = lambda *a: None                     # his red is a colour map of the game (shardfx3 flay), never a picture
class Him3(sh.Turning):                               # with the imp learned his tail is another: laid under him, from behind over him, for there it grows toward us
    def cell(s):
        q = super().cell()
        if not hasattr(s, 'tail3'): return q
        T = s.tail3(); return Cell({**q.px, **T} if s.dir == 'up' else {**T, **q.px}, q.glow)
def bare(m): m.hide = True; m.was, m.old, m.oldn, m.new, m.vis, m.stab, m.lastt = m.name, None, 0, 1, 0, 0, -1                # his hand is empty from the first frame on
KEEP = {'own.<locals>.<lambda>': ''}                 # what of a scene is him though another drew it: the heap of bones
def deed(g, kind, f, level, back=None, swing=.17, empty=False, lay=None, cut=False):
    """g(me) from rest to rest, as shardshape's played, but the script itself says what lands: me.says = word. empty: he ends not there at all. cut: he ends in the middle of it, another move goes on from there"""
    part, base, marks, was = sm.part, sm.numbers, sm.marks, []
    def ends(me): M = marks(me); m = me.c.metal; a = math.radians(me.turned_()); w = m.len(); m.hide or M.update(end=(round(me.at[0] + math.cos(a) * w), round(me.at[1] + math.sin(a) * w - me.lift))); m.name == 'imp' and M.update(end=seized(me)); return M
    def num(me, recs, aside): w, me.says = getattr(me, 'says', ''), ''; was.append(w); return (*base(me, recs, aside), f'reach {16 + me.c.metal.len():.0f} 14')
    def mk(*a): me = sh.maker(kind, True)(*a); me.__class__ = Him3; me.swing = swing; me.says = ''; return me
    def mine(r, me): return KEEP[r.name] if r.name in KEEP and not r.flat else (lay or {}).get(r.name) if r.name in (lay or {}) else part(r, me)
    try: sm.part, sm.numbers, sm.marks = mine, num, ends; fr = sm.acted((g,), level, f, mk=mk, hits=False, back=back)
    finally: sm.part, sm.numbers, sm.marks = part, base, marks
    for k, w in zip(fr, was[-len(fr):]): k.hit = w
    while empty and not fr[-1].L: fr.pop()
    if cut: del fr[-sm.TAIL:]
    return fr
def run(fn, *a, **k): return lambda me: fn(me.c, me, me.c.metal, *a, key=None, **k)
def own(m, n=5): m.hide = False; m.big = .3; m.to(m.name, n, 1.0); m.way.clear()      # it grows back out of his hand
# ---- skeleton
def skull_face(level, t, gape=0, behind=False):      # new: the skull seen from the front, two deep eyes, nose and teeth; from behind only its crown, rows of scales down to the nape
    k = ms.SIZE[level - 1]; M = {}; J = {}; R = range(-14, 15)
    for x in R:
        for y in range(-16, 16):
            u, v = x / k, y / k; w = 10.2 if v < 0 else 10.2 - .5 * v if v < 3 else 7.4 - .25 * (v - 3)
            if (u / 10.2) ** 2 + ((v + 2) / 9.6) ** 2 <= 1 and v < 3 or abs(u) <= w and 0 <= v <= 7.4: M[x, y] = (30 + 1.05 * math.hypot(u * .8, v - 3), math.atan2(u, 3 - v) * 11 + 60) if not behind else (30 + 1.05 * math.hypot(u * .8, v + 13), math.atan2(u, v + 13) * 13 + 60)
            if not behind and abs(u) <= 5.8 - .28 * max(0, v - 9) ** 1.6 and 8 <= v <= 11.8: J[x, y + round(gape * k)] = (20 + v, u + 60)
    o = ink(shape_e.sewn(J, t, True, 5.5, (60, .8))) if J else {}; B = ink(shape_e.sewn(M, t, False, 5.5, (60, .8))); o.update({q: {'n': 'b', 'g': 'y', 'b': 'y'}.get(c, c) if c != 'k' and q in M and q[0] + q[1] < 4 else c for q, c in B.items()})
    if behind:                                       # a smooth bone ball, lit from the upper left, the seam of its halves and the two that run out from it
        o = ink({(x, y): 'y' if x + y < -13 * k else 'b' if x * .7 + y < 1.5 * k else 'n' for x, y in M}); S = [(round((i % 2) - .5), round(-11 * k) + i) for i in range(round(11 * k))] + [(s * i, round((.4 * i + (i % 2)) * 1.0)) for s in (-1, 1) for i in range(1, round(8 * k))]; o.update({q: 'k' if o.get(q) == 'n' else 'n' for q in S if o.get(q, 'k') != 'k'}); o.update({q: 'W' for q in ((round(-5 * k), round(-7 * k)), (round(-5 * k) + 1, round(-7 * k)), (round(-6 * k), round(-6 * k)))}); return o
    for s in (-1, 1): cx, cy = s * 4.5 * k, 0; o.update({(round(cx) + i, round(cy) + j): 'k' for i in range(-5, 6) for j in range(-5, 6) if math.hypot(i, j * 1.05) <= 3.2 * k}); o[round(cx), round(cy)] = 's'
    for i, j in ((0, 0), (0, 1), (-1, 1), (1, 1)): o[i, round(3.4 * k) + j] = 'k'
    for i in range(round(-5 * k), round(5 * k) + 1): o[i, round(6.4 * k)] = o[i, round(7.4 * k)] = 'W' if i % 2 else 'k'
    return o
def free(kind):                                      # seen along his way nest and veil turn all the way with his hand while he strikes; at rest they hang
    was = ms.FORMS[kind]
    def f(m, at, ang, k, t, hot):
        kept = ms.calm
        if m.c.me.side_ != 'right' and m.c.me.deedk > .3: ms.calm = lambda ang, *a: ang
        if kind == 'hag' and m.c.me.side_ != 'right' and m.c.me.after is not None and m.c.me.after < 4: hot = True      # the crack stands 4 frames, then the cloth falls
        try: return was(m, at, ang, k, t, hot)
        finally: ms.calm = kept
    ms.FORMS[kind] = f
free('beekeeper'); free('hag')
_skull = ms.FORMS['skeleton']
def f_skull(m, at, ang, k, t, hot):                  # struck toward us we look it in the face, struck away we see its crown; at rest it hangs at his side as the picked one does
    me = m.c.me; a = math.radians(ang); ahead = math.sin(a) * (1 if me.side_ == 'down' else -1)
    if me.side_ == 'right' or me.deedk < .5 or ahead < .8 or me.ang < -50: return _skull(m, at, ang, k, t, hot)
    o = {}; r = 19 * k; [o.update(shape_e.link(at, ang, k * .8, t, i, hot, 0, 1 + 5 * i, .8)) for i in range(2)]; x, y = at[0] + math.cos(a) * r, at[1] + math.sin(a) * r; o.update({(round(x) + p, round(y) + q): c for (p, q), c in skull_face(me.level, t, 5 if hot else 0, me.side_ == 'up').items()}); return o
ms.FORMS['skeleton'] = f_skull
def skel_throw(me):                                  # the skull leaves his hand, and 4 frames on he falls out of his own outline
    c, m = me.c, me.c.metal; yield from me.play(Key(P(sink=4, lean=-.3, near=(3, -16), hang=G(-22)), 7, -3, 'both', ang=-120)); yield from me.play(Key(out_((19, -17)), 3, 3, 'snap', ang=-24, smear=True)); me.smearing = False; m.hide = True; me.says = 'throw'; yield
    for i in range(4): me.p = me.p.mix(P(sink=2, near=(12, -14)), .3); yield
    shape_e.heap(c, me, 9); me.hidden = True; yield from scene.wait(9)
def skel_rise(late):                                 # he stands up where it lies, striking all round; late, his skull was kicked: he reels, and nothing is struck
    def g(me):
        c, m = me.c, me.c.metal; me.p = me.rest; me.ang = me.restang; me.deed = False; bare(m); me.hidden = True; shape_e.heap(c, me, 8, True); yield; me.says = '' if late else 'rise'; yield from scene.wait(7); me.hidden = False; own(m)
        if late: yield from me.play(Key(P(sink=7, lean=.3, near=(12, -5), head=(1, 4), feet=((-6, 0), (4, 0)), hang=G(26)), 5, 0, 'out', ang=36)); yield from scene.wait(6); yield from me.settle(8)
        else: yield from scene.wait(6)
    return g
# ---- berserker
def red(me): me.c.metal.bare = 1; yield from shape_a.berserker_b(me.c, me, me.c.metal, key=None)
def flays(me):
    g = shape_a.berserker_b(me.c, me, me.c.metal, True, key=None); m = me.c.metal; was = False
    for _ in g:
        if m.bare and not was: was = True; me.says = 'hide'
        m.bare = bool(m.bare); yield
    m.bare = 0; yield from me.settle(6)
# ---- headless one
def head_throw(me): c, m = me.c, me.c.metal; yield from shape_b.low(me, m, out_((21, -14), 0, 34), 6, n0=9, n2=1) if me.side() else blow(me, m, -112, 4, n=(9, 4, 1, 0), go=6, key=None); m.hide = True; me.says = 'throw'; yield; yield from me.play(Key(P(sink=2, lean=.05, near=(15, -14)), 8, -2, 'both', ang=-20)); yield from me.settle(5)
def caught(pre=-40, n=4):                            # what was out is back in his hand: it pushes him, then it is his again
    def g(me): me.ang = -4; yield from me.play(Key(P(sink=4, lean=-.22, near=(10, -13), head=(-2, 1), hang=G(-24)), n, -4, 'out', ang=pre)); yield from me.settle(6)
    return g
def swung(me, scene_): m = me.c.metal; yield from run(scene_)(me) if me.side() else blow(me, m, -112, 4, n=(8, 4, 4, 6), go=6, key=None)      # from the side low past his legs, as picked; seen along his way that would cross his face: there it comes round his outer side
# ---- hellhound
def spread(g): return {(x - len(g[0]) // 2, y - len(g) // 2): c for y, r in enumerate(g) for x, c in enumerate(r) if c != '.'}
DOG_FRONT = """
.kk........kk.
kbyk......kybk
kbbnkkkkkknbbk
.kbbybbbbybbk.
.kbybnnnnbybk.
kbnWsknnksWnbk
kbnkkknnkkknbk
knnbbyyyybbnnk
.knbykkkkybnk.
.knbbkkkkbbnk.
.kkWkrrrrkWkk.
..kkWrrrrWkk..
..knkWkkWknk..
...knbyybnk...
....kkkkkk...."""[1:].split('\n')                       # new: the hound comes at us, mouth open
DOG_BACK = """
.kk........kk.
kyk........kyk
kybk......kbyk
kybnkkkkkknbyk
.kbnybbbbynbk.
.kbbynbbnybbk.
kbnbnybbynbnbk
kbbnbbnnbbnbbk
kynbnbnnbnbnyk
.kbbnbnnbnbbk.
.knbbnbbnbbnk.
..knbbnnbbnk..
...kknnnnkk...
.....kkkk....."""[1:].split('\n')                       # new: it goes from us: two ears, the crown in rows
def resized(g, n, keep='kWws'):                     # the drawn heads by level: n 1 a row and two columns more, -1 less, where the least ink, teeth and eyes lie, so that its lines stay a px wide
    def best(R): i = min(range(2, len(R) - 2), key=lambda i: (sum(c in keep for c in R[i]) + .5 * sum(a != b for a, b in zip(R[i], R[i + 1])), abs(i - len(R) / 2))); return R[:i] + [R[i]] * (1 + n) + R[i + 1:]
    turn = lambda R: [''.join(c) for c in zip(*R)]; return turn(best(best(turn(best(list(g))))))
GRIDS = {(o, n): getattr(o, n) for o, n in ((shape_b, 'DOG'), (shape_b, 'PUP'), (shape_b, 'HEAD'), (shape_b, 'GAPE'))}
def heads(level):                                    # level 2 as picked, 1 smaller, 3 bigger: in his hand, on the necks, thrown
    global DOG_FRONT, DOG_BACK
    for (o, n), g in GRIDS.items(): setattr(o, n, g if level == 2 else resized(g, level - 2))
    DOG_FRONT, DOG_BACK = (g if level == 2 else resized(g, level - 2) for g in (FRONT2, BACK2))
FRONT2, BACK2 = DOG_FRONT, DOG_BACK
_neck = ms.FORMS['hellhound']
def f_neck(m, at, ang, k, t, hot):
    me = m.c.me; a = math.radians(ang); d = 1 if me.side_ == 'down' else -1
    if me.side_ == 'right' or me.deedk < .5 or math.sin(a) * d < .75 or me.ang < -50: return _neck(m, at, ang, k, t, hot)
    u, v = math.cos(a), math.sin(a); q = lambda p, z: (at[0] + u * p * k - v * z, at[1] + v * p * k + u * z); e = q(19, 0); o = shape_b.rope([at, q(6, 3), q(13, -2), e], 2.6, 3.8, t, 0, hot); o.update(shape_b.studded(q(15, -1), u, v, 4.4)); o.update({(x + round(e[0] + 6 * u), y + round(e[1] + 7 * v)): c for (x, y), c in spread(DOG_FRONT if d > 0 else DOG_BACK).items()}); return o
ms.FORMS['hellhound'] = f_neck
def shakes(me):                                      # low in, teeth shut, he shakes whom it has; who is big only bleeds (the game hangs the foe on the mark end)
    c, m = me.c, me.c.metal; was = False
    for _ in shape_b.hellhound_b(c, me, m, key=None):
        if was and not me.smearing: me.says = 'light'; n = 0
        if me.says == '' and was is None: n += 1; me.says = 'shake' if n in (4, 9) else 'last' if n == 12 else ''
        was = None if was is None or was and not me.smearing else me.smearing; yield
STRETCH = P(sink=4, lean=.16, near=(20, -14), head=(2, 0), feet=((-7, 0), (7, 0)), hang=G(24)); DRAWN = P(sink=2, lean=-.12, near=(12, -14), hang=G(-14)); SPENT = P(sink=5, lean=.24, near=(21, -11), head=(2, 2), feet=((-7, 0), (7, 0)), hang=G(16))
def necks(me): m = me.c.metal; yield from me.play(Key(P(sink=4, lean=-.3, near=(5, -14), head=(-3, 1), hang=G(-24)), 8, -4, 'both', ang=-20)); yield from me.play(Key(out_((21, -13), 0, 30), 2, 6, 'snap', ang=-2, smear=True)); me.smearing = False; m.hide = True; me.says = 'necks'; yield; yield from me.play(Key(STRETCH, 4))
def necks_home(missed):                              # drawn in, neck into neck; missed it hangs, and is slow
    def g(me):
        m = me.c.metal; bare(m); me.deedk = 1.0; me.p = STRETCH; me.ang = -2; yield
        if missed: yield from me.play(Key(SPENT, 8, 0, 'out')); yield from me.play(Key(SPENT, 4))
        yield from me.play(Key(DRAWN, 12 if missed else 8, 0, 'both', ang=-10)); m.hide = False; me.says = 'home'; yield from me.settle(6)
    return g
# ---- beekeeper
def bees_out(me): c, m = me.c, me.c.metal; yield from me.play(Key(P(sink=3, lean=-.25, near=(6, -15), hang=G(-18)), 6, -2, 'both', ang=-60)); me.tremble = 1; yield from scene.wait(3); me.tremble = 0; yield from me.play(Key(out_((18, -14)), 3, 4, 'snap', ang=0, smear=True)); me.smearing = False; m.out = 1; me.says = 'bees'; yield from scene.wait(4); yield from me.play(Key(P(sink=1.5, lean=.05, near=(14, -12)), 8, -2, 'both', ang=-20)); yield from me.settle(6)
def points(me): m = me.c.metal; m.out = 1; yield from me.play(Key(out_((18, -13)), 5, 0, 'out', ang=0)); me.says = 'send'; yield from scene.wait(2); yield from me.play(Key(P(sink=1.5, lean=.05, near=(14, -12)), 8, 0, 'both', ang=-20)); yield from me.settle(4)
# ---- imp: no thing in his hand, his own tail has grown, its end burns. right: as picked. down and up (new): it comes over his shoulder, out past it, never across his face
OVER = ((-5, -13), (-14, -28), (-2, -50), (18, -44), (27, -24))
IMP_W = ((3.0, 1.5), (3.4, 1.7), (3.9, 2.0)); IMP_FIRE = (.8, 1.0, 1.25)
WAYS = dict(down={shape_f.CARRY: ((0, -10), (-9, -6), (-19, -9), (-25, -19), (-25, -29)), shape_f.BACK_: ((0, -10), (-9, -4), (-21, -6), (-31, -16), (-33, -28)), shape_f.OVERBACK: ((0, -10), (-13, -12), (-27, -12), (-39, -20), (-43, -34)),
    shape_f.STING: ((0, -10), (-13, -31), (-26, -30), (-27, -8), (-11, 15)), OVER: ((0, -10), (-13, -30), (-25, -28), (-25, -6), (-9, 11))},
    up={shape_f.CARRY: ((0, -10), (9, -5), (19, -8), (25, -17), (25, -27)), shape_f.BACK_: ((0, -10), (10, -3), (21, -4), (31, -13), (33, -25)), shape_f.OVERBACK: ((0, -10), (12, -4), (24, -12), (30, -27), (27, -42)),
    shape_f.STING: ((0, -10), (12, -5), (23, -16), (22, -38), (9, -56)), OVER: ((0, -10), (13, -6), (25, -19), (22, -39), (8, -46))})      # new, in the picture's own px: it goes out past his hand's shoulder, bows and comes down before him, or up away from us; never over his face
def turned_tail(W, side): return WAYS[side][tuple(W)] if side != 'right' else W
_tailto = shape_f.tailto
RISE = ((0, -10), (-12, -20), (-26, -24), (-37, -34), (-38, -50)); SWUNG = ((0, -10), (-13, -27), (-28, -26), (-36, -8), (-34, 8)), ((0, -10), (-13, -19), (-29, -19), (-42, -14), (-51, -6))      # seen from the front it strikes and comes home round its outer side: between two ways their middle would lie on his face
def tailto(m, to, n, how='both'):
    T = turned_tail(to, m.side)
    if m.side == 'down' and to in (shape_f.STING, OVER): m.tp = RISE; yield; m.tp = T; yield from wait(n - 1)
    elif m.side == 'down' and to == shape_f.OVERBACK:
        for m.tp in (*SWUNG, T): yield
    else: yield from _tailto(m, T, n, how)
shape_f.tailto = tailto
def tail_px(me, m, W):
    t = m.c.t % 60; l = me.level - 1; W = [(x + .9 * math.sin(t * math.tau / 60 - i * .8) * i / 4, y + me.p.sink * (1 - i / 5) + .8 * math.sin(t * math.tau / 60 - i) * i / 4) for i, (x, y) in enumerate(W)]; f = m.fire; m.fire = f * IMP_FIRE[l]
    try: return shape_f.barbed(W, m, round(t / 60 * 48), *IMP_W[l])
    finally: m.fire = f
def tailed(me, m):
    m.side = me.side_; m.tp, m.tk, m.fire, m.barb, m.hide = turned_tail(shape_f.CARRY, m.side), 1.0, 1.0, 1.0, True; L0 = me.live
    def live(): p = L0(); p.hide = (*(p.hide or ()), 'tail'); return p
    me.live = live; me.tail3 = lambda: tail_px(me, m, m.tp); bare(m)
OVER_HIM = dict(right='ushape', down='ushape', up='shape')      # from behind his tail grows toward us: it lies over him, else before he is laid
STREAM = dict(right=((-5, -13), (-14, -13), (-24, -14), (-33, -19), (-39, -28)), down=((0, -10), (-11, -14), (-19, -22), (-23, -32), (-21, -42)), up=((0, -10), (10, -5), (19, -1), (27, -3), (31, -11)))      # as he runs and springs it trails behind him, its end still up
def rooted(f, level, W, t=0, tk=1.0, fire=1.0, barb=1.0):
    """the tail alone as it hangs at 0,0 by a way W in his picture's px"""
    c, me, m = sh.still('imp', f, level); c.t += t; m.tk, m.fire, m.barb = tk, fire, barb; l = level - 1; w = c.t % 60 * math.tau / 60; W = [(x + .9 * math.sin(w - i * .8) * i / 4, y + .8 * math.sin(w - i) * i / 4) for i, (x, y) in enumerate(W)]; m.fire *= IMP_FIRE[l]; return {OVER_HIM[f]: shape_f.barbed(W, m, round(c.t % 60 / 60 * 48), *IMP_W[l])}
def hold_imp(f, level, W=None): return [Frame(rooted(f, level, W or turned_tail(shape_f.CARRY, f), 3 * i), 6) for i in range(20)]      # the tail alone, hung on the mark root of his own moves below
def swing_imp(f, level): A = turned_tail(shape_f.CARRY, f); return [Frame(rooted(f, level, [(lerp(x, X, u), lerp(y, Y, u)) for (x, y), (X, Y) in zip(A, STREAM[f])], 3 * i), 4) for i, u in enumerate((.3, .62, .88))]      # from hold_imp to hold_imprun as he starts to run or springs, backwards as he stops
def grow_imp(f, level): return [Frame(rooted(f, level, turned_tail(shape_f.CARRY, f), 3 * i, q, g, b), 4) for i, (q, b, g) in enumerate(((.3, 0, 0), (.55, .3, 0), (.8, .6, .3), (.93, .85, .7), (1, 1, 1.25)))]      # learnt it grows out of him, its barb last, then the fire; backwards: another is in his hand now
def seized(me, d=4): return dict(right=(27, -4), down=(0, 17), up=(0, -22))[me.side_]
HELD_ = P(sink=3, lean=-.04, near=(17, -9), far=(19, -15), head=(-1, 0), feet=((-7, 0), (6, 0)), hang=G(-8))
def lash(me): c, m = me.c, me.c.metal; yield from shape_f.lash(c, me, m, lambda: setattr(me, 'says', 'light'), key=None); c.go(shape_f.homeward(m)); yield from me.settle(9)
def grips(me): yield from me.play(Key(P(sink=4, lean=-.16, near=(4, -13), far=(6, -16), head=(-2, 1), hang=G(-18)), 5, -3, 'both')); yield from me.play(Key(P(sink=4, lean=.24, near=(21, -9), far=(23, -14), head=(2, 1), feet=((-8, 0), (9, 0)), hang=G(24)), 3, 4, 'snap')); me.says = 'grip'; yield from me.play(Key(HELD_, 5, -4, 'both'))
def gripped(me): me.p = HELD_; me.deedk = 1.0
def stings(me): c, m = me.c, me.c.metal; gripped(me); c.go(me.play(Key(P(sink=5, lean=-.02, near=(17, -9), far=(19, -15), head=(-2, 1), feet=((-7, 0), (6, 0)), hang=G(-10)), 4, 0, 'both'))); m.fire = 1.2; yield from shape_f.tailto(m, shape_f.BACK_, 5); yield from shape_f.tailto(m, OVER, 2, 'line'); me.says = 'sting'; yield from scene.wait(3); c.go(shape_f.homeward(m, 7)); yield from me.play(Key(HELD_, 7, 0, 'both'))
def hurls(me): gripped(me); yield from me.play(Key(P(sink=4, lean=-.34, near=(2, -20), far=(4, -24), head=(-3, 0), feet=((-9, 0), (4, 0)), hang=G(-30)), 6, -4, 'both')); yield from me.play(Key(out_((21, -15), .2, 36), 3, 8, 'snap')); me.says = 'throw'; yield from me.play(Key(P(sink=1, near=(14, -13)), 12, -4, 'both')); yield from me.settle(4)
def slips(me): gripped(me); yield from me.play(Key(P(sink=5, lean=.24, near=(21, -6), far=(19, -8), head=(2, 2), feet=((-7, 0), (7, 0)), hang=G(16)), 6, 0, 'out')); yield from scene.wait(5); yield from me.settle(8)
# ---- hag
def veil_goes(me): m = me.c.metal; yield from me.play(Key(P(sink=4, lean=-.34, near=(0, -19), hang=G(-24)), 8, -4, 'both', ang=-150)); yield from me.play(Key(out_((20, -17)), 3, 5, 'snap', ang=-30, smear=True)); me.smearing = False; m.hide = True; me.says = 'veil'; yield from me.play(Key(P(sink=1, near=(16, -14), lean=.05), 7, -2, 'both')); yield from me.settle(5)
def whirls(me): m = me.c.metal; bare(m); yield from me.play(Key(P(sink=4, lean=-.2, near=(7, -20), hang=G(-24)), 5, -2, 'both')); yield from me.play(Key(out_((21, -9), .4), 3, 4, 'snap')); me.says = 'whirl'; yield from me.play(Key(P(sink=1, near=(14, -13)), 12, -2, 'both')); yield from me.settle(4)
def regrown(me): m = me.c.metal; bare(m); yield from me.play(Key(P(sink=2, lean=-.1, near=(14, -13)), 6, 0, 'both')); own(m); yield from scene.wait(6); yield from me.settle(5)
# ---- mecha: a press a sword. he throws his arm up and one stands up behind him; the last press or a wait of 20 frames, and he brings the arm down: they fall in a row
RAISED = P(sink=1, lean=-.16, near=(12, -21), head=(-2, 0), feet=((-7, 0), (6, 0)), hang=G(-24))
def lifts(me): m = me.c.metal; yield from me.play(Key(P(sink=4, lean=.06, near=(9, -7), head=(0, 1), hang=G(-8)), 5, -2, 'both', ang=40 if me.side() else 90 - sm.rest_(me.level, 'down') if me.side_ == 'down' else -90 - sm.rest_(me.level, 'up'))); me.calls = True; yield from me.play(Key(RAISED, 3, 0, 'snap', ang=-88, smear=True)); me.smearing = False; m.hide = True; me.says = 'sword'; yield from scene.wait(3)
def more(me): bare(me.c.metal); me.calls = True; me.callk = 1.0; me.p = RAISED; me.deedk = 1.0; yield from me.play(Key(P(sink=4, lean=-.05, near=(11, -14), head=(-1, 1), feet=((-7, 0), (6, 0)), hang=G(-14)), 3, 0, 'both')); me.says = 'sword'; yield from me.play(Key(RAISED, 3, 0, 'snap')); yield from scene.wait(1)
def falls(me): bare(me.c.metal); me.calls = True; me.callk = 1.0; me.p = RAISED; me.deedk = 1.0; yield from me.play(Key(P(sink=0, lean=-.3, near=(6, -23), head=(-3, -1), feet=((-7, 0), (6, 0)), hang=G(-30)), 5, -2, 'both')); me.calls = False; me.callk = .3; yield from me.play(Key(out_((21, -9), .8, 38), 3, 6, 'snap')); me.says = 'fall'; yield from scene.wait(12); yield from me.settle(9)
def sweep(me):                                       # the scene draws its own half moon: here its three frames are told to the pen's smear
    for i, _ in enumerate(swung(me, shape_a.mecha_a)):
        if me.side(): me.smearing = 7 <= i < 10
        yield
def twice(fr): i = next(i for i, k in enumerate(fr) if k.hit); fr[i - 3].hit = 'light'; return fr
LIGHT = dict(skeleton=run(shape_e.skel_b), berserker=run(shape_a.berserker_b), berserkerred=red, headless=lambda me: swung(me, shape_b.headless_a), beekeeper=lambda me: swung(me, shape_e.bee_a), hag=run(shape_e.hag_c), mecha=sweep)
MORE = dict(heavy_skeleton=(skel_throw, None, True), rise_skeleton=(skel_rise(False), None, False), late_skeleton=(skel_rise(True), None, False), heavy_berserker=(flays, (4, .1), False), heavy_headless=(head_throw, (1, .12), False), catch_headless=(caught(), None, False),
    light_hellhound=(shakes, (13, .12), False), heavy_hellhound=(necks, None, 'cut'), home_hellhound=(necks_home(False), None, False), miss_hellhound=(necks_home(True), None, False), heavy_beekeeper=(bees_out, (5, .1), False), send_beekeeper=(points, None, False), heavy_hag=(veil_goes, None, False), whirl_hag=(whirls, None, False), home_hag=(regrown, None, False), heavy_mecha=(lifts, None, 'cut'), more_mecha=(more, None, 'cut'), fall_mecha=(falls, None, False), home_mecha=(regrown, None, False),
    light_imp=(lash, None, False), heavy_imp=(grips, None, 'cut'), sting_imp=(stings, None, 'cut'), throw_imp=(hurls, None, False), miss_imp=(slips, None, False), catch_beekeeper=(caught(-32, 3), None, False))
ALONE = dict(hold_imp=hold_imp, hold_imprun=lambda f, level: hold_imp(f, level, STREAM[f]), swing_imp=swing_imp, grow_imp=grow_imp)
NAMES = (*(n for n in ALONE if n != 'hold_imp'), *(f'{w}_{k}' for k in KINDS for w in ('hold', 'light')), 'light_berserkerred', 'hold_beekeeperout', *(n for n in MORE if n[:6] != 'light_'), *(f'{w}_{k}' for k in KINDS for w in ('up', 'tail')))
def heading(k): return next((float(n.split()[3]) for n in k.num if n[:5] == 'shape'), 0) if any('shape' in n for n in k.L) else 0
def calm(fr):                                        # where he only winds up or goes home a picture stands 4 ticks, not 2; the last 4 frames before a hit and the 2 after it keep each its own. what he goes on a frame left out goes to the one before
    H = [i for i, k in enumerate(fr) if k.hit]
    A, B, n = (H[0] - 4, H[-1] + 2, len(fr)) if H else (len(fr), len(fr), len(fr))      # nothing lands: two by two from its second on
    for i in [*range(2, A, 2), *range(n - 2, B + 1, -2)]:
        a, b = fr[i - 1], fr[i]
        if i + 1 < n and abs((heading(fr[i + 1]) - heading(a) + 180) % 360 - 180) > 50: continue      # a wide turn keeps every frame
        a.go += b.go; b.go = 0; b.L, b.marks, b.num = a.L, a.marks, a.num
    return fr
def behind(fr):                                      # seen from the front the axe's far head lies behind him, never over his face: laid before he is
    for k in fr:
        q = k.L.get('shape', {}); y = k.marks.get('hand', (0, 0))[1] - 3; far = {p: c for p, c in q.items() if p[1] < y}
        if far: k.L['ushape'] = far; near = {p: c for p, c in q.items() if p[1] >= y}; k.L.pop('shape'); near and k.L.__setitem__('shape', near)
    return fr
def moves(name, f, level): return sh.thin(made(name, f, level) if name[:5] in ('hold_', 'rise_') or 'imp' in name and name not in MORE else calm(made(name, f, level)), 44 if 'beekeeper' in name else 30 if 'hellhound' in name else 16 if f == 'right' else 22)
def made(name, f, level):
    w, _, kind = name.partition('_'); ms.wear(level); heads(level)
    if name == 'hold_beekeeperout':                  # the nest while its bees are out
        START['out'] = 1
        try: return sh.hold('beekeeper', f, level)
        finally: START['out'] = 0
    if name in ALONE: return ALONE[name](f, level)
    if name == 'up_imp': return []
    if w in ('hold', 'up', 'tail'): return dict(hold=sh.hold, up=sh.raised, tail=sh.struck_behind)[w](kind, f, level)
    if name in MORE: g, back, empty = MORE[name]; fr = deed(g, kind, f, level, back, empty=empty is True, cut=empty == 'cut'); return behind(fr) if f == 'down' and kind == 'berserker' else fr
    if w == 'light' and kind in LIGHT: fr = sh.played(LIGHT[kind], kind.replace('red', ''), f, level); fr = twice(fr) if kind == 'berserkerred' else fr; return behind(fr) if f == 'down' and kind[:9] == 'berserker' else fr
    return []
