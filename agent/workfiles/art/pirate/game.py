# game.py <hat> [look <move> [level] [every]]: his moves as the game takes them, three facings (left mirrors right), three levels.
# game/<hat>.py holds MOVES = {name: [Frame, ..] per facing} by moves(f, level); -> scratch/pirate/game/<hat>_<level>.png (a row a move
# and facing, a 64 px cell a frame, feet at 32, 56), <hat>_<level>_marks.txt (a line a frame), and the tiles it costs.
# a hat's file may have dress(px, f, level, pose): what its strips change on the body itself
# look: a move with the thing in his hand, right, down, up under each other -> scratch/pirate/game/<hat>_look.png
import importlib, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from base import *
UNSEEN = ('dash', 'land', 'hop')                       # drawn before his dash went under water: no row in the game
FACINGS = ('down', 'up', 'right'); CELL, X0, Y0 = 64, 32, 56; GAME = os.path.join(ROOT, 'agent/scratch/pirate/game')
class Frame:
    """pose: a Pose (right; up and down while his arms are simple) or a Front (down, up). ticks: 60 a second, a strip's frame is 2.
    ang, ang2: the angle of what the sword hand and the other hold, on the screen: 0 right, 90 down, -90 up; None: empty.
    behind, behind2: that thing is drawn behind his body. long, long2: how long it looks, in hundredths: 100 lies in the picture, 30
    points at the eye or away from it (then held(at, ang, long) of the hat's file draws it). hit: what lands on this frame, for the reader of the marks"""
    def __init__(s, pose, ticks=2, ang=None, ang2=None, behind=False, behind2=False, hit='', long=100, long2=100): s.long, s.long2 = long, long2; s.pose, s.ticks, s.ang, s.ang2, s.behind, s.behind2, s.hit = pose, ticks, ang, ang2, behind, behind2, hit
REST = dict(right=((-6, -4), (5, -4)), down=((-10, -4), (9, -4)), up=((9, -4), (-10, -4)))
def hands(f, level, p):                             # where the sword hand and the other are, px round his feet
    out_ = []
    if isinstance(p, Front):                        # facing us his sword hand is on the picture's left, from behind on its right
        for i in ((0, 1) if f == 'down' else (1, 0)):
            a = p.arms[i]; s = (-1, 1)[i]
            if a == 'gone': out_.append(None)
            elif a[0] == 'to': out_.append((math.floor(a[1] + p.x + .5), math.floor(a[2] + p.sink + .5)))
            else: out_.append((round(s * 10 - (s < 0) + a[0] + p.x), round(-4 + a[1] + min(1, p.sink))))
        return out_
    q = seen(f, copy.copy(p))
    return [arm(f, level, h, i, q)[2] if h else (r[0], r[1] + round(p.sink)) for i, (h, r) in enumerate(zip((q.near, q.far), REST[f]))]
import copy
DRESS = [None]                                       # the loaded hat's own
def body_cell(f, level, hatname, p): px = drawn(f, level, hatname, copy.copy(p)).px; return DRESS[0](px, f, level, p) if DRESS[0] else px
def boxed(px): w = max(max(-x, x + 1) for x, _ in px); h = Y0 - (Y0 + min(y for _, y in px)); return -(-2 * w // 16) * (-(-(h + 4) // 16))
def load(hatname): sys.path.insert(0, os.path.join(MINE, 'game')); m = importlib.import_module(hatname + '_moves'); DRESS[0] = getattr(m, 'dress', None); return m
def bow(hatname, level):                              # the change of weapon to this hat (swap_moves.py's files), a row a facing: bare headed but for the last frame; the bare bodies are one for all hats
    at = f'{GAME}/swap/body_{level}'; im = Image.open(at + '.png'); marks = open(at + '_marks.txt').read().splitlines(); n = len(marks) // len(FACINGS); last = im.width // CELL - len(HATS) + list(HATS).index(hatname); out_ = Image.new('RGBA', (n * CELL, im.height))
    for i in range(n): c = i if i < n - 1 else last; out_.paste(im.crop((c * CELL, 0, (c + 1) * CELL, im.height)), (i * CELL, 0))
    return out_, marks
def own_deeds(im, hatname, level):                    # his change and his dash (game/morph_moves.py) laid under the hat's own rows
    import morph_moves; rows_ = morph_moves.rows(hatname, level); out_ = Image.new('RGBA', (max(im.width, max(len(q) for _, _, q in rows_) * CELL), im.height + len(rows_) * CELL)); out_.paste(im, (0, 0)); p = out_.load(); marks = []
    for r, (_, _, line) in enumerate(rows_):
        for i, (px, mark) in enumerate(line):
            marks.append(mark)
            for (x, y), c in px.items(): assert 0 <= x + X0 < CELL and 0 <= y + Y0 < CELL, mark; p[i * CELL + x + X0, im.height + r * CELL + y + Y0] = RGB[c] + (255,)
    return out_, marks
def export(hatname):
    m = load(hatname); os.makedirs(GAME, exist_ok=True); bad, seen_, n_marks = [], set(), []; tiles = 0
    for level in (1, 2, 3):
        marks = []
        rows_ = [(n, f, fr) for f_ in (m.moves,) for n in m.NAMES if n not in UNSEEN for f in FACINGS for fr in [f_(n, f, level)]]; wide = max(len(fr) for _, _, fr in rows_); im = Image.new('RGBA', (wide * CELL, len(rows_) * CELL)); p = im.load()
        for r, (n, f, fr) in enumerate(rows_):
            for i, k in enumerate(fr):
                px = body_cell(f, level, hatname, k.pose); key = frozenset(px.items())
                for (x, y), c in px.items():
                    if not (0 <= x + X0 < CELL and 0 <= y + Y0 < CELL): bad.append(f'{n} {f} {i} level {level}: px at {x},{y} past his cell'); break
                    p[i * CELL + x + X0, r * CELL + y + Y0] = RGB[c] + (255,)
                if key not in seen_: seen_.add(key); tiles += boxed(px)
                a, b = hands(f, level, k.pose); say = lambda h: f'{h[0] + X0},{h[1] + Y0}' if h else '-'; num = lambda v: '-' if v is None else str(round(v))
                marks.append(f'{n} {f} {i} ticks {k.ticks} hand {say(a)} {num(k.ang)}{" behind" if k.behind else ""}{f" long {k.long}" if k.long != 100 else ""} off {say(b)} {num(k.ang2)}{" behind" if k.behind2 else ""}{f" long {k.long2}" if k.long2 != 100 else ""}' + (f' hit {k.hit}' if k.hit else ''))
        im, more = own_deeds(im, hatname, level); marks += more; swap_, more = bow(hatname, level); all_ = Image.new('RGBA', (max(im.width, swap_.width), im.height + swap_.height)); all_.paste(im, (0, 0)); all_.paste(swap_, (0, im.height)); im = all_; marks += more
        im.save(f'{GAME}/{hatname}_{level}.png'); open(f'{GAME}/{hatname}_{level}_marks.txt', 'w').write('\n'.join(marks) + '\n'); n_marks.append(len(marks))
    print(hatname, len({n for n, _, _ in rows_}), 'moves', max(n_marks), 'frames a level,', len(seen_), 'bodies', tiles, 'tiles'); print('\n'.join(bad[:20]) or 'all inside their cells'); return not bad
def shown(m, hatname, f, level, k):                 # a frame with what he holds, his fist over it
    out_ = {}; body_ = body_cell(f, level, hatname, k.pose); hs = hands(f, level, k.pose); front_ = []
    for h, ang, long, behind, held in zip(hs, (k.ang, k.ang2), (k.long, k.long2), (k.behind, k.behind2), (m.held(level), m.off(level))):
        if h is None or ang is None or held is None: continue
        th = held(h, ang) if long == 100 else held(h, ang, long); fist = {p: c for p, c in body_.items() if abs(p[0] - h[0] + .5) < 2.6 and abs(p[1] - h[1]) < 2.6 and c in 'ouk'}
        if behind: lay(out_, th)
        else: front_.append((th, fist))
    lay(out_, body_)
    for th, fist in front_: lay(out_, th); lay(out_, fist)
    return Cell(out_, True)
def look(hatname, name, level=2, every=1):
    m = load(hatname); rows_ = [m.moves(name, f, level)[::every] for f in ('right', 'down', 'up')]; W_, H_ = 112, 96; im = Image.new('RGB', (W_ * max(map(len, rows_)), H_ * 3)); g = grass_(W_, H_)
    for r, (f, fr) in enumerate(zip(('right', 'down', 'up'), rows_)):
        for i, k in enumerate(fr): q = g.copy(); paint(q, shown(m, hatname, f, level, k), W_ // 2, 72); im.paste(q, (i * W_, r * H_))
    k = max(1, min(4, 1900 // im.width)); im.resize((im.width * k, im.height * k), 0).save(f'{GAME}/{hatname}_look.png'); print(name, [len(r) for r in rows_], f'{k}x')
if __name__ == '__main__':
    a = sys.argv[1:]
    if 'look' in a: i = a.index('look'); look(a[0], a[i + 1], int(a[i + 2]) if len(a) > i + 2 else 2, int(a[i + 3]) if len(a) > i + 3 else 1)
    else: sys.exit(not export(a[0]))
