# drag.py [sets]: <set>_drag_<level>.png, 96 frames of 128x72 at 33 ms (2 ticks): right, stop, turn, down, left, stop. the chains run in chain.py
import sys, math
from PIL import Image
import sets, chain as C, glyph
from eng import SIDE
from ground import under
W, H, TICKS = 128, 72, 192
PATH = ((46, 'right', 1, 0), (22, 'right', 0, 0), (18, 'down', 0, 1), (48, 'left', -1, 0), (58, 'left', 0, 0)); START = (44.0, 35.0)
KEEP = 8; IDLE = 9; TURN = 1.0   # ticks a walk frame, an idle frame; px a tick the ring goes from one side of him to the other
def cells(k, f, l):
    return [{(x, y): c for y, r in enumerate(g) for x, c in enumerate(r) if c != '.'} for w in (True, False) for g in sets.make(k, f, l, False, w).frames()]
def ring(f, part, fr, walking):
    g = 'right' if f == 'left' else f; x, y, z = sets.HANG[g, part]
    if part == 'wrist': x += sets.ARM[g][fr] if walking else 0; z -= (sets.STEP if walking else sets.r6sets.BR)[fr]
    elif walking: x += sets.ANKLE[g][fr][0]; z -= sets.ANKLE[g][fr][1]
    return (-x if f == 'left' else x, y, z)
def run(l, path=PATH, still=False, ticks=TICKS):
    """a tick at a time -> [(foot, facing, walking, frame, [chain's joints])]"""
    foot = list(START); parts = ('wrist', 'ankle')[:l - 1]; n = 0; f0 = 'right'; at = {p: ring('right', p, 0, True) for p in parts}
    ch = {p: sets.lay(tuple(a + b for a, b in zip((*foot, 0), at[p])), 178 if p == 'wrist' else 163, 0, 1, C.LINKS[p]) for p in parts}; out = []
    for length, f, dx, dy in path:
        w = bool(dx or dy); n = 0
        for _ in range(length):
            foot[0] += dx; foot[1] += dy; fr = n // KEEP % 6 if w else 0 if still else n // IDLE % 8; n += 1
            for p in parts:
                t = ring(f, p, fr, w); at[p] = tuple(a + max(-TURN, min(TURN, b - a)) for a, b in zip(at[p], t))
                ch[p].tick((foot[0] + at[p][0], foot[1] + at[p][1], at[p][2]))
            if len(parts) > 1: C.apart(*ch.values())
            out.append((tuple(foot), f, w, fr, {p: [q[:] for q in ch[p].p] for p in parts}))
    return out
def ink(g):
    for x, y in list(g):
        for dx, dy in SIDE.values(): g.setdefault((x + dx, y + dy), 'k')
    return g
def frame(st, art):
    foot, f, w, fr, ch = st; fx, fy = round(foot[0] - 31.5), round(foot[1] - 46)
    b = art['right' if f == 'left' else f][fr if w else 8 + fr]; b = sets.mir(b, 63) if f == 'left' else b
    g = {}
    sh = {(x, y) for y, r in ((45, 9), (46, 6)) for x in range(32 - r, 32 + r) if (x + y) % 2}
    g.update({(x + fx, y + fy + 1): 'n' for x, y in sh})
    lies = set()
    for front in (False, True):
        q = {}
        for p in reversed(list(ch)):
            q.update(ink({k: c for y, m in C.draw(sets.At(ch[p]), sets.KIND[p]) if (y > foot[1] + 0.6) == front for k, c in m.items()}))
        g.update(q); lies |= set(q)
        if not front: g.update({(x + fx, y + fy): c for (x, y), c in b.items()})
    man = {(x + fx, y + fy) for x, y in b}
    for q in under(lies - man, set(g)): g[q] = 'n'
    return g
def main(which):
    gr = Image.open(f'{glyph.D}/grass.png').convert('RGB'); bg = Image.new('RGB', (W, H))
    for y in range(0, H, gr.height):
        for x in range(0, W, gr.width): bg.paste(gr, (x, y))
    for l in (1, 2, 3):
        st = run(l)[1::2]
        for k in which:
            art = {f: cells(k, f, l) for f in ('right', 'down')}; o = Image.new('RGB', (W * len(st), H))
            for i, s in enumerate(st):
                im = bg.copy()
                for (x, y), c in frame(s, art).items():
                    if 0 <= x < W and 0 <= y < H: im.putpixel((x, y), glyph.RGB[c])
                o.paste(im, (i * W, 0))
            o.save(f'{k}_drag_{l}.png')
if __name__ == '__main__': main(sys.argv[1] if len(sys.argv) > 1 else 'abc')
