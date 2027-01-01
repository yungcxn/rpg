# change_moves.py: his change, the Old Wound (../morph_wound.py, picked 12-31), for game.py: in and back, a picture a frame of the clip (its hit stop too), by his body's level. layers low to
# high: uthorn, man1 to man5 (the man in the coat of his own level), him, thorn. wrist and ankle: where his chains hang from, as soon as he stands. the sword and what flies off are
# changesteel_moves.py and changefx_moves.py, by the sword's level, on the same frames. the game's own: turf and dust, petals, chains, jolts
from game import *
import sys; sys.path.append(MINE)
import morph_kit as K, morph_wound as W, zombie, thorn
from PIL import Image
NAMES = ('into', 'back'); FROM = dict(into=8, back=80); TO = dict(into=60, back=112); END = 176      # frames of the clip
SWAY = 72; COATS = (1, 2, 3, 4, 5); FLIES = ('wwkp', 'uuww', 'WWyb', 'uuw', 'wwk')      # what of the bits is the clip's own: old blood, cloth, steel, rust
class Shot:                                          # one frame: what he is made of, px round his feet, and the loose things round them
    def __init__(s, me): s.L = me.L; s.lift = round(me.lift); s.t = me.c.t; s.shake = (me.c.t % 2) * me.tremble; s.bits = []; s.lies = []; s.air = {}; s.stands = {}; s.held = False
class Reel:
    """stands in for the stage's own canvas: takes down what he wears and the named things, draws nothing. a hit stop is the same shot again"""
    def __init__(s, c): s.c = c; s.frames = []; s.shots = []; s.now = None
    def frame(s): s.now = None; s.stopped = True
    def _seen(s): s.now = s.now or Shot(s.c.me); return s.now
    def _in(s, cell, x, y, lift=0): me = s.c.me; dx, dy = round(x) - round(me.x), round(y) - round(lift) - round(me.y); return {(a + dx, b + dy): v for (a, b), v in cell.px.items()}
    def put(s, cell, x, y, lift=0, flip=False, shadow=True, z=0):
        n = getattr(cell, 'named', None); q = s._seen()
        if n: getattr(q, n).update(s._in(cell, x, y, lift))
    def flat(s, cell, x, y): s._seen()
    def over(s, *a): pass
    def _close(s):
        if s.now:
            for b in s.c.bits:
                if b.ours: (s.now.lies if b.down else s.now.bits).append((b.born, s._in(b.cell(), b.x, b.y, 0 if b.down else b.up)))
        else: s.now = copy.copy(s.shots[-1]); s.now.held = True
        s.shots.append(s.now); s.frames.append(Image.new('RGB', (1, 1)))
@functools.lru_cache(maxsize=None)
def reel(f, level, coat=3):
    K.COAT[0] = coat; K.END, was = END - 112, K.END; out = []
    class Set(K.Stage):
        def __init__(s, *a, **k): super().__init__(*a, **k); s.sc = Reel(s); out.append(s.sc); keys_now(s)
        def bit(s, *a, **k): super().bit(*a, **k); b = s.bits[-1]; b.ours = b.ramp in FLIES; b.born = len(s.sc.shots)
    stage_, K.Stage = K.Stage, Set
    try: K.morph(level, W.into, W.back, face=f, n=END, tell=False, **W.SIDES[f])
    finally: K.Stage, K.END, K.COAT[0] = stage_, was, 3
    return out[0].shots
def keys_now(c): import keys; keys.NOW[0] = lambda: len(c.sc.frames)
def laid(px, q): return {(x + q.shake, y - q.lift): v for (x, y), v in px.items()}
def posed(q, f, level, name):                        # him in a pose as the game lays him: thorn behind, steel behind, himself, steel before, thorn before
    p = copy.copy(q.L['pose']); p = p if f == 'right' else zombie.faced(p, 1 if f == 'down' else -1); p.t = (q.t - dict(into=58, back=78)[name]) % SWAY; under, usteel, him, steel, over = zombie.parts(level, f, p); k = q.L['k']
    if k < 1: d, top = W.budded({**under, **over} or {(0, 0): 1}, f); under, over = ({a: v for a, v in px.items() if d[a] < top * k} for px in (under, over))
    return dict(uthorn=under, usteel=usteel, him=him, steel=steel, thorn=over)
def marks(q, f, level):                              # where his chains hang from
    if 'pose' not in q.L: return {}
    p = copy.copy(q.L['pose']); p = p if f == 'right' else zombie.faced(p, 1 if f == 'down' else -1); return {n: (round(at[0]) + q.shake, round(at[1]) - q.lift) for n, at in (('wrist', zombie.ring_at(level, f, p)), ('ankle', zombie.ankle_at(level, f, p)))}
def frame(name, f, level, i):
    q = reel(f, level)[i]; L = {}
    if 'pose' in q.L: P_ = posed(q, f, level, name); L = {'uthorn': P_['uthorn'], '': P_['him'], 'thorn': P_['thorn']}
    else:
        for coat in COATS: L[f'man{coat}'] = reel(f, level, coat)[i].L['man']
        L[''] = q.L['body']
    at = marks(q, f, level) or frame_marks(name, f, level, i); return Frame({n: laid(px, q) for n, px in L.items() if px}, 2, at)
def frame_marks(name, f, level, i):                  # back: they let go where they hung last
    if name == 'into': return {}
    S_ = reel(f, level); return next(marks(S_[j], f, level) for j in range(i, 0, -1) if 'pose' in S_[j].L)
def moves(name, f, level): return [frame(name, f, level, i) for i in range(FROM[name], TO[name])]
