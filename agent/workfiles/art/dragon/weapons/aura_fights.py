"""aura_fights: chapter 1, the big foe (level 2) and the whole set in one fight (level 3), a b c"""
from aura_play import *
import aura_play as play_
def hurt_(D, z, hp): z.hp = hp
def big(kind):
    def go(L):
        x0, z0 = dict(a=(104, (62, 122, 1)), b=(84, (138, 122, 1)), c=(78, (128, 122, 1)))[kind]; c, me, air, F, D = lay(L, kind, x0, 122, (z0,)); z = F[0]; z.hp = 99; come(c, z, n=30)
        def a_():
            strip.say('a big one behind him: he walks on'); yield from me.stand(18); z.speed = 1.5; z.way = lambda: (me.x - 34, 122); strip.stick(1); yield from me.go(30); strip.stick(); strip.say('it treads his prints: a coat, and a coat, and a coat'); yield from me.turn('left', 1); yield from me.stand(12)
            D.n[id(z)] = 3; strip.say('one bite: three bangs, one over the other'); yield from lit(me, D, 'a'); yield from wait(8); z.way = lambda: (me.x - 36, 122); z.speed = 1.6; strip.say('it stands, and strikes'); yield from me.stand(18); yield from smack(z, me, 1.3); me.struck(1, 1.2); z.held_ = False; z.way = lambda: (me.x - 46, 122)
            strip.say('clay in its face'); yield from fling(me, D, 0); yield from fling(me, D, 1); z.hp = 3; strip.say('held: all of it before his jaws, lit'); yield from out(me, air, 2, 12)
        def b_():
            strip.say('it wades into the tide'); yield from me.stand(20); to(me, z, 46, 122, 1.2); yield from me.stand(8); yield from roll(me, D, 0); strip.say('it winds up, and strikes'); yield from me.stand(2); c.go(strikes(z, me)); up, back = Key(dict(chest=(-2, -4), head=(-4, -7), wing=.5), 9, how='both'), dict(chest=(-6, -4), head=(-12, -9), hip=(-2, 0), wing=.8); yield from me.play(up); yield from wait(4); yield from me.play(Key(back, 2, how='line')); yield from wait(7); strip.say('he shakes: the tide pulls at its legs'); to(me, z, 44, 122, 1.2); yield from third(me, D, 'b')
            strip.say('held: the tide is drawn in under him'); yield from shut(me, 'b', 2, 13); strip.say('let go: the surf shoves it off, bang on bang'); c.go(after(11, skid_far(c, z, me.f, 24))); yield from surfs(me, D, 2)
            strip.say('back it comes, into the tide again'); yield from me.stand(5); z.stunned = 0; z.held_ = False; to(me, z, 36, 122, 3.4); yield from me.stand(25); D.n[id(z)] = 3; z.hp = 6; strip.say('and the tide burns'); yield from lit(me, D, 'b')
        def c_():
            strip.say('a cloud, and it walks into it'); yield from me.stand(8); yield from let_go(me, D, 0); to(me, z, 43, 122, 1.5); yield from me.stand(10); strip.say('it lifts its fist: the ground under it lets go'); c.go(tries(z, me)); yield from wait(4); yield from third(me, D, 'c')
            strip.say('round behind it, where it does not look'); z.way = lambda: (104, 122); strip.stick(1, -1); yield from me.go(34, -21, run=True); strip.stick(1, 1); yield from me.go(38, 20, run=True); strip.stick(); yield from me.turn('left', 1)
            z.dir = 'right'; yield from let_go(me, D, 0); D.n[id(z)] = 3; z.hp = 8; strip.say('held: the turf under it is torn out'); H = heave(me, D, [[z.x, z.y, 15, z]]); yield from shut(me, 'c', 2, 13); strip.say('let go: down on it, burning, and three coats go up'); yield from falls(me, D, 78, 8, H)
        def g(): yield from dict(a=a_, b=b_, c=c_)[kind](); yield from back(me, x0, 122)
        return film(c, g(), rest=dict(a=4, b=13, c=6)[kind])
    return looped(go)
def tries(z, me):                                   # it winds up over him, comes down, and there is no ground: it stumbles past
    w = 1 if me.x > z.x else -1; z.held_ = True
    for i in range(12): z.x -= w * .5; z.lean = -w * min(.3, i * .05); yield
    for i in range(3): z.x += w * 2; z.lean = w * .25; yield
    z.lean = 0; z.stunned = 30; z.held_ = False
def skid_far(c, z, way, far, n=14):                 # shoved, never lifted: its feet tear the turf
    c.go(skid(c, z))
    for i in range(n): z.x += way * far * 2 * (1 - (i + .5) / n) / n; z.stunned = max(z.stunned, 6); yield
def fight(kind):
    def go(L):
        x0, S = dict(a=(46, ((102, 116), (118, 126), (138, 119), (300, 122), (300, 122, 1))), b=(100, ((140, 118), (58, 125), (160, 126), (300, 121), (300, 124, 1))), c=(84, ((138, 121), (164, 116), (48, 124), (300, 122), (300, 122, 1))))[kind]
        c, me, air, F, D = lay(L, kind, x0, 122, S); a, b, d, e, z = F; e.hidden = z.hidden = True; z.hp = 7; come(c, a, b, d, n=28) if kind == 'a' else later(c, 20, a, b, d)
        def a_():
            strip.say('he goes right through them'); yield from me.stand(8); strip.stick(1, 1); yield from me.go(26, 10, run=True); strip.stick(1); yield from me.go(58, run=True); strip.say('they run after him, over his prints'); [to(me, f, dx, y, 2.2) for f, dx, y in ((d, -36, 128), (b, -65, 134), (a, -94, 126))]; strip.stick(1, -1); yield from me.go(14, -8); strip.stick(); yield from me.turn('left', 1)
            strip.say('a paw of clay'); yield from fling(me, D, 0); strip.say('one bite: his whole way burns'); D.n.update({id(f): 3 for f in (a, b, d)}); yield from lit(me, D, 'a'); bring(c, e, 92, 120, 20, -1); bring(c, z, 60, 124, 34, -1); strip.say('he misses: a bare spark'); yield from teeth(me, air, back=3); c.go(smack(e, me)); yield from wait(5); me.struck(1)
            strip.say('back through them, and he stamps'); strip.stick(-1); yield from me.go(-92, -2, run=True); strip.stick(); yield from me.turn('right', 1); to(me, z, 66, 119, 1.8); to(me, e, 46, 113, 1.4); yield from third(me, D, 'a'); yield from fling(me, D, 0); [D.give(f, 3) for f in (e, z) if not f.hidden]
            strip.say('held: the field before his jaws'); yield from out(me, air, 3, 11)
        def b_():
            strip.say('they come from both sides'); yield from me.stand(12); yield from roll(me, D, 0); yield from roll(me, D, 1); strip.say('he shakes: all wear two coats, or three'); yield from third(me, D, 'b'); strip.say('one bite'); yield from lit(me, D, 'b'); off_(a, b, d, by=170, speed=2.4)
            bring(c, e, 128, 119, 24); bring(c, z, 160, 126, 34); strip.say('one gets through'); yield from me.stand(22); yield from smack(e, me); me.struck(-1); e.held_ = False; strip.say('down and round: the tide goes with him'); strip.stick(0, 1); yield from me.go(0, 8, run=True); strip.stick(-1); yield from me.go(-34, run=True); strip.stick(0, -1); yield from me.go(0, -8); strip.stick(); yield from me.turn('right', 1); to(me, e, 52, 118, 2); to(me, z, 84, 125, 2)
            yield from roll(me, D, 0); D.give(z); strip.say('held: the tide is drawn in under him'); yield from shut(me, 'b', 3, 11); strip.say('let go: the surf breaks to both sides'); yield from surfs(me, D, 3, True)
        def c_():
            strip.say('the ground goes from under them'); yield from me.stand(6); yield from let_go(me, D, 0); yield from let_go(me, D, 1); strip.say('a bite: the pillars go up'); D.n.update({id(f): 3 for f in (a, b, d)}); yield from bite(me, air, D, 'c'); yield from wait(2)
            bring(c, z, 52, 124, 26, -1); bring(c, e, 20, 118, 30, -1); strip.say('two more behind him: he runs, and all drops'); yield from me.stand(4); strip.stick(1); yield from me.go(62, run=True); strip.stick(); yield from me.turn('left', 1); strip.say('a cloud between them'); to(me, z, -36, 124, 2.4); to(me, e, -74, 118, 2.4); yield from cloud(me, D, 0, lambda *a: None)
            c.go(smack(z, me)); yield from wait(6); me.struck(1); [D.give(f, 3) for f in (e, z)]; yield from me.play(Key(dict(chest=(-3, 2), head=(-4, 1), hip=(-1, 2)), 7, -14, 'out')); z.held_ = False; z.way = (z.x - 10, 124); e.way = (z.x - 44, 119); strip.say('held: the turf itself, over each of them'); H = heave(me, D, [[z.x, z.y, 15, z], [e.x, e.y, 11, e]], first=4, gap=13); yield from shut(me, 'c', 3, 11); strip.say('let go: fire falls, then the turf, then all goes up'); yield from falls(me, D, 96, 12, H, 19)
        def g(): yield from dict(a=a_, b=b_, c=c_)[kind](); yield from back(me, x0, 122)
        return play_.film(c, g(), rest=dict(a=10, b=13, c=9)[kind])
    return looped(go)
