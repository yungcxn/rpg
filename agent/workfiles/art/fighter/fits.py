# fits.py: his body. Picked 12-27: d, The Mane, under hat a, with walker.py's head where it was (a lift of 1 px looked weird to him).
# the other five outfits were not picked. figure('d', level, view, move, phase) -> {(x, y): letter} round his soles, facing right for 'right'
import functools, math, os, sys
sys.dont_write_bytecode = True; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from types import SimpleNamespace as NS
from man import ink
from walker import FACE, CAP, CLOTH, POINT, WALK, RUN, KNEE, rows, shoe, tail
NAMES = dict(a='Wide Trousers', b='One Sleeve', c='The Blanket', d='The Mane', e='Coat On His Shoulders', f='Old Iron')
SKIN = dict(down=('....ouooooou....', '....ooouuouu....', '....ouuouuuu....', '....oouwouuu....', '.....ouwouu.....', '.....ouuouu.....'),
    right=('....uoooo.......', '....uooooo......', '....uuoouu......', '....uuouu.......', '....uuouu.......', '....uuouu.......'),
    up=('....ooouuouu....', '....oouwwuou....', '....ouuwwuuu....', '....oouwwuuu....', '.....ouwuuu.....', '.....ouwuuu.....'))
def limb(pts, wide, tone):                           # a limb or sleeve as rows across its way; wide(f) px at f 0..1 of it
    out = {}; n = max(2, round(sum(max(abs(b[1] - a[1]), abs(b[0] - a[0])) for a, b in zip(pts, pts[1:])) * 2)); seg = len(pts) - 1
    for i in range(n + 1):
        f = i / n; k = min(seg - 1, int(f * seg)); g = f * seg - k; (x0, y0), (x1, y1) = pts[k], pts[k + 1]; w = max(1, round(wide(f))); x = x0 + (x1 - x0) * g; y = round(y0 + (y1 - y0) * g); a = round(x - (w - 1) / 2)
        for j in range(w): out[a + j, y] = tone[min(len(tone) - 1, j * len(tone) // w)]
    return out
def lay(body, part, rim='k'):                        # a part over the body with its own outline; rim: the line where it lies on him, None: only against the ground
    for k in ink(part):
        if k not in part and (k not in body or rim): body[k] = rim if k in body and body[k] != 'k' else 'k'
    body.update(part)
def recolor(part, f): return {k: f(k, c) for k, c in part.items()}
def cloth(c, x, y, n, tone='rw', back=None, drop=1.0, w=2, turn=0):   # a loose end from (x, y): it hangs, and stands out behind him by his pace
    pace = (0, .6, .95)[(c.go + c.run)]
    if c.side: q = tail((x, y), n, (.25 + pace * .6) if back is None else back, pace, c.t + turn, w, drop)
    else: q = tail((x, y), n, (.3 if back is None else back) + math.sin(c.t + turn) * .1, pace * .25, c.t + turn, w, drop, flat=True)
    return {k: tone[0] if v == 'r' else tone[-1] for k, v in q.items()}
def legs(c, tone, dark, wide=lambda f: 3, shin=None, top=0):   # both legs, far one first; shin(k, colour, foot y) paints the lower part
    out = []
    for n in (1, 0):
        p = (c.ph + 3 * n) % 6
        if c.side:
            ax, up = (RUN if c.run else WALK)[p] if c.go else ((-1.6, 0), (1.8, 0))[n]; hx = (.6 if n else -.4) + (0 if c.go else (.6 if n else -.6)); kn = KNEE['run' if c.run else 'walk'][p] if c.go else .4; foot = -3 - up
            L = limb([(hx, c.hip - top), ((hx + ax) / 2 + kn, (c.hip + foot) / 2), (ax, foot)], wide, dark if n else tone); S = shoe(ax + .4, -1 - up, n, True)
        else:
            s = 1 if n else -1; ahead = (1, 1, 0, -1, -1, 0)[p] if c.go else 0; lift = (0, 0, 0, 1, 2, 1)[p] * (2 if c.run else 1) if c.go else 0; w = wide(.5); x = .5 + s * max(2.1, w / 2 + .5) + c.sway * .5; foot = -3 - lift
            L = limb([(.5 + s * 2.1, c.hip - top), (x, foot)], wide, dark if ahead < 0 else tone); S = shoe(.5 + s * 2.1, -1 - lift, ahead < 0, False)
        if shin: L = recolor(L, lambda k, v: shin(k, v, foot))
        out.append((n, {**S, **L}))
    return out
def arm(c, n, tone, wide=lambda f: 2, fist=True, band=None, reach=0, high=0):   # n 1: the near one from the side, his right (left for us) from the front is n 0
    n_leg = (c.ph + 3 * (1 - n)) % 6; s = math.cos(n_leg / 6 * math.tau) if c.go else 0; h = 3 * (1.35 if c.run else 1)
    if c.side: sx = (0 if not n else 1) + c.lean; hx = sx + s * h + (0 if c.go else .6); hy = -6 + c.bob - abs(s) * 1.2 - (3 if c.run else 0) - high; q = [(sx, -10 + c.bob), (sx + s * h * .35 - (1.2 if not c.go or c.run else .4), -8 + c.bob), (hx, hy - 1 + reach)]
    else: m = 1 if n else -1; hx = .5 + m * 4.9 + c.sway - m * (c.run and s > 0); hy = -5 + c.bob - (1 if s * (1 if c.view == 'down' else -1) < -.3 else 0) - (2 if c.run else 0) - high * (not c.run); q = [(.5 + m * 4.4 + c.sway, -10 + c.bob - high), (.5 + m * 5 + c.sway, -8 + c.bob), (hx, hy - 1 + reach)]
    A = limb(q, wide, tone); x, y = round(hx - .5), round(hy)
    if band: A.update({(x + i, y - 1): v for i, v in enumerate(band)})
    if fist: A.update({(x + i, y + j): v for j, r in enumerate(('so', 'ou')) for i, v in enumerate(r)})
    return A, (x, y), s
def trunk(c, art, table=None): return {(x + c.sway + (round(c.lean * (-6 + c.bob - y) / 9) if c.side else 0), y): v for (x, y), v in rows(art[c.view], -11 + c.bob, table).items()}
def belt(c, y, tone, n=1): a, b = (-3, 2) if c.side else (-3, 4); return {(x + c.sway, y + c.bob + j): tone[min(len(tone) - 1, (x - a) * len(tone) // (b - a + 1))] for x in range(a, b + 1) for j in range(n)}
def bare(c, body, tone, dark, **kw):
    for n, L in legs(c, tone, dark, **kw): lay(body, L, 'k')
    lay(body, trunk(c, SKIN), None)
def arms(c, body, tone=('ou', 'ou'), rim='w', **kw):
    order = (1, 0) if c.side else (0, 1)             # from the side the far one lies behind him
    for n in order:
        A, _, _ = arm(c, n, tone[n], **kw)
        if c.side and n == 1: [body.setdefault(k, v) for k, v in {**{k: 'k' for k in ink(A)}, **A}.items()]
        else: lay(body, A, rim if c.side else 'k')
# --- the six. each: level 1 honest, 2 feared, 3 beyond a man
def wide_trousers(c, body):                          # bare chest, a cloth as broad as two men on his legs, tied at the ankle; the fists rest high at the sash
    lit, mid, low, fold = (('o', 'u', 'w', 'w'), ('W', 'y', 'b', 'b'), ('b', 'n', 'k', 'k'))[c.lv - 1]; hem = ('w', 'r', 's')[c.lv - 1]; prof = ((3.6, 4.6, 5.4, 5.8, 5.4), (4, 5.4, 6.4, 7, 6.6), (4, 5.8, 7, 7.8, 7.4))[c.lv - 1]
    tone, dark = (lit + mid + mid + mid + low, mid + low + low + low + 'k')
    if c.side:
        for n, L in legs(c, tone, dark, wide=lambda f: 3 + (prof[3] - 3) * math.sin(min(1, .1 + f) * math.pi * .72), top=1): F = max(y for _, y in L); lay(body, recolor(L, lambda k, v: hem if k[1] == F - 2 and c.lv > 1 else v))
        lay(body, trunk(c, SKIN), None)
    else:
        lay(body, trunk(c, SKIN)); P = {}; S = {}
        for n in (0, 1):                             # each leg a sack of its own: the lifted one shorter, its knee broader
            m = 1 if n else -1; p = (c.ph + 3 * n) % 6; lift = (0, 0, 0, 1, 2, 1)[p] * (1.6 if c.run else 1) if c.go else 0; foot = round(-2 - lift); S.update(shoe(.5 + m * (prof[4] / 2 + .3), foot + 1, n == 1 and False, False))
            for j, y in enumerate(range(-6 + c.bob, foot + 1)):
                w = prof[min(4, round(j * 4 / max(1, foot + 6 - c.bob)))] + (.7 if lift and j > 1 else 0)
                for i in range(round(w)): x = 1 + i if m > 0 else -i; P[x, y] = hem if y == foot and c.lv > 1 else fold if i == 0 and j > 0 else (lit if i >= round(w) - 1 else fold if i == 2 and j > 1 else mid) if m < 0 else (low if i >= round(w) - 2 else fold if i == 2 and j > 1 else mid)
        lay(body, S); lay(body, P)
    if c.lv == 3 and not c.up: body.update({(x + c.lean // 2, -10 + c.bob + j): 'w' for j, x in enumerate((3, 2, 1) if c.side else (2, 1, 0))})
    lay(body, belt(c, -7, ('bbn', 'rrw', 'orrw')[c.lv - 1], 1 if c.lv == 1 else 2), None)
    if c.lv > 1 and not c.up: body.update({(1, -7 + c.bob): 's', (2, -7 + c.bob): 's'})
    E = {}
    for j in range((1, 1, 2)[c.lv - 1]): E.update(cloth(c, -4 if c.side else 1 - 2 * j * (c.lv == 3), -6 + c.bob, (3, 4, 8 - 2 * j if c.go else 4)[c.lv - 1], ('bn', 'rw', 'rw')[c.lv - 1], back=None if c.side else (-.1, .12)[j], turn=j))
    E = {k: v for k, v in E.items() if k[1] < -1}
    if c.side: [body.setdefault(k, v) for k, v in {**{k: 'k' for k in ink(E)}, **E}.items()]
    else: lay(body, E, None)
    arms(c, body, band=(None, 'rw', 'so')[c.lv - 1], high=1)
def one_sleeve(c, body):                             # a robe that leaves one shoulder bare; the other arm is lost in a sleeve that hangs lower each level
    tone, edge = (('ybn', 'n'), ('orw', 'W'), ('bnk', 's'))[c.lv - 1]; a, b, d = tone
    for n, L in legs(c, ('wwk', 'nnk', 'rrw')[c.lv - 1], ('kkk', 'kkk', 'www')[c.lv - 1]): lay(body, L)
    R = dict(down=(f'....{a}{b}{edge}ooooo....', f'....{a}{b}{b}{edge}uouu....', f'....{b}{b}{b}{b}{edge}uuu....', f'....{b}{b}{b}{b}{d}{edge}uu....', f'....{b}{b}{b}{b}{d}{d}{edge}{d}....', f'....{b}{b}{b}{d}{b}{d}{d}{d}....'),
        right=(f'....{a}{b}{b}{edge}o.......', f'....{a}{b}{b}{b}{edge}o......', f'....{b}{b}{b}{b}{edge}u......', f'....{b}{b}{b}{b}{d}.......', f'....{b}{b}{b}{d}{d}.......', f'....{b}{b}{b}{d}{d}.......'),
        up=(f'....oouw{edge}{b}{b}{d}....', f'....ouu{edge}{b}{b}{b}{d}....', f'....ou{edge}{b}{b}{b}{b}{d}....', f'....u{edge}{b}{b}{b}{b}{b}{d}....', f'....{edge}{b}{b}{b}{b}{b}{d}{d}....', f'....{b}{b}{b}{b}{b}{d}{d}{d}....'))
    T = trunk(c, R); n_rows = (2, 3, 4)[c.lv - 1]; sw = math.sin(c.t + .6) * (2 if c.run else 1.2) if c.go else 0
    for j in range(n_rows):
        x0, x1 = (-3 - j // 2 - (c.go and j > 0), 3) if c.side else (-3 - j // 2, 4 + j // 2)
        for x in range(x0, x1 + 1):
            if (x < 2 - j // 2 if c.side else c.up or not 1 <= x <= 1 + j // 2): T[x + round(sw * j / 4) + c.sway, -5 + c.bob + j] = edge if j == n_rows - 1 else b if x < 2 else d
    lay(body, {k: v for k, v in T.items() if k[1] < -1}, None); lay(body, belt(c, -7, ('ww', 'nnk', 'orw')[c.lv - 1]), None)
    big = 1 if c.up else 0                           # his right arm
    A, _, _ = arm(c, 1 if c.side else 1 - big, 'ou', band=(None, 'Wy', 'so')[c.lv - 1])
    if c.side: [body.setdefault(k, v) for k, v in {**{k: 'k' for k in ink(A)}, **A}.items()]
    else: lay(body, A)
    fall = (1, 2, 3)[c.lv - 1]; mouth = (3.4, 4.6, 5.6)[c.lv - 1]; S, (hx, hy), s = arm(c, big, tone, wide=lambda f: 2 + (mouth - 2) * f ** 1.3, fist=False, reach=fall); low = max(y for _, y in S)
    S = {(x - (round(s * (y - low + 3) * .4) if c.side and y > low - 3 and c.go else 0), y): (edge if y == low else 's' if c.lv == 3 and (x + y) % 4 == 0 and y > low - 5 else v) for (x, y), v in S.items()}
    lay(body, S); mid = round(sum(x for x, y in S if y == low) / max(1, sum(y == low for _, y in S)))
    if c.lv == 3: body.update({(mid + i, low + 1): 'r' for i in (-1, 0, 1) if low < -2})
    elif c.lv == 1: lay(body, {(mid + i, low + 1): 'so'[i] for i in (0, 1)}, None)
def blanket(c, body):                                # a heavy woven blanket with a hole for the head: no arms, a wedge on two legs, the fists only when he runs
    for n, L in legs(c, ('nnk', 'nnk', 'rrw')[c.lv - 1], ('kkk', 'kkk', 'www')[c.lv - 1]): lay(body, L)
    lay(body, trunk(c, SKIN), None); n_rows = (7, 8, 8)[c.lv - 1]; lag = math.sin(c.t + .8) * (1.8 if c.run else 1) if c.go else math.sin(c.t) * .4; M = {}
    if c.run: arms(c, body)
    for j in range(n_rows + 2):
        f = j / n_rows; half = 3.2 + min(j, n_rows) ** .75 * 1.02; trail = (j * (.42 if c.run else .2) if c.go else 0) if c.side else 0; a, b = (round(-half * .92 - trail), round(half * .72 - trail * .5)) if c.side else (round(.5 - half), round(.5 + half)); y = -11 + c.bob + j - (round(trail * .4) if c.run else 0)
        for x in range(a, b + 1):
            side_f = (x - a) / (b - a); point = side_f if c.side else abs(side_f - .5) * 2
            if j >= n_rows and not (c.lv > 1 and j == n_rows and x % 2 == 0): continue
            base = ('uuw', 'rrw', 'nnk')[c.lv - 1][min(2, int(side_f * 3))]; v = base; zig = (x + (j % 2)) % 4
            if c.lv == 1: v = 'w' if j in (2, 5) else 'o' if j == 3 and side_f < .5 else base
            elif c.lv == 2: v = 's' if j == 4 and x % 4 in (0, 1) or j == 5 and x % 4 in (2, 3) else 'n' if j == 2 or j == n_rows - 1 else 'o' if side_f < .12 else 's' if j == n_rows else base
            else: v = 's' if j == 3 and x % 4 == 0 or j == 4 and x % 4 != 2 else 'r' if j in (5,) or j == 1 else 's' if j == n_rows else 'b' if side_f < .15 else base
            M[x + c.sway + round(lag * f) + (round(c.lean * (1 - f)) if c.side else 0), y] = v
    if c.view == 'down': M = {k: v for k, v in M.items() if not (abs(k[0] - .5 - c.sway) < 1.6 and k[1] <= -11 + c.bob)}
    lay(body, {k: v for k, v in M.items() if k[1] < -1})
def mane(c, body):                                   # a hide over the shoulders, its hair stands off; at level 3 the whole beast hangs down his back
    bare(c, body, ('nnk', 'wwk', 'rrw')[c.lv - 1], ('kkk', 'kkk', 'www')[c.lv - 1], shin=lambda k, v, foot: ('uw', 'yb', 'kn')[c.lv - 1][k[0] % 2] if k[1] >= foot - (c.lv > 1) else v)
    lay(body, belt(c, -6, ('uw', 'rrw', 'sso')[c.lv - 1]), None); lit, mid, low = (('o', 'u', 'w'), ('W', 'y', 'b'), ('b', 'n', 'k'))[c.lv - 1]
    lit, mid, low = (('u', 'w', 'k'), (lit, mid, low), ('b', 'n', 'k'))[c.lv - 1]
    def hair(x, y, f): root = (x * 5 + 40) % 7; dark = (x + c.sway) % 3 == 0 and y % 4 in (1, 2) ; return 'r' if c.lv == 3 and root == 3 and y in (2, 3, 6) else low if dark or f > .88 else lit if f < .3 and not dark or y == 0 and f < .7 else mid
    def hide(n_rows, w0, w1, x0=0.0, y=-11): return {(x, y + c.bob + j): hair(x, j, (x - x0 - .5) / (2 * (w0 + (w1 - w0) * j / n_rows)) + .5) for j in range(n_rows) for x in range(round(x0 + .5 - w0 - (w1 - w0) * j / n_rows), round(x0 + .5 + w0 + (w1 - w0) * j / n_rows) + 1) if j < n_rows - 1 or (x + c.ph) % 3}
    arms(c, body, band=(None, 'yb', 'so')[c.lv - 1])
    if c.lv > 1:                                     # the rest of the hide, down his back
        long = (0, 6, 9)[c.lv - 1]; pace = c.go + c.run
        if c.side: B = {(x - 3 - round(j * .35 * pace) + (round(math.sin(c.t - j * .6) * .7) if c.go else 0), -10 + c.bob + j - round(j * .12 * pace)): hair(x, j, (x + 2) / 4) for j in range(long) for x in range(-1 - (j < 6), 1 + (j < long - 2)) if j < long - 1 or x % 2}; [body.setdefault(k, v) for k, v in {**{k: 'k' for k in ink(B)}, **B}.items()]
        elif c.up: B = {(x + c.sway + (round(math.sin(c.t - j * .5) * .8) if j > 3 else 0), -9 + c.bob + j): hair(x, j, (x + 3) / 7) for j in range(long - 1) for x in range(-3 + (j > 5), 5 - (j > 5)) if j < long - 2 or x % 3}; lay(body, {k: v for k, v in B.items() if k[1] < -1})
    n_rows, w1 = ((4, 6.0), (5, 7.2), (6, 8.0))[c.lv - 1]
    H = hide(n_rows, 3.4, w1 * .72, -1.2 + c.lean) if c.side else hide(n_rows, 4.2, w1, c.sway)
    if c.view == 'down': H = {k: v for k, v in H.items() if abs(k[0] - .5 - c.sway) > .9 + (k[1] + 11 - c.bob) * .5}
    lay(body, H)
    if c.lv == 3 and c.view != 'up': body.update({(2 + c.lean, -10 + c.bob): 'W', (2 + c.lean, -9 + c.bob): 's'} if c.side else {(-1 + c.sway, -10 + c.bob): 'W', (2 + c.sway, -10 + c.bob): 'W', (0 + c.sway, -9 + c.bob): 's', (1 + c.sway, -9 + c.bob): 's'})
def shoulder_coat(c, body):                          # a coat only hung over him, nobody in its sleeves: they swing. his own arms are folded till he runs
    lit, mid, low, lin, edge = (('y', 'b', 'n', 'n', 'n'), ('b', 'n', 'k', 'r', 's'), ('W', 'W', 'y', 'n', 's'))[c.lv - 1]; pace = c.go + c.run; n_rows = (6, 9, 10)[c.lv - 1]; B = {}; lag = math.sin(c.t + .7) * (.6, 1, 1.4)[pace]
    for j in range(n_rows):                          # what hangs behind him: from the front its lining, from behind all of it
        y = -11 + c.bob + j - round(j * .16 * c.run)
        if c.side: b = -1; a = round(-4 - j * (.12, .38, .75)[pace] - (math.sin(c.t - j * .5) * .6 if pace else 0))
        else: a, b = round(-4.6 - j * .24 + lag * j / 9), round(5.6 + j * .24 + lag * j / 9)
        for x in range(a, b + 1): B[x, y] = edge if j == n_rows - 1 else lin if c.view == 'down' else lit if x == a or (x == a + 1 and c.up and c.lv < 3) else low if x >= b - (2 if c.up else 0) or (c.up and x == 1 and j > 5) else mid
    B = {k: v for k, v in B.items() if k[1] < -1}
    if not c.up: lay(body, B)
    for n, L in legs(c, ('uuw', 'rrw', 'nnk')[c.lv - 1], ('www', 'www', 'kkk')[c.lv - 1]): lay(body, L)
    lay(body, trunk(c, SKIN), None); lay(body, belt(c, -6, ('rrw', 'sso', 'rrw')[c.lv - 1]), None)
    if c.lv == 3 and not c.up: body.update({(x + (c.lean if c.side else 0), -7 + c.bob): v for x, v in (((-1, 'r'), (0, 'r'), (1, 'w')) if c.side else ((-2, 'r'), (-1, 'r'), (0, 's'), (1, 's'), (2, 'r'), (3, 'w')))})
    if c.run: arms(c, body)
    elif c.side: y = -10 + c.bob; lay(body, {(-1, y): 'o', (0, y): 'o', (1, y): 'o', (2, y): 's', (3, y): 'o', (-1, y + 1): 'u', (0, y + 1): 'u', (1, y + 1): 'o', (2, y + 1): 'o', (3, y + 1): 'u'}, 'w')
    elif not c.up: y = -10 + c.bob; band = 'r' if c.lv == 2 else 's' if c.lv == 3 else 'u'; lay(body, {(x, y + j): v for j, r in enumerate(('oooousoo', 'soouoouu')) for x, v in zip(range(-3, 5), r)}, 'w'); body.update({(x, y + 2): v for x, v in zip(range(-3, 5), 'uouwwuou')}); body.update({(-1, y): band, (2, y + 1): band} if c.lv > 1 else {})
    if c.side:                                       # the shoulder and the empty sleeve on our side
        S = {(x + c.lean, -11 + c.bob + j): lit if x < -2 or j == 0 else mid if x < 0 else low for j in range(3) for x in range(-4, 1 + (j < 2))}; k = math.sin(c.t + 2) * (.5, 1.2, 1.6)[pace]
        for j in range((4, 5, 6)[c.lv - 1]): S.update({(round(-3 - j * (0, .3, .85)[pace] + k * j / 5) + i + c.lean, -8 + c.bob + j - round(j * .3 * c.run)): (edge if j == (3, 4, 5)[c.lv - 1] else lit if i == 0 else low if i == 2 else mid) for i in range(3)})
        lay(body, S)
    else:
        if c.up: lay(body, B)
        for m in (-1, 1):
            k = math.sin(c.t + (0 if m < 0 else 1.4)) * (.3, .9, 1.3)[pace]; S = {}; long = (6, 7, 8)[c.lv - 1]
            for j in range(long): x0 = .5 + m * (4.6 + min(j, 2) * .55) + (k * j / long if j > 2 else 0); S.update({(round(x0 - 1) + i, -11 + c.bob + j): (edge if j == long - 1 else (lit, mid, low)[i] if m < 0 else (mid, mid, low)[i]) for i in range(3)})
            lay(body, S)
        if c.lv > 1 and not c.up: body.update({(x, y + c.bob): edge for x, y in ((-3, -11), (-3, -10), (4, -11), (4, -10))})
def old_iron(c, body):                               # plates of the old world bound on with rope: one shoulder, then both and the shins, then brass in tiers
    metal = ('Wybn', 'Wybn', 'ybnk')[c.lv - 1]; under = ('w', 'w', 'n')[c.lv - 1]
    for n, L in legs(c, ('wwk', 'wwk', 'nnk')[c.lv - 1], 'kkk', shin=lambda k, v, foot: (metal[1 if (k[0] % 3 == 0) else 2] if k[1] < foot else metal[3]) if c.lv > 1 and k[1] >= foot - 1 else v): lay(body, L)
    R = dict(down=('....uwwwwwww....', '....uwwwwwww....', '....wwuwwwww....', '....wwwwwkww....', '....wwwwwkww....', '....wwwwkwww....'), right=('....uwwww.......', '....uwwwww......', '....wwwwww......', '....wwwww.......', '....wwwwk.......', '....wwwkk.......'), up=('....uuwwwwww....',) + ('....uwwwwwww....',) * 5)
    lay(body, trunk(c, R, dict(w=under, u='u' if c.lv < 3 else 'b')), None); T = trunk(c, R)
    for k in T:                                      # the rope across him, at 3 a breastplate
        if (k[0] - c.sway + (k[1] - c.bob)) % 9 == (1 if c.lv == 1 else 2): body[k] = 's' if c.lv < 3 else 'r'
    if c.lv == 3: P = {k: metal[min(3, max(0, k[0] - c.sway + 3) * 4 // 8)] for k in T if k[1] < -7 + c.bob}; body.update(P); body.update({k: 's' for k in P if k[1] == -8 + c.bob})
    lay(body, belt(c, -7, ('ss', 'sso', 'rrw')[c.lv - 1]), None)
    if c.lv > 1:                                     # leather strips, each ends in a weight, they swing
        n_rows = (3, 4)[c.lv - 2]; sw = math.sin(c.t + .7) * (1.6 if c.run else 1) if c.go else 0
        K = {(x + c.sway + round(sw * j / 4) - (round(j * .4) if c.side and c.run else 0), -6 + c.bob + j): (metal[1] if j == n_rows - 1 else 'r' if c.lv == 3 else 'u') for j in range(n_rows) for x in (range(-3, 3) if c.side else range(-3, 5)) if (x + 3) % (2 if c.side else 3) != 1}; lay(body, K, None)
    def plate(x, y, n, tiers): return {(x + i, y + j + 2 * t_): 's' if c.lv == 3 and j == 1 and t_ == tiers - 1 else metal[min(3, (i * 3 // n) + (j > 0) + (t_ > 0 and c.lv < 3))] for t_ in range(tiers) for j in range(2) for i in range(-(t_ > 0), n + (t_ > 0)) if not (t_ == 0 and j == 0 and i in (0, n - 1))}
    arms(c, body, tone=('uw', 'uw') if c.lv < 3 else ('bn', 'bn'), band=(None, metal[1] + metal[2], metal[1] + metal[2])[c.lv - 1]); n = (4, 4, 4)[c.lv - 1]; tiers = (1, 1, 3)[c.lv - 1]; y = -12 + c.bob
    if c.side: lay(body, plate(-3 + c.lean, y + 1, 5, tiers + (c.lv == 2)))
    else:
        left = {**plate(-6 + c.sway, y, n, tiers + (c.lv == 2))}; right = {(1 - x + 2 * c.sway, yy): v for (x, yy), v in left.items()}; right = {k: metal[min(3, metal.index(v) + 1)] if v in metal else 'o' for k, v in right.items()}
        if c.lv > 1: lay(body, left); lay(body, right)
        else: lay(body, left if not c.up else right)
FITS = dict(a=wide_trousers, b=one_sleeve, c=blanket, d=mane, e=shoulder_coat, f=old_iron)
CAP1 = (*CAP[:5], '..WWyyyyyyyyyy..', *CAP[6:]); GREEN = dict(o='l', r='g', w='n'); ENDS = (dict(r='y', w='y'), dict(r='g', w='n'), {})   # the cloth on his head: a thin light blue one, green, red (the user 12-27)
def head(c, body):                                   # hat a and the head of the first page, as picked: no lift, no neck
    y0 = -16 + c.bob; hat = (CAP1, CLOTH, POINT)[c.lv - 1]; hx = c.sway + c.lean; F = rows(FACE[c.view], y0); H = rows(hat, y0 - len(hat), GREEN if c.lv == 2 else None); cx = -1 if c.side else 0; K = {**{(x + hx, y): v for (x, y), v in F.items()}, **{(x + hx + cx, y): v for (x, y), v in H.items()}}; E = {}
    kx, ky = (hx - 6, y0 - 2) if c.side else (hx + 5, y0 - 2) if c.view == 'down' else (hx + 1, y0 - 1); pace = (0, .55, .95)[c.go + c.run]; n = (5, 5, 10)[c.lv - 1]; wide = 1 if c.lv == 1 else 2
    for j in range(max(1, c.lv - 1)):
        if c.side: E.update(tail((kx, ky + j), n - 2 * j, .45 + pace * .55 if c.go else .35 + .25 * j, pace, c.t + j, wide))
        elif c.view == 'down': E.update(tail((kx, ky + j), n - 1 - 3 * j, -(.62 - .5 * j if c.lv == 3 else .35), .1 + pace * .3, c.t + j * 1.5, wide, flat=True))
        else: E.update(tail((kx - 1 - (1 if j == 0 else -1) * (c.lv > 2), ky), n - 2 - j if c.lv == 3 else n, (.3 if j == 0 else -.3) * (c.lv > 2) + math.sin(c.t) * .08, 0, c.t + j, (1, 3, 2)[c.lv - 1], flat=True))
    E = {k: ENDS[c.lv - 1].get(v, v) for k, v in E.items()}
    if not c.up: [body.setdefault(k, v) for k, v in {**{k: 'k' for k in ink(E)}, **E}.items()]
    body.update({k: 'k' for k in ink(K) if k not in K and (k not in body or k[1] <= y0 + 3)}); body.update(K)
    if c.up and E: lay(body, E)
@functools.lru_cache(maxsize=None)
def figure(st, level, view, move='idle', phase=0):
    go = move != 'idle'; run = move == 'run'; ph = phase % 6 if go else 0; bob = (0, 1, -1, 0, 1, -1)[ph] if run else (0, 1, 0, 0, 1, 0)[ph] if go else int(phase % 8 in (3, 4, 5, 6)); side = view == 'right'
    c = NS(lv=level, view=view, side=side, up=view == 'up', go=go, run=run, ph=ph, t=(phase / 6 if go else phase / 8) * math.tau, bob=bob, hip=-6 + bob, sway=0, lean=(2 if run else 0) if side else 0); body = {}
    FITS[st](c, body); head(c, body)
    for y in range(-7, 0):
        for x in range(-8, 9):
            if (x, y) not in body and sum(k in body for k in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1))) >= 3: body[x, y] = 'k'
    return body
if __name__ == '__main__':
    from PIL import Image; import man as kit; inv = {c: r[:3] for r, c in kit.stage.BACK.items()}; W, H, K = 38, 38, 4; sets = sys.argv[1] if len(sys.argv) > 1 else 'abcdef'; cols = [(v, m, p) for v in ('down', 'right', 'up') for m, p in (('idle', 0), ('walk', 0), ('walk', 2), ('run', 3))]
    o = Image.new('RGB', (len(cols) * W, 3 * len(sets) * H), (136, 196, 77))
    for r, (st, l) in enumerate((s, l) for s in sets for l in (1, 2, 3)):
        for i, (v, m, p) in enumerate(cols):
            for (x, y), q in figure(st, l, v, m, p).items():
                X, Y = i * W + 20 + x, r * H + 34 + y
                if 0 <= X < o.width and 0 <= Y < o.height: o.putpixel((X, Y), inv[q])
    o.resize((o.width * K, o.height * K), 0).save(f'{kit.ROOT}/agent/scratch/fighter/fits.png')
