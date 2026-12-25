# his_clips.py: every strip of his body the game draws, read out of src/game/art/player.zig: CLIPS {name: {dir: (tx, ty, frames, w, flip)}}.
# a cell is w tiles wide and 2 high; the middle of its lowest rows is the ground between his feet, as him.frame has it.
import os, re
HOME = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.abspath(os.path.join(HOME, *['..'] * 5)); D4 = ('down', 'up', 'right', 'left')
SRC = open(f'{ROOT}/src/game/art/player.zig').read()
def wide(tx, ty, n): return tx, ty, n, 3, False
def row4(tx): return tx, 4, 4, 1, False
def row(tx, ty, n): return {d: wide(tx + n * 3 * i, ty, n) for i, d in enumerate(D4)}
def four(tx, ty): return row(tx, ty, 4)
def carrying(tx, n): return {d: (tx + 10 * i, 15, n, 1, False) for i, d in enumerate(D4)}
def sideways(s, tx): n = s['right'][2]; return {**s, 'right': (tx, 1, n, 3, False), 'left': (tx + 12, 1, n, 3, False)}
def read_at(ty, left): return dict(down=wide(154, ty, 5), up=wide(184, ty, 5), right=wide(169, ty, 5), left=wide(154, left, 5))
def narrow(tx, n): return {d: (tx + n * i, 76, n, 1, False) for i, d in enumerate(D4)}
def bows(tx, top, n, w): return {d: (tx, top + 2 * i, n, w, False) for i, d in enumerate(D4)}
CALLS = dict(wide=wide, row4=row4, row=row, four=four, carrying=carrying, sideways=sideways, read_at=read_at, narrow=narrow, bows=bows)
def one(expr):
    expr = expr.strip().rstrip(',')
    if expr.startswith('.{'):
        v = {k: x for k, x in re.findall(r'\.(\w+) = (\w+)', expr)}; return int(v['tx']), int(v['ty']), int(v['frames']), int(v.get('w', 1)), v.get('flip') == 'true'
    return eval(expr, dict(CALLS))
def facings(body): return {d: one(re.search(rf'\.{d} = (\.\{{[^}}]*\}}|\w+\([^)]*\))', body)[1]) for d in D4}
CLIPS = {}
for name, body in re.findall(r'^pub const (\w+) = std\.enums\.EnumArray\(SheetStrip\.Dir, SheetStrip\)\.init\(\.\{(.*?)^\}\);', SRC, re.S | re.M): CLIPS[name] = facings(body)
for name, expr in re.findall(r'^pub const (\w+) = ((?:sideways|carrying|read_at)\(.*\));', SRC, re.M): CLIPS[name] = one(expr)
arcs = re.search(r'^pub const arcs = .*?^\}\);', SRC, re.S | re.M)[0]
for name, a, b in re.findall(r'^    \.(\w+) = (?:((?:four|row)\([^)]*\))|\.init\(\.\{(.*?)^    \}\)),', arcs, re.S | re.M): CLIPS[name] = one(a) if a else facings(b)
ARCS = re.findall(r'^    \.(\w+) = ', arcs, re.M)
for name, expr in re.findall(r'^    pub const (\w+_body) = ((?:narrow|row)\([^)]*\));', SRC, re.M): CLIPS['cat_' + name[:-5]] = one(expr)
for name, expr in re.findall(r'^    pub const (loose|walk) = bows\(([^;]*)\);', SRC, re.M): a = [7 if q.strip() == 'walk_frames' else int(q) for q in expr.split(',')]; CLIPS['bow_' + name] = bows(*a)
for name, tx, n in (('idle', 104, 2), ('move', 108, 6), ('hurt', 120, 1), ('hurt_flash', 122, 1), ('run', 124, 6)): CLIPS['bow_' + name] = bows(tx, 82, n, 2)
missing = [a for a in ARCS if a not in CLIPS]; assert not missing, missing
BOW_LEVELS = 3; BOW_ROWS = 8                          # the bow's bodies of level 2 and 3 lie 8 rows further down each
if __name__ == '__main__':
    print(len(CLIPS), 'clips', sum(s[2] for c in CLIPS.values() for s in c.values()), 'frames in four sides')
    for k, v in CLIPS.items(): print(k.ljust(18), v)
