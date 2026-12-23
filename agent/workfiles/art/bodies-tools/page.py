# page.py <morph>: writes 2026-12-23-<morph>-bodies.txt (zig build page) out of <morph>/page.txt; pick=<letter> marks mine
# round 4: the sets a to e and f to j are drawn by two artists, <morph>_ae and <morph>_fj; merge.py lays them into <morph>/
import sys, os
here = os.path.dirname(os.path.abspath(__file__)); morph = sys.argv[1]; pick = dict(a.split('=') for a in sys.argv[2:]).get('pick', '')
TODAY = {'vampire': 'abcde', 'leopard': 'abcde', 'wolf': 'abcde'}   # sets whose level 1 is the accepted body of today
NAME = {'wolf': 'werewolf'}
NOTE = {
    'wolf': 'a to e grow out of today\'s werewolf, f to j are new ones with a level 1 of their own. The face stays the same at every level.',
    'vampire': 'a to e grow out of today\'s vampire, f to j are new ones with a level 1 of their own.',
    'dragon': 'Ten new ones, all with wings. Most are 45 to 60 px wide with the wings, the player is 14: that matters for doors and for being hit.', 'fighter': 'Ten new ones, drawn on the player\'s own body.',
    'pirate': 'Drawn on the player\'s own body. He was meant to carry five pistols: at this size five are noise, so 1, 2, 3 are drawn by level. In play the count needs another sign.',
    'zombie': 'Drawn on the player\'s own size.', 'diver': 'Drawn on the player\'s own size.', 'armour': 'Nobody is inside: is that seen at once?',
    'scarecrow': 'It flies: it hovers over its shadow in every set.', 'gargoyle': 'Stone while he stands: in the idle only one living part moves.',
    'horse': 'No rider here, he comes with the gallop.',
    'leopard': 'a to e you know, f to j are new and have a level 1 of their own: picked, his walk, hits and roll are redrawn for it.', 'spider': 'a to e you know, f to j are new.',
    'turtle': 'a to e you know, f to j are new.', 'alien': 'a to e you know, f to j are new.',
}
sets = []
for line in open(f'{here}/{morph}/page.txt'):
    part = [p.strip() for p in line.strip().rstrip('|').split('|')]
    if len(part) == 6: sets.append((part[0], part[1], part[2], part[3:6]))
    elif line.strip(): sys.exit(f'not 6 parts: {line}')
label = lambda s: s[1] + (' (my pick)' if s[0] == pick else '')
out = [f'title {NAME.get(morph, morph)}: bodies, three levels each, idle', 'cell 64,48', 'ms 200', '']
for facing in ('down', 'right'):
    out += [f'step all sets, facing {facing}', 'look which body do you want, level by level? You may mix: level 2 of one, level 3 of '
            'another. ' + NOTE.get(morph, '')]
    for level in (3, 2, 1):
        shown = [s for s in sets if level > 1 or s[0] not in TODAY.get(morph, '')]
        if not shown: continue
        out.append(f'tab level {level}')
        out += [f'pane {label(s)} | {morph}/{s[0]}_{facing}_{level}.png | {s[3][level - 1]}' for s in shown]
    out.append('')
out += ['step how each one grows', 'look nothing to pick here: is every level up a reward, and still the same creature? Is every part where it belongs? Name the set if something is off.']
for s in sets:
    out.append(f'tab {s[0]} {s[1]}')
    for facing in ('down', 'right'):
        for level in (1, 2, 3):
            text = s[3][level - 1] if facing == 'down' else ''
            if facing == 'down' and level == 1: text = (s[2].rstrip('.') + '. Level 1: ' + (f"today's body" if s[0] in TODAY.get(morph, '') else text))
            out.append(f'pane {facing}, level {level} | {morph}/{s[0]}_{facing}_{level}.png' + (f' | {text}' if text else ''))
open(f'{here}/2026-12-23-{morph}-bodies.txt', 'w').write('\n'.join(out) + '\n'); print(morph, len(sets), 'sets')
