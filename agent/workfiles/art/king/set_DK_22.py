# set_DK_22.py: nobody gets behind him: the hair at the back of his head parts, and his own face is in it
from parts3_DK_22 import *
NAME = 'nobody gets behind him'
LINE = 'Go round him and you look into his face again: it is in his hair, and it never lets you out of its sight.'
LEVELS = ('In the parted hair at the back of his head sleeps a second face. From the front you see only its breath.',
          'It is awake: its eyes follow you out of the hair, and from the front one of them looks past his ear.',
          'Now he sleeps, even when he walks. The other one has tied the hair back, leads him, and smiles wider than its face.')
def dress(fr, level, t):
    lv, d = level, side(fr); rt = fr.dir != 'left'; F = lambda px: flip(px, rt); b = fr.bob
    lg = legs(fr, 'n', 'k', 'b', 'n')
    sink = 1 if fr.act == 'idle' and 4 <= t <= 14 else 0; S = lambda px: move(px, 0, sink)      # his head goes down with the breath
    if d == 'up': body = stack(lg, cape(fr, t, lv, d), clasps(fr, t, lv), S(backhead(fr, t, lv)))
    elif d == 'down':
        arms = [arm(fr, k, 'nk'[k > 0], 'k', 'ou', y=-7 + b, n=3) for k in (-1, 1)]
        body = stack(cape(fr, t, lv, d), S(behind(fr, t, lv)), S(peek(fr, t, lv)), lg, coat(fr, d), *arms, capelet(fr, lv, d)); body.update(S(fronthead(fr, t, lv)))
    else: body = stack(F(cape(fr, t, lv, d)), lg, F(coat(fr, d)), F(arm(fr, 1, 'b', 'n', 'ou', y=-6 + b, n=4)), F(capelet(fr, lv, d))); body.update(F(S(twohead(fr, t, lv))))
    body.update(crown(CROWN[lv], fr, t, x0=-8 if lv == 3 else -7, over='yb', at0=12, lift=sink))
    return done(body, fr, glow=F(breath(fr, t, lv, d)), ground=lawn(17, 5, t, (0, 3), 4, 12) if lv == 3 else {})
