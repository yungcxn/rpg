# draw.py: the skeleton's whole frames from three sides, out of one rig; the stand facing right is the pick px for px
# the sword arm, the board and one leg are parts of their own: trodden to dust he stands up without them
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, '..', '..', 'picked'))
from base import *
import again
from again import SKULL, ribs, leg, blade, shield
LOIN = ('k', 'w', 'u'); ALL = ('arm', 'board', 'leg')
FACE = '''
..WWWWWs..
.WWWWWWWs.
WWWWWWWWss
WkkWWWWkks
WkkkWWkkks
WskrWWrkss
.WWWkkWWs.
..WWWWWs..
..WkWkWk..
..kWkWks..
...WWss...'''
NAPE = '''
..WWWWWs..
.WWWWWWWs.
WWWWWkWWss
WWWWkWWWss
WWWWWkWsss
WWWWWWWsss
.WWWWWsss.
..ssWsss..
...kssk...'''
def hand(p, x, y): return p.art('Ws\nWs', x, y)
# --- facing right: arm (elbow, hand, turn), board (dx dy), legs (knee, foot) front and back, body dx dy
SIDE = dict(walk1=dict(arm=(-8, -15, -13, -17, -128), board=(4, 4), front=(7, -7, 5, -1), back=(-6, -6, -9, -1), d=(0, 0)),
            walk2=dict(arm=(-9, -16, -14, -19, -120), board=(4, 3), front=(5, -7, 1, -1), back=(-3, -6, -4, -1), d=(0, -1)),
            wind=dict(arm=(-10, -26, -12, -33, -78), board=(3, 1), front=(5, -7, 5, -1), back=(-8, -6, -11, -1), d=(-3, 0)),
            hit=dict(arm=(8, -20, 15, -15, 14), board=(-3, 6), front=(12, -7, 12, -1), back=(-6, -6, -13, -1), d=(5, 2)))
def side(pose, have):
    q = SIDE[pose]; dx, dy = q['d']; p = P(); m = lambda x, y: (x + dx, y + dy); hit = pose == 'hit'
    def sword(): ex, ey, hx, hy, t = q['arm']; p.bone(m(-3, -22), (ex, ey)); p.bone((ex, ey), (hx, hy)); blade(p, hx, hy, t, 18); hand(p, hx - 1, hy - 1)
    leg(p, m(2, -11), q['front'][:2], q['front'][2:])
    if 'leg' in have: leg(p, m(-2, -11), q['back'][:2], q['back'][2:])
    if 'board' in have and not hit: p.bone(m(4, -20), (q['board'][0] + 6, q['board'][1] - 18))
    p.shape(LOIN, *[m(*c) for c in ((-5, -13), (5, -13), (4, -5), (2, -8), (0, -4), (-3, -7), (-6, -5))]); ribs(p, -3 + dx, -22 + dy, 4, 10, -.3)
    for x, y in ((-5, -13), (-7, -16), (-8, -19), (-7, -22), (-4, -25), (0, -26)): p.art('Ws\nsu', *m(x, y))
    if hit and 'board' in have: shield(p, *q['board'])
    p.art(SKULL, *m(4 + (2 if hit else 0), -30 + (2 if hit else 0)))
    if not hit and 'board' in have: shield(p, *q['board'])
    if 'arm' in have: sword()
    return p
BOARD = ((-6, -9), (4, -10), (6, -3), (5, 4), (0, 9), (-5, 4))
def plank(p, x, y): p.shape(('w', 'u', 'o'), *BOARD, at=(x, y), d=2); p.mark(tube((x - 1, y - 9, .8), (x + 1, y - 2, .8), (x - 1, y + 6, .8)), 'n'); return p.dots('y', (x - 4, y - 6), (x + 3, y - 6), (x - 3, y + 2), (x + 3, y + 1))
# --- facing down and up: w the side of his sword on the screen (down left, up right)
EVEN = dict(walk1=dict(arm=(10, -16, 12, -11, 60), board=(10, -14), legs=((6, 5), (6, 5)), d=0), walk2=dict(arm=(10, -17, 13, -13, 52), board=(10, -15), legs=((4, 2), (7, 7)), d=-1),
            wind=dict(arm=(10, -28, 9, -35, -112), board=(8, -13), legs=((7, 8), (7, 8)), d=1), hit=dict(arm=(7, -15, 3, -10, 92), board=(12, -17), legs=((8, 9), (6, 5)), d=3))
def even(pose, have, up):
    q = EVEN[pose]; dy = q['d']; p = P(); w = 1 if up else -1; ex, ey, hx, hy, t = q['arm']
    if up and pose == 'hit': ey, hy, t = -29, -36, -88
    def sword(): p.bone((w * 5, -22 + dy), (w * ex, ey)); p.bone((w * ex, ey), (w * hx, hy)); blade(p, w * hx, hy, t if w > 0 else 180 - t, 18); hand(p, w * hx - 1, hy - 1)
    def board(): x, y = q['board']; p.bone((-w * 5, -21 + dy), (-w * (x - 1), y - 2)); plank(p, -w * x, y + (0 if not up else -1))
    if up and 'board' in have: board()
    if up and 'arm' in have and pose in ('hit', 'wind'): sword()
    for s, (k, f) in zip((w, -w), q['legs']):
        if s == w and 'leg' not in have: continue
        p.bone((s * 3, -11), (s * k, -6 + dy // 2)); p.bone((s * k, -6 + dy // 2), (s * f, -1)); p.dots('W', (s * f - 1, 0), (s * f, 0), (s * f + 1, 0)); p.dots('s', (s * k, -5 + dy // 2))
    p.shape(LOIN, (-6, -13 + dy), (6, -13 + dy), (6, -6 + dy), (3, -8 + dy), (0, -4 + dy), (-3, -7 + dy), (-6, -5 + dy))
    p.part({(x, y + dy) for x in range(-5, 7) for y in range(-23, -13)}, 'k')
    for y, l in ((-23, 6), (-21, 6), (-19, 5), (-17, 4)): p.dots('W', *[(x, y + dy) for x in range(-l + 1, l)]); p.dots('s', (-l, y + 1 + dy), (l, y + 1 + dy), (l - 1, y + dy))
    p.dots('W' if up else 's', *[(0, y + dy) for y in range(-24, -13)]); p.dots('s', *[(1, y + dy) for y in range(-24, -13, 2)])
    if up: [p.art('Ws', -1, y + dy, edge=False) for y in (-22, -20, -18, -16, -14)]
    p.art(NAPE if up else FACE, -5, (-32 if up else -31) + dy)
    if not up and 'board' in have: board()
    if 'arm' in have and not (up and pose in ('hit', 'wind')): sword()
    return p
def fig(way, pose, have=ALL): return side(pose, have) if way == 'r' else even(pose, have, way == 'u')
def load():
    F = {f'{n}_{w}': Cell(ink(fig(w, n).px)) for w in 'dru' for n in ('walk1', 'walk2', 'wind', 'hit')}
    for w in 'dru':
        for n in ('walk1', 'hit'): F[f'bare{n}_{w}'] = Cell(ink(fig(w, n, ()).px))            # all three parts gone
    assert F['walk1_r'].px == cell(again.skel_s()).px, 'the stand is not the picked one'
    F['_count'] = (len(F), 0); return F
if __name__ == '__main__':
    F = load(); print(F['_count']); contact([(k, c) for k, c in F.items() if k != '_count'], '/home/can/Documents/rpg/agent/scratch/mobs/check/skel3.png', 5, 260)
