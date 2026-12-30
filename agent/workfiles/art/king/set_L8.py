# set_L8.py: the crown that flies apart: running, his gold comes off him plate by plate and streams behind him on red cloth; when he stops it comes home, feet to crown
from parts3_L7 import *
NAME = 'the crown that flies apart'
LINE = 'When he runs his gold comes off him in pieces, and when he stops it snaps shut.'
LEVELS = ('The crown opens: its points fly out behind him on a red ribbon and snap back on when he stands.',
          'The gold plates of his shoulders come off too and stream after him on red cloth.',
          'The whole suit: standing a king of bright gold, running a boy in red with a comet of gold plates behind him.')
FLOATS = True
BAND = 's..s.ss.o..u sWsssssoooou oorooroouruu'
LEAF = {1: dict(l='s... ss.. sWs. sWso .sso', r='...s ..so .soo sooo soou', f='..so.. .sWso. sWrroo ssrwou .soou.', b='.so. ssoo ssoo ssoo'),   # the four points of the crown: left right front back
        2: dict(l='s... ss.. sWs. sWso sWso .sso', r='...s ..so .soo sooo soou soou', f='..so.. .sWso. .sWso. sWrroo ssrwou .soou. ..ou..', b='.so. .so. ssoo ssoo ssoo'),
        3: dict(l='ss... .ss.. sWss. sWsso .Wsso .ssoo ..sso', r='...oo ..so. .sooo ssoou ssou. sooo. soo..', f='...Ws... ..sWso.. .sWssoo. .sWrros. ssrWrwoo ssrrrwou .ssrwou. ..ssou..', b='..so.. .ssoo. .ssoo. ssssoo ssssoo .ssoo.')}
SHOULDER = {2: ('..sss. sWWsso sWssoo sssou. srrw.. .u....', '.ssoo. sssoou ssooou .oouuu ..rrwu ....w.'),
            3: ('...sss.. .sWWsso. sWWWssso sWssssoo ssssoou. ssoou... srrw.... .uu.....', '..soo... .ssooou. sssoooou sssooouu .sooouuu ...oouuu ....rrwu .....uw.')}
GORGET = 'sWWssoou .srrwou.'
BREAST = 'sWssWsooou sWssWsooou .srsWsrou. .urrsrruw. ...ssou...'
SKIRT = 'rrrrrrrrrrwwww sWsrssWsokooou sWsrssWsokooou ssskssssokoouu .uu.kuuuuk.uu.'
YOKE = {2: '..sssssssoooo.. .sWWsssssssooo. sWWsssrrssssoou sWsssrWrrssooou rrrrrrrwrrrwwww', 3: 'ss....ssssoo....oo .sssssssssssooooo. .sWWsssssssssooou. sWWssssrrrssssooou sWsssssrWrrssssooou rrrrrrrrrwrrrrrwwww'}
LAMES = ('.sWWssssssssoooou. .sWssssssssoooouu. .rrrrrrrrrrrrwwww.', 'sWWsssssssssooooouu sWsssssssssooooouuu rrrrrrrrrrrrrrwwwww', 'sWWsssssssssssoooouuu sWsssssssssssoooouuuu sssss.ssssssooo.oouuu .uuu...uuuuuuw...www.')
SIDE = {2: '..sss.. .sWWso. sWWssoo sWsssoo srrrrrw .sWssou .uuuuw.', 3: 'ss...... sWsss... .sWWssoo .sWsssoo .srrrrrw ..sWssou ..uuuuw.'}
SBREAST = 'sWssso sWWsssoo sWssssoo .srrsoou .uuuuuw.'
SSKIRT = 'sWsrsWoo sWsrssoo ssskssou .uu.uuw.'
FLY = dict(m=SIDE[3], a='ssss.oooo sWssWsooo sWssWsoou .srsWrsu. ..uusuw..', k='sWsrsWo sWsrsoo ssskoou .uu.uw.')
COAT = {1: '.rrrrrrw. rrrsorrww .rrsorww. .ssssoou. .rrrrrww. rrrrrrrww rrrrrrwww', 2: '.rrrrrrw. rrrsorrww .rrsorww. .ssssoou. .rrrrrww. rrrsrrrww sssssoooo', 3: '.rrrrrrw. rrrsorrww .rrsorww. .ssssoou. .rrrrrww. rrrsrrrww sssssoooo'}
SLEEVE = ('rrw rrw rrw sou .oo', 'rrw rrw rww sou oo.')
def low(g, x, y): return rows(x, y - len(g.split()) + 1, g)
def wide(g): return len(g.split()[0])
def home(fr, t, i, n):                                 # standing: once in the loop the suit takes a breath and opens, then shuts from the feet up; i: 0 the crown's front point, the last; 0 shut, 1 open
    if t < 9: return 0
    h = 21 - i * 6 / max(1, n); return ease((t - 9 - (n - i) * .4) / 4) if t < h - 1 else .4 if t < h else 0
def crown_on(fr, lv, t, s, n):                         # the four points round the band, each with its own way out
    L = LEAF[lv]; y = -18; w = [round(home(fr, t, i, n) * 10) / 10 for i in range(4)]; flat_ = lambda g: g.replace('W', 's').replace('r', 'o').replace('w', 'u')
    if s == 'right': P = [(-7, y, L['l'], (-3, -2), 2), (-3, y - 1, L['b'], (0, -4), 3), (3, y, ' '.join(r[:2] + r[-3:] for r in L['f'].split()), (3, -3), 0), (-2, y + 1, L['b'], (0, -2), 1)]
    else:
        f = L['f']; P = [(-wide(L['b']) // 2, y - 2, L['b'], (0, -4), 3), (-7, y, L['l'], (-3, -2), 2), (7 - wide(L['r']), y, L['r'], (3, -2), 1), (-wide(f) // 2, y + 1, f if s == 'down' else flat_(f), (0, -5), 0)]
    o = [move(low(g, x, yy), round(a * w[i]), round(b * w[i])) for x, yy, g, (a, b), i in P]
    return [o[0], *o[1:3], low(BAND, -6, -16), o[3]]
def stream(pts, w0, w1, t, amp, vert=False):           # red cloth along a line, a wave runs out along it: its px and where a plate rides on it
    c = curve(*pts)
    def f(q): x, y = c(q); h = amp * q ** .8 * sin(2 * pi * (3 * t / N - q * .9)); return (x + h, y) if vert else (x, y + h)
    return ribbon(f, lambda q: lerp(w0, w1, q), lambda q, v: ('w' if v > .66 else 'r' if v > .2 or q > .8 else 'r') if not vert else ('r' if (v * 5) % 2 < 1.3 else 'w'), 90), f
def ride(f, q, g, dy=0): x, y = f(q); return rows(round(x - wide(g) / 2), round(y - len(g.split()) / 2 + dy), g)
def flying(fr, lv, t, s, b):                           # what streams behind him in the run: the crown's points on a ribbon, his plates on the long cloth
    L = LEAF[min(lv, 2)]; o = []; pul = lambda i: .022 * wave(t, 1, -.12 * i)
    if s == 'right': crown_, suit = ((-4, -18 + b), (-13, -21), (-22, -17), (-31, -20)), ((-2, -8 + b), (-12, -8), (-21, -2), (-31, -5))
    elif s == 'down': crown_, suit = ((-2, -19 + b), (4, -29), (14, -32), (26, -40)), ((3, -8 + b), (13, -11), (20, -17), (30, -22))
    else: crown_, suit = ((3, -17 + b), (11, -15), (17, -6), (20, 6)), ((0, -10 + b), (0, 0), (0, 9), (1, 17))
    r, f = stream(crown_, 3.4, 2.2, t, 2.2); leaves = [ride(f, q + pul(i), L[k], -2) for i, (q, k) in enumerate(((.93, 'b'), (.7, 'l'), (.47, 'f'), (.24, 'r')))]
    top = [r, *leaves]
    if lv == 1: return top, []
    if s == 'up':
        c, g = stream(suit[:3] if lv == 2 else suit, 9, (15, 19)[lv - 2], t, 1.2, True); pl = [ride(g, .32 + pul(0), YOKE[2])] if lv == 2 else [ride(g, (.93, .66, .4)[i] + pul(i), LAMES[2 - i]) for i in range(3)] + [ride(g, .14, YOKE[3])]
        return top, [c, *pl]
    if lv == 3:                                        # the comet: one great cloth that narrows to its end, the crown's points along its upper edge, his plates in the middle
        P = ((-3, -10 + b), (-13, -11), (-23, -8), (-32, -10)) if s == 'right' else ((3, -10 + b), (11, -17), (18, -23), (25, -33)); W = lambda q: 16 - 5 * q; c = curve(*P); wob = lambda q: 1.7 * q * sin(2 * pi * (3 * t / N - q * .9))
        f = lambda q: (c(q)[0] + (wob(q) * .6 if s != 'right' else 0), c(q)[1] + wob(q))
        px = ribbon(f, W, lambda q, v: '.' if q > .93 and (v * 3) % 1 > .72 else ('s' if q < .6 else 'o') if v > .92 - .08 * q else 'w' if .24 < v < .38 or .62 < v < .74 else 'r', 160)
        nx, ny = (0, -1) if s == 'right' else (-.7, -.7); off = lambda q, k: (lambda p: (lambda _: p))((f(q)[0] + nx * k, f(q)[1] + ny * k))
        pl = [ride(off(q + pul(i), -2), 0, FLY[k]) for i, (q, k) in enumerate(((.62, 'a'), (.27, 'm')))]
        lf = [ride(off(q + pul(i), W(q) / 2 + 1), 0, L[k], -1) for i, (q, k) in enumerate(((.86, 'l'), (.52, 'f'), (.2, 'r')))]
        return [], [px, *pl, *lf]
    if lv == 2: suit = suit[:3] if s != 'right' else ((-2, -9 + b), (-12, -10), (-24, -9))
    c, g = stream(suit, 5, (6, 3)[lv - 2], t, (1.3, 2.4)[lv - 2])
    pl = [ride(g, .66 + pul(0), SIDE[2])] if lv == 2 else [ride(g, q + pul(i), FLY[k]) for i, (q, k) in enumerate(((.88, 'k'), (.6, 'a'), (.3, 'm')))]
    return top, [c, *pl]
def cape(fr, lv, t, s):
    walk = fr.act == 'walk'; y1 = (-1, 1, 2)[lv - 1]; w = (9, 10, 11)[lv - 1]; sw = lambda q: (1.4 * wave(t, 4, -.2 * q) if walk else .5 * wave(t, 1)) * q
    tone = lambda u, q, x, y: ('s' if u < .5 else 'o' if u < .8 else 'u') if hem - y < 2 else ('r' if (u + .06 * q) % .36 < .22 else 'w')
    hem = y1
    if s == 'right': b = (5, 7, 0)[lv - 1] if walk else (3, 4, 6)[lv - 1]; return sheet(-10, y1, lambda q: -4 - b * q ** 1.1 + sw(q), lambda q: 0 - 2 * q * walk, tone)
    tone = lambda u, q, x, y: ('s' if u < .5 else 'o' if u < .8 else 'u') if y1 - round(3 * abs(2 * u - 1) ** 2) - y < 2 else ('r' if (u + .06 * q) % .36 < .22 else 'w')
    return sheet(-10, y1, lambda q: -5 - (w - 5) * q ** .6 + sw(q), lambda q: 4 + (w - 5) * q ** .6 + sw(q), tone, lambda u: round(3 * abs(2 * u - 1) ** 2))
def suit_on(fr, lv, t, s, n):                          # his plates at home, feet first in the order they shut
    if lv == 1: return []
    h = lambda i: home(fr, t, i, n); u = lambda i, a: round(a * h(i)); y = -11 - (lv == 3); l, r = SHOULDER[lv]
    if s == 'down':
        o = [move(rows(-7, -5, SKIRT), 0, u(5, 2)), move(rows(-5, -9, BREAST), 0, u(3, -1))] if lv == 3 else []
        x = 9 + 2 * (lv - 2); return o + [rows(-4, -10, GORGET), move(rows(-x - 1, y, l), u(2, -3), u(2, -2)), move(rows(x - wide(r), y, r), u(2, 3), u(2, -2))]
    if s == 'right': return ([move(rows(-4, -4, SSKIRT), 0, u(5, 2)), move(rows(-3, -9, SBREAST), u(3, 2), 0)] if lv == 3 else []) + [move(rows(-5 - (lv == 3), y, SIDE[lv]), u(2, -2), u(2, -2))]
    o = [move(rows((-9, -10, -11)[i], (-7, -4, -1)[i], LAMES[i]), 0, u(5 - i, i + 1)) for i in (2, 1, 0)] if lv == 3 else []
    return o + [move(rows(-8 - (lv == 3), -12, YOKE[lv]), 0, u(2, -2))]
def dress(fr, level, t):
    lv, d, b = level, fr.dir, fr.bob; s = 'right' if d == 'left' else d; walk = fr.act == 'walk'; n = (4, 5, 6)[lv - 1]
    nod = int(not walk and t in (21, 22)); up = lambda p, k=0: move(p, 0, b + k)
    bt = boots(fr, s, *(('s', 'u') if lv == 3 and not walk else ('w', 'w')), 'w'); cp = up(cape(fr, lv, t, s))
    man = up(front(fr, COAT[lv], *SLEEVE)) if s != 'right' else up(side(fr, '.rrrr. rrrrrw rrrrrw rrrrrw ssssoo rrrrrw rrrrww', 'rw', 'o', 's'))
    if walk:
        top, st = flying(fr, lv, t, s, b); band = up(low(BAND, -6, -16))
        if s == 'up': ls = [*top, bt, man, *(st if lv > 1 else [cp])]; if_top = [band]
        else: ls = [*st, *top, *([cp] if lv < 3 else []), bt, man]; if_top = [band]
    else: ls = [bt, man, cp] if s == 'up' else [cp, bt, man]; ls += [up(q) for q in suit_on(fr, lv, t, s, n)]; if_top = [up(q, nod) for q in crown_on(fr, lv, t, s, n)]
    if d == 'left': ls = [mirror(q) for q in ls]; if_top = [mirror(q) for q in if_top]
    body = stack(*map(keep, ls)); body.update(move(headpx(fr), 0, nod))
    for q in if_top: body.update(rim(keep(q)))
    if not walk: body = seam(body, t)
    return Look(close(body), glow=chips(fr, lv, t, s, d))
def seam(px, t):                                       # the flash that runs up along the seams as plate after plate shuts
    a = t - 16
    if not 0 <= a <= 6: return px
    y = -a * 4.4; return {p: 'W' if c in 'so' and y - 2.2 < p[1] <= y and p[1] > -26 else c for p, c in px.items()}
CHIP = (('.s. sWo .u.', '.s. .o. .u.', '.s soo .u', 'so uu', 'su'), ('.ss sWo sou', 'sWso .uu.', '.s. sWu .u.', 'so uu', 'su'), ('.sW. sWso ssou .ou.', 'ssWso .ouu.', '.s. .Wo .so .u.', 'sWs. .ouu', 'so uu'))
def chips(fr, lv, t, s, d):                            # chips of his gold: they break off the last plate in the run and turn over as they fall; standing two jump when the crown shuts
    o = {}; walk = fr.act == 'walk'; m = -1 if d == 'left' else 1
    for b, x, y, v in (((1, *dict(right=(-24, -17), down=(15, -27), up=(17, -4))[s], 0), (13, *dict(right=(-17, -4), down=(20, -12), up=(-12, 6))[s], 0)) if walk else ((20, 8, -23, 1.3), (20, -9, -22, -1.2))):
        a = life(t, b, 9)
        if a is None: continue
        dx, dy = SPEED[s] if walk else (0, 0); g = rows(0, 0, CHIP[lv - 1][min(4, a // 2)]); x = round(x + v * a - .25 * dx * a); y = round(y - 1.6 * a + .33 * a * a - .2 * dy * a); q = rows(x, y, CHIP[lv - 1][min(4, a // 2)]); o |= mirror(q) if m < 0 else q
    return keep(rim(o))
