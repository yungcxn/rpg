# set_DK_l4.py: the standing shadow with another monster behind him, small (the user 2026-12-30 on DK_l): a crouched, long armed one with his own face, that hangs on his back
from parts3_DK_l3 import *
NAME = 'the one at his shoulder'
LINE = 'Something crouches behind him, crowned as he is, with his own face. It looks over his shoulder and holds his cape shut with long hands.'
LEVELS = ('His shadow on the grass is not his: it is bent and crowned, and one long arm feels its way round his feet.', 'Its head and one hand have come up. It has his face, and it watches you.',
    'It is all there: bent over his back, both long arms round him. When he rests, it comes close to his ear.')
CROWN = {1: '''
...kk..kk..kk...
..kssk.kk.kouk..
..kssskWskkouk..
...ksssssoouk...
...ksspsopouk...
...kuuuuuwwwk...''', 2: '''
...kk..kk..kk...
..kWsk.kk.kouk..
..kssskWskkouk..
...kskksskkuk...
...kWssssoouk...
...kspsspoopk...
...kuuuuuwwwk...''', 3: '''
.......kk.......
..kk..kWsk..kk..
.kWsk.kssk.kouk.
.kssk..ks..kouk.
..kskkkssokkuk..
..kWsssssooouk..
..kspsspsoopuk..
..kuuuuuuwwwwk..'''}
ITS = {2: '''
..k..........k.
..kk...kk...kk.
.kpk..kipk..kk.
.kpnk.kipk.knk.
..kpnkkpnkknk..
..kipppppnnnk..
..knnnnnnnnkk..''', 3: '''
.......k.......
..k...kik...k..
.kk...kipk..kk.
.kik..kipk..kpk
.kipk.kppk.kpnk
..kipkkppkkpnk.
..kippkppnkpnk.
..kieipppipnnk.
..kppppppnnnnk.'''}
def head(fr, d, level, t, blink=0):                              # his own head once more: black hair, a violet face, the same eyes
    f = at(fr.act, d, 0) if fr.act == 'walk' else at('idle', d, 0); b = f.bob; o = {}
    for p, c in headpx(f).items():
        o[p] = {'o': 'p', 'w': 'n', 'u': 'n'}.get(c, c) if f.part[p] == 'face' else {'W': c}.get(c, 'k') if f.part[p] != 'hair' else 'n' if c == 'u' and (p[0] + p[1]) % 2 else 'k'
    if blink: o = {p: 'n' if c == 'W' else c for p, c in o.items()}
    c = ITS[level].split(); return put(o, rows(-8 + (d == 'right'), -15 - len(c), ITS[level]))
def edge(px, a='p', b='n'):                                      # a violet light on its upper left edge
    s = set(px); return ink4({(x, y): a if (x - 1, y) not in s and x < 0 or (x, y - 1) not in s and x < 3 else b if (x, y - 1) not in s else c for (x, y), c in px.items()})
def limb(P, w0=3.4, w1=2.2): return ink4(stroke(P, w0, w1, 'pkk'))
HAND = '''
.....kkk.
..kkkpppk
kkpppkppk
iipkkppkk
kkkppkpk.
.iipkkpk.
.kkkppkk.
..iipkk..
..kkkk...'''
def hand(x, y, way, shut=0):                                     # long fingers that lie on the cape; way 1: from the right, their tips at x; -1: from the left; shut: they have closed a little more
    o = rows(x - shut, y + (shut > 1), HAND); return o if way == 1 else mirror(o)
def man(fr, level, t):                                           # the heir as he is, in a dark red cape with a gold hem
    d, b = fr.dir, fr.bob; sw = swing(fr, t, 1.5, .6, .4); w = level > 1
    feet = {p: {'r': 'w', 'u': 'n', 'w': 'k', 'o': 'n'}.get(c, c) for p, c in fr.px.items() if p[1] > -4}; hem = [(1, 1, 'ssssoooouu')]
    if d == 'right': C = cloth(span([(-11, -5, 3), (-7, -6, 3), (0, -9 - w, 3)], b, sw), [(0, 0, 'r'), (.3, .24, 'w'), (.38, .32, 'r'), (.62, .56, 'w'), (.74, .7, 'r'), (.86, .84, 'w')], 1.2, hem)
    else: C = cloth(span([(-11 - (d == 'up'), -5, 4), (-8, -7, 6), (0, -9 - w, 8 + w)], b, sw), [(0, 0, 'r'), (.26, .22, 'w'), (.32, .28, 'r'), (.56, .6, 'w'), (.62, .67, 'r'), (.78, .82, 'w')], 2.4, hem)
    if d == 'down':
        for x, y in list(C):
            q = 1 + 1.8 * max(0, (y + 9) / 9); m = -.5 + sw((y + 10) / 10)
            if y > -10 + b and abs(x - m) <= q: C[x, y] = 'n' if abs(x - m) <= q - 1 and y > -8 else 'k'
    neck = {p: 'r' for p, c in fr.px.items() if c == 'r' and fr.head[3] < p[1] <= -9 + b}
    c = CROWN[level].split(); cr = rows(-8 + (d == 'right'), -15 - len(c) + b, CROWN[level]); cr = swap(cr, 'p', 's') if d == 'up' else cr
    if level > 1: cr.update({q: 'W' for q in glint(cr, t, 'so', .5, 1 + (level == 3))})
    return put(feet, ink4(C), neck, headpx(fr), cr)
BENT = '''
.......kk..............
.kk....kk...kk.........
.kkk..kkkk.kkk.........
..kkkkkkkkkkk..........
..nnnnnnnnnnn..........
..kkkkkkkkkkk..........
...kkkkkkkkkkkkk.......
...kkkkkkkkkkkkkkkk....
...kkkkkkkkkkkkkkkkkk..
....kkkkkkkkkkkkkkkkkk.
......kkkkkkkkkkkkkkkkk
.......kkkkkkkkkkkkkkkk
.......kkkkkkkkkkkkkkkk
......kkkkkkkkkkkkkkkkk
.....kkkkkkkkkkkkkkkkk.
....kkkkkkkkkkkkkkkkkk.
...kkkkkkkkkkkkkkkkkk..
...kkkkkkkkkkkkkkkkkk..
..kkkkkkkkkkkkkkkkkk...
..kkkkkkkkkkkkkkkkk....
..kkkkkkkkkkkkkkkk.....
..kkkkkkkkkkkkkkk......
...kkkkkkkkkkkkk.......
.....kkkkkkkkk.........'''
CLAW = ('''
....kkk....
..kkk.kkk..
..k..kkkkkk
.kkkkkkkkkk
kk..kkkkkk.
k..kkkkkk..
...k..k....''', '''
.kk........
..kkk..kk..
kk..kkkkkkk
.kkkkkkkkkk
...kkkkkkk.
.kkk.kkkk..
kk...k.....
.....kk....''')                                                   # its hand on the grass, half shut and open
SMOKE = ('.pp.|pkkp|kkk.|.k..', '..pp|.pkk|pkkk|.kk.|.k..', '...p|..pk|.pkk|.kk.|k...', '...p|..pk|.pkk|.k..')
FLOATS = True                                                    # bits of it that rise off its back
def dress(fr, level, t):
    if fr.dir == 'left': return turned(dress, fr, level, t)
    d, walk = fr.dir, fr.act == 'walk'; T = t % N; body = man(fr, level, t); b, bl = fr.bob, late(fr, t); side = d == 'right'; blink = T in (20, 21)
    near = 0 if walk else hold(t, 5, 10, 16, 20); front = {}
    if level == 1:
        k = .5 + .5 * wave(t, 2) if walk else hold(t, 3, 9, 14, 21)
        s = {(x + round(.8 * -y / 24 * wave(t - 2, 4 if walk else 1)), y): c for (x, y), c in rows(-1, -29, BENT).items()}; e = 5 - 7 * k
        q = (12 + e * .7, 6); s = put(s, stroke([(18, -12), (21, -6), (22, 1)], 5, 4, 'k'), stroke([(22, 1), (17 + e * .3, 5), q], 4, 2.6, 'k'), rows(round(q[0]) - 9, round(q[1]) - 3, CLAW[k > .2 and (walk or not 11 <= t < 13)]))
        ground = {p: 'n' if (p[0], p[1] - 1) not in s and (p[0], p[1] + 1) in s else s[p] for p in s}
        return closed(Look(body, {}, {}, {}, mirror(ground) if side else ground))
    if level == 2:
        if side:
            hx, hy = -10 - 2 * walk, -3; neck = poly([(-13 - walk, -17), (-8, -17), (-3, 0), (-20, 0), (-17, -8)]); ground = pool(11, 4, t, -8, 0)
            front = move(hand(-2, -10, -1), 0, b)
        else:
            hx, hy = 12 + walk, -2; neck = poly([(6, -14), (15, -14), (16, -6), (20, 0), (3, 0)]); ground = pool(11, 4, t, 9, 0); front = move(hand(3, -10, 1), 0, b)
        cut = {p for p in neck if p[1] < -3 + 1.4 * math.sin(p[0] * .7 + 2 * math.pi * t / N)}; back = put(edge(dict.fromkeys(cut, 'k'), 'p', 'k'), move(head(fr, 'right' if side else 'down', 2, t, blink), hx, hy + bl))
    else:
        g = round(2 * near)
        if side:
            lag = 5 if walk else 0; hx, hy = -12 - lag + g, -6 + g + walk
            B = poly([(-6, -12), (-12, -17), (-18, -17), (-22, -11), (-23, -4), (-20, 0), (-4, 0)]); c = round(2.4 * math.sin(2 * math.pi * t / 6)) if walk else 0; up = 1 if walk and t % 6 in (0, 1, 2) else 0      # it creeps after him: the back heaves, a leg pulls up
            B = {(x - (y < -9 and walk and up), y - (up if y < -8 else 0)) for x, y in B} | {(x, y) for x, y in B if y > -11}; back = move(edge(dict.fromkeys(B, 'k')), -lag, 0); leg = limb([(-17 - lag, -8 - up), (-18 - lag + c, -4 - up), (-13 - lag + c, 0 - (c > 1))])
            back = put(back, leg, move(head(fr, 'right', 3, t, blink), hx, hy + bl))
            front = limb([(-12 - lag, -10), (-9 - lag / 2, -7 + 2 * walk), (-3, -8 + b)]); front = put(front, hand(-3, -11 + b, -1, g // 2)); ground = pool(14, 4, t, -8 - lag // 2, 0)
        else:
            hx, hy = 11 - g + walk + (round(wave(t, 2)) if walk else 0), -4 + (g > 1)
            B = poly([(-8, -20), (-12, -16), (-13, -8), (-11, 0), (12, 0), (14, -6), (12, -12), (7, -16), (0, -16), (-4, -20)]); back = edge(dict.fromkeys(B, 'k'))
            u = round(wave(t, 2)) if walk else 0; back = {(x + (u if y < -5 else 0), y - (y < -9 and t % 6 in (0, 1, 2) and walk)): c for (x, y), c in back.items()}; back = put(edge({p: 'k' for p in back}) if u or walk else back, limb([(-10 + u, -15), (-15 + u, -8), (-10, -1)]), move(head(fr, 'down', 3, t, blink), hx, hy + bl), limb([(12 + u, -11), (16 + u, -5), (9, -6)]))
            front = move(put(hand(3, -11, 1, g), hand(5, -8, -1, 0)), 0, b); ground = pool(15, 4, t, 0, 0)
    X = ([(-14, -16, 0), (-16, -11, 12)] if level == 3 else []) if not side else ([(-22, -15, 0), (-25, -9, 12)] if level == 3 else []); back = put(sparks(t, X, 10, 8, 2, SMOKE), back)
    if d == 'up' and level > 1:                                  # seen from behind its bent back lies over him, and its head is turned away too
        hd = head(fr, 'up', level, t); up_ = {p: c for p, c in back.items()}
        if level == 2: q = put(edge(dict.fromkeys(cut, 'k'), 'p', 'k'), move(hd, hx, hy + bl)); front = move(q, -2, 2)
        else: B = poly([(-2, -9), (0, -13), (5, -16), (11, -14), (15, -7), (16, 2), (-3, 2)]); front = put(edge(dict.fromkeys({(x + u, y - (y < -9 and t % 6 in (0, 1, 2) and walk)) for x, y in B}, 'k')), {(8 + u - (y < -9), y): 'p' if y % 3 else 'n' for y in range(-7, 0)}, limb([(1 + u, -10), (-6, -9), (-9, -5)], 3, 2.2), limb([(12 + u, -9), (16 + u, -4), (11, 1)]), move(hd, hx - 1, hy + bl + 2))
        back = {}
    return closed(Look(body, back, front, {}, ground))
