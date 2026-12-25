# bone_moves.py: the bone in his teeth for game.py (sharp.py: Gnawed Sharp's lights, Buried's heavies). the body is drawn without it; layers bone0 .. bone3 are the bone blunt, chipped,
# sharp and broken to a stump, its smear with it, only the px it changes. level 3 is a rope of vertebrae that hangs by its own weight. what comes out of the ground: grave_moves.py
from game import *
import bone as B, sharp, base_moves as base
from bone import BK, P
NAMES = ('idle', 'walk', 'run', 'dash', 'land', 'halt', 'hurt', 'tired', 'swing1', 'swing1_end', 'swing2', 'swing2_end', 'lunge', 'lunge_end', 'snap', 'mend', 'gnaw_in', 'gnaw', 'gnaw_end', 'bury', 'off', 'out', 'out_end', 'grip', 'tug1', 'tug2', 'tug3', 'heave', 'heave_end')
CELLS = 208, 104, 124                                # the rope swings wide: cell, his feet in it
class Nip(B.Beast):
    def __init__(s, c, x, y, level, dir): super().__init__(c, x, y, level, dir); s.low = 60; s.az = s.home()      # all of it is seen: it hangs before him, lower than his feet; only the ground he drives it into cuts it (bury)
    def home(s): return B.AZ0[s.level - 1] if s.dir == 'right' or s.level == 3 else 64      # from the front and behind he carries it crosswise, straight ahead it hid behind him
    def settle(s, n=7):
        if s.dir == 'right' or s.level == 3: yield from super().settle(n); return
        s.az = (s.az + 180) % 360 - 180; s.el = (s.el + 180) % 360 - 180; yield from s.play(BK(s.rest, n, s.home(), B.EL0[s.level - 1], how='both', lift=0, roll=0, slack=1)); s.calm = True
    def lean(s):                                     # ahead is down or up the screen: there it is seen longer than the puppet's flat eye would have it
        return 0 if s.dir == 'right' else (-34 if s.dir == 'down' else 34) * abs(math.cos(math.radians(s.el))) * math.cos(math.radians(s.az))
    def tick(s): e = s.el; s.el = e + s.lean(); super().tick(); s.el = e
    def px(s):
        e = s.el; s.el = e + s.lean()
        try: return super().px()
        finally: s.el = e
def shot(me):                                        # (behind him, before him) as he holds it now, bone.py Bone.draw
    if not me.held or me.level == 3 and not me.ch: return (), ()
    q = me.px(); side = me.dir == 'right'; cut = -3 if me.level == 3 or me.dir == 'down' else 1.2; near, far = me.smearpx(); e = 'k' if me.level == 1 else 'w'; g, h = me.ghostpx() if me.level == 3 else ({}, {})
    if not side and me.level < 3 and me.way and max(w[3][0] for w in me.way) - min(w[3][0] for w in me.way) < .35: near = far = {}      # straight ahead it would be a stick on his head
    q = {p: v for p, v in q.items() if p[1] < me.low}; under = {**(B.rim(far, e) if far else {}), **(ink(h) if h else {}), **{p: c for p, (c, z) in q.items() if z < cut}}
    over = {**(ink(g) if g else {}), **(B.rim(near, e) if near else {}), **{p: c for p, (c, z) in q.items() if z >= cut}}
    if side and not me.hop and abs(me.p.spin) < 30: over.update(me.fangs())
    up = round(me.lift); return tuple(tuple(sorted(((x, y + up), c) for (x, y), c in q.items())) for q in (under, over))      # the game lifts him and what he carries
def wear(level, st, f, pose):                        # own: from behind on another level's body, where his own level's would be: past that the bone is seen, it lies on what the bigger back has more
    if f != 'up' or COAT <= level: return None, None
    return None, lambda px, F, S, dep: px.update(own=frozenset(beast.cell_(f, level, pose, F.i)[0]))
def pieces(px):
    left = set(px)
    while left:
        part = [left.pop()]
        for x, y in part: near = {(x + a, y + b) for a in (-1, 0, 1) for b in (-1, 0, 1)} & left; left -= near; part += near
        yield part
def ends(q, px, own):                                # what of the bone shows past his own level's body q, on the bigger one px. the end of a bone that points ahead looked out over his head, so it looks out over the higher back; a tip no bigger than a claw all inside of him would be a fleck there: hidden
    out = {}; top = lambda g: {x: min(b for a, b in g if a == x) for x in {a for a, _ in g}}; high, was = top(px), top(own); ahead = q and max(a for a, _ in q) - min(a for a, _ in q) < 17
    for part in pieces([p for p in q if p not in own]):
        inside = sum(p in px for p in part) / len(part); X = [a for a, _ in part]; low = max(b for _, b in part)
        if ahead and -4 < min(X) < 4 and low < -10 and len(part) > 5: up = max(0, round(sum(was.get(x, 0) - high.get(x, 0) for x in X) / len(X))); out.update({(x, y - up): c for (x, y), c in q.items() if min(X) <= x <= max(X) and y <= low + up and (x, y - up) not in px})
        elif inside <= .8 or len(part) > 13: out.update({p: q[p] for p in part})
    return out
def finish(px, k, f, level, at):
    own = px.get('own'); px = {q: c for q, c in px.items() if q != 'own'}; out = {'': px}
    for n, (under, over) in k.kit[1]: out.update(split(f'bone{n}', {q: c for q, c in {**(ends(dict(under), px, own) if own else {q: c for q, c in under if q not in px}), **dict(over)}.items() if px.get(q) != c}))
    return out
WEAR['bone'], FINISH['bone'] = wear, finish
def film(level, f, st, *parts):                      # his picked blows run through one after the other, by one actor: the frames of each part
    ends = []; n = [0]
    def s(me):
        me.st = st; me.settled = me.az, me.el
        for _ in range(12): me.tick()                # it hangs still before he begins
        for p in parts:
            for _ in p(me): n[0] += 1; yield
            ends.append(n[0])
    fr = filmed(Nip, level, s, f, lambda me: (me.st, shot(me)), x=40); a = [0, *ends]; return [fr[i:j] for i, j in zip(a, a[1:])]
def carried(name, level, f):                         # moves of the body alone, the bone as he holds it; at level 3 it swings on, so walk and run are three rounds long
    src = [copy.copy(k) for k in base.moves(name, f, level)]; loop = name in ('idle', 'walk', 'run', 'tired'); src = [copy.copy(k) for _ in range(3 if level == 3 and name in ('walk', 'run') else 1) for k in src]; runs = []
    for k in src: k.pose = Pose(k.pose); k.pose.jaw = max(k.pose.jaw, .3); k.pose.head = tuple(a + b for a, b in zip(k.pose.head, (0, .5, -1.5)))
    steps = sum(max(1, k.ticks // 2) for k in src); lit = 14 / .45 * max(1, round(steps * .45 / 14)) / steps      # the glint that runs down the spine comes round with the move
    for st in range(4):
        c = Stage(176, 100); me = Nip(c, 60, 62, level, f); me.st = st; beast.DRY = []; got = []; t = 0; g = dict(right=(1, 0), down=(0, 1), up=(0, -1))[f]
        for r in range(3 if loop and steps < 60 else 2 if loop else 1):
            got = []
            for k in src if loop or r else [src[0]] * 12 + src:
                me.p, me.breath, me.lift, me.calm = k.pose, k.breath, k.lift, False; m = max(1, k.ticks // 2)
                for _ in range(m): me.x += k.go / m * g[0]; me.y += k.go / m * g[1]; c.t = t = t + 1; c.t = t * lit; me.tick()
                got.append((st, shot(me)))
        beast.DRY = None; runs.append(got[-len(src):])
    for k, q in zip(src, zip(*runs)): k.kit = ('bone', q)
    return src
hit = lambda f: None
GRIP = P(tilt=-6, squat=6, chest=(0, -4, -2), head=(0, -1, -3), rh=(9, 14, 2), lh=(9, 15, 2), rf=(7, -2, 0), lf=(7, 0, 0), jaw=.4, mane=1.8, tail=(3, 0))
HANG = 13
def hang(me):                                        # level 3: back in his stand the spine swings out before the move is over, else it jumps half its length to where the stand has it
    if me.level < 3: return
    for i in range(HANG): k = min(1, (i + 1) / 5); me.drag, me.tow = .86 - .34 * k, .1 * k; yield
def settle(me): yield from me.settle(7); yield from hang(me)
def lunge(me): yield from B.lunge(me, hit, *((16, 5, 2) if me.level == 1 else (40, 6, 5)), land=False)
def snap(me): yield from me.play(BK(B.LANDED, 2, 0, -34)); me.st = 3; yield from me.play(BK(B.LANDED, 6, 0, -20))
def gnawing(me, n):                                  # bone.py gnaw, its even jerks of ten frames round
    for i in range(n):
        q = i % 5; w = Pose(B.GNAW); w.head = (1.5 * (1 if i % 10 < 5 else -1), 1 + (2 if q < 2 else -1), -4 + (2 if q < 2 else 0)); w.jaw = 1 if q < 2 else .3; w.pitch = 15 if q > 1 else 0; me.p = me.p.mix(w, .6); yield
def gnaw_in(me): yield from me.play(BK(B.GNAW, 7, 14, 0, 0, 'both', roll=0, slack=0 if me.level < 3 else .25)); yield from gnawing(me, 10)
def bury(me): me.low = 7 if me.dir == 'right' else 60; yield from me.play(BK(B.REAR, 6, 0, 70 if me.level < 3 else 120, 0, 'both', roll=0, slack=0), BK(B.SLAM, 3, 0, -82, 2, 'into', slack=0)); me.held = False; me.loose = 'in'; me.rest = Pose(); yield from B.digs(me, 4)
def away(me): me.held = False; me.loose = 'in'; me.rest = Pose(); me.p = Pose(B.DIG); yield from ()
def has(me, el): me.held = True; me.loose = None; me.rest = B.CARRY; me.ch = None; me.st = 0; me.az, me.el, me.slack, me.roll = 0, el, 0, 0
def off(me): away(me); me.p = Pose(B.DIG2); yield from B.off_(me, 8); yield from me.play(BK(P(), 4, how='both'))
def out(me): me.low = 7 if me.dir == 'right' else 60; me.held = False; me.loose = 'in'; me.p = Pose(); yield from me.play(BK(P(B.DIG, jaw=.6), 5, how='both')); has(me, -30); yield from me.play(BK(B.REAR, 5, 0, 60 if me.level < 3 else 100, 0, 'out'))
def grip(me): me.held = False; me.loose = 'in'; me.p = Pose(B.DIG2); yield from me.play(BK(P(B.DIG, jaw=.6), 5, how='both'))
def tug(me):
    for k in range(2): yield from me.play(BK(P(GRIP, tilt=-6 - 7 * k, look=8 * (k % 2)), 3, go=-1.2, how='both'))
def heave(me): has(me, 0); l = me.level; yield from me.play(BK(B.REAR, 8, 0, 125 if l < 3 else 108, -8, 'both'), BK(B.REAR, 3 + (l == 3), 0, 132 if l < 3 else 114), BK(B.SLAM, 5, 0, -30 if l < 3 else -12, 4, 'into', True, 'into'), BK(B.SLAM, 6, 0, -30 if l < 3 else -12))
RUNS = [(('swing1', 'swing1_end'), (lambda me: B.side1(me, hit, 5, 6), settle)), (('swing1', 'swing2', 'swing2_end'), (lambda me: B.side1(me, hit, 5, 6), lambda me: B.side2(me, hit, 3, 5), settle)),
    (('lunge', 'lunge_end'), (lunge, lambda me: chain_(me.play(BK(B.LANDED, 4, 0, -10, 4), BK(me.rest, 5, me.home(), B.EL0[me.level - 1], how='both', slack=1)), hang(me)))), (('lunge', 'snap', 'mend'), (lunge, snap, lambda me: chain_(B.mend(me), settle(me)))),
    (('gnaw_in', 'gnaw', 'gnaw_end'), (gnaw_in, lambda me: gnawing(me, 10), settle)), (('bury', 'off'), (bury, off)), (('out', 'out_end'), (out, lambda me: (setattr(me, 'low', 60), settle(me))[1])), (('grip', 'tug1', 'tug2', 'tug3', 'heave', 'heave_end'), (grip, tug, tug, tug, heave, settle))]
def chain_(*g):
    for q in g: yield from q
@functools.lru_cache(maxsize=None)
def ran(i, level, f):
    names, parts = RUNS[i]; states = (2,) if names[0] == 'lunge' else (0,) if names[0] in ('out', 'grip') else (0, 1, 2); runs = []
    for st in states: random.seed(5); runs.append(film(level, f, st, *parts))
    out = {}
    for j, n in enumerate(names):
        fr = runs[0][j]
        for i_, k in enumerate(fr): k.kit = ('bone', tuple({r[j][i_].kit[0]: r[j][i_].kit[1] for r in runs}.items()))
        out[n] = fr
    return out
HIT = dict(swing1=8, swing2=7, lunge=8, bury=8, heave=15)      # the frame it lands
def moves(name, f, level):
    if name in NAMES[:8]: return carried(name, level, f)
    if name[:3] == 'tug' and int(name[3]) > level: return []
    i = next(i for i, (n, _) in enumerate(RUNS) if name in n and (name != 'swing1' or i == 0) and (name != 'lunge' or i == 2)); fr = ran(i, level, f)[name]
    if name in HIT: fr[min(len(fr) - 1, HIT[name] + (name == 'heave' and level == 3))].hit = name
    return fr
def prove():                                         # body and bone laid together against the picked actor's own draw, facing right
    with get_context('fork').Pool(int(os.environ.get('N', 6))) as p: print('\n'.join(p.map(proved, [(l, i, st) for l in (1, 2, 3) for i, st in ((1, 0), (1, 2), (3, 2), (7, 0))])))
class Eye:                                           # stands in for the screen: keeps what is put on it, in its order
    def __init__(s): s.got = []
    def put(s, c, x, y, z=0, **k): s.got.append((y + z, len(s.got), k.get('lift', 0), c.px))
    def flat(s, *a, **k): pass
def proved(q):
    l, i, st = q; names, parts = RUNS[i]; mine = [(n, k) for n in names for k in ran(i, l, 'right')[n]] if names[0] != 'swing1' or i == 1 else []; c = Stage(176, 100); me = B.Beast(c, 40, 62, l); me.st = st; random.seed(5); off_ = []; me.cell()
    def go():
        for _ in range(12): me.tick()
        for p in parts: yield from p(me)
    for (n, k), _ in zip(mine, go()):
        me.tick(); e = Eye(); me.draw(e); live = {}
        for _, _, up, px in sorted(e.got, key=lambda g: g[:2]): live.update({(x, y - round(up)): v for (x, y), v in px.items()})
        c.t += 1; b, _ = one((*k.key('right', l)[:2], k.pose, k.breath, k.cl, k.kit)); L = finish(b, k, 'right', l, {}); a = {**{(x, y - k.lift): v for (x, y), v in {**L[''], **L.get(f'bone{me.st}', {}), **L.get(f'bone{me.st}b', {})}.items()}}
        off_.append((sum(live.get(p) != a.get(p) for p in {*live, *a}), n))
    return f'{names[0]} .. level {l} state {st}: {len(off_)} frames, px off: middle {sorted(off_)[len(off_) // 2][0]}, worst {max(off_)}'
