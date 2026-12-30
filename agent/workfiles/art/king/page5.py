# page5.py: the spec of the king's fourth page (round 5: "2 subpages one light one dark with ALL"): python3 page5.py -> scratch/king/<PAGE>.txt out of the set files and their strips; each pane names its letter of the third page
import sys
from page import SIDE, YOU
from kingkit import *
PAGE = '2026-12-30-king-chosen'; LET = 'abcdefghijklmnopqrstuvwxyz'
LIGHT = '1A L2 1B b2 1E L6 1F a 1I DK_s 2B c 2C L8 2G f3 3A d2 3B L5 3D DK_q 3E L16 3F e2 3G L11 3H DK_r 3K DK_t 5G DK_7b new DK_7c new DK_7d'.split()
DARK = '4A DK_g3 4C DK_l5 4E DK_a4 4F DK_o4 5A DK_26b 7A DK_6b 7C DK_18b 7D DK_20b 7E DK_11b 7F DK_8b 7G DK_21b 7H DK_4b 7I DK_23b'.split()
ASIS = [k for k in LIGHT[1::2] if not k.startswith('DK_7')] + ['DK_g3']
def chapter(name, what, pairs):
    was, keys = pairs[::2], pairs[1::2]; M = [load(k) for k in keys]; L = LET[:len(keys)]
    nm = {k: m.NAME.replace(', mended', '').replace(', small', '') + (f' (was {w})' if w != 'new' else ' (new)') for w, k, m in zip(was, keys, M)}; out = [f'chapter {name} | {what}']
    P = lambda k, src, text='': f'pane {nm[k]} | page/{k}_{src}.png' + (f' | {text}' if text else '')
    out += [f'set {l} {nm[k]} | {m.LINE}' for l, k, m in zip(L, keys, M)]
    out += ['', 'step all of them, standing', 'cover 1', 'cell 66,66', 'zoom 5', 'look which one is him? Watch a whole loop: each does something once in it. Parts can be mixed, a crown from one, a cape from another.']
    for lv in (3, 2, 1): out += [f'tab level {lv}'] + [P(k, f'idle_down_{lv}', m.LEVELS[lv - 1]) for k, m in zip(keys, M)] + [YOU + f'idle_down_{lv}.png']
    out += ['', 'step all of them, walking', 'cell 66,66', 'zoom 5', 'look how he moves at level 3, and what he leaves behind; the back is what you see most.']
    for d in DIRS: out += [f'tab {SIDE[d]}'] + [P(k, f'walk_{d}_3') for k in keys] + [YOU + f'walk_{d}_3.png']
    for act, w in (('walk', 'walking'), ('idle', 'standing')):
        out += ['', f'step each one, {w}, all levels, all four sides', 'cell 132,132', 'zoom 4', 'look is every level a reward, and is he still the same one?']
        for l, k, m in zip(L, keys, M): out += [f'tab {l} {nm[k]}'] + [f'pane level {v} | page/{k}_{act}_{v}.png | {m.LEVELS[v - 1]}' for v in (1, 2, 3)]
    return out + ['']
def same():                                          # the kings taken as they are: every strip drawn again from its set file is, px for px, the strip he chose from
    n = bad = 0
    for k in ASIS:
        m = load(k)
        for act in ('idle', 'walk'):
            for l in (1, 2, 3):
                was = Image.open(f'{OUT}/page/{k}_{act}_{l}.png').convert('RGB'); C = 66; now = Image.new('RGB', was.size)
                for j, d in enumerate(DIRS):
                    for t in range(N): now.paste(paint(look(m, act, d, l, t), t, act, d).crop((7, 5, 7 + C, 5 + C)), (t * C * 2 + j % 2 * C, j // 2 * C))
                n += 1; d_ = now.tobytes() != was.tobytes(); bad += d_
                if d_: print('differs', k, act, l)
    print(n, 'strips compared,', bad, 'differ')
if __name__ == '__main__':
    if sys.argv[1:] == ['same']: same(); sys.exit()
    out = ['title the king: the ones you chose, light and dark', 'ms 100', 'hold 0', '']
    out += chapter('the light king', 'All you chose, unchanged, in the order of the last page. The last three are one king: the window without the passing person, and two stronger lights for him.', LIGHT)
    out += chapter('the dark king', 'a is unchanged. b and c have the look of the smoke king, d is only the bad side. e to m are drawn new from their ideas: your player in other skins, and meant to frighten.', DARK)
    open(f'{OUT}/{PAGE}.txt', 'w').write('\n'.join(out) + '\n'); print(PAGE, len(out), 'lines')
