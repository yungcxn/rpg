# ground.py: what he is sewn from, taken off him part by part for the game's sheet, and the furrow his cleaver opens
from show import Cell, ink, rot, ground_
import draw
SEEDS = dict(purple=((13, -28), (18, -26)), red=((-17, -16), (-18, -6)), green=((-11, -25), (-17, -22)), head=((-3, -36), (-3, -28)), belly=((-3, -20), (4, -17)), legs=((-4, -4), (6, -4), (0, -7)))
ink_of = dict(purple='pi', red='riyWb', green='g', head='soW', belly='n', legs='nw')
LEFT = tuple(f'fx_{n}{c}' for n in ('tree', 'stone', 'stump') for c in ('', '_cut')) + ('reel', 'spin_dr', 'spin_ur')
def part_of(reel):                              # each px of the reel to the one it came from
    out_ = {}
    for p, v in reel.items():
        out_[p] = min(SEEDS, key=lambda n: min((p[0] - a) ** 2 + (p[1] - b) ** 2 for a, b in SEEDS[n]) - (60 if v in ink_of[n] and v != 'k' else 0))
    return out_
def whole(px):                                  # the biggest lump alone, no loose ink
    left, best = set(px), []
    while left:
        lump, edge = [], [left.pop()]
        while edge:
            x, y = edge.pop(); lump.append((x, y))
            for q in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                if q in left: left.remove(q); edge.append(q)
        best = max(best, lump, key=len)
    return {q: px[q] for q in best}
def tidy(reel, part):                           # teeth and sack stay with the head, cloth with the belly: film and sheet differ by them
    return {p: 'head' if n == 'purple' and reel[p] in 'soWr' else 'belly' if n == 'head' and reel[p] in 'nb' else n for p, n in part.items()}
def middle(px):                                 # a part round its own middle, on the ground
    x0, x1 = min(x for x, _ in px), max(x for x, _ in px); low = max(y for _, y in px); return Cell(ink({(x - (x0 + x1) // 2, y - low): v for (x, y), v in px.items()}))
def furrow(dx, dy, n):                          # turf laid open along a step, crumbs beside it
    px = {}
    for k in range(n):
        x, y = round((k - n / 2) * dx), round((k - n / 2) * dy) + (k % 7 == 3) - (k % 5 == 1); px[x, y] = 'k'; px.setdefault((x, y + 1), 'w'); px.setdefault((x + 1, y), 'w')
        if k % 4 == 1: px.setdefault((x, y - 1), 'g')
        if k % 6 == 2: px.setdefault((x + 1, y + 2), 'u')
    return Cell(px)
def all_():
    F = draw.load(); R = F['reel'].px; PART = tidy(R, part_of(R)); F2 = {'fx_reel': F['reel'], 'fx_spin_dr': F['spin_dr'], 'fx_spin_ur': F['spin_ur']}
    gone = set()
    for n, off in enumerate((('purple',), ('green', 'red'), ('head',), ('belly',))):
        gone |= set(off); F2[f'fx_rest{n + 1}'] = Cell(ink(whole({p: v for p, v in R.items() if PART[p] not in gone})))
    for n in SEEDS:
        c = middle(whole({p: v for p, v in R.items() if PART[p] == n})); F2[f'fx_{n}'] = c
        if n != 'belly': F2[f'fx_{n}_lies'] = middle(ground_(rot(c, 90 if n in ('red', 'legs', 'head') else -90)).px)
    F2['fx_furrow'], F2['fx_furrow_d'], F2['fx_furrow_v'] = furrow(1, 0, 15), furrow(.8, .8, 14), furrow(0, 1, 13)
    return F2
