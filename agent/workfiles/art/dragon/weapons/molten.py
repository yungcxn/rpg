"""molten: magma that burns blue, for the chapters made of melt (pour, mouth): import it before anything is drawn. the five tones of magma_melt's rule keep their steps, so it stays melt: with sky and blue alone it is water
gold -> snow where a flow is thick, sky at its sides, orange -> blue, red -> purple, wine -> navy, the crust black. frost has no purple and no black"""
import arena, magma_melt
from arena import Cell
TABLE = dict(s='y', o='b', r='p', w='n', u='n', e='W', i='y')
def heart(px):                                      # the thick of a flow is white: two px of gold to every side of it
    G = {p for p, v in px.items() if v == 's'}; return {p for p in G if all((p[0] + a, p[1] + b) in G for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1), (2, 0), (-2, 0)))}
def blue(px): H = heart(px); return {p: 'W' if p in H else TABLE.get(v, v) for p, v in px.items()}
class Molten(arena.Blue):
    def put(s, cell, *a, **k): s.sc.put(Cell(blue(cell.px), cell.glow), *a, **k)
    def flat(s, cell, *a): s.sc.flat(Cell(blue(cell.px), cell.glow), *a)
arena.Blue = Molten
magma_melt.LIT = dict(k='n', w='p', n='p', p='b', u='b', r='b', b='y', o='y', y='W', s='W', j='y', g='y')      # what stands beside it takes its light
_runs = magma_melt.runs
def runs(px, *a): o = _runs(px, *a); return {p: TABLE.get(v, v) if v != px.get(p) else v for p, v in o.items()}      # and what it runs down over
magma_melt.runs = runs
ASH = dict(s='n', u='k')
def ashes(c):                                       # dust that is knocked up beside melt is dark ash: yellow sand lay on the trail as blobs
    def dust(x, y, size=6, way=1):
        def d(t):
            k = min(1, .5 + t * .2) * (1 - (t / 21) ** 2); l = [q for q in ((-way * t * .4 - 5, size * k, t, t * .15), (5 + t * .4, size * .8 * k, t, t * .1)) if q[1] >= 4.2]
            l and c.sc.put(arena.billow(l, way).recolour(ASH), x, y, shadow=False)
        c._add(20, d)
    c.dust = dust
