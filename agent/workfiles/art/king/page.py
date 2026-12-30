# page.py: the spec of the kings' second page out of the set files and their strips (kingkit.py <set> build) -> scratch/king/<PAGE>.txt; my picks as arguments
import sys
from kingkit import *
PAGE = '2026-12-30-king-bodies-2'; L = 'abcdefghijkl'; SIDE = dict(down='towards you', right='to the right', up='away from you', left='to the left')
LIGHT = 'a b2 c d2 e2 f g h'.split(); OLD = 'DK_g DK_g2 DK_h DK_h2 DK_l DK_l2 DK_a2 DK_b2'.split(); NEW = [f'DK_{k}' for k in 'mnopqrstuv']
NAMES = {'DK_g': 'the eclipse, as it was', 'DK_g2': 'the eclipse, mended', 'DK_h': 'the king of shadow, as it was', 'DK_h2': 'the king of shadow, mended', 'DK_l': 'the standing shadow, as it was',
    'DK_l2': 'the standing shadow, mended', 'DK_a2': 'the blind crown, mended', 'DK_b2': 'the mourner, mended'}
YOU = 'pane the player, for size | page/0_'
def chapter(name, what, keys, pick, extra=()):
    M = [load(k) for k in keys]; nm = {k: NAMES.get(k, m.NAME) + (' (my pick)' if k in pick else '') for k, m in zip(keys, M)}; out = [f'chapter {name} | {what}']
    P = lambda k, src, text='': f'pane {nm[k]} | page/{k}_{src}.png' + (f' | {text}' if text else '')
    for l, k, m in zip(L, keys, M): out += [f'set {l} {nm[k]} | {m.LINE}']
    out += ['', 'step all of them, standing', 'cover 1', 'cell 66,66', 'zoom 5', 'look which one is him? Level by level: you may take level 2 of one and level 3 of another, or a crown from one and a cape from another.']
    for lv in (3, 2, 1): out += [f'tab level {lv}'] + [P(k, f'idle_down_{lv}', m.LEVELS[lv - 1]) for k, m in zip(keys, M)] + [YOU + f'idle_down_{lv}.png']
    out += ['', 'step all of them, walking', 'cell 66,66', 'zoom 5', 'look how the cape and what he leaves behind move at level 3; the back is what you see most.']
    for d in DIRS: out += [f'tab {SIDE[d]}'] + [P(k, f'walk_{d}_3') for k in keys] + [YOU + f'walk_{d}_3.png']
    out += extra
    for act, w in (('walk', 'walking'), ('idle', 'standing')):
        out += ['', f'step each one, {w}, all levels, all four sides', 'cell 132,132', 'zoom 4', 'look is every level a reward, and is he still the same one?']
        for l, k, m in zip(L, keys, M): out += [f'tab {l} {nm[k]}'] + [f'pane level {v} | page/{k}_{act}_{v}.png | {m.LEVELS[v - 1]}' for v in (1, 2, 3)]
    return out + ['']
def mends():
    out = ['', 'step what I mended, before and after', 'cell 132,132', 'zoom 6', 'look are your three points gone: the sash with one knot at his back, the slim head, the short arm?']
    for tab, k, act, lv, a, b in (('the sash, standing', 'b', 'idle', 3, 'both ends come out of nowhere at the hip', 'one knot at the small of his back, one end to the left, one to the right'), ('the sash, walking', 'b', 'walk', 3, '', ''),
            ('the sash, level 2', 'b', 'walk', 2, 'one end', 'both ends from the knot'), ('the knight\'s head', 'd', 'idle', 3, 'the helm lies round his head', 'hair at the temples, small cheek plates, a narrower crown'),
            ('the knight\'s head, level 1', 'd', 'idle', 1, '', ''), ('the arm', 'e', 'idle', 3, 'long and curved, and no hand at all from the left', 'short, one elbow, up and down again, on every side')):
        out += [f'tab {tab}', f'pane before | page/{k}_{act}_{lv}.png' + (f' | {a}' if a else ''), f'pane after | page/{k}2_{act}_{lv}.png' + (f' | {b}' if b else '')]
    return out
if __name__ == '__main__':
    pick = sys.argv[1:]
    out = ['title the king and his dark self: bodies, second round', 'ms 100', 'hold 0', '']
    out += chapter('the light king', 'The eight you kept. a, c, f, g and h are unchanged; the sash, the knight and the prodigy are mended as you asked.', LIGHT, pick, mends())
    out += chapter('the dark king, from round one', 'g, h and l as they were, each beside its mended self; the blind crown and the mourner only mended. Level 1 is the same in both; at level 2 and 3 the mended ones stay near the player now.', OLD, pick)
    out += chapter('the dark king, new', 'Ten new ideas in place of the ones you dropped. The boy stays the boy; what changes is his cloth, his light and what is around him.', NEW, pick)
    open(f'{OUT}/{PAGE}.txt', 'w').write('\n'.join(out) + '\n'); print(len(out), 'lines')
