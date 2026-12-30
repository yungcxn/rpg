# page3.py: the specs of the third pages, one a king, or both on the light one's (the user 12-30: "append to the open page"): python3 page3.py light | dark | both [my picks] -> scratch/king/<page>.txt out of the set files and their strips; a set not drawn yet is named and left out
import sys
from page import SIDE, YOU
from kingkit import *
LET = 'abcdefghijklm'
WHO = {'DK_g3': 'eyes', 'f3': 'cape', 'h3': 'new'}
PAGES = dict(
    light=('2026-12-30-king-light-3', 'the light king: thirty and more', [
        ('one to ten', 'The ones you kept stand among the new ones, unchanged. Answer with chapter and letter, like 2c.', 'L2 b2 L4 g L6 a L15 L10 DK_s L1'),
        ('eleven to twenty', 'In here: the banner king with his larger flag, and the winter king drawn anew.', 'L3 c L8 L17 DK_v L12 f3 L18 h3 L13'),
        ('twenty one to the end', 'In here: rain, coal and deep water, which you moved over from the dark page.', 'd2 L5 L14 DK_q L16 e2 L11 DK_r L7 L9 DK_t')]),
    dark=('2026-12-30-king-dark-3', 'the dark king: thirty and more', [
        ('the ones you kept, mended', 'Eclipse and shadow with the player\'s own eyes, the standing shadow small and with another monster, the blind crown with your face, the bargain as it was and twice more.', 'DK_g3 DK_h3 DK_l3 DK_l4 DK_a3 DK_o DK_o2 DK_o3'),
        ('new, one to ten', 'Mysterious, cruel, shadowy, mighty, scary and horrific, mixed. Answer with chapter and letter, like 5c.', 'DK_26 DK_9 DK_1 DK_15 DK_22 DK_10 DK_7 DK_24 DK_3 DK_17'),
        ('new, eleven to nineteen', 'They go further from the player than before, as you allowed; his face or his eyes are in nearly all.', 'DK_12 DK_2 DK_25 DK_16 DK_19 DK_13 DK_27 DK_5 DK_14'),
        ('new, twenty to the end', 'The last nine.', 'DK_6 DK_28 DK_18 DK_20 DK_11 DK_8 DK_21 DK_4 DK_23')]))
def chapter(name, what, keys, pick):
    M = [load(k) for k in keys]; nm = {k: m.NAME.replace(', mended', '') + (' (my pick)' if k in pick else '') for k, m in zip(keys, M)}; out = [f'chapter {name} | {what}']
    P = lambda k, src, text='': f'pane {nm[k]} | page/{k}_{src}.png' + (f' | {text}' if text else '')
    out += [f'set {l} {nm[k]} | {m.LINE}' for l, k, m in zip(LET, keys, M)]
    out += ['', 'step all of them, standing', 'cover 1', 'cell 66,66', 'zoom 5', 'look which one is him? You may take a crown from one and a cape from another, or level 2 of one and level 3 of another.']
    for lv in (3, 2, 1): out += [f'tab level {lv}'] + [P(k, f'idle_down_{lv}', m.LEVELS[lv - 1]) for k, m in zip(keys, M)] + [YOU + f'idle_down_{lv}.png']
    out += ['', 'step all of them, walking', 'cell 66,66', 'zoom 5', 'look how he moves at level 3, and what he leaves behind; the back is what you see most.']
    for d in DIRS: out += [f'tab {SIDE[d]}'] + [P(k, f'walk_{d}_3') for k in keys] + [YOU + f'walk_{d}_3.png']
    for act, w in (('walk', 'walking'), ('idle', 'standing')):
        out += ['', f'step each one, {w}, all levels, all four sides', 'cell 132,132', 'zoom 4', 'look is every level a reward, and is he still the same one?']
        for l, k, m in zip(LET, keys, M): out += [f'tab {l} {nm[k]}'] + [f'pane level {v} | page/{k}_{act}_{v}.png | {m.LEVELS[v - 1]}' for v in (1, 2, 3)]
    return out + ['']
if __name__ == '__main__':
    PAGE, title, chapters = PAGES[sys.argv[1]] if sys.argv[1] in PAGES else (PAGES['light'][0], 'the two kings: light and dark', [(f'light, {n}', w, k) for n, w, k in PAGES['light'][2]] + [(f'dark, {n}', w, k) for n, w, k in PAGES['dark'][2]]); pick = sys.argv[2:]; out = [f'title {title}', 'ms 100', 'hold 0', '']; n = 0
    for name, what, keys in chapters:
        there = [k for k in keys.split() if os.path.exists(f'{OUT}/page/{k}_walk_3.png') and os.path.exists(f'{HERE}/set_{k}.py')]; gone = sorted(set(keys.split()) - set(there)); n += len(there)
        if gone: print('not there:', *gone)
        if there: out += chapter(name, what, there, pick)
    open(f'{OUT}/{PAGE}.txt', 'w').write('\n'.join(out) + '\n'); print(PAGE, n, 'sets,', len(out), 'lines')
