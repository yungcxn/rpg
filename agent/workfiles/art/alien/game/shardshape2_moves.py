# shardshape2_moves.py: eight more of what he has learnt, as shardshape_moves.py (layers, marks, numbers and hold_ light_ up_ tail_ as there), the thing of each scene in shape_a c d f.py
#   KINDS  butcher sackman lumberjack cowboy gunslinger wolf vulture cursed. up_ and tail_ one picture each, as in shardshape_moves.py
#   a heavy whose middle is as long as the player or a foe makes it comes in parts, each begins on the picture where the one before ends:
#   butcher     heavy_ he throws, hit hook: the hook flies (hook_at), he stands on the last frame | haul_ somebody is on it: in he comes, the horns close, hit heavy | miss_ nobody: he hauls it home, 24 frames bare
#   sackman     heavy_ he draws back, hit spin | spin_ (right only, every side takes it: SPIN) one round of 12 frames of 30 degrees, layers uband and band: its way behind and before him | stop_ somebody does not give way:
#               the blade stands in him, hit heavy, torn out, hit open: he stands open from there on; nobody in the way: stop_ from open on
#   lumberjack  heavy_ he sets it on the turf, hit saw: it runs by itself (sawn, in shardfx2_moves.py), he goes back to rest with bare hands; home it comes as a school (homing), then the rule closing in his hand
#   cowboy      heavy_ the wheel is set down ahead of him | spin_ 8 frames, over and over, it spins on the spot and throws clods behind him (clod_at), 38 frames at most | go_ heavy again or the 38 are over: it has him away, 60 px, hit go to hit stop
#   gunslinger  heavy_ he aims, hit ball: the ball is out (ball_at), he waits on the last frame, gun up | strike_ he strikes it as it comes back, hit ball, and waits again on the same frame | miss_ too late, hit hurt: it has him, 12 frames open, then rest_ | rest_ it is gone: he lowers it
#   wolf        heavy_ the paw goes up, hit wolf: the second wolf runs home (wolf_at), he waits on the last frame | strike_ it is in his paw, or there was none: down it comes, hit heavy
#   vulture     heavy_ held: down with his fist, up it is thrown, hit bird: the bird is in the sky (hunts), he walks bare | home_ let go, or stamina gone: he holds out his fist, hit home 13 frames on: it is there and closes in his hand
#   cursed      heavy_ crouched, the blade bared a hand wide, hit step: one step of 112 px in 10 frames through all of them, the blade comes round to its sheath, hit click: it is home, they fall. layer ushape: the sheath, mark mouth: its mouth (glint)
# what flies, lies or stands by itself: shardfx2_moves.py
from game import *
import scene, random, functools, mob, shard, metal_scale as ms, shard_moves as sm, shardshape_moves as sh
import shape_a as sa_, shape_c as sc_, shape_d as sd_
from shard import P, G, Key, out_
SH, F_ = shard.SHAPES, ms.FORMS
FLAT = [1.0]                                         # a wheel that rolls toward us or away is seen from its tread: how wide it still is
SIDE = ['right']                                     # which side he is seen from while a thing is drawn: from the front and behind it neither turns over nor is calmed, it follows his hand all the way
_calm = ms.calm
def calm(ang, k, more=0): return _calm(ang, k, more) if SIDE[0] == 'right' else ang
def build(parts, at, ang, k, t, hot=False, dots=()):
    if SIDE[0] == 'right': return ms.build(parts, at, ang, k, t, hot, dots)
    fl = (-1 if SIDE[0] == 'down' else 1) * FLAT[0]; flat = lambda g: dict(g, pts=[(x, y * fl) for x, y in g['pts']], base=(g['base'][0], g['base'][1] * fl), to=g['to'] * fl); a = math.radians(ang)
    px = ms.build([flat(g) for g in parts], at, ang, k, t, hot) if math.cos(a) >= -.05 else ms.build([dict(g, pts=[(x, -y) for x, y in g['pts']], base=(g['base'][0], -g['base'][1]), to=-g['to']) for g in map(flat, parts)], at, ang, k, t, hot)
    for p, q, c in dots: q *= fl; px[round(at[0] + k * (p * math.cos(a) - q * math.sin(a))), round(at[1] + k * (p * math.sin(a) + q * math.cos(a)))] = c
    return px
for _m in (sc_, sd_): _m.build, _m.calm = build, calm
def learnt(kind, name):                              # the scene's thing under the mob's name, drawn for the side he is seen from
    f = F_[name]
    def g(m, at, ang, k, t, hot):
        me = m.c.me; SIDE[0] = me.side_; FLAT[0] = lerp(1, .5, min(1, me.deedk)) if kind == 'cowboy' and me.side_ != 'right' else 1.0; w = math.radians(ang); r = PUSH.get(kind, {}).get(me.side_, 0) * me.deedk * max(0, min(1, (-math.sin(w) - .82) / .14))
        try: return f(m, (at[0] + r * math.cos(w), at[1] + r * math.sin(w)), ang, k, getattr(m, 'still_', None) or (t if kind in TURNS or hot else t // 3 * 3), hot)
        finally: SIDE[0] = 'right'; FLAT[0] = 1.0
    SH[kind], F_[kind] = SH[name], g
PUSH = dict(horns=dict(up=8), cowboy=dict(up=8))                         # px a thing is held farther out as it strikes, so that he does not hide it; only while it points away from us, else it would hang loose of his hand
TURNS = ('lumberjack', 'cowboy')              # what of it runs by itself needs every frame
# ---- two that are drawn anew for the front and behind
poly = ms.poly
BEAK = {(1, 0): (-4.5, -30), (1, 3): (0, -11), (1, 4): (0, -7), (1, 5): (-4, -25.5), (2, 0): (11, -36), (2, 3): (1, -48), (2, 4): (1, -41), (2, 5): (8, -32)}      # of the mob's own frames, by row and column
@functools.lru_cache(maxsize=None)
def smaller(row, col, k):                            # the mob's own frame, k times as big: of each 4 x 4 places in a px what is there most, colours before lines; its beak in the yellow of the picked one
    src = mob.pose('vulture', col, row).px; out = {}; N = [(i / 4 - .375, j / 4 - .375) for i in range(4) for j in range(4)]; (x0, x1), (y0, y1) = ((min(v) * k, max(v) * k) for v in zip(*src)); bx, by = BEAK[row, col]
    for x in range(math.floor(x0) - 1, math.ceil(x1) + 2):
        for y in range(math.floor(y0) - 1, math.ceil(y1) + 2):
            v = [src.get((round((x + i) / k), round((y + j) / k))) for i, j in N]
            if v.count(None) <= 8: out[x, y] = max((c for c in v if c), key=lambda c: v.count(c) * (1 if c == 'k' else 1.5))
    return ink(out), {q for q, c in out.items() if c != 'k' and math.dist(q, (bx * k, by * k)) < 3.2 * k}
PERCH = .74, .84, 1                                  # its size a level
def perched(m, at, ang, k, t, hot):                  # seen from the front or behind the bird on his fist is the mob's own, upright beside him: it rears with its wings up, stoops the way he looks past his shoulder, hacks
    me = m.c.me; d = me.deedk; up = me.side_ == 'up'; o = 1 if up else -1; lift = getattr(m, 'wings_', None); s = 0 if lift is not None else d * max(0, min(1, (me.ang + 20) / 45)); w = d * max(0, min(1, -me.ang / 70)) if lift is None else lift
    col = 5 if me.callk > .5 else (3 if 0 < lift < .4 else 5 if lift else 0) if lift is not None else 4 if me.smearing else 3 if s > .5 else 5 if w > .45 else 0
    px, beak = smaller(2 if up else 1, col, PERCH[m.level - 1] * k / ms.SIZE[m.level - 1]); px = ms.cast(px, m.level, t); px.update({q: 's' for q in beak if px.get(q) not in (None, 'k')})
    X, Y = round(lerp(at[0] + o * 3, o * (14 + 3 * m.level), d)), round(at[1] + 9 - 3 * d + (o * -7 if not up else -3) * s - 3 * w); return {(x + X, y + Y): c for (x, y), c in px.items()}
def rod(me):                                         # which way the hilt looks; the sheath lies behind it
    if me.side_ == 'right': return sa_.SLANT + (0 if me.c.metal.drawn else round(me.ang * .1) * 3)
    a, b = (64, 84) if me.side_ == 'down' else (-114, getattr(me.c.metal, 'aside', -98)); return lerp(a, b, round(me.deedk * 4) / 4)      # in few steps: a picture each
def sheath(m, at):                                   # shape_a's sheath_, for the three sides: seen from the front or behind it is foreshortened
    me = m.c.me; k = ms.SIZE[m.level - 1]; fl = 1 if me.side_ == 'right' else .66; a = rod(me); q = at
    if getattr(m, 'split_', 0): t = 30      # in a deed its light stands: one picture, moved
    else: t = m.c.t // 3 * 3
    slit = m.slit and max(2, 3 * round(m.slit / 3))
    if m.drawn: q = (3 + me.p.lean * 12, -9 + me.p.sink * .7) if me.side_ == 'right' else (-10 if me.side_ == 'down' else 10, -10 + me.p.sink * .5)
    else: q = sa_.on(q, a, -1 - slit * fl)
    n = 10; w = lambda i: 2.6 - .9 * (i / n) ** 3; mid = [(-34 * i / n * fl, (-6 if me.side_ != 'up' else 6) * (i / n) ** 2 * fl) for i in range(n + 1)]; fl_ = sa_.side(a)
    o = ms.build([poly(*[(x, y - w(i)) for i, (x, y) in enumerate(mid)], *[(x, y + w(i)) for i, (x, y) in reversed(list(enumerate(mid)))], base=(-34 * fl, 0))], tuple(map(round, q)), a, k, t)
    q = tuple(map(round, q))
    for i in range(n): sa_.edge(o, q, a, k, (mid[i][0], mid[i][1] - w(i) + .4), (mid[i + 1][0], mid[i + 1][1] - w(i) + .6), 'y', fl_)
    for x in (-1, -9 * fl, -11 * fl): sa_.edge(o, q, a, k, (x, -2.4), (x, 2.2), 's' if x == -1 else 'r', fl_)
    if slit and not m.drawn: o.update(ink({tuple(round(v) for v in sa_.on(q, a, j / 2, p)): 'W' if p else 'y' for j in range(round(2 * slit * fl) + 3) for p in (-1, 0, 1)}))
    return o
def sword(m, at, ang, k, t, hot):                    # the hilt in his hand or the bare blade (shape_a f_sheath); held, its sheath under it
    me = m.c.me; m.drawn = getattr(m, 'drawn', 0); m.slit = getattr(m, 'slit', 0); right = me.side_ == 'right'; at = tuple(map(round, at)); sway = t // 12 * 12 if getattr(m, 'split_', 0) else t; t = 30 if getattr(m, 'split_', 0) else t; ang = round(ang / 4) * 4
    if m.drawn:
        was = m.long if hasattr(m, 'long') else 1; m.long = was * (1 if right else lerp(1, .7, abs(math.sin(math.radians(ang)))))
        try: return sa_.FORMS['cursed_b'](m, at, ang, k, t, hot)
        finally: m.long = was
    a = rod(me); fl = 1 if right else .74; side = sa_.side(a); o = ms.build([poly((-1, -4.4), (2, -4.4), (2, 4.4), (-1, 4.4), tone='s'), poly((2, -1.6), (15 * fl, -2), (15 * fl, 1.6), (2, 1.6), tone='n')], at, a, k, t)
    for i in range(4 if right else 3): sa_.edge(o, at, a, k, (4 + 3 * i, -1), (6 + 3 * i, 1), 'r', side)
    return {**({} if getattr(m, 'split_', 0) else sheath(m, at)), **sa_.cord(sa_.on(at, a, 14 * k * fl), sway, 8 if right else 6), **o}
bird_ = sd_.F_['vulture_a'][0]; sa_.FORMS['cursed_b'].__name__; F_['bird_a'] = lambda m, *a: bird_(m, *a) if m.c.me.side_ == 'right' else perched(m, *a); SH['bird_a'] = shard.shp((24, 0, 0, 0, sc_.B)); F_['sword_b'] = sword; SH['sword_b'] = SH['cursed_b']
IS = dict(butcher='butcher_a', horns='butcher_h', sackman='sackman_a', lumberjack='lumberjack_a', cowboy='cowboy_b', gunslinger='gunslinger_b', wolf='wolf_a', vulture='bird_a', cursed='sword_b')
for _n in ('gunslinger_b', 'wolf_a'): SH[_n] = shard.shp((sd_.F_[_n][1], 0, 0, 0, sc_.B)); F_[_n] = sd_.F_[_n][0]
for _k, _n in IS.items(): learnt(_k, _n)
KINDS = ('butcher', 'sackman', 'lumberjack', 'cowboy', 'gunslinger', 'wolf', 'vulture', 'cursed')
for _k in ('butcher', 'sackman', 'lumberjack', 'cowboy', 'wolf', 'vulture'): sh.BACK[f'light_{_k}'] = 2, .1      # home more slowly: seen from the front it turned 30 degrees a frame
# ---- the lights: where the blow begins and ends, degrees, and how big (the scenes' own)
ARC = dict(butcher=(60, -40), sackman=(-128, 16), lumberjack=(-60, 24), cowboy=(-50, 14), gunslinger=(66, -30), wolf=(-90, 14), vulture=(-78, 30))
FRONT = dict(gunslinger=(-100, 8), butcher=(-95, 25))                   # seen from the front or behind it comes in from his outer side: round under it would cross his face
def upward(me):                                      # the gun's blow, as shard.blow, but it is taken down before him and up again: over his head it was whirled 48 degrees a frame
    m = me.c.metal; a0, a1 = (ARC if me.side() else FRONT)['gunslinger']; pre = sd_.WAIT((0, -13), -.3, 3); hit_ = out_((20, -14), 0, 34); D = shard.hx(hit_) - shard.hx(pre) + 9; N = shard.need(D, 3); yield from me.play(Key(pre, 8, -3, 'both', ang=a0)); x = me.x; m.olda = a0
    for i, t in enumerate(shard.struck_in(D, N)): me.p = pre.mix(hit_, t); me.ang = lerp(a0, a1, t); me.smearing = i > 0 or t > .2; me.x = x + 9 * t; yield
    me.smearing = False; yield from me.play(Key(hit_, 3, 1, ang=a1 + (a1 - a0) * .06)); yield from me.play(Key(me.rest, 6, how='both', ang=me.restang))
def light(kind):
    if kind == 'gunslinger': return upward
    def g(me): yield from shard.blow(me, me.c.metal, *(ARC if me.side() else {**ARC, **FRONT})[kind], go=6, key=None)
    return g
def cue(me, word): me.cues.append((me.c.t, word))      # this frame's hit, and where a deed is cut into its parts
class Sheathed(sh.Turning):                          # the sheath hangs behind him, whatever his hand does
    def draw(s, sc):
        m = s.c.metal; m.split_ = 1; super().draw(sc); w = sc.who; sc.who = 'ushape'; a = math.radians(s.turned_()); r = 1 + (s.level == 3) * 2; m.vis > .5 and sc.put(Cell(sheath(m, (s.at[0] + math.cos(a) * r, s.at[1] + math.sin(a) * r)), True), s.x, s.y, lift=s.lift, shadow=False, z=.4); sc.who = w
def deed(g, kind, f, level, back=None, swing=.13, cls=sh.Turning):
    """the whole of it from rest to rest, and its cues {word: frame}"""
    got = []
    def mk(*a): me = sh.maker(kind, True)(*a); me.__class__ = cls; me.sets = False; me.swing = swing; me.cues = []; got.append(me); return me
    def marks(me):
        m = me.c.metal; M = sm_marks(me); a = math.radians(me.turned_())
        if not m.hide and m.vis > .5: M['end'] = round(me.at[0] + math.cos(a) * m.len()), round(me.at[1] + math.sin(a) * m.len() - me.lift)
        if cls is Sheathed: M['mouth'] = tuple(round(v) for v in me.at)
        return M
    def num(me, recs, aside): return (*sm_numbers(me, recs, aside), f'reach {16 + me.c.metal.len():.0f} 14')
    sm_numbers, sm_marks, sm_part = sm.numbers, sm.marks, sm.part; sm.numbers, sm.marks, sm.part = num, marks, lambda r, me: r.who if r.who == 'ushape' else sm_part(r, me)
    try: fr = sm.acted((g,), level, f, mk=mk, hits=False, back=back)
    finally: sm.numbers, sm.marks, sm.part = sm_numbers, sm_marks, sm_part
    T0 = sm.START + 24 + sm.WARM; C = {}
    for t, w in got[0].cues: C.setdefault(w, t - T0)
    return fr, C
def hit(fr, i, word): fr[i].hit = word; return fr
def bare(k): return {n: px for n, px in k.L.items() if n != 'shape'}
def homeward(me, n=8):                               # back to rest with an empty hand: what he holds closes in it by the rule closing (shardfx_moves.py), numbers: closes <how far>, of hold_<mob> on the mark hand; what it was before goes to pieces, parts <how much is left>, of the last picture with a shape
    me.ending = True; cue(me, 'homeward'); yield from me.settle(n)
def homed(fr, i, parts=True, late=2):                # from frame i on no thing is in the pictures
    for j, k in enumerate(fr[i:]): k.L.pop('shape', None); g = [f'parts {.7 - .3 * j:.1f}'] if parts and j < 3 else []; c = (j - late + 1) * .2; k.num = (*(n for n in k.num if n[:5] != 'shape'), *g, *([f'closes {min(1, c):.1f}'] if c > 0 else []))
    return fr
# ---- butcher: the hook goes straight out; the first on its line comes in, onto two horns. nobody: it falls in the grass and he hauls it home
def butcher(catch):
    def g(me):
        m = me.c.metal; yield from me.play(Key(sc_.BK, 8, -5, 'both', ang=-118 if me.side() else -125)); me.smearing = True; yield from me.play(Key(out_((20, -14)), 2 if me.side() else 3, 9, 'snap', ang=-6, smear=True)); me.smearing = False; m.hide = True; m.vis = 0; cue(me, 'hook'); yield
        cue(me, 'flies'); yield
        cue(me, 'on'); p0 = me.p
        if not catch:                                # it falls, he heaves it in, twice, hand over hand; it closes in his fist by the pen's rule
            for i in range(4): me.p = p0.mix(P(sink=2, lean=.1, near=(19, -11), feet=((-8, 0), (7, 0)), hang=G(4)), (i + 1) / 4); yield
            LOW, BACK_ = P(sink=3, lean=.12, near=(20, -11), feet=((-8, 0), (7, 0)), hang=G(0)), P(sink=6, lean=-.3, near=(7, -12), head=(-2, 0), feet=((-9, 0), (8, 0)), hang=G(-26)); me.p = LOW; cue(me, 'pull')
            for i in range(12): me.p = LOW.mix(BACK_, EASE['both'](min(1, (i + 1) / 7)) if i < 8 else 1 - EASE['both']((i - 7) / 4)); yield
            cue(me, 'home'); yield from homeward(me, 8); return
        for i in range(3): me.p = p0.mix(P(sink=2, lean=.24, near=(23, -13), head=(4, -1), feet=((-7, 0), (8, 0)), hang=G(24)), (.7, 1, 1)[i]); yield      # it is on: the line pulls his arm out
        p0 = me.p; HAUL = P(sink=6, lean=-.36, near=(6, -15), far=(9, -10), head=(-3, 0), feet=((-10, 0), (9, 0)), hang=G(-34))
        for i in range(11):
            me.p = p0.mix(HAUL, EASE['out'](min(1, (i + 1) / 6)))
            if i == 6: cue(me, 'horns'); m.hide = False; m.vis = .01; m.name = m.was = 'horns'; m.now = m.a = m.b = SH['horns']; me.ang = 0
            yield
        yield from me.play(Key(out_((21, -11), .4), 2, 5, 'snap', ang=0, smear=True)); me.smearing = False; cue(me, 'heavy'); yield from me.play(Key(out_((22, -11), .4), 7, 0, 'out', ang=0)); yield from homeward(me, 8)
    return g
@functools.lru_cache(maxsize=None)
def butchers(f, level):
    a, C = deed(butcher(True), 'butcher', f, level); b, D = deed(butcher(False), 'butcher', f, level); hit(a, C['hook'], 'hook'); hit(a, C['heavy'], 'heavy')
    homed(a, C['homeward']); homed(b, D['homeward'], False); [k.L.pop('shape', None) for k in b[D['on']:]]
    return dict(heavy=a[:C['on']], haul=a[C['on']:], miss=again(b[D['on']:], D['pull'] - D['on'], D['home'] - D['on']))
# ---- sack man: round and round along the stick, until something does not give way
SPIN = dict(right=8, down=8, up=3)                   # the frame of spin_ he begins on, by the side he looked to; the first 4 stand 4 4 3 3 ticks
def draws_back(me): yield from me.play(Key(P(sink=4, lean=-.24, near=(2, -12), head=(-2, 0), hang=G(-30)), 9, -4, 'both', ang=dict(right=150, down=-85, up=-112)[me.dir])); cue(me, 'spin'); yield
def stuck(me):                                       # dead stop: the blade stands in him, the shock runs back into his arm; then it is torn out, back and down it goes, he hangs over it
    m = me.c.metal; me.p = out_((20, -13)); me.ang = 0; me.deedk = 1.0; m.hot = 3; cue(me, 'heavy'); yield from wait(3); m.still_ = 30
    for i in range(9): me.p = me.p.mix(P(sink=2, lean=-.2, near=(19, -14), head=(-3, 0), hang=G(20)), .3 if i < 6 else 0); yield
    yield from me.play(Key(P(sink=5, lean=-.34, near=(12, -9), head=(-2, 2), hang=G(-20)), 5, -13, 'out', ang=52)); cue(me, 'open'); me.p = P(sink=5, lean=-.34, near=(12, -9), head=(-2, 2), hang=G(-20)); yield
    for i in range(6): me.p = P(sink=5 + (i // 3 % 2), lean=-.34, near=(12, -9 + (i // 3 % 2)), head=(-2, 2 + (i // 3 % 2)), hang=G(-20)); yield
    me.ending = True; yield from me.settle(9)
def spun(level):
    k = ms.SIZE[level - 1]; c = Tape(); me = sm.make(c, 88.0, 50.0, level, 'right', 'sackman'); c.me = me; m = c.metal; m.hide = True; m.vis = 0; me.deed = True; me.deedk = 1.0; out = []; dirs = ('right', 'down', 'left', 'up')
    for i in range(24):
        th = i % 12 * 30; me.dir = dirs[(th + 45) % 360 // 90]; me.p = P(sink=2, near=(12, -12), far=(-10, -13), feet=((-4, 0), (4, 0)), hang=G(-20)); me.calm = False; c.step(); me.deedk = 1.0
        if i < 12: c.t += 1; continue
        L = laid(c.shoot(), sm.part, me); L.pop('shape', None); w0 = math.radians(th); ca, sa = math.cos(w0), math.sin(w0); q = F_['sackman_a'](m, (0, 0), 0, k, 6, True); near_, far_ = {}, {}; S = (5 * ca, -13 + 2 * sa); H = (13 * ca, -12 + 5.5 * sa)
        px = ink(ms.own_limb([(*S, 3), ((S[0] + H[0]) / 2, (S[1] + H[1]) / 2 + 1, 2.6), (*H, 2.4)])); px.update({(round(H[0] + x * ca - y * sa * .3), round(H[1] + x * sa * .42 + y * (.6 + .32 * abs(ca)))): v for (x, y), v in q.items()})
        for a in range(0, 128, 2):                   # its way: one band right behind the blade, white at its rim, torn to threads at its end
            w = math.radians(th - a - 6); e = a / 128
            for R in range(round(20 * k), round(47 * k)):
                X, Y = round(R * math.cos(w)), round(R * math.sin(w) * .42 - 12); r = R / k
                if (r - 20) / 26 < e * .8 or e > .7 and soft(a / 4, R * 1.1, 4) < (e - .6) * 1.8: continue
                (near_ if math.sin(w) > 0 else far_)[X, Y] = (a * .62 + R * .3, r > 43 - 3 * (1 - e) and e < .85)
        whole_ = {**far_, **near_}; band = ink({q: 'W' if whole_[q][1] else v for q, v in ms.plates({q: v[0] for q, v in whole_.items()}, i * 2, True).items()}); mine = lambda q: q in near_ or q not in far_ and any((q[0] + u, q[1] + v) in near_ for u, v in ((0, 1), (0, -1), (1, 0), (-1, 0)))
        L['ushape' if sa < -.1 else 'shape'] = px; L['uband'] = {q: v for q, v in band.items() if not mine(q) and (q not in px or sa >= -.1)}; L['band'] = {q: v for q, v in band.items() if mine(q) and q not in px}; [L.pop(n) for n in ('uband', 'band') if not L[n]]
        out.append(Frame(L, 2, dict(hand=(round(H[0]), round(H[1]))))); c.t += 1
    return out
@functools.lru_cache(maxsize=None)
def sackmans(f, level):
    a, C = deed(draws_back, 'sackman', f, level); a = hit(a, C['spin'], 'spin')[:C['spin'] + 1]; b, D = deed(stuck, 'sackman', f, level); b = hit(hit(b, D['heavy'], 'heavy'), D['open'], 'open')
    return dict(heavy=a, stop=again(b[D['heavy']:], D['open'] + 1, D['open'] + 7), spin=spun(level) if f == 'right' else [])
# ---- lumberjack: let go the saw runs, and nothing stops it but a tree
def lets_go(me):
    m = me.c.metal; m.busy = 1; yield from me.play(Key(P(sink=5, lean=-.2, near=(8, -8), hang=G(-20)), 8, -4, 'both', ang=-24 if me.side() else -95)); me.tremble = 1; yield from wait(3); me.tremble = 0; yield from me.play(Key(out_((20, -6), 1.6, 40), 2, 8, 'snap', ang=4, smear=True)); me.smearing = False
    m.hide = True; m.vis = 0; cue(me, 'saw'); yield; yield from wait(3); yield from me.play(Key(P(sink=2, near=(12, -14), hang=G(0)), 6, -4, 'both')); yield from homeward(me, 8)
@functools.lru_cache(maxsize=None)
def lumberjacks(f, level): a, C = deed(lets_go, 'lumberjack', f, level); hit(a, C['saw'], 'saw'); [k.L.pop('shape', None) for k in a[C['saw']:]]; return dict(heavy=a)
# ---- cowboy: the front wheel spins on the spot and throws the ground behind him; again, and it has him away
def burnout(me):
    m = me.c.metal; m.busy = 1; H = P(sink=5, lean=-.3, near=(14, -10), head=(-1, 1), feet=((-9, 0), (8, 0)), hang=G(-24)); yield from me.play(Key(H, 9, 15, 'both', ang=22)); cue(me, 'spin'); x = me.x
    for i in range(8): m.hot = 2; me.tremble = 1.1; me.x = x + .5 * (i % 2); me.p = H; yield
    me.tremble = 0; me.x = x; cue(me, 'go'); n = 0; me.smearing = True
    while me.x < x + 60: n += 1; me.x = min(x + 60, me.x + min(9 if n < 6 else 6, 3 + 3 * n) * min(1, (x + 60 - me.x) / 20 + .25)); m.hot = 3; me.p = me.p.mix(P(sink=5, lean=.44, near=(20, -11), head=(4, 1), feet=((-14, -1), (-6, 0)), hang=G(44)), .6); me.ang += (10 - me.ang) * .3; yield
    me.smearing = False; m.still_ = me.c.t; cue(me, 'stop'); yield from me.play(Key(P(sink=6, lean=-.26, near=(15, -10), feet=((-8, 0), (10, 0)), hang=G(-24)), 5, 4, 'out', ang=10)); m.busy = 0; me.ending = True; yield from me.settle(8)
@functools.lru_cache(maxsize=None)
def cowboys(f, level): a, C = deed(burnout, 'cowboy', f, level); hit(a, C['go'], 'go'); hit(a, C['stop'], 'stop'); return dict(heavy=a[:C['spin']], spin=a[C['spin']:C['go']], go=a[C['go']:])
def whips(me, a0, a1, to, go):                       # one blow of three frames after its wind up; the hand passes before him, never over his brow
    x1 = me.x; p0 = me.p; me.ang = a0
    for k in (.35, .8, 1): me.p = p0.mix(to, k); me.ang = lerp(a0, a1, k); me.smearing = True; me.x = x1 + go * k; yield
    me.smearing = False
# ---- gunslinger: one ball of hot iron off the stone and back; struck in time it goes out again, bigger; too late it has him
def shoots(miss):
    def g(me):
        m = me.c.metal; A = P(sink=2, lean=-.12, near=(12, -16), head=(-2, 0), hang=G(-16)); W_ = sd_.WAIT((11, -19), -.3, 4); HIT = out_((20, -14), 0, 34)
        yield from me.play(Key(A, 7, -3, 'both', ang=2)); cue(me, 'ball'); m.hot = 2; yield from me.play(Key(P(sink=3, lean=-.28, near=(9, -18), head=(-4, 0), hang=G(30)), 2, -3, 'out', ang=-14), Key(W_, 9, 0, 'both', ang=-64)); m.still_ = me.c.t; cue(me, 'waits')
        if miss: me.struck_ = me.c.t; p0 = me.p; H = P(lean=-.3, head=(-2, 1), tilt=-14, near=(5, -15), far=(8, -12), hang=dict(all=dict(drag=6))); yield from me.play(Key(H, 2, -5, 'snap'), Key(H, 5, -2), Key(W_, 5, 0, 'both')); cue(me, 'gone'); me.ending = True; yield from me.settle(9); return
        yield from whips(me, -64, 0, HIT, 5); cue(me, 'again'); yield from me.play(Key(HIT, 3, 0, ang=6), Key(W_, 8, -5, 'both', ang=-64)); cue(me, 'gone'); me.ending = True; yield from me.settle(9)
    return g
@functools.lru_cache(maxsize=None)
def gunslingers(f, level):
    a, C = deed(shoots(False), 'gunslinger', f, level, swing=.15); b, D = deed(shoots(True), 'gunslinger', f, level, swing=.15); hit(a, C['ball'], 'ball'); hit(a, C['again'], 'ball'); hit(b, D['waits'], 'hurt'); a[C['gone'] - 1].L = dict(a[C['waits'] - 1].L)
    return dict(heavy=a[:C['waits']], strike=a[C['waits']:C['gone']], rest=a[C['gone']:], miss=b[D['waits']:D['gone']])
# ---- wolf: the one that bit from behind runs home through all between them, then the paw comes down
def paw(me):
    m = me.c.metal; m.grip = 0; yield from me.play(Key(sd_.WAIT((11, -21), -.26, 4), 9, -5, 'both', ang=-62)); cue(me, 'wolf'); yield; cue(me, 'strike'); m.hot = 4; yield from whips(me, -62, 16, out_((20, -11), .4, 34), 7); m.grip = 1; cue(me, 'heavy'); m.still_ = me.c.t; yield from me.play(Key(out_((20, -11), .4, 34), 7, 0, ang=20)); m.still_ = None; m.grip = 0; me.ending = True; yield from me.settle(9)
@functools.lru_cache(maxsize=None)
def wolves(f, level): a, C = deed(paw, 'wolf', f, level); hit(a, C['wolf'], 'wolf'); hit(a, C['heavy'], 'heavy'); return dict(heavy=a[:C['strike']], strike=a[C['strike']:])
# ---- vulture: as long as heavy is down the bird is in the sky and hunts by itself; let go it comes home to his fist
def throws(me):
    m = me.c.metal; m.wings_ = 0; n = 0
    for _ in me.play(Key(sd_.WAIT((10, -10), -.1, 5), 6, -2, 'both', ang=10)): n += 1; m.wings_ = .7 * n / 6; yield
    m.hide = True; m.vis = 0; cue(me, 'bird'); yield from me.play(Key(P(sink=0, lean=-.2, near=(16, -24), far=(3, -8), head=(-3, -1), hang=G(-26)), 5, 2, 'out', ang=-70), Key(P(sink=1, near=(13, -12)), 9, 0, 'both')); me.ending = True; yield from me.settle(5)
def fist(me):
    m = me.c.metal; m.hide = True; m.vis = 0; H = P(sink=1, near=(15, -14)); yield from me.play(Key(H, 8, 0, 'both', ang=-20)); yield from wait(5); cue(me, 'home'); yield from me.play(Key(P(sink=3, near=(15, -11)), 3, 0, 'out', ang=-20)); yield from homeward(me, 8)
@functools.lru_cache(maxsize=None)
def vultures(f, level):
    a, C = deed(throws, 'vulture', f, level, swing=.17); b, D = deed(fist, 'vulture', f, level, swing=.17); hit(a, C['bird'], 'bird'); hit(b, D['home'], 'home'); [k.L.pop('shape', None) for k in (*a[C['bird']:], *b)]; return dict(heavy=a, home=homed(b, D['home'], False, 0))
# ---- cursed: the hilt in the belly; the blade bared, one step through all of them, and they fall as it goes home
def hilt(me):
    me.c.metal.aside = -68; H = out_((22, -13), .3, 34); yield from me.play(Key(P(sink=5, lean=-.16, near=(5, -8), head=(-2, 1), hang=G(-18)), 7, -4, 'both', ang=0)); yield from me.play(Key(H, 3, 15, 'snap', ang=-10, smear=True)); me.smearing = False; cue(me, 'light'); yield from me.play(Key(H, 5, 1)); me.ending = True; yield from me.settle(8)
STEP = 112, (6, 9, 11.8, 11.8, 11.8, 11.8, 11.8, 11.8, 11.5, 8)
def sheathes(me):
    m = me.c.metal; right = me.side(); A = P(sink=7, lean=.16, near=(10, -8), head=(1, 4), feet=((-9, 0), (6, 0)), hang=G(16)); yield from me.play(Key(A, 8, -5, 'both', ang=10)); yield from sa_.each(me.play(Key(A, 7)), sa_.ramp(m, 'slit', 0, 5, 6)); cue(me, 'glint'); yield from wait(3)
    m.drawn = 1; m.slit = 0; m.vis = m.new = 1; H = P(sink=5, lean=.5, near=(23, -9), head=(4, 2), feet=((-12, -1), (9, 0)), hang=G(44)); cue(me, 'step')
    for i, d in enumerate(STEP[1]): w = min(1, (i + 1) / 3); me.p = A.mix(H, w); me.ang = lerp(-10, -4, w); me.x += d * STEP[0] / sum(STEP[1]); yield
    yield from me.play(Key(P(sink=6, lean=.12, near=(20, -16), head=(1, 3), feet=((-10, 0), (8, 0)), hang=G(20)), 5, 2, 'out', ang=-62)); yield from wait(5); L_ = (1, .98, .94, .86, .74, .6, .55, .6); R = P(sink=5, lean=.02, near=(21, -13), head=(-1, 1), feet=((-9, 0), (8, 0)), hang=G(4)); cue(me, 'round')
    for i, l in enumerate(L_): me.p = me.p.mix(R, .3); me.ang = lerp(-62, 138 if right else -164, (i + 1) / 8); m.long = l; yield
    m.long = 1; m.drawn = 0; m.slit = 15; me.ang = 4; IN = P(sink=4, lean=.02, near=(12, -9), head=(0, 1), feet=((-8, 0), (7, 0))); yield from sa_.each(me.play(Key(IN, 9, 0, 'both', ang=2)), sa_.ramp(m, 'slit', 15, 4, 9)); yield from wait(5); m.slit = 0; B_ = P(sink=6, lean=.06, near=(10, -8), head=(0, 3)); me.p = me.p.mix(B_, .8); cue(me, 'click')
    yield from me.play(Key(B_, 8, ang=2)); me.ending = True; yield from me.settle(6)
@functools.lru_cache(maxsize=None)
def curseds(f, level): a, C = deed(sheathes, 'cursed', f, level, cls=Sheathed); hit(a, C['glint'], 'glint'); hit(a, C['step'], 'step'); hit(a, C['click'], 'click'); b, D = deed(hilt, 'cursed', f, level, back=(3, .12), swing=.17, cls=Sheathed); return dict(heavy=a, light=hit(b, D['light'], 'light'))
WHOLE = dict(vulture=vultures, cursed=curseds, gunslinger=gunslingers, wolf=wolves, cowboy=cowboys, lumberjack=lumberjacks, butcher=butchers, sackman=sackmans)
PARTS = dict(vulture=('heavy', 'home'), cursed=('heavy',), gunslinger=('heavy', 'strike', 'miss', 'rest'), wolf=('heavy', 'strike'), cowboy=('heavy', 'spin', 'go'), lumberjack=('heavy',), butcher=('heavy', 'haul', 'miss'), sackman=('heavy', 'spin', 'stop')); ONLY = dict(spin_sackman=('right',))
def thin(fr, most=60, share=.14):                    # a picture that differs from the last one shown by a small share of its px is that one: what eases home or stands takes a new one each second or third frame
    last = {}
    for k in fr:
        for n, px in k.L.items():
            o = last.get(n)
            if o and sum(px.get(q) != o.get(q) for q in {*px, *o}) <= min(most, share * len(px)): k.L[n] = o
            else: last[n] = px
    return fr
def again(fr, a, b, n=1): return [*fr[:b], *(Frame(dict(k.L), k.ticks, k.marks, k.go, k.lift, k.hit, k.num) for _ in range(n) for k in fr[a:b]), *fr[b:]]      # a stretch that comes n times more with the same pictures
THIN = dict(cursed=(80, .24), butcher=(80, .14), cowboy=(100, .16), gunslinger=(80, .14))      # of many pictures a few more px are let pass
def moves(name, f, level): return thin(made(name, f, level), *THIN.get(name.partition('_')[2], (60, .14))) if name[:4] != 'hold' else thin(made(name, f, level))
def made(name, f, level):
    w, _, kind = name.partition('_')
    if w in ('hold', 'up', 'tail'): return dict(hold=sh.hold, up=sh.raised, tail=sh.struck_behind)[w](kind, f, level)
    if w == 'light' and kind != 'cursed': return sh.played(light(kind), kind, f, level, 'light')
    return WHOLE[kind](f, level)[w]
NAMES = tuple(f'{w}_{k}' for k in KINDS for w in ('hold', 'light', *PARTS[k], 'up', 'tail'))
