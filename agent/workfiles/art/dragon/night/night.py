"""night.py: the stage of the new dragon's round (2026-12-27): free.py's shapes and time, but a wider view, a loop of 96 frames all twelve share, and coats: hide is drawn in role letters, so one body can wear all four coats
a dragon: <name>.py beside this file: from night import *, then
  versions: a name is <file>.<version>, as in coal.c2 or coal.c2w (w at the end: the wyvern); body() finds it in q.v ('c2') and q.w (True); COATS_OF = {'c2': ('black', 'violet'), ..} names a version's coats, its best one first
  COAT = 'black' | 'violet' | 'white' | 'pink' | 'red'   the coat he is meant in (red: white with a red tint); TONES = {'white': dict(C='y'), ..} optional, letters of his own in a coat
  body(px, q)      draws him into px {(x, y): letter}, feet at y 0, up is minus, x 0 his middle, the side view looks right; parts back to front with lay()
  under(put, q), over(put, q), flat(put, q)      optional: behind him, before him, on the ground: put(px, x, y, up=0); lift(q), shadow(q) optional: see free.py
q: lv 1 2 3, side True or False, t the frame, b h breath of trunk and head (0 or 1 px), blink (True: eyes shut), c the clock of what sways (t, but where he only stands: still()), and the rhythm all share:
  open  0 to 1: wings folded .. spread (0 to frame 34, snaps open to 44, stands to 66, folds till 82)      glow  0 to 1: his blue light, a dull 0.15 at rest, swells 38 to 54, out by 84
role letters: A lit edge, B lit plane, C base, D shade; M N wing skin light, dark; X Y a marking, its shade; F G H his fire: heart, body, edge (snow, sky, blue). all others are the palette's own:
  k ink w wine n navy r red u rust g green o orange l lime s sand p purple b blue i pink y sky e peach W snow . in the black coats C D are ink as the outline is: parts are told apart by their A B edges
shapes: as free.py (crv tube poly rim lay plates grid; pass tone='BC'); not mirror and scutes, they know red only: half(px, rows, x, y) mirrors the left half of a front head, the right half one step darker
run: python3 night.py <name> film | look <frames 0,40,56 or 0:96:8> [cols] [lv,side or lv,front or x,y,w,h] | sheet, and python3 night.py black <name>[@t] <name>.. ; COAT=white before it: in that coat. files go to agent/scratch/dragon/night/<name>/"""
import os, sys, types, importlib
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [HERE, os.path.dirname(HERE), os.path.join(HERE, 'parked')]; sys.dont_write_bytecode = True
if __name__ == '__main__': sys.modules['night'] = sys.modules['__main__']
import free
from free import *
W, H, LOOP = 340, 196, 96; XS = {1: 46, 2: 146, 3: 272}; ROWS = {False: 88, True: 184}
OUT = lambda name: f'{ROOT}/agent/scratch/dragon/night/{name}'
COATS = dict(black=dict(A='b', B='n', C='k', D='k', M='n', N='k', X='n', Y='k'), violet=dict(A='p', B='n', C='k', D='k', M='p', N='w', X='p', Y='w'),
             white=dict(A='W', B='W', C='y', D='b', M='y', N='b', X='n', Y='k'), pink=dict(A='W', B='W', C='e', D='i', M='e', N='i', X='p', Y='w'),
             red=dict(A='W', B='W', C='e', D='r', M='r', N='w', X='r', Y='w'))
FIRE = dict(F='W', G='y', H='b')
def half(px, rows, x, y, dark=dict(A='B', B='C', C='D', M='N')):
    for j, r in enumerate(rows.strip('\n').split('\n')):
        n = len(r)
        for i, c in enumerate(r):
            if c not in '. ': px[x - n + i, y + j] = c; px[x + n - 1 - i, y + j] = dark.get(c, c)
def look_at(lv, side, t):
    b = wave(t, 2); return types.SimpleNamespace(lv=lv, side=side, t=t, c=t, b=int(b > .1), h=int(wave(t, 2, -.09) > .1), s=1, blink=t % 96 in (18, 19, 20, 89, 90), open=snap(t, 34, 44) - ease(t, 66, 82), glow=.15 + .85 * bump(t, 38, 54, 68, 84))
def still(lv, side, t):
    """he only stands and breathes, 48 frames a round: the rest of the loop is held at its first frame"""
    q = look_at(lv, side, 0); n = look_at(lv, side, t); q.b, q.h, q.c, q.still, q.blink = n.b, n.h, t, True, t % 144 in (70, 71, 72); return q
class Coated:
    def __init__(s, m, coat, v=''):
        t = {**FIRE, **COATS[coat], **getattr(m, 'TONES', {}).get(coat, {})}; s.m = m; dress = lambda px: {k: t.get(c, c) for k, c in px.items()}; s.dress = dress
        s.coat = coat; tag = lambda q: (setattr(q, 'v', v.removesuffix('w')), setattr(q, 'w', v.endswith('w')), setattr(q, 'coat', coat)); s.body = lambda px, q: (tag(q), m.body(px, q))
        for n in ('under', 'over', 'flat'):
            if hasattr(m, n): setattr(s, n, lambda put, q, f=getattr(m, n): (tag(q), f(lambda px, x, y, up=0: put(dress(px), x, y, up), q)))
        for n in ('lift', 'shadow'):
            if hasattr(m, n): setattr(s, n, lambda q, f=getattr(m, n): (tag(q), f(q))[1])
def load(name): name, _, v = name.partition('.'); m = importlib.import_module(name); return Coated(m, os.environ.get('COAT') or getattr(m, 'COATS_OF', {}).get(v.removesuffix('w'), (m.COAT,))[0], v)
def drawn(m, q):
    px = {}; m.body(px, q)
    for p in [p for p in px if p[1] > 1]: del px[p]
    px = m.dress(px); close(px); return px
for n in 'W H LOOP XS ROWS OUT look_at load drawn'.split(): setattr(free, n, globals()[n])
def main(a):
    if len(a) > 4 and a[4].endswith(('side', 'front')): lv, v = a[4].split(','); X, Y = XS[int(lv)], ROWS[v == 'side']; x, y = max(0, X - 62), max(0, Y - 76); a[4] = f'{x},{y},{min(W, X + 66) - x},{min(H, Y + 10) - y}'
    free.main(a)
if __name__ == '__main__': main(sys.argv[1:])
