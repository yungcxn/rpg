# beast_fights.py: the beast at work: big (2) the stick winds it round a big one, twice; fight (3) from both sides, every press once; rule (1 or 2) the same blow with nobody there, one beside it, and turned by the stick
from beast_play import *
def comes(c, f, x0, x, y, v): f.hidden = False; f.x = x0; f.y = y; f.vx = f.vy = 0; f.stunned = 0; f.dir = 'right' if x0 < x else 'left'; walks_(f, x, y, v)
def strikes(c, me, f, way):                         # he gets to him: weight back, a shove of his own, he takes it
    d = 1 if me.x > f.x else -1; f.way = None
    for s in (-1, -1.5, -1, 0, 5, 7): f.x += s * d; yield
    me.struck(way); c.thud(me.x, me.y, .4)
    for s in (0, 0, -3, -3, -2, -1): f.x += s * d; yield
def runs(me, x): strip.stick(1 if x > me.x else -1); yield from me.go(x - me.x, run=True); strip.stick()
def turned_(me, dir): strip.stick(1 if dir == 'right' else -1); home(me.w); yield from me.turn(dir); strip.stick()
ROUND = [(0, 1, 1), (10, 1, 0), (15, 0, -1), (19, -1, 0), (31, -1, 1)]        # the stick, for a loop of 46 frames round what stands 55 px ahead: under it, up behind it, back into it
def big(kind):
    def fn(L):
        """it walks through one bite and strikes him. held and steered: along its near side, up behind it, into its back, drawn tight; it turns to look for it: once more, the other way round"""
        c = Ground(); x0 = 50; me = Host(c, x0, 81, L, kind); w = me.w; D = lit_foe(Foe(c, 116, 81, big=True, hp=99), w, 60); come = enter(c, D, n=26); next(come)
        def g():
            c.go(come); yield from me.stand(17); strip.say('a big one walks through a bite'); walks_(D, 78, 81, 1.5); yield from one(me, w, [D]); D.vx *= .4; D.stunned = 9; calm(me, w, 8); walks_(D, me.x + 30, 81, 2.2)
            for _ in range(36):
                yield
                if D.x < me.x + 34: break
            yield from strikes(c, me, D, -1); walks_(D, 101, 81, 1.9); strip.stick(-1); yield from me.go(46 - me.x, turn=False); strip.stick(); yield from me.settle(4); yield from wait(4); D.way = None; D.dir = 'left'
            strip.say('held and steered: along him, up behind him'); yield from hold(me, w, [D], ROUND, n=46, stay=5, says='let go: tight, and home'); D.dir = 'right'; yield from me.settle(5); yield from back(me, 46)
            strip.say('the other way round, into his back again'); yield from hold(me, w, [D], [(a, x, -y) for a, x, y in ROUND], n=46, fells=True, stay=5, says='that was too much'); yield from last(c, me, x0, 18)
        return cut_(c, g, 280)
    return fn
def back(me, x):
    if abs(me.x - x) > 1: strip.stick(1 if x > me.x else -1); yield from me.go(x - me.x, turn=False); strip.stick()
def cut_(c, g, n):
    end = []
    def whole(): yield from g(); end.append(len(c.sc.frames) + 1)
    c.run(whole(), n=n); c.sc._close(); return c.sc.frames[:end[0] if end else n]
def fight(kind):
    def fn(L):
        """from both sides. two, three taps to the right and the heavy out of them; one gets to him from behind; the stick turns him, held and steered; back round, three coils, the great head"""
        c = Ground(); x0 = 60; me = Host(c, x0, 84, L, kind); w = me.w; K = lambda **k: lit_foe(Foe(c, 230, 84, hp=99, **k), w, 60); A, B, C, E, G, H, I = (K() for _ in range(7)); D = K(big=True); M = K(big=True); dark = Dusk(c); [setattr(f, 'hidden', True) for f in (C, E, G, H, I, M)]
        A.x, A.y, B.x, B.y, D.x, D.y = 104, 90, 128, 78, 158, 85; come = enter(c, A, B, D, n=24); next(come)
        def g():
            c.go(come); strip.say('they come from both sides'); yield from me.stand(19); yield from one(me, w, [A, B, D]); yield from two(me, w, [A, B, D]); A.wreck(2., 8); strip.say('light, light, and it goes on into the heavy'); w.y0 = None; comes(c, C, -14, 55, 86, 2.5)
            B.stunned = 40; yield from flight(me, w, [B, D]); [f.wreck(2.1, 9) for f in (B,) if not f.hidden]; strip.say('one gets to him from behind'); c.go(me.settle(8)); D.hidden or walks_(D, 214, 60, 1.6); c.go(born(me, w)); yield from strikes(c, me, C, 1); comes(c, E, -14, 34, 78, 2.); strip.stick(1); C.way = None; C.stunned = 0; walks_(C, 50, 86, .6); yield from me.go(98 - me.x, run=True); strip.stick()
            strip.say('the stick turns him. held, and steered'); yield from turned_(me, 'left'); yield from ready(w)
            yield from hold(me, w, [C, E], [(0, -1, 0), (9, 0, -1), (18, 1, 0)], n=32, says='let go: it draws tight, then runs home'); yield from me.settle(3); c.go(runs(me, 59)); comes(c, G, 214, 126, 80, 2.3); comes(c, M, 226, 143, 88, 2.3); comes(c, H, 232, 132, 97, 2.3); comes(c, I, 236, 190, 84, 1.6); yield from wait(8)
            yield from turned_(me, 'right'); strip.press('heavy', L); strip.say('three coils, a stage each'); c.go(dark.to(1, 16)); c.go(me.play(Key(dict(hip=(-4, 3), chest=(-6, 5), head=(-6, 7), wing=.4, tail=.7, mane=.6, hot=2), 14 * L + 10, -2, 'both')))
            yield from coils(me, w, dark); strip.say('let go: he low, it from above'); yield from falls(me, w, [G, M, H, I], dark); yield from wait(3); c.go(dark.to(0, 18)); c.go(me.settle(8)); c.go(born(me, w)); yield from wait(max(0, w.gone - c.t)); yield from last(c, me, x0, 13)
        return cut_(c, g, 300)
    return fn
def rule(kind):
    def fn(L):
        """the same bite three times: nobody there; one stands beside it, on the other side of him; the stick turns him, and now it stands in it"""
        c = Ground(); x0 = 92; me = Host(c, x0, 84, L, kind); w = me.w; A = lit_foe(Foe(c, 45, 88, hp=99, dir='right'), w); come = enter(c, A, n=30); next(come)
        def g():
            c.go(come); yield from me.stand(6); strip.say('nobody there: this is its way'); yield from one(me, w, []); calm(me, w, 9); yield from wait(16)
            strip.say('one behind him: the same way, not touched'); yield from wait(8); yield from one(me, w, [A]); calm(me, w, 9); yield from wait(18); strip.say('the stick turns him'); yield from turned_(me, 'left'); yield from wait(6)
            strip.say('now it stands in it'); yield from one(me, w, [A]); yield from wait(2); A.wreck(2., 8); calm(me, w, 9); yield from wait(9); yield from turned_(me, 'right'); yield from last(c, me, x0, 14)
        return cut_(c, g, 150)
    return fn
