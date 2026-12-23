# base.py: the leopard's shared body in tones (A light B mid C shade M mark D mark's middle; P Q boots; L eye), as parts
import math, os, re, sys
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
import parts as P_
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'parts')
INK = 'k'
# rosettes: (dx, dy, 1 = its warm middle)
SHAPE = {k: [(i, j, int(c == 'o')) for j, r in enumerate(v.split('/')) for i, c in enumerate(r) if c != '.'] for k, v in dict(
    a='xx/xo', b='xx/ox', c='xo/xx', d='ox/xx', h='xx', v='x/x', q='xx/xx', l='x./xx', j='.x/xx', r='xx/x.', t='xx/.x', R='xx./xox/.xx', S='.xx/xox/xx.').items()}
HEAD_D = '''
.kkk..kkk.
kAAAkkAABk
kAAAAAAABk
.kLkAAkLk.
kALkAAkLBk
kAAAkkAABk
kAAANNABBk
.kAAAABBk.'''
CHEST_D = '''
..AAAAAABB..
AAABBBBBBBBC
AAAAAAAAABBB
AAAAAAAAABBB
AAAAABAAABBC
kAAAACAAABBk
kBCCBCBCCCCk
.AAABAABBBC.
.MMABABBBBC.
.MDABABBBMM.
..MABABBBDM.
..AAABABBC..'''
PELVIS_D = '''
..AAABBBBC..
.AAAABBBBBC.
.AMMABBBMMC.
.MDABkkBDMC.
.AMMBkkBBMC.
.AAAkkkkBBC.
.AAAB..BBBC.'''
LEGS_D = '''
..PPP....PPQ..
..PPP....PPQ..
..PPP....PPQ..
..PPP....PPQ..
.PPPP....PPPQ.
.PPPP....PPPQ.'''
ARM_D = '''
.......
....AAA
..AAAAA
.AAMMAA
.AMDAAk
.AAMABk
.AAAABk
..AABk.
..AABk.
.AAABk.
.MMABk.
.MDMBk.
.AAABk.
..AAk..
.AAABk.
.AAABk.'''
# facing right: today's side body px for px (a_right_1), K its ink rosettes, Q the dark far leg behind the near one
HEAD_R = '''
..kkk........
.kAuAkkk.....
kAAAAAAAk....
kAAMMAAAkk...
kAAAAAALkAk..
kBAAAAAAAAuk.
kBMMAAAAAAAk.
kBBAAAAAkkk..'''
CHEST_R = '''
..kAkBBMMAk..
.kAMMABBBBBk.
kkkAAAAAABBk.
kkAAAAAABBBBk
kAAAAKKABBBBk
kAABAAAABKKBk
kKDKAAAAKDBk.
kAKKBAAABkk..
.kABBAAABB...
.kKKBBBBBB...
.kAKBBBBBB...'''
PELVIS_R = '''
kAABBBBBB..
kAKDKBBBB..
kAAKKBBBB..
.AAAkkABBk.
..kkAkABBkC
....kAABBBk
.....kABBBk'''
LEGS_R = '''
.....kPPPkQk
.....kPPPkQk
.....kPPPkQk
.....kPPPkQk
.....kPPPkQQk
.....kPPPkQQk'''
ARM_R = '''
..kkBk..
kkAABk..
kDkAABk.
.kAAAABk
..AKKABk
..kBBBBk
..kkkk..'''
def g(t): return [r for r in t.strip().split('\n')]
def mirror(rows):
    """the arm on the shaded side: the same shape turned round, a tone darker, its outer px darkest"""
    out = []
    for r in rows:
        q = [{'A': 'B'}.get(c, c) for c in r[::-1]]
        last = max((i for i, c in enumerate(q) if c in 'ABC'), default=None)
        if last is not None: q[last] = 'C'
        out.append(''.join(q))
    return out
def light(rows, share=.62):
    """the lit side reaches over the middle: B left of share turns A, G turns F"""
    n = int(len(rows[0]) * share); return [r[:n].replace('B', 'A').replace('G', 'F') + r[n:] for r in rows]
def paint(rows, m): return [''.join(m.get(c, c) for c in r) for r in rows]
class Fig:
    def __init__(s, coat):
        s.coat = {'K': 'k', **coat}; s.parts = []; s.beats = {'breath': '0,0 0,0 0,0 0,0 0,1 0,1 0,1 0,1', 'hem2': '0,0 0,1 0,0 0,0 0,0 0,-1 0,0 0,0',
                                                'hem': '0,1 0,0 0,0 0,0 0,-1 0,0 0,0 0,0'}
        s.lights = {}; s.raw = {}; s.free = list('ACDEFGHIJKLMNPQRSTUVXYZ0123456789&%$+=*!?~^@_:;<>|abcdhjmqtvxz')
    def add(s, name, x, y, rows, on=None, move='still', z=0, cover=0, coat=None):
        rows = g(rows) if isinstance(rows, str) else rows
        w = max(len(r) for r in rows); rows = [r.ljust(w, '.') for r in rows]
        s.raw[name] = (name, x, y, rows, on, move, z, cover)
        s.parts = [p for p in s.parts if p[0] != name] + [(name, x, y, paint(rows, {**s.coat, **(coat or {})}), on, move, z, cover)]
    def recoat(s, name, coat):
        if name in s.raw: s.add(*s.raw[name], coat)
    def bare(s):
        """the trunk and arms without the marks of level 1: each set lays its own rosettes over its gear's free fur"""
        for n in ('arml', 'armr', 'chest', 'pelvis'):
            if n in s.raw:
                o = list(s.raw[n]); o[3] = [re.sub('[MD]', lambda m, r=r: next((c for c in r[:m.start()][::-1] + r if c in 'ABC'), 'A'), r) for r in o[3]]
                if n == 'chest' and s.face == 'down': o[3] = o[3][:6] + ['kACCCBCCCCBk'] + ['.AAAAABBBBC.'] * 5
                s.add(*o)
    def spots(s, text, on, core=None):
        """text: "x,y<shape>" in cell px at rest, a shape of SHAPE; on: colour by the tone it lies on (A B C).
        a rosette stays on the one part under its first px and never lies on gear or ink"""
        z = lambda p: p[6]; fur = ('arml', 'armr', 'arm', 'chest', 'pelvis', 'collar', 'ruff', 'furl', 'furr', 'fur')
        for w in text.split():
            x, y, k = re.fullmatch(r'(\d+),(\d+)(\w)', w).groups(); own = None
            for dx, dy, c in SHAPE[k]:
                q = (int(x) + dx, int(y) + dy)
                top = [p for p in sorted(s.parts, key=z) if 0 <= q[1] - p[2] < len(p[3]) and 0 <= q[0] - p[1] < len(p[3][0]) and p[3][q[1] - p[2]][q[0] - p[1]] != '.']
                if not top or top[-1][0] not in fur: continue
                p = top[-1]; own = own or p[0]; tone = s.raw[p[0]][3][q[1] - p[2]][q[0] - p[1]]; tone = {'F': 'A', 'G': 'B', 'H': 'C'}.get(tone, tone)
                if p[0] != own or tone not in 'ABC' or c and not core: continue
                r = p[3][q[1] - p[2]]; i = q[0] - p[1]; p[3][q[1] - p[2]] = r[:i] + (core if c else on['ABC'.index(tone)]) + r[i + 1:]
    def light(s, eight):
        for k, v in s.lights.items():
            if v == eight: return k
        k = s.free.pop(0); s.lights[k] = eight; return k
    def anim(s, name, frames, z=0, on=None, move='still'):
        """frames: 8 dicts (x, y) -> colour; laid down as one part whose px switch by frame"""
        px = set().union(*frames); x0 = min(x for x, _ in px); y0 = min(y for _, y in px); x1 = max(x for x, _ in px); y1 = max(y for _, y in px)
        rows = []
        for y in range(y0, y1 + 1):
            r = ''
            for x in range(x0, x1 + 1):
                e = ''.join(f.get((x, y), '.') for f in frames); r += e[0] if len(set(e)) == 1 else s.light(e)
            rows.append(r)
        s.parts.append((name, x0, y0, rows, on, move, z, 0))
    def write(s, key):
        """the tail last: where it would touch the body it leaves one px free, which parts.py inks"""
        s.put(key); rest = P_.draw(f'{OUT}/{key}.txt')
        s.anim('tail', [{q: c for q, c in f.items() if rest[i][q[1]][q[0]] == '.'} for i, f in enumerate(s.tail)], z=-5); s.put(key)
        full = P_.draw(f'{OUT}/{key}.txt'); N4 = ((1, 0), (-1, 0), (0, 1), (0, -1))
        plug = [{(x, y): 'k' for y in range(1, 46) for x in range(1, 63) if c[y][x] == '.' and all(c[y + b][x + a] != '.' for a, b in N4)} for c in full]
        if any(plug): s.anim('plug', plug, z=-6); s.put(key)
    def put(s, key):
        o = [f'# leopard {key}: written by src/sets.py; change it there']
        for k, v in s.beats.items(): o.append(f'beat {k} {v}')
        for k, v in s.lights.items(): o.append(f'light {k} {v}')
        for n, x, y, rows, on, mv, z, cov in s.parts:
            o.append(f'part {n} at {x} {y}' + (f' on {on}' if on else '') + (f' move {mv}' if mv != 'still' else '') + (f' z {z}' if z else '') + (f' cover {cov}' if cov else ''))
            o += rows
        open(f'{OUT}/{key}.txt', 'w').write('\n'.join(o) + '\n')
def tail(fig, poses, order, thick=0, tip='M'):
    """poses: (x, y, rows) drawn by hand, T its tip; order: 8 pose numbers; thick: a px more on top"""
    out = []
    for x, y, rows in poses:
        px = {(x + i, y + j): c for j, r in enumerate(g(rows)) for i, c in enumerate(r) if c != '.'}
        if thick: px = {**{(i, j + 1): {'A': 'B'}.get(c, c) for (i, j), c in px.items()}, **px}
        coat = fig.coat if fig.face == 'down' else {**fig.coat, 'M': {'k': 'n' if fig.coat['A'] == 'W' else 'w'}.get(fig.coat['M'], fig.coat['M']), 'B': 'n' if fig.coat['A'] == 'n' else fig.coat['B']}
        out.append({q: coat.get(tip if c == 'T' else c, tip if c == 'T' else c) for q, c in px.items()})
    fig.tail = [out[i] for i in order]
def body(coat, face, brow=None):
    f = Fig(coat); f.face = face
    if face == 'down':
        f.add('legs', 25, 41, LEGS_D, z=1); f.add('pelvis', 26, 34, PELVIS_D, z=2)
        f.add('chest', 26, 23, CHEST_D, move='breath', z=3)
        f.add('arml', 22, 23, ARM_D, on='chest', move='hem', z=4); f.add('armr', 35, 23, mirror(g(ARM_D)), on='chest', move='hem', z=4)
        f.add('head', 27, 16, HEAD_D, on='chest', z=6)
    else:
        f.add('legs', 26, 41, LEGS_R, z=1); f.add('pelvis', 25, 34, PELVIS_R, z=2)
        f.add('chest', 25, 23, CHEST_R, move='breath', z=3)
        f.add('head', 28, 15, HEAD_R, on='chest', z=4)
        f.add('arm', 31, 31, ARM_R, on='chest', z=6)
    return f
