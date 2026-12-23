# page.py: the review page's strips (scratch/vampire-levels/page/) and its spec: each set as he plays it, a pane a level, on the
# game's grass with one foot shadow. after strips.py
import os, sys; sys.path.insert(0, 'agent/workfiles/art/vampire'); import puppet as p
from PIL import Image
S = p.S; D = f'{S}/page'; os.makedirs(D, exist_ok=True); MS = 50
IDLE, REST = ('idle', [(0, 7), (1, 7)]), ('idle', [(0, 5)])
seq = lambda *t: [(i, n) for i, n in enumerate(t)]
turn = lambda a, b, n, t: [(a, t), (b, t)] * n
WALK = [IDLE, ('walk', seq(2, 2, 2, 2, 2, 2) * 3), REST, ('hurt', [(0, 4)])]
def slash(l):
    drink = [('drain', [(0, 2)] + turn(1, 2, 5, 3) + [(3, 3)])] if l == 1 else [('drain2', [(0, 2)] + turn(1, 2, 5, 3) + ([(3, 3)] if l == 2 else []))]
    return [REST, ('rake1', seq(2, 1, 2, 3)), ('rake2', seq(2, 1, 2, 3)), ('rake3', seq(3, 1, 3, 3)), REST,
            ('bite', seq(3, 4, 3, 3, 3, 3)), REST] + drink + ([('grip', seq(5, 2, 4, 3))] if l == 3 else [])
SETS = [
    ('walk', 'he stands, walks, is hit', lambda l: WALK, 'dur', 'Calmed: he bobs one pixel as a whole, the wide coat keeps its outline still, only its folds and his feet move. Does level 3 still look like arms?'),
    ('slash', 'Slash&Drink', slash, 'dur', 'Hands beside the collar are whole now, none half behind it. Three rakes, the flying bite, the drain (level 2 both hands, level 3 ends in the grip).'),
    ('bats', 'Batcall', lambda l: [REST, ('flick', seq(2, 1, 2, 3)), REST, ('cloud', seq(4, 4, 2, 6, 3, 3)), REST, ('ward', [(0, 3)] + turn(1, 2, 4, 3) + [(3, 4), (4, 3), (5, 3), (6, 3)])], 'dur', 'Collar and hands cleaned. The flick, the sent cloud, the ward and its rush.'),
    ('vein', 'Veinleash', lambda l: [REST, ('lash', seq(2, 1, 3, 3)), REST, ('haul', seq(2, 3, 2, 2, 4, 3)), REST, ('tear', seq(3, 4, 4, 2, 5, 3, 3, 3)), REST, ('reel', seq(3, 2, 2, 3, 3))], 'dur', 'Collar and hands cleaned. The lash, a light foe hauled up and slammed, the vein torn out of a heavy one (he leans back on a braced boot), the reel.'),
    ('shadow', 'Shadow', lambda l: [REST, ('jaws', seq(4, 2, 4)), REST, ('jaws_hold', seq(4, 10, 4))], 'dur', 'Collar and hands cleaned. The jaws and the hand on the ground that opens the abyss. The coat wings are not here: the game draws them, they get their levels when this goes in.'),
    ('blood', 'Bloodslash', lambda l: [REST, ('sword', seq(4, 2, 3, 3, 3)), REST, ('whirl', [(0, 4), (1, 3)] + turn(2, 3, 4, 3) + [(4, 3)])], 'dur', 'Collar and hands cleaned. The conducted sword and the whirl.'),
]
FACE = {'d': ('down', 'facing down'), 'r': ('right', 'facing right'), 'u': ('up', 'his back'), 'l': ('right', 'facing left')}
grass = Image.open('agent/workfiles/art/bodies-tools/grass.png').convert('RGBA').crop((8, 0, 56, 48))
def on_grass(cell, lo, hi):
    c = grass.copy()
    for y, inset in ((46, 0), (47, 3)):
        for x in range(lo + inset, hi - inset + 1):
            if (x + y) % 2: c.putpixel((x, y), p.glyph.RGB['n'] + (255,))
    c.alpha_composite(cell); return c
spec = ['title vampire: a calm walk, clean collars', f'ms {MS}', 'cell 48,48', 'hold 0', '']
for n, (key, title, chain, faces, look) in enumerate(SETS):
    spec += [f'step {title}', f'look {look}{"" if look.endswith("?") else " Good as it is? If not: which move, facing and level."}', 'why His body only: blood, bats, veins and blades are drawn over it by the game.']
    for f in faces + ('l' if key == 'walk' else ''):
        face, name = FACE[f]; spec.append(f'tab {name}')
        for l in (1, 2, 3):
            cells = []; night = '_night' if key == 'night' else ''; stand = Image.open(f'{S}/strips/idle_{face}_{l}{night}.png').crop((0, 0, 48, 48))
            for shot, frames in chain(l):
                a = Image.open(f'{S}/strips/{shot}_{face}_{l}{night}.png')
                for i, t in frames: cells += [a.crop((i * 48, 0, i * 48 + 48, 48))] * t
            while len(cells) < sum(t for _, fr in chain(3) for _, t in fr): cells.append(stand)
            box = Image.open(f'{S}/strips/idle_{face}_{l}.png').crop((0, 40, 48, 48)).getbbox(); lo, hi = max(1, box[0] - 1), min(46, box[2])
            o = Image.new('RGB', (48 * len(cells), 48))
            for i, c in enumerate(cells):
                g = on_grass(c, lo, hi)
                if f == 'l': g = on_grass(c, lo, hi).transpose(Image.Transpose.FLIP_LEFT_RIGHT)
                o.paste(g.convert('RGB'), (48 * i, 0))
            path = f'{key}_{f}_{l}.png'; o.save(f'{D}/{path}'); spec.append(f'pane level {l} | page/{path}')
    spec.append('')
open(f'{S}/2026-12-23-vampire-levels.txt', 'w').write('\n'.join(spec)); print(len(SETS), 'steps')
