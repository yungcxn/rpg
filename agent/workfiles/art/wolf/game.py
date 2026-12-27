# game.py <file> [look <move> [level] [every] [w h] | prove]: his moves as the game takes them, three facings (left mirrors right), three levels.
# game/<file>_moves.py holds NAMES and moves(name, facing, level) -> [Frame, ..]; -> scratch/wolf/game/<file>_<level>.png (a row a move and facing, an
# 128 px cell a frame, feet at 64, 88; no body or smear more than 80 either way, the store's most) and <file>_<level>.txt, a line a frame. look: the three facings under each other
import importlib, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.path.append(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'game'))
from scene import *
from multiprocessing import get_context
from PIL import Image
import stage
FACINGS = ('down', 'up', 'right'); CELL, X0, Y0 = 128, 64, 88; GAME = os.environ.get('GAME') or os.path.join(ROOT, 'agent/scratch/wolf/game')
beast.RISES = 9; COAT = beast.COAT = int(os.environ.get('COAT', 0))      # his body's level where it is not the weapon's: always a higher one (kb/design/forms.txt the level rule)
RGB = {c: q[:3] for q, c in stage.BACK.items()}
class Frame:
    """pose with its wave, breath (beast.cell's i), claws' colours, ticks of 1/60 s, lift px off the ground, go px he went ahead on it; hit: what lands.
    kit: (name in WEAR, its state), what is on his body; over: px laid on it; smear: (behind, before) him; t: the frame of its move, for what flickers"""
    def __init__(s, pose, ticks=2, breath=0, cl=None, lift=0, go=0, hit='', kit=None, over=None, smear=None, t=0): s.t = t; s.pose, s.ticks, s.breath, s.cl, s.lift, s.go, s.hit, s.kit, s.over, s.smear = pose, ticks, breath, cl, lift, go, hit, kit, over or {}, smear or ({}, {})
    def key(s, f, level): return f, level, s.pose.key(), s.breath % 8, s.cl, s.kit
WEAR = {}                                            # name -> fn(level, state, facing, pose) -> props, draw of beast.cell_, set by a weapon's file
FINISH = {}                                          # name -> fn(px, Frame, facing, level, marks) -> {'': body px, layer: px}: its stand-in letters become colours; every layer a png of its own
def body(q):
    f, level, pose, breath, cl, kit = q; props, draw = WEAR[kit[0]](level, kit[1], f, pose) if kit else (None, None); return beast.cell_(f, COAT or level, pose, breath, props, draw, cl, ('game', cl, kit))
def seen(k, D, f, level):                            # {'': body px, 'smear': .., and FINISH's} of a frame: the smear behind him shows where he is not
    px, at = D[k.key(f, level)]; L = FINISH[k.kit[0]](px, k, f, level, at) if k.kit and k.kit[0] in FINISH else {'': px}; L[''] = {**L[''], **k.over}; behind, before = k.smear
    if getattr(k, 'low', False): L['under'] = behind; L['smear'] = before; return L       # under him and what he carries: drawn first
    L['smear'] = {**{q: c for q, c in behind.items() if q not in L['']}, **before}; return L
def filmed(make, level, script, f, kit, over=lambda me: {}, x=80, y=62):      # a weapon's own actor through a script, with his smears; the skeleton is built, no px. before him only what does not cross him
    c = Stage(176, 100); me = make(c, x, y, level, f); out = []; a, b = dict(right=(1, 0), down=(0, 1), up=(0, -1))[f]; beast.DRY = []
    for _ in script(me):
        x, y = me.lastx, getattr(me, 'lasty', me.y); me.tick(); me.lasty = me.y; r, l = (ink(q) if q else {} for q in (me.ribbons('r'), me.ribbons('l'))); both = {**l, **r}; sw = me.trace() if hasattr(me, 'trace') else {}
        sm = (l, r) if f == 'right' else tuple({q: v for q, v in both.items() if (q[1] < -8) == up} for up in (True, False)) if f == 'down' else (both, {})
        if sw: sm = ({**sm[0], **sw}, sm[1]) if f != 'right' or getattr(me, 'low', False) else (sm[0], {**sm[1], **sw})      # a tool's own way through the air, trap.py
        out.append(Frame(Pose(me.live()), 2, me.breath, me.cl, round(me.lift), (me.x - x) * a + (me.y - y) * b, kit=kit(me), over=over(me), smear=sm, t=c.t)); out[-1].low = getattr(me, 'low', False); c.t += 1
    beast.DRY = None; return out
def along_blow(me, h, span, ribbons):                # a weapon's own ribbons, seen from the front or behind: they fan along the blow from a point at his back; the hand passes his shoulder there
    T = [q for q in me.trail if h in q[5] and me.c.t - q[6] < span]
    if me.dir == 'right' or len(T) < 3: return ribbons(h)
    i = 3 if h == 'r' else 4; ys = [q[i][1] - q[2] + me.lift for q in T]; xs = [q[i][0] + q[0] - me.x for q in T]; mid = sum(xs) / len(xs); chop = max(ys) - min(ys) > max(xs) - min(xs)      # straight down or up it would be a stick: it fans outward too
    if T[-1][5] == 'rl' and hasattr(me, 'both'): return me.both(h, T, i)
    o = ((-24 if mid > 0 else 24) * chop, min(ys) - 15 if me.dir == 'down' else max(ys) + 15); at = me.at; me.at = lambda n='rh': o if n in ('rs', 'ls') else at(n)
    try: return ribbons(h)
    finally: del me.at
def one(q): px, F = body(q); return px, {n: tuple(round(v) for v in F.at[n]) for n in ('rh', 'lh', 'mouth', 'nape', 'tail')}
def drawn(frames):                                   # {key: (px, marks)}, every pose once, side by side
    todo = {k.key(f, l): (f, l, k.pose, k.breath, k.cl, k.kit) for f, l, k in frames}
    with get_context('fork').Pool(int(os.environ.get('N', 8))) as p: return dict(zip(todo, p.map(one, todo.values(), 4)))
def capture(level, script, facing='right', x=88, y=50):
    """the frames a scene's own script plays, without its stage: [Frame]; script(me) -> generator"""
    import body as him
    c = Stage(176, 100); me = him.Him(c, x, y, level, facing); out = []; fwd = dict(right=(1, 0), left=(-1, 0), down=(0, 1), up=(0, -1))[facing]
    me.raw = lambda: {}; me.at = lambda name='rh': (0, -20)      # nobody draws here
    for _ in script(me):
        a, b = me.lastx, me.lasty if hasattr(me, 'lasty') else me.y; me.tick(); me.lasty = me.y; c.t += 1
        out.append(Frame(Pose(me.live()), 2, me.breath, me.cl, round(me.lift), (me.x - a) * fwd[0] + (me.y - b) * fwd[1]))
    return out
def merged(frames, f, level, D):                     # equal frames in a row are one that stands longer
    out = []
    for k in frames:
        px = seen(k, D, f, level)
        if out and out[-1][1] == px and out[-1][0].lift == k.lift and not k.hit and out[-1][0].ticks + k.ticks < 256: q = out[-1][0]; q.ticks += k.ticks; q.go += k.go
        else: out.append((copy.copy(k), px))
    return [q for q, _ in out]
def big(px): w, h = ((max(q[i] for q in px) - min(q[i] for q in px) + 1 for i in (0, 1)) if px else (0, 0)); return (w, h) if max(w, h) > 80 else None
def export(name, levels=(1, 2, 3)):                  # one level alone: game.py <file> <level>, three of them side by side are done soonest
    if COAT and max(levels) > COAT: sys.exit(f'weapon {max(levels)} on body {COAT}: no weapon is above his body (kb/design/forms.txt the level rule)')
    global CELL, X0, Y0; m = importlib.import_module(name + '_moves'); CELL, X0, Y0 = getattr(m, 'CELLS', (CELL, X0, Y0)); os.makedirs(GAME, exist_ok=True); bad = []
    A = {(n, f, l): m.moves(n, f, l) for l in levels for n in m.NAMES for f in FACINGS}; D = drawn([(f, l, k) for (n, f, l), fr in A.items() for k in fr])
    for l in levels:
        rows_ = [(n, f, merged(A[n, f, l], f, l, D)) for n in m.NAMES for f in FACINGS if A[n, f, l]]; im = Image.new('RGBA', (max(len(fr) for *_, fr in rows_) * CELL, len(rows_) * CELL)); marks = []; layers = {'': (im, set())}
        for r, (n, f, fr) in enumerate(rows_):
            for i, k in enumerate(fr):
                L = seen(k, D, f, l); at = D[k.key(f, l)][1]
                for lay_, px in L.items():
                    if not px: continue
                    if lay_ not in layers: layers[lay_] = (Image.new('RGBA', im.size), set())
                    im_, kinds = layers[lay_]; p = im_.load(); kinds.add(frozenset(px.items())); big(px) and bad.append(f'{n} {f} {i} level {l}: {lay_ or "body"} {big(px)}')
                    for (x, y), c in px.items():
                        if not (0 <= x + X0 < CELL and 0 <= y + Y0 < CELL): bad.append(f'{n} {f} {i} level {l}: {lay_} px at {x},{y} past his cell'); break
                        p[i * CELL + x + X0, r * CELL + y + Y0] = RGB[c] + (255,)
                marks.append(f'{n} {f} {i} ticks {k.ticks} ' + ' '.join(f'{h} {a + X0},{b + Y0}' for h, (a, b) in at.items()) + (f' lift {k.lift}' if k.lift else '') + (f' go {k.go:.1f}' if abs(k.go) > .05 else '') + (f' hit {k.hit}' if k.hit else ''))
        for lay_, (im, kinds) in layers.items(): (not lay_ or kinds) and im.save(f'{GAME}/{name}_{l}{lay_ and "_" + lay_}.png')
        bodies = [b for b in layers.pop('')[1] if b] or [{((0, 0), 'k')}]; open(f'{GAME}/{name}_{l}.txt', 'w').write('\n'.join(marks) + '\n'); W = max(max(q[0][0] for q in b) - min(q[0][0] for q in b) + 1 for b in bodies); H = max(1 - min(q[0][1] for q in b) for b in bodies)
        print(f'level {l}: {len(m.NAMES)} moves, {len(marks)} frames, {len(bodies)} bodies, {"".join(f"{len(v)} {n}, " for n, (_, v) in layers.items())}the widest {W}, the tallest {H} px')
    print('\n'.join(bad[:12]) or 'all inside their cells'); return not bad
def split(n, px):                                    # the store takes 80 px: a longer picture is two, the second named with a b, both drawn at the same place
    for a in (0, 1):
        s = [q[a] for q in px]
        if s and max(s) - min(s) >= 80: m = (max(s) + min(s)) // 2; return {n: {q: c for q, c in px.items() if q[a] <= m}, n + 'b': {q: c for q, c in px.items() if q[a] > m}}
    return {n: px}
def grass(w, h): return Stage(w, h).film(wait(1), n=1)[0].convert('RGB')
def lay(im, px, x, y, lift=0):
    p = im.load(); r = 12
    for a in range(-r, r + 1):
        for b in range(-2, 4):
            if (a / r) ** 2 + ((b - .5) / 2.8) ** 2 <= 1 and 0 <= x + a < im.width and 0 <= y + b < im.height: p[x + a, y + b] = RGB['g']
    for (a, b), c in px.items():
        if 0 <= x + a < im.width and 0 <= y + b - lift < im.height: p[x + a, y + b - lift] = RGB[c]
def look(name, move, level=2, every=1, w=64, h=60):
    m = importlib.import_module(name + '_moves'); R = {f: m.moves(move, f, level)[::every] for f in ('right', 'down', 'up')}; D = drawn([(f, level, k) for f, fr in R.items() for k in fr]); g = grass(w, h)
    n = max(map(len, R.values())); im = Image.new('RGB', (n * w, 3 * h))
    for r, (f, fr) in enumerate(R.items()):
        for i, k in enumerate(fr): q = g.copy(); L = seen(k, D, f, level); lay(q, {**L.get('under', {}), **L['dark' if os.environ.get('DARK') else ''], **L.get(os.environ.get('LAYER', 'jaw0'), next((L[n] for n in L if n[-1:].isdigit()), {})), **L.get(os.environ.get('LAYER', 'jaw0') + 'b', {}), **L.get('farunder', {}), **L.get('far', {}), **L['smear']}, w // 2, h - (42 if h > 90 else 10), k.lift); im.paste(q, (i * w, r * h))
    k = max(1, min(5, 1900 // im.width)); GAME_ = os.environ.get('OUT', f'{GAME}/look.png'); im.resize((im.width * k, im.height * k), 0).save(GAME_); print(move, [len(r) for r in R.values()], f'{k}x')
if __name__ == '__main__':
    import game                                      # one module for it and the weapon's file, WEAR too
    a = sys.argv[1:]; name = a.pop(0)
    if a and a[0] == 'look': game.look(name, a[1], *map(int, a[2:]))
    elif a and a[0] == 'prove': importlib.import_module(name + '_moves').prove()
    else: sys.exit(not game.export(name, *[(int(q),) for q in a[:1]]))
