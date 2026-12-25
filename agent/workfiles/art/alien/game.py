# game.py <file> [<level>] | <file> look <move> [level] [every] [w h]: the alien's moves as the game takes them, facings right down up (left mirrors right), levels 1 2 3.
# game/<file>_moves.py holds NAMES and moves(name, facing, level) -> [Frame, ..] ([]: this level has not got it) -> scratch/alien/game/<file>_<level>.pkl, which tight.py packs.
# film() runs a scene's own actor through a script and takes down what each thing drew, whose it was and how deep it lay: him, his weapon's layers, marks, the way he went.
# px are {(x, y): letter} round his feet, y down, x ahead when he faces right. look: the three facings under each other, scratch/alien/game/look.png (OUT=)
import importlib, itertools, os, pickle, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); sys.path.append(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'game'))
from scene import *
from multiprocessing import get_context
from PIL import Image
import stage
sys.path.insert(0, MINE)                             # the kit puts other folders with a body.py of their own ahead of ours
FACINGS = ('down', 'up', 'right'); CELL, X0, Y0 = 208, 104, 124; MOST = 80; GAME = os.path.join(ROOT, 'agent/scratch/alien/game')
RGB = {c: q[:3] for q, c in stage.BACK.items()}
class Frame:
    """L {layer: px}, '' is him; ticks of 1/60 s; marks {name: (x, y)}; go px ahead on it; lift px off the ground (then not in the px); hit: what lands;
    num: lines of numbers for what the game draws itself with its pen (a limb, a cord), tight.py writes them to <file>_<level>.num.txt"""
    def __init__(s, L, ticks=2, marks=None, go=0, lift=0, hit='', num=()): s.L, s.ticks, s.marks, s.go, s.lift, s.hit, s.num = L, ticks, marks or {}, go, lift, hit, num
class Rec:                                           # one drawn thing: who drew it (an actor, or a c.each function), flat on the turf or standing, its depth past his feet, px round his feet
    __slots__ = ('who', 'name', 'flat', 'z', 'n', 'px')
class Tape(Stage):
    """a stage nobody sees: runs as Show.run does, without its hit stop, bits, pieces and smoke (the game's own), and keeps what was drawn in recs"""
    def __init__(s): super().__init__(176, 100); s.recs = []; s.who = None; s.scripts = []; s.sc = s; s.frames = []
    def put(s, cell, x, y, lift=0, flip=False, shadow=True, z=0): s._rec(cell.flip() if flip else cell, x, y, lift, y + z - s.me.y, False)
    def flat(s, cell, x, y): s._rec(cell, x, y, 0, -999, True)
    def over(s, *a): pass
    def _rec(s, cell, x, y, lift, z, flat):
        if not cell.px: return
        r = Rec(); r.who = s.who; r.name = r.who if isinstance(r.who, str) else getattr(r.who, '__qualname__', None) or type(r.who).__name__; dx, dy = round(x) - round(s.me.x), round(y) - round(lift) - round(s.me.y); r.flat, r.z, r.n, r.px = flat, z, len(s.recs), {(a + dx, b + dy): c for (a, b), c in cell.px.items()}; s.recs.append(r)
    def step(s):
        s.stop = s.flash = s.jolt = 0
        for g in list(s.scripts):
            try: next(g)
            except StopIteration: s.scripts.remove(g)
        for a in list(s.acts): a.tick()
        s.recs = []
    def shoot(s):
        for a in list(s.acts): s.who = a; a.draw(s)
        for e in list(s.each): s.who = e; e(s, s.t)
        s.who = None; s.bits.clear(); s.pieces.clear(); s.puffs.clear(); return s.recs
def his(r, me): return '' if r.who is me and not r.flat else None      # which layer a drawn thing goes to; None: the game's own, left out
def laid(recs, part, me):
    """{layer: px}: him first in his depths; a layer loses what he covers, so that it may be laid over him. a layer named u.. stays whole: the game lays it before him"""
    G = {}
    for r in sorted(recs, key=lambda r: (r.z, r.n)):
        n = part(r, me)
        if n is not None: G.setdefault(n, []).append(r)
    top = {}; out = {}
    for r in G.get('', ()): top.update({q: r.z for q in r.px})
    for n, R in G.items():
        px = {}
        for r in R: px.update({q: c for q, c in r.px.items() if not n or n[0] == 'u' or top.get(q, -9999) <= r.z})
        if px: out[n] = px
    return out
def film(make, script, level, f, part=his, marks=lambda me: {}, warm=0, go=True, lift=False, count=False, num=None):
    """the frames of script(me) after `warm` of them. make(c, x, y, level, facing) -> me. go: each frame says how far ahead he went, and what he goes aside lies in the px;
    without it he runs on the spot. lift: his height goes to the mark, not into the px (never for one whose feet stay down). count: only how many frames it takes.
    num(me, recs, (x, y) his px were laid aside) -> [line, ..]: what the pen needs on this frame"""
    c = Tape(); me = make(c, 88.0, 50.0, level, f); c.me = me; out = []; a, b = dict(right=(1, 0), down=(0, 1), up=(0, -1))[f]; done = [False]; n = 0
    def whole(): yield from script(me); done[0] = True
    c.scripts.append(whole()); x0, y0 = me.x, me.y
    while True:
        x, y = me.x, me.y; c.step()
        if done[0]: break
        if n >= warm and not count:
            R = c.shoot(); L = laid(R, part, me); M = marks(me); ox, oy = (0, 0) if not go else ((0, round(me.y) - round(y0)) if a else (round(me.x) - round(x0), 0)); up = round(me.lift) if lift else 0
            mv = lambda q: (round(q[0] + ox), round(q[1] + oy + up)); w = (round(me.x) - round(x)) * a + (round(me.y) - round(y)) * b      # whole px, as his px were laid: a foot that stands stands
            out.append(Frame({n_: ({mv(q): v for q, v in px.items()} if ox or oy or up else px) for n_, px in L.items()}, 2, {k: mv(q) for k, q in M.items()}, w if go else 0, up, num=tuple(num(me, R, (ox, oy + up))) if num else ()))
        n += 1; c.t += 1
    return n if count else out
def split(L):                                        # the store takes 80 px either way: a longer picture is two, the second named with a b, the third with bb, ..
    out = {}
    for n, px in L.items():
        n = n or 'body'; todo = [(n, px)]
        while todo:
            m, q = todo.pop()
            for a in (0, 1):
                s = [k[a] for k in q]
                if max(s) - min(s) >= MOST: h = (max(s) + min(s)) // 2; todo += [(m, {k: v for k, v in q.items() if k[a] <= h}), (m + 'b', {k: v for k, v in q.items() if k[a] > h})]; break
            else:
                while m in out: m += 'b'                      # both ways too long: four parts, a name each
                out[m] = q
    return out
def merged(fr):                                      # equal frames in a row are one that stands longer
    out = []
    for k in fr:
        o = out[-1] if out else None
        if o and o.L == k.L and o.marks == k.marks and o.lift == k.lift and not k.hit and not k.go and o.num == k.num and o.ticks + k.ticks < 256: o.ticks += k.ticks
        else: out.append(k)
    return out
def seam(fr):                                        # how a round closes: px that change from its last frame to its first, against the median and the most inside it
    d = lambda a, b: sum(a.L.get('', {}).get(q) != b.L.get('', {}).get(q) for q in {*a.L.get('', {}), *b.L.get('', {})}); D = sorted(d(a, b) for a, b in zip(fr, fr[1:])); return d(fr[-1], fr[0]), D[len(D) // 2], D[-1]
def best_round(fr, least, most):                     # out of a long film of something that never quite repeats: the stretch of least..most frames whose last leads into its first best
    P = [k.L.get('', {}) for k in fr]; diff = lambda i, j: sum(P[i].get(q) != P[j].get(q) for q in {*P[i], *P[j]}); return fr[slice(*min(((diff(i, i + n), i, i + n) for n in range(least, most + 1) for i in range(0, len(fr) - n, 2)), key=lambda q: q[0])[1:])]
def one(q): name, n, f, l = q; m = importlib.import_module(name + '_moves'); fr = m.moves(n, f, l); [setattr(k, 'L', split(k.L)) for k in fr]; return merged(fr)
def export(name, levels=(1, 2, 3)):
    m = importlib.import_module(name + '_moves'); os.makedirs(GAME, exist_ok=True); bad = []
    with get_context('fork').Pool(int(os.environ.get('N', 4))) as p:
        for l in levels:
            jobs = [(name, n, f, l) for n in m.NAMES for f in getattr(m, 'ONLY', {}).get(n, FACINGS)]; rows = [(n, f, fr) for (_, n, f, _), fr in zip(jobs, p.imap(one, jobs)) if fr]; pictures = {}
            for n, f, fr in rows:
                assert len(n) < 20, n
                for i, k in enumerate(fr):
                    for lay_, px in k.L.items():
                        x, y = min(q[0] for q in px), min(q[1] for q in px); pictures.setdefault(frozenset(((a - x, b - y), c) for (a, b), c in px.items()), (n, f, lay_))
                        if not all(0 <= a + X0 < CELL and 0 <= b + Y0 < CELL for a, b in px): bad.append(f'{n} {f} {i} level {l}: {lay_} past his cell')
            pickle.dump([(n, f, [(k.ticks, k.marks, k.lift, k.go, k.hit, k.L, k.num) for k in fr]) for n, f, fr in rows], open(f'{GAME}/{name}_{l}.pkl', 'wb')); by = {}
            for n, f, lay_ in pictures.values(): by[f] = by.get(f, 0) + 1; by[lay_] = by.get(lay_, 0) + 1
            print(f'{name}_{l}: {len({n for n, *_ in rows})} moves, {sum(len(fr) for *_, fr in rows)} frames, {len(pictures)} pictures: ' + ', '.join(f'{k} {v}' for k, v in by.items()), flush=True)
    print('\n'.join(bad[:12]) or 'all inside their cells'); return not bad
def grass(w, h): c = Stage(w, h); return c.film(wait(1), n=1)[0].convert('RGB')
def lay(im, px, x, y):
    p = im.load()
    for (a, b), c in px.items():
        if 0 <= x + a < im.width and 0 <= y + b < im.height: p[x + a, y + b] = RGB[c]
def shown(k): L = k.L; U = [n for n in L if n[0:1] == 'u']; return {**{q: c for n in U for q, c in L[n].items()}, **L.get('', {}), **{q: c for n in L if n and n not in U for q, c in L[n].items()}}
def look(name, move, level=2, every=1, w=96, h=80):  # with what the game lays loose, where the file has loose(frame, i, level) -> px
    m = importlib.import_module(name + '_moves'); R = [m.moves(move, f, level)[::every] for f in getattr(m, 'ONLY', {}).get(move, ('right', 'down', 'up'))]; g = grass(w, h); n = max(map(len, R)); im = Image.new('RGB', (n * w, len(R) * h)); ex = getattr(m, 'loose', lambda *a: {})
    for r, fr in enumerate(R):
        for i, k in enumerate(fr): q = g.copy(); lay(q, {(a, b): 'g' for a in range(-9, 10) for b in range(-2, 4) if (a / 9) ** 2 + ((b - .5) / 2.6) ** 2 <= 1}, w // 2, h * 2 // 3); lay(q, {**shown(k), **ex(k, i * every, level)}, w // 2, h * 2 // 3); im.paste(q, (i * w, r * h))
    z = max(1, min(4, 1900 // im.width)); im.resize((im.width * z, im.height * z), 0).save(os.environ.get('OUT', f'{GAME}/look.png')); print(move, [len(r) for r in R], f'{z}x')
if __name__ == '__main__':
    import game                                      # one module for it and the weapon's file
    a = sys.argv[1:]; name = a.pop(0)
    if a and a[0] == 'look': game.look(name, a[1], *map(int, a[2:]))
    else: sys.exit(not game.export(name, *[(int(q),) for q in a[:1]]))
