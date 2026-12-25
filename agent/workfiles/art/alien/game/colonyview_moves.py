# colonyview_moves.py: a bead seen on its way north (_u, from behind) and south (_d, it comes at us), drawn new in the manner of shapes() of colony.py: outlines at R = 1, x right, y down.
# shears, sting and claw are seen from above: they only turn. the bone spins, the beak falls from above: they are the same whichever way he looks
from game import *
import colony
from colony import turned, disc
NAMES = ()
mir = lambda p: tuple((-x, y) for x, y in p)
def both_(p, a=0, t=0): return [(p, a, t), (mir(p), a, t)]
def dog_d(w, op):                                    # at us: brow, long snout before it, the jaw falls open under it
    o = min(1, op / 36); s = 1.16 if w else 1; ear = ((.3 * s, -.9), (.92 * s, -1.85), (1.02 * s, -.35)) if w else ((.25, -.9), (.75, -2.05), (1, -.45)); sn = .62 if w else .46; y = .95 - .42 * o; d = .25 + 1.0 * o; jw = sn * (1 + .42 * o)
    jaw = ((-.5 * s, .5), (.5 * s, .5), (jw, y + d - .2), (jw * .6, y + d + .25), (-jw * .6, y + d + .25), (-jw, y + d - .2)); hole = ((-.42 * s, .4), (.42 * s, .4), (jw * .78, y + d - .25), (jw * .45, y + d), (-jw * .45, y + d), (-jw * .78, y + d - .25))
    S = both_(ear, 0) + [(jaw, 1, 0)] + ([(hole, 0, 'n')] if o > .2 else []) + [(((-1.02 * s, -.5), (-.55 * s, -1.05), (.55 * s, -1.05), (1.02 * s, -.5), (.8 * s, .25), (.4 * s, .55), (-.4 * s, .55), (-.8 * s, .25)), 0, 0)]
    if o > .2:
        S += both_(((sn * .95, y - .05), (sn * .3, y - .05), (sn * .66, y + (.85 if w else .62))), 0, 'W') + both_(((jw * .8, y + d), (jw * .25, y + d + .05), (jw * .55, y + d - .5)), 0, 'W')
        if w: S += [(((-.17, y), (.17, y), (0, y + .4)), 0, 'W')]
    S += [(((-.36 * s, -.45), (.36 * s, -.45), (sn, .3), (sn, y), (sn * .55, y + .22), (-sn * .55, y + .22), (-sn, y), (-sn, .3)), -.6, 0)] + both_(((.32 * s, -.32), (.86 * s, -.62), (.74 * s, -.2)), 0, 'k')
    return S + [(disc(0, y - .02, .24, 6), 0, 'k')]
HORN = ((.2, -.55), (.55, -1.25), (1.25, -1.6), (2.0, -1.25), (2.25, -.35), (1.75, -.85), (1.25, -1.0), (.95, -.45))
FIRE_ = ((0, .95), (.5, .5), (.62, -.05), (.3, .1), (.12, -.5), (-.12, .05), (-.5, -.2), (-.52, .5))
def flame(x, y, k, v): return [(tuple((x + a * q * k, y + b * q * v * k) for a, b in FIRE_), 0, c) for q, c in ((1.15, 'o'), (.75, 's'), (.4, 'W'))]
def imp_d(op): o = min(1, op / 30); return both_(HORN, -1) + [(((-.7, -.3), (.7, -.3), (.55, .75 + .35 * o), (0, 1.05 + .35 * o), (-.55, .75 + .35 * o)), 1, 0), (((-.95, -.15), (-.6, -.75), (0, -.9), (.6, -.75), (.95, -.15), (.6, .4), (-.6, .4)), 0, 0)] + both_(((.2, -.12), (.72, -.42), (.6, .02)), 0, 'k') + flame(0, .62 + .15 * o, .75 + .25 * o, 1)
def imp_u(op): o = min(1, op / 30); return flame(0, -1.15 - .2 * o, .85 + .3 * o, -1.0)[::1] + [(((-.9, -.1), (-.65, -.75), (0, -1), (.65, -.75), (.9, -.1), (.6, .7), (0, .95), (-.6, .7)), 0, 0)] + both_(HORN, -1) + [(((-.1, -.5), (.1, -.5), (.08, .7), (-.08, .7)), 1.2, 0)]
def kite_v(op, up):                                  # the sail square to us; the wind comes out of it: south its belly swells at us, north one sees the spars
    s = 1 + op / 90; T, B, L, R_ = (0, -1.75 * s ** .5), (0, 1.75), (-1.38 * s, -.25), (1.38 * s, -.25); m = (0, -.35 + (.55 * op / 54 if not up else -.1)); tail = [(((-.12, 1.6), (.12, 1.6), (.32, 2.2), (-.1, 2.75), (.12, 3.1), (-.2, 3.1), (-.38, 2.7), (.02, 2.2)), 1, 0), (((-.1, 2.1), (.6, 1.85), (.6, 2.35)), -1, 0), (((-.15, 2.65), (-.85, 2.4), (-.8, 2.95)), -1, 0)]
    S = tail + [((T, L, m), -1, 0), ((T, m, R_), 0, 0), ((L, m, B), 0, 0), ((m, R_, B), 1, 0)]
    if up: S += [((L, (L[0], L[1] + .16), (R_[0], R_[1] + .16), R_), 0, 'k'), (((-.09, T[1]), (.09, T[1]), (.09, B[1]), (-.09, B[1])), 0, 'k')]
    return S
_shapes = colony.shapes
def shapes(kind, op):
    if kind[-2:] not in ('_d', '_u'): return _shapes(kind, op)
    k, up = kind[:-2], kind[-1] == 'u'
    if k in ('collie', 'wolf'): return dog_d(k == 'wolf', op)
    if k == 'imp': return (imp_u if up else imp_d)(op)
    return kite_v(op, up)
colony.shapes = shapes
TURNS, OWN, SAME = ('sting', 'grazer', 'crab'), ('collie', 'wolf', 'imp', 'kite'), ('vulture', 'skeleton')
def seen(kind, l, R, ang, op, side, face=1):         # px of a big bead: side right, down, up is where he looks, face 1 away from him
    R, ang, op = round(R * 2) / 2, round(ang / 12) * 12, round(op / 6) * 6
    if side == 'right' or kind in SAME: px = colony.bead(kind, l, R, ang, op); return px if face > 0 else {(-x, y): v for (x, y), v in px.items()}
    south = (side == 'down') == (face > 0)
    if kind in ('collie', 'wolf') and not south: return colony.bead(kind, l, R, -84, op)      # thrown up at whom he bites, as a howl: from behind no jaw is seen
    if kind in TURNS: return colony.bead(kind, l, R, 90 if south else -90, op)
    return colony.bead(kind + ('_d' if south else '_u'), l, R, 0, op)
