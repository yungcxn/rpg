# himself_parts.py: the three ways back from the dragon to the man (himself.py: the ways in, himself_change.py: the part that leads)
from himself_fx import *
from himself_fx import put as put_
def back_a(L):
    """the fire goes out, he is a crust, it falls off the man"""
    c = Stage(); X, Y = 100, 86; me = Him(c, X, Y, L); man = Man(c, X, Y, 'right'); man.hidden = True; cut = [-60.]; n = [-60.]
    def out_(px, m):
        o = {}
        for (x, y), v in px.items(): e = cut[0] + 5 * red.grain(y / 3, x / 5, 3) - x; o[x, y] = v if e < 0 else 'o' if e < 1.5 and v != 'k' else {'k': 'k', 'w': 'k', 'r': 'w', 'u': 'w', 's': 'u', 'o': 'k', 'W': 'k'}.get(v, v)
        if n[0] > -50:                              # it cracks along his own lines, between blade and blade, down his legs
            for (x, y), v in px.items():
                e = n[0] + 9 * (red.grain(x / 4, y / 4, 9) - .5) - x; at = lambda a, b: px.get((x + a, y + b), 'k') != 'k'
                if v == 'k' and e > 0 and (at(0, -1) and at(0, 1) or at(-1, 0) and at(1, 0) or at(-1, -1) and at(1, 1)) and red.grain(x / 5, y / 5, 2) > .36: o[x, y] = 'W' if e < 5 else 's' if red.grain(x / 3, y / 3, 6) > .45 else 'o'; red.grain(x / 3, y / 3, 4) > .6 and o.__setitem__((x + 1, y), 'o')
        return o
    me.post.append(out_)
    def g():
        strip.say('the dragon'); yield from me.stand(12); strip.say('the fire goes out of him, from the tail on'); me.calm = False; i = 0
        for _ in me.play(Key(dict(head=(1, 5), chest=(0, 2), hip=(0, 1), wing=-.1), 15, how='both')): i += 1; cut[0] = lerp(-34, 34, i / 14); i % 3 == 0 and c.rise_('uuww', X + cut[0], Y, 18, 2, 4, .7, 26, glow=False); yield
        strip.say('only a crust is left. it cracks'); yield from wait(4)
        for i in range(14): n[0] = lerp(-30, 34, (i + 1) / 13); me.tremble = i % 5 < 2; i in (3, 8, 12) and (setattr(c, 'jolt', 2), c.burst('ember', X + n[0] * .7, Y + 1, 14, 3, 1.4, lift=1, life=9)); yield
        me.tremble = 0; strip.say('it falls off the man'); me.hidden = True; crumbles(c, me.cell(), X, Y); c.jolt = 5; puffed(c, X - 12, Y + 2, 9, -1, 1, 20); puffed(c, X + 12, Y + 2, 9, 1, 1, 20); man.hidden = False; man.live = False; man.act = 'hurt'; yield from wait(7); man.shake = 1; puffed(c, X, Y - 1, 5, -1, 1, 12); yield from wait(4); man.shake = 0; man.live = True; man.act = 'idle'; yield from wait(32)
    return reel(c, g())
def back_b(L):
    """the wings hang, close over his back and are cloth"""
    c = Stage(); X, Y = 100, 84; me = Him(c, X, Y, L, 'up'); man = Man(c, X, Y, 'up'); man.hidden = True; M = dict(on=0, w=19., h=29., open=0., shut=0., cloth=0.); FROM = []; me.shapes.append(lambda o, m, me: M['on'] and o.update(wrist=(7, -18), tips=[(8, -14), (7, -12), (6, -11)]))
    FOLD = ((-1, (1.25, .8, 1.35, .7, 1.1), (2, -1, 1, -2, 0)), (1, (.85, 1.3, .75, 1.2, .9), (-1, 1, -2, 1, 0)))
    def mantle(sc, t):
        if not M['on']: return
        px = {}; w, h, k = M['w'], M['h'], M['shut']; old = red.K[:]; red.K[:] = 1, 1, 1
        for s, wide, low in FOLD:
            for j in range(5):                      # his own blades: they open from where they hung, then swing in, the outer ones first; shut they lie over one another, no two alike
                v = 1 - j / 4; a = (s * w * .3 * v, -h + 2 * v); wind = 1.2 * math.sin(j * 2 + t * .4) * (1 - k); b = (s * w * (1.12 + .1 * j - .05 * low[j]), -h * .6 * v - 2 + low[j] + wind); b = (lerp(b[0], s * w * (.05 + .9 * v) + low[j], k), lerp(b[1], -1 + low[j] * .8 - 2 * v, k))
                if FROM: q = M['open']; a0, b0 = FROM[j]; a, b = (lerp(s * a0[0], a[0], q), lerp(a0[1], a[1], q)), (lerp(s * b0[0], b[0], q), lerp(b0[1], b[1], q))
                red.lay(px, red.leaf(a, b, lerp(lerp(5, 6.4, M['open']), max(4., w * .52), k) * wide[j], s * -2 * (1 - k) + low[j] * .5, 'rwk', (-.3 if s < 0 else -.02, -1.05)), ink='k')
        red.K[:] = old; px = {q: v for q, v in px.items() if q[1] <= 1 - 4.5 * k * red.grain(q[0] / 2.2, 1, 7)}; put_(c, sc, px, X, Y, z=3)
    c.each.append(mantle)
    def to(n, how='both', **k):
        a = {i: M[i] for i in k}
        for i in range(n): q = EASE[how]((i + 1) / n); M.update({j: lerp(a[j], v, q) for j, v in k.items()}); yield
    def g():
        strip.say('the dragon, from behind'); yield from me.stand(12); strip.say('his wings hang'); yield from me.play(Key(dict(hang=.8, head=(0, 4), chest=(0, 3), tail=-.3), 8, how='both')); T = [me.spot(n) for n in ('wing1', 'wing2', 'wing3')]; A = me.spot('wrist'); FROM[:] = [((abs(A[0]) * z, A[1] + 3 * (1 - z)), (abs(p[0]), p[1])) for z, p in zip((1, .95, .8, .6, .4), (T[0], F.mix(T[0], T[1], .5), T[1], F.mix(T[1], T[2], .5), T[2]))]; yield from wait(2)
        M['on'] = 1; strip.say('they open and close over his back'); yield from to(5, 'both', open=1.); 
        for _ in zip(to(7, 'into', shut=1.), me.play(Key(dict(hang=.8, head=(0, 11), chest=(0, 6), tail=-.6), 7, how='both'))): yield
        c.jolt = 3; puffed(c, X - 14, Y + 2, 8, -1, 1, 18); puffed(c, X + 14, Y + 2, 8, 1, 1, 18); yield from wait(3)
        strip.say('and are cloth'); me.hidden = True; puffed(c, X + 4, Y + 5, 6, 1, 1, 15); man.live = False; man.act = 'idle'; yield from to(5, 'into', w=11., h=23., cloth=1.); man.hidden = False; man.z = 2; yield from to(5, 'out', w=6.5, h=14.); M['on'] = 0; man.lift = 0; man.live = True; puffed(c, X - 2, Y + 3, 5, -1, 1, 14); puffed(c, X + 2, Y + 3, 5, 1, 1, 14); yield from wait(24)
    return reel(c, g())
def back_c(L):
    """he breathes himself out"""
    c = Stage(); X, Y = 74, 88; me = Him(c, X, Y, L); man = Man(c, X + 58, Y - 2, 'right'); man.hidden = True; line = [-60.]; S = []; r = random.Random(4)
    def gone_(px, m):
        if line[0] < -50: return px
        o = {}
        for (x, y), v in px.items():
            e = x + 9 * (red.grain(x / 5, y / 4, 6) - .5) - line[0]
            if e > 0: o[x, y] = v if e > 4 else 'u' if e < 1.3 else 'w' if v != 'k' else 'k'
        return o
    me.post.append(gone_)
    def breath(sc, t):                              # each breath of it leaves his teeth low and dark, swells, rises and tears; the last one hides the man
        B = []
        for t0, x0, h0, far, up, w in S:
            a = t - t0; q = 1 - (1 - min(1, a / 17)) ** 2; g_ = max(0, a - 24) / 17
            if 0 <= a and g_ < 1: B.append(blob(x0 + far * q + .3 * max(0, a - 17), Y + 2 + 3 * math.sin(t0 * 2.1), lerp(h0, up, min(1, a / 9)) + 2 * g_, (3 + w * q) * (1 + .3 * g_), (2.4 + w * .62 * q) * (1 - .4 * g_), 1.05 - 1.05 * g_, .8 - .5 * g_))
        B and laid(sc, dust_air.mass(B, t, 1)[0], Y + 3, 4)
    c.each.append(breath)
    def g():
        strip.say('the dragon'); yield from me.stand(12); strip.say('he draws breath'); yield from me.play(Key(dict(chest=(-2, -2), head=(-4, -5), wing=.35, mane=.3, hot=2), 8, how='both')); strip.say('and breathes himself out'); c.jolt = 2; i = 0
        for _ in me.play(Key(dict(chest=(2, 2), head=(5, 3), grin=1, wing=-.3, hot=2), 3, how='out'), Key(dict(chest=(2, 2.5), head=(5, 4), grin=1, wing=-.4, hot=2), 19, how='line')):
            i += 1; line[0] = lerp(-34, 38, F.ease(i, 3, 22)); me.shadow_ = line[0] < 4; J = me.spot('jaws')
            if i > 1: S.append((c.t, X + J[0], -J[1], r.uniform(16, 50) if i % 3 else 46, r.uniform(5, 19), r.uniform(7, 11)))
            i > 3 and c.bit(X + line[0], Y + 1, random.uniform(6, 26), 2.4, 0, .4, .06, 16, 'uuw', shape='flake', rest=2, glow=False); yield
        me.hidden = True; strip.say('only his breath is left'); man.hidden = False; man.live = False; man.act = 'walk'
        for i in range(26): i == 13 and strip.say('the man walks out of it'); man.x += 1.1; man.i = i // 3; yield
        man.act = 'idle'; man.live = True; yield from wait(26)
    return reel(c, g())
BACKS = dict(back_a=back_a, back_b=back_b, back_c=back_c)
