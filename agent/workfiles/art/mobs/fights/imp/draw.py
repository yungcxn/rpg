# draw.py: the imp's whole frames from three sides, one set for all three of them; walk1_r and wind_r are the pick px for px
# small, all horn, claw and tail: what he does is told by where the red hands are; burnt he is soot, sits, and his hands glow
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); ROSTER = os.path.join(HERE, '..', '..', 'roster', 'imp'); sys.dont_write_bytecode = True
sys.path.insert(0, ROSTER)
from pix import Fig, tube, poly, disc, ink, Cell, clean
from stage import cells
OUT = '/home/can/Documents/rpg/agent/scratch/mobs/check/imp_draw.png'
B = ('k', 'w', 'r'); H = ('u', 's', 'W'); PAW = ('w', 'r', 'r')
FACE = '''
..rrrrww..
.rrrrwwww.
rrrwwwwwwk
rkkwwwwkkw
wsskwwkssw
wwskwwksww
.wwwkkwww.
..wwwwww..
...wwww...'''
GRIN = '''
..rrrrww..
.rrrrwwww.
rrrwwwwwwk
rkkwwwwkkw
wsskwwkssw
wwskwwksww
.wwwwwwww.
.kWkWWkWk.
..kkkkkk..'''
TONGUE = '''
..rrrrww..
.rrrrwwww.
rrrwwwwwwk
rkkwwwwkkw
wsskwwkssw
wwskwwksww
.kWkWWkWk.
.wkkiikkw.
...kiik...
....ii....'''
UPWARD = '''
..rrrrww..
.rksrwskw.
rrssrwssww
rrrwkkwwww
wwwkWWkwww
wwwkrrkwww
.wwwkkwww.
..wwwwww..'''
SCREAM = '''
..rrrrww..
.kkrrwwkk.
kWWkwwkWWk
kWkkwwkkWk
wkkwwwwkkw
wwkWWWWkww
.wkkkkkkw.
.wkrrrrkw.
..kkkkkk..'''
DAZED = '''
..rrrrww..
.rrrrwwww.
rrkkrwkkww
rkWWkkWWkw
wkWkkkkWkw
wwkkwwkkww
.wwwwwwww.
.wwkWkWww.
...wwww...'''
BACK = '''
..rrrrww..
.rrrrwwww.
rrrrwwwwww
rrrwwwwwww
rwwwwwwwwk
wwwwwwwwkk
.wwwwwwkk.
..wwwwkk..'''
SIDE = '''
..rrrrr....
.rrrrrrw...
rrrrwwwww..
rrwwwkkkkk.
rwwwwkssk..
rwwwwkkswrr
wwwwwwwwwwr
.wwwwwwwkk.
..kkwwww...
.....ww....'''
SIDETONGUE = '''
..rrrrr....
.rrrrrrw...
rrrrwwwww..
rrwwwkkkkk.
rwwwwkssk..
rwwwwkkswrr
wwwwwwwwwwr
.wwwwkWkWk.
..kkwwkiiik
.....wwkkii'''
SIDEUP = '''
..rrrrr.rr.
.rrrkkkwwr.
rrrrkskwwk.
rrwwkkwwkWk
rwwwwwwkrk.
wwwwwwwwkk.
.wwwwwwwww.
..kkwwww...'''
SIDESHOUT = '''
..rrrrr....
.rrrrkkk...
rrrrkWWWk..
rrwwkWkWkr.
rwwwwkkkwrr
wwwwwwwwwwr
wwwwkWkWk..
.wwwkrrrk..
..kkwkkkk..
.....ww....'''
SIDEDAZED = '''
..rrrrr....
.rrrrkkk...
rrrrkWWWk..
rrwwkWkWk..
rwwwwkkkwrr
wwwwwwwwwwr
.wwwwwwwkk.
..kkwkWkW..
.....ww....'''
def tidy(f, table=None):                        # lone px go, the face keeps every one of its own
    q = clean(f.cell()); q = q.recolour(table) if table else q; [q.px.__setitem__(p, (FEAT if table else {}).get(v, v)) for p, v in getattr(f, 'face', {}).items() if f.px.get(p) == v]; return q
def face(f, rows, x, y):
    f.stamp(rows, x, y); l = rows.split(); f.face = {(x + i, y - len(l) + 1 + j): c for j, r in enumerate(l) for i, c in enumerate(r) if c != '.'}
PALM = '''
r.r.r
rwrwr
.rrr.'''
SOOT = {'w': 'n', 'r': 'b', 'u': 'w', 's': 'u', 'W': 's'}            # a singed imp: soot blue, brown horns
FEAT = {'w': 'n', 'r': 'b'}
def horns(f, x, y, dy=0):
    for s in (-1, 1): f.limb(H, (x + s * 3, y - 7, 1.7), (x + s * 7, y - 8.5, 1.6), (x + s * 8.5, y - 12 + dy, 1.3), (x + s * 7, y - 14.5 + dy, .9))
def ears(f, x, y, down=0):
    for s in (-1, 1): f.body(B, (x + s * 4, y - 5), (x + s * 9, y - 6 + down), (x + s * 5, y - 1), d=1)
def tail(f, *p, up=1):
    f.limb(B, *p); x, y, _ = p[-1]; f.body(('w', 'r', 'r'), (x - 3, y + 1 * up), (x, y - 5 * up), (x + 4, y + 2 * up), (x, y), d=1)
def leg(f, x, y, to, up):
    f.limb(B, (x, y, 2.1), (max(x, to) + 1, y + 3 - up, 1.8), (to - 1, -2 - up, 1.5)); f.body(B, (to - 3, -up), (to - 2, -3 - up), (to + 1, -3 - up), (to + 4, -up), d=1)
def paw(f, x, y, kind):                         # fist, open palm, or the big hand that comes at you
    x, y = round(x), round(y)
    if kind == 'fist': f.fist(x, y, PAW)
    elif kind == 'palm': f.stamp(PALM, x - 2, y + 1)
    else: f.stamp('.rrr.\nrrrrw\nrrrww\nrkrkr\nr.r.r', x - 2, y + 2)
D = dict(                                       # hip and foot of each leg (up, out), arms (elbow, hand, kind), head, body lift; left hand first
    walk1=dict(leg=((0, 0), (0, 0)), arm=(((-8, -8), (-7, -4), 'fist'), ((8, -8), (7, -4), 'fist')), head=(0, -9)),
    walk2=dict(leg=((3, 2), (3, 2)), arm=(((-9, -12), (-12, -9), 'palm'), ((9, -12), (12, -9), 'palm')), head=(0, -11), up=2),
    catch=dict(leg=((0, 1), (0, 1)), arm=(((-11, -11), (-13, -19), 'palm'), ((11, -11), (13, -19), 'palm')), head=(0, -10), up=1),
    wind=dict(leg=((0, 1), (0, 1)), arm=(((-10, -10), (-11, -18), (-6, -23.5), 'fist'), ((10, -10), (11, -18), (6, -23.5), 'fist')), head=(0, -9), up=1),
    hit=dict(leg=((3, 4), (0, 3)), arm=(((-11, -8), (-9, -2), 'big'), ((9, -6), (3, -1), 'big')), head=(0, -10), up=1),
    taunt=dict(leg=((0, 0), (4, 3)), arm=(((-12, -10), (-12, -16), 'palm'), ((12, -10), (12, -16), 'palm')), head=(-1, -10), up=1),
    scream=dict(leg=((0, 3), (4, 1)), arm=(((-10, -10), (-12, -18), (-7, -24), 'fist'), ((10, -10), (12, -18), (7, -24), 'fist')), head=(0, -9), up=1))
MASK = dict(walk1=FACE, walk2=GRIN, catch=UPWARD, wind=FACE, hit=GRIN, taunt=TONGUE, scream=SCREAM)
def even(pose, back):
    q = D[pose]; f = Fig(); u = q.get('up', 0); x, y = q['head']; wag = {'walk2': 3, 'taunt': 4}.get(pose, 0)
    if not back: tail(f, (3, -6 - u, 1.4), (9, -5 - u, 1.3), (12, -8 - u, 1.2), (13 + (pose in ('wind', 'scream', 'catch', 'taunt')) * 2, -11 - u - wag, 1)) if pose != 'hit' else tail(f, (2, -10, 1.4), (10, -13, 1.3), (14, -17, 1.2), (13, -21, 1))
    def arms():
        for s, a in zip((-1, 1), q['arm']):
            *pts, kind = a
            if back and pose == 'hit': pts = [(s * 9, -14), (s * 5, -23 - (s > 0))]; kind = 'palm'
            f.limb(B, (s * 4, -10 - u, 1.7), *[(a, b, 1.5) for a, b in pts]); paw(f, *pts[-1], kind)
    if back and pose in ('wind', 'catch', 'hit') or pose == 'hit': arms()
    for s, (up, w) in zip((-1, 1), q['leg']):
        f.limb(B, (s * 2, -7 - u, 2), (s * (5 + w), -5 - up, 1.8), (s * (3 + w), -1.6 - up, 1.5)); f.body(B, (s * (3 + w) - 3, -up), (s * (3 + w) - 2, -3 - up), (s * (3 + w) + 2, -3 - up), (s * (3 + w) + 3, -up), d=1)
    f.body(B, (-5, -12 - u), (5, -12 - u), (3, -4 - u), (-3, -4 - u), d=1)
    if back: tail(f, (0, -5 - u, 1.6), (6, -3 - u, 1.4), (11, -6 - u, 1.3), (11, -11 - u - wag, 1))
    if not back and pose in ('walk1', 'walk2', 'wind', 'scream', 'taunt') or back and pose in ('walk1', 'walk2'): arms()
    horns(f, x, y); ears(f, x, y); face(f, BACK if back else MASK[pose], x - 5, y + (pose == 'taunt'))
    if not back and pose == 'catch': arms()
    return tidy(f)
def moon():                                     # the taunt from behind: bent over, tail up, a slap on it
    f = Fig()
    for s in (-1, 1): f.limb(H, (s * 4, -6, 1.7), (s * 11, -5, 1.7), (s * 14, -8, 1.4), (s * 13, -12, .9))
    for s in (-1, 1): f.limb(B, (s * 3, -8, 2.2), (s * 6, -5, 1.9), (s * 5, -1.6, 1.6)); f.body(B, (s * 5 - 3, 0), (s * 5 - 2, -3), (s * 5 + 2, -3), (s * 5 + 3, 0), d=1)
    f.limb(B, (5, -14, 1.7), (13, -17, 1.6), (12, -11, 1.5)); f.stamp('''
...rrrkrrr...
..rwwwkrwww..
.rrwwwkrrwww.
rrwwwwkrwwwwk
rwwwwwkwwwwwk
rwwwwwkwwwwkk
.wwwwkkkwwwk.
..wwkkkkkwk..''', -6, -6); tail(f, (0, -14, 1.6), (2, -18, 1.4), (-2, -21, 1.2), (1, -25, 1)); f.stamp(PALM, 7, -8); return clean(f.cell())
def sit(back):                                  # out: sits in his own soot, the burnt hands held off him
    f = Fig()
    if not back: tail(f, (5, -3, 1.4), (11, -2, 1.3), (15, -2, 1.1))
    f.body(B, (-5, -9), (5, -9), (6, -1), (-6, -1), d=1)
    if not back:
        for s in (-1, 1): f.limb(B, (s * 4, -3, 2), (s * 8, -2.5, 1.8)); f.stamp('.rr.\nrrrw\nrwwk\n.rr.', s * 9 - 2, 0)
    else:
        for s in (-1, 1): f.limb(B, (s * 5, -3, 1.9), (s * 9, -1.6, 1.4))
        tail(f, (0, -2, 1.6), (7, -1.4, 1.3), (12, -2, 1.1))
    horns(f, 0, -6, 1); ears(f, 0, -6, 4); face(f, BACK if back else DAZED, -5, -6)
    q = tidy(f, SOOT); g = Fig(); g.px = dict(q.px)
    for s in (-1, 1): g.limb(('k', 'n', 'b'), (s * 5, -7, 1.6), (s * 11, -8, 1.5), (s * 12, -12, 1.4)); g.stamp('o.s.o\nroror\n.rrr.', s * 13 - 2, -12)
    return g.cell()
S = dict(                                       # tail, far foot, near foot, body, head, near arm (elbow.., hand), far arm; feet (to, up)
    walk2=dict(tail=((-3, -7, 1.5), (-9, -9, 1.4), (-13, -6, 1.3), (-16, -9, 1)), far=(3, -8, 6, 5), near=(-2, -8, -2, 3), body=((-6, -13), (2, -14), (3, -6), (-4, -6)), head=(3, -11), arm=((-7, -9), (-10, -12), 'palm'), off=((7, -11), (12, -13), 'palm')),
    catch=dict(tail=((-3, -5, 1.5), (-9, -4, 1.4), (-14, -6, 1.3), (-15, -10, 1)), far=(1, -7, 6, 0), near=(-2, -7, -5, 0), body=((-7, -12), (0, -13), (3, -6), (-3, -5)), head=(-1, -10), arm=((5, -10), (12, -17), 'palm'), off=((6, -14), (8, -23), 'palm')),
    hit=dict(tail=((-6, -8, 1.5), (-12, -10, 1.4), (-15, -14, 1.3), (-13, -18, 1)), far=(4, -7, 9, 0), near=(-3, -6, -10, 1), body=((-7, -10), (2, -14), (6, -8), (-2, -4)), head=(5, -12), arm=((6, -4), (15, -3), 'palm'), off=((13, -9), (20, -8), 'palm')),
    taunt=dict(tail=((-7, -10, 1.5), (-12, -14, 1.4), (-10, -19, 1.3), (-14, -22, 1)), far=(-3, -7, 0, 0), near=(-6, -7, -7, 0), body=((-10, -12), (1, -11), (5, -6), (-6, -4)), head=(6, -5), arm=((-10, -5), (-12, -10), 'palm'), off=((9, -3), (14, -1), 'fist')),
    fumble=dict(tail=((-3, -6, 1.5), (-9, -9, 1.4), (-12, -13, 1.3), (-16, -14, 1)), far=(3, -7, 9, 5), near=(-1, -7, -2, 0), body=((-8, -11), (0, -14), (3, -6), (-3, -5)), head=(-2, -10), arm=((4, -6), (11, -5), 'palm'), off=((7, -13), (14, -17), 'palm')),
    offer=dict(tail=((-3, -4, 1.5), (-8, -1.8, 1.4), (-13, -1.8, 1.2), (-17, -2, 1)), far=(2, -6, 6, 0), near=(-2, -6, -3, 0), body=((-7, -11), (1, -12), (3, -4), (-4, -4)), head=(0, -9), arm=((3, -5), (12, -9), 'palm'), off=((7, -8), (15, -9), 'palm')))
SMASK = dict(walk2=SIDE, catch=SIDEUP, hit=SIDE, taunt=SIDETONGUE, fumble=SIDESHOUT, offer=SIDESHOUT)
def crest(f, x, y, pose=None):
    f.body(B, (x - 2, y - 5), (x - 8, y - 6), (x - 2, y - 1), d=1); f.limb(H, (x, y - 7, 1.7), (x - 4, y - 10, 1.6), (x - 9, y - 11, 1.3), (x - 12, y - 9, .9))
def side(pose):
    q = S[pose]; f = Fig(); tail(f, *q['tail']); leg(f, *q['far']); *pts, kind = q['off']; b = q['body']
    f.limb(('k', 'w', 'w'), (b[1][0] - 1, b[1][1] + 2, 1.5), *[(x, y, 1.4) for x, y in pts]); paw(f, *pts[-1], kind); f.body(B, *b, d=2); leg(f, *q['near']); x, y = q['head']
    face(f, SMASK[pose], x - 4, y); crest(f, x, y); *pts, kind = q['arm']; f.limb(B, (b[0][0] + 4, b[0][1] + 3, 1.8), *[(x, y, 1.6) for x, y in pts]); paw(f, *pts[-1], kind); return tidy(f)
def sitside():
    f = Fig(); tail(f, (-4, -2, 1.5), (-10, -1.6, 1.3), (-15, -2, 1.1)); f.limb(B, (1, -3, 2), (7, -3, 1.8), (11, -2, 1.5)); f.body(B, (-6, -9), (1, -10), (3, -1), (-5, -1), d=2); f.stamp('.rr\nrrw\nrww\nrrk', 11, 0)
    face(f, SIDEDAZED, -3, -7); crest(f, 1, -7); q = tidy(f, SOOT); g = Fig(); g.px = dict(q.px)
    g.limb(('k', 'n', 'b'), (-3, -7, 1.7), (4, -4.5, 1.6), (12, -7, 1.4)); g.stamp('o.s.o\nroror\n.rrr.', 11, -7); return g.cell()
def flame(k, r=7, lick=1.0):                    # one fire, four pictures: tongues that take turns, a white heart
    f = Fig(); import math
    out = []
    for i in range(24):
        a = i / 24 * 2 * math.pi; up = max(0, -math.sin(a)); w = 1 + .1 * math.sin(3 * a + k * 1.57); t = up ** 2 * lick * (.55 + .45 * math.sin(5 * a + k * 1.9)); out.append((math.cos(a) * r * w, math.sin(a) * r * .92 * w - t * r))
    f.part(poly(*out), 'r')
    f.mark(poly(*[(x * .72, y * .74 + r * .12) for x, y in out]), 'o'); f.mark(poly(*[(x * .48, y * .5 + r * .2) for x, y in out]), 's'); f.mark(disc(0, r * .28, max(1.2, r * .22)), 'W'); return Cell(ink(f.px), True)
def coal(k):
    f = Fig(); f.stamp(('.ro.\nrosr\nwrrw', '.or.\nrsor\nwrrw')[k], -2, 0); return Cell(ink(f.px), True)
def ash():                                      # what is left of one: a heap, his horns out of it
    f = Fig()
    for s in (-1, 1): f.limb(('w', 'u', 's'), (s * 4, -2, 1.7), (s * 8, -4, 1.6), (s * 9.5, -8, 1.3), (s * 8, -11, .9))
    f.body(('k', 'n', 'b'), (-12, 1), (-9, -2), (-4, -4), (0, -6), (4, -4), (9, -3), (13, 1), d=2); f.dots('y', (-2, -4), (-1, -5), (-6, -2)); f.dots('o', (3, -2), (4, -2), (-3, -1)); f.dots('r', (5, -2), (-4, -1), (8, -1)); return f.cell()
def load():
    P = cells(os.path.join(ROSTER, 'x.py')); F = {}                     # the first drawing's stand and hold were good: kept
    for w in 'dru':
        F[f'walk1_{w}'], F[f'wind_{w}'] = P[f'walk1_{w}'], P[f'wind_{w}']
        for n in ('walk2', 'catch', 'hit', 'taunt'): F[f'{n}_{w}'] = side(n) if w == 'r' else moon() if (n, w) == ('taunt', 'u') else even(n, w == 'u')
        F[f'burnt_{w}'] = sitside() if w == 'r' else sit(w == 'u')
    F['fumble_r'], F['offer_r'], F['scream_d'] = side('fumble'), side('offer'), even('scream', False); body = len(F)
    assert F['walk1_r'].px == P['walk1_r'].px and F['wind_r'].px == P['wind_r'].px
    for k in range(4): F[f'fx_fire{k + 1}'] = flame(k)
    for k in range(4): F[f'fx_big{k + 1}'] = flame(k, 12, .9)
    for k in range(2): F[f'fx_coal{k + 1}'] = coal(k)
    F['fx_ash'] = ash(); F['_count'] = (body, 11); return F
if __name__ == '__main__':
    sys.path.insert(0, os.path.join(HERE, '..', '..', 'roster'))
    from kit import sheet
    F = load(); print(F['_count']); sheet(__file__, F)
