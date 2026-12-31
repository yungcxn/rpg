# page6.py: the spec of the king's page, round 6: 17 light, four dark kings with two richer versions each: python3 page6.py -> scratch/king/<PAGE>.txt; a version not drawn yet (no strips) is left out
import sys
from page import SIDE, YOU
from kingkit import *
PAGE = '2026-12-30-king-chosen'; LET = 'abcdefghijklmnopqrstuvwxyz'
LIGHT = 'L2 b2 L6 a DK_s c L8 f3 d2 L5 DK_q L16 e2 L11 DK_r DK_t DK_7b'.split()
KINGS = {'the eclipse': 'DK_g4 DK_g5 DK_g6', 'the standing shadow': 'DK_l5 DK_l6 DK_l7', 'the blind crown': 'DK_a4 DK_a5 DK_a6', 'the hands under his feet': 'DK_18c DK_18d DK_18e'}
WAS = dict(DK_g4='2A, his colours new', DK_l5='2B, unchanged', DK_a4='2C, unchanged', DK_18c='2G, his body new')
drawn = lambda k: all(os.path.exists(f'{OUT}/page/{k}_{a}_{l}.png') for a in ('idle', 'walk') for l in (1, 2, 3))
KINGS = {n: [k for k in ks.split() if drawn(k)] for n, ks in KINGS.items()}; DARK = sum(KINGS.values(), [])
def name(k): return load(k).NAME.replace(', mended', '').replace(', small', '') + (f' (was {WAS[k]})' if k in WAS else ' (new)' if k in DARK else '')
def pane(k, src, text='', n=None): return f'pane {n or name(k)} | page/{k}_{src}.png' + (f' | {text}' if text else '')
def step(title, look_, cell, zoom, cover=False): return ['', f'step {title}'] + ['cover 1'] * cover + [f'cell {cell},{cell}', f'zoom {zoom}', f'look {look_}']
def chapter(title, what, keys):
    out = [f'chapter {title} | {what}'] + [f'set {l} {name(k)} | {load(k).LINE}' for l, k in zip(LET, keys)]
    out += step('all of them, standing', 'which one is him? Watch a whole loop: each does something once in it. Parts can be mixed, a crown from one, a cape from another.', 66, 5, True)
    for lv in (3, 2, 1): out += [f'tab level {lv}'] + [pane(k, f'idle_down_{lv}', load(k).LEVELS[lv - 1]) for k in keys] + [YOU + f'idle_down_{lv}.png']
    out += step('all of them, walking', 'how he moves at level 3, and what he leaves behind; the back is what you see most.', 66, 5)
    for d in DIRS: out += [f'tab {SIDE[d]}'] + [pane(k, f'walk_{d}_3') for k in keys] + [YOU + f'walk_{d}_3.png']
    return out
def each(keys):
    out = []
    for act, w in (('walk', 'walking'), ('idle', 'standing')):
        out += step(f'each one, {w}, all levels, all four sides', 'is every level a reward, and is he still the same one?', 132, 4)
        for l, k in zip(LET, keys): out += [f'tab {l} {name(k)}'] + [pane(k, f'{act}_{v}', load(k).LEVELS[v - 1], f'level {v}') for v in (1, 2, 3)]
    return out
def versions():                                        # a king's versions side by side: the choice of this round
    out = []
    for n, ks in KINGS.items():
        if len(ks) < 2: continue
        out += step(f'{n}: his versions side by side', 'the first is the one you kept, the others carry the same idea further. Which one, and which part of another?', 132, 4)
        for v in (3, 2, 1):
            for act, w in (('idle', 'standing'), ('walk', 'walking')): out += [f'tab level {v}, {w}'] + [pane(k, f'{act}_{v}', load(k).LEVELS[v - 1], 'the one you kept' if k in WAS else load(k).NAME.split(', ')[1]) for k in ks]     # in this step he answers by step and letter
    return out
def mends():
    out = step('the two I changed as you asked, before and after', 'the eclipse has only other colours, the king on the hands has the man of the standing shadow and the blind crown.', 132, 4)
    for n, a, b, ta, tb in (('the eclipse', 'DK_g3', 'DK_g4', 'red and gold', 'the same px in cold blue and violet'), ('the hands under his feet', 'DK_18b', 'DK_18c', 'violet skin, black and gold', 'black smoke with cold blue eyes; crown and hands as they were')):
        for v in (3, 2, 1): out += [f'tab {n}, level {v}', pane(a, f'idle_{v}', ta, 'before'), pane(b, f'idle_{v}', tb, 'after')]
    return out
if __name__ == '__main__':
    out = ['title the king: the ones you chose, light and dark', 'ms 100', 'hold 0', '']
    out += chapter('the light king', 'The seventeen left, unchanged and under the same letters; r and s are gone.', LIGHT) + each(LIGHT) + ['']
    out += chapter('the dark king', 'The four you kept. The eclipse has new colours, the king on the hands the smoke body; beside each stand richer versions of the same idea.', DARK) + versions() + mends() + each(DARK) + ['']
    open(f'{OUT}/{PAGE}.txt', 'w').write('\n'.join(out) + '\n'); print(PAGE, len(out), 'lines, dark', DARK)
