# jaw_moves.py: the Iron Jaw's moves for game.py (muzzle.py: look a, moves b The Spring Throws Him). the body is drawn without it; layers jaw0 .. jaw3 are the jaw at that notch,
# only the px it changes: the game shows the layer of the notch he has now. a notch is won or let off while the jaw is shut, so no layer jumps to the next
from game import *
import muzzle as M, trap, base_moves as base
MOST = {1: 2, 2: 3, 3: 3}; TO = (.06, .38, .68, .98)
NAMES = ('idle', 'walk', 'run', 'dash', 'land', 'halt', 'hurt', 'tired', 'light1', 'light2', 'light3', 'light1_end', 'light2_end', 'light3_end', 'off', 'off_end', 'dig', 'dig1', 'dig2', 'dig3', 'burst0', 'burst1', 'burst2', 'burst3')
STEP = (.001, .001, .001, .001, 9999)                # how finely its opening, size, bite and flicker are told apart; rougher saved few pictures and put up to 236 px off the pick
FAR = dict(right=66, down=46, up=46); OFF = dict(right=46, down=34, up=34)
class Worn(M.Muzzle):                                # it keeps the side it is asked for: the scripts turn him right or left
    kept = None
    dir = property(lambda s: s.kept, lambda s, v: s.__dict__.setdefault('kept', v)); lim = 900
    def __init__(s, *a): s.__dict__['kept'] = a[4]; super().__init__(*a)
    def tick(s):                                     # from the front or behind the middles of both bows run one line, a stick through his face: there its two corners leave the streaks
        super().tick()
        if s.dir != 'right': c = [s.S(s.arc(1, s.open, q)) for q in (28, 152, 66, 114)]; s.edge = (*s.edge[:-1], (*s.edge[-1][:2], *((s.x + (x + (2 if x > 0 else -2) * (i < 2)), s.y + y - s.lift) for i, (x, y, _) in enumerate(c))))
    def trace(s): return ink(s.sweep())
    def sweep(s):                                    # the streaks bend in from the sides to a thin tail: straight they are two rails, or ears
        if s.dir == 'right': return super().sweep()
        T = [q for q in s.edge if s.c.t - q[0] < 4]; l = s.level; o_ = {}; tone = {1: 'usW', 2: 'byW', 3: 'npi'}[l]
        while len(T) > 1 and not T[1][1]: T = T[1:]
        for g in (4, 5, 2, 3):                       # the two teeth between them are shorter and thinner
            pts = [(q[g][0] - s.x, q[g][1] - s.y) for q in T if len(q) > g]; way = [(lerp(a[0], b[0], j / 20), lerp(a[1], b[1], j / 20)) for a, b in zip(pts, pts[1:]) for j in range(20)]; n = len(way); late = s.c.t - max((q[0] for q in T if q[1]), default=0)
            if n < 2 or math.dist(way[0], way[-1]) < 5: continue
            side = 1 if way[-1][0] > 0 else -1; bend = (4 + 2 * l) * (1 if g < 4 else .5) * abs(way[-1][1] - way[0][1]) / math.dist(way[0], way[-1])
            for z, (x, y) in enumerate(way):
                k = (z + 1) / n
                if k < (.12 if g < 4 else .34) + .2 * late: continue
                w = (.5 + .5 * l) * (1 if g < 4 else .6) * k ** 1.3 * (1 - .18 * late); x += side * bend * (1 - k) ** 1.4
                for u in range(math.floor(x - w), math.ceil(x + w) + 1):
                    for v in range(math.floor(y - w), math.ceil(y + w) + 1):
                        if math.hypot(u - x, v - y) <= max(.6, w): o_[u, v] = tone[2 if k > .7 and (u - x) * side > -.2 * w and late < 2 else 1 if k > .35 else 0]
        return {q: v for q, v in o_.items() if q[1] <= 3 + 4 * (s.dir == 'down')}
Worn.kept = None
def state(me): sn = me.snapped; return round(me.open / STEP[0]), round(me.big / STEP[1]), round(me.peak / STEP[2]), me.glow, sn and (sn[0], round(sn[1] / STEP[3])), me.c.t // 3 % STEP[4] if me.level == 3 else 0, me.gape
def worn(level, states, f, pose):                    # -> draw of beast.cell_: px['lay'] = {notch: the px its jaw changes}
    def draw(px, F, S, dep):
        plain = dict(px); out = {}; F.S = S; F.yaw = round((beast.YAW[f] + pose.spin) % 360 / 5) * 5 % 360
        for n, (op, big, peak, glow, sn, t, gape) in states:
            m = M.Muzzle.__new__(M.Muzzle); m.__dict__.update(gape=gape, level=level, dir=f, kind='a', F=F, dep=dict(dep), open=op * STEP[0], big=big * STEP[1], peak=peak * STEP[2], glow=glow, snapped=sn and (sn[0], sn[1] * STEP[3]), c=types.SimpleNamespace(t=t * 3), live=lambda: pose)
            q = dict(plain); m.wear(q); out[n] = {k: c for k, c in q.items() if plain.get(k) != c}
        px['lay'] = out
    return None, draw
import types
WEAR['jaw'] = worn
def finish(px, k, f, level, at): body_ = {q: c for q, c in px.items() if q != 'lay'}; return {'': body_, **{f'jaw{n}': v for n, v in px['lay'].items()}}
FINISH['jaw'] = finish
def film(level, script, f, notches=None):            # the script once from every notch; a frame's jaw goes to the layer of the notch he has in it
    runs = []
    for n in notches if notches is not None else range(MOST[level] + 1):
        def start(me, n=n): me.notch, me.to, me.open, me.glow, me.big = n, TO[n], TO[n], n, 1 + n * (.05, .09, .12)[level - 1]; me.breathes = False; me.raw(); yield from script(me)
        random.seed(5); runs.append(filmed(Worn, level, start, f, lambda me: (me.notch, state(me)), x=44))
    out = []
    for i, k in enumerate(runs[0]): k.kit = ('jaw', tuple(sorted({r[i].kit[0]: r[i].kit[1] for r in runs}.items()))); out.append(k)
    return out
def fixed(fr, level, loop=True):                     # moves without a script of its own: the jaw stands as wide as it is wound, and breathes a little
    for i, k in enumerate(fr):
        b = round(max(0, math.sin(math.tau * 2 * i / len(fr))) * (1 + level * .5)) if loop else 0
        k.kit = ('jaw', tuple((n, (round((TO[n] + b * .05) / STEP[0]), round((1 + n * (.05, .09, .12)[level - 1]) / STEP[1]), round(1 / STEP[2]), n, None, i * k.ticks // 6 % 4 if level == 3 else 0, .6)) for n in range(MOST[level] + 1)))
    return fr
def light(i): return lambda me: M.lunge(me.c, me, i)
def light_end(i):                                    # no second blow comes: home from where the light leaves him
    def s(me): me.p = (M.B1, M.B2, M.B3)[i].mix(me.rest, .4); yield from M.rest_(me.c, me, 6)
    return s
def off(me): n = me.notch; return M.off(me.c, me, OFF[me.dir])
def off_end(me): me.p = M.BRAKE; yield from M.rest_(me.c, me, 6)
def dig(me): yield from me.blow(Key(M.A3, 5, 0)); yield from me.blow(Key(P(M.B3, pitch=26), 2, 2, 'line', 'r'))
def sunk(i): return P(M.B3, pitch=26) if not i else P(M.B3, pitch=22 - 6 * i, squat=5 + i, tilt=20 - 3 * i, mane=1 + .3 * i)
def dug(i):                                          # a notch a stage; the last frame stands while he holds on
    def s(me):
        far = me.dir != 'right'; at = lambda j: P(sunk(j), pitch=26 - 17 * j, head=(0, 1, 1.5 * j)) if far else sunk(j)      # from the front or behind he lifts his face into the gape: nose down it is an owl's mask
        me.gape = .6 + .1 * i if far else .6; me.p = at(i - 1); trap.click(me.c, me, 1); me.glow = 0 if far else me.glow; yield from me.blow(Key(at(i), 7, 0, 'snap'))      # its glow would hide his face there
    return s
def burst(me): return M.burstleap(me.c, me, FAR[me.dir], True)
@functools.lru_cache(maxsize=None)
def moves(name, f, level):
    n = int(name[-1]) if name[-1].isdigit() else 0
    if name[:5] == 'light' and name.endswith('_end'): return film(level, light_end(int(name[5]) - 1), f)
    if name[:-1] in ('dig', 'burst') and n > MOST[level]: return []
    if name[:-1] == 'light':
        fr = film(level, light(n - 1), f); fr[8].hit = name; return fr
    if name == 'off': fr = film(level, off, f, range(1, MOST[level] + 1)); fr[2].hit = 'off'; return fr
    if name == 'off_end': return film(level, off_end, f)
    if name == 'dig': fr = film(level, dig, f, (0,)); fr[-1].hit = 'dig'; return fr
    if name[:-1] == 'dig': return film(level, dug(n), f, (n - 1,))
    if name[:-1] == 'burst': fr = film(level, burst, f, (n,)); fr[8 + 7 + 2 * n - 2].hit = name; return fr
    return fixed([copy.copy(k) for k in base.moves(name, f, level)], level, name in ('idle', 'tired'))
def prove():                                         # body and layer laid together against the picked jaw drawn live by muzzle.py, facing right
    with get_context('fork').Pool(int(os.environ.get('N', 6))) as p: print('\n'.join(p.map(proved, [(l, n, w) for l in (1, 2, 3) for n, w in (('light1', 0), ('light3', MOST[l]), ('off', MOST[l]), (f'burst{MOST[l]}', MOST[l]))])))
def proved(q):
    l, name, n = q; fr = moves(name, 'right', l); c = Stage(176, 100, seed=5); random.seed(5); me = M.Muzzle(c, 44, 62, l); me.lim = 900; me.notch, me.to, me.open, me.glow, me.big, me.breathes = n, TO[n], TO[n], n, 1 + n * (.05, .09, .12)[l - 1], False; me.raw(); off_ = []
    for k, _ in zip(fr, (light(int(name[-1]) - 1) if name[:5] == 'light' else off if name == 'off' else burst)(me)):
        me.tick(); live = me.cell().px; px, _ = one((*k.key('right', l)[:2], k.pose, k.breath, k.cl, k.kit)); L = finish(px, k, 'right', l, {}); mine = {**L[''], **L.get(f'jaw{me.notch}', {})}; off_.append(sum(live.get(a) != mine.get(a) for a in {*live, *mine})); c.t += 1
    return f'{name} level {l}: {len(off_)} frames, px off: middle {sorted(off_)[len(off_) // 2]}, worst {max(off_)} at frame {off_.index(max(off_))}'
