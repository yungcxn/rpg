# breaker_ways.py: the breaker's ways: his colours, his head and what else changes on him at level 2 and 3. two letter ramps lit, dark; three lit, middle, dark
import math
def grid(rows, ax, ay): return {(x - ax, y - ay): c for y, r in enumerate(rows) for x, c in enumerate(r) if c != '.'}
def both(px): return {**px, **{(-x, y): dict(P='Q', E='D', u='w').get(c, c) for (x, y), c in px.items()}}
def plain(name, p, s, c): return c
class Look:                                         # back: lit, shade, lip. run(place 0 rump to 1 nape) -> another back there. stripe(part, p, s, letter) -> letter. add: PATCH names. right: the Look of his right half. grow(B, F): masses
    def __init__(s, base=None, **k):
        F = dict(fur='wk', fore='uwk', hind='wk', back='pwp', face='uw', muzzle=None, cheek=None, crown='uw', ear='wwi', eyes='so', nose='n', paw='n', add=(), stripe=plain, run=None, right=None, grow=None); assert not set(k) - set(F), k
        for n, v in F.items(): setattr(s, n, k.get(n, getattr(base, n) if base else v))
        s.muzzle = k.get('muzzle') or (base and base.muzzle) or s.face; s.cheek = k.get('cheek') or (base and base.cheek) or s.face
# ---- what grows on the head, ink laid round it: px round the skull's middle by view, - takes one away; F H B the swell's lit, shade, lip
PATCH = dict(
    forelock=dict(front=grid(('...F...', '..BF...', '..FFH..', '.BFFHH.', '.FFFHH.', '..FHH..', '...H...'), 3, 8), side=grid(('B', '.BF.......B', '.FF......FFB', '.FF......FFFH', '...........FH'), 6, 6), back=grid(('...F...', '..BF...', '..FFH..', '.BFFHH.', '.FFFHH.', '.FFFHH.', '..FFH..', '..FH...', '...H...'), 3, 8)),
    ruff=dict(front=both(grid(('..u', '.uu', '.uuu', 'uuu', '.uww', '..uww', '...ww', '...w'), 9, -1)), side=grid(('u....', 'uu...', '.uuu.', 'uuuu.', '.uuww', '..uww', '.uuw.', '...w.'), 5, -2), back=both(grid(('..P', '.PP', '.PPP', 'PPP', '.PQQ', '..PQ', '...Q'), 9, -1))),
    long_ears=dict(front=both(grid(('.k', '.kk', 'kEk', 'kEEk'), 7, 10)), side=grid(('.k', '.kk', 'kEk', 'kEEk'), 3, 10), back=both(grid(('.k', '.kk', 'kEk', 'kEEk'), 7, 10))),
    torn_ear=dict(front={(-6, -8): '-', (-6, -7): '-', (-5, -7): '-', (-6, -6): 'k', (-5, -6): '-', (-4, -6): 'k', (-7, -6): '-', (-7, -5): 'k'}, side={(-2, -8): '-', (-2, -7): '-'}, back={(6, -8): '-', (6, -7): '-', (5, -7): '-', (6, -6): 'k', (5, -6): '-', (4, -6): 'k', (7, -6): '-'}))
# ---- coats that are more than a tone
def bands(tone, low, wide):                         # bands round him in his swell's way, thinner at their lower ends: tone(letter there) -> the band's letter
    def stripe(name, p, s, c):
        if name in ('fore', 'arm'): at = (p[2] + abs(p[0]) * .3 + 60) % 5.4
        elif name in ('leg', 'haunch', 'tail'): at = (p[1] + p[2] * .8 + 60) % 5.4
        else: at = (s + abs(p[0]) * .5 + 60) % 5.4
        return tone(c) if at < wide * min(1, max(0, (p[2] - low) / 6)) else c
    return stripe
def sundown(u): return 'oro' if u > .74 else 'rwo' if u > .45 else 'pwr' if u > .16 else 'npp'
def sundown2(u): return 'rwo' if u > .62 else 'pwr'
def elbows(B, F):                                   # shaggy forearms
    for n in ('re', 'le'):
        q = getattr(F, n); s = -1 if n == 're' else 1
        for j in range(3): B.tuft(q + (0, -.6, -1.5 * j), (s * .4, -1, -.7), 4.2 - j * .7, 1.7, 'fore', f'arm{s}', .8)
WAYS = dict(
    dusk={2: Look(crown='pw', ear='pwi', back='pwp', add=('forelock',)),
          3: Look(face='pn', crown='pn', ear='pni', muzzle='wk', cheek='pn', back='pnb', hind='nwk', fore='wnk', add=('forelock', 'ruff'))},
    old={2: Look(cheek='yn', crown='nk', ear='nnw', back='nky', add=('torn_ear', 'ruff')),
         3: Look(face='Wy', crown='yn', ear='nnw', back='nky', fur='nk', hind='nk', fore='ynk', add=('torn_ear', 'ruff'), grow=elbows)},
    blood={2: Look(face='wk', muzzle='uw', crown='wk', ear='kki', back='rwr', fore='wwk'),
           3: Look(face='nk', crown='rw', ear='kkr', back='rwo', fur='nk', fore='nkk', add=('forelock', 'long_ears'))},
    black={2: Look(crown='nk', ear='nkb', cheek='nk', back='nkb', fore='wnk', hind='nk'),
           3: Look(face='nk', crown='nk', ear='nkb', back='bny', fur='nk', fore='nnk', hind='nk', eyes='Wy', paw='b', add=('long_ears', 'ruff'))},
    bone={2: Look(muzzle='Wy', crown='wk', ear='kki', back='pwp'),
          3: Look(face='Wy', cheek='yn', crown='nk', ear='kki', back='pnb', hind='nwk', fore='wwk', nose='k')},
    sundown={2: Look(ear='wwo', back='owo', run=lambda u: 'owo' if u > .5 else 'pwp'),
             3: Look(face='wk', cheek='ow', crown='ow', ear='kko', back='rwo', run=sundown, hind='nk', fore='wwk', add=('ruff',))},
    tiger={2: Look(muzzle='wk', crown='wk', back='uwo', fur='uwk', hind='uwk', stripe=bands(lambda c: 'k', -3, 1.7)),
           3: Look(face='wk', cheek='ou', crown='uw', ear='kkw', back='ouo', fur='uwk', hind='uwk', stripe=bands(lambda c: 'k', -3, 1.7), add=('ruff', 'forelock'))},
    pale={2: Look(fore='ynk', cheek='yn', back='pwp', add=('ruff',)),
          3: Look(face='nk', cheek='Wy', crown='nk', ear='kki', back='pnb', fur='Wyn', fore='Wyn', hind='yyn', paw='y', add=('ruff',))})
B2 = Look(back='pwp'); B3 = Look(back='pnb')
WAYS['half'] = {2: Look(B2, right=Look(B2, fore='nk', crown='nk', ear='nkb', cheek='nk')), 3: Look(B3, right=Look(B3, face='nk', muzzle='nk', cheek='nk', crown='nk', ear='kkb', eyes='Wy', fur='nk', fore='nk', hind='nk', add=('long_ears',)))}
WAYS['turned'] = {2: Look(B2, fore='nk', crown='nk', ear='nkb', cheek='nk'), 3: Look(B3, face='nk', muzzle='nk', cheek='nk', crown='nk', ear='kkb', eyes='Wy', fur='nk', fore='nk', hind='nk', add=('long_ears',))}
