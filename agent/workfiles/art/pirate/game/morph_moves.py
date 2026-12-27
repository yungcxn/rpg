# morph_moves.py: his own deeds, the same under every hat (page pirate-morph, picked 2026-12-27; the strips: ../morph_under.py): rise, he comes
# up out of the black water as the pirate; drown, he goes back under; skim and skim_back, the dash and the hop back with only the hat over
# the water. a frame is 2 ticks. how deep he stands in it is the game's (player/form/pirate/under.zig): these bodies are whole.
# right is the strip's own pose, frame for frame; down and up are drawn here on the same frames
from game import *
NAMES = ('rise', 'drown', 'skim', 'skim_back'); F = Front
EMERGE = 3                                           # the last frames of a skim: he is where he goes and comes up
BRIM = dict(arms=(('to', -9, -17, -14, -9), (0, 0, '')))
HATS_UP = (2, 3, 4, 3, 2, 2, 0, 0, 1, 0, 0, 0, 0, 0)       # px the hat lies over his head, dive, skim, emerge
PLAITS = (0, -1, -6, -7, -10, -12, -13, -14, -14, -13, -10, -3, 0, 2); PLAITS_BACK = (-1, 0, 5, 7, 10, 12, 14, 15, 14, 13, 10, 3, 0, -2)
TAILS = (2, 6, 6, 9, 10, 10, 10, 10, 10, 7, 3, 0, 0, 0)
def rise(f):
    first = [('down', F())] * 3
    if f == 'right':
        up = Pose(lean=-.04, plait=-1); S = [Pose(sink=1, head=(0, 1))] * 2 + [up] * 5
        S += [Pose(sink=1, lean=.1, feet=((5, -4), (-4, 0))), Pose(sink=1, lean=.1, feet=((5, -1), (-4, 0))), Pose(sink=1, lean=.05, feet=((4, 0), (-4, -2))), Pose(feet=((4, 0), (-4, 0)))]
    else:                                            # one boot on the grass, then the other
        S = [F(sink=1, head=(0, 1))] * 2 + [F()] * 5 + [F(sink=1, legs=((0, -4, ''), (0, 0, ''))), F(sink=1, legs=((0, -1, ''), (0, 0, ''))), F(sink=1, legs=((0, 0, ''), (0, -2, ''))), F()]
    return first + [(f, p) for p in S]
def drown(f):                                        # he takes the brim, looks at us and goes down upright; the hat last
    G = [('down', F(i=i % 8, **BRIM)) for i in (0, 10, 11, 11, 11, 11, 11, 11, 12, 12, 12, 12)]
    last = [(-0, 4), (0, 5), (0, 5), (-2, 5)]
    return G + [(f, Pose(hat=(0, h), i=i) if f == 'right' else F(hat=(0, h), i=i)) for h, i in last]
def skim(f, back, level):
    out_ = []
    for i in range(14):
        up = (0, -HATS_UP[i]); lean = 0 if i < 2 or i > 10 else -.12 if back else .12; sink = 2 if i == 13 else 0
        if f == 'right': p = Pose(sink=sink, lean=lean, hat=up, tail=0 if back or level == 3 and i < 12 else TAILS[i], plait=(PLAITS_BACK if back else PLAITS)[i])
        else: p = F(sink=sink, hat=up, plait=(0, -min(3, HATS_UP[i])))
        out_.append((f, p))
    return out_
def poses(n, f, level): return rise(f) if n == 'rise' else drown(f) if n == 'drown' else skim(f, n == 'skim_back', level)
HELD = (0, 1, 11, 12, 13)                            # the frames of a skim what he holds is still or again seen in, held as he stands
def rows(hatname, level):                            # [(move, facing, [(px, marks line)])]: as game.py's export wants them; his hands are empty but for the dash's ends
    out_ = []; m = load(hatname); num = lambda v: '-' if v is None else str(round(v))
    for n in NAMES:
        for f in FACINGS:
            line = []; k = m.moves('idle', f, level)[0]
            for i, (g, p) in enumerate(poses(n, f, level)):
                px = body_cell(g, level, hatname, p); a, b = hands(g, level, p); say = lambda h: f'{h[0] + X0},{h[1] + Y0}' if h else '-'
                h1 = h2 = '-'
                if n[:4] == 'skim' and i in HELD:    # his hands as he stands, so nothing leaps as he is out again
                    a, b = hands(g, level, k.pose); h1 = f'{num(k.ang)}{" behind" if k.behind else ""}{f" long {k.long}" if k.long != 100 else ""}'; h2 = f'{num(k.ang2)}{" behind" if k.behind2 else ""}{f" long {k.long2}" if k.long2 != 100 else ""}'
                line.append((px, f'{n} {f} {i} ticks 2 hand {say(a)} {h1} off {say(b)} {h2}'))
            out_.append((n, f, line))
    return out_
