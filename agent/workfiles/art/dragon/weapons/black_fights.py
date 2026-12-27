# black_fights.py: the big one, a fight at 3, the rule alone. the chain goes on over a heavy: one, heavy, two, heavy, three
from black_play import *
LONG.update({('big', 2): 254, ('fight', 3): 264, ('rule', 1): 138})
def big_(L):
    """legs, belly, head: a breath and a heavy each; he comes on in between, the count is how much of him is black"""
    c = Ground(); me = Black_(c, 46, 82, L, 'cd'); d = Dusk(c); W = []; D = Foe(c, 113, 84, big=True, hp=99); F = [D]
    def g():
        c.go(rules(c, F, L, W)); comes(c, F, 26); strip.say('a big one'); yield from me.stand(19); strip.say('a breath: it burns round his legs'); yield from light(me, 1, W, F, True); yield from wait(2)
        yield from heavy(me, W, caption='his legs. he stands', up=15, heap=False); walks(D, 106, 85, .75); yield from me.stand(2); strip.say('again: his belly'); yield from light(me, 2, W, F, True); yield from wait(2)
        D.way = None; yield from heavy(me, W, caption='his belly. he comes on', up=15, heap=False); walks(D, 96, 85, .75); yield from me.stand(2); strip.say('the third: his head burns'); yield from light(me, 3, W, F, True); D.way = None
        strip.say('held: it grows, the day goes'); yield from holds(me, W, d, 1, 20, says=('', 'his head'))
    return film(c, g(), 330, 'big')
def fight_(L):
    """struck from behind; one to the left, two to the right, off on both sides; three with its wall, held, and the row"""
    c = Ground(); me = Black_(c, 52, 84, L, 'cd'); d = Dusk(c); W = []; A = Foe(c, 112, 68, hp=99); B = Foe(c, 120, 98, hp=99); C = Foe(c, 28, 86, dir='right', hp=99); D = Foe(c, 108, 86, big=True, hp=99); E = Foe(c, 130, 72, hp=99); H = Foe(c, 214, 82, hp=99); F = [A, B, C, D, E, H]
    for e in F: e.hidden = True
    def g():
        c.go(rules(c, F, L, W)); comes(c, [A, B], 34); c.go(run_in(c, C, -14, 31, 86, 21)); strip.say('they come from both sides'); yield from me.stand(22); C.vx = 2.4; yield from wait(2); C.vx = -3.4; me.struck(1); yield from wait(3)
        strip.stick(-1); yield from me.turn('left'); strip.stick(); strip.say('one, to his left'); yield from light(me, 1, W, F, True); strip.stick(1); yield from me.turn('right'); strip.stick(); strip.say('two, to his right'); yield from light(me, 2, W, F, True)
        comes(c, [D, E], 34, 16); yield from heavy(me, W, 80, caption='on both sides of him', far=0); strip.say('three. its wall holds the last one off'); c.go(after(8, run_in(c, H, 214, 138, 82, 44))); yield from light(me, 3, W, F, True); yield from me.stand(15)
        strip.say('held: they stand and burn'); yield from holds(me, W, d, 3, 10, says=('', 'and then nobody'))
    return film(c, g(), 350, 'fight')
def run_in(c, e, x0, x, y, n):                      # from past the edge straight to x y in n frames, unless something stops him
    e.x, e.y = x0, y; e.hidden = False; walks(e, x, y, abs(x - x0) / n); yield
def rule_(L):
    """slowly: a breath on one foe, off, then the same key with nobody there"""
    c = Ground(); me = Black_(c, 52, 80, L, 'cd'); W = []; A = Foe(c, 108, 78, hp=99); F = [A]
    def g():
        c.go(rules(c, F, L, W)); comes(c, F, 26); yield from me.stand(16); strip.say('light: black fire on him. it only burns'); yield from light(me, 1, W, F); yield from me.stand(10); strip.say('heavy: it draws together, no sound'); yield from heavy(me, W, caption='and it goes off'); yield from me.stand(6); yield from miss(me)
    return film(c, g(), 220, 'rule')
