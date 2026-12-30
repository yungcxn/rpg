# set_DK_22.py: nobody gets behind him: the hair at the back of his head parts, and his own face is in it
from parts3_DK_22 import *
NAME = 'nobody gets behind him'
LINE = 'Go round him and you look into his face again: it is in his hair, and it never lets you out of its sight.'
LEVELS = ('In the parted hair at the back of his head sleeps a second face. From the front you see only its breath.',
          'It is awake: its eyes follow you out of the hair, and from the front one of them looks past his ear.',
          'Now he sleeps, even when he walks. The other one has tied the hair back and pushed its whole head out behind him: it leads.')
def lips(fr, t):                                      # a thin shut mouth; once a loop one corner goes up
    w = keyed(t, [(0, 0), (8, 0), (12, 1), (18, 1), (22, 0)]) if fr.act == 'idle' else 1
    return rows(-3, -10, 'uoooou owwwwo' if w < .5 else 'uooook owwwko')
def awake(px, t, w, p):                               # the eyes of the other one: open, or shut for a blink
    return {**px, **({w: 'k', p: 'k'} if SHUT(t) else {w: 'W', p: 'k'})}
def hindhead(fr, t):                                  # from behind at 3: the hair tied back round its face
    b = fr.bob; px = rows(-8, -17, HAIR[3]); s = sw(fr, t, 1.3); g_ = gaze(t)
    e = {(-3, -12): 'W', (-2, -12): 'k', (1, -12): 'k', (2, -12): 'W'}
    if SHUT(t): e = {k: 'k' for k in e}
    elif g_ < 0: e |= {(-3, -12): 'k', (-2, -12): 'W'}
    elif g_ > 0: e |= {(1, -12): 'W', (2, -12): 'k'}
    px |= e | rows(-4, -13, 'wuu..uuw') | lips(fr, t); return {(x + round(s(max(0, (y + 8) / 7))), y + b): c for (x, y), c in px.items()}
def other(fr, t, d):                                  # its whole head in profile, looking to d
    f = kit_frame(fr, d); h = headpx(f); (w, p, _), = spots(d, fr.act, fr.i); h = {q: {'u': 'w', 'w': 'n'}.get(c, c) if f.part[q] == 'hair' else c for q, c in h.items()}; return awake(h, t, w, p)
def janus(fr, t, lv):                                 # looking right: his own profile, and behind it a second one with its nose the other way
    h = headpx(kit_frame(fr, 'right'))
    if lv == 3 or WINK(t):
        (w, p, q), = spots('right', fr.act, fr.i); h[w] = h[p] = 'k'; h[q] = 'u'
    if lv == 3: h = {q: {'o': 'u', 'u': 'w'}.get(c, c) if fr.part.get(q) == 'face' or c == 'o' else c for q, c in h.items()}
    o = {**rim(move(other(fr, t, 'left'), -4 - 2 * (lv == 3), 0)), **h}; b = fr.bob
    return o if lv < 3 else {**o, **rows(-4, -14 + b, 'w w w')}
def beside(fr, t):                                    # from the front at 3: it has come out from behind him and looks away over his shoulder
    out = 0 if fr.act == 'walk' else round(keyed(t, [(0, 0), (12, 0), (14, -3), (18, -3), (21, 0)])); b = late(fr, t) - fr.bob
    return rim(move(other(fr, t, 'right'), 7 + out, b))
def dress(fr, level, t):
    lv, d = level, side(fr); rt = fr.dir != 'left'; F = lambda px: flip(px, rt); b = fr.bob
    lg = legs(fr, 'n', 'k', 'b', 'n')
    sink = 1 if fr.act == 'idle' and 4 <= t <= 14 else 0; S = lambda px: move(px, 0, sink)      # his head goes down with the breath
    if d == 'up': body = stack(lg, cape(fr, t, lv, d), clasps(fr, t, lv), S(backhead(fr, t, lv) if lv < 3 else hindhead(fr, t)))
    elif d == 'down':
        arms = [arm(fr, k, 'nk'[k > 0], 'k', 'ou', y=-7 + b, n=3) for k in (-1, 1)]
        body = stack(cape(fr, t, lv, d), S(behind(fr, t, lv)), S(peek(fr, t, lv) if lv < 3 else beside(fr, t)), lg, coat(fr, d), *arms, capelet(fr, lv, d)); body.update(S(fronthead(fr, t, lv)))
    else: body = stack(F(cape(fr, t, lv, d)), lg, F(coat(fr, d)), F(arm(fr, 1, 'b', 'n', 'ou', y=-6 + b, n=4)), F(capelet(fr, lv, d))); body.update(F(S(twohead(fr, t, lv) if lv < 2 else janus(fr, t, lv))))
    body.update(crown(CROWN[lv], fr, t, x0=-8 if lv == 3 else -7, over='yb', at0=12, lift=sink, dx=0 if d != 'right' or lv < 2 else (-1 if rt else 1) * (lv - 1) * 1))
    return done(body, fr, glow=F(breath(fr, t, lv, d)), ground=lawn(17, 5, t, (0, 3), 4, 12) if lv == 3 else {})
