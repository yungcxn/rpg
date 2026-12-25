# howl_moves.py: the Howl's moves for game.py (voice.py a, Full Chest). his chest, collar, ice and ribs swell with every breath, so the body itself is another one a breath: a move's name
# ends in the breaths he has in him, 0 .. MOST. a light that lands goes on in its _in (a breath more), one that misses in its _miss. fangs of breath are the smear; wave, rags, pipes, steam: code
from game import *
import types
import numpy as np
import voice as V, base_moves as base
from voice import FILL, BLAST, GROWL, GROWL2, LONG, SNAP_W, SNAP, SHUT, RAKE_W, RAKE_M, RAKE, LOW, TOSS_W, TOSS
MOST = {1: 2, 2: 3, 3: 3}; TURNS = {1: (0,), 2: (-2, -1, 0, 1, 2), 3: (-2, -1, 0, 1, 2)}; SIDE = {-2: '_farleft', -1: '_left', 0: '', 1: '_right', 2: '_farright'}      # his own left and right
LIGHT = ('snap', 'rake', 'toss')                     # the light he has at 0, 1, 2 breaths; full he goes on with the first two, level 3 rides his howl
EACH = ('idle', 'walk', 'run', 'dash', 'land', 'halt', 'hurt', 'tired', 'growl_in', 'growl', 'growl_end', 'rear', 'blast', 'blast_end')
NAMES = tuple(f'{n}{b}' for n in EACH for b in range(4)) + tuple(f'{n}{w}{b}' for b in range(4) for n in LIGHT for w in ('', '_in', '_miss')) + ('ride', 'ride_end') + tuple(f'breath{b}' for b in (1, 2, 3)) + tuple(f'howl{b}{s}' for b in (3, 2, 1) for s in SIDE.values()) + tuple(f'howl_on{b}' for b in (1, 2, 3)) + tuple(f'{n}{s}' for n in ('howl_end', 'bark') for s in SIDE.values()) + ('bark_end',)
BREATH = 14                                          # frames of the long howl a breath lasts
class Him(V.Beast):
    """the picked beast without what the game draws: steam, frost and wisps"""
    fangs = None
    def __init__(s, c, x, y, level, dir): super().__init__(c, x, y, level, dir=dir)
    def rest_breath(s): pass
    def ribbons(s, h, n=3, claws=3): q = along_blow(s, h, n, lambda h: V.Beast.ribbons(s, h, n, claws)); return q if s.dir == 'right' else whole(q)
    def bite(s, size=1., rise=False): s.fangs = s.c.t, size, rise
    def shut(s):
        if not s.fangs or not 0 <= s.c.t - s.fangs[0] < 3: return {}
        return (side_fangs if s.dir == 'right' else front_fangs)(s, s.c.t - s.fangs[0], *s.fangs[1:])
def side_fangs(me, k, size, rise=False):                         # voice.py jaws, as px round his feet
    lv = me.level; T = {1: 'WWy', 2: 'WWy', 3: 'eip'}[lv]; far = (12, 15, 19)[lv - 1] * size; N = 2 + lv; px = {}; X, Y = me.at('mouth')
    for s in (-1, 1):
        a = math.radians(s * (44, 26, 9)[k]); A, B = math.cos(a), math.sin(a)
        for i in range(N):
            r = far * (.42 + .62 * i / (N - 1)) - (s > 0) * far * .1; L = (3.4 + lv * 1.3) * (1 if i % 2 == N % 2 else .65) * size * (.8 if k == 2 else 1); w = 1.1 + .25 * lv
            for j in range(round(L * 2)):
                q = j / L / 2; h = w * (1 - q)
                for g in range(-round(h * 2), round(h * 2) + 1): u, v = r + g / 2 - q * 1.5, -s * j / 2; px[round(A * u - B * v), round(B * u + A * v)] = T[0] if g <= 0 else T[1]
    e = {(p, q): 'k' for a, b in px for p, q in ((a + 1, b), (a - 1, b), (a, b + 1), (a, b - 1))}; return {(round(X) + a + 3, round(Y) + b + 3): v for (a, b), v in {**e, **px}.items()}
def front_fangs(me, k, size, rise=False):                        # seen from the front or behind only the way of his teeth: two long streaks from the corners of his mouth, two short ones between, that bow out and shut on a point ahead. rows of teeth were dentures there, two halves a bow tie
    if rise and me.dir == 'down' and k == 2: return {}     # shut under his chin it is a moustache
    lv = me.level; T = {1: 'yWW', 2: 'bWW', 3: 'pie'}[lv]; X, Y = me.at('mouth'); down = me.dir == 'down'; far = (19, 23, 28)[lv - 1] * size; wide = (9, 11, 14)[lv - 1] * size; top = (.55, .82, 1)[k]; old = (.05, .2, .62)[k]; px = {}; y0 = Y + (9 if down and rise else 3 if down else -9)
    for side in (-1, 1):
        for w_, f_, r_ in ((1, 1, 1), (.42, .8, .75)) if k < 2 and not (rise and me.dir == 'down') else ((1, 1, .7),):      # shut: only the outer two, thinner, or it is a flower
            for i in range(61):
                q = lerp(old, top, i / 60); m = i / 60; r = (.7 + .42 * lv) * r_ * min(1, m * 1.5) ** .8 * (1 if m < .85 else 1 - (m - .85) * 3); x = X + side * (w_ * wide * math.sin(math.pi * (.2 + .8 * q)) + 1.2); y = y0 + (1 if down else -1) * far * f_ * (1 - q if rise and down else q) * .9      # a toss comes up from the ground
                for u in range(math.floor(x - r), math.ceil(x + r) + 1):
                    for v in range(math.floor(y - r), math.ceil(y + r) + 1):
                        if math.hypot(u - x, v - y) <= max(.55, r): px[u, v] = T[0 if m < .3 else 1 if m < .65 else 2]
    return ink(px)
def whole(px):                                       # the pieces a streak drops at its old end are left out
    left, out = set(px), {}
    while left:
        todo = [left.pop()]; part = []
        while todo:
            x, y = todo.pop(); part.append((x, y)); near_ = [(x + a, y + b) for a in (-1, 0, 1) for b in (-1, 0, 1) if (x + a, y + b) in left]; left.difference_update(near_); todo += near_
        if len(part) * 4 >= len(px): out.update({q: px[q] for q in part})
    return out
def state(me): return round(me.full, 2), round(me.glow * 2) / 2
def over_hump(level, F, pose):                       # from behind a bigger back hides collar and quills: they lie round its swell. -> fn(place, 0 at his shoulders .. 1 at the nape, how steep they go out of it)
    far = beast.outward(level, F, pose); rise = max(.15, .33 - abs(pose.tilt) / 60) if COAT == 3 else 0      # the last of three rolls stands highest: straight back it would lie under that
    def out(p, up, steep=rise): w = F.D((0, -1, steep)); w = w / np.linalg.norm(w); return w * far(p, w) * min(1, max(0, up) / .4)
    return out
def wear(level, st, f, pose):
    m = types.SimpleNamespace(level=level, full=st[0], glow=st[1])
    if f == 'up' and COAT > level: m.out = lambda F: over_hump(level, F, pose)
    return (lambda B, F: V.props(B, F, m)), (lambda px, F, S, dep: V.paint(px, F, S, dep, m))
WEAR['howl'] = wear
def film(level, f, have, *parts):                    # his picked blows one after the other by one actor who starts with have breaths: the frames of each part
    ends = []; n = [0]
    def s(me):
        me.full = me.want = have; me.glow = have * .8; me.solid = True
        for p in parts:
            for _ in p(me): n[0] += 1; yield
            ends.append(n[0])
    teeth = []; fr = filmed(Him, level, s, f, lambda me: (teeth.append(me.shut()), ('howl', state(me)))[1]); a = [0, *ends]
    for k, t in zip(fr, teeth): k.smear = ({**k.smear[0], **t}, k.smear[1]) if f == 'up' else (k.smear[0], {**k.smear[1], **t})
    return [fr[i:j] for i, j in zip(a, a[1:])]
def snap(me): yield from me.play(Key(SNAP_W, 5, -3)); me.bite(); yield from me.play(Key(SNAP, 2, 9, 'line'))
def snap_(me): yield from me.play(Key(SHUT, 2, 2, 'snap'), Key(SHUT, 3, 1)); yield from me.settle(5)
def rake(me): yield from me.play(Key(RAKE_W, 5, -2)); yield from me.play(Key(RAKE_M, 1, 1, 'line', 'r'), Key(RAKE, 2, 8, 'line', 'r'))
def rake_(me): yield from me.play(Key(LOW, 2, 2, 'out', 'r'), Key(LOW, 4)); yield from me.settle(5)
def toss(me): yield from me.play(Key(TOSS_W, 6, -3)); me.bite(1.1, True); yield from me.play(Key(P(TOSS_W, tilt=2, pitch=-10, chest=(0, 5, 0)), 1, 5, 'line'))
def toss_(me): yield from me.play(Key(TOSS, 3, 3, 'snap'), Key(TOSS, 5)); yield from me.settle(5)
def more(part, n):                                   # it landed: the breath goes in while he follows through
    def s(me): me.want = n; yield from part(me)
    return s
BLOW = dict(snap=(snap, snap_), rake=(rake, rake_), toss=(toss, toss_))
FAR = dict(right=58, down=42, up=42)
def ride(me):                                        # voice.py ride: he spends all three on the leap
    yield from me.play(Key(SNAP_W, 4, -3)); me.lit_ = 3; me.want = 0; yield from me.play(Key(P(BLAST, squat=4), 3, 2, 'snap')); far = FAR[me.dir]
    for q in range(4): yield from me.play(Key(BOUND, 2, far / 4, 'line', lift=(6, 9, 7, 2)[q]))
    yield from me.play(Key(LANDED, 2, 5, lift=0))
def ride_end(me): me.lit_ = 0; yield from me.play(Key(LANDED, 4, 3)); yield from me.settle(5)
def growl_in(me): yield from me.play(Key(GROWL, 6, 2, 'both')); me.lit_ = 1.6
def growl(me):                                       # one round of his creeping paws; the glow stands from its start
    me.lit_ = 1.6; me.glow = max(1.6, me.want * .8); me.calm = False
    for i in range(18): me.p = GROWL.mix(GROWL2, .5 - .5 * math.cos(i / 9 * math.pi)); step(me, .35); yield
def growl_end(me): me.lit_ = 0; me.p = GROWL; yield from me.settle(6)
def step(me, d): a, b = dict(right=(1, 0), down=(0, 1), up=(0, -1))[me.dir]; me.x += d * a; me.y += d * b
def rear(me): yield from me.play(Key(FILL, 7, -4, 'both')); yield from me.play(Key(FILL, 2))
def blast(n):                                        # n breaths strong; with none a hoarse bark
    def s(me): me.lit_ = 3 if n else 1.6; yield from me.play(Key(BLAST, 2, 4, 'line')); me.want = -.8 if n else 0; yield from me.play(Key(BLAST, 9 if n else 4, -3 - n * 2, 'out'))
    return s
def blast_end(me): me.lit_ = 0; me.want = 0; yield from me.settle(7)
def drawn_in(n):                                     # heavy held: his head dips, then the chest fills one breath more; the last frame stands while he holds on
    def s(me): me.p = FILL if n == 1 else full(n - 1); yield from me.play(Key(P(FILL, tilt=-20 - 3 * n, squat=3), 2, 0, 'both')); me.want = n; yield from me.play(Key(full(n), 5, 0, 'snap'))
    return s
def full(n): return P(FILL, tilt=-28 - 3 * n, squat=max(0, 2 - n), mane=1.8 + .15 * n)
def howl(n, turn):                                   # voice.py long_howl cut at its breaths: he goes on with howl2 after howl3, howl1 after that
    def s(me):
        l = me.level; me.lit_ = 3; me.glow = 3; me.calm = False
        for i in range(BREATH):
            w = math.sin(i / BREATH * math.tau); feet = dict(rf=(6, -6 + 5 * w, max(0, 2 * w)), lf=(6, -6 - 5 * w, max(0, -2 * w))) if l == 3 else {}; sp = turn * 10
            me.p = P(LONG, spin=-sp, head=(0, 4 + (i // 2 % 2) * .6, 2), pitch=-10 + 4 * math.sin(i / BREATH * math.tau), **feet); me.full = me.want = n - i / BREATH; l == 3 and step(me, .4); yield
    return s
def howl_on(n):
    def s(me): me.p = full(n); me.lit_ = 3; yield from me.play(Key(LONG, 3, 5, 'snap'))
    return s
def howl_end(turn):
    def s(me): me.p = P(LONG, spin=-10 * turn); me.full = me.want = 0; me.lit_ = 0; yield from me.settle(7)
    return s
def bark(turn):
    return lambda me: barked(me, turn)
def barked(me, turn): me.p = P(LONG, spin=-10 * turn); me.full = me.want = 0; me.lit_ = 3; me.glow = 3; yield from me.play(Key(FILL, 4, 0, 'both')); yield from me.play(Key(BLAST, 2, 4, 'line')); yield from me.play(Key(BLAST, 5, -5, 'out'))
def carried(name, level, f, n):                      # moves of the body alone with n breaths in him: live() of voice.py lifts him by them
    src = [copy.copy(k) for k in base.moves(name, f, level)]; me = types.SimpleNamespace(full=n); T = len(src)
    for i, k in enumerate(src):
        q = Pose(k.pose); q.tilt -= 4 * n; q.chest = (q.chest[0], q.chest[1] + .5 * n, q.chest[2] + .9 * n); q.mane += .35 * n; q.head = (q.head[0], q.head[1] + .7 * n, q.head[2] + .5 * n); calm = .5 + .5 * math.sin(math.tau * i * (3 if T > 100 else 1) / T) if name == 'idle' else 0
        k.pose = q; k.kit = ('howl', (float(n), round(max(n * .8, calm) * 2) / 2)); k.cl = None if name == 'idle' else k.cl
    return src
def runs(level, n):                                  # -> [(names, parts)] played through with n breaths at the start
    R = [((f'growl_in{n}',), (growl_in,)), ((f'growl{n}',), (growl,)), ((f'growl_end{n}',), (growl_end,)), ((f'rear{n}', f'blast{n}', f'blast_end{n}'), (rear, blast(n), blast_end))]; top = MOST[level]
    kinds = LIGHT[:2] if n == top and level < 3 else () if n == top else (LIGHT[n],)
    for k in kinds: a, b = BLOW[k]; R.append(((f'{k}{n}', f'{k}_miss{n}'), (a, b))); n < top and R.append(((f'{k}{n}', f'{k}_in{n}'), (a, more(b, n + 1))))
    if n == top and level == 3: R.append((('ride', 'ride_end'), (ride, ride_end)))
    if n: R.append(((f'breath{n}',), (drawn_in(n),))); R.append(((f'howl_on{n}',), (howl_on(n),))); R += [((f'howl{n}{SIDE[t]}',), (howl(n, t),)) for t in TURNS[level]]
    else:
        for t in TURNS[level]: R.append(((f'howl_end{SIDE[t]}',), (howl_end(t),))); level == 3 and R.append(((f'bark{SIDE[t]}', 'bark_end'), (bark(t), blast_end)))
    return R
@functools.lru_cache(maxsize=None)
def ran(level, f, n, i): names, parts = runs(level, n)[i]; random.seed(5); have = n - 1 if names[0].startswith('breath') else n; return dict(zip(names, film(level, f, have, *parts)))
HIT = dict(snap=6, rake=7, toss=6, blast=1, bark=5, ride=6)      # the frame it lands or sets off
@functools.lru_cache(maxsize=None)
def moves(name, f, level):
    n = next((int(c) for c in name if c.isdigit()), 0); kind = name.replace(str(n), '', 1) if any(c.isdigit() for c in name) else name
    if n > MOST[level]: return []
    if kind in base.NAMES: return carried(kind, level, f, n)
    got = next((ran(level, f, m, i)[name] for m in ((n,) if name not in ('ride', 'ride_end') else (3,)) if m <= MOST[level] for i, (names, _) in enumerate(runs(level, m)) if name in names), [])
    if got and kind.split('_')[0] in HIT and not kind.endswith(('_in', '_miss', '_end')): got[HIT[kind.split('_')[0]]].hit = name
    return got
def prove():                                         # frame for frame the body of the picked clips' own scripts, facing right; what differs is named
    with get_context('fork').Pool(int(os.environ.get('N', 6))) as p: print('\n'.join(p.map(proved, [(l, k) for l in (1, 2, 3) for k in ('snap', 'rake', 'toss', 'blast')])))
def proved(q):
    l, k = q; n = LIGHT.index(k) if k in LIGHT else MOST[l]
    if n > MOST[l] or k == 'toss' and l == 1: return f'{k} level {l}: not his'
    names = (f'rear{n}', f'blast{n}') if k == 'blast' else (f'{k}{n}', f'{k}_miss{n}'); mine = [x for m in names for x in moves(m, 'right', l)]; c = Stage(176, 100, seed=5); random.seed(5); me = V.Beast(c, 80, 62, l); me.full = me.want = n; me.glow = n * .8; off_ = []
    def go():
        if k == 'blast': yield from V.rear(c, me, 7); yield from V.blast(c, me, n, lambda f, a: None)
        else: yield from getattr(V, k)(c, me)
    for x, _ in zip(mine, go()): me.tick(); live = me.cell().px; px, _ = one((*x.key('right', l)[:2], x.pose, x.breath, x.cl, x.kit)); off_.append(sum(live.get(a) != px.get(a) for a in {*live, *px})); c.t += 1
    return f'{k} level {l}: {len(off_)} frames, px off: middle {sorted(off_)[len(off_) // 2]}, worst {max(off_)} at frame {off_.index(max(off_))}'
